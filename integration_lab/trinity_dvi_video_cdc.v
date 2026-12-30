// ---------------------------------------------------------------------------
// WonderTANG Trinity v85 - 4-slot lock-step video CDC bridge
// (clk85m -> dvi_rgb_clk = clk85m / 2).
// Eliminates the 1-of-5 CLKDIV phase hazard and drives DVI_TX_Top from
// dvi_rgb_clk registers (giving TMDS8b10b/sel_xnor the full 23.392 ns period).
// ---------------------------------------------------------------------------
module trinity_dvi_video_cdc #(
	parameter integer W = 27
) (
	input  wire         wr_clk,
	input  wire         wr_rst_n,
	input  wire [W-1:0] wr_data,
	input  wire         rd_clk,
	input  wire         rd_rst_n,
	output reg  [W-1:0] rd_data
);
	reg         wr_half = 1'b0;
	reg [1:0]   wr_idx  = 2'd0;
	reg [1:0]   wr_gray = 2'd0;
	reg [W-1:0] slot0, slot1, slot2, slot3;

	wire [1:0] wr_idx_next = wr_idx + 2'd1;

	always @(posedge wr_clk) begin
		if (!wr_rst_n) begin
			wr_half <= 1'b0;
			wr_idx  <= 2'd0;
			wr_gray <= 2'd0;
		end else begin
			wr_half <= ~wr_half;
			if (wr_half) begin
				case (wr_idx)
					2'd0: slot0 <= wr_data;
					2'd1: slot1 <= wr_data;
					2'd2: slot2 <= wr_data;
					2'd3: slot3 <= wr_data;
				endcase
				wr_idx  <= wr_idx_next;
				wr_gray <= {wr_idx_next[1], wr_idx_next[1] ^ wr_idx_next[0]};
			end
		end
	end

	(* syn_preserve = 1, async_reg = "true" *) reg [1:0] wr_gray_s0 = 2'd0;
	(* syn_preserve = 1, async_reg = "true" *) reg [1:0] wr_gray_s1 = 2'd0;
	reg [2:0] init_cnt = 3'd0;
	reg       rd_run   = 1'b0;
	reg [1:0] rd_idx   = 2'd0;

	wire [1:0] wr_bin_sync = {wr_gray_s1[1], wr_gray_s1[1] ^ wr_gray_s1[0]};

	always @(posedge rd_clk or negedge rd_rst_n) begin
		if (!rd_rst_n) begin
			wr_gray_s0 <= 2'd0;
			wr_gray_s1 <= 2'd0;
			init_cnt   <= 3'd0;
			rd_run     <= 1'b0;
			rd_idx     <= 2'd0;
			rd_data    <= {W{1'b0}};
		end else begin
			wr_gray_s0 <= wr_gray;
			wr_gray_s1 <= wr_gray_s0;
			if (!rd_run) begin
				if (init_cnt == 3'd4) begin
					rd_idx <= wr_bin_sync;
					rd_run <= 1'b1;
				end else begin
					init_cnt <= init_cnt + 3'd1;
				end
				rd_data <= {W{1'b0}};
			end else begin
				case (rd_idx)
					2'd0: rd_data <= slot0;
					2'd1: rd_data <= slot1;
					2'd2: rd_data <= slot2;
					2'd3: rd_data <= slot3;
				endcase
				rd_idx <= rd_idx + 2'd1;
			end
		end
	end
endmodule
