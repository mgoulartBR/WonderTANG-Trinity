#!/usr/bin/env bash
# Trinity V77 - QuietRoute. RTL e projeto identicos a V76; so muda o PnR. NAO GRAVAR.
set -uo pipefail
cd "$(dirname "$0")"
root="$PWD"
p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
mode="${1:-}"
case "$mode" in ""|--single|--lab-only) ;; *) echo "Uso: bash medir.sh [--single|--lab-only]"; exit 2;; esac
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
finish() { tar --exclude='*_simv' -czf RESULTADOS_TRINITY_V77.tar.gz resultados; echo "Envie RESULTADOS_TRINITY_V77.tar.gz mesmo em falha. NAO GRAVAR."; }

regression=0
sha256sum -c referencia/inputs_v76.sha256 > resultados/inputs_identity.log 2>&1 || regression=1
grep -vE ': (OK|SUCESSO)$' resultados/inputs_identity.log || true
run_quiet() {
 local name="$1" mode_tb="$2" expect="$3"
 iverilog -g2012 -P dvi_quiet_reset_tb.MODE="$mode_tb" -s dvi_quiet_reset_tb -o "resultados/${name}_simv" \
  integration_lab/trinity_dvi_quiet_reset.v integration_lab/dvi_quiet_reset_tb.sv > "resultados/${name}_compile.log" 2>&1 \
  && vvp -n "resultados/${name}_simv" > "resultados/${name}_rtl.log" 2>&1
 local r=$?; echo "$r" > "resultados/${name}.exit"; grep -E "^(PASS|FAIL|INFO)" "resultados/${name}_rtl.log"
 [[ "$r" == 0 ]] && grep -Eq "$expect" "resultados/${name}_rtl.log"
}
run_quiet dvi_quiet_reset    0 '^PASS DVI_QUIET_RESET'    || regression=1
run_quiet dvi_quiet_mutation 1 '^PASS DVI_QUIET_MUTATION' || regression=1
if [[ "$regression" != 0 || "$mode" == --lab-only ]]; then
 echo "Gowin OMITIDO (regressao ou lab-only)." | tee resultados/RESUMO.txt; finish; exit "$regression"
fi
if [[ ! -x "$GW_SH" ]]; then echo "Defina GW_SH com caminho absoluto de gw_sh" | tee resultados/RESUMO.txt; finish; exit 127; fi
export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"

# Candidatos: nome | linha CST extra (vazio = nenhuma) | place_option
# C1 devolve dclk_en ao long wire (estado da V75). C2/C3 so variam placement.
CST_LW='CLOCK_LOC "dclk_en" BUFS = CE;'
names=(V76_LWdclk_P1 V76_P2 V76_LWdclk_P2)
csts=("$CST_LW" "" "$CST_LW")
places=(1 2 2)
[[ "$mode" == --single ]] && names=("${names[0]}")
work=$(mktemp -d "$root/.v77.XXXXXX") || exit 1
trap 'rm -rf -- "$work"' EXIT
printf 'Candidato | status | redes nao roteadas\n' > resultados/RESUMO.txt
status=1
for i in "${!names[@]}"; do
 name="${names[$i]}"; dest="$root/resultados/$name"; d="$work/$name"
 mkdir -p "$dest" "$d/projetos"
 cp -a rtl integration_lab "$d/"; cp -a "projetos/$p" "$d/projetos/"
 proj="$d/projetos/$p"
 sed -i "s/^set_option -place_option .*/set_option -place_option ${places[$i]}/" "$proj/synth.tcl"
 if [[ -n "${csts[$i]}" ]]; then printf '%s\n' "${csts[$i]}" >> "$proj/probe.cst"; fi
 cp "$proj/synth.tcl" "$proj/probe.cst" "$dest/"
 echo "=== $name: RTL V76 inalterado; NAO GRAVAR ==="
 (cd "$proj" && "$GW_SH" synth.tcl) 2>&1 | tee "$dest/gowin.log"
 status=${PIPESTATUS[0]}
 echo "$status" > "$dest/status.exit"
 find "$proj/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete
 find "$proj/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 | while IFS= read -r -d '' f; do
  rel="${f#"$proj"/}"; mkdir -p "$dest/$(dirname "$rel")"; cp "$f" "$dest/$rel"
 done
 python3 tests/resumir_reset_window.py "$dest" > "$dest/RESET_WINDOW.txt" 2>&1
 grep -i -n "dhcen\|CLOCK_LOC\|dclk_en" "$dest/gowin.log" > "$dest/clock_messages.txt" 2>/dev/null || true
 nets=$(sed -n 's/.*There are total \([0-9][0-9]*\) unrouted nets.*/\1/p' "$dest/gowin.log" | tail -1)
 echo "$name | $status | ${nets:-nao informado}" | tee -a resultados/RESUMO.txt
 rm -rf -- "$d"
 [[ "$status" == 0 ]] && { echo "Roteamento concluido; timing ainda deve ser revisado." | tee -a resultados/RESUMO.txt; break; }
 [[ -z "$nets" ]] && break   # outro tipo de erro: nao mascarar
done
finish
exit "$status"
