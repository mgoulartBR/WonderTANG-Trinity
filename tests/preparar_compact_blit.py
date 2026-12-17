from pathlib import Path
import re
ref=Path("referencia/t9990_blit_v40.sv").read_text()
src=Path("rtl/tiny9990/t9990_blit.sv").read_text()
bref=Path("referencia/t9990_bitmap_v40.sv").read_text()
bsrc=Path("rtl/tiny9990/t9990_bitmap.sv").read_text()
constants=Path("rtl/tiny9990/t9990_port.sv").read_text()
def flat(s):
    for n,v in re.findall(r"localparam\s+\[1:0\]\s+(CLRM_\w+)\s*=\s*(2'b[01]+)",constants):
        s=s.replace('T9990_REG::'+n,v)
    return s
a=ref.index('        else if(state == STATE_LOGOP) begin')
b=ref.index('            state <= STATE_DST_WRITE;',a)
oldmerge=ref[a:b].split('\n',1)[1].replace('REG.TP','TP').replace('WRT_DATA <=','old_merge =')
a=ref.index('            case (ENQUEUE_SHIFT)')
b=ref.index('            endcase',a)+len('            endcase')
oldshift=ref[a:b].replace('ENQUEUE_DATA <=','old_shift =')
newshift=re.search(r'ENQUEUE_DATA <= ENQUEUE_DATA << .*?;',src).group().replace('ENQUEUE_DATA <=','new_shift =')
def block(s):
    a=s.index('module T9990_BITMAP_BUFFER')
    x=s.index('    always_ff @(posedge CLK)',a)
    y=s.index('    always_ff @(posedge CLK)',x+1)
    return s[x:y]
newwires=bsrc[bsrc.index('    wire [3:0] pixel_lane'):bsrc.index('    always_ff @(posedge CLK)',bsrc.index('    wire [3:0] pixel_lane'))]
merge=src[src.index('module T9990_BLIT_MERGE'):src.index('`default_nettype wire',src.index('module T9990_BLIT_MERGE'))]
out=merge+'''
module compact_blit_tb;
reg CLK=0;
always #5 CLK=~CLK;
reg [1:0] DST_CLRM, CLRM;
reg TP, DISABLE;
reg [31:0] masked_src_data_le,bit_mask_le,LOGOP,DST_DATA,ENQUEUE_DATA,r_data;
reg [3:0] ENQUEUE_SHIFT;
reg [4:0] R_POS;
reg [31:0] old_merge,old_shift,new_shift;
wire [31:0] new_merge;
reg [15:0] old_pixel,new_pixel;
T9990_BLIT_MERGE dut(DST_CLRM,TP,masked_src_data_le,bit_mask_le,LOGOP,DST_DATA,new_merge);
always @* begin
'''+oldmerge+'\n'+oldshift+'\n'+newshift+'''
end
'''+block(bref).replace('R_DATA','old_pixel')+newwires+block(bsrc).replace('R_DATA','new_pixel')+'''
integer i,j;
initial begin
 for(i=0;i<200000;i=i+1) begin
  @(negedge CLK);
  DST_CLRM=i%4; CLRM=i%4; TP=(i/4)%2; ENQUEUE_SHIFT=(i/8)%16;
  R_POS=(i/128)%32; DISABLE=(i/4096)%2;
  bit_mask_le=$random; DST_DATA=$random; LOGOP=$random;
  ENQUEUE_DATA=$random; r_data=$random;
  // Sparse and dense pixel patterns, including single nonzero bits.
  case(i%5)
   0:masked_src_data_le=0;
   1:masked_src_data_le=(32'b1<<(i%32))&bit_mask_le;
   2:masked_src_data_le=$random & $random & bit_mask_le;
   3:masked_src_data_le=32'hffffffff & bit_mask_le;
   4:masked_src_data_le=$random & bit_mask_le;
  endcase
  @(posedge CLK); #1;
  if(old_merge!==new_merge||old_shift!==new_shift||old_pixel!==new_pixel)
   $fatal(1,"mismatch i=%0d merge=%h/%h shift=%h/%h pixel=%h/%h",i,old_merge,new_merge,old_shift,new_shift,old_pixel,new_pixel);
 end
 $display("PASS COMPACT_BLIT_RTL cases=%0d",i);$finish;
end
endmodule
'''
Path("resultados/compact_blit_tb.sv").write_text(flat(out))
