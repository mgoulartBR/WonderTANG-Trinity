`timescale 1ns/1ps
module geo_bridge_tb;
reg clk=0; always #5 clk=~clk;
reg clk_eng=0;
`ifdef PHASE_NEG
always @(negedge clk) clk_eng<=~clk_eng;
`else
always @(posedge clk) clk_eng<=~clk_eng;
`endif
reg reset_n=0,valid=0,wr=0;
reg [2:0] address=5;
reg [7:0] wdata=0;
wire hit,ready,rvalid,cmd_wr,busy;
wire [7:0] rdata,cmd_data;
wire [5:0] cmd_num;
geo3d_bus #(.MODEL_AW(10)) dut(.clk(clk),.clk_eng(clk_eng),.reset_n(reset_n),
 .bus_address(address),.bus_ioreq(1'b1),.bus_write(wr),.bus_valid(valid),
 .bus_wdata(wdata),.hit(hit),.bus_ready(ready),.bus_rdata(rdata),.bus_rdata_en(rvalid),
 .cmd_wr(cmd_wr),.cmd_num(cmd_num),.cmd_data(cmd_data),.cmd_ce(1'b0),.run_busy(busy));
integer reads=0,writes=0,t=0,engine_reads=0,engine_writes=0,maxwait=0;
integer i,j,reset_case,hold_cycles;
integer engine_cmds=0, vdp_cmds=0;
reg [13:0] expected_cmds[0:1023];
always @(posedge clk_eng) if(reset_n&&!dut.rst_e&&dut.e_cmd_wr) begin
 if(engine_cmds>=1024)$fatal(1,"command overflow");
 expected_cmds[engine_cmds]={dut.e_cmd_num,dut.e_cmd_data};
 engine_cmds=engine_cmds+1;
end
always @(posedge clk) begin
 #1;
 if(reset_n&&cmd_wr)begin
  if(vdp_cmds>=engine_cmds || {cmd_num,cmd_data}!==expected_cmds[vdp_cmds])
   $fatal(1,"VDP command dropped/reordered/corrupt at %d",vdp_cmds);
  vdp_cmds=vdp_cmds+1;
 end
end
task word16(input [15:0] w);
 begin put(7,w[7:0]);put(7,w[15:8]);end
endtask
task vertex(input [15:0] x,y,z);
 begin word16(x);word16(y);word16(z);end
endtask
always @(posedge clk_eng) if(reset_n&&!dut.rst_e) begin
 if(dut.e_rd)engine_reads=engine_reads+1;
 if(dut.e_wr)engine_writes=engine_writes+1;
end
task xfer(input bit write_op,input [2:0] p,input [7:0] value,input [7:0] expected);
 integer waitn;
 begin
  @(negedge clk);address=p;wr=write_op;wdata=value;valid=1;
  waitn=0;
  while(!ready) begin @(negedge clk);waitn=waitn+1;if(waitn>30)$fatal(1,"timeout");end
  if(waitn>maxwait)maxwait=waitn;
  @(posedge clk);#1;
  if(!write_op) begin
   if(!rvalid||rdata!==expected)$fatal(1,"read %d got %h wanted %h idx=%h",reads,rdata,expected,dut.u_engine.rptr);
   reads=reads+1;
  end else begin
   if(rvalid)$fatal(1,"write produced response");
   writes=writes+1;
  end
  @(negedge clk);valid=0;
 end
endtask
task put(input [2:0] p,input [7:0] v);
 begin xfer(1,p,v,0);end
endtask
task get(input [2:0] p,input [7:0] v);
 begin xfer(0,p,0,v);end
endtask
task regput(input [7:0] idx,input [7:0] v);
 begin put(5,idx);put(7,v);end
endtask
task regget(input [7:0] idx,input [7:0] v);
 begin put(5,idx);get(7,v);end
endtask
initial begin
 repeat(12)@(negedge clk);reset_n=1;repeat(12)@(negedge clk);
 regget(8'h49,8'h20);regget(8'h6f,8'ha0);
 // consecutive transfers with no software delay, including held valid while busy
 for(i=0;i<256;i=i+1)begin
  regput(8'h40,i);regput(8'h41,i^8'h5a);regput(8'h42,i^8'ha5);
  regput(8'h43,i^8'hff);regput(8'h44,i+1);regput(8'h45,i&15);
  put(5,8'h40);
  get(7,i);get(7,i^8'h5a);get(7,i^8'ha5);get(7,i^8'hff);
  get(7,i+1);get(7,i&15);
  regget(8'h49,8'h20);
  regget(8'h6f,8'ha0);
  // 4F wraps to 40 (counters are zero without RUN).
  put(5,8'h4f);get(7,0);get(7,i);
 end
 // Status indexed and dedicated; no RUN has occurred.
 regget(8'h48,dut.peek_status);get(5,dut.peek_status);
 // Restore defaults for a zero-model RUN; exercise immediate polling
 // independently of exact RUN length.
 regput(8'h42,0);regput(8'h43,0);
 regput(8'h48,1);
 repeat(30)@(negedge clk);
 while(busy)@(negedge clk);
 repeat(10)@(negedge clk);
 regget(8'h49,8'h20);
 // Nonzero wireframe: actual stream of eleven VDP command bytes.
 put(5,0);
 for(i=0;i<9;i=i+1)word16(i%4==0?16'h4000:0);
 regput(8'h40,0);regput(8'h41,0);regput(8'h44,15);regput(8'h45,0);
 put(5,8'h50);vertex(-16,0,128);vertex(16,0,128);
 put(5,8'h51);put(7,0);put(7,1);
 regput(8'h42,2);regput(8'h43,1);
 regput(8'h48,1);
 repeat(30)@(negedge clk);
 while(busy)@(negedge clk);
 repeat(20)@(negedge clk);
 regget(8'h4c,1);
 repeat(20)@(negedge clk);
 if(engine_cmds!=11||vdp_cmds!=engine_cmds)
   $fatal(1,"VDP command counts %d/%d",vdp_cmds,engine_cmds);
 $display("PASS GEO_COMMAND_BRIDGE engine=%0d vdp=%0d",engine_cmds,vdp_cmds);
 // Real mode switching holds reset before committing and blocks the
 // local bus during the 32-cycle settle interval. Re-enter from odd
 // req/ack parity (and, first time, odd command parity) with no traffic
 // pending. Exercise both release/assertion phases away from races.
 for(reset_case=0;reset_case<8;reset_case=reset_case+1)begin
  if(!dut.req_t)get(5,dut.peek_status);
  repeat(20)@(negedge clk);
  if(!ready||busy||!dut.req_t||!dut.ack_r)
   $fatal(1,"reset precondition case=%d",reset_case);
  if(reset_case==0&&!dut.cmd_t)$fatal(1,"expected odd command parity");
  if(reset_case&1)begin @(posedge clk);#2;end
  else begin @(negedge clk);#2;end
  reset_n=0;
  hold_cycles=4+(reset_case>>1);
  repeat(hold_cycles)@(posedge clk);
  if(reset_case&2)begin @(negedge clk);#2;end
  else #2;
  reset_n=1;
  repeat(32)@(negedge clk);
  if(!ready||busy||dut.req_t!==0||dut.ack_r!==0||dut.cmd_t!==0
     ||dut.req_half!==0||dut.ack_half!==0||dut.cmd_half!==0)
   $fatal(1,"stale handshake after reset case=%d",reset_case);
  regget(8'h49,8'h20);
  regget(8'h6f,8'ha0);
  regput(8'h40,8'h50+reset_case);
  regget(8'h40,8'h50+reset_case);
  repeat(20)@(negedge clk);
  if(engine_cmds!=11||vdp_cmds!=11)
   $fatal(1,"phantom command after reset case=%d",reset_case);
 end
 $display("PASS GEO_MODE_RESET cases=%0d",reset_case);

 if(reads!=engine_reads||writes!=engine_writes)$fatal(1,"strobes %d/%d %d/%d",reads,engine_reads,writes,engine_writes);
 $display("PASS GEO_BRIDGE reads=%0d writes=%0d max_wait=%0d",reads,writes,maxwait);
 $finish;
end
initial begin #20000000;$fatal(1,"global timeout");end
endmodule
