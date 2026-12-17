module sprite68_storage_opt(
input wire clk, reset_n, reg_sprite_mode3, pattern_left_en, pattern_right_en, color_plane_x_en,
input wire [3:0] makeup_plane, palette_set,
input wire [31:0] pattern,
input wire [7:0] color, info_mgx,
input wire [9:0] plane_x,
output wire [1503:0] probe
);
wire [7:0] w_read_pattern12;
assign w_read_pattern12	= { pattern[0] , pattern[1] , pattern[2] , pattern[3] , pattern[4] , pattern[5] , pattern[6] , pattern[7]  };

    // Trinity v0.4: 16 entries with independent write/read addresses.
    // SSRAM contents are not reset: validity masks reproduce the original
    // synchronous reset to zero, including partially written patterns.
    reg [7:0]  pat0 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [7:0]  pat1 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [15:0] pat2 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [31:0] pat3 [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [29:0] attr [0:15] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [15:0] valid0, valid1, valid2, valid3, valid_attr;
    wire left_wr = reset_n && pattern_left_en;
    wire right_wr = reset_n && !pattern_left_en && pattern_right_en;
    wire we0 = left_wr;
    wire we1 = (left_wr && reg_sprite_mode3) || (right_wr && !reg_sprite_mode3);
    wire we2 = left_wr && reg_sprite_mode3;
    wire we3 = right_wr && reg_sprite_mode3;
    wire wea = reset_n && color_plane_x_en;
    always @(posedge clk) begin
        if (we0) pat0[makeup_plane] <= reg_sprite_mode3 ? pattern[7:0] : w_read_pattern12;
        if (we1) pat1[makeup_plane] <= reg_sprite_mode3 ? pattern[15:8] : w_read_pattern12;
        if (we2) pat2[makeup_plane] <= pattern[31:16];
        if (we3) pat3[makeup_plane] <= pattern;
        if (wea) attr[makeup_plane] <= {palette_set, color, plane_x, info_mgx};
        if (!reset_n) begin
            valid0 <= 0; valid1 <= 0; valid2 <= 0; valid3 <= 0; valid_attr <= 0;
        end else begin
            if (we0) valid0[makeup_plane] <= 1'b1;
            if (we1) valid1[makeup_plane] <= 1'b1;
            if (we2) valid2[makeup_plane] <= 1'b1;
            if (we3) valid3[makeup_plane] <= 1'b1;
            if (wea) valid_attr[makeup_plane] <= 1'b1;
        end
    end

	// --------------------------------------------------------------------
	
assign probe[0*94 +: 94] = {valid3[0] ? pat3[0] : 32'd0,valid2[0] ? pat2[0] : 16'd0,valid1[0] ? pat1[0] : 8'd0,valid0[0] ? pat0[0] : 8'd0,valid_attr[0] ? attr[0] : 30'd0};
assign probe[1*94 +: 94] = {valid3[1] ? pat3[1] : 32'd0,valid2[1] ? pat2[1] : 16'd0,valid1[1] ? pat1[1] : 8'd0,valid0[1] ? pat0[1] : 8'd0,valid_attr[1] ? attr[1] : 30'd0};
assign probe[2*94 +: 94] = {valid3[2] ? pat3[2] : 32'd0,valid2[2] ? pat2[2] : 16'd0,valid1[2] ? pat1[2] : 8'd0,valid0[2] ? pat0[2] : 8'd0,valid_attr[2] ? attr[2] : 30'd0};
assign probe[3*94 +: 94] = {valid3[3] ? pat3[3] : 32'd0,valid2[3] ? pat2[3] : 16'd0,valid1[3] ? pat1[3] : 8'd0,valid0[3] ? pat0[3] : 8'd0,valid_attr[3] ? attr[3] : 30'd0};
assign probe[4*94 +: 94] = {valid3[4] ? pat3[4] : 32'd0,valid2[4] ? pat2[4] : 16'd0,valid1[4] ? pat1[4] : 8'd0,valid0[4] ? pat0[4] : 8'd0,valid_attr[4] ? attr[4] : 30'd0};
assign probe[5*94 +: 94] = {valid3[5] ? pat3[5] : 32'd0,valid2[5] ? pat2[5] : 16'd0,valid1[5] ? pat1[5] : 8'd0,valid0[5] ? pat0[5] : 8'd0,valid_attr[5] ? attr[5] : 30'd0};
assign probe[6*94 +: 94] = {valid3[6] ? pat3[6] : 32'd0,valid2[6] ? pat2[6] : 16'd0,valid1[6] ? pat1[6] : 8'd0,valid0[6] ? pat0[6] : 8'd0,valid_attr[6] ? attr[6] : 30'd0};
assign probe[7*94 +: 94] = {valid3[7] ? pat3[7] : 32'd0,valid2[7] ? pat2[7] : 16'd0,valid1[7] ? pat1[7] : 8'd0,valid0[7] ? pat0[7] : 8'd0,valid_attr[7] ? attr[7] : 30'd0};
assign probe[8*94 +: 94] = {valid3[8] ? pat3[8] : 32'd0,valid2[8] ? pat2[8] : 16'd0,valid1[8] ? pat1[8] : 8'd0,valid0[8] ? pat0[8] : 8'd0,valid_attr[8] ? attr[8] : 30'd0};
assign probe[9*94 +: 94] = {valid3[9] ? pat3[9] : 32'd0,valid2[9] ? pat2[9] : 16'd0,valid1[9] ? pat1[9] : 8'd0,valid0[9] ? pat0[9] : 8'd0,valid_attr[9] ? attr[9] : 30'd0};
assign probe[10*94 +: 94] = {valid3[10] ? pat3[10] : 32'd0,valid2[10] ? pat2[10] : 16'd0,valid1[10] ? pat1[10] : 8'd0,valid0[10] ? pat0[10] : 8'd0,valid_attr[10] ? attr[10] : 30'd0};
assign probe[11*94 +: 94] = {valid3[11] ? pat3[11] : 32'd0,valid2[11] ? pat2[11] : 16'd0,valid1[11] ? pat1[11] : 8'd0,valid0[11] ? pat0[11] : 8'd0,valid_attr[11] ? attr[11] : 30'd0};
assign probe[12*94 +: 94] = {valid3[12] ? pat3[12] : 32'd0,valid2[12] ? pat2[12] : 16'd0,valid1[12] ? pat1[12] : 8'd0,valid0[12] ? pat0[12] : 8'd0,valid_attr[12] ? attr[12] : 30'd0};
assign probe[13*94 +: 94] = {valid3[13] ? pat3[13] : 32'd0,valid2[13] ? pat2[13] : 16'd0,valid1[13] ? pat1[13] : 8'd0,valid0[13] ? pat0[13] : 8'd0,valid_attr[13] ? attr[13] : 30'd0};
assign probe[14*94 +: 94] = {valid3[14] ? pat3[14] : 32'd0,valid2[14] ? pat2[14] : 16'd0,valid1[14] ? pat1[14] : 8'd0,valid0[14] ? pat0[14] : 8'd0,valid_attr[14] ? attr[14] : 30'd0};
assign probe[15*94 +: 94] = {valid3[15] ? pat3[15] : 32'd0,valid2[15] ? pat2[15] : 16'd0,valid1[15] ? pat1[15] : 8'd0,valid0[15] ? pat0[15] : 8'd0,valid_attr[15] ? attr[15] : 30'd0};
endmodule
