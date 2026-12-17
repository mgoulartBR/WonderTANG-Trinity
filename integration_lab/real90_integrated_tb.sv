`timescale 1ns/1ps
// Real Tiny9990 timing generator, graphics, CPU port and VRAM scheduler.
// Actual burst controller and arbiter, with functional SDRAM command model.
module real90_integrated_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0;
wire mode90,sdram_init_busy;
wire core_reset_n=reset_n && mode90 && !sdram_init_busy;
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
always @(posedge clk) if(!core_reset_n)tick<=0;else tick<=tick+1;
T9990 core90(.RESET_n(core_reset_n),.CLK(clk),.CLK_21M_EN(ce21),.CLK_14M_EN(ce14),.CLK_25M_EN(1'b0),
 .CSR_n(csr_n),.CSW_n(csw_n),.MODE(mode),.CD_IN(cd_in),.CD_OUT(cd_out),.WAIT_n(wait_n),.VMREQ_n(vmreq_n),
 .RAM_REQ(mem_slot),.RAM_ACK_n(ack_n),.RAM_OE_n(oe_n),.RAM_WE_n(we_n),.RAM_RFSH_n(rfsh_n),
 .RAM_ADDR(addr),.RAM_DIN(din),.RAM_DIN_SIZE(size),.RAM_DOUT(dout),.DCLK_EN(dclk_en),.HS(hs),.VS(vs));
wire req_valid,req_ready,req_write,req_refresh,req_burst2;
wire [20:0] req_word;
wire [31:0] req_data0,req_data1;
wire [3:0] req_mask0,req_mask1;
wire done;
wire [31:0] rdata0,rdata1;
vram90_refresh_adapter adapter(.reset_n(core_reset_n),.*);
wire backend_ready,backend_done,backend_rvalid,backend_valid,backend_refresh,backend_write,backend_burst2;
wire [20:0] backend_word;
wire [31:0] backend_data0,backend_data1,backend_rdata0,backend_rdata1;
wire [3:0] backend_mask0,backend_mask1;
trinity_memory_arbiter arb(
 .clk(clk),.reset_n(reset_n),.mode90_req(1'b1),.switch_safe(1'b1),.idle90(ack_n),.mode90(mode90),
 .legacy_missed(),.legacy_valid(1'b0),.legacy_refresh(1'b0),.legacy_write(1'b0),
 .legacy_word(16'd0),.legacy_data(32'd0),.legacy_mask(4'hf),.legacy_rvalid(),.legacy_rdata(),
 .req90_valid(req_valid),.req90_refresh(req_refresh),.req90_write(req_write),.req90_burst2(req_burst2),
 .req90_word(req_word),.req90_data0(req_data0),.req90_data1(req_data1),.req90_mask0(req_mask0),.req90_mask1(req_mask1),
 .req90_ready(req_ready),.done90(done),.rdata90_0(rdata0),.rdata90_1(rdata1),.*);
wire clk_sdram=~clk;
wire O_sdram_clk,O_sdram_cke,O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n;
wire [31:0] sim_dq_in,sim_dq_out;
wire sim_dq_oe;
wire [10:0] O_sdram_addr;
wire [1:0] O_sdram_ba;
wire [3:0] O_sdram_dqm;
trinity_sdram_burst_split #(.FREQ(85500000)) sdram(
 .req_ready(backend_ready),.done(backend_done),.burst2(backend_burst2),
 .bus_address(backend_word),.bus_valid(backend_valid),.bus_write(backend_write),.bus_refresh(backend_refresh),
 .bus_wdata(backend_data0),.bus_wdata1(backend_data1),.bus_wdata_mask(backend_mask0),.bus_wdata_mask1(backend_mask1),
 .bus_rdata(backend_rdata0),.bus_rdata1(backend_rdata1),.bus_rdata_en(backend_rvalid),.*);
reg [31:0] mem[0:262143];
reg [10:0] row_addr[0:3];
reg [31:0] model_dq=0;
reg drive=0;
assign sim_dq_in=drive?model_dq:32'd0;
wire [3:0] cmd={O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n};
integer waddr=0,rdaddr=0,rd_delay=0,write_second=0,read_second=0;
integer physical_modes=0,physical_reads=0,physical_writes=0,physical_refreshes=0;
integer l;
always @(posedge clk_sdram) if(!reset_n) begin
 physical_modes=0;physical_reads=0;physical_writes=0;physical_refreshes=0;rd_delay=0;write_second=0;
end else if(O_sdram_cke) begin
 if(write_second) begin
  for(l=0;l<4;l=l+1) if(!O_sdram_dqm[l]) begin
   if(!sim_dq_oe || ^sim_dq_out[l*8+:8]===1'bx)$fatal(1,"unknown second write");
   mem[waddr^1][l*8+:8]=sim_dq_out[l*8+:8];
  end
  write_second=0;
 end
 case(cmd)
  4'b0000: begin
   if(O_sdram_addr!==11'h021)$fatal(1,"wrong burst mode %h",O_sdram_addr);
   physical_modes=physical_modes+1;
  end
  4'b0001:physical_refreshes=physical_refreshes+1;
  4'b0011:row_addr[O_sdram_ba]=O_sdram_addr;
  4'b0100:begin
   waddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(waddr>=262144||!O_sdram_addr[10])$fatal(1,"bad write addr");
   for(l=0;l<4;l=l+1)if(!O_sdram_dqm[l])begin
    if(!sim_dq_oe || ^sim_dq_out[l*8+:8]===1'bx)$fatal(1,"unknown first write");
    mem[waddr][l*8+:8]=sim_dq_out[l*8+:8];
   end
   write_second=1;physical_writes=physical_writes+1;
  end
  4'b0101:begin
   rdaddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(rdaddr>=262144||!O_sdram_addr[10])$fatal(1,"bad read addr");
   rd_delay=2;physical_reads=physical_reads+1;
  end
 endcase
end
// Present data before the original controller's capture edge. This model
// validates sequence and lanes, not tAC, tOH, DQM read latency or board skew.
always @(negedge clk_sdram) begin
 if(!reset_n)begin drive=0;read_second=0;end
 else if(rd_delay>0)begin
  rd_delay=rd_delay-1;
  if(rd_delay==0)begin drive=1;model_dq=mem[rdaddr];read_second=1;end
 end else if(read_second)begin model_dq=mem[rdaddr^1];read_second=0;end
 else drive=0;
end

integer i;
reg [31:0] gold[0:262143];
integer reqs=0,done_count=0,rf=0,reads=0,writes=0,burst=0;
integer last_rf=-1,max_rf_gap=0;
reg pending=0,expected_read=0,expected_two=0;
reg [31:0] expected0,expected1;
always @(posedge clk) begin
 if(!core_reset_n)begin
  reqs=0;done_count=0;rf=0;reads=0;writes=0;burst=0;last_rf=-1;max_rf_gap=0;pending=0;
 end else begin
  if(done)begin
   if(!pending)$fatal(1,"completion without request");
   if(expected_read && (rdata0!==expected0 || (expected_two && rdata1!==expected1)))
    $fatal(1,"read mismatch got=%h/%h expected=%h/%h",rdata0,rdata1,expected0,expected1);
   pending=0;done_count=done_count+1;
  end
  if(req_valid&&req_ready)begin
   if(pending)$fatal(1,"overlapping requests");
   pending=1;reqs=reqs+1;
   expected_read=!req_refresh&&!req_write;expected_two=req_burst2;
   if(req_refresh)begin
    rf=rf+1;if(last_rf>=0&&tick-last_rf>max_rf_gap)max_rf_gap=tick-last_rf;last_rf=tick;
   end else begin
    if(req_word<21'h20000||req_word>21'h3ffff)$fatal(1,"VRAM address out of range");
    if(req_burst2)burst=burst+1;
    expected0=gold[req_word];expected1=gold[req_word^1];
    if(req_write)begin
     writes=writes+1;
     for(integer lane=0;lane<4;lane=lane+1)begin
      if(!req_mask0[lane])gold[req_word][lane*8+:8]=req_data0[lane*8+:8];
      if(req_burst2&&!req_mask1[lane])gold[req_word^1][lane*8+:8]=req_data1[lane*8+:8];
     end
    end else reads=reads+1;
   end
  end
 end
end
integer early_count=0;
always @(posedge clk) if(!core_reset_n)early_count<=0;else if(adapter.early_refresh)early_count<=early_count+1;
integer execs=0,busy_video=0,busy_refresh=0,busy_vc=0,busy_any=0,dots=0,video_slots=0,refresh_slots=0;
wire [2:0] slot_kind=core90.u_ram.timing_state;
always @(posedge clk)begin
 if(!core_reset_n)begin execs<=0;busy_any<=0;busy_video<=0;busy_refresh<=0;busy_vc<=0;dots<=0;video_slots<=0;refresh_slots<=0;end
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

integer failures=0;
task cpu_byte(input bit wr,input [7:0] data_in, output reg [7:0] data_out,output integer elapsed,output bit ok);
 begin
  @(negedge clk);mode=0;cd_in=data_in;csw_n=!wr;csr_n=wr;
  @(negedge clk);csw_n=1;csr_n=1;
  elapsed=1;ok=wait_n==0;
  while(ok&&!wait_n&&elapsed<250000)begin @(negedge clk);elapsed=elapsed+1;end
  ok=ok&&wait_n;data_out=cd_out;
  repeat(3)@(negedge clk);
 end
endtask
task cpu_roundtrip(input integer p,l,input [7:0] r6,input bit m14);
 integer n,written,readback,errors,elapsed,max_wait,total_wait;
 reg [7:0] out_data;
 reg ok;
 begin
  // Register 0..2 write address, 3..5 read address, auto increment.
  regwr(0,0);regwr(1,8'h20);regwr(2,0);
  written=0;readback=0;errors=0;max_wait=0;total_wait=0;ok=1;
  for(n=0;n<32&&ok;n=n+1)begin
   cpu_byte(1,n[7:0]^8'hA5,out_data,elapsed,ok);
   if(ok)written=written+1;
   if(elapsed>max_wait)max_wait=elapsed;
   total_wait=total_wait+elapsed;
  end
  if(ok)begin
   regwr(3,0);regwr(4,8'h20);regwr(5,0);
   for(n=0;n<32&&ok;n=n+1)begin
    cpu_byte(0,0,out_data,elapsed,ok);
    if(ok)begin readback=readback+1;if(out_data!==(n[7:0]^8'hA5))errors=errors+1;end
    if(elapsed>max_wait)max_wait=elapsed;
    total_wait=total_wait+elapsed;
   end
  end
  if(written!=32||readback!=32||errors!=0)failures=failures+1;
  $display("TRACE_CPU90_INTEGRATED period=%0d reference_latency=%0d r6=%h m14=%b written=%d read=%d errors=%d timeout=%b max_wait=%d total_wait=%d",
    p,l,r6,m14,written,readback,errors,!ok,max_wait,total_wait);
 end
endtask
task profile(input integer p,l,input [7:0] r6,input bit m14);
 begin
  @(negedge clk);reset_n=0;period=p;latency=l;
  repeat(8)@(negedge clk);reset_n=1;
  for(integer t=0;!core_reset_n&&t<100000;t=t+1)@(negedge clk);
  if(!core_reset_n)$fatal(1,"initialization/arbiter timeout");
  if(physical_modes!=1||physical_refreshes!=2)$fatal(1,"SDRAM initialization");
  repeat(32)@(negedge clk);
  portwr(7,{7'd0,m14});regwr(6,r6);regwr(7,0);regwr(8,8'h80);
  repeat(800000)@(negedge clk);
  $display("TRACE_REAL90_INTEGRATED period=%0d reference_latency=%0d r6=%h m14=%b dspm=%d dots=%0d slots=%0d video_slots=%0d refresh_slots=%0d busy=%0d busy_video=%0d busy_refresh=%0d busy_vc=%0d req=%0d done=%0d reads=%0d writes=%0d bursts=%0d refresh=%0d max_refresh_gap=%0d early=%0d",
   p,l,r6,m14,core90.REG.DSPM,dots,execs,video_slots,refresh_slots,busy_any,busy_video,busy_refresh,busy_vc,reqs,done_count,reads,writes,burst,rf,max_rf_gap,early_count);
  if(dots<100||execs<100||video_slots==0||refresh_slots==0||reads==0)
   $display("WARN_INSUFFICIENT_REAL90_INTEGRATED period=%0d reference_latency=%0d r6=%h",p,l,r6);
  if(reqs-done_count>1||done_count>reqs)$fatal(1,"backend accounting");
  $display("TRACE_PHYSICAL reads=%0d writes=%0d refresh=%0d init_modes=%0d",physical_reads,physical_writes,physical_refreshes,physical_modes);
  if(busy_video!=0||busy_refresh!=0||dots<100||execs<100||video_slots==0||refresh_slots==0||reads==0)failures=failures+1;
  cpu_roundtrip(p,l,r6,m14);
  // Compare after roundtrip; CPU readback ensures preceding writes completed.
  for(integer q=0;q<262144;q=q+1)if(mem[q]!==gold[q])$fatal(1,"physical memory mismatch %h",q);
 end
endtask
integer j,k;
reg [7:0] modes[0:3];
initial begin
 modes[0]=8'h00; // P1
 modes[1]=8'h40; // P2
 modes[2]=8'h83; // B1 16bpp
 modes[3]=8'h93; // B3 16bpp
 for(i=0;i<262144;i=i+1)begin mem[i]=32'h01020304^(i*32'h45d9f3b);gold[i]=mem[i];end
 for(j=0;j<4;j=j+1)profile(16,8,modes[j],0);
 profile(16,8,8'h93,1);
 if(failures!=0)$fatal(1,"integrated profile failures=%0d",failures);
 $display("PASS REAL90_INTEGRATED profiles=5 failures=0 functional_model_only=1");$finish;
end
initial begin #200000000;$fatal(1,"global timeout");end
endmodule
