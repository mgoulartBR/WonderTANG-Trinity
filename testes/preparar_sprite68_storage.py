from pathlib import Path
import re
for opt in [False,True]:
 src=Path('rtl/v9968/vdp_sprite_makeup_pixel.v' if opt else 'testes/sprite68_original.v').read_text()
 name='sprite68_storage_'+('opt' if opt else 'gold')
 s=f'''module {name}(
input wire clk, reset_n, reg_sprite_mode3, pattern_left_en, pattern_right_en, color_plane_x_en,
input wire [3:0] makeup_plane, palette_set,
input wire [31:0] pattern,
input wire [7:0] color, info_mgx,
input wire [9:0] plane_x,
output wire [1503:0] probe
);
wire [7:0] w_read_pattern12;
'''
 if not opt:
  s+='\n'.join(re.findall(r'^\s*reg\s+\[(?:63:0|11:0|9:0|7:0)\]\s+ff_(?:pattern|color|x|mgx)\d+;',src,flags=re.M))+'\n'
 start=src.index('assign w_read_pattern12')
 end=src.index('//\tControl signals',start)
 s+=src[start:end]+'\n'
 for i in range(16):
  expr= (f'{{valid3[{i}] ? pat3[{i}] : 32\'d0,valid2[{i}] ? pat2[{i}] : 16\'d0,valid1[{i}] ? pat1[{i}] : 8\'d0,valid0[{i}] ? pat0[{i}] : 8\'d0,valid_attr[{i}] ? attr[{i}] : 30\'d0}}' if opt else f'{{ff_pattern{i},ff_color{i},ff_x{i},ff_mgx{i}}}')
  s+=f'assign probe[{i}*94 +: 94] = {expr};\n'
 s+='endmodule\n'
 Path('testes/'+name+'.v').write_text(s)
