# Trinity V83 — MemSlot16

Fixed the V9990 `RAM_REQ` (`mem_slot`) rate in `projetos/PNR_INTEGRATED_AREA/board_probe.v` from period 12 (7.125 MHz) to period 16 (5.34375 MHz).

## Root Cause (V82 Hardware Testing)
- Across all `T9990` modes (`t9990_timing.sv`), one 16-pixel block (P1/B1/B2) or 32-pixel block (P2/B3/B4) takes 256 `clk85m` cycles in `MCS_21MHZ` (16 table slots) or 192 cycles in `MCS_14MHZ` (12 table slots) -> `RAM_REQ` requires an exact period of **16 cycles** (`256/16 = 192/12 = 16`).
- In V82, `mem_slot` reused the mod-12 `tick90` counter (`LCM(4,6)`), running 33.3% too fast:
  - First 75% of each line: tiles duplicated or skipped (internal 8-pixel character glyphs stayed intact, proving `burst2`/`rdata1` was working).
  - Final 25% of each line (`12/16 = 75%`): `pa_cnt`/`pb_cnt`/`bp_cnt` hit zero early and repeated the last fetched block to the right edge.

## V83 Changes
1. `projetos/PNR_INTEGRATED_AREA/board_probe.v`:
   - Replaced `tick90` (mod 12) with `tick16` (4-bit free-running) + `tick6` (3-bit mod 6):
     - `ce21 = (tick16[1:0] == 2'd0)` (/4 = 21.375 MHz)
     - `ce14 = (tick6 == 3'd0)` (/6 = 14.250 MHz)
     - `mem_slot = (tick16 == 4'd2)` (/16 = 5.34375 MHz)
   - Preserves `clk_master_delay[1] && MEM_REQ` alignment in `t9990_clock.sv` (both align at `t = 2, 50, ...`) and increases SDRAM per-access headroom from 12 to 16 cycles.
2. `integration_lab/real90_integrated_tb.sv`: updated from `period=12` to `period=16`.
3. `tests/provar_memslot16.py`: automated phase, divider, and line-ratio check across all 8 modes (P1/P2/B1/B2/B3/B4).
4. `medir.sh`: runs `provar_memslot16.py` + `real90_integrated_tb`, and copies the `.fs` bitstream to `bancada/` **only** when `tests/avaliar_timing.py` returns `TIMING_OK`.
