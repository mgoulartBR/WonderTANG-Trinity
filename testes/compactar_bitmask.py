from pathlib import Path
import re
src=Path('testes/bitmask_original.sv').read_text()
# Preserve every original table entry, not an approximation.
tables={}
for bpp in (2,4,8,16):
 mod=src.split(f'module T9990_BLIT_BITMASK_{bpp}BPP (',1)[1].split('endmodule',1)[0]
 width={2:4,4:3,8:2,16:1}[bpp]
 rows=re.findall(r"\d+'b([01_]+):\s*OUT\s*<=\s*32'b([01]+);",mod)
 tab={int(a.replace('_',''),2):v for a,v in rows}
 assert len(rows)==len(tab)==2**(2*width+1),(bpp,len(rows),len(tab))
 for v in tab.values():
  assert len(v)==32
  assert all(v[i:i+bpp] in ('0'*bpp,'1'*bpp) for i in range(0,32,bpp)),(bpp,v)
 tables[bpp]=tab

def lookup(d,c,o):
 out=[]
 for bpp,w in [(2,4),(4,3),(8,2),(16,1)]:
  m=(1<<w)-1
  c0=c if c<=m else 0
  addr=(d<<(2*w))|(c0<<w)|(o&m)
  out.append(tables[bpp][addr][::bpp])
 return ''.join(out)
# COUNT[4] implies zero in each original table, hence 512 addresses.
for d in range(2):
 for c in range(32):
  for o in range(16):
   assert lookup(d,c,o)==lookup(d,c if c<16 else 0,o)
rom=[]
for d in range(2):
 for c in range(16):
  for o in range(16):
   adr=(d<<8)|(c<<4)|o
   rom.append(f"            9'h{adr:03x}: OUT <= 30'b{lookup(d,c,o)};")
start=src.index('    logic [31:0] out_2bpp;')
end=src.index('    /***************************************************************',start)
rop=src[:start]+'''    wire [29:0] packed_mask;
    wire [31:0] out_2bpp, out_4bpp, out_8bpp, out_16bpp;
    T9990_BLIT_MASK_ROM u_packed (
        .CLK(CLK), .ADDR({DIX, (COUNT[4] ? 4'd0 : COUNT[3:0]), OFFSET}),
        .OUT(packed_mask)
    );
    genvar i;
    generate
        for(i=0;i<16;i=i+1) begin: unpack2
            assign out_2bpp[2*i+:2] = {2{packed_mask[14+i]}};
        end
        for(i=0;i<8;i=i+1) begin: unpack4
            assign out_4bpp[4*i+:4] = {4{packed_mask[6+i]}};
        end
        for(i=0;i<4;i=i+1) begin: unpack8
            assign out_8bpp[8*i+:8] = {8{packed_mask[2+i]}};
        end
        for(i=0;i<2;i=i+1) begin: unpack16
            assign out_16bpp[16*i+:16] = {16{packed_mask[i]}};
        end
    endgenerate

'''+src[end:src.index('endmodule',end)+len('endmodule')]+'''

// One 512x30 ROM: 16+8+4+2 one-bit-per-pixel lane masks.
// All four colour modes are available concurrently exactly as before.
module T9990_BLIT_MASK_ROM (
    input wire CLK,
    input wire [8:0] ADDR,
    output reg [29:0] OUT
) /* synthesis syn_romstyle="block_rom" */;
    always_ff @(posedge CLK) begin
        case(ADDR)
'''+ '\n'.join(rom)+'''
        endcase
    end
endmodule

`default_nettype wire
'''
Path('rtl/tiny9990/t9990_blit_bitmask.sv').write_text(rop)
print("512 packed entries; all 1024 input combinations verified")
