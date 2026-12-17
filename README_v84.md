# Trinity V84 — DviStayAlive

Keeps the HDMI/TMDS link (`u_dvi_quiet`, `DHCEN`, `CLKDIV`, `DVI_TX_Top`) alive across `slot_reset_n` pulses and mechanical bounce (MSX RESET button).

## Base
- V83 (`MemSlot16`): fixed `RAM_REQ` (`mem_slot`) period from 12 to 16 `clk85m` cycles, validated on real hardware with V9990 and V9968 games.

## V84 Change
- `projetos/PNR_INTEGRATED_AREA/board_probe.v`:
  - `ff_reset_n2_2` (`reset_n2` -> `u_dvi_quiet.req_n`) is now driven by a dedicated synchronizer (`ff_dvi_lock_n0` -> `ff_dvi_lock_n1` -> `ff_reset_n2_2`) from `clk85m_lock & dvi_clk_lock` only, decoupled from `slot_reset_n`.
  - Pressing MSX RESET still resets `u_v9958`, `u_v9990`, `u_geo3d`, `u_sdram`, `u_select`, and `u_arb` via `reset_n`, without gating the 213.75 MHz TMDS clock through `DHCEN` or dropping monitor HDMI sync.

## How to Run
```bash
bash medir.sh
```
When `TIMING_OK` passes, flash to external flash:
```bash
openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v84.fs
```
