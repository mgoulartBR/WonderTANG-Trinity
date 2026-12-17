`timescale 1ns/1ps
module slot_wait_tb;
reg clk=0; always #5 clk=~clk;
reg reset_n=0, ioreq_n=1, rd_n=1, wr_n=1;
reg [7:0] host_addr=0, host_data=0;
wire [2:0] buf_cs;
wire [7:0] buf_d= !buf_cs[2] ? {3'b111,reset_n,2'b11,ioreq_n,1'b1} :
                  !buf_cs[1] ? host_addr : 8'hFF;
tri [7:0] slot_data;
assign slot_data= !wr_n ? host_data : 8'hZZ;
wire slot_int,slot_data_dir,slot_busdir_n,slot_reset_n,slot_wait;
wire [7:0] bus_address,bus_wdata,bus_rdata;
wire bus_ioreq,bus_write,bus_valid,bus_ready,bus_rdata_en;
wire route_ioreq,route_valid,conflict,selected_valid,selected90,run68,run90,switch_safe,mode90_req;
reg mode90=0, new_session=0, quiescent=1;
msx_slot_trinity #(.WAIT_ENABLE(1)) slot(
 .clk(clk),.initial_busy(1'b0),.p_slot_wr_n(wr_n),.p_slot_rd_n(rd_n),
 .p_slot_data(slot_data),.p_slot_int(slot_int),.p_slot_data_dir(slot_data_dir),
 .p_busdir_n(slot_busdir_n),.p_slot_reset_n(slot_reset_n),.p_buf_cs(buf_cs),
 .p_buf_d(buf_d),.int_n(1'b1),.bus_address(bus_address),.bus_ioreq(bus_ioreq),
 .bus_write(bus_write),.bus_valid(bus_valid),.bus_ready(bus_ready),
 .bus_wdata(bus_wdata),.bus_rdata(bus_rdata),.bus_rdata_en(bus_rdata_en),.dipsw(1'b0),
 .selected_valid(selected_valid),.selected90(selected90),.p_slot_wait(slot_wait));
`ifdef SLOT_GOLD
wire [2:0] gold_buf_cs;
wire [7:0] gold_buf_d= !gold_buf_cs[2] ? {3'b111,reset_n,2'b11,ioreq_n,1'b1} :
                       !gold_buf_cs[1] ? host_addr : 8'hFF;
tri [7:0] gold_data;
assign gold_data= !wr_n ? host_data : 8'hZZ;
wire gold_int,gold_dir,gold_busdir,gold_reset,gold_wait;
wire [7:0] gold_addr,gold_wdata;
wire gold_ioreq,gold_write,gold_valid;
msx_slot_trinity_gold #(.WAIT_ENABLE(1)) gold(
 .clk(clk),.initial_busy(1'b0),.p_slot_wr_n(wr_n),.p_slot_rd_n(rd_n),
 .p_slot_data(gold_data),.p_slot_int(gold_int),.p_slot_data_dir(gold_dir),
 .p_busdir_n(gold_busdir),.p_slot_reset_n(gold_reset),.p_buf_cs(gold_buf_cs),
 .p_buf_d(gold_buf_d),.int_n(1'b1),.bus_address(gold_addr),.bus_ioreq(gold_ioreq),
 .bus_write(gold_write),.bus_valid(gold_valid),.bus_ready(bus_ready),
 .bus_wdata(gold_wdata),.bus_rdata(bus_rdata),.bus_rdata_en(bus_rdata_en),.dipsw(1'b0),
 .selected_valid(selected_valid),.selected90(selected90),.p_slot_wait(gold_wait));
integer gold_checks=0;
always @(negedge clk) begin
 #1;
 if(slot_reset_n && gold_reset) begin
  if({gold_int,gold_dir,gold_busdir,gold_buf_cs,gold_wait,gold_ioreq,gold_valid,gold_write}
     !== {slot_int,slot_data_dir,slot_busdir_n,buf_cs,slot_wait,bus_ioreq,bus_valid,bus_write})
    $fatal(1,"V71 GOLD control mismatch at %t addr=%h",$time,host_addr);
  if(gold_data!==slot_data)$fatal(1,"V71 GOLD physical data mismatch");
  if(bus_ioreq && gold_addr!==bus_address)$fatal(1,"V71 GOLD address mismatch");
  if(bus_valid && bus_write && gold_wdata!==bus_wdata)$fatal(1,"V71 GOLD write data mismatch");
  gold_checks=gold_checks+1;
 end
end
`endif
trinity_auto_boot select_core(.clk(clk),.reset_n(slot_reset_n),.initial_busy(1'b0),
 .new_session(new_session&&!slot_wait&&!bus_ioreq),.quiescent(quiescent),
 .mode90(mode90),.bus_valid(bus_valid),.bus_ioreq(bus_ioreq),.bus_address(bus_address),
 .route_ioreq(route_ioreq),.route_valid(route_valid),.conflict(conflict),
 .selected_valid(selected_valid),.selected90(selected90),.run68(run68),.run90(run90),
 .switch_safe(switch_safe),.mode90_req(mode90_req));
// Owner commit model only; actual arbiter independently tested by auto_boot_tb.
always @(posedge clk) if(!slot_reset_n) mode90<=0;
 else if(switch_safe) mode90<=mode90_req;
wire [2:0] legacy_address;
wire legacy_ioreq,legacy_write,legacy_valid;
wire [7:0] legacy_wdata;
wire legacy_ready=run68;
reg legacy_rdata_en=0;
reg [7:0] legacy_rdata=0;
wire csr_n,csw_n,busy90;
wire [3:0] mode;
wire [7:0] cd_in;
reg [7:0] cd_out=0;
reg wait_n=1;
trinity_cpu_router route(.clk(clk),.reset_n(slot_reset_n),.bus_address(bus_address),
 .bus_wdata(bus_wdata),.bus_ioreq(route_ioreq),.bus_write(bus_write),
 .bus_valid(route_valid),.bus_ready(bus_ready),.bus_rdata_en(bus_rdata_en),.bus_rdata(bus_rdata),
 .legacy_address(legacy_address),.legacy_ioreq(legacy_ioreq),.legacy_write(legacy_write),
 .legacy_valid(legacy_valid),.legacy_wdata(legacy_wdata),.legacy_ready(legacy_ready),
 .legacy_rdata_en(legacy_rdata_en),.legacy_rdata(legacy_rdata),
 .csr_n(csr_n),.csw_n(csw_n),.mode(mode),.cd_in(cd_in),.cd_out(cd_out),.wait_n(wait_n),.busy90(busy90));
integer count68=0,count90=0,acks=0,delay68=0,delay90=0;
integer tests=0,claimed=0,ignored=0,maxwait=0,a,w;
reg [7:0] pending68=0,pending90=0;
always @(posedge clk) begin
 legacy_rdata_en<=0;
 if(!slot_reset_n)begin delay68<=0; delay90<=0; wait_n<=1;end
 else begin
  if(run68&&run90)$fatal(1,"both cores active");
  if(conflict)$fatal(1,"inactive port was claimed by slot");
  if(legacy_valid&&legacy_ready)begin
   count68<=count68+1;
   if(!run68||!selected_valid||legacy_address!==host_addr[2:0]||
      legacy_write!==!wr_n||(legacy_write&&legacy_wdata!==host_data))
      $fatal(1,"legacy mismatch");
   if(!legacy_write)begin delay68<=8; pending68<=8'ha0|{5'd0,legacy_address};end
  end else if(delay68>0)begin
   delay68<=delay68-1;
   if(delay68==1)begin legacy_rdata_en<=1; legacy_rdata<=pending68;end
  end
  if(!csw_n||!csr_n)begin
   count90<=count90+1;
   if(!run90||!selected_valid||mode!==host_addr[3:0]||
      (!csw_n)!==(!wr_n)||(!csw_n&&cd_in!==host_data))
      $fatal(1,"V9990 mismatch");
   wait_n<=0; delay90<=8+host_data[2:0]; pending90<=8'hb0|{4'd0,mode};
  end else if(delay90>0)begin
   delay90<=delay90-1;
   if(delay90==1)begin wait_n<=1;cd_out<=pending90;end
  end
  if(bus_valid&&bus_ready)acks<=acks+1;
 end
end

task transaction(input [7:0] addr,input bit wr,input bit io,input bit expect_hit,input bit owner90,input bit first);
 integer n68,n90,na,t,first_wait;
 reg seen_wait;
 begin
  @(negedge clk); n68=count68; n90=count90; na=acks;
  host_addr=addr;host_data=addr^8'h57; ioreq_n=!io; wr_n=!wr; rd_n=wr;
  if(first)quiescent=0;
  seen_wait=0;first_wait=-1;
  // Model host which samples WAIT after ten fabric clocks, then waits
  // while asserted. This is not a physical Z80/R800 timing proof.
  for(t=0;t<10;t=t+1)begin
   @(negedge clk);
   if(slot_wait)begin seen_wait=1;if(first_wait<0)first_wait=t+1;end
   if(!expect_hit&&(slot_wait||!slot_busdir_n||!slot_data_dir))
      $fatal(1,"unrelated claimed port=%h",addr);
  end
  if(first && !slot_wait)$fatal(1,"first request not held");
  if(expect_hit&&!seen_wait)$fatal(1,"WAIT not asserted before sample port=%h",addr);
  while(slot_wait)begin
   @(negedge clk);t=t+1;
   if(first&&t==45)quiescent=1;
   if(t>300)$fatal(1,"WAIT timeout port=%h first=%d",addr,first);
  end
  if(first && t<45)$fatal(1,"released before drain");
  if(expect_hit)begin
   if(!selected_valid||selected90!==owner90)$fatal(1,"wrong owner");
   if(!wr&&(slot_data!==(owner90?(8'hb0|{4'd0,addr[3:0]}):(8'ha0|{5'd0,addr[2:0]}))||
       slot_busdir_n!==0||slot_data_dir!==0))
       $fatal(1,"read released before byte port=%h data=%h",addr,slot_data);
   claimed=claimed+1;
  end else begin
   ignored=ignored+1;
   if(!wr&&slot_data!==8'hzz)$fatal(1,"foreign read driven");
  end
  if(t>maxwait)maxwait=t;
  if(count68-n68!=(expect_hit&&!owner90)||count90-n90!=(expect_hit&&owner90)||
     acks-na!=expect_hit)$fatal(1,"lost/duplicate cycle port=%h counts=%d,%d,%d",addr,count68-n68,count90-n90,acks-na);
  // Keep the strobes for two more cycles after WAIT release to check
  // no duplicate issue and no early data-direction release.
  repeat(2)@(negedge clk);
  if(slot_wait||acks-na!=expect_hit)$fatal(1,"duplicate wait/ack");
  ioreq_n=1;wr_n=1;rd_n=1;
  repeat(12)@(negedge clk);
  if(slot_wait||slot_busdir_n!==1||slot_data!==8'hzz)$fatal(1,"bus not released");
  if(first)$display("TRACE_FIRST port=%h write=%d owner90=%d assert=%d total=%d",addr,wr,owner90,first_wait,t);
  tests=tests+1;
 end
endtask
task rearm;
 begin
  @(negedge clk);new_session=1;
  @(negedge clk);new_session=0;#1;
  if(selected_valid)$fatal(1,"rearm failed");
 end
endtask
initial begin
 repeat(15)@(negedge clk);reset_n=1;repeat(15)@(negedge clk);
 transaction(8'h8e,0,1,0,0,0);
 transaction(8'h60,0,0,0,0,0);
 transaction(8'h64,1,1,1,1,1);
 for(a=0;a<256;a=a+1)for(w=0;w<2;w=w+1)
   transaction(a,w,1,(a>=96&&a<=111),1,0);
 rearm();
 transaction(8'h89,0,1,1,0,1);
 for(a=0;a<256;a=a+1)for(w=0;w<2;w=w+1)
   transaction(a,w,1,(a>=136&&a<=143&&a!=142),0,0);
 rearm();transaction(8'h65,0,1,1,1,1);
 rearm();transaction(8'h8d,1,1,1,0,1);
 if(tests!=1030||claimed!=50||ignored!=980||count68!=16||count90!=34||acks!=50)
    $fatal(1,"totals tests=%d claimed=%d ignored=%d legacy=%d v9990=%d acks=%d",tests,claimed,ignored,count68,count90,acks);
 $display("PASS SLOT_WAIT total=%d claimed=%d ignored=%d legacy=%d v9990=%d max_clocks=%d",tests,claimed,ignored,count68,count90,maxwait);
 `ifdef SLOT_GOLD
 if(gold_checks<10000)$fatal(1,"insufficient gold checks");
 $display("PASS SLOT_GOLD cycles=%d",gold_checks);
 `endif
 $finish;
end
initial begin #2000000;$fatal(1,"global timeout");end
endmodule
