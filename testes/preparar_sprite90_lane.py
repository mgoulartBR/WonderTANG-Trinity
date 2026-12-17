from pathlib import Path
for opt in [False,True]:
 src=Path('rtl/tiny9990/t9990_sprite.sv' if opt else 'testes/sprite90_v04.sv').read_text()
 tag='opt' if opt else 'gold'
 start=src.index('            // Trinity v0.5:' if opt else '            // 表示範囲内に入ったら X 座標値をシフト')
 end=src.index('        end\n    endgenerate',start)
 block=src[start:end].replace('[v_num]','').replace('always_ff @(posedge CLK or negedge RESET_n)','always @(posedge CLK)').replace('always_ff','always')
 for lane in (0,2):
  s=f'''module sprite90_lane{lane}_{tag}(
input CLK, RESET_n, DISABLE, DCLK_EN, spr_out_flag, cur_out_flag, IS_CUR,
input [4:0] copy_count, fetch_visible_count,
input [63:0] curr_copy_pat,
input [31:0] curr_copy_atr,
output wire [77:0] probe
);
localparam [3:0] v_num = {lane};
localparam MAX_CUR_PLANE_COUNT=2;
wire copy_visible = copy_count < fetch_visible_count;
reg [63:0] view_pat;
reg [9:0] view_x;
reg [1:0] view_pri,view_sc;
reg view_valid;
wire spr_area = view_x[9:4]==0;
wire cur_area = view_x[9:5]==0;
'''+block+f'''\nassign probe = {{{"view_valid ? view_pat : 64'd0" if opt else "view_pat"},view_x,view_pri,view_sc}};
endmodule
'''
  Path(f'testes/sprite90_lane{lane}_{tag}.v').write_text(s)
