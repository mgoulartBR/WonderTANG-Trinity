// Experimental same-clock fast path. All requests accepted once.
// No added stage when ready; one capture slot when the backend stalls.
// Read data is captured on the edge that raises DONE; ACK timing unchanged.
// Specific to the non-pipelined v24 backend: req_ready returns only
// after physical sequence completes, one clock before its done pulse.
// Do not use with a different backend whose ready only means queue space.
module vram90_refresh_adapter(
 input wire clk,reset_n,oe_n,we_n,rfsh_n,
 input wire [18:0] addr,
 input wire [31:0] din,
 input wire [2:0] size,
 output wire ack_n,
 output wire [31:0] dout,
 output wire req_valid,
 input wire req_ready,
 output wire [20:0] req_word,
 output wire req_write,req_refresh,req_burst2,
 output reg [31:0] req_data0,req_data1,
 output reg [3:0] req_mask0,req_mask1,
 input wire done,
 input wire [31:0] rdata0,rdata1
);
 localparam IDLE=2'd0,OFFER=2'd1,PENDING=2'd2,DRAIN=2'd3;
 reg drain_queued;
 reg [1:0] state;
 reg [18:0] saved_a;
 reg [31:0] saved_d,held;
 reg [2:0] saved_sz;
 reg saved_wr,saved_rf;
 wire live=state==IDLE;
 wire active=!oe_n||!we_n||!rfsh_n;
 wire [18:0] a=live?addr:saved_a;
 wire [31:0] data=live?din:saved_d;
 wire [2:0] sz=live?size:saved_sz;
 wire wr=live?!we_n:saved_wr;
 wire rf=live?!rfsh_n:saved_rf;
 wire strided=sz==3||sz==7;
 wire odd=sz==7;
 assign req_word={4'b0001,a[18:2]};
 assign req_write=wr;
 assign req_refresh=rf;
 assign req_burst2=strided&&!rf;
 assign req_valid=reset_n&&((live&&active)||state==OFFER);
 // Tiny9990 holds the active request until it observes ACK low.
 // It then deasserts the request and waits for ACK high.
 // Backend done comes only after acceptance, with both beats valid.
 wire early_refresh=state==PENDING&&saved_rf&&req_ready&&!done;
 assign ack_n=!reset_n||(live&&!active)||(state==PENDING&&(done||early_refresh))||
              (state==DRAIN&&!active&&!drain_queued);
 reg [31:0] decoded;
 always @* begin
  if(strided)
   decoded=odd?{rdata1[31:24],rdata1[15:8],rdata0[31:24],rdata0[15:8]}:
                {rdata1[23:16],rdata1[7:0],rdata0[23:16],rdata0[7:0]};
  else decoded=rdata0>>(8*a[1:0]);
 end
 // The backend's READY reasserts one full clock before DONE.
 // Both captured SDRAM beats are stable at the intervening rising
 // edge. Reuse held as the pre-completion register, eliminating
 // the raw half-clock -> decode -> DOUT -> five port registers path.
 wire early_read=state==PENDING&&req_ready&&!done&&!saved_wr&&!saved_rf;
 assign dout=held;
 always @* begin
  req_data0={4{data[7:0]}};
  req_data1=0;req_mask1=4'hF;
  req_mask0=~(4'b0001<<a[1:0]);
  case(sz)
   3'd1:begin req_data0={2{data[15:0]}};req_mask0=a[1]?4'b0011:4'b1100;end
   3'd2:begin req_data0=data;req_mask0=0;end
   3'd3,3'd7:begin
    req_data0={data[15:8],data[15:8],data[7:0],data[7:0]};
    req_data1={data[31:24],data[31:24],data[23:16],data[23:16]};
    req_mask0=odd?4'b0101:4'b1010;req_mask1=req_mask0;
   end
   default:;
  endcase
  if(!wr||rf)begin req_mask0=4'hF;req_mask1=4'hF;end
 end
 always @(posedge clk)begin
  if(!reset_n)begin
   state<=IDLE;drain_queued<=0;saved_a<=0;saved_d<=0;saved_sz<=0;saved_wr<=0;saved_rf<=0;held<=0;
  end else case(state)
   IDLE:if(active)begin
    saved_a<=addr;saved_d<=din;saved_sz<=size;saved_wr<=!we_n;saved_rf<=!rfsh_n;
    state<=req_ready?PENDING:OFFER;
   end
   OFFER:if(req_ready)state<=PENDING;
   PENDING:begin
    if(early_read)held<=decoded;
    if(done)begin
    state<=IDLE;
   end else if(early_refresh)begin
    // Notify master when the SDRAM sequence has completed. The old
    // completion tag still has to be retired before accepting a new job.
    state<=DRAIN;drain_queued<=0;
    end
   end
   DRAIN:begin
    // A new request can arrive while the old done pulse is pending.
    // Capture it once; otherwise leave payload untouched.
    if(active&&!drain_queued)begin
     saved_a<=addr;saved_d<=din;saved_sz<=size;
     saved_wr<=!we_n;saved_rf<=!rfsh_n;drain_queued<=1;
    end
    if(done)begin
     state<=(drain_queued||active)?OFFER:IDLE;
     drain_queued<=0;
    end
   end
   default:state<=IDLE;
  endcase
 end
endmodule
