from pathlib import Path
import re
base=Path('referencia/geo3d_engine_v38.v').read_text()
new=Path('rtl/geo3d/geo3d_engine.v').read_text()
def wires(s,names):
    return '\n'.join(re.search(r'^    wire[^;\n]*\b'+n+r'\s*=.*?;',s,re.M|re.S).group() for n in names)
# The actual production wire declarations, not a manually copied formula.
out="""module geo_interval_tb;
reg signed [16:0] eya,eyb,ycur,fymin_r,fymax_r,hm1;
"""
out+=wires(base,['ylo','yhi','cymin','cymax'])+'\n'
out+=wires(new,['edge_on_row','clip_y_empty'])+'\n'
out+="""
integer i;
initial begin
 for(i=0;i<200000;i=i+1) begin
    eya=$random; eyb=$random; ycur=$random;
    fymin_r=$random; fymax_r=$random; hm1=$random;
    if(i%11==0) begin eya=0; fymin_r=0; end
    if(i%13==0) begin eyb=0; fymax_r=0; end
    if(i%17==0) begin ycur=0; hm1=0; end
    #1;
    if(edge_on_row !== ((ycur>=ylo)&&(ycur<=yhi)))
        $fatal(1,"edge mismatch %d",i);
    if(clip_y_empty !== (cymin>cymax))
        $fatal(1,"clip mismatch %d",i);
 end
 $display("PASS GEO_INTERVAL_RTL cases=%0d",i);
 $finish;
end
endmodule
"""
Path('resultados/geo_interval_tb.sv').write_text(out)
