# Trinity V85 — DviVideoCDC + Screen12Sprites

Fixes two real-hardware V9968/HDMI issues while preserving all V84 (`DviStayAlive`) and V83 (`MemSlot16`) guarantees:

1. **DVI Video CDC Bridge (`projetos/PNR_INTEGRATED_AREA/board_probe.v` — `trinity_dvi_video_cdc`)**:
   - **Root cause:** `u_div_tmds` (`CLKDIV /5` on 213.75 MHz `dvi_fclk`) can lock onto any of 5 phases relative to `clk85m` (`0`, `4.678`, `9.357`, `14.035`, `18.713 ns`), and `slot_reset_n` resets `h_count` while `DviStayAlive` keeps `dvi_rgb_clk` running. In marginal/bad phases (`+2.339 ns` / `+4.678 ns`), `w_video_r/g/b` (`clk85m`) feeding directly into `TMDS8b10b_inst_*/sel_xnor` (4.0–4.3 ns combinational path in `dvi_rgb_clk`) caused TMDS channel glitches (solid green/blue lines extending into the right black border) and Channel 0 (Blue + HSYNC/VSYNC) HDMI sync drops (black screen blinking).
   - **Fix:** 4-slot lock-step ring buffer (`trinity_dvi_video_cdc`) packing `{hs, vs, de, r, g, b}` (27 bits) at exact half-rate (`clk85m / 2`, driven by a free-running `wr_half` toggle reset only on `reset_n2`, independent of `h_count[0]` and `slot_reset_n` — works for both V9968 and V9990). `rd_idx` locks once after `dvi_reset_n` via a 2-FF Gray-code synchronizer and free-runs in `dvi_rgb_clk`, driving `DVI_TX_Top` strictly from `dvi_rgb_clk` registers (`>= 15.4 ns` internal slack, no new SDC exceptions).
   - **Verification:** `integration_lab/dvi_video_cdc_tb.sv` sweeps all 5 `CLKDIV` phases × 2 pixel parities × jitter (+900 ps), passing 20/20 cases with `>= 47.95 ns` setup and `>= 29.24 ns` hold margin before slot overwrite.

2. **V9968 SCREEN 12 Sprite Mixing (`rtl/v9968/vdp_color_palette.v`)**:
   - **Root cause:** In SCREEN 12 (YJK), the YJK color pipeline outputs 4 dots later than sprites and overwrote the sprite-mixed color, making sprites invisible.
   - **Fix:** Delays sprite attributes by 4 dots when `reg_yjk_mode` is active, mixes sprites over YJK pixels in Sprite Mode 3, and uses `reg_backdrop_color` for the SCREEN 12 border.

## Measured Timing & Resources (`V85_R2`, `TIMING_OK`)
- `clk85m`: **85.951 MHz** (target ≥ 85.500 MHz)
- `clk42g`: **56.328 MHz** (target ≥ 42.750 MHz)
- `worst_other`: **+0.000 ns** (Setup/Hold TNS = `0.000 ns`; only the 4 gated `OSER10/RESET` endpoints remain, unchanged from V76–V84)
- CLS: **10,145 / 10,368** (98%), BSRAM: **43 / 46** (94%), DSP: **9 / 24** (38%)
- Validated on real hardware: Panasonic FS-A1ST (turbo R, R800) + MSX Pico+ (FM and OPL4) + WonderTANG 1.01c.

## How to Run
```bash
bash medir.sh
```
Flash to external flash (Tang Nano 20K removed from MSX, USB-C only):
```bash
openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v85.fs
```
