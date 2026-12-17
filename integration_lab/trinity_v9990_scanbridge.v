// V74 lab: two native-line buffers, read twice at double horizontal rate.
// RAMs are EXTERNAL so the eventual top can share V9968's existing banks.
// All signals use the fabric clk (85.5MHz); no new clock domain.
// Source protocol: line_start at native-line boundary, 5472 clocks between
// starts; pixel_ce after RGB/DE are aligned; vsync describes incoming line.
// The source sends real visible pixels (including borders), not Ys.
// Output: 1368 pixel clocks/line, 800 visible pixels, two lines per input.
// No interlace or high-scan policy here; this is a progressive lab controller.
module trinity_v9990_scanbridge(
 input wire clk, reset_n,
 input wire src_line_start, src_vsync, src_pixel_ce, src_de,
 input wire [14:0] src_rgb,
 output wire [9:0] addr0,addr1,
 output wire re0,re1,we0,we1,
 output wire [23:0] ram_d,
 input wire [23:0] q0,q1,
 output wire pixel_ce, hs, vs, de,
 output wire [23:0] rgb
);
 localparam [11:0] HALF_LINE=12'd2736, HSTART=12'd748, HEND=12'd2348;
 localparam [10:0] ACTIVE_PIXELS=11'd800;
 reg [11:0] h;
 reg wr_bank;
 reg [9:0] write_count,read_width,read_index;
 reg wr_vs,rd_vs,primed;
 reg [9:0] residue;
 wire [10:0] sum={1'b0,residue}+{1'b0,read_width};
 wire advance=sum>=ACTIVE_PIXELS;
 wire [10:0] reduced=sum-ACTIVE_PIXELS;
 wire write_pixel=reset_n&&primed&&!src_line_start&&src_pixel_ce&&src_de&&write_count!=10'd1023;
 // Existing V9968 line RAM produces q two rising edges after re.
 // Read one pixel period before it becomes visible.
 wire read_pixel=reset_n&&primed&&!src_line_start&&read_width!=0&&
                 h>=HSTART-2&&h<HEND-2&&!h[0];
 wire [23:0] read_rgb=(wr_bank ? q0:q1);
 assign addr0=wr_bank ? read_index:write_count;
 assign addr1=wr_bank ? write_count:read_index;
 assign re0=read_pixel&&wr_bank;
 assign re1=read_pixel&&!wr_bank;
 assign we0=write_pixel&&!wr_bank;
 assign we1=write_pixel&&wr_bank;
 assign ram_d={src_rgb[14:10],src_rgb[14:12],
               src_rgb[9:5],src_rgb[9:7],
               src_rgb[4:0],src_rgb[4:2]};
 assign pixel_ce=primed&&!h[0];
 assign hs=!(primed&&h<12'd568);
 assign vs=!rd_vs;
 assign de=primed&&read_width!=0&&h>=HSTART&&h<HEND;
 assign rgb=de?read_rgb:24'd0;
 always @(posedge clk) begin
  if(!reset_n)begin
   h<=0;wr_bank<=0;write_count<=0;read_width<=0;read_index<=0;
   residue<=0;wr_vs<=0;rd_vs<=0;primed<=0;
  end else if(src_line_start)begin
   h<=0;wr_bank<=!wr_bank;write_count<=0;read_width<=write_count;
   read_index<=0;residue<=0;wr_vs<=src_vsync;rd_vs<=wr_vs;primed<=1;
  end else if(primed)begin
   if(write_pixel)write_count<=write_count+1'b1;
   if(h==HALF_LINE-1)begin
    h<=0;read_index<=0;residue<=0;
   end else begin
    h<=h+1'b1;
    if(read_pixel)begin
     if(advance)begin residue<=reduced[9:0];read_index<=read_index+1'b1;end
     else residue<=sum[9:0];
    end
   end
  end
 end
endmodule
