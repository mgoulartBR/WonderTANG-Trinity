`timescale 1ns/1ps
module auto_boot_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0,initial_busy=1,new_session=0,quiescent=0;
reg bus_valid=0,bus_ioreq=0,bus_write=0;
reg [7:0] bus_address=0,bus_wdata=0;
wire mode90,mode90_req,route_ioreq,route_valid,conflict,selected_valid,selected90,run68,run90,switch_safe;
wire delayed_busy;
trinity_boot_ready ready_pipe(.clk(clk),.reset_n(reset_n),.raw_busy(initial_busy),.initial_busy(delayed_busy));
trinity_auto_boot ctrl(.initial_busy(delayed_busy),.*);
reg backend_ready=1,backend_done=0,backend_rvalid=0,idle90=1;
wire legacy_missed,legacy_rvalid,req90_ready,done90,backend_valid,backend_refresh,backend_write,backend_burst2;
wire [31:0] legacy_rdata,rdata90_0,rdata90_1,backend_data0,backend_data1;
wire [20:0] backend_word;
wire [3:0] backend_mask0,backend_mask1;
trinity_memory_arbiter arb(.clk(clk),.reset_n(reset_n),.mode90_req(mode90_req),.switch_safe(switch_safe),
 .idle90(idle90),.mode90(mode90),.legacy_missed(legacy_missed),
 .legacy_valid(1'b0),.legacy_refresh(1'b0),.legacy_write(1'b0),.legacy_word(16'd0),.legacy_data(32'd0),.legacy_mask(4'hf),
 .legacy_rvalid(legacy_rvalid),.legacy_rdata(legacy_rdata),
 .req90_valid(1'b0),.req90_refresh(1'b0),.req90_write(1'b0),.req90_burst2(1'b0),
 .req90_word(21'd0),.req90_data0(32'd0),.req90_data1(32'd0),.req90_mask0(4'hf),.req90_mask1(4'hf),
 .req90_ready(req90_ready),.done90(done90),.rdata90_0(rdata90_0),.rdata90_1(rdata90_1),
 .backend_ready(backend_ready),.backend_done(backend_done),.backend_rvalid(backend_rvalid),.backend_rdata0(32'd0),.backend_rdata1(32'd0),
 .backend_valid(backend_valid),.backend_refresh(backend_refresh),.backend_write(backend_write),.backend_burst2(backend_burst2),
 .backend_word(backend_word),.backend_data0(backend_data0),.backend_data1(backend_data1),.backend_mask0(backend_mask0),.backend_mask1(backend_mask1));
wire bus_ready,bus_rdata_en;
wire [7:0] bus_rdata;
wire [2:0] legacy_address;
wire legacy_ioreq,legacy_write,legacy_valid;
wire [7:0] legacy_wdata;
wire legacy_ready=run68;
wire legacy_rdata_en=legacy_ready&&legacy_valid&&!legacy_write;
wire [7:0] core68_data=8'ha0|{5'd0,legacy_address};
wire csr_n,csw_n,busy90;
wire [3:0] mode;
wire [7:0] cd_in;
reg [7:0] cd_out=0;
reg wait_n=1;
trinity_cpu_router route(.clk(clk),.reset_n(reset_n),.bus_address(bus_address),.bus_wdata(bus_wdata),
 .bus_ioreq(route_ioreq),.bus_write(bus_write),.bus_valid(route_valid),.bus_ready(bus_ready),.bus_rdata_en(bus_rdata_en),.bus_rdata(bus_rdata),
 .legacy_address(legacy_address),.legacy_ioreq(legacy_ioreq),.legacy_write(legacy_write),.legacy_valid(legacy_valid),
 .legacy_wdata(legacy_wdata),.legacy_ready(legacy_ready),.legacy_rdata_en(legacy_rdata_en),.legacy_rdata(core68_data),
 .csr_n(csr_n),.csw_n(csw_n),.mode(mode),.cd_in(cd_in),.cd_out(cd_out),.wait_n(wait_n),.busy90(busy90));
integer count68=0,count90=0,acks=0,changes=0,delay90=0,conflicts=0,tests=0;
reg prev_mode=0;
always @(posedge clk) if(reset_n)begin
 if(run68&&run90)$fatal(1,"both active");
 if(switch_safe&&(run68||run90))$fatal(1,"commit while core active");
 if(mode90!=prev_mode)begin
  if(run68||run90)$fatal(1,"owner changed outside reset");
  changes=changes+1;
 end
 prev_mode=mode90;
 if(legacy_valid)begin
  if(!run68||mode90||!selected_valid)$fatal(1,"early 68 transfer");
  if(legacy_wdata!==bus_wdata||legacy_address!==bus_address[2:0]||legacy_write!==bus_write)$fatal(1,"68 data");
  count68=count68+1;
 end
 if(!csr_n||!csw_n)begin
  if(!run90||!mode90||!selected_valid)$fatal(1,"early 90 transfer");
  if(mode!==bus_address[3:0]||cd_in!==bus_wdata||(!csw_n)!==bus_write)$fatal(1,"90 data");
  count90=count90+1;wait_n<=0;delay90<=4;cd_out<=8'hb0|{4'd0,mode};
 end else if(delay90>0)begin
  delay90<=delay90-1;if(delay90==1)wait_n<=1;
 end
 if(bus_valid&&bus_ready)begin
  if(!route_valid)$fatal(1,"early ack");acks=acks+1;
 end
 if(conflict&&route_valid)$fatal(1,"conflict forwarded");
end
task rearm;
 begin
  @(negedge clk);new_session=1;quiescent=1;
  @(negedge clk);new_session=0;
  if(selected_valid)$fatal(1,"rearm failed");
 end
endtask
task access(input [7:0] addr,input bit wr,input bit first);
 integer old68,old90,oldack,t;
 reg target;
 begin
  target=addr[7:4]==6;
  @(negedge clk);old68=count68;old90=count90;oldack=acks;
  bus_address=addr;bus_write=wr;bus_wdata=8'h57;bus_valid=1;bus_ioreq=1;
  if(first)begin
   quiescent=0;backend_ready=0;
   repeat(12)begin @(negedge clk);if(route_valid||bus_ready||!((run68&&!mode90)||(run90&&mode90)))$fatal(1,"failed drain");end
   quiescent=1;
   repeat(10)begin @(negedge clk);if(route_valid||bus_ready)$fatal(1,"early forward");end
   backend_ready=1;
  end
  t=0;
  // Check ready before next rising edge. Hold request through acceptance.
  #1;
  while(!bus_ready)begin @(negedge clk);t=t+1;if(t>300)$fatal(1,"host timeout %h",addr);end
  if(!selected_valid||selected90!==target)$fatal(1,"owner error");
  if(!wr&&(!bus_rdata_en||bus_rdata!==(target?(8'hb0|{4'd0,addr[3:0]}):(8'ha0|{5'd0,addr[2:0]}))))$fatal(1,"read data %h",addr);
  @(negedge clk);bus_valid=0;bus_ioreq=0;
  repeat(3)@(negedge clk);
  if(count68-old68!=(!target)||count90-old90!=target||acks-oldack!=1)$fatal(1,"lost/duplicate cycle");
  tests=tests+1;
  $display("TRACE_BOOT port=%h write=%b first=%b owner90=%b latency=%0d",addr,wr,first,target,t);
 end
endtask
task ignored(input [7:0] addr,input bit io,input bit expect_conflict);
 integer n;
 begin
  @(negedge clk);n=acks;bus_valid=1;bus_ioreq=io;bus_address=addr;
  repeat(8)begin @(negedge clk);if(route_valid||bus_ready||conflict!==expect_conflict)$fatal(1,"unrelated/conflict %h",addr);end
  bus_valid=0;bus_ioreq=0;
  repeat(2)@(negedge clk);
  if(acks!=n)$fatal(1,"unexpected ack");
  if(expect_conflict)conflicts=conflicts+1;
 end
endtask
initial begin
 repeat(5)@(negedge clk);reset_n=1;
 repeat(6)@(negedge clk);
 if(!delayed_busy||run68||run90)$fatal(1,"early boot");
 initial_busy=0;
 #1;if(!delayed_busy||run68||run90)$fatal(1,"startup not retimed");
 @(negedge clk);if(delayed_busy||!run68||run90)$fatal(1,"startup did not release");
 ignored(8'h8e,1,0);ignored(8'h98,1,0);ignored(8'h60,0,0);
 access(8'h64,1,1);access(8'h63,1,0);access(8'h65,0,0);
 ignored(8'h89,1,1);ignored(8'h8e,1,0);
 rearm();access(8'h8d,1,1);access(8'h8f,0,0);access(8'h89,1,0);
 ignored(8'h65,1,1);
 rearm();access(8'h8c,0,1);access(8'h88,1,0);
 rearm();access(8'h65,0,1);access(8'h60,1,0);
 if(tests!=10||count68!=5||count90!=5||acks!=10||changes!=3||conflicts!=2||legacy_missed)$fatal(1,"totals");
 $display("PASS AUTO_BOOT transfers=%0d owner_changes=%0d legacy=%0d v9990=%0d conflicts=%0d",tests,changes,count68,count90,conflicts);
 $finish;
end
initial begin #100000;$fatal(1,"global timeout");end
endmodule
