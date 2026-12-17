`timescale 1ns/1ps
// Real Tiny9990 clock, timing and RGB selector (synthetic color sources).
// No full renderer/blitter or memory controller is instantiated.
module video_native_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0,m14=0;
reg [1:0] dckm=0;
reg [3:0] tick=0;
always @(posedge clk) if(!reset_n)tick<=0;else tick<=tick==11?0:tick+1'b1;
T9990_REGISTER_IF REG();
T9990_STATUS_IF STATUS();
T9990_MEM_TIMING MEM();
assign REG.MCS=m14;
assign REG.DCKM=dckm;
assign REG.HSCN=0;assign REG.C25M=0;assign REG.EO=0;assign REG.ILM=0;
assign REG.DISP=1;assign REG.SPD=0;assign REG.DSPM=2;assign REG.CLRM=3;
assign REG.IL=0;assign REG.IX=0;
wire dclk,tg,master,memreq,hd,vd,native_hs,native_vs;
wire [2:0] reso;
T9990_CLOCK clock90(.RESET_n(reset_n),.CLK(clk),
 .CLK_21M_EN(tick==0||tick==4||tick==8),.CLK_14M_EN(tick==0||tick==6),
 .CLK_25M_EN(1'b0),.RAM_REQ(tick==2),.REG(REG),.CLK_MASTER_EN(master),
 .MEM_REQ(memreq),.DCLK_EN(dclk),.TG_EN(tg),.RESO(reso));
T9990_TIMING timing90(.RESET_n(reset_n),.CLK(clk),.CLK_MASTER_EN(master),
 .DCLK_EN(dclk),.TG_EN(tg),.REG(REG),.STATUS(STATUS),.HD(hd),.VD(vd),
 .HS(native_hs),.VS(native_vs),.MEM_REQ(memreq),.MEM(MEM));
reg [14:0] signature=0;
always @(posedge clk)if(!reset_n)signature<=0;else if(dclk)signature<=signature+15'd137;
wire hs_in,vs_in;
wire [15:0] selected;
T9990_SELECTOR selector(.RESET_n(reset_n),.CLK(clk),.DCLK_EN(dclk),
 .DA(!STATUS.VR&&!STATUS.HR),.DE(hd&&vd),.IN_HS(native_hs),.IN_VS(native_vs),
 .IN_PALETTE({1'b0,signature}),.IN_BITMAP(16'h8000),.OUT_HS(hs_in),.OUT_VS(vs_in),.OUT(selected));
wire enable=reset_n&&tg;
wire line_start,vsync,src_ce,src_de;
wire [14:0] src_rgb={selected[9:5],selected[14:10],selected[4:0]};
trinity_v9990_video_ingress ingress(.clk(clk),.reset_n(enable),.dclk_en(dclk),
 .raw_de(hd&&vd),.hs_in(hs_in),.vs_in(vs_in),.line_start(line_start),
 .vsync(vsync),.pixel_ce(src_ce),.de(src_de));
wire [9:0] addr0,addr1;
wire re0,re1,we0,we1,pixel_ce,hs,vs,de;
wire [23:0] ram_d,q0,q1,rgb;
trinity_v9990_scanbridge bridge(.clk(clk),.reset_n(enable),.src_line_start(line_start),
 .src_vsync(vsync),.src_pixel_ce(src_ce),.src_de(src_de),.src_rgb(src_rgb),
 .addr0(addr0),.addr1(addr1),.re0(re0),.re1(re1),.we0(we0),.we1(we1),
 .ram_d(ram_d),.q0(q0),.q1(q1),.pixel_ce(pixel_ce),.hs(hs),.vs(vs),.de(de),.rgb(rgb));
// Uses the actual V9968 RAM multiplexer, not another pair of independent RAMs.
vdp_upscan #(.SHARED_VIDEO(1)) u_shared(.clk(clk),.screen_pos_x(14'd0),.screen_pos_y(10'd0),
 .h_count(12'd0),.v_count(10'd0),.field(1'b0),.reg_display_adjust(4'd0),
 .reg_interleaving_mode(1'b0),.reg_flat_interlace_mode(1'b0),
 .vdp_r(8'd0),.vdp_g(8'd0),.vdp_b(8'd0),.shared_mode(1'b1),
 .shared_addr0(addr0),.shared_addr1(addr1),.shared_re0(re0),.shared_re1(re1),
 .shared_we0(we0),.shared_we1(we1),.shared_d(ram_d),.shared_q0(q0),.shared_q1(q1));
function automatic [23:0] expand(input [14:0] p);
begin expand={p[14:10],p[14:12],p[9:5],p[9:7],p[4:0],p[4:2]};end
endfunction
reg [23:0] samples[0:1023],previous[0:1023];
integer count=0,prev_width=0,completed=0,visible_lines=0,phase=0,checked=0;
integer width_expected=284,profiles=0,total_checked=0,i,hpos,index;
reg started=0,cur_vs=0,prev_vs=0,expected_de;
reg expected_ce=0,expected_src_de=0;
reg [14:0] expected_native=0;
always @(posedge clk) begin
 if(!enable)begin
  count=0;prev_width=0;completed=0;visible_lines=0;phase=0;checked=0;
  started=0;cur_vs=0;prev_vs=0;expected_ce=0;expected_src_de=0;expected_native=0;
 end else begin
  if(src_ce!==expected_ce)$fatal(1,"CE alignment");
  if(src_ce && src_de!==expected_src_de)$fatal(1,"DE alignment");
  if(src_ce&&src_de&&src_rgb!==expected_native)$fatal(1,"RGB alignment");
  expected_ce=dclk;
  if(dclk)begin
   expected_src_de=hd&&vd;
   expected_native={signature[9:5],signature[14:10],signature[4:0]};
  end
  if(line_start)begin
   if(started)begin
    if(phase!=5471)$fatal(1,"native line length=%d",phase+1);
    if(count!=0&&count!=width_expected)$fatal(1,"native width=%d expected=%d",count,width_expected);
    if(count!=0)visible_lines=visible_lines+1;
    completed=completed+1;
   end
   for(i=0;i<count;i=i+1)previous[i]=samples[i];
   prev_width=count;count=0;phase=0;prev_vs=cur_vs;cur_vs=vsync;started=1;
  end else if(started)begin
   phase=phase+1;
   if(src_ce&&src_de)begin samples[count]=expand(src_rgb);count=count+1;end
  end
  if((re0&&we0)||(re1&&we1))$fatal(1,"shared RAM conflict");
  #1;
  if(started)begin
   hpos=phase%2736;
   expected_de=prev_width!=0&&hpos>=748&&hpos<2348;
   if(hs!==(hpos>=568)||vs!==!prev_vs||de!==expected_de||pixel_ce!==((hpos%2)==0))
     $fatal(1,"output timing phase=%d",phase);
   if(expected_de&&pixel_ce)begin
    index=((hpos-748)/2*prev_width)/800;
    if(rgb!==previous[index])$fatal(1,"output pixel mismatch line=%d index=%d",completed,index);
    checked=checked+1;
   end
  end
 end
end
task profile(input bit m,input [1:0] d,input integer width);
 begin
  @(negedge clk);reset_n=0;m14=m;dckm=d;width_expected=width;
  repeat(12)@(negedge clk);reset_n=1;
  wait(completed>=262);@(negedge clk);
  if(visible_lines!=240||checked!=384000)$fatal(1,"frame counts visible=%d pixels=%d",visible_lines,checked);
  total_checked=total_checked+checked;profiles=profiles+1;
  $display("TRACE_NATIVE m14=%d dckm=%d width=%d lines=%d visible=%d pixels=%d",m,d,width,completed,visible_lines,checked);
 end
endtask
initial begin
 profile(0,0,284);profile(1,1,384);profile(0,1,568);profile(1,2,768);
 if(total_checked!=1536000)$fatal(1,"total");
 $display("PASS VIDEO_NATIVE profiles=%d pixels=%d",profiles,total_checked);$finish;
end
initial begin #100000000;$fatal(1,"timeout");end
endmodule
