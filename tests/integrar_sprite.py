"""Replace only the render side of the v06 sprite module."""
from pathlib import Path
p=Path("referencia/t9990_sprite_v06.sv")
s=p.read_text()
a=s.index("    logic [63:0] view_pat")
b=s.index("    // 1クロックで",a)
c=s.index("    generate",b)
d=s.index("    logic spr_out_flag;",c)
e=s.index("    /***************************************************************",d)
f=s.index("endmodule",e)
# The original fetch FSM, copy counter and output flags are intact.
s=s[:a]+s[b:c]+s[d:e]+'''    // Trinity v0.13: four-bank compositor proven in v0.11/v0.12.
    // Copy and launch use the original clock edge. The resulting pixel
    // is consumed by T9990_PRIORITY on the following DCLK_EN edge.
    // PA/PRI/EOR are not stable within the four-cycle computation.
    wire [3:0] dual_lane = copy_count[3:0];
    wire dual_load = RESET_n && !DISABLE && !copy_count[4];
    wire dual_launch = RESET_n && !DISABLE && DCLK_EN && (spr_out_flag || cur_out_flag);
`ifdef SPR_ATR_USE_DPB
    wire [31:0] dual_attr = spr_atr_r_data;
`else
    wire [31:0] dual_attr = atr_buff[dual_lane];
`endif
`ifdef SPR_PAT_USE_DPB
    wire [63:0] dual_pat = spr_pat_r_data;
`else
    wire [63:0] dual_pat = pat_buff[dual_lane];
`endif
    wire [9:0] dual_x = copy_visible ?
        (dual_attr[25:16] + (IS_CUR ? 10'd32 : 10'd16)) : 10'd0;
    wire [77:0] dual_payload = {
        copy_visible ? dual_attr[31:30] : 2'b00,
        copy_visible ? dual_attr[29:28] : 2'b01,
        dual_x, dual_pat
    };
    wire dual_ready, dual_done, dual_conflict;
    wire [8:0] dual_pixel;
    sprite_banked_dual u_dual (
        .clk(CLK), .reset_n(RESET_n), .load(dual_load),
        .start(dual_launch), .cursor(cur_out_flag), .lane(dual_lane),
        .csp(REG.CSP), .valid(copy_visible), .payload(dual_payload),
        .ready(dual_ready), .done(dual_done), .pixel(dual_pixel),
        .conflict(dual_conflict)
    );
    assign {EOR, PRI, PA} = dual_pixel;

'''+s[f:]
# The external ports have a single continuous assignment instead of a register.
for sig in ("PA","PRI","EOR"):
    import re
    s,n=re.subn(r"output reg(\s+(?:\[[^\]]+\]\s+)?"+sig+r"\b)",r"output wire\1",s,count=1)
    assert n==1,sig
# A pre-existing conditional reference is no longer needed in the new path.
assert "view_pat" not in s and "spr_area" not in s
Path("rtl/tiny9990/t9990_sprite.sv").write_text(s)
