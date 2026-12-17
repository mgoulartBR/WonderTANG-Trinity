// Exclusive foreground owner; no extra stage on the legacy request or read.
// Mode request is a policy input, not arbitrary CPU probe detection.
// switch_safe must come from a future quiescence/frame-boundary controller.
module trinity_memory_arbiter(
 input wire clk,reset_n,mode90_req,switch_safe,idle90,
 output reg mode90,
 output reg legacy_missed,
 input wire legacy_valid,legacy_refresh,legacy_write,
 input wire [15:0] legacy_word,
 input wire [31:0] legacy_data,
 input wire [3:0] legacy_mask,
 output wire legacy_rvalid,
 output wire [31:0] legacy_rdata,
 input wire req90_valid,req90_refresh,req90_write,req90_burst2,
 input wire [20:0] req90_word,
 input wire [31:0] req90_data0,req90_data1,
 input wire [3:0] req90_mask0,req90_mask1,
 output wire req90_ready,done90,
 output wire [31:0] rdata90_0,rdata90_1,
 input wire backend_ready,backend_done,backend_rvalid,
 input wire [31:0] backend_rdata0,backend_rdata1,
 output wire backend_valid,backend_refresh,backend_write,backend_burst2,
 output wire [20:0] backend_word,
 output wire [31:0] backend_data0,backend_data1,
 output wire [3:0] backend_mask0,backend_mask1
);
 reg inflight,owner90,completion_owner90;
 wire legacy_request=legacy_valid||legacy_refresh;
 // Do not commit if either source is issuing a request. Inactive legacy
 // requests must be suppressed by the future mode controller at switch.
 wire commit=mode90_req!=mode90 && switch_safe && idle90 &&
             !legacy_request && !req90_valid &&
             backend_ready && !inflight && !backend_done;
 wire accept=backend_ready&&(backend_valid||backend_refresh);
 assign backend_valid=backend_ready &&
                      (mode90 ? req90_valid&&!req90_refresh : legacy_valid&&!legacy_refresh);
 assign backend_refresh=backend_ready &&
                        (mode90 ? req90_valid&&req90_refresh : legacy_refresh);
 assign backend_write=mode90?req90_write:legacy_write;
 assign backend_burst2=mode90&&req90_burst2;
 assign backend_word=mode90?req90_word:{5'd0,legacy_word};
 assign backend_data0=mode90?req90_data0:legacy_data;
 assign backend_data1=mode90?req90_data1:32'd0;
 assign backend_mask0=mode90?req90_mask0:legacy_mask;
 assign backend_mask1=mode90?req90_mask1:4'hF;
 // commit requires both request sources idle. READY must not depend
 // on commit: ACK from the adapter uses READY during early refresh.
 // A READY with no VALID is not an acceptance.
 assign req90_ready=mode90&&backend_ready;
 // The first read is valid one cycle before the completion. Keep distinct
 // tags because the controller may accept a new request on the cycle
 // when it emits done for the old one.
 assign legacy_rvalid=backend_rvalid&&inflight&&!owner90;
 assign legacy_rdata=backend_rdata0;
 assign done90=backend_done&&completion_owner90;
 assign rdata90_0=backend_rdata0;
 assign rdata90_1=backend_rdata1;
 always @(posedge clk) begin
  if(!reset_n) begin
   mode90<=0;legacy_missed<=0;inflight<=0;owner90<=0;completion_owner90<=0;
  end else begin
   if(commit)mode90<=mode90_req;
   if(!mode90 && legacy_request && (!backend_ready || (legacy_valid&&legacy_refresh)))
     legacy_missed<=1;
   if(backend_ready) begin
    if(inflight)completion_owner90<=owner90;
    inflight<=accept;
    if(accept)owner90<=mode90;
   end
  end
 end
endmodule
