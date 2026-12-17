// ---------------------------------------------------------------------------
// WonderTANG Trinity v76 - quiet reset release for the TMDS serializers.
//
// Problem (v75 and earlier): CLKDIV (PCLK = FCLK/5) left reset at PLL lock,
// while the four OSER10 of the DVI IP left reset much later, on an arbitrary
// FCLK edge. The OSER10 RESET release also cannot meet recovery against
// FCLK (213.75 MHz, both edges) from fabric logic.
//
// v76: the high-speed clock is stopped by DHCEN (Gowin UG286: "DHCEN is
// conductive when CE is low"; its output may drive IOLOGIC FCLK and CLKDIV
// HCLKIN). Sequence after every reset request:
//   1. HOLD    : dvi_rst_n=0 (CLKDIV, OSER10 and IP encoders held), clock on
//   2. STOP    : hclk stopped (CE=1), wait STOP_WAIT cycles of clk
//   3. RELEASE : dvi_rst_n=1 while no FCLK/PCLK edge exists, wait RELEASE_WAIT
//   4. RUN     : clock restarted; CLKDIV and every OSER10 see the same first
//                edge with their resets already settled.
// Recovery/removal of these resets against FCLK is therefore not a hardware
// requirement any more; what remains is the CE -> DHCEN path, launched here
// from a register on hclk_ref (same frequency and phase as FCLK, ungated).
// Assertion stays immediate (one clk cycle) and is legal at any time.
// ---------------------------------------------------------------------------
module trinity_dvi_quiet_reset #(
    parameter integer STOP_WAIT    = 16,  // clk cycles between stop request and release
    parameter integer RELEASE_WAIT = 16,  // clk cycles between release and restart
    parameter integer GATE         = 1    // 0 only for the testbench mutation run
) (
    input  wire clk,        // clk85m, free running
    input  wire req_n,      // synchronized reset request, low = reset
    input  wire hclk_ref,   // ungated PLL output, same frequency as FCLK
    output reg  dvi_rst_n,  // CLKDIV RESETN and DVI I_rst_n
    output wire hclk_stop,  // DHCEN CE (1 = clock stopped)
    output reg  ready
);
    localparam [5:0] STOP_LAST    = STOP_WAIT - 1;     // 1..64
    localparam [5:0] RELEASE_LAST = RELEASE_WAIT - 1;
    localparam [1:0] S_HOLD = 2'd0, S_STOP = 2'd1, S_RELEASE = 2'd2, S_RUN = 2'd3;
    reg [1:0] state     = S_HOLD;
    reg [5:0] count     = 6'd0;
    reg       stop_req  = 1'b0;

    initial begin dvi_rst_n = 1'b0; ready = 1'b0; end

    always @(posedge clk) begin
        if (!req_n) begin
            state     <= S_HOLD;
            count     <= 6'd0;
            dvi_rst_n <= 1'b0;
            stop_req  <= 1'b0;
            ready     <= 1'b0;
        end else begin
            case (state)
            S_HOLD: begin
                stop_req <= (GATE != 0);
                count    <= 6'd0;
                state    <= S_STOP;
            end
            S_STOP: begin
                if (count == STOP_LAST) begin
                    dvi_rst_n <= 1'b1;
                    count     <= 6'd0;
                    state     <= S_RELEASE;
                end else count <= count + 6'd1;
            end
            S_RELEASE: begin
                if (count == RELEASE_LAST) begin
                    stop_req <= 1'b0;
                    state    <= S_RUN;
                end else count <= count + 6'd1;
            end
            default: ready <= 1'b1;
            endcase
        end
    end

    // CE launched in the FCLK frequency domain (ungated reference).
    // v78: DHCEN samples CE at the FALLING edge of CLKIN (Gowin STA, v77:
    // dvi_reset_clk[R] -> dvi_serial_clk[F], half period, -1.295 ns because
    // the global-tree launch clock has ~2.27 ns insertion and the HCLK none).
    // The last stage is therefore clocked on the falling edge of hclk_ref:
    // falling -> next falling is a full period (4.678 ns).
    (* syn_preserve = 1, async_reg = "true" *) reg [1:0] stop_sync = 2'b00;
    always @(posedge hclk_ref) stop_sync <= {stop_sync[0], stop_req};
    (* syn_preserve = 1 *) reg stop_ce = 1'b0;
    always @(negedge hclk_ref) stop_ce <= stop_sync[1];
    assign hclk_stop = stop_ce;
endmodule
