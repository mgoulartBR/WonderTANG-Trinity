`timescale 1ps/1ps
// v76 laboratory for trinity_dvi_quiet_reset.
// MODE 0: v76 sequence. Must PASS (quiet release + CLKDIV/OSER10 alignment).
// MODE 1: mutation, same RTL with GATE=0 (no clock stop). The checker must
//         detect releases close to FCLK edges -> prints PASS DVI_QUIET_MUTATION.
// MODE 2: v75 scheme (CLKDIV released at PLL lock, OSER10 via 3-FF pipe on the
//         reset clock). Informational: counts misaligned divider phases.
// Behavioral models, NOT Gowin silicon:
//  - DHCEN: clock gate whose CE is latched while CLKIN is low (glitch free).
//  - CLKDIV and OSER10: mod-5 load counters cleared by their async resets.
//    The real OSER10 internals are not documented (UG289 only says RESET is
//    an asynchronous active-high input); the counter is the pessimistic model.
//  - Independent route delays 0..3 ns on every reset branch, per trial.
module dvi_quiet_reset_tb;
parameter integer MODE   = 0;
parameter integer TRIALS = 400;
localparam integer P_FAST = 4678;    // 213.75 MHz (ps)
localparam integer P_SYS  = 11695;   // 85.5 MHz = 2.5 x fast period
localparam integer QUIET  = 20000;   // required distance (ps) release <-> FCLK edge

reg clk = 0, fast = 0;
always #(P_SYS/2.0)  clk  = ~clk;
always #(P_FAST/2.0) fast = ~fast;     // PLL CLKOUT and CLKOUTP (phase 0)

reg req_n = 0, lock = 0;
wire dvi_rst_n_q, hclk_stop, ready;
trinity_dvi_quiet_reset #(.GATE(MODE == 1 ? 0 : 1)) dut(
    .clk(clk), .req_n(req_n), .hclk_ref(fast),
    .dvi_rst_n(dvi_rst_n_q), .hclk_stop(hclk_stop), .ready(ready));

// v75 reference chain: 3 FFs on the reset clock from a clk85m request FF.
reg old_req = 0; reg [2:0] old_pipe = 0;
always @(posedge clk)  old_req  <= req_n;
always @(posedge fast) old_pipe <= {old_pipe[1:0], old_req};

wire src_rst_n  = (MODE == 2) ? old_pipe[2] : dvi_rst_n_q;
wire stop_eff   = (MODE == 2) ? 1'b0 : hclk_stop;
wire div_src_n  = (MODE == 2) ? lock : dvi_rst_n_q;

// DHCEN model
reg ce_l = 0;
always @(fast or stop_eff) if (!fast) ce_l = stop_eff;
wire fclk = fast & ~ce_l;

// reset branches with per-trial route delays
integer d_div, d_os[0:3];
reg rst_div_n = 0; reg [3:0] rst_os_n = 0;
always @(div_src_n) rst_div_n <= #(d_div) div_src_n;
genvar g;
generate for (g = 0; g < 4; g = g + 1) begin : br
    always @(src_rst_n) rst_os_n[g] <= #(d_os[g]) src_rst_n;
end endgenerate

// CLKDIV and OSER10 load-counter models
reg [2:0] div_cnt = 0; reg [2:0] os_cnt [0:3];
always @(posedge fclk or negedge rst_div_n)
    if (!rst_div_n) div_cnt <= 0; else div_cnt <= (div_cnt == 4) ? 0 : div_cnt + 1;
generate for (g = 0; g < 4; g = g + 1) begin : os
    always @(posedge fclk or negedge rst_os_n[g])
        if (!rst_os_n[g]) os_cnt[g] <= 0; else os_cnt[g] <= (os_cnt[g] == 4) ? 0 : os_cnt[g] + 1;
end endgenerate

// quiet-release checker: distance between every reset-branch rise and the
// nearest gated FCLK edge (rising or falling).
realtime last_edge = -1e9;
realtime pending_rise [0:4];
integer  pending_n = 0, k;
integer  releases = 0, violations = 0;
realtime min_before = 1e9, min_after = 1e9;
always @(fclk) begin
    last_edge = $realtime;
    for (k = 0; k < pending_n; k = k + 1) begin
        if ($realtime - pending_rise[k] < min_after) min_after = $realtime - pending_rise[k];
        if ($realtime - pending_rise[k] < QUIET) violations = violations + 1;
    end
    pending_n = 0;
end
task automatic note_rise;
    begin
        releases = releases + 1;
        if ($realtime - last_edge < min_before) min_before = $realtime - last_edge;
        if ($realtime - last_edge < QUIET) violations = violations + 1;
        pending_rise[pending_n] = $realtime; pending_n = pending_n + 1;
    end
endtask
always @(posedge rst_div_n)   note_rise();
always @(posedge rst_os_n[0]) note_rise();
always @(posedge rst_os_n[1]) note_rise();
always @(posedge rst_os_n[2]) note_rise();
always @(posedge rst_os_n[3]) note_rise();
// A release cancelled by a new assertion before any FCLK edge is not a
// release: that branch is in reset again when the clock returns.
integer cancelled = 0;
always @(negedge rst_div_n or negedge rst_os_n[0] or negedge rst_os_n[1] or
         negedge rst_os_n[2] or negedge rst_os_n[3]) begin
    cancelled = cancelled + pending_n; pending_n = 0;
end

// alignment + continuity checker while running
reg checking = 0;
integer misalign = 0, edges = 0, gaps = 0, trial_bad = 0;
realtime prev_rise = 0;
always @(posedge fclk) begin
    #1;
    if (checking) begin
        edges = edges + 1;
        if ($realtime - prev_rise != P_FAST) gaps = gaps + 1;
        if (os_cnt[0] != div_cnt || os_cnt[1] != div_cnt || os_cnt[2] != div_cnt || os_cnt[3] != div_cnt)
            trial_bad = 1;
    end
    prev_rise = $realtime;
end

integer t, aborted = 0, bad_trials = 0;
integer seed;
initial begin
    seed = 76;
    d_div = 0; for (k = 0; k < 4; k = k + 1) d_os[k] = 0;
    for (t = 0; t < TRIALS; t = t + 1) begin
        // new route delays and a reset request at an arbitrary phase
        d_div = $urandom(seed) % 3000; seed = seed + 1;
        for (k = 0; k < 4; k = k + 1) d_os[k] = $urandom % 3000;
        req_n = 0; lock = 0; checking = 0;
        #(300000 + ($urandom % 50000));
        lock = 1;                                   // PLL lock (v75 CLKDIV release)
        #(20000 + ($urandom % 400000));
        req_n = 1;                                  // reset chain released
        // one trial in four aborts in the middle of the sequence
        if ((t % 4) == 3) begin
            #(($urandom % 30) * P_SYS + ($urandom % P_SYS));
            req_n = 0; aborted = aborted + 1;
            #(200000 + ($urandom % 20000));
            req_n = 1;
        end
        #(2000000);
        if (MODE != 2 && !ready) begin $display("FAIL not ready trial=%0d", t); $fatal(1); end
        trial_bad = 0; checking = 1;
        #(1000000 + ($urandom % 1000000));
        checking = 0;
        if (trial_bad) bad_trials = bad_trials + 1;
    end
    $display("TRACE releases=%0d violations=%0d min_before=%0.0fps min_after=%0.0fps edges=%0d gaps=%0d misaligned_trials=%0d aborted=%0d cancelled=%0d",
             releases, violations, min_before, min_after, edges, gaps, bad_trials, aborted, cancelled);
    if (MODE == 0) begin
        if (violations == 0 && bad_trials == 0 && gaps == 0 && edges > 0)
            $display("PASS DVI_QUIET_RESET trials=%0d releases=%0d min_gap_ns=%0.1f edges=%0d aborted=%0d",
                     TRIALS, releases, (min_before < min_after ? min_before : min_after)/1000.0, edges, aborted);
        else $display("FAIL DVI_QUIET_RESET");
    end else if (MODE == 1) begin
        if (violations > 0) $display("PASS DVI_QUIET_MUTATION detected=%0d", violations);
        else $display("FAIL DVI_QUIET_MUTATION checker blind");
    end else
        $display("INFO DVI_V75_SCHEME trials=%0d misaligned=%0d releases_near_edge=%0d", TRIALS, bad_trials, violations);
    $finish;
end
endmodule
