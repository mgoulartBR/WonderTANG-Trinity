// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Alex Moncks
// ============================================================================
// geo3d_bus.v
// Adapter between the cartridge's msx_slot bus (bus_valid / bus_ready /
// bus_rdata_en, 8-port block at 88h or 98h) and geo3d_engine.
//
// The slot decodes an 8-port block; the V9968 uses offsets 0-4. geo3d takes:
//   offset PORT_INDEX (default 5): index write / status read   (8Dh or 9Dh)
//   offset PORT_DATA  (default 7): data read / write           (8Fh or 9Fh)
// Offset 6 (8Eh) is left alone on purpose: 8Eh is used by the MegaRAM.
//
// Clocks: the slot bus and the V9968 run on clk (85.9 MHz). The engine runs
// on clk_eng = clk / 2 (42.95 MHz), which doubles its timing margin. Both
// must come from the same PLL with aligned rising edges: on the cartridge
// clk = clk85m (u_pll2 CLKOUT) and clk_eng = clk42g (u_pll2 CLKOUTD, the
// PLL's own divide-by-2), not HRA!'s clk42m (Gowin_CLKDIV, which Gowin's
// timing model places 3-4 ns away from the PLL outputs). The SDC declares
// clk42g as clk14m x 3 with 0.5 ns of uncertainty on the crossings (see
// geo3d/integration/apply_geo3d_patch.py). Crossings use toggles:
//   bus -> engine : request toggle, one engine-clock strobe per access
//   engine -> bus : acknowledge toggle when read data is ready
//   engine -> VDP : one toggle per command-register write, turned back into
//                   a single clk pulse (a write is never repeated)
//   VDP -> engine : CE is a level, sampled directly (related clocks)
// ============================================================================
module geo3d_bus #(
    parameter [2:0] PORT_INDEX = 3'd5,
    parameter [2:0] PORT_DATA  = 3'd7,
    parameter MODEL_AW = 10
)(
    input  wire       clk,            // 85.9 MHz: slot bus and VDP
    input  wire       clk_eng,        // 42.95 MHz: geo3d engine (clk / 2)
    input  wire       reset_n,
    // from msx_slot (clk domain)
    input  wire [2:0] bus_address,
    input  wire       bus_ioreq,
    input  wire       bus_write,
    input  wire       bus_valid,
    input  wire [7:0] bus_wdata,
    output wire       hit,            // this access belongs to geo3d
    output wire       bus_ready,
    output reg  [7:0] bus_rdata,
    output reg        bus_rdata_en,
    // to the V9968 command engine (clk domain)
    output reg        cmd_wr,
    output reg  [5:0] cmd_num,
    output reg  [7:0] cmd_data,
    input  wire       cmd_ce,
    output wire       run_busy
);
    assign hit = (bus_address == PORT_INDEX) || (bus_address == PORT_DATA);

    // ------------------------------------------------ bus side (clk)
    reg        req_t, busy_f;
    reg        req_go;   // v81: toggle req_t one clk after the bundle
    reg        a_sel, a_wr;
    reg  [7:0] a_data;
    reg        ack_s1, ack_seen;
    wire       ack_t;
    // Match the reverse command bridge: capture the stable acknowledge
    // toggle at the fast falling edge before using it at the rising edge.
    // Trinity mode selection is a full-cycle reset source. Register it
    // locally before the falling-edge toggle stages, instead of routing
    // the distant mode/boot decode to every half-cycle register.
    // The board holds reset for >=4 fast clocks; traffic is blocked
    // throughout reset and the subsequent 32-clock settle interval.
    reg reset_half_n;
    always @(posedge clk) reset_half_n <= reset_n;
    reg ack_half;
    always @(negedge clk) begin
        if(!reset_half_n) ack_half <= 0;
        else ack_half <= ack_t;
    end
    wire [7:0] peek_data, peek_status;
    // Register the large read mux inside its own clock domain.
    // The immediate status port remains a direct short status view.
    reg [7:0] peek_data_e;

    assign bus_ready = ~busy_f;
    wire acc = bus_valid & bus_ioreq & hit & ~busy_f;

    always @(posedge clk) begin
        if (!reset_n) begin
            req_t <= 1'b0; req_go <= 1'b0; busy_f <= 1'b0; bus_rdata <= 8'hFF;
            ack_s1 <= 1'b0; ack_seen <= 1'b0; bus_rdata_en <= 1'b0;
        end else begin
            bus_rdata_en <= 1'b0;
            ack_s1 <= ack_half;
            // v81: the request toggles one clk after the bundle is loaded,
            // so {a_sel, a_wr, a_data} is stable for a full clk before
            // req_half can see the toggle. probe.sdc relies on this
            // (multicycle on a_* -> *_half; checked by geo_bus_mc_check).
            req_go <= 1'b0;
            if (req_go) req_t <= ~req_t;
            if (acc) begin
                a_sel  <= (bus_address == PORT_DATA);
                a_wr   <= bus_write;
                a_data <= bus_wdata;
                req_go <= 1'b1;
                busy_f <= 1'b1;
                // v0.5: sample the stable view at acceptance instead of
                // waiting for the engine-domain acknowledgement.
                // The request still crosses to the engine exactly once,
                // including the read strobe that advances its pointer.
                if (!bus_write) begin
                    bus_rdata <= (bus_address == PORT_DATA) ? peek_data_e : peek_status;
                    bus_rdata_en <= 1'b1;
                end
            end else if (busy_f && ack_s1 != ack_seen) begin
                ack_seen     <= ack_s1;
                busy_f       <= 1'b0;
            end
        end
    end

    // Retiming of the stable request bundle to the opposite edge of
    // the fast clock. With the PLL's aligned rising edges this removes
    // the zero-time launch/capture pair, without an extra engine cycle.
    // busy_f keeps the bundle stable until the acknowledged transfer.
    reg req_half, sel_half, wr_half;
    reg [7:0] data_half;
    always @(negedge clk) begin
        if (!reset_half_n) req_half <= 0;
        else req_half <= req_t;
        // Payload is meaningful only when the request toggle changes.
        // No reset mux on these registers; the source bundle stays stable
        // until acknowledged, and both consumers reset their toggle state.
        sel_half <= a_sel;
        wr_half <= a_wr; data_half <= a_data;
    end

    // ------------------------------------------------ engine side (clk_eng)
    reg        req_seen, ack_r;
    reg        e_wr, e_rd;
    reg        e_sel;
    reg [7:0]  e_data;
    reg        ack_pending;
    reg        ce_s;
    wire       e_cmd_wr;
    wire [5:0] e_cmd_num;
    wire [7:0] e_cmd_data;
    reg        cmd_t;
    reg  [5:0] cmd_num_e;
    reg  [7:0] cmd_data_e;

    // v2.0: the engine side resets from its own flop. The slot's reset_n then
    // reaches one clk_eng register instead of every register of the engine
    // (a clk -> clk_eng path with a fanout of hundreds, which took routing
    // from the VDP). The engine leaves reset one engine clock later.
    reg        rst_e;
    always @(posedge clk_eng) rst_e <= ~reset_n;

    always @(posedge clk_eng) begin
        if (rst_e) begin
            req_seen <= 1'b0; ack_r <= 1'b0; e_wr <= 1'b0; e_rd <= 1'b0;
            ack_pending <= 1'b0; e_sel <= 1'b0; e_data <= 8'd0;
            peek_data_e <= 8'hFF;
            cmd_t <= 1'b0; ce_s <= 1'b0;
        end else begin
            e_wr <= 1'b0; e_rd <= 1'b0;
            ce_s <= cmd_ce;
            peek_data_e <= peek_data;
            ack_pending <= e_wr | e_rd;
            if (req_half != req_seen) begin
                req_seen <= req_half;
                e_sel <= sel_half;
                e_data <= data_half;
                e_wr <= wr_half;
                e_rd <= ~wr_half;
            end
            // Wait an extra engine edge after the strobe: the updated pointer
            // and new register value have reached the registered read view.
            // A subsequent CPU acceptance cannot precede that refresh.
            if (ack_pending) ack_r <= ~ack_r;
            if (e_cmd_wr) begin
                cmd_t      <= ~cmd_t;
                cmd_num_e  <= e_cmd_num;
                cmd_data_e <= e_cmd_data;
            end
        end
    end
    assign ack_t = ack_r;

    geo3d_engine #(.AW(MODEL_AW)) u_engine (
        .clk(clk_eng), .rst(rst_e),
        .sel(e_sel), .wr_stb(e_wr), .rd_stb(e_rd), .din(e_data), .dout(),
        .peek_data(peek_data), .peek_status(peek_status),
        .cmd_wr(e_cmd_wr), .cmd_num(e_cmd_num), .cmd_data(e_cmd_data), .cmd_ce(ce_s),
        .run_busy(run_busy)
    );

    // ------------------------------------------------ command writes back to clk
    // Sample command bundle on falling edge of the fast domain.
    // Same physical latency with aligned rising edges; no same-edge
    // release/capture at the command output register.
    reg cmd_half;
    reg [5:0] num_half;
    reg [7:0] cmd_data_half;
    always @(negedge clk) begin
        if(!reset_half_n) cmd_half <= 0;
        else cmd_half <= cmd_t;
        // As above, payload has no independent validity.
        num_half <= cmd_num_e;
        cmd_data_half <= cmd_data_e;
    end
    reg cmd_seen;
    always @(posedge clk) begin
        if (!reset_n) begin
            cmd_seen <= 1'b0; cmd_wr <= 1'b0;
        end else begin
            cmd_wr <= 1'b0;
            if (cmd_half != cmd_seen) begin
                cmd_seen <= cmd_half;
                cmd_wr   <= 1'b1;
                cmd_num  <= num_half;
                cmd_data <= cmd_data_half;
            end
        end
    end
endmodule
