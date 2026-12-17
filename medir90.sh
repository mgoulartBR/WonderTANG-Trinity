#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
ulimit -c 0 || true
bash integration_lab/run_real90.sh 2>&1 | tee resultados/real90_compile.log
status=${PIPESTATUS[0]}
if [[ "$status" = 0 ]]; then
  resultados/obj90/Vreal90_tb 2>&1 | tee resultados/real90_rtl.log
  status=${PIPESTATUS[0]}
fi
echo "$status" > resultados/real90_rtl.exit
rc=0
[[ "$status" = 0 ]] && grep -q '^PASS REAL90_TRACE' resultados/real90_rtl.log || rc=1
tar --exclude='obj90' -czf RESULTADOS_TRINITY_V26B.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V26B.tar.gz, mesmo em caso de erro. Sem sintese ou firmware."
exit "$rc"
