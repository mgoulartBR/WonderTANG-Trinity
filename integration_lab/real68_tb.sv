`timescale 1ns/1ps
module real68_tb;
reg clk=0; always #5 clk=~clk;
wire clk_sdram=~clk;
reg reset_n=0,mode90_req=0,switch_safe=0;
wire mode90,legacy_missed;
wire legacy_valid,legacy_refresh,legacy_write;
wire [15:0] legacy_word;
wire [31:0] legacy_data;
wire [3:0] legacy_mask;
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
vram90_adapter a90(.clk(clk),.reset_n(reset_n),.oe_n(oe_n),.we_n(we_n),.rfsh_n(rfsh_n),
 .addr(addr),.din(din),.size(size),.ack_n(ack_n),.dout(dout),
 .req_valid(req90_valid),.req_ready(req90_ready),.req_word(req90_word),.req_write(req90_write),
 .req_refresh(req90_refresh),.req_burst2(req90_burst2),.req_data0(req90_data0),.req_data1(req90_data1),
 .req_mask0(req90_mask0),.req_mask1(req90_mask1),.done(done90),.rdata0(rdata90_0),.rdata1(rdata90_1));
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


reg [2:0] cpu_addr=0;
reg cpu_valid=0;
reg [7:0] cpu_data=0;
wire cpu_ready;
vdp #(.CACHE_BITS(1)) core68(
 .reset_n(reset_n),.clk(clk),.initial_busy(sdram_init_busy),
 .bus_address(cpu_addr),.bus_ioreq(1'b1),.bus_write(1'b1),
 .bus_valid(cpu_valid),.bus_wdata(cpu_data),.bus_ready(cpu_ready),
 .vram_address(legacy_word),.vram_write(legacy_write),.vram_valid(legacy_valid),
 .vram_wdata(legacy_data),.vram_wdata_mask(legacy_mask),.vram_rdata(legacy_rdata),
 .vram_rdata_en(legacy_rvalid),.vram_refresh(legacy_refresh),
 .force_highspeed(1'b0),.button(2'b00),
 .ext_cmd_wr(1'b0),.ext_cmd_num(6'd0),.ext_cmd_data(8'd0));
integer i,cycle=0,reqs=0,accepted=0,missed=0,rf=0,reads_ok=0,writes_ok=0;
integer last_req=-1,min_gap=9999999,last_rf=-1,max_rf_gap=0,overlap=0;
integer nbg=0,nsp=0,ncmd=0;
reg [31:0] expected_data=0;
reg expected_read=0;
always @(posedge clk) if(reset_n && !sdram_init_busy)begin
 cycle=cycle+1;
 if(legacy_rvalid)begin
  if(!expected_read || legacy_rdata!==expected_data)
   $fatal(1,"unexpected read at cycle %d data=%h expected=%h",cycle,legacy_rdata,expected_data);
  expected_read=0;reads_ok=reads_ok+1;
 end
 if(core68.w_screen_mode_vram_valid) nbg=nbg+1;
 if(core68.w_sprite_vram_valid) nsp=nsp+1;
 if(core68.w_command_vram_valid) ncmd=ncmd+1;
 if(legacy_valid||legacy_refresh)begin
  reqs=reqs+1;
  if(last_req>=0 && cycle-last_req<min_gap)min_gap=cycle-last_req;
  last_req=cycle;
  if(legacy_valid&&legacy_refresh)overlap=overlap+1;
  if(!backend_ready)missed=missed+1;
  else begin
   accepted=accepted+1;
   if(legacy_refresh)begin
    rf=rf+1;
    if(last_rf>=0 && cycle-last_rf>max_rf_gap)max_rf_gap=cycle-last_rf;
    last_rf=cycle;
   end else if(legacy_write)writes_ok=writes_ok+1;
   else begin
    if(expected_read)$fatal(1,"overlapping read");
    expected_read=1;expected_data=mem[legacy_word];
   end
  end
 end
end
task wr(input [2:0] p,input [7:0] d);
 integer timeout;
 begin
  @(negedge clk);timeout=0;
  while(!cpu_ready)begin @(negedge clk);timeout=timeout+1;if(timeout>100000)$fatal(1,"CPU wait");end
  cpu_addr=p;cpu_data=d;cpu_valid=1;
  @(negedge clk);cpu_valid=0;
  repeat(8)@(negedge clk);
 end
endtask
task regwr(input [5:0] r,input [7:0] d);
 begin wr(1,d);wr(1,8'h80|r);end
endtask
task report(input [31:0] id);
 begin
  $display("TRACE_REAL68 stage=%d screen_bits=%h display=%b requests=%d accepted=%d missed=%d overlap=%d reads=%d writes=%d bg=%d sprite=%d command=%d refresh=%d min_gap=%d max_refresh_gap=%d",
    id,core68.reg_screen_mode,core68.reg_display_on,reqs,accepted,missed,overlap,reads_ok,writes_ok,nbg,nsp,ncmd,rf,min_gap,max_rf_gap);
 end
endtask
initial begin
 for(i=0;i<262144;i=i+1)mem[i]=32'h31415927^(i*32'h45d9f3b);
 repeat(4)@(negedge clk);reset_n=1;
 while(!backend_ready)@(negedge clk);
 // Screen 5, enable display; write a small CPU VRAM stream.
 regwr(0,8'h06);regwr(1,8'h40);regwr(2,8'h1f);
 regwr(5,8'hef);regwr(6,8'h07);regwr(14,0);
 wr(1,0);wr(1,8'h40);
 for(i=0;i<64;i=i+1)wr(0,i[7:0]^8'h5a);
 repeat(600000)@(negedge clk);report(5);
 // Screen 8, sprite and video fetch activity with a different layout.
 regwr(0,8'h0e);regwr(1,8'h40);
 repeat(600000)@(negedge clk);report(8);
 if(reqs<100||reads_ok<100||rf<10||writes_ok==0||nbg==0)
  $fatal(1,"insufficient real legacy coverage");
 $display("PASS REAL68_TRACE missed=%0d overlap=%0d sticky=%b",missed,overlap,legacy_missed);
 $finish;
end
initial begin #30000000;$fatal(1,"timeout");end
endmodule
