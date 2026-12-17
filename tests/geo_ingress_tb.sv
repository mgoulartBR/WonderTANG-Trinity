`timescale 1ns/1ps
module geo_ingress_tb;
reg clk=0;always #5 clk=~clk;
reg rst=1,sel=0,wr=0,rd=0;
reg [7:0] din=0;
reg ce=0;
wire [7:0] go,do_,gp,dp,gs,ds,gd,dd;
wire gw,dw,gb,db;
wire [5:0] gn,dn;
geo3d_engine_gold #(.AW(10)) gold(clk,rst,sel,wr,rd,din,go,gw,gn,gd,ce,gb,gp,gs);
geo3d_engine #(.AW(10)) dut(clk,rst,sel,wr,rd,din,do_,dw,dn,dd,ce,db,dp,ds);
integer seed=345672, cycles=0, errors=0, verts=0,edges=0,faces=0,textures=0,commands=0;
integer i,j,k,m,n,mode,idx,base,prior,timeout;
integer search_cycles=0,bisect_cycles=0,light_cycles=0;
integer heap_down=0,heap_next=0,heap_writes=0;
reg [7:0] startreg;
always @(negedge clk) ce <= (cycles%19)<3;
task fail(input integer kind);
begin errors=errors+1;if(errors<=15)$display("DIFF kind=%0d cycle=%0d idx=%h st=%d",kind,cycles,gold.widx,gold.st);end
endtask
always @(posedge clk) begin
 #1;cycles=cycles+1;
 if(!rst) begin
  if({gold.vwe,gold.ewe,gold.fwe,gold.twe} !== {dut.vwe,dut.ewe,dut.fwe,dut.twe})fail(1);
  if(gold.vwe)begin verts=verts+1;if({gold.vwa,gold.vwd} !== {dut.vwa,dut.vwd})fail(2);end
  if(gold.ewe)begin edges=edges+1;if({gold.ewa,gold.ewd} !== {dut.ewa,dut.ewd})fail(3);end
  if(gold.fwe)begin faces=faces+1;if({gold.fwa,gold.fwd} !== {dut.fwa,dut.fwd})fail(4);end
  if(gold.twe)begin textures=textures+1;if({gold.twa,gold.twd} !== {dut.twa,dut.twd})fail(5);end
  if({gold.vaddr_w,gold.eaddr_w,gold.faddr_w,gold.taddr_w} !== {dut.vaddr_w,dut.eaddr_w,dut.faddr_w,dut.taddr_w})fail(6);
  if({go,gp,gs,gb,gw,gold.st} !== {do_,dp,ds,db,dw,dut.st})fail(7);
  if(gold.st==15 || gold.st==17 || gold.st==20)
   if({gold.ca,gold.cb} !== {dut.ca,dut.cb})fail(19);
  if(gold.st==16)begin
   search_cycles=search_cycles+1;
   if({gold.clo,gold.chi} !== {dut.clo,dut.chi})fail(20);
  end
  if(gold.st==18)bisect_cycles=bisect_cycles+1;
  if(gold.st==24 || gold.st==25)begin
   light_cycles=light_cycles+1;
   if(gold.lacc !== dut.sacc[35:0])fail(21);
   if(gold.st==25 && {gold.ma,gold.mb} !== {dut.ma,dut.mb})fail(22);
  end
  if(gold.st==33 || gold.st==57)begin
   if(gold.zkey !== dut.zkey)fail(25);
   if(gold.fymin !== dut.fymin_r || gold.fymax !== dut.fymax_r)fail(26);
   if((|(gold.vfl[0]|gold.vfl[1]|gold.vfl[2]|gold.vfl[3])) !== dut.bad_vertex)fail(27);
  end
  if(gold.swe !== dut.swe)fail(29);
  if(gold.swe)begin
   heap_writes=heap_writes+1;
   if({gold.swa,gold.swd} !== {dut.swa,dut.swd})fail(30);
  end
  if(gold.st==89)begin
   heap_down=heap_down+1;
   if(gold.hbefore(gold.hbest,gold.hent) !== dut.hmove)fail(31);
   if(dut.hmove)heap_next=heap_next+1;
  end
  if(gw)begin commands=commands+1;if({gn,gd} !== {dn,dd})fail(8);end
 end
end
task put(input bit s,input [7:0] d);
begin @(negedge clk);sel=s;din=d;wr=1;rd=0;end endtask
task idle;
begin @(negedge clk);wr=0;rd=0;end endtask
task reg8(input [7:0] a,input [7:0] d);
begin put(0,a);put(1,d);end endtask
task word16(input [15:0] d);
begin put(1,d[7:0]);put(1,d[15:8]);end endtask
task vertex(input [15:0] x,y,z);
begin word16(x);word16(y);word16(z);end endtask
task put_edge(input [9:0] a,b);
begin put(1,a[7:0]);put(1,b[7:0]);put(1,{4'd0,b[9:8],a[9:8]});end endtask
// Face stream in extended format, four 10-bit indices.
task face(input [9:0] a,b,c,d,input [7:0] color);
begin
 put(1,a[7:0]);put(1,b[7:0]);put(1,c[7:0]);put(1,d[7:0]);
 put(1,{d[9:8],c[9:8],b[9:8],a[9:8]});
 word16(0);word16(0);word16(16'hc000);put(1,color);
end endtask
task run_case(input [7:0] ctrl,input integer want_draw);
integer before_cmd,waited;
begin
 before_cmd=commands;
 reg8(8'h48,ctrl);idle;
 waited=0;
 while(!gb && waited<20)begin idle;waited=waited+1;end
 if(!gb)fail(9);
 waited=0;
 while(gb && waited<500000)begin idle;waited=waited+1;end
 if(gb || commands==before_cmd || gold.cnt_draw !== want_draw[15:0])begin
  $display("BAD RUN ctrl=%h timeout=%0d draw=%0d expected=%0d commands=%0d",ctrl,waited,gold.cnt_draw,want_draw,commands-before_cmd);fail(10);
 end
 $display("RUN ctrl=%h draw=%0d skipped=%0d culled=%0d cmdbytes=%0d",ctrl,gold.cnt_draw,gold.cnt_skip,gold.cnt_cull,commands-before_cmd);
end endtask
initial begin
 repeat(4)@(negedge clk);rst=0;
 // Full 1024-entry uploads, including wrap, in extended mode.
 reg8(8'h6f,1);
 for(i=0;i<4;i=i+1)begin
  case(i)0:n=6;1:n=3;2:n=12;3:n=8;endcase
  put(0,8'h50+i);
  for(j=0;j<1026*n;j=j+1)put(1,$random(seed));
 end
 idle;idle;
 for(j=0;j<1024;j=j+1)begin
  if(gold.vmem[j]!==dut.vmem[j])fail(11);
  if(gold.emem[j]!==dut.emem[j])fail(12);
  if(gold.fmem[j]!==dut.fmem[j])fail(13);
  if(gold.tmem[j]!==dut.tmem[j])fail(14);
 end
 // Legacy and extended streams with aborts, randomized pointers and bursts.
 for(i=0;i<3000;i=i+1)begin
  mode=$random(seed)&1;reg8(8'h6f,mode);
  idx=$random(seed)&3;
  case(idx)
   0:begin reg8(8'h40,$random(seed));reg8(8'h68,$random(seed));end
   1:begin reg8(8'h41,$random(seed));reg8(8'h69,$random(seed));end
   2:begin reg8(8'h58,$random(seed));reg8(8'h6c,$random(seed));end
   3:begin reg8(8'h65,$random(seed));reg8(8'h6e,$random(seed));end
  endcase
  put(0,8'h50+idx);
  n=($random(seed)&31);
  for(j=0;j<n;j=j+1)put(1,$random(seed));
  if(i%19==0)begin idle;@(negedge clk);rd=1;sel=0;end
  if(i%131==0)begin idle;rst=1;idle;rst=0;end
 end
 idle;idle;
 for(j=0;j<1024;j=j+1)begin
  if(gold.vmem[j]!==dut.vmem[j])fail(15);
  if(gold.emem[j]!==dut.emem[j])fail(16);
  if(gold.fmem[j]!==dut.fmem[j])fail(17);
  if(gold.tmem[j]!==dut.tmem[j])fail(18);
 end
 // Known geometry in upper half of RAM: identity transform, square
 // clockwise in screen coordinates. Two faces with equal depth exercise heap.
 idle;rst=1;idle;rst=0;
 reg8(8'h6f,1);
 put(0,0);
 for(i=0;i<9;i=i+1)word16(i%4==0?16'h4000:0);
 reg8(8'h40,0);reg8(8'h68,2);
 put(0,8'h50);
 vertex(-16,16,128);vertex(16,16,128);vertex(16,-16,128);vertex(-16,-16,128);
 reg8(8'h41,0);reg8(8'h69,2);
 put(0,8'h51);put_edge(512,513);put_edge(513,514);put_edge(514,515);put_edge(515,512);
 reg8(8'h58,0);reg8(8'h6c,2);
 put(0,8'h52);face(512,513,514,515,8'h18);face(512,513,514,515,8'h90);
 reg8(8'h65,0);reg8(8'h6e,2);
 put(0,8'h53);
 for(i=0;i<2;i=i+1)begin
  put(1,0);put(1,0);put(1,15);put(1,0);
  put(1,15);put(1,15);put(1,0);put(1,15);
 end
 reg8(8'h54,0);reg8(8'h55,2);reg8(8'h66,0);reg8(8'h67,2);
 reg8(8'h56,0);reg8(8'h57,2);reg8(8'h42,4);reg8(8'h43,4);reg8(8'h59,2);
 run_case(1,4);run_case(3,2);run_case(7,2);
 // Nontrivial lighting and transform; preserve screen winding.
 put(0,0);
 for(i=0;i<9;i=i+1)word16(i%4==0?16'h4000:((i==1)?16'h1000:((i==3)?16'hf800:0)));
 put(0,8'h5a);word16(16'h1000);word16(16'he000);word16(16'hc800);
 run_case(3,2);run_case(7,2);
 // Different depths and Y ranges, plus a near-plane rejected face.
 put(0,0);
 for(i=0;i<9;i=i+1)word16(i%4==0?16'h4000:0);
 reg8(8'h40,4);reg8(8'h68,2);put(0,8'h50);
 vertex(-32,32,256);vertex(32,32,256);vertex(32,-16,256);vertex(-32,-16,256);
 vertex(0,0,1);
 reg8(8'h58,1);reg8(8'h6c,2);put(0,8'h52);
 face(516,517,518,519,8'h90);face(512,513,520,515,8'h24);
 reg8(8'h42,9);reg8(8'h59,3);
 run_case(3,2);run_case(7,2);
 if(gold.cnt_skip!==16'd1)fail(28);
 // Larger heap with tied and different depths; both child branches
 // become reachable and moved entries must preserve depth/id order.
 reg8(8'h58,0);reg8(8'h6c,2);put(0,8'h52);
 for(i=0;i<7;i=i+1)begin
  if(i%3==1) face(516,517,518,519,8'h30+i);
  else face(512,513,514,515,8'h30+i);
 end
 reg8(8'h59,7);
 run_case(3,7);
 if(heap_down==0 || heap_next==0 || heap_writes==0)fail(32);
 $display("HEAP COVERAGE down=%0d move=%0d writes=%0d",heap_down,heap_next,heap_writes);
 // Restore identity; exercise both-endpoint, single-endpoint and trivial rejection.
 put(0,0);
 for(i=0;i<9;i=i+1)word16(i%4==0?16'h4000:0);
 reg8(8'h40,0);reg8(8'h68,2);put(0,8'h50);
 vertex(-80,0,128);vertex(80,0,128);vertex(0,80,128);vertex(0,-80,128);
 vertex(0,0,128);vertex(-90,10,128);vertex(300,0,128);
 reg8(8'h41,0);reg8(8'h69,2);put(0,8'h51);
 put_edge(512,513);put_edge(514,515);put_edge(512,516);put_edge(516,514);put_edge(512,517);put_edge(517,518);
 reg8(8'h42,7);reg8(8'h43,6);
 run_case(1,5);
 if(gold.cnt_cull!==16'd1)fail(23);
 if(search_cycles==0 || bisect_cycles==0 || light_cycles==0)fail(24);
 $display("COVERAGE search=%0d bisect=%0d lighting=%0d",search_cycles,bisect_cycles,light_cycles);
 // Read counters and other public registers.
 for(i=0;i<128;i=i+1)begin
  put(0,i);@(negedge clk);sel=1;wr=0;rd=1;idle;
 end
 idle;
 $display("GEO SUMMARY cycles=%0d vertices=%0d edges=%0d faces=%0d textures=%0d command_bytes=%0d errors=%0d",cycles,verts,edges,faces,textures,commands,errors);
 if(errors)$fatal(1,"Geo ingress mismatch");
 $display("PASS GEO_INGRESS");
 $finish;
end
endmodule
