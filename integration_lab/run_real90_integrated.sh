#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v verilator >/dev/null; then echo "Verilator ausente. Instale verilator (uma versao com --binary --timing)."; exit 127; fi
d=rtl/tiny9990
files=("$d/config.sv" "$d/ram.sv" "$d/t9990_port.sv" "$d/t9990.sv" "$d/t9990_timing.sv" "$d/t9990_ram.sv")
for f in "$d"/*.sv; do
 case "$(basename "$f")" in config.sv|ram.sv|t9990_port.sv|t9990.sv|t9990_timing.sv|t9990_ram.sv|t9990_sprite_parallel_bram.sv) continue;; esac
 files+=("$f")
done
verilator --version
verilator --binary --timing -Wno-fatal -j 4 --top-module real90_integrated_tb --Mdir resultados/obj90 \
 "${files[@]}" "$d"/sprite_*.v integration_lab/gowin_ram_sim.sv integration_lab/vram90_refresh_adapter.v integration_lab/trinity_memory_arbiter.v integration_lab/trinity_sdram_burst_split.v integration_lab/real90_integrated_tb.sv
