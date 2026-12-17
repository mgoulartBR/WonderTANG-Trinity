`timescale 1ns/1ps
module bus_tb;
reg clk=0;
always #5 clk=~clk;
reg reset_n=0, ioreq_n=1, rd_n=1, wr_n=1;
reg [7:0] host_addr=0, host_data=0;
wire [2:0] buf_cs;
wire [7:0] buf_d= !buf_cs[2] ? {3'b111,reset_n,2'b11,ioreq_n,1'b1} :
                 !buf_cs[1] ? host_addr : 8'hFF;
tri [7:0] slot_data;
assign slot_data= !wr_n ? host_data : 8'hZZ;
wire slot_int, slot_data_dir, slot_busdir_n, slot_reset_n;
wire [7:0] bus_address,bus_wdata,bus_rdata;
wire bus_ioreq,bus_write,bus_valid,bus_ready,bus_rdata_en;
msx_slot_trinity slot(
 .clk(clk),.initial_busy(1'b0),.p_slot_wr_n(wr_n),.p_slot_rd_n(rd_n),
 .p_slot_data(slot_data),.p_slot_int(slot_int),.p_slot_data_dir(slot_data_dir),
 .p_busdir_n(slot_busdir_n),.p_slot_reset_n(slot_reset_n),.p_buf_cs(buf_cs),
 .p_buf_d(buf_d),.int_n(1'b1),.bus_address(bus_address),.bus_ioreq(bus_ioreq),
 .bus_write(bus_write),.bus_valid(bus_valid),.bus_ready(bus_ready),
 .bus_wdata(bus_wdata),.bus_rdata(bus_rdata),.bus_rdata_en(bus_rdata_en),.dipsw(1'b0));
wire [2:0] legacy_address;
wire legacy_ioreq,legacy_write,legacy_valid;
wire [7:0] legacy_wdata;
wire legacy_ready=legacy_valid;
wire legacy_rdata_en=legacy_valid && !legacy_write;
wire [7:0] legacy_rdata=8'hA0 | {5'd0,legacy_address};
wire csr_n,csw_n,busy90;
wire [3:0] mode;
wire [7:0] cd_in;
reg [7:0] cd_out=0;
reg wait_n=1;
trinity_cpu_router route(
 .clk(clk),.reset_n(slot_reset_n),.bus_address(bus_address),.bus_wdata(bus_wdata),
 .bus_ioreq(bus_ioreq),.bus_write(bus_write),.bus_valid(bus_valid),
 .bus_ready(bus_ready),.bus_rdata_en(bus_rdata_en),.bus_rdata(bus_rdata),
 .legacy_address(legacy_address),.legacy_ioreq(legacy_ioreq),.legacy_write(legacy_write),
 .legacy_valid(legacy_valid),.legacy_wdata(legacy_wdata),.legacy_ready(legacy_ready),
 .legacy_rdata_en(legacy_rdata_en),.legacy_rdata(legacy_rdata),
 .csr_n(csr_n),.csw_n(csw_n),.mode(mode),.cd_in(cd_in),.cd_out(cd_out),
 .wait_n(wait_n),.busy90(busy90));
integer count68=0,count90=0,acks=0,delay90=0,expect68,expect90;
integer tests=0, a, w, pass68=0, pass90=0, pass_other=0;
reg expected_write=0;
reg [7:0] expected_addr=0,expected_data=0;
reg [7:0] pending_data=0;
reg prev_csr=1,prev_csw=1;
always @(posedge clk) begin
 if(!slot_reset_n) begin wait_n<=1; delay90<=0; prev_csr<=1;prev_csw<=1; end
 else begin
  prev_csr<=csr_n;prev_csw<=csw_n;
  if(legacy_valid) begin
   count68<=count68+1;
   if(legacy_address!==expected_addr[2:0] || legacy_write!==expected_write ||
      (legacy_write && legacy_wdata!==expected_data)) $fatal(1,"legacy mismatch");
  end
  if(bus_valid && bus_ready) acks<=acks+1;
  if(!csr_n && !csw_n) $fatal(1,"both strobes active");
  if((prev_csr&&!csr_n)||(prev_csw&&!csw_n)) begin
   count90<=count90+1;
   if(mode!==expected_addr[3:0] || (!csw_n)!==expected_write ||
     (!csw_n && cd_in!==expected_data)) $fatal(1,"V9990 mismatch");
   if(mode==0 || mode==1) begin
    wait_n<=0; delay90<=3+expected_data[2:0]; pending_data<=8'hB0|{4'd0,mode};
   end else begin
    wait_n<=1; cd_out<=8'hB0|{4'd0,mode};
   end
  end else if(delay90>0) begin
   delay90<=delay90-1;
   if(delay90==1) begin wait_n<=1;cd_out<=pending_data;end
   if(bus_ready) $fatal(1,"premature acknowledgement");
  end
 end
end
task transaction(input [7:0] addr,input bit write_op,input [7:0] data);
 integer old68,old90,oldack;
 begin
  @(negedge clk);
  expected_addr=addr;expected_write=write_op;expected_data=data;
  expect68=(addr>=8'h88 && addr<=8'h8F && addr!=8'h8E);
  expect90=(addr>=8'h60 && addr<=8'h6F);
  old68=count68;old90=count90;oldack=acks;
  host_addr=addr;host_data=data; ioreq_n=0;wr_n=!write_op;rd_n=write_op;
  repeat(48) @(negedge clk);
  if(count68-old68!=expect68 || count90-old90!=expect90 ||
     acks-oldack!=(expect68+expect90))
     $fatal(1,"port=%02x write=%d counts=%d,%d,%d expected=%d,%d",addr,write_op,count68-old68,count90-old90,acks-oldack,expect68,expect90);
  if(!write_op && (expect68||expect90)) begin
   if(slot_busdir_n!==0 || slot_data_dir!==0) $fatal(1,"read direction %02x",addr);
   if(slot_data!==(expect90 ? (8'hB0 | {4'd0,addr[3:0]}) : (8'hA0|{5'd0,addr[2:0]})))
      $fatal(1,"read data %02x got %02x",addr,slot_data);
  end else if(slot_busdir_n!==1 || slot_data_dir!==1) $fatal(1,"claimed wrong bus %02x",addr);
  if(!write_op && !(expect68||expect90) && slot_data!==8'hZZ)
     $fatal(1,"unrelated read driven %02x",addr);
  ioreq_n=1;wr_n=1;rd_n=1;
  repeat(24) @(negedge clk);
  if(slot_busdir_n!==1 || slot_data!==8'hZZ) $fatal(1,"bus not released");
  tests=tests+1; pass68=pass68+expect68;pass90=pass90+expect90;
  pass_other=pass_other+!(expect68||expect90);
 end
endtask
initial begin
 repeat(15) @(negedge clk);reset_n=1;repeat(15) @(negedge clk);
 for(a=0;a<256;a=a+1) for(w=0;w<2;w=w+1) transaction(a,w,8'hA5^a);
 repeat(32) begin
  transaction(8'h60,1,$random);transaction(8'h61,0,$random);
  transaction(8'h8D,1,$random);transaction(8'h8F,0,$random);transaction(8'h8E,0,0);
 end
 $display("PASS BUS_INTEGRATION total=%0d legacy=%0d v9990=%0d unrelated=%0d",tests,pass68,pass90,pass_other);
 $finish;
end
initial begin #1000000; $fatal(1,"timeout");end
endmodule
