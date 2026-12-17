# WonderTANG Trinity

MSX FPGA cartridge built on **Tang Nano 20K** (`GW2AR-LV18QN88C8/I7`) that combines **V9968 + Geo3D** and **V9990 (Tiny9990)** over a single HDMI output, with shared physical SDRAM and automatic VDP selection.

> **Disclaimer / Experimental Status:** This project is still under active testing. Use it at your own risk — the author takes no responsibility for any damage, malfunction, or issues caused to your WonderTANG cartridge, Tang Nano 20K, or MSX computer.

## Hardware Target

Developed and tested on the WonderTANG cartridge manufactured in Brazil by **Victor Trucco**, based on **WonderTANG 1.01c**.

## Current Status — V84 (`DviStayAlive`)

- **Timing (`V84_R2`, `TIMING_OK`)**: `clk85m = 85.623 MHz` (target ≥ 85.50 MHz), `clk42g = 63.799 MHz` (target ≥ 42.75 MHz), Setup/Hold TNS = `0.000 ns` across all clock domains.
- **Utilization**: CLS `10,101 / 10,368` (98%), BSRAM `43 / 46` (94%), DSP `9 / 24` (38%).
- **Recent fixes**:
  - **V82 (`VideoReg`)**: registered final video bundle (`hs`, `vs`, `de`, `r`, `g`, `b`) on `clk85m` in front of the DVI TX TMDS encoders.
  - **V83 (`MemSlot16`)**: fixed V9990 `RAM_REQ` (`mem_slot`) period from 12 to 16 `clk85m` cycles (5.34375 MHz) via `tick16`/`tick6`, fixing V9990 game rendering on real hardware.
  - **V84 (`DviStayAlive`)**: decoupled `slot_reset_n` from `u_dvi_quiet`, keeping the HDMI/TMDS link alive across MSX RESET button presses and bounce.

## Architecture

- `projetos/PNR_INTEGRATED_AREA/board_probe.v`: integration top-level (`tangnano20k_vdp_cartridge`), PLLs (`u_pll_base`, `u_pll_tmds`), quiet TMDS reset (`u_dvi_quiet` + `DHCEN` + `CLKDIV`), registered video mux, and core instantiation.
- `rtl/v9968/`: V9968/V9958 core and upscan line buffers shared with the V9990 scanbridge.
- `rtl/geo3d/`: Geo3D coprocessor (`geo3d_bus.v`, `geo3d_core.v`, `geo3d_engine.v`).
- `rtl/tiny9990/`: V9990 core (Tiny9990) and banked BRAM sprite storage.
- `integration_lab/`: MSX slot interface (`msx_slot_trinity.v`), auto VDP selector (`trinity_auto_boot.v`), CPU router (`trinity_cpu_router.v`), V9990 VRAM adapter (`vram90_refresh_adapter.v`), memory arbiter (`trinity_memory_arbiter.v`), burst SDRAM controller (`trinity_sdram_burst.v`), V9990 video bridge (`trinity_v9990_video_ingress.v`, `trinity_v9990_scanbridge.v`), and testbenches.
- `tests/`: verification and timing evaluation scripts (`provar_memslot16.py`, `avaliar_timing.py`, `resumir_reset_window.py`, `geo_bridge_tb.sv`, `geo_bus_mc_check.sv`).

## Build & Simulation Requirements

- **Gowin EDA** (`gw_sh`, default `/opt/Gowin/IDE/bin/gw_sh` or `GW_SH` env var)
- **Icarus Verilog** (`iverilog` / `vvp`)
- **Verilator** (with `--binary --timing` support)
- **Python 3**
- **openFPGALoader** (to flash the Tang Nano 20K)

## Build, Verify, and Flash

1. Run regression tests and PnR sweep (stops at the first `TIMING_OK` candidate and saves the bitstream to `bancada/WonderTANG_Trinity_v84.fs`):
```bash
bash medir.sh
```
Useful flags: `bash medir.sh --lab-only` (simulations only) or `bash medir.sh --single` (`V84_R1` only).

2. Flash to the Tang Nano 20K **external flash**:
```bash
openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v84.fs
```

## On-Board Controls

- **KEY1 (`button[0]`)**: rearms automatic VDP selection (`trinity_auto_boot`) to start a new session without power-cycling the MSX.
- **KEY2 (`button[1]`)**: visual diagnostic overlay (XOR on the red channel in V9990 mode).

## Credits & Licenses

- **Tiny9990** (`rtl/tiny9990/`): BSD 3-Clause — Copyright (c) 2024 Shinobu Hashimoto, Copyright (c) 2026 Albert Herranz (see `rtl/tiny9990/LICENSE`).
- Built on top of the WonderTANG / V9968 / V9958 Tang Nano 20K projects and the Gowin DVI TX IP.
