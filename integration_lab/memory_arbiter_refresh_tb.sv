`timescale 1ns/1ps
module memory_arbiter_refresh_tb;
reg clk=0; always #5 clk=~clk;
wire clk_sdram=~clk;
reg reset_n=0,mode90_req=0,switch_safe=0;
wire mode90,legacy_missed;
reg legacy_valid=0,legacy_refresh=0,legacy_write=0;
reg [15:0] legacy_word=0;
reg [31:0] legacy_data=0;
reg [3:0] legacy_mask=15;
wire legacy_rvalid;
wire [31:0] legacy_rdata;
reg oe_n=1,we_n=1,rfsh_n=1;
reg [18:0] addr=0;
reg [31:0] din=0;
reg [2:0] size=0;
wire ack_n;
wire [31:0] dout;
wire req90_valid,req90_ready,req90_refresh,req90_write,req90_burst2,done90;
wire [20:0] req90_word;
wire [31:0] req90_data0,req90_data1,rdata90_0,rdata90_1;
wire [3:0] req90_mask0,req90_mask1;
wire backend_ready,backend_done,backend_rvalid,backend_valid,backend_refresh,backend_write,backend_burst2;
wire [20:0] backend_word;
wire [31:0] backend_data0,backend_data1,backend_rdata0,backend_rdata1;
wire [3:0] backend_mask0,backend_mask1;
wire idle90=ack_n;
trinity_memory_arbiter arb(.*);
vram90_refresh_adapter a90(.clk(clk),.reset_n(reset_n),.oe_n(oe_n),.we_n(we_n),.rfsh_n(rfsh_n),
 .addr(addr),.din(din),.size(size),.ack_n(ack_n),.dout(dout),
 .req_valid(req90_valid),.req_ready(req90_ready),.req_word(req90_word),.req_write(req90_write),
 .req_refresh(req90_refresh),.req_burst2(req90_burst2),.req_data0(req90_data0),.req_data1(req90_data1),
 .req_mask0(req90_mask0),.req_mask1(req90_mask1),.done(done90),.rdata0(rdata90_0),.rdata1(rdata90_1));
// Cycle-accurate comparison with v54 adapter on the SAME physical-model
// backend. The gold adapter issues no requests; its outputs are observed.
wire ref_ack,ref_valid,ref_write,ref_refresh,ref_burst;
wire [31:0] ref_dout,ref_data0,ref_data1;
wire [20:0] ref_word;
wire [3:0] ref_mask0,ref_mask1;
vram90_refresh_adapter_gold ref90(.clk(clk),.reset_n(reset_n),.oe_n(oe_n),.we_n(we_n),.rfsh_n(rfsh_n),
 .addr(addr),.din(din),.size(size),.ack_n(ref_ack),.dout(ref_dout),
 .req_valid(ref_valid),.req_ready(req90_ready),.req_word(ref_word),.req_write(ref_write),
 .req_refresh(ref_refresh),.req_burst2(ref_burst),.req_data0(ref_data0),.req_data1(ref_data1),
 .req_mask0(ref_mask0),.req_mask1(ref_mask1),.done(done90),.rdata0(rdata90_0),.rdata1(rdata90_1));
integer retime_checks=0,early_reads=0;
reg early_prev=0;
always @(posedge clk) begin
 if(reset_n) begin
   if(a90.early_read)early_reads=early_reads+1;
   // A read DONE must have had an early-ready capture on prior edge.
   if(ref90.read_done && !early_prev)$fatal(1,"missing early read");
   early_prev<=a90.early_read;
   #1;
   if({ack_n,dout,req90_valid,req90_word,req90_write,req90_refresh,req90_burst2,
       req90_data0,req90_data1,req90_mask0,req90_mask1}!==
      {ref_ack,ref_dout,ref_valid,ref_word,ref_write,ref_refresh,ref_burst,
       ref_data0,ref_data1,ref_mask0,ref_mask1})
     $fatal(1,"adapter differs from v54 ack=%b/%b data=%h/%h",ack_n,ref_ack,dout,ref_dout);
   retime_checks=retime_checks+1;
 end else early_prev<=0;
end
wire sdram_init_busy,O_sdram_clk,O_sdram_cke,O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n;
tri [31:0] IO_sdram_dq;
wire [10:0] O_sdram_addr;
wire [1:0] O_sdram_ba;
wire [3:0] O_sdram_dqm;
trinity_sdram_burst #(.FREQ(85500000)) dut(
 .clk(clk),.clk_sdram(clk_sdram),.reset_n(reset_n),.sdram_init_busy(sdram_init_busy),
 .req_ready(backend_ready),.done(backend_done),.burst2(backend_burst2),
 .bus_address(backend_word),.bus_valid(backend_valid),.bus_write(backend_write),.bus_refresh(backend_refresh),
 .bus_wdata(backend_data0),.bus_wdata1(backend_data1),.bus_wdata_mask(backend_mask0),.bus_wdata_mask1(backend_mask1),
 .bus_rdata(backend_rdata0),.bus_rdata1(backend_rdata1),.bus_rdata_en(backend_rvalid),
 .O_sdram_clk(O_sdram_clk),.O_sdram_cke(O_sdram_cke),.O_sdram_cs_n(O_sdram_cs_n),
 .O_sdram_ras_n(O_sdram_ras_n),.O_sdram_cas_n(O_sdram_cas_n),.O_sdram_wen_n(O_sdram_wen_n),
 .IO_sdram_dq(IO_sdram_dq),.O_sdram_addr(O_sdram_addr),.O_sdram_ba(O_sdram_ba),.O_sdram_dqm(O_sdram_dqm));
reg [31:0] mem[0:262143],gold[0:262143];
reg [10:0] row_addr[0:3];
reg [31:0] model_dq=0;
reg drive=0;
assign IO_sdram_dq=drive?model_dq:32'hzzzzzzzz;
// Verify exact cycle equivalence to v46 READY decode, including init.
integer ready_checks=0;
always @(negedge clk) begin
 if(reset_n) begin
  if(backend_ready !== (dut.ff_sdr_ready && dut.ff_main_state==5'd10))
   $fatal(1,"READY differs from v46 decode, state=%d",dut.ff_main_state);
  ready_checks=ready_checks+1;
 end
end
wire [3:0] cmd={O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n};
integer waddr=0,rdaddr=0,rd_delay=0,write_second=0,read_second=0;
integer modes=0,reads=0,writes=0,refreshes=0;
integer l;
always @(posedge clk_sdram) if(reset_n && O_sdram_cke) begin
 if(write_second) begin
  for(l=0;l<4;l=l+1) if(!O_sdram_dqm[l]) begin
   if(^IO_sdram_dq[l*8+:8]===1'bx)$fatal(1,"unknown second write");
   mem[waddr^1][l*8+:8]=IO_sdram_dq[l*8+:8];
  end
  write_second=0;
 end
 case(cmd)
  4'b0000: begin
   if(O_sdram_addr!==11'h021)$fatal(1,"wrong burst mode %h",O_sdram_addr);
   modes=modes+1;
  end
  4'b0001:refreshes=refreshes+1;
  4'b0011:row_addr[O_sdram_ba]=O_sdram_addr;
  4'b0100:begin
   waddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(waddr>=262144||!O_sdram_addr[10])$fatal(1,"bad write addr");
   for(l=0;l<4;l=l+1)if(!O_sdram_dqm[l])begin
    if(^IO_sdram_dq[l*8+:8]===1'bx)$fatal(1,"unknown first write");
    mem[waddr][l*8+:8]=IO_sdram_dq[l*8+:8];
   end
   write_second=1;writes=writes+1;
  end
  4'b0101:begin
   rdaddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(rdaddr>=262144||!O_sdram_addr[10])$fatal(1,"bad read addr");
   rd_delay=2;reads=reads+1;
  end
 endcase
end
// Present data before the original controller's capture edge. This model
// validates sequence and lanes, not tAC, tOH, DQM read latency or board skew.
always @(negedge clk_sdram) begin
 if(rd_delay>0)begin
  rd_delay=rd_delay-1;
  if(rd_delay==0)begin drive=1;model_dq=mem[rdaddr];read_second=1;end
 end else if(read_second)begin model_dq=mem[rdaddr^1];read_second=0;end
 else drive=0;
end

integer i,t,n68=0,n90=0,nrf=0,swaps=0,accepts=0,done_count=0,done90_count=0;
integer max90=0,read68=0;
integer early_ack=0;
always @(posedge clk) if(reset_n&&a90.early_refresh) early_ack=early_ack+1;
reg [31:0] rng=32'h817ac103;
function [31:0] rnd(input [31:0] x);
 begin rnd=x^(x<<13);rnd=rnd^(rnd>>17);rnd=rnd^(rnd<<5);end
endfunction
always @(posedge clk) if(reset_n)begin
 if(backend_ready&&(backend_valid||backend_refresh))accepts=accepts+1;
 if(backend_done)done_count=done_count+1;
 if(done90)done90_count=done90_count+1;
 if(legacy_rvalid)read68=read68+1;
 if(legacy_missed)$fatal(1,"legacy slot missed");
 if(legacy_rvalid&&mode90)$fatal(1,"legacy response in 90 mode");
 if(done90&&!mode90)$fatal(1,"90 completion in legacy mode");
end
// Calls begin on a falling edge. Continuous legacy calls occupy exactly
// eight clock slots. Refresh is allocated sixteen clocks.
task legacy_op(input [15:0] a,input bit wr,rf,input [31:0] d,input [3:0] m);
 integer j;
 reg [31:0] exp;
 begin
  if(mode90||!backend_ready)$fatal(1,"legacy slot unavailable");
  exp=gold[a];
  legacy_word=a;legacy_write=wr;legacy_data=d;legacy_mask=m;
  legacy_valid=!rf;legacy_refresh=rf;
  if(wr&&!rf)for(j=0;j<4;j=j+1)if(!m[j])gold[a][j*8+:8]=d[j*8+:8];
  @(negedge clk);legacy_valid=0;legacy_refresh=0;
  // Poison payload after the exact one-clock pulse.
  legacy_word=~a;legacy_data=~d;legacy_mask=15;
  repeat(7)@(negedge clk);
  if(!wr&&!rf)begin
   if(legacy_rvalid!==1||legacy_rdata!==exp)$fatal(1,"legacy latency/data %h got %h want %h",a,legacy_rdata,exp);
  end else if(legacy_rvalid!==0)$fatal(1,"unexpected legacy read");
  if(rf)begin nrf=nrf+1;repeat(8)@(negedge clk);end
  n68=n68+1;
 end
endtask
task op90(input [18:0] a,input [2:0] sz,input bit wr,rf,input [31:0] d,input bit switch_during);
 integer b,b2,j,wordidx,lane,idx,cycles;
 reg [31:0] exp;
 begin
  if(!mode90||ack_n!==1)$fatal(1,"90 not ready");
  addr=a;size=sz;din=d;oe_n=wr||rf;we_n=!wr||rf;rfsh_n=!rf;
  b=131072+(a>>2);b2=b^1;exp=0;
  if(!rf) begin
   if(sz==3||sz==7)for(j=0;j<4;j=j+1)begin
    wordidx=j<2?b:b2;lane=(j%2)*2+(sz==7);
    if(wr)gold[wordidx][lane*8+:8]=d[j*8+:8];
    else exp[j*8+:8]=gold[wordidx][lane*8+:8];
   end
   else if(wr)begin
    if(sz==1)gold[b][(a[1]*16)+:16]=d[15:0];
    else if(sz==2)gold[b]=d;
    else gold[b][a[1:0]*8+:8]=d[7:0];
   end else exp=gold[b]>>(8*a[1:0]);
  end
  @(negedge clk);
  if(ack_n!==0)$fatal(1,"missing 90 busy");
  oe_n=1;we_n=1;rfsh_n=1;addr=~a;din=~d;size=~sz;
  if(switch_during)begin mode90_req=0;switch_safe=1;end
  cycles=1;
  while(ack_n!==1)begin
   if(!mode90)$fatal(1,"switched with 90 outstanding");
   @(negedge clk);cycles=cycles+1;
   if(cycles>20)$fatal(1,"90 completion timeout");
  end
  if(!wr&&!rf&&dout!==exp)$fatal(1,"90 addr %h size %d got %h want %h",a,sz,dout,exp);
  if(cycles>max90)max90=cycles;
  if(rf)nrf=nrf+1;
  n90=n90+1;
  @(negedge clk);
 end
endtask
task select_mode(input bit m);
 integer cycles;
 begin
  mode90_req=m;switch_safe=0;
  repeat(4)@(negedge clk);
  if(mode90===m)$fatal(1,"mode changed before safe boundary");
  switch_safe=1;cycles=0;
  while(mode90!==m)begin @(negedge clk);cycles=cycles+1;if(cycles>30)$fatal(1,"switch timeout");end
  switch_safe=0;swaps=swaps+1;
 end
endtask
initial begin
 for(i=0;i<262144;i=i+1)begin rng=rnd(rng);mem[i]=rng;gold[i]=rng;end
 repeat(4)@(negedge clk);reset_n=1;
 while(!backend_ready)@(negedge clk);
 for(t=0;t<8;t=t+1)begin
  for(i=0;i<128;i=i+1)begin
   rng=rnd(rng);
   legacy_op(rng[15:0],1,0,rng,i%16);
   legacy_op(rng[15:0],0,0,0,15);
   if(i%32==0)legacy_op(0,0,1,0,15);
  end
  select_mode(1);
  for(i=0;i<128;i=i+1)begin
   rng=rnd(rng);
   op90(rng[18:0],i%8,1,0,rng,0);
   op90(rng[18:0],i%8,0,0,0,0);
   if(i%32==0)op90(0,0,0,1,0,0);
  end
  // Request switch while a two-beat read is in progress.
  op90(19'h7fffc,3,0,0,0,1);
  while(mode90)@(negedge clk);
  switch_safe=0;swaps=swaps+1;
 end
 repeat(20)@(negedge clk);
 for(i=0;i<262144;i=i+1)if(mem[i]!==gold[i])$fatal(1,"partition/lane corrupt %h",i);
 if(early_ack!=32)$fatal(1,"expected 32 early refresh completions, got %d",early_ack);
 if(accepts!=n68+n90||done_count!=accepts||done90_count!=n90||read68!=1024||
    reads+writes+nrf!=accepts||refreshes!=nrf+2||swaps!=16||modes!=1)
   $fatal(1,"accounting accept=%d done=%d done90=%d reads68=%d swaps=%d",accepts,done_count,done90_count,read68,swaps);
 if(early_reads==0)$fatal(1,"no early read coverage");
 $display("PASS ADAPTER_RETIMING checks=%0d early_reads=%0d",retime_checks,early_reads);
 $display("PASS MEMORY_ARBITER_REFRESH legacy=%0d v9990=%0d refresh=%0d switches=%0d accepted=%0d legacy_slot=8 max90_cycles=%0d words=262144 early_ack=%0d",n68,n90,nrf,swaps,accepts,max90,early_ack);
 $display("PASS READY_EQUIVALENCE checks=%0d",ready_checks);
 $finish;
end
initial begin #20000000;$fatal(1,"timeout");end
endmodule
