#!/usr/bin/env bash
# Trinity V84 - DviStayAlive. Mantem link HDMI/DVI ativo durante pulsos/bounce de slot_reset_n
# (u_dvi_quiet depende apenas de clk85m_lock & dvi_clk_lock). Base: V83 (MemSlot16). Varredura route 1/2/0.
set -uo pipefail
cd "$(dirname "$0")"
root="$PWD"; p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
mode="${1:-}"
case "$mode" in ""|--lab-only|--single) ;; *) echo "Uso: bash medir.sh [--lab-only|--single]"; exit 2;; esac
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
finish() { tar --exclude='*_simv' --exclude='obj_*' -czf RESULTADOS_TRINITY_V84.tar.gz resultados; echo "Pacote de logs: RESULTADOS_TRINITY_V84.tar.gz"; }
regression=0
sha256sum -c referencia/inputs_v84.sha256 > resultados/inputs_identity.log 2>&1 || regression=1
grep -vE ': (OK|SUCESSO)$' resultados/inputs_identity.log || true

# 0. prova de fase/taxa do gerador tick16/tick6 (V83 MemSlot16)
python3 tests/provar_memslot16.py > resultados/memslot16.log 2>&1
cat resultados/memslot16.log
grep -q '^PASS MEMSLOT16_CHECK' resultados/memslot16.log || regression=1

# 1. reset silencioso do TMDS
for m in 0 1; do
 n=$([[ $m == 0 ]] && echo dvi_quiet_reset || echo dvi_quiet_mutation)
 e=$([[ $m == 0 ]] && echo '^PASS DVI_QUIET_RESET' || echo '^PASS DVI_QUIET_MUTATION')
 iverilog -g2012 -P dvi_quiet_reset_tb.MODE=$m -s dvi_quiet_reset_tb -o resultados/${n}_simv \
  integration_lab/trinity_dvi_quiet_reset.v integration_lab/dvi_quiet_reset_tb.sv > resultados/${n}_compile.log 2>&1 \
  && vvp -n resultados/${n}_simv > resultados/${n}_rtl.log 2>&1
 grep -E "^(PASS|FAIL)" resultados/${n}_rtl.log; grep -Eq "$e" resultados/${n}_rtl.log || regression=1
done
# 2. barramento Geo3D: integridade (2 fases) + fato do multiciclo
for ph in normal neg; do
 def=$([[ $ph == neg ]] && echo -DPHASE_NEG || true)
 iverilog -g2012 $def -s geo_bridge_tb -s geo_bus_mc_check -o resultados/geo_bus_${ph}_simv \
  rtl/geo3d/geo3d_core.v rtl/geo3d/geo3d_engine.v rtl/geo3d/geo3d_bus.v tests/geo_bridge_tb.sv tests/geo_bus_mc_check.sv \
  > resultados/geo_bus_${ph}_compile.log 2>&1 && vvp -n resultados/geo_bus_${ph}_simv > resultados/geo_bus_${ph}.log 2>&1
 grep -E "^(PASS|FAIL)" resultados/geo_bus_${ph}.log
 for k in GEO_COMMAND_BRIDGE GEO_MODE_RESET GEO_BRIDGE GEO_BUS_MULTICYCLE; do grep -q "^PASS $k" resultados/geo_bus_${ph}.log || regression=1; done
done
# 3. motor Geo3D (lockstep) + V9990 integrado com period=16
if ! command -v verilator >/dev/null; then echo "Verilator ausente"; regression=1
else
 geo() {
  verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -j "${JOBS:-2}" --top-module geo_engine_lockstep_tb \
   --Mdir "resultados/obj_$1" rtl/geo3d/geo3d_core.v "$2" integration_lab/geo3d_engine_v78ref.v \
   integration_lab/geo_engine_lockstep_tb.sv -GSCENES="$3" > "resultados/$1_compile.log" 2>&1 \
   && "resultados/obj_$1/Vgeo_engine_lockstep_tb" > "resultados/$1.log" 2>&1
  grep -E "^(PASS|FAIL)|DIFF" "resultados/$1.log" | head -2
 }
 geo geo_lockstep rtl/geo3d/geo3d_engine.v 300
 grep -q '^PASS GEO_ENGINE_LOCKSTEP' resultados/geo_lockstep.log || regression=1
 python3 tests/geo_lockstep_mutante.py rtl/geo3d/geo3d_engine.v resultados/geo3d_engine_mutante.v
 geo geo_lockstep_mutante resultados/geo3d_engine_mutante.v 30
 if grep -q 'LOCKSTEP .*DIFF' resultados/geo_lockstep_mutante.log; then echo "PASS GEO_LOCKSTEP_MUTANT detectado"
 else echo "FAIL GEO_LOCKSTEP_MUTANT"; regression=1; fi

 # 4. V9990 integrado (T9990 + adapter + arbiter + sdram_burst_split) com period=16
 d90=rtl/tiny9990
 files90=("$d90/config.sv" "$d90/ram.sv" "$d90/t9990_port.sv" "$d90/t9990.sv" "$d90/t9990_timing.sv" "$d90/t9990_ram.sv")
 for f in "$d90"/*.sv; do
  case "$(basename "$f")" in config.sv|ram.sv|t9990_port.sv|t9990.sv|t9990_timing.sv|t9990_ram.sv|t9990_sprite_parallel_bram.sv) continue;; esac
  files90+=("$f")
 done
 verilator --binary --timing -Wno-fatal -j "${JOBS:-2}" --top-module real90_integrated_tb --Mdir resultados/obj_real90 \
  "${files90[@]}" "$d90"/sprite_*.v integration_lab/gowin_ram_sim.sv integration_lab/vram90_refresh_adapter.v \
  integration_lab/trinity_memory_arbiter.v integration_lab/trinity_sdram_burst_split.v integration_lab/real90_integrated_tb.sv \
  > resultados/real90_integrated_compile.log 2>&1 \
  && resultados/obj_real90/Vreal90_integrated_tb > resultados/real90_integrated.log 2>&1
 grep -E "^(PASS|FAIL)" resultados/real90_integrated.log | head -2
 grep -q '^PASS REAL90_INTEGRATED' resultados/real90_integrated.log || regression=1
fi
if [[ "$regression" != 0 || "$mode" == --lab-only ]]; then
 echo "Gowin OMITIDO (regressao ou lab-only)." | tee resultados/RESUMO.txt; finish; exit "$regression"; fi
if [[ ! -x "$GW_SH" ]]; then echo "Defina GW_SH com caminho absoluto de gw_sh" | tee resultados/RESUMO.txt; finish; exit 127; fi
export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"

# Candidatos: nome | sed aplicado ao synth.tcl (place 1 em todos)
names=(V84_R1 V84_R2 V84_R0)
seds=("" "s/^set_option -route_option .*/set_option -route_option 2/" "s/^set_option -route_option .*/set_option -route_option 0/")
[[ "$mode" == --single ]] && names=("${names[0]}")
work=$(mktemp -d "$root/.v84.XXXXXX") || exit 1
trap 'rm -rf -- "$work"' EXIT
printf 'Candidato | status | redes nao roteadas | timing\n' > resultados/RESUMO.txt
accepted=0
for i in "${!names[@]}"; do
 tstat=1; name="${names[$i]}"; dest="$root/resultados/$name"; d="$work/$name"
 mkdir -p "$dest" "$d/projetos"
 cp -a rtl integration_lab "$d/"; cp -a "projetos/$p" "$d/projetos/"
 proj="$d/projetos/$p"
 [[ -n "${seds[$i]}" ]] && sed -i "${seds[$i]}" "$proj/synth.tcl"
 cp "$proj/synth.tcl" "$dest/"
 echo "=== $name ==="
 (cd "$proj" && "$GW_SH" synth.tcl) 2>&1 | tee "$dest/gowin.log"
 status=${PIPESTATUS[0]}; echo "$status" > "$dest/status.exit"
 find "$proj/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 | while IFS= read -r -d '' f; do
  rel="${f#"$proj"/}"; mkdir -p "$dest/$(dirname "$rel")"; cp "$f" "$dest/$rel"; done
 python3 tests/resumir_reset_window.py "$dest" > "$dest/RESET_WINDOW.txt" 2>&1
 grep -i -n "multicycle\|get_regs\|sdc" "$dest/gowin.log" > "$dest/sdc_messages.txt" 2>/dev/null || true
 nets=$(sed -n 's/.*There are total \([0-9][0-9]*\) unrouted nets.*/\1/p' "$dest/gowin.log" | tail -1)
 tim="-"
 if [[ "$status" == 0 ]]; then python3 tests/avaliar_timing.py "$dest" > "$dest/TIMING.txt" 2>&1; tstat=$?; tim=$(head -1 "$dest/TIMING.txt"); fi
 echo "$name | $status | ${nets:-nao informado} | $tim" | tee -a resultados/RESUMO.txt
 if [[ "$status" == 0 && "$tstat" == 0 ]]; then
  fs_file=$(find "$proj/impl" -type f -iname '*.fs' | head -1 || true)
  if [[ -n "$fs_file" ]]; then
   mkdir -p "$root/bancada"
   cp "$fs_file" "$root/bancada/WonderTANG_Trinity_v84.fs"
   echo "BITSTREAM_OK: bancada/WonderTANG_Trinity_v84.fs" | tee -a resultados/RESUMO.txt
   echo "Gravar na flash externa: openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v84.fs"
  fi
  echo "ACEITO: $name" | tee -a resultados/RESUMO.txt
  rm -rf -- "$d"
  accepted=1
  break
 fi
 find "$proj/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete
 rm -rf -- "$d"
done
[[ "$accepted" == 1 ]] || echo "NENHUM candidato fechou timing." | tee -a resultados/RESUMO.txt
finish
exit $(( accepted ? 0 : 1 ))
