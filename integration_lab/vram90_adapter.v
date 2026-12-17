// Tiny9990 memory protocol -> abstract shared 32-bit SDRAM burst interface.
// Backend contract: accept on req_valid && req_ready. done pulses once,
// strictly after acceptance, with both read beats stable. A two-beat
// sequential SDRAM burst toggles word address bit 0 (wrap within a pair).
// Physical SDRAM scheduler and refresh timing are NOT implemented here.
module vram90_adapter(
    input wire clk, reset_n,
    input wire oe_n, we_n, rfsh_n,
    input wire [18:0] addr,
    input wire [31:0] din,
    input wire [2:0] size,
    output wire ack_n,
    output reg [31:0] dout,
    output wire req_valid,
    input wire req_ready,
    output wire [20:0] req_word,
    output wire req_write, req_refresh, req_burst2,
    output reg [31:0] req_data0, req_data1,
    output reg [3:0] req_mask0, req_mask1,
    input wire done,
    input wire [31:0] rdata0,rdata1
);
    localparam IDLE=2'd0, OFFER=2'd1, PENDING=2'd2;
    reg [1:0] state;
    reg [18:0] a;
    reg [31:0] data;
    reg [2:0] sz;
    reg wr,rf;
    wire strided=(sz==3'd3 || sz==3'd7);
    wire odd=sz==3'd7;
    // V9968: bytes 000000-03FFFF. V9990: 080000-0FFFFF.
    assign req_word=21'h20000+{4'd0,a[18:2]};
    assign req_write=wr;
    assign req_refresh=rf;
    assign req_burst2=strided && !rf;
    assign req_valid=state==OFFER;
    assign ack_n=state==IDLE;
    always @* begin
        req_data0={4{data[7:0]}};
        req_data1=0; req_mask1=4'hF;
        req_mask0=~(4'b0001<<a[1:0]);
        case(sz)
            3'd1: begin req_data0={2{data[15:0]}}; req_mask0=a[1]?4'b0011:4'b1100;end
            3'd2: begin req_data0=data;req_mask0=0;end
            3'd3,3'd7: begin
                req_data0={data[15:8],data[15:8],data[7:0],data[7:0]};
                req_data1={data[31:24],data[31:24],data[23:16],data[23:16]};
                req_mask0=odd?4'b0101:4'b1010;req_mask1=req_mask0;
            end
            default: ;
        endcase
        if(!wr || rf) begin req_mask0=4'hF;req_mask1=4'hF;end
    end
    always @(posedge clk) begin
        if(!reset_n) begin
            state<=IDLE; a<=0; data<=0;sz<=0;wr<=0;rf<=0;dout<=0;
        end else case(state)
            IDLE: if(!oe_n || !we_n || !rfsh_n) begin
                a<=addr;data<=din;sz<=size;wr<=!we_n;rf<=!rfsh_n;state<=OFFER;
            end
            OFFER: if(req_ready) state<=PENDING;
            PENDING: if(done) begin
                if(!wr && !rf) begin
                    if(strided) dout<=odd?{rdata1[31:24],rdata1[15:8],rdata0[31:24],rdata0[15:8]}:
                                            {rdata1[23:16],rdata1[7:0],rdata0[23:16],rdata0[7:0]};
                    else case(a[1:0])
                        0:dout<=rdata0;
                        1:dout<={8'd0,rdata0[31:8]};
                        2:dout<={16'd0,rdata0[31:16]};
                        3:dout<={24'd0,rdata0[31:24]};
                    endcase
                end
                state<=IDLE;
            end
            default:state<=IDLE;
        endcase
    end
endmodule
