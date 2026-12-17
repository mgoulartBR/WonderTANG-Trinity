"""Generate attribute-BSRAM sprite variants, one with DUAL, one parallel.
The original algorithm remains in the reference source.
"""
from pathlib import Path
def modify(s):
    s=s.replace('//`define SPR_ATR_USE_DPB','`define SPR_ATR_USE_DPB')
    a=s.index('    reg [3:0]   spr_atr_r_addr;')
    b=s.index('`else\n    logic [31:0] atr_buff',a)
    s=s[:a]+'''    // 16x32 attribute store: single SDPB32, synchronous read with
    // lookahead. Fetch and copy share this port in successive phases.
    reg [3:0] spr_atr_r_addr;
    wire [31:0] spr_atr_r_data;
    reg [15:0] cur_attr_low;
    wire attr_sprite_write = RESET_n && !DISABLE && !FETCH_START &&
        fetch_attr && state != STATE_SPR_PAT_START &&
        state != STATE_CUR_PAT_START && state != STATE_OUT_INIT;
    wire attr_cursor_write = RESET_n && !DISABLE && !FETCH_START &&
        !fetch_attr && MEM.ACK && state == STATE_CUR_ATR_H;
    wire spr_atr_w_en = attr_sprite_write || attr_cursor_write;
    wire [3:0] spr_atr_w_addr = attr_sprite_write ? fetch_visible_count[3:0] : fetch_index[3:0];
    wire [31:0] spr_atr_w_data = attr_sprite_write ? MEM.DOUT :
      {cur_y_flag ? {MEM.DOUT[23:16], MEM.DOUT[7:0]} :
                    {MEM.DOUT[23:21], 1'b1, MEM.DOUT[19:16], MEM.DOUT[7:0]}, cur_attr_low};
    always_ff @(posedge CLK) begin
        if(RESET_n && !DISABLE && !FETCH_START && !fetch_attr &&
            MEM.ACK && state == STATE_CUR_ATR_L)
            cur_attr_low <= {MEM.DOUT[23:16], MEM.DOUT[7:0]};
    end
    // At the PAT_START edge, existing R_DATA contains slot zero.
    // At each pattern-completion edge, R_DATA contains the next slot.
    // At OUT_INIT, prefetch slot zero for the first copy edge.
    always_comb begin
        spr_atr_r_addr = 4'd0;
        if(!FETCH_START || DISABLE) begin
            case(state)
                STATE_SPR_PAT_START, STATE_CUR_PAT_START:
                    spr_atr_r_addr = DISABLE ? 4'd0 : 4'd1;
                STATE_SPR_PAT_L:
                    spr_atr_r_addr = fetch_index[3:0] + 4'd1;
                STATE_SPR_PAT_R, STATE_CUR_PAT:
                    if(MEM.ACK && !DISABLE)
                        spr_atr_r_addr = (fetch_remain == 0) ? 4'd0 : fetch_index[3:0] + 4'd2;
                    else
                        spr_atr_r_addr = fetch_index[3:0] + 4'd1;
                STATE_IDLE:
                    if(!copy_count[4]) spr_atr_r_addr = copy_count[3:0] + 4'd1;
                default: spr_atr_r_addr = 4'd0;
            endcase
        end else if(!copy_count[4]) begin
            // copy_count advances during disable in the reference.
            spr_atr_r_addr = copy_count[3:0] + 4'd1;
        end
    end
    T9990_SPRITE_ATTRIBUTE u_atr (
        .RESET_n, .CLK,
        .W_ADDR(spr_atr_w_addr), .W_DATA(spr_atr_w_data), .W_EN(spr_atr_w_en),
        .R_ADDR(spr_atr_r_addr), .R_DATA(spr_atr_r_data)
    );

'''+s[b:]
    # Preserve the v06 calculation (dormant upstream DPB branch omitted subtraction).
    s=s.replace('fetch_pat_line <= spr_atr_r_data[4:0];','fetch_pat_line <= VCNT[4:0] - spr_atr_r_data[4:0];')
    # Existing copy_count state stays in original source.
    a=s.index('    wire [15:0] dummy_0;',s.index('module T9990_SPRITE_ATTRIBUTE'))
    b=s.index('endmodule',a)
    s=s[:a]+'''    // Same primitive/configuration as the validated 32-bit pattern bank.
    wire [31:0] raw;
    reg fwd;
    reg [31:0] fwd_data;
    always @(posedge CLK) begin
        if(!RESET_n) fwd <= 1'b0;
        else begin
            fwd <= W_EN && W_ADDR == R_ADDR;
            if(W_EN && W_ADDR == R_ADDR) fwd_data <= W_DATA;
        end
    end
    assign R_DATA = fwd ? fwd_data : raw;
    SDPB ram32 (
        .DO(raw), .DI(W_DATA),
        .CLKA(CLK), .CEA(W_EN), .RESETA(!RESET_n),
        .CLKB(CLK), .CEB(1'b1), .RESETB(!RESET_n), .OCE(1'b1),
        .BLKSELA(3'b000), .BLKSELB(3'b000),
        .ADA({5'b00000,W_ADDR,1'b0,4'b1111}),
        .ADB({5'b00000,R_ADDR,5'b00000})
    );
    defparam ram32.READ_MODE = 1'b0;
    defparam ram32.BIT_WIDTH_0 = 32;
    defparam ram32.BIT_WIDTH_1 = 32;
    defparam ram32.BLK_SEL_0 = 3'b000;
    defparam ram32.BLK_SEL_1 = 3'b000;
    defparam ram32.RESET_MODE = "SYNC";
'''+s[b:]
    return s
for v,name in [('v13','t9990_sprite.sv'),('v06','t9990_sprite_parallel_bram.sv')]:
    s=modify(Path(f'referencia/t9990_sprite_{v}.sv').read_text())
    Path('rtl/tiny9990/'+name).write_text(s)
