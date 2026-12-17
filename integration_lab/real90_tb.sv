`timescale 1ns/1ps
// Real Tiny9990 timing generator, graphics, CPU port and VRAM scheduler.
// The backend models the measured v25 latency; electrical timings excluded.
module real90_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0;
reg csr_n=1,csw_n=1;
reg [3:0] mode=0;
reg [7:0] cd_in=0;
wire [7:0] cd_out;
wire wait_n,vmreq_n,dclk_en,hs,vs;
wire oe_n,we_n,rfsh_n,ack_n;
wire [18:0] addr;
wire [31:0] din,dout;
wire [2:0] size;
integer tick=0,period=8,latency=8;
wire ce21=(tick%4)==0;
wire ce14=(tick%6)==0;
wire mem_slot=(tick%period)==2;
always @(posedge clk) if(!reset_n)tick<=0;else tick<=tick+1;
T9990 core90(.RESET_n(reset_n),.CLK(clk),.CLK_21M_EN(ce21),.CLK_14M_EN(ce14),.CLK_25M_EN(1'b0),
 .CSR_n(csr_n),.CSW_n(csw_n),.MODE(mode),.CD_IN(cd_in),.CD_OUT(cd_out),.WAIT_n(wait_n),.VMREQ_n(vmreq_n),
 .RAM_REQ(mem_slot),.RAM_ACK_n(ack_n),.RAM_OE_n(oe_n),.RAM_WE_n(we_n),.RAM_RFSH_n(rfsh_n),
 .RAM_ADDR(addr),.RAM_DIN(din),.RAM_DIN_SIZE(size),.RAM_DOUT(dout),.DCLK_EN(dclk_en),.HS(hs),.VS(vs));
wire req_valid,req_ready,req_write,req_refresh,req_burst2;
wire [20:0] req_word;
wire [31:0] req_data0,req_data1;
wire [3:0] req_mask0,req_mask1;
reg done=0;
reg [31:0] rdata0=0,rdata1=0;
integer remaining=0;
assign req_ready=remaining==0 && !done;
vram90_adapter adapter(.*);
integer i;
reg [31:0] mem[0:131071];
integer reqs=0,done_count=0,rf=0,reads=0,writes=0,burst=0;
integer last_rf=-1,max_rf_gap=0;
always @(posedge clk) begin
 if(!reset_n)begin
  remaining<=0;done<=0;rdata0<=0;rdata1<=0;
  reqs<=0;done_count<=0;rf<=0;reads<=0;writes<=0;burst<=0;
  last_rf<=-1;max_rf_gap<=0;
 end else begin
  done<=0;
  if(req_valid&&req_ready)begin
   if(req_word<21'h20000||req_word>21'h3ffff)$fatal(1,"VRAM address out of range");
   remaining<=latency+(req_refresh&&latency>=8?2:0);
   reqs<=reqs+1;
   if(req_burst2)burst<=burst+1;
   if(req_refresh)begin
    rf<=rf+1;if(last_rf>=0&&tick-last_rf>max_rf_gap)max_rf_gap<=tick-last_rf;last_rf<=tick;
   end else if(req_write)begin
    writes<=writes+1;
    for(integer lane=0;lane<4;lane=lane+1)begin
     if(!req_mask0[lane])mem[req_word[16:0]][lane*8+:8]<=req_data0[lane*8+:8];
     if(req_burst2&&!req_mask1[lane])mem[req_word[16:0]^17'd1][lane*8+:8]<=req_data1[lane*8+:8];
    end
   end else begin
    reads<=reads+1;rdata0<=mem[req_word[16:0]];rdata1<=mem[req_word[16:0]^17'd1];
   end
  end else if(remaining>0)begin
   remaining<=remaining-1;
   if(remaining==1)begin done<=1;done_count<=done_count+1;end
  end
 end
end
integer execs=0,busy_video=0,busy_refresh=0,busy_vc=0,busy_any=0,dots=0,video_slots=0,refresh_slots=0;
wire [2:0] slot_kind=core90.u_ram.timing_state;
always @(posedge clk)begin
 if(!reset_n)begin execs<=0;busy_any<=0;busy_video<=0;busy_refresh<=0;busy_vc<=0;dots<=0;video_slots<=0;refresh_slots<=0;end
 else begin
  if(dclk_en)dots<=dots+1;
  if(core90.MEM_TIMING.EXEC && slot_kind!=0)begin
   execs<=execs+1;
   if(slot_kind>=2&&slot_kind<=5)video_slots<=video_slots+1;
   if(slot_kind==6)refresh_slots<=refresh_slots+1;
   if(core90.u_ram.state!=0)begin
    busy_any<=busy_any+1;
    if(slot_kind==6)busy_refresh<=busy_refresh+1;
    else if(slot_kind==1)busy_vc<=busy_vc+1;
    else busy_video<=busy_video+1;
   end
  end
 end
end
task portwr(input [3:0] p,input [7:0] d);
 begin
  @(negedge clk);mode=p;cd_in=d;csw_n=0;
  @(negedge clk);csw_n=1;repeat(3)@(negedge clk);
 end
endtask
task regwr(input [5:0] r,input [7:0] d);
 begin portwr(4,{2'b10,r});portwr(3,d);end
endtask
task profile(input integer p,l,input [7:0] r6,input bit m14);
 begin
  @(negedge clk);reset_n=0;period=p;latency=l;
  repeat(8)@(negedge clk);reset_n=1;repeat(32)@(negedge clk);
  portwr(7,{7'd0,m14});regwr(6,r6);regwr(7,0);regwr(8,8'h80);
  repeat(800000)@(negedge clk);
  $display("TRACE_REAL90 period=%0d latency=%0d r6=%h m14=%b dspm=%d dots=%0d slots=%0d video_slots=%0d refresh_slots=%0d busy=%0d busy_video=%0d busy_refresh=%0d busy_vc=%0d req=%0d done=%0d reads=%0d writes=%0d bursts=%0d refresh=%0d max_refresh_gap=%0d",
   p,l,r6,m14,core90.REG.DSPM,dots,execs,video_slots,refresh_slots,busy_any,busy_video,busy_refresh,busy_vc,reqs,done_count,reads,writes,burst,rf,max_rf_gap);
  if(dots<100||execs<100||video_slots==0||refresh_slots==0||reads==0)
   $display("WARN_INSUFFICIENT_REAL90 period=%0d latency=%0d r6=%h",p,l,r6);
  if(reqs-done_count>1||done_count>reqs)$fatal(1,"backend accounting");
 end
endtask
integer j,k;
reg [7:0] modes[0:3];
initial begin
 modes[0]=8'h00; // P1
 modes[1]=8'h40; // P2
 modes[2]=8'h83; // B1 16bpp
 modes[3]=8'h93; // B3 16bpp
 for(i=0;i<131072;i=i+1)mem[i]=32'h01020304^(i*32'h45d9f3b);
 for(j=0;j<4;j=j+1)begin
  profile(8,2,modes[j],0); // optimistic comparison only
  profile(8,8,modes[j],0);
  profile(12,8,modes[j],0);
  profile(16,8,modes[j],0);
 end
 // 14 MHz master requires a slot period divisible by six for this phase.
 profile(12,2,8'h93,1);
 profile(12,8,8'h93,1);
 profile(18,8,8'h93,1);
 $display("PASS REAL90_TRACE profiles=19 diagnostic_only=1");$finish;
end
endmodule
