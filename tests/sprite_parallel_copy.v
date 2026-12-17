// Parallel reference datapath for comparable isolated synthesis.
// Protocol identical to banked variant; compute at launch, publish at +3 edges.
module sprite_parallel_copy(
 input wire clk, reset_n, load, start, cursor,
 input wire [3:0] lane, csp,
 input wire valid,
 input wire [77:0] payload,
 output wire ready,
 output reg done,
 output reg [8:0] pixel,
 output reg conflict
);
 reg [1:0] delay_count;
 reg [15:0] mask;
 reg [8:0] pending;
 assign ready = delay_count==0;
 wire launch = start && ready;
 wire [15:0] hits;
 wire [8:0] colors [0:15];
 genvar i;
 generate for(i=0;i<16;i=i+1) begin: slots
   reg [77:0] data;
   wire [77:0] next_data;
   localparam [3:0] I = i;
   sprite_slot_math m(data,mask[i],cursor,(i<2),csp,next_data,hits[i],colors[i]);
   always @(posedge clk) begin
      if(reset_n) begin
         if(load && lane==I) data<=payload;
         else if(launch && mask[i] && (!cursor || i<2)) data<=next_data;
      end
   end
 end endgenerate
 reg [8:0] selected;
 integer j;
 always @* begin
   selected={cursor,2'b01,6'b0};
   for(j=15;j>=0;j=j-1) if(hits[j]) selected=colors[j];
 end
 always @(posedge clk or negedge reset_n) begin
   if(!reset_n) begin delay_count<=0; mask<=0; pending<=0; pixel<=9'h040; done<=0; conflict<=0; end
   else begin
      done<=0;
      if(!ready && start) conflict<=1;
      if(load) mask[lane]<=valid;
      if(launch) begin pending<=selected; delay_count<=3; end
      else if(!ready) begin
         delay_count<=delay_count-1'b1;
         if(delay_count==1) begin done<=1; pixel<=pending; end
      end
   end
 end
endmodule
