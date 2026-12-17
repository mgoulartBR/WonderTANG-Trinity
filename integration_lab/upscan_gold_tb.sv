`timescale 1ns/1ps
module upscan_gold_tb;
reg clk=0;always #5 clk=~clk;
reg [11:0] h=0;
reg [9:0] v=0;
reg [13:0] xpos=0;
reg [23:0] p=0;
wire [23:0] actual,gold;
vdp_upscan #(.SHARED_VIDEO(1)) dut(.clk(clk),.screen_pos_x(xpos),.screen_pos_y(v),
 .h_count(h),.v_count(v),.field(1'b0),.reg_display_adjust(4'd0),.reg_interleaving_mode(1'b0),
 .reg_flat_interlace_mode(1'b0),.vdp_r(p[23:16]),.vdp_g(p[15:8]),.vdp_b(p[7:0]),
 .upscan_r(actual[23:16]),.upscan_g(actual[15:8]),.upscan_b(actual[7:0]),
 .shared_mode(1'b0),.shared_addr0(10'd17),.shared_addr1(10'd53),
 .shared_re0(1'b1),.shared_re1(1'b1),.shared_we0(1'b1),.shared_we1(1'b1),.shared_d(24'hdeadbe));
vdp_upscan_gold ref68(.clk(clk),.screen_pos_x(xpos),.screen_pos_y(v),
 .h_count(h),.v_count(v),.field(1'b0),.reg_display_adjust(4'd0),.reg_interleaving_mode(1'b0),
 .reg_flat_interlace_mode(1'b0),.vdp_r(p[23:16]),.vdp_g(p[15:8]),.vdp_b(p[7:0]),
 .upscan_r(gold[23:16]),.upscan_g(gold[15:8]),.upscan_b(gold[7:0]));
integer checks=0,known=0,x,y;
initial begin
 for(y=0;y<12;y=y+1)for(x=0;x<2736;x=x+1)begin
  @(negedge clk);h=x;v=y;xpos=(x+(y%2)*2736);p=(x*13+y*257)^24'h123456;
  @(posedge clk);#1;
  if(actual!==gold)$fatal(1,"legacy upscan mismatch %d %d",x,y);
  checks=checks+1;if(^gold!==1'bx)known=known+1;
 end
 if(known<1000)$fatal(1,"insufficient known pixels %d",known);
 $display("PASS UPSCAN_GOLD cycles=%d known=%d",checks,known);$finish;
end
endmodule
