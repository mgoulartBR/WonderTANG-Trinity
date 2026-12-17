#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
ulimit -c 0 || true
bash integration_lab/run_geo_shared_memory.sh 2>&1 | tee resultados/geo_shared_memory_compile.log
status=${PIPESTATUS[0]}
if [[ "$status" = 0 ]]; then
 resultados/obj90/Vgeo_shared_memory_tb 2>&1 | tee resultados/geo_shared_memory_rtl.log
 status=${PIPESTATUS[0]}
fi
echo "$status" > resultados/geo_shared_memory_rtl.exit
rc=0
[[ "$status" = 0 ]] && grep -q '^PASS GEO_SHARED_MEMORY ' resultados/geo_shared_memory_rtl.log || rc=1
tar --exclude='*_simv' --exclude='obj90' -czf RESULTADOS_TRINITY_V35.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V35.tar.gz mesmo em caso de falha. Sem firmware."
exit "$rc"
