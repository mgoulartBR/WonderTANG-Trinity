#!/usr/bin/env bash
# Trinity V76 - QuietReset. NAO GRAVAR.
set -uo pipefail
cd "$(dirname "$0")"

if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
limpar_imagens() {
 find "projetos/$p/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete 2>/dev/null || true
}
trap limpar_imagens EXIT
empacotar() { tar --exclude='*_simv' --exclude='obj_video' -czf RESULTADOS_TRINITY_V76.tar.gz resultados; }

regression=0
sha256sum -c referencia/inputs_v76.sha256 > resultados/inputs_identity.log 2>&1 || regression=1
grep -v ': OK$' resultados/inputs_identity.log || true

run_quiet() {  # name mode expected_regex
 local name="$1" mode="$2" expect="$3"
 iverilog -g2012 -P dvi_quiet_reset_tb.MODE="$mode" -s dvi_quiet_reset_tb -o "resultados/${name}_simv" \
  integration_lab/trinity_dvi_quiet_reset.v integration_lab/dvi_quiet_reset_tb.sv 2>&1 | tee "resultados/${name}_compile.log"
 local result=${PIPESTATUS[0]}
 if [[ "$result" == 0 ]]; then
  vvp -n "resultados/${name}_simv" 2>&1 | tee "resultados/${name}_rtl.log"
  result=${PIPESTATUS[0]}
 fi
 echo "$result" > "resultados/${name}.exit"
 [[ "$result" == 0 ]] && grep -Eq "$expect" "resultados/${name}_rtl.log"
}
run_quiet dvi_quiet_reset    0 '^PASS DVI_QUIET_RESET'    || regression=1
run_quiet dvi_quiet_mutation 1 '^PASS DVI_QUIET_MUTATION' || regression=1
run_quiet dvi_v75_scheme     2 '^INFO DVI_V75_SCHEME'     || regression=1

if [[ "${1:-}" == "--full" && "$regression" == 0 ]]; then
 echo "== --full: regressao de video V75 ==" 
 bash medir_v75.sh --lab-only > resultados/full_v75_lab.log 2>&1 || regression=1
fi

if [[ "$regression" != 0 || "${1:-}" == "--lab-only" ]]; then
 echo "Gowin OMITIDO (regressao ou modo lab-only)." | tee resultados/PNR_SKIPPED.txt
 empacotar
 echo "Envie RESULTADOS_TRINITY_V76.tar.gz. NAO GRAVAR."
 exit "$regression"
fi
if [[ ! -x "$GW_SH" ]]; then
 echo "Defina GW_SH com caminho absoluto de gw_sh" | tee "resultados/$p.log"
 status=127
else
 export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"
 limpar_imagens
 echo "=== $p: V76: reset silencioso do TMDS (DHCEN); NAO GRAVAR ==="
 (cd "projetos/$p"; "$GW_SH" synth.tcl) 2>&1 | tee "resultados/$p.log"
 status=${PIPESTATUS[0]}
fi
echo "$status" > "resultados/$p.exit"
limpar_imagens
find "projetos/$p/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 2>/dev/null | while IFS= read -r -d '' f; do
 sub="${f#projetos/$p/}"
 mkdir -p "resultados/$p/$(dirname "$sub")"
 cp "$f" "resultados/$p/$sub"
done
python3 tests/resumir_reset_window.py resultados > resultados/RESET_WINDOW.txt 2>&1
grep -i -n "dhcen" "resultados/$p.log" > resultados/DHCEN_messages.txt 2>/dev/null || true
empacotar
echo "Envie RESULTADOS_TRINITY_V76.tar.gz mesmo em falha. NAO GRAVAR."
exit "$status"
