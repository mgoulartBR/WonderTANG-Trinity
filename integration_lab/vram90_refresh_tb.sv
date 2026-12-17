`timescale 1ns/1ps
module vram90_refresh_tb;
reg clk=0; always #5 clk=~clk;
reg reset_n=0,oe_n=1,we_n=1,rfsh_n=1;
reg [18:0] addr=0;
reg [31:0] din=0;
reg [2:0] size=0;
wire ack_n,req_valid,req_write,req_refresh,req_burst2;
wire [20:0] req_word;
wire [31:0] dout,req_data0,req_data1;
wire [3:0] req_mask0,req_mask1;
reg req_ready=0,done=0;
reg [31:0] rdata0=0,rdata1=0;
vram90_refresh_adapter dut(.*);
integer i,j,k,s,t,n=0,commands=0,refreshes=0;
reg [7:0] mem[0:524287],gold[0:524287];
reg [31:0] expected,word0,word1;
reg [31:0] rng=32'hAD443215;
function [31:0] rand32;
 input [31:0] x;
 begin rand32=x^(x<<13);rand32=rand32^(rand32>>17);rand32=rand32^(rand32<<5);end
endfunction
task operation(input [18:0] a,input [2:0] sz,input [31:0] d,input bit wr,input bit rf);
 integer b,b2,l,step,offset,idx,del;
 reg [31:0] exp;
 reg strided;
 begin
  @(negedge clk);addr=a;size=sz;din=d;oe_n=wr||rf;we_n=!wr||rf;rfsh_n=!rf;
  @(negedge clk);
  if(ack_n!==0) $fatal(1,"ACK did not assert");
  oe_n=1;we_n=1;rfsh_n=1; // same handshake as real core
  b=(a>>2)*4;b2=b^4;strided=(sz==3||sz==7)&&!rf;
  // Hold backend not-ready and alter live input, to verify request latching.
  addr=~a;size=~sz;din=~d;
  del=(a%4)+1;
  repeat(del) begin @(negedge clk);if(req_valid!==1||ack_n!==0)
    $fatal(1,"request lost under backpressure");end
  if(req_word!==21'h20000+(a>>2)||req_word<21'h20000||req_word>21'h3FFFF||
    req_write!==wr||req_refresh!==rf||req_burst2!==strided)
    $fatal(1,"request metadata addr=%h size=%d",a,sz);
  if(rf) refreshes=refreshes+1;
  else if(wr) begin
    // Independent byte oracle: ascending normal lanes, even/odd interleaved
    // lanes of both words, or 16-bit aligned within the current word.
    if(strided) begin
      for(l=0;l<4;l=l+1) begin
        idx=(l<2?b:b2)+(l%2)*2+(sz==7);gold[idx]=d[l*8+:8];
      end
    end else if(sz==2) begin
      for(l=0;l<4;l=l+1) gold[b+l]=d[l*8+:8];
    end else if(sz==1) begin
      offset=a[1]*2;gold[b+offset]=d[7:0];gold[b+offset+1]=d[15:8];
    end else gold[a]=d[7:0];
    for(l=0;l<4;l=l+1) begin
      if(!req_mask0[l])mem[b+l]=req_data0[l*8+:8];
      if(strided && !req_mask1[l])mem[b2+l]=req_data1[l*8+:8];
    end
    for(l=0;l<4;l=l+1) if(mem[b+l]!==gold[b+l] || mem[b2+l]!==gold[b2+l])
      $fatal(1,"write lane mismatch addr=%h size=%d",a,sz);
  end else begin
    if(req_mask0!==4'hF ||req_mask1!==4'hF) $fatal(1,"read mask");
    exp=0;
    if(strided) for(l=0;l<4;l=l+1) begin
       idx=(l<2?b:b2)+(l%2)*2+(sz==7);exp[l*8+:8]=gold[idx];end
    else for(l=0;l<4;l=l+1) if(a+l<b+4) exp[l*8+:8]=gold[a+l];
  end
  // model backend reads aligned words in burst order
  rdata0={mem[b+3],mem[b+2],mem[b+1],mem[b]};
  rdata1={mem[b2+3],mem[b2+2],mem[b2+1],mem[b2]};
  req_ready=1;@(negedge clk);req_ready=0;commands=commands+1;
  repeat(del) begin @(negedge clk);
    if(ack_n!==0||req_valid!==0)$fatal(1,"early ack / duplicate request");end
  // Actual nonpipelined backend: READY rises one clock before DONE.
  req_ready=1;
  @(negedge clk);done=1;
  @(negedge clk);done=0;req_ready=0;
  if(ack_n!==1)$fatal(1,"no completion");
  if(!wr&&!rf&&dout!==exp)$fatal(1,"read mismatch addr=%h size=%d got=%h want=%h",a,sz,dout,exp);
  n=n+1;
 end
endtask
initial begin
 for(i=0;i<524288;i=i+1) begin rng=rand32(rng);mem[i]=rng[7:0];gold[i]=rng[7:0];end
 repeat(4) @(negedge clk);reset_n=1;
 // All low address bits, modes, end of memory, and both burst directions.
 for(s=0;s<8;s=s+1) for(i=0;i<8;i=i+1) begin
   operation(i,s,32'h12345678,1,0);operation(i,s,0,0,0);
   operation(19'h7FFF8+i,s,32'hA1B2C3D4,1,0);operation(19'h7FFF8+i,s,0,0,0);
 end
 for(t=0;t<5000;t=t+1) begin
   rng=rand32(rng);operation(rng[18:0],rng[23:21],rng,1,0);
   operation(rng[18:0],rng[23:21],0,0,0);
   if(t%100==0)operation(0,0,0,0,1);
 end
 for(i=0;i<524288;i=i+1)if(mem[i]!==gold[i])$fatal(1,"final memory mismatch");
 $display("PASS VRAM90_REFRESH operations=%0d backend=%0d refresh=%0d bytes=524288",n,commands,refreshes);
 $finish;
end
initial begin #100000000; $fatal(1,"timeout");end
endmodule
