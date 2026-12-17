// Experimental local-bus bridge. Both VDPs remain independently addressable.
// This is not a physical /WAIT or DVI implementation.
module trinity_cpu_router (
    input wire clk, reset_n,
    input wire [7:0] bus_address, bus_wdata,
    input wire bus_ioreq, bus_write, bus_valid,
    output wire bus_ready, bus_rdata_en,
    output wire [7:0] bus_rdata,
    // Unmodified V9968 + Geo3D local bus.
    output wire [2:0] legacy_address,
    output wire legacy_ioreq, legacy_write, legacy_valid,
    output wire [7:0] legacy_wdata,
    input wire legacy_ready, legacy_rdata_en,
    input wire [7:0] legacy_rdata,
    // T9990 CPU port. Use the real core's WAIT_n and CD_OUT.
    output wire csr_n, csw_n,
    output reg [3:0] mode,
    output reg [7:0] cd_in,
    input wire [7:0] cd_out,
    input wire wait_n,
    output wire busy90
);
    localparam IDLE=2'd0, PULSE=2'd1, CHECK=2'd2, RESP=2'd3;
    reg [1:0] state;
    reg write90;
    reg [7:0] reply90;
    wire hit90=bus_ioreq && bus_address[7:4]==4'h6;
    wire hit68=bus_ioreq && bus_address[7:3]==5'b10001 && bus_address[2:0]!=3'd6;
    assign legacy_address=bus_address[2:0];
    assign legacy_ioreq=hit68;
    assign legacy_write=bus_write;
    assign legacy_valid=bus_valid && hit68;
    assign legacy_wdata=bus_wdata;
    // The core samples a single falling edge and may lower WAIT_n on
    // that very edge. Wait one cycle before testing WAIT_n to avoid
    // an erroneous immediate acknowledgement.
    assign csw_n=!(state==PULSE && write90);
    assign csr_n=!(state==PULSE && !write90);
    assign busy90=(state!=IDLE && state!=RESP);
    wire response90=state==RESP;
    assign bus_ready=hit90 ? response90 : (hit68 && legacy_ready);
    assign bus_rdata_en=(hit90 && response90 && !write90) ||
                       (hit68 && legacy_rdata_en);
    assign bus_rdata=hit90 ? reply90 : (hit68 ? legacy_rdata : 8'hFF);
    always @(posedge clk) begin
        if(!reset_n) begin
            state<=IDLE; mode<=0; cd_in<=0; reply90<=8'hFF; write90<=0;
        end else case(state)
            IDLE: if(hit90 && bus_valid) begin
                mode<=bus_address[3:0]; cd_in<=bus_wdata; write90<=bus_write;
                state<=PULSE;
            end
            PULSE: state<=CHECK;
            CHECK: if(wait_n) begin
                reply90<=cd_out; state<=RESP;
            end
            RESP: state<=IDLE;
            default: state<=IDLE;
        endcase
    end
endmodule
