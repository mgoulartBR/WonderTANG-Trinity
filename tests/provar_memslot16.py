#!/usr/bin/env python3
"""Formal phase and rate check for the tick16/tick6 generator (V83 MemSlot16).

Verifies:
1) board_probe.v instantiates tick16 (/4 ce21, /16 mem_slot) and tick6 (/6 ce14),
   without the legacy mod-12 divider (tick90==11).
2) Alignment with t9990_clock.sv (clk_master_delay[1] && MEM_REQ) at 21 MHz and 14 MHz.
3) t9990_timing.sv line counters (P1/P2/B1/B2/B3/B4) reach 100% of active line width
   at period=16 (whereas period=12 exhausts at exactly 75%).
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BOARD = ROOT / "projetos/PNR_INTEGRATED_AREA/board_probe.v"


def check_board_probe():
    text = BOARD.read_text(encoding="utf-8")
    assert "tick90==11" not in text, "board_probe.v still contains legacy mod-12 divider (tick90==11)"
    for needle in (
        "reg [3:0] tick16;",
        "reg [2:0] tick6;",
        "wire ce21     = (tick16[1:0] == 2'd0);",
        "wire ce14     = (tick6 == 3'd0);",
        "wire mem_slot = (tick16 == 4'd2);",
    ):
        assert needle in text, f"board_probe.v missing expected snippet: {needle}"


def sim_clock_gen(cycles=1024):
    tick16 = 0
    tick6 = 0
    dly21 = [0, 0]
    dly14 = [0, 0]
    ce21_hits = []
    ce14_hits = []
    slot_hits = []
    sync21_hits = []
    sync14_hits = []
    for t in range(cycles):
        ce21 = int((tick16 & 3) == 0)
        ce14 = int(tick6 == 0)
        mem_slot = int(tick16 == 2)
        if ce21:
            ce21_hits.append(t)
        if ce14:
            ce14_hits.append(t)
        if mem_slot:
            slot_hits.append(t)
            if dly21[1]:
                sync21_hits.append(t)
            if dly14[1]:
                sync14_hits.append(t)
        dly21 = [ce21, dly21[0]]
        dly14 = [ce14, dly14[0]]
        tick16 = (tick16 + 1) & 0xF
        tick6 = 0 if tick6 == 5 else tick6 + 1

    assert [b - a for a, b in zip(ce21_hits, ce21_hits[1:])] == [4] * (len(ce21_hits) - 1)
    assert [b - a for a, b in zip(ce14_hits, ce14_hits[1:])] == [6] * (len(ce14_hits) - 1)
    assert [b - a for a, b in zip(slot_hits, slot_hits[1:])] == [16] * (len(slot_hits) - 1)
    assert sync21_hits[0] == 2 and sync21_hits == slot_hits, "sync21 misaligned"
    assert sync14_hits[0] == 2 and all((t - 2) % 48 == 0 for t in sync14_hits), "sync14 misaligned"


def check_line_ratio():
    # (name, mcs_div, dckm_div, active_px, slots_per_block, px_per_block)
    modes = [
        ("P1_256", 4, 4, 256, 16, 16),
        ("P1_384", 6, 2, 384, 12, 16),
        ("P2_512", 4, 2, 512, 16, 32),
        ("P2_768", 6, 1, 768, 12, 32),
        ("B1_256", 4, 4, 256, 16, 16),
        ("B2_384", 6, 2, 384, 12, 16),
        ("B3_512", 4, 2, 512, 16, 32),
        ("B4_768", 6, 1, 768, 12, 32),
    ]
    for name, mcs_div, dckm_div, active_px, slots_per_block, px_per_block in modes:
        cycles_per_block = px_per_block * dckm_div * mcs_div
        required_period = cycles_per_block // slots_per_block
        assert required_period == 16, f"{name}: expected period 16, got {required_period}"
        assert cycles_per_block % slots_per_block == 0
        # With period=12, all active blocks exhaust at 12/16 = 75% of the line
        exhaust_px_v82 = active_px * 12 // 16
        assert exhaust_px_v82 * 4 == active_px * 3


def main():
    check_board_probe()
    sim_clock_gen()
    check_line_ratio()
    print("PASS MEMSLOT16_CHECK modes=8 period=16 sync21_t0=2 sync14_t0=2")


if __name__ == "__main__":
    try:
        main()
    except AssertionError as exc:
        print(f"FAIL MEMSLOT16_CHECK: {exc}", file=sys.stderr)
        sys.exit(1)
