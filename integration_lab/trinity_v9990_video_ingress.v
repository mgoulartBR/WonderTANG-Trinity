// Align capture with T9990_SELECTOR: RGB is registered on DCLK_EN;
// HD&&VD must be sampled on that same edge. HS and VS already emerge
// registered from the selector. YS is deliberately not used for DE.
module trinity_v9990_video_ingress(
 input wire clk,reset_n,dclk_en,raw_de,hs_in,vs_in,
 output wire line_start,vsync,
 output reg pixel_ce,de
);
 reg prev_hs;
 always @(posedge clk)begin
  if(!reset_n)begin prev_hs<=0;pixel_ce<=0;de<=0;end
  else begin
   prev_hs<=hs_in;
   pixel_ce<=dclk_en;
   if(dclk_en)de<=raw_de;
  end
 end
 assign line_start=reset_n&&hs_in&&!prev_hs;
 assign vsync=vs_in;
endmodule
