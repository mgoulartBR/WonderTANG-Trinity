`timescale 1ns/1ps
`ifndef SPRITE_IMPL
`define SPRITE_IMPL sprite_banked_dual
`endif
module copy_tb;
reg clk=0;
always #5 clk=~clk;
reg reset_n=0,load=0,start=0,cursor=0,valid=0;
reg [3:0] lane=0,csp=0;
reg [77:0] payload=0;
wire r0,r1,d0,d1,f0,f1,rr,dr,fr;
wire [8:0] p0,p1,pr;
sprite_parallel_copy gold(clk,reset_n,load,start,cursor,lane,csp,valid,payload,r0,d0,p0,f0);
`SPRITE_IMPL opt(clk,reset_n,load,start,cursor,lane,csp,valid,payload,r1,d1,p1,f1);
sprite_banked_dual_v38 prev(clk,reset_n,load,start,cursor,lane,csp,valid,payload,rr,dr,pr,fr);
integer fd,rc,n=0,dots=0,loads=0,overlap=0,expected_cycles;
reg st,ld,cur,v,expected_done;
reg [3:0] ln,cp;
reg [77:0] pl;
reg [8:0] expected;
always @(posedge clk) if(reset_n && d1)
  if(!d0 || p1!==p0) $fatal(1,"downstream mismatch at %0d",n);
initial begin
 repeat(2) @(negedge clk);
 reset_n=1;
 fd=$fopen("tests/copy_vectors.txt","r");
 if(!fd) $fatal(1,"vectors missing");
 if(!$value$plusargs("cycles=%d",expected_cycles) || expected_cycles<=0) $fatal(1,"missing cycle count");
 while(n < expected_cycles) begin
   rc=$fscanf(fd,"%h %h %h %h %h %h %h %h %h",st,ld,cur,ln,cp,v,pl,expected_done,expected);
   if(rc==9) begin
      @(negedge clk);
      start=st;load=ld;cursor=cur;lane=ln;csp=cp;valid=v;payload=pl;
      if(st && (!r0||!r1)) $fatal(1,"not ready cycle %0d",n);
      if(ld) begin loads=loads+1; if(st || !r0) overlap=overlap+1; end
      @(posedge clk); #1;
      if(opt.busy !== (opt.group != 0))
         $fatal(1,"sprite sequencer invariant at %0d",n);
      if(f0||f1||r0!==r1||d0!==expected_done||d1!==expected_done)
         $fatal(1,"protocol fail at %0d ready %b/%b done %b/%b conflict %b/%b",n,r0,r1,d0,d1,f0,f1);
      if({r1,d1,f1}!=={rr,dr,fr}) $fatal(1,"v38 protocol difference %0d",n);
      if(expected_done) begin
         if(p1!==pr) $fatal(1,"v38 pixel difference %0d",n);
         if(p0!==expected||p1!==expected)
             $fatal(1,"pixel fail %0d expected %h gold %h banked %h",n,expected,p0,p1);
         dots=dots+1;
      end
      n=n+1;
   end else $fatal(1,"malformed vector rc=%0d",rc);
 end
 @(negedge clk);start=0;load=0;reset_n=0;
 @(posedge clk);#1;
 if(f0||f1||d0||d1||p0!==9'h040||p1!==9'h040) $fatal(1,"reset fail");
 $display("PASS RTL copy: %0d cycles, %0d dots, %0d loads, %0d concurrent loads",n,dots,loads,overlap);
 $finish;
end
endmodule
