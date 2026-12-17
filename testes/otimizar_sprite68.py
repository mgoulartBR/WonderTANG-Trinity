from pathlib import Path
import re
root=Path(__file__).resolve().parent.parent
s=(root/'testes/sprite68_original.v').read_text()
# Only storage and selects change: four separate write groups preserve partial writes
# across mode switches and separate left/right patterns.
s=re.sub(r'^\s*reg\s+\[(?:63:0|11:0|9:0|7:0)\]\s+ff_(?:pattern|color|x|mgx)\d+;\n','\n',s,flags=re.M)
start=s.index('\talways @( posedge clk ) begin',s.index('assign w_read_pattern12'))
end=s.index('\t// --------------------------------------------------------------------\n\t//\tControl signals',start)
s=s[:start]+'''    // Trinity v0.4: 16 entries with independent write/read addresses.
    // SSRAM contents are not reset: validity masks reproduce the original
    // synchronous reset to zero, including partially written patterns.
    reg [7:0]  pat0 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [7:0]  pat1 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [15:0] pat2 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [31:0] pat3 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [29:0] attr [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [15:0] valid0, valid1, valid2, valid3, valid_attr;
    wire left_wr = reset_n && pattern_left_en;
    wire right_wr = reset_n && !pattern_left_en && pattern_right_en;
    wire we0 = left_wr;
    wire we1 = (left_wr && reg_sprite_mode3) || (right_wr && !reg_sprite_mode3);
    wire we2 = left_wr && reg_sprite_mode3;
    wire we3 = right_wr && reg_sprite_mode3;
    wire wea = reset_n && color_plane_x_en;
    always @(posedge clk) begin
        if (we0) pat0[makeup_plane] <= reg_sprite_mode3 ? pattern[7:0] : w_read_pattern12;
        if (we1) pat1[makeup_plane] <= reg_sprite_mode3 ? pattern[15:8] : w_read_pattern12;
        if (we2) pat2[makeup_plane] <= pattern[31:16];
        if (we3) pat3[makeup_plane] <= pattern;
        if (wea) attr[makeup_plane] <= {palette_set, color, plane_x, info_mgx};
        if (!reset_n) begin
            valid0 <= 0; valid1 <= 0; valid2 <= 0; valid3 <= 0; valid_attr <= 0;
        end else begin
            if (we0) valid0[makeup_plane] <= 1'b1;
            if (we1) valid1[makeup_plane] <= 1'b1;
            if (we2) valid2[makeup_plane] <= 1'b1;
            if (we3) valid3[makeup_plane] <= 1'b1;
            if (wea) valid_attr[makeup_plane] <= 1'b1;
        end
    end

'''+s[end:]
for name in ['w_color','w_x','w_mgx','w_pattern']:
 s,n=re.subn(r'\tassign '+name+r'\s*= func_\w+\(\s*.*?\n\t\);','',s,count=1,flags=re.S);assert n==1,name
s=s.replace('//\tw_sub_phase: 0\n\t// --------------------------------------------------------------------','//\tw_sub_phase: 0\n\t// --------------------------------------------------------------------\n',1)
idx=s.index('\tassign w_offset_x')
s=s[:idx]+'''    wire [3:0] read_attr = ff_current_plane[3:0];
    wire [29:0] attr_data = valid_attr[read_attr] ? attr[read_attr] : 30'd0;
    assign {w_color,w_x,w_mgx} = attr_data;
    wire [3:0] read_pat = ff_current_plane3[3:0];
    assign w_pattern = {
        valid3[read_pat] ? pat3[read_pat] : 32'd0,
        valid2[read_pat] ? pat2[read_pat] : 16'd0,
        valid1[read_pat] ? pat1[read_pat] : 8'd0,
        valid0[read_pat] ? pat0[read_pat] : 8'd0
    };

'''+s[idx:]
# Remove now unused selector helpers except 2bit (used elsewhere).
for name in ['func_word_selector','func_byte_selector','func_12bit_selector','func_10bit_selector']:
 s,n=re.subn(r'\tfunction \[\d+:0\] '+name+r'\(.*?\tendfunction\n','',s,count=1,flags=re.S);assert n==1
assert not re.search(r'ff_(pattern|color|x|mgx)\d+',s)
(root/'rtl/v9968/vdp_sprite_makeup_pixel.v').write_text(s)
