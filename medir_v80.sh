#!/usr/bin/env bash
# Trinity V80 - GeoPipe. Geo3D: decisao de D_EDGE registrada em D_EDGE0 e
# comparacoes do heap registradas (leitura emitida um estado antes).
# Comportamento identico ciclo a ciclo a V78 (lockstep). NAO GRAVAR.
set -uo pipefail
cd "$(dirname "$0")"
root="$PWD"; p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
mode="${1:-}"
case "$mode" in ""|--lab-only|--full) ;; *) echo "Uso: bash medir.sh [--lab-only|--full]"; exit 2;; esac
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
finish() { tar --exclude='*_simv' --exclude='obj_*' --exclude='obj90' -czf RESULTADOS_TRINITY_V80.tar.gz resultados; echo "Envie RESULTADOS_TRINITY_V80.tar.gz mesmo em falha. NAO GRAVAR."; }
regression=0
sha256sum -c referencia/inputs_v80.sha256 > resultados/inputs_identity.log 2>&1 || regression=1
grep -vE ': (OK|SUCESSO)$' resultados/inputs_identity.log || true

# 1. reset silencioso do TMDS (inalterado desde a V78)
for m in 0 1; do
 n=$([[ $m == 0 ]] && echo dvi_quiet_reset || echo dvi_quiet_mutation)
 e=$([[ $m == 0 ]] && echo '^PASS DVI_QUIET_RESET' || echo '^PASS DVI_QUIET_MUTATION')
 iverilog -g2012 -P dvi_quiet_reset_tb.MODE=$m -s dvi_quiet_reset_tb -o resultados/${n}_simv \
  integration_lab/trinity_dvi_quiet_reset.v integration_lab/dvi_quiet_reset_tb.sv > resultados/${n}_compile.log 2>&1 \
  && vvp -n resultados/${n}_simv > resultados/${n}_rtl.log 2>&1
 grep -E "^(PASS|FAIL)" resultados/${n}_rtl.log; grep -Eq "$e" resultados/${n}_rtl.log || regression=1
done

# 2. Geo3D: lockstep V80 x V78 (Verilator)
if ! command -v verilator >/dev/null; then echo "Verilator ausente" | tee resultados/geo_lockstep.log; regression=1
else
 geo() {  # nome motor cenas
  verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -j "${JOBS:-2}" --top-module geo_engine_lockstep_tb \
   --Mdir "resultados/obj_$1" rtl/geo3d/geo3d_core.v "$2" integration_lab/geo3d_engine_v78ref.v \
   integration_lab/geo_engine_lockstep_tb.sv -GSCENES="$3" > "resultados/$1_compile.log" 2>&1 \
   && "resultados/obj_$1/Vgeo_engine_lockstep_tb" > "resultados/$1.log" 2>&1
  grep -E "^(PASS|FAIL|COVER)|DIFF" "resultados/$1.log" | head -4
 }
 geo geo_lockstep rtl/geo3d/geo3d_engine.v 300
 grep -q '^PASS GEO_ENGINE_LOCKSTEP' resultados/geo_lockstep.log || regression=1
 python3 tests/geo_lockstep_mutante.py rtl/geo3d/geo3d_engine.v resultados/geo3d_engine_mutante.v
 geo geo_lockstep_mutante resultados/geo3d_engine_mutante.v 30
 if grep -q 'LOCKSTEP .*DIFF' resultados/geo_lockstep_mutante.log; then echo "PASS GEO_LOCKSTEP_MUTANT detectado" | tee -a resultados/geo_lockstep_mutante.log
 else echo "FAIL GEO_LOCKSTEP_MUTANT checker cego"; regression=1; fi
 if [[ "$mode" == --full && "$regression" == 0 ]]; then
  echo "== --full: integracao geo_shared_memory =="
  (bash integration_lab/run_geo_shared_memory.sh && resultados/obj90/Vgeo_shared_memory_tb) > resultados/geo_shared_memory.log 2>&1 || regression=1
  grep -E "^PASS|FAIL|fatal" resultados/geo_shared_memory.log | head -3
 fi
fi

if [[ "$regression" != 0 || "$mode" == --lab-only ]]; then
 echo "Gowin OMITIDO (regressao ou lab-only)." | tee resultados/RESUMO.txt; finish; exit "$regression"; fi
if [[ ! -x "$GW_SH" ]]; then echo "Defina GW_SH com caminho absoluto de gw_sh" | tee resultados/RESUMO.txt; finish; exit 127; fi
export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"
find "projetos/$p/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete 2>/dev/null
dest="resultados/$p"; mkdir -p "$dest"
echo "=== V80: Geo3D pipelined, place 1; NAO GRAVAR ==="
(cd "projetos/$p" && "$GW_SH" synth.tcl) 2>&1 | tee "$dest/gowin.log"
status=${PIPESTATUS[0]}; echo "$status" > "$dest/status.exit"
find "projetos/$p/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete 2>/dev/null
find "projetos/$p/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 | while IFS= read -r -d '' f; do
 rel="${f#projetos/$p/}"; mkdir -p "$dest/$(dirname "$rel")"; cp "$f" "$dest/$rel"; done
python3 tests/resumir_reset_window.py "$dest" > "$dest/RESET_WINDOW.txt" 2>&1
nets=$(sed -n 's/.*There are total \([0-9][0-9]*\) unrouted nets.*/\1/p' "$dest/gowin.log" | tail -1)
tim="-"; tstat=1
if [[ "$status" == 0 ]]; then python3 tests/avaliar_timing.py "$dest" > "$dest/TIMING.txt" 2>&1; tstat=$?; tim=$(head -1 "$dest/TIMING.txt"); fi
printf 'V80_P1 | status %s | redes nao roteadas %s | %s\n' "$status" "${nets:-nao informado}" "$tim" | tee resultados/RESUMO.txt
finish
exit $(( status == 0 && tstat == 0 ? 0 : 1 ))
