`timescale 1ns/1ps
module fifo_banks_tb;
 reg CLK=0;always #5 CLK=~CLK;
 reg RESET_n=0,CLK_EN=0,CLEAR=0,ENQUEUE=0,DEQUEUE=0;
 reg [1:0] CLRM=0;
 reg [4:0] ENQUEUE_COUNT=0,DEQUEUE_COUNT=0;
 reg [3:0] DEQUEUE_SHIFT=0,ENQUEUE_SHIFT=0;
 reg [31:0] ENQUEUE_DATA=0;
 wire [5:0] free0,free1,avail0,avail1;
 wire [31:0] data0,data1;
 fifo_v37 a(.RESET_n(RESET_n),.CLK(CLK),.CLK_EN(CLK_EN),.CLRM(CLRM),
 .FREE_COUNT(free0),.AVAIL_COUNT(avail0),.CLEAR(CLEAR),.ENQUEUE(ENQUEUE),.ENQUEUE_COUNT(ENQUEUE_COUNT),
 `ifdef TEST
 .ENQUEUE_SHIFT(ENQUEUE_SHIFT),
 `endif
 .ENQUEUE_DATA(ENQUEUE_DATA),.DEQUEUE(DEQUEUE),.DEQUEUE_COUNT(DEQUEUE_COUNT),.DEQUEUE_SHIFT(DEQUEUE_SHIFT),.DEQUEUE_DATA(data0));
 fifo_v38 b(.RESET_n(RESET_n),.CLK(CLK),.CLK_EN(CLK_EN),.CLRM(CLRM),
 .FREE_COUNT(free1),.AVAIL_COUNT(avail1),.CLEAR(CLEAR),.ENQUEUE(ENQUEUE),.ENQUEUE_COUNT(ENQUEUE_COUNT),
 `ifdef TEST
 .ENQUEUE_SHIFT(ENQUEUE_SHIFT),
 `endif
 .ENQUEUE_DATA(ENQUEUE_DATA),.DEQUEUE(DEQUEUE),.DEQUEUE_COUNT(DEQUEUE_COUNT),.DEQUEUE_SHIFT(DEQUEUE_SHIFT),.DEQUEUE_DATA(data1));
 integer cycles=0;
 reg [511:0] read_coverage=0;
 reg [31:0] rng=32'h12345678;
 function [31:0] step(input [31:0] s);
   reg [31:0] x;
   begin x=s^(s<<13);x=x^(x>>17);step=x^(x<<5);end
 endfunction
 task check;
 begin
  if(a.buffer!==b.buffer||a.w_ptr!==b.w_ptr||a.r_ptr!==b.r_ptr||free0!==free1||avail0!==avail1||data0!==data1)
   $fatal(1,"FIFO mismatch cycle=%0d mode=%0d ptr=%0d/%0d buffer=%h/%h data=%h/%h",cycles,CLRM,a.w_ptr,a.r_ptr,a.buffer,b.buffer,data0,data1);
  cycles=cycles+1;
 end
 endtask
 initial begin
  repeat(4)@(negedge CLK);
  RESET_n=1;
  // Fill all lanes to avoid a vacuous comparison with unknown values.
  CLK_EN=1;ENQUEUE=1;ENQUEUE_COUNT=16;ENQUEUE_DATA=32'hb7e231ca;
  @(negedge CLK);ENQUEUE_DATA=32'ha912dc54;
  @(negedge CLK);ENQUEUE=0;
  repeat(2)@(negedge CLK);
  if(^a.buffer===1'bx||a.buffer!==b.buffer)$fatal(1,"fill");
  for(integer k=0;k<100000;k=k+1)begin
   rng=step(rng);CLRM=rng[1:0];CLK_EN=rng[2];ENQUEUE=rng[3];DEQUEUE=rng[4];
   ENQUEUE_COUNT=rng[9:5];DEQUEUE_COUNT=rng[14:10];
   DEQUEUE_SHIFT=rng[18:15];ENQUEUE_SHIFT=rng[22:19];
   CLEAR=(rng[31:24]==0);RESET_n=(rng[30:23]!=0);
   rng=step(rng);ENQUEUE_DATA=rng;
   #1;
   if(RESET_n && !CLEAR && CLK_EN && DEQUEUE)
    read_coverage[{a.r_ptr,DEQUEUE_SHIFT}]=1;
   @(negedge CLK);check();
  end
  if(!(&read_coverage)) $fatal(1,"FIFO missing pointer/shift pair coverage");
  $display("PASS FIFO_BANK_RTL cycles=%0d pointer_shift_pairs=512",cycles);$finish;
 end
endmodule
