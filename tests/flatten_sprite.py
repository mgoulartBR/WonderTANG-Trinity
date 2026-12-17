"""Generate two Icarus-only models from the exact checked-in RTL.
Both use the same synchronous RAM model; no logic change to the DUT.
"""
from pathlib import Path
def flatten(path, module):
    s=Path(path).read_text()
    s=s[:s.index('module T9990_SPRITE_ATTRIBUTE')]
    s=s.replace('module T9990_SPRITE #(', f'module {module} #(')
    s=s.replace('T9990_REGISTER_IF.VDP   REG,','input wire [1:0] reg_dspm, input wire [3:0] reg_sgba, reg_csp,')
    s=s.replace('T9990_VDP_MEM_IF.VDP    MEM,','input wire mem_req, mem_ack, input wire [31:0] mem_dout, output reg [18:0] mem_addr,')
    for a,b in {'REG.DSPM':'reg_dspm','REG.SGBA':'reg_sgba','REG.CSP':'reg_csp',
                'MEM.REQ':'mem_req','MEM.ACK':'mem_ack','MEM.DOUT':'mem_dout','MEM.ADDR':'mem_addr',
                'T9990_REG::DSPM_BITMAP':"2'b10"}.items():
        s=s.replace(a,b)
    # v12 Icarus elaboration fixes. The modulo is identical in all
    # reachable accesses: upstream guard restricts v_num to 0 or 1.
    s=s.replace("{1'b0, v_num}","v_num").replace("{1'b0,v_num}","v_num")
    s=s.replace("cur_area[v_num]","cur_area[v_num % MAX_CUR_PLANE_COUNT]")
    assert 'REG.' not in s and 'MEM.' not in s and 'T9990_REG::' not in s
    return s
src=flatten('referencia/t9990_sprite_v06.sv','sprite_upstream_sim')
import sys
variant=sys.argv[1] if len(sys.argv)>1 else 'DUAL'
path='rtl/tiny9990/t9990_sprite_parallel_bram.sv' if variant=='PAR' else 'rtl/tiny9990/t9990_sprite.sv'
src+=flatten(path,'sprite_integrated_sim')
src+="""
// Read-first RAM with explicit forwarding identical to the RTL wrapper.
module T9990_SPRITE_ATTRIBUTE (
 input wire RESET_n, CLK, input wire [3:0] W_ADDR, input wire [31:0] W_DATA,
 input wire W_EN, input wire [3:0] R_ADDR, output reg [31:0] R_DATA
);
 reg [31:0] mem[0:15];
 always @(posedge CLK) begin
    if(W_EN) mem[W_ADDR]<=W_DATA;
    if(!RESET_n) R_DATA<=0;
    else if(W_EN && W_ADDR==R_ADDR) R_DATA<=W_DATA;
    else R_DATA<=mem[R_ADDR];
 end
endmodule
module T9990_SPRITE_PATTERN (
 input wire RESET_n, CLK, input wire [3:0] W_ADDR, input wire [63:0] W_DATA,
 input wire W_EN, input wire [3:0] R_ADDR, output reg [63:0] R_DATA
);
 reg [63:0] mem[0:15];
 always @(posedge CLK) begin
    if(W_EN) mem[W_ADDR]<=W_DATA;
    if(!RESET_n) R_DATA<=0;
    else R_DATA<=mem[R_ADDR];
 end
endmodule
`default_nettype wire
"""
Path('tests/sprite_integration_sim.sv').write_text(src)
