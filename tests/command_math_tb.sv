`timescale 1ns/1ps
module command_math_tb;
reg clk=0; always #5 clk=~clk;
reg reset_n=0, cache_ready=0, rdata_en=0, flush_end=0;
reg [7:0] rdata=0, register_data=0;
reg register_write=0, read_color=0;
reg [5:0] register_num=0;
reg [9:0] screen_mode=10'd8;
reg interleave=0, hs=1, ext=1, mode256=1;
wire [17:0] ga,da;
wire [7:0] gd,dd,gcolor,dcolor;
wire gv,dv,gw,dw,gf,df,gce,dce,gbd,dbd,gtr,dtr,gm,dm,gi,di;
wire [8:0] gp,dp;
vdp_command_gold gold (
 .reset_n(reset_n),.clk(clk),.cache_vram_address(ga),.cache_vram_valid(gv),
 .cache_vram_ready(cache_ready),.cache_vram_write(gw),.cache_vram_wdata(gd),
 .cache_vram_rdata(rdata),.cache_vram_rdata_en(rdata_en),
 .cache_flush_start(gf),.cache_flush_end(flush_end),
 .register_write(register_write),.register_num(register_num),.register_data(register_data),
 .clear_border_detect(1'b0),.read_color(read_color),
 .status_command_execute(gce),.status_border_detect(gbd),
 .status_transfer_ready(gtr),.status_color(gcolor),.status_border_position(gp),
 .screen_mode(screen_mode),.vram_interleave(interleave),.reg_text_back_color(8'h37),
 .reg_command_enable(1'b1),.reg_command_high_speed_mode(hs),
 .reg_ext_command_mode(ext),.reg_vram256k_mode(mode256),
 .vram_access_mask(gm),.intr_command_end(gi));
vdp_command dut (
 .reset_n(reset_n),.clk(clk),.cache_vram_address(da),.cache_vram_valid(dv),
 .cache_vram_ready(cache_ready),.cache_vram_write(dw),.cache_vram_wdata(dd),
 .cache_vram_rdata(rdata),.cache_vram_rdata_en(rdata_en),
 .cache_flush_start(df),.cache_flush_end(flush_end),
 .register_write(register_write),.register_num(register_num),.register_data(register_data),
 .clear_border_detect(1'b0),.read_color(read_color),
 .status_command_execute(dce),.status_border_detect(dbd),
 .status_transfer_ready(dtr),.status_color(dcolor),.status_border_position(dp),
 .screen_mode(screen_mode),.vram_interleave(interleave),.reg_text_back_color(8'h37),
 .reg_command_enable(1'b1),.reg_command_high_speed_mode(hs),
 .reg_ext_command_mode(ext),.reg_vram256k_mode(mode256),
 .vram_access_mask(dm),.intr_command_end(di));

integer cyc=0,seed=63001,checks=0,cmd,md,profile,i,j;
integer rows0=0,rows1=0,pixels0=0,pixels1=0;
integer transactions=0;
always @(posedge clk) begin
 #1; cyc=cyc+1;
 if(reset_n) begin
  checks=checks+1;
  if({gold.ff_sx,gold.ff_sy,gold.ff_sx2,gold.ff_sy2,gold.ff_dx,gold.ff_dy,
       gold.w_next_sx,gold.w_next_sy,gold.w_next_dx,gold.w_next_dy,gold.ff_state}
    !== {dut.ff_sx,dut.ff_sy,dut.ff_sx2,dut.ff_sy2,dut.ff_dx,dut.ff_dy,
       dut.w_next_sx,dut.w_next_sy,dut.w_next_dx,dut.w_next_dy,dut.ff_state})
   $fatal(1,"coordinate/state diff cycle %0d cmd %0d mode %0d",cyc,cmd,md);
  if({gv,gf,gce,gbd,gtr,gcolor,gp,gm,gi} !== {dv,df,dce,dbd,dtr,dcolor,dp,dm,di})
   $fatal(1,"status diff cycle %0d",cyc);
  if(gv && ({ga,gw} !== {da,dw} || (gw && gd !== dd)))
   $fatal(1,"cache diff cycle %0d",cyc);
  if(gv)transactions=transactions+1;
  if(gold.ff_command==3 && gold.ff_count_valid && gold.ff_command_execute && !gold.ff_cache_vram_valid) begin
   if(gold.w_nx_end)begin
    if(gold.ff_xhr)rows1=rows1+1;else rows0=rows0+1;
   end else begin
    if(gold.ff_xhr)pixels1=pixels1+1;else pixels0=pixels0+1;
   end
  end
 end
end
// A deterministic cache model: accept requests with stalls, provide read
// data one cycle later, acknowledge flushes. Both RTLs share identical input.
always @(negedge clk) cache_ready <= reset_n && (cyc%5!=0);
always @(posedge clk) begin
 rdata_en <= reset_n && gv && cache_ready && !gw;
 rdata <= ga[7:0]^ga[15:8]^8'h59;
 flush_end <= reset_n && gf;
end
task put(input [5:0] n,input [7:0] d);
 begin @(negedge clk);register_write=1;register_num=n;register_data=d;end
endtask
task idle;
 begin @(negedge clk);register_write=0;read_color=0;end
endtask
initial begin
 for(md=0;md<4;md=md+1)begin
  for(profile=0;profile<2;profile=profile+1)begin
   for(cmd=0;cmd<16;cmd=cmd+1)begin
    idle;reset_n=0;repeat(4)idle;
    screen_mode=10'd1<<(md+3);interleave=md>=2;hs=1;
    mode256=profile==1;reset_n=1;repeat(4)idle;
    put(32,16);put(33,0);put(34,32);put(35,0);
    put(36,48);put(37,0);put(38,64);put(39,0);
    put(40,6);put(41,0);put(42,3);put(43,0);
    put(44,8'h4b);
    // Two direction/rotation profiles, including XHR and negative deltas.
    put(45,profile?8'h4c:8'h00);
    put(47,8'h80);put(48,profile?8'hff:8'h00);
    put(49,8'h40);put(50,profile?8'h00:8'hff);
    put(46,cmd<<4);idle;
    for(i=0;i<1400;i=i+1)begin
     idle;
     if(gce && gtr && (cmd==2 || cmd==11 || cmd==15))begin
      register_write=1;register_num=44;register_data=$random(seed);
     end
     if(gce && gtr && cmd==10)read_color=1;
    end
   end
  end
 end
 $display("COMMAND COVERAGE checks=%0d requests=%0d row0=%0d row1=%0d pixel0=%0d pixel1=%0d",checks,transactions,rows0,rows1,pixels0,pixels1);
 if(rows0==0 || rows1==0 || pixels0==0 || pixels1==0 || transactions==0)
  $fatal(1,"Missing LRMM coverage");
 $display("PASS COMMAND_MATH_RTL");
 $finish;
end
endmodule
