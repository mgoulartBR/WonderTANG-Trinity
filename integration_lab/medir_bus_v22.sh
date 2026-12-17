#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir -p resultados
rc=0
if command -v iverilog >/dev/null && command -v vvp >/dev/null; then
  iverilog -g2012 -s bus_tb -o resultados/bus_simv \
    integration_lab/msx_slot_trinity.v integration_lab/trinity_cpu_router.v \
    integration_lab/bus_tb.sv 2>&1 | tee resultados/bus_compile.log
  status=${PIPESTATUS[0]}
  if [[ "$status" = 0 ]]; then
      vvp resultados/bus_simv 2>&1 | tee resultados/bus_rtl.log
      status=${PIPESTATUS[0]}
  fi
  echo "$status" > resultados/bus_rtl.exit
  [[ "$status" = 0 ]] && grep -q '^PASS BUS_INTEGRATION' resultados/bus_rtl.log || rc=1
else
  echo "Icarus ausente." | tee resultados/bus_compile.log
  echo 127 > resultados/bus_rtl.exit
  rc=1
fi
tar --exclude=bus_simv -czf RESULTADOS_TRINITY_V22.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V22.tar.gz. Esta rodada nao sintetiza nem gera firmware."
exit "$rc"
