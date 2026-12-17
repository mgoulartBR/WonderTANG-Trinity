// Local-bus experiment: first addressed cycle after reset or accepted rearm.
// This is NOT a physical MSX /WAIT implementation, nor a classification
// guarantee for software that probes both VDPs or uses both simultaneously.
module trinity_auto_boot(
 input wire clk,reset_n,initial_busy,new_session,quiescent,mode90,
 input wire bus_valid,bus_ioreq,
 input wire [7:0] bus_address,
 output wire route_ioreq,route_valid,conflict,selected_valid,selected90,
 output wire run68,run90,switch_safe,
 output reg mode90_req
);
 localparam ARMED=3'd0,DRAIN=3'd1,HOLD=3'd2,COMMIT=3'd3,SETTLE=3'd4,ACTIVE=3'd5;
 reg [2:0] state;
 reg [5:0] count;
 wire hit90=bus_ioreq && bus_address[7:4]==4'h6;
 wire hit68=bus_ioreq && bus_address[7:3]==5'b10001 && bus_address[2:0]!=3'd6;
 wire hit=hit68||hit90;
 wire matched=hit90==mode90;
 wire both_reset=(state==HOLD||state==COMMIT);
 assign run68=reset_n&&!initial_busy&&!both_reset&&!mode90;
 assign run90=reset_n&&!initial_busy&&!both_reset&&mode90;
 assign switch_safe=reset_n&&!initial_busy&&state==COMMIT;
 assign selected_valid=state==ACTIVE;
 assign selected90=mode90;
 assign route_ioreq=reset_n&&!initial_busy&&state==ACTIVE&&hit&&matched;
 assign route_valid=route_ioreq&&bus_valid;
 assign conflict=reset_n&&state==ACTIVE&&bus_valid&&hit&&!matched;
 always @(posedge clk) begin
  if(!reset_n)begin state<=ARMED;count<=0;mode90_req<=0;end
  else case(state)
   ARMED: if(!initial_busy&&bus_valid&&hit)begin mode90_req<=hit90;state<=DRAIN;end
   DRAIN: if(quiescent&&!initial_busy)begin count<=0;state<=HOLD;end
   HOLD: if(count==3)begin count<=0;state<=COMMIT;end else count<=count+1'b1;
   COMMIT: if(mode90==mode90_req)begin count<=0;state<=SETTLE;end
   SETTLE: if(count==31)begin state<=ACTIVE;count<=0;end else count<=count+1'b1;
   ACTIVE: if(new_session&&!bus_valid&&quiescent)begin state<=ARMED;mode90_req<=mode90;end
   default: state<=ARMED;
  endcase
 end
endmodule

// Retiming only startup readiness. Raw busy rises again only on reset.
// No request in steady state waits an extra clock.
module trinity_boot_ready(
 input wire clk, reset_n, raw_busy,
 output reg initial_busy
);
 initial initial_busy=1'b1;
 always @(posedge clk) begin
  if(!reset_n) initial_busy<=1'b1;
  else initial_busy<=raw_busy;
 end
endmodule
