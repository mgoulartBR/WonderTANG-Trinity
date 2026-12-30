`timescale 1ps/1ps

// Automated testbench for trinity_dvi_video_cdc (V85 DviVideoCDC).
// Sweeps all 5 CLKDIV phases (0, 4.678, 9.357, 14.035, 18.713 ns) x 2 pixel
// parities x jitter (+900 ps), verifying zero dropped/corrupted pixels and
// >= 15 ns setup/hold margin on every slot read.
module dvi_video_cdc_tb;
    localparam integer T85 = 11696;
    localparam integer T42 = 23392;

    reg wr_clk = 0;
    reg rd_clk_base = 0;
    reg wr_rst_n = 0;
    reg rd_rst_n = 0;
    reg [26:0] wr_data = 0;
    wire [26:0] rd_data;

    integer phase_ps = 0;
    reg rd_clk = 0;

    always #(T85/2) wr_clk = ~wr_clk;
    always #(T42/2) rd_clk_base = ~rd_clk_base;
    always @(rd_clk_base) rd_clk <= #(phase_ps) rd_clk_base;

    trinity_dvi_video_cdc dut (
        .wr_clk(wr_clk), .wr_rst_n(wr_rst_n), .wr_data(wr_data),
        .rd_clk(rd_clk), .rd_rst_n(rd_rst_n), .rd_data(rd_data)
    );

    time last_wr_t [0:3];
    always @(posedge wr_clk) begin
        if (wr_rst_n && dut.wr_half) begin
            last_wr_t[dut.wr_idx] = $time;
        end
    end

    reg pix_toggle = 0;
    reg [26:0] pix_val = 27'h1000001;
    integer pix_parity = 0;
    always @(posedge wr_clk) begin
        if (!wr_rst_n) begin
            pix_toggle <= pix_parity[0];
            pix_val    <= 27'h1000001;
            wr_data    <= 27'h1000001;
        end else begin
            pix_toggle <= ~pix_toggle;
            if (pix_toggle) begin
                pix_val <= pix_val + 27'd1;
                wr_data <= pix_val + 27'd1;
            end
        end
    end

    integer ph, par, i, errs;
    integer min_setup_all, min_hold_all;
    reg [26:0] prev_rd;
    integer rd_started;

    initial begin
        errs = 0;
        min_setup_all = 999999;
        min_hold_all  = 999999;
        for (ph = 0; ph < 10; ph = ph + 1) begin
            for (par = 0; par < 2; par = par + 1) begin
                phase_ps = (ph < 5) ? (ph * 4678) : ((ph - 5) * 4678 + 900);
                pix_parity = par;
                wr_rst_n = 0;
                rd_rst_n = 0;
                last_wr_t[0] = 0; last_wr_t[1] = 0; last_wr_t[2] = 0; last_wr_t[3] = 0;
                repeat (10) @(posedge wr_clk);
                wr_rst_n = 1;
                repeat (5 + ph) @(posedge wr_clk);
                rd_rst_n = 1;

                rd_started = 0;
                prev_rd = 0;

                for (i = 0; i < 300; i = i + 1) begin
                    @(posedge rd_clk);
                    if (dut.rd_run) begin
                        begin : chk
                            integer dt, hold_dt;
                            dt = $time - last_wr_t[dut.rd_idx];
                            hold_dt = 4*T42 - dt;
                            if (dt < min_setup_all) min_setup_all = dt;
                            if (hold_dt < min_hold_all) min_hold_all = hold_dt;
                            if (dt < 15000 || hold_dt < 15000) begin
                                $display("FAIL timing ph=%0d par=%0d dt=%0d ps hold=%0d ps", ph, par, dt, hold_dt);
                                errs = errs + 1;
                            end
                        end
                        #1;
                        if (rd_started) begin
                            if (rd_data !== prev_rd + 27'd1) begin
                                $display("FAIL seq ph=%0d par=%0d got=%h exp=%h", ph, par, rd_data, prev_rd + 27'd1);
                                errs = errs + 1;
                            end
                        end
                        if (rd_data != 0) begin
                            prev_rd = rd_data;
                            rd_started = 1;
                        end
                    end
                end
            end
        end
        if (errs == 0)
            $display("PASS DVI_VIDEO_CDC cases=20 min_setup=%0dps min_hold=%0dps", min_setup_all, min_hold_all);
        else
            $display("FAIL DVI_VIDEO_CDC errs=%0d", errs);
        $finish;
    end
endmodule
