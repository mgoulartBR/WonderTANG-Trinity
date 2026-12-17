#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
iverilog -g2012 -s auto_boot_tb -o resultados/auto_boot_simv integration_lab/trinity_auto_boot.v integration_lab/trinity_memory_arbiter.v integration_lab/trinity_cpu_router.v integration_lab/auto_boot_tb.sv 2>&1 | tee resultados/auto_boot_compile.log
status=${PIPESTATUS[0]}
if [[ "$status" = 0 ]]; then
 vvp resultados/auto_boot_simv 2>&1 | tee resultados/auto_boot_rtl.log
 status=${PIPESTATUS[0]}
fi
echo "$status" > resultados/auto_boot_rtl.exit
rc=0
[[ "$status" = 0 ]] && grep -q '^PASS AUTO_BOOT ' resultados/auto_boot_rtl.log || rc=1
tar --exclude='*_simv' -czf RESULTADOS_TRINITY_V36.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V36.tar.gz mesmo em falha. Sem firmware."
exit "$rc"
