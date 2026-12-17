`timescale 1ns/1ps
module video_bridge_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0,src_line_start=0,src_vsync=0,src_pixel_ce=0,src_de=0;
reg [14:0] src_rgb=0;
wire [9:0] addr0,addr1;
wire re0,re1,we0,we1,pixel_ce,hs,vs,de;
wire [23:0] ram_d,q0,q1,rgb;
trinity_v9990_scanbridge dut(.*);
// Exactly the same synchronous RAM RTL used by the V9968 upscan.
vdp_upscan_line_buffer bank0(.clk(clk),.address(addr0),.re(re0),.we(we0),.d(ram_d),.q(q0));
vdp_upscan_line_buffer bank1(.clk(clk),.address(addr1),.re(re1),.we(we1),.d(ram_d),.q(q1));
integer profiles=0,lines=0,checked=0,writes=0;
integer prev_width=0,prev_tag=0;
reg prev_vs=0;
function automatic [14:0] pattern(input integer tag,input integer x);
begin pattern=(x*31+tag*521)^(x<<5);end
endfunction
function automatic [23:0] expand(input [14:0] p);
begin expand={p[14:10],p[14:12],p[9:5],p[9:7],p[4:0],p[4:2]};end
endfunction
always @(posedge clk) if(reset_n)begin
 if((re0&&we0)||(re1&&we1)||(we0&&we1)||(re0&&re1))
  $fatal(1,"RAM bank overlap");
 if(we0||we1)writes=writes+1;
end
task native_line(input integer width,input integer dot_period,input integer left,
                 input integer tag,input bit in_vs);
 integer t,x,hpos,expected_index,old_writes,old_checked;
 reg expected_de;
 reg [23:0] expected_rgb;
 begin
  old_writes=writes;old_checked=checked;
  for(t=0;t<5472;t=t+1)begin
   @(negedge clk);
   x=t/dot_period-left;
   src_line_start=t==0;
   src_vsync=in_vs;
   src_pixel_ce=(t%dot_period)==0;
   src_de=x>=0&&x<width;
   src_rgb=pattern(tag,x);
   @(posedge clk);#1;
   hpos=t%2736;
   expected_de=prev_width>0&&hpos>=748&&hpos<2348;
   if(hs!==(hpos>=568)||vs!==!prev_vs||de!==expected_de||pixel_ce!==((hpos%2)==0))
     $fatal(1,"video timing tag=%d cycle=%d hs=%b vs=%b de=%b",tag,t,hs,vs,de);
   if(expected_de&&pixel_ce)begin
    expected_index=((hpos-748)/2*prev_width)/800;
    expected_rgb=expand(pattern(prev_tag,expected_index));
    if(rgb!==expected_rgb)
      $fatal(1,"pixel tag=%d previous=%d x=%d index=%d got=%h expected=%h",tag,prev_tag,(hpos-748)/2,expected_index,rgb,expected_rgb);
    checked=checked+1;
   end else if(!expected_de&&rgb!==0)$fatal(1,"pixel leaked outside DE");
  end
  if(writes-old_writes!=width)$fatal(1,"write count width=%d actual=%d",width,writes-old_writes);
  if(checked-old_checked!=(prev_width?1600:0))$fatal(1,"output pixel count");
  prev_width=width;prev_tag=tag;prev_vs=in_vs;
  lines=lines+1;
 end
endtask
task profile(input integer width,input integer dot_period,input integer left);
 begin
  @(negedge clk);reset_n=0;src_line_start=0;src_de=0;src_pixel_ce=0;
  repeat(4)@(negedge clk);reset_n=1;
  prev_width=0;prev_tag=0;prev_vs=0;
  native_line(0,dot_period,left,1,1);
  native_line(0,dot_period,left,2,0);
  native_line(width,dot_period,left,3,0);
  native_line(width,dot_period,left,4,0);
  native_line(width,dot_period,left,5,0);
  native_line(0,dot_period,left,6,0);
  native_line(0,dot_period,left,7,1);
  profiles=profiles+1;
  $display("TRACE_VIDEO width=%d dot_cycles=%d pixels_total=%d",width,dot_period,checked);
 end
endtask
initial begin
 // Includes border pixels in the 256/512 modes; widths from t9990_timing.
 profile(284,16,50);
 profile(384,12,62);
 profile(568,8,100);
 profile(768,6,124);
 if(profiles!=4||lines!=28||checked!=19200||writes!=6012)
    $fatal(1,"totals profiles=%d lines=%d pixels=%d writes=%d",profiles,lines,checked,writes);
 $display("PASS VIDEO_BRIDGE profiles=%d native_lines=%d pixels=%d writes=%d",profiles,lines,checked,writes);
 $finish;
end
initial begin #3000000;$fatal(1,"timeout");end
endmodule
