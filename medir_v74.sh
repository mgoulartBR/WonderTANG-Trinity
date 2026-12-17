#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
rc=0
sha256sum -c referencia/rtl_v70.sha256 > resultados/rtl_identity.log 2>&1 || rc=1
python3 tests/provar_video_bridge.py | tee resultados/video_model.log
[[ ${PIPESTATUS[0]} == 0 ]] || rc=1
iverilog -g2012 -s video_bridge_tb -o resultados/video_simv integration_lab/trinity_v9990_scanbridge.v rtl/v9968/vdp_upscan_line_buffer.v integration_lab/video_bridge_tb.sv 2>&1 | tee resultados/video_compile.log
status=${PIPESTATUS[0]}
if [[ "$status" == 0 ]]; then
 vvp resultados/video_simv 2>&1 | tee resultados/video_rtl.log
 status=${PIPESTATUS[0]}
fi
echo "$status" > resultados/video.exit
[[ "$status" == 0 ]] && grep -q '^PASS VIDEO_BRIDGE' resultados/video_rtl.log || rc=1
echo "Gowin omitido: laboratorio isolado; V73 preservada." > resultados/PNR_SKIPPED.txt
tar --exclude='*_simv' -czf RESULTADOS_TRINITY_V74.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V74.tar.gz. Nenhuma imagem de programacao."
exit "$rc"
