#!/usr/bin/env bash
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
echo "SKIPPED: regressao longa dos motores; RTL grafico preservado da V70." > resultados/regressao_skipped.log
run_test() {
 local name="$1" pattern="$2"; shift 2
 iverilog -g2012 "$@" -o "resultados/${name}_simv" 2>&1 | tee "resultados/${name}_compile.log"
 local result=${PIPESTATUS[0]}
 if [[ "$result" == 0 ]]; then
  vvp "resultados/${name}_simv" 2>&1 | tee "resultados/${name}_rtl.log"
  result=${PIPESTATUS[0]}
 fi
 echo "$result" > "resultados/${name}.exit"
 [[ "$result" == 0 ]] && grep -q "^PASS $pattern" "resultados/${name}_rtl.log"
}
regression=0
sha256sum -c referencia/rtl_v70.sha256 > resultados/rtl_identity.log 2>&1 || regression=1
run_test bus BUS_INTEGRATION -s bus_tb integration_lab/msx_slot_trinity.v integration_lab/trinity_cpu_router.v integration_lab/bus_tb.sv || regression=1
run_test auto_boot AUTO_BOOT -s auto_boot_tb integration_lab/trinity_auto_boot.v integration_lab/trinity_memory_arbiter.v integration_lab/trinity_cpu_router.v integration_lab/auto_boot_tb.sv || regression=1
sed -e 's/msx_slot_trinity/msx_slot_trinity_gold/g' -e 's/trinity_cart_sig_input/trinity_cart_sig_input_gold/g' referencia/msx_slot_trinity_v71.v > resultados/msx_slot_gold.v
run_test slot_wait SLOT_WAIT -DSLOT_GOLD -s slot_wait_tb integration_lab/msx_slot_trinity.v resultados/msx_slot_gold.v integration_lab/trinity_auto_boot.v integration_lab/trinity_cpu_router.v integration_lab/slot_wait_tb.sv || regression=1
grep -q '^PASS SLOT_GOLD' resultados/slot_wait_rtl.log || regression=1
if [[ "$regression" != 0 ]]; then
 echo "Falha na regressao de barramento. Gowin OMITIDO." | tee resultados/PNR_SKIPPED.txt
 tar --exclude='*_simv' -czf RESULTADOS_TRINITY_V73.tar.gz resultados
 echo "Envie RESULTADOS_TRINITY_V73.tar.gz. NAO GRAVAR."
 exit 1
fi
cp relatorios/real90_v66_validated.log resultados/real90_v66_validated.log
if [[ ! -x "$GW_SH" ]]; then
 echo "Defina GW_SH com caminho absoluto de gw_sh" | tee "resultados/$p.log"
 status=127
else
 export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"
 limpar_imagens
 echo "=== $p: V73: captura unica do slot; reset HDMI V70; NAO GRAVAR ==="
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
tar --exclude='*_simv' -czf RESULTADOS_TRINITY_V73.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V73.tar.gz mesmo em falha. NAO GRAVAR."
exit "$status"
