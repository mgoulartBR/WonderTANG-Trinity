`timescale 1ns/1ps
// Functional phase model only: NOT a vendor SDRAM timing model.
module burst_sdram_split_tb;
reg clk=0; always #5 clk=~clk;
wire clk_sdram=~clk;
reg reset_n=0;
wire sdram_init_busy,req_ready,done,bus_rdata_en;
reg [22:2] bus_address=0;
reg bus_valid=0,bus_write=0,bus_refresh=0,burst2=0;
reg [31:0] bus_wdata=0,bus_wdata1=0;
reg [3:0] bus_wdata_mask=15,bus_wdata_mask1=15;
wire [31:0] bus_rdata,bus_rdata1;
wire O_sdram_clk,O_sdram_cke,O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n;
wire [31:0] sim_dq_in,sim_dq_out;
wire sim_dq_oe;
wire [10:0] O_sdram_addr;
wire [1:0] O_sdram_ba;
wire [3:0] O_sdram_dqm;
trinity_sdram_burst_split #(.FREQ(85500000)) dut(.*);
reg [31:0] mem[0:262143],gold[0:262143];
reg [10:0] row_addr[0:3];
reg [31:0] model_dq=0;
reg drive=0;
assign sim_dq_in=drive?model_dq:32'd0;
wire [3:0] cmd={O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n};
integer waddr=0,rdaddr=0,rd_delay=0,write_second=0,read_second=0;
integer modes=0,reads=0,writes=0,refreshes=0;
integer l;
always @(posedge clk_sdram) if(reset_n && O_sdram_cke) begin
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
   modes=modes+1;
  end
  4'b0001:refreshes=refreshes+1;
  4'b0011:row_addr[O_sdram_ba]=O_sdram_addr;
  4'b0100:begin
   waddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(waddr>=262144||!O_sdram_addr[10])$fatal(1,"bad write addr");
   for(l=0;l<4;l=l+1)if(!O_sdram_dqm[l])begin
    if(!sim_dq_oe || ^sim_dq_out[l*8+:8]===1'bx)$fatal(1,"unknown first write");
    mem[waddr][l*8+:8]=sim_dq_out[l*8+:8];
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
integer i,t,n=0,legacy=0,burst=0,rfcount=0,max_rd=0,max_done=0;
reg [31:0] rng=32'hD437EB51;
function [31:0] rnd(input [31:0] x);
 begin rnd=x^(x<<13);rnd=rnd^(rnd>>17);rnd=rnd^(rnd<<5);end
endfunction
task operation(input [20:0] a,input bit wr,input bit rf,input bit two,
               input [31:0] d0,d1,input [3:0] m0,m1);
 integer cycles, seen, q;
 reg [31:0] expect0,expect1;
 begin
  @(negedge clk);while(!req_ready)@(negedge clk);
  bus_address=a;bus_write=wr;bus_refresh=rf;bus_valid=!rf;burst2=two;
  bus_wdata=d0;bus_wdata1=d1;bus_wdata_mask=m0;bus_wdata_mask1=m1;
  expect0=gold[a];expect1=gold[a^1];
  if(wr&&!rf) for(q=0;q<4;q=q+1)begin
   if(!m0[q])gold[a][q*8+:8]=d0[q*8+:8];
   if(two&&!m1[q])gold[a^1][q*8+:8]=d1[q*8+:8];
  end
  @(negedge clk);bus_valid=0;bus_refresh=0;
  // The backend must preserve payload even after acceptance.
  bus_address=~a;bus_wdata=~d0;bus_wdata1=~d1;
  bus_write=0;burst2=0;bus_wdata_mask=15;bus_wdata_mask1=15;
  cycles=0;seen=0;
  while(!done)begin
   if(bus_rdata_en)begin
    if(wr||rf||bus_rdata!==expect0)$fatal(1,"first beat mismatch at %h got=%h expected=%h",a,bus_rdata,expect0);
    if(cycles!=7)$fatal(1,"legacy read latency changed: %d",cycles);
    seen=seen+1;if(cycles>max_rd)max_rd=cycles;
   end
   @(negedge clk);cycles=cycles+1;
   if(cycles>20)$fatal(1,"completion timeout");
  end
  if(!wr&&!rf)begin
   if(seen!=1)$fatal(1,"missing/duplicate first beat");
   if(two&&bus_rdata1!==expect1)$fatal(1,"second beat %h got=%h expected=%h",a,bus_rdata1,expect1);
  end
  if(cycles>max_done)max_done=cycles;
  n=n+1;if(rf)rfcount=rfcount+1;else if(two)burst=burst+1;else legacy=legacy+1;
 end
endtask
initial begin
 for(i=0;i<262144;i=i+1)begin rng=rnd(rng);mem[i]=rng;gold[i]=rng;end
 repeat(4)@(negedge clk);reset_n=1;
 while(!req_ready)@(negedge clk);
 if(modes!=1||refreshes!=2)$fatal(1,"init sequence modes=%d refreshes=%d",modes,refreshes);
 for(i=0;i<16;i=i+1)begin
  operation(i,1,0,0,32'h12345678,0,i,15);operation(i,0,0,0,0,0,15,15);
  operation(21'h3fff0+i,1,0,1,32'ha1b2c3d4,32'h98765432,i,15-i);
  operation(21'h3fff0+i,0,0,1,0,0,15,15);
 end
 for(t=0;t<1000;t=t+1)begin
  rng=rnd(rng);
  operation({3'd0,rng[17:0]},1,0,rng[18],rng,~rng,rng[23:20],rng[27:24]);
  operation({3'd0,rng[17:0]},0,0,rng[18],0,0,15,15);
  if(t%50==0)operation(0,0,1,0,0,0,15,15);
 end
 for(i=0;i<262144;i=i+1)if(mem[i]!==gold[i])$fatal(1,"memory corruption at %h",i);
 if(reads+writes+rfcount!=n||refreshes!=rfcount+2)$fatal(1,"command count");
 $display("PASS SDRAM_SPLIT operations=%0d legacy=%0d burst=%0d refresh=%0d first_read_cycles=%0d max_done_cycles=%0d",n,legacy,burst,rfcount,max_rd,max_done);
 $finish;
end
initial begin #10000000;$fatal(1,"timeout");end
endmodule
