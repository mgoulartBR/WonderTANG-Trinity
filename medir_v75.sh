#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"

R=resultados_v75lab; rm -rf "$R"; mkdir "$R"
p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
limpar_imagens() {
 find "projetos/$p/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete 2>/dev/null || true
}
trap limpar_imagens EXIT
echo "SKIPPED: regressao longa dos motores; mudancas limitadas a interface de video, scanner V73 identico." > $R/regressao_skipped.log
run_test() {
 local name="$1" pattern="$2"; shift 2
 iverilog -g2012 "$@" -o "$R/${name}_simv" 2>&1 | tee "$R/${name}_compile.log"
 local result=${PIPESTATUS[0]}
 if [[ "$result" == 0 ]]; then
  vvp "$R/${name}_simv" 2>&1 | tee "$R/${name}_rtl.log"
  result=${PIPESTATUS[0]}
 fi
 echo "$result" > "$R/${name}.exit"
 [[ "$result" == 0 ]] && grep -q "^PASS $pattern" "$R/${name}_rtl.log"
}
regression=0
sha256sum -c referencia/rtl_unchanged_v75.sha256 > $R/rtl_identity.log 2>&1 || regression=1
run_test video_bridge VIDEO_BRIDGE -s video_bridge_tb integration_lab/trinity_v9990_scanbridge.v rtl/v9968/vdp_upscan_line_buffer.v integration_lab/video_bridge_tb.sv || regression=1
sed 's/module vdp_upscan (/module vdp_upscan_gold (/' referencia/vdp_upscan_v74.v > $R/upscan_gold.v
run_test upscan_gold UPSCAN_GOLD -s upscan_gold_tb rtl/v9968/vdp_upscan.v $R/upscan_gold.v rtl/v9968/vdp_upscan_line_buffer.v integration_lab/upscan_gold_tb.sv || regression=1
# Compile only the actual timing/clock/selector, not the whole graphics core.
d=rtl/tiny9990
awk '/^package T9990_RESO;/{p=1}p{print}p&&/^endpackage/{exit}' "$d/t9990.sv" > $R/reso.sv
awk '/^module T9990_PORT/{exit}{print}' "$d/t9990_port.sv" > $R/port_if.sv
if [[ "$regression" == 0 ]]; then
 verilator --binary --timing -Wno-fatal -j 4 --top-module video_native_tb --Mdir $R/obj_video \
  $R/reso.sv $R/port_if.sv "$d/t9990_timing.sv" "$d/t9990_clock.sv" "$d/t9990_selector.sv" \
  rtl/v9968/vdp_upscan.v rtl/v9968/vdp_upscan_line_buffer.v integration_lab/trinity_v9990_scanbridge.v integration_lab/trinity_v9990_video_ingress.v integration_lab/video_native_tb.sv 2>&1 | tee $R/video_native_compile.log
 status=${PIPESTATUS[0]}
 if [[ "$status" == 0 ]]; then
  $R/obj_video/Vvideo_native_tb 2>&1 | tee $R/video_native_rtl.log
  status=${PIPESTATUS[0]}
 fi
 echo "$status" > $R/video_native.exit
 [[ "$status" == 0 ]] && grep -q '^PASS VIDEO_NATIVE' $R/video_native_rtl.log || regression=1
fi
if [[ "$regression" != 0 || "${1:-}" == "--lab-only" ]]; then
 echo "Gowin OMITIDO (regressao ou modo lab-only)." | tee $R/PNR_SKIPPED.txt
 tar --exclude='*_simv' --exclude='obj_video' -czf RESULTADOS_TRINITY_V75.tar.gz $R
 echo "Envie RESULTADOS_TRINITY_V75.tar.gz. NAO GRAVAR."
 exit "$regression"
fi
cp relatorios/real90_v66_validated.log $R/real90_v66_validated.log
if [[ ! -x "$GW_SH" ]]; then
 echo "Defina GW_SH com caminho absoluto de gw_sh" | tee "$R/$p.log"
 status=127
else
 export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"
 limpar_imagens
 echo "=== $p: V75: buffers de video compartilhados; reset HDMI V70; NAO GRAVAR ==="
 (cd "projetos/$p"; "$GW_SH" synth.tcl) 2>&1 | tee "$R/$p.log"
 status=${PIPESTATUS[0]}
fi
echo "$status" > "$R/$p.exit"
limpar_imagens
find "projetos/$p/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 2>/dev/null | while IFS= read -r -d '' f; do
 sub="${f#projetos/$p/}"
 mkdir -p "$R/$p/$(dirname "$sub")"
 cp "$f" "$R/$p/$sub"
done
python3 referencia/resumir_reset_window_v75.py $R > $R/RESET_WINDOW.txt 2>&1
tar --exclude='*_simv' --exclude='obj_video' -czf RESULTADOS_TRINITY_V75.tar.gz $R
echo "Envie RESULTADOS_TRINITY_V75.tar.gz mesmo em falha. NAO GRAVAR."
exit "$status"
