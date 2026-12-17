from pathlib import Path
src=Path('testes/sprite90_v04.sv').read_text()
s=src.replace('    logic [63:0] view_pat[0:MAX_SPR_VIEW_COUNT-1];','    logic [63:0] view_pat[0:MAX_SPR_VIEW_COUNT-1];\n    logic view_valid[0:MAX_SPR_VIEW_COUNT-1];',1)
s=s.replace('    logic [4:0] copy_count;','    logic [4:0] copy_count;\n    wire copy_visible = copy_count < fetch_visible_count;',1)
a=s.index('            // 表示範囲内に入ったら X 座標値をシフト')
b=s.index('        end\n    endgenerate',a)
old=s[a:b]
new='''            // Trinity v0.5: the pattern has no reset or blanking mux across
            // 64 bits. A single validity bit masks the visible nibble.
            // Inactive patterns may contain arbitrary values, never rendered.
            always_ff @(posedge CLK) begin
                if(RESET_n && !DISABLE) begin
                    if({1'b0, v_num} == copy_count)
                        view_pat[v_num] <= curr_copy_pat;
                    else if(DCLK_EN && spr_out_flag) begin
                        if(spr_area[v_num]) view_pat[v_num] <= {view_pat[v_num][59:0],4'b0000};
                    end
                    else if(DCLK_EN && cur_out_flag && v_num < MAX_CUR_PLANE_COUNT) begin
                        if(cur_area[v_num]) view_pat[v_num] <= {view_pat[v_num][62:0],1'b0};
                    end
                end
            end
            always_ff @(posedge CLK or negedge RESET_n) begin
                if(!RESET_n) view_valid[v_num] <= 0;
                else if(!DISABLE && {1'b0,v_num} == copy_count)
                    view_valid[v_num] <= copy_visible;
            end

'''+old
for line in ['                    view_pat[v_num] <= 0;\n','                        view_pat[v_num] <= 0;\n','                        view_pat[v_num] <= curr_copy_pat;\n','                    if(spr_area[v_num]) view_pat[v_num] <= {view_pat[v_num][64-4-1:0], 4\'b0000};\n','                    if(cur_area[v_num]) view_pat[v_num] <= {view_pat[v_num][64-1-1:0], 1\'b0};\n']:
 old=old.replace(line,'')
old=old.replace('if(v_num >= fetch_visible_count)','if(!copy_visible)')
# Use the new two processes and the old attributes/coordinate process only.
new=new[:new.index('            // 表示範囲内に入ったら X 座標値をシフト')]+old
s=s[:a]+new+s[b:]
s=s.replace('assign spr_clr[s_num] = view_pat[s_num][64-1:64-4];','assign spr_clr[s_num] = view_valid[s_num] ? view_pat[s_num][63:60] : 4\'d0;')
s=s.replace('&& view_pat[c_num][63];','&& view_valid[c_num] && view_pat[c_num][63];')
s=s.replace('assign cur_pset[c_num] = view_pat[c_num][63] &&','assign cur_pset[c_num] = view_valid[c_num] && view_pat[c_num][63] &&')
Path('rtl/tiny9990/t9990_sprite.sv').write_text(s)
