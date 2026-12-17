module sprite68_storage_gold(
input wire clk, reset_n, reg_sprite_mode3, pattern_left_en, pattern_right_en, color_plane_x_en,
input wire [3:0] makeup_plane, palette_set,
input wire [31:0] pattern,
input wire [7:0] color, info_mgx,
input wire [9:0] plane_x,
output wire [1503:0] probe
);
wire [7:0] w_read_pattern12;
	reg			[63:0]	ff_pattern0;
	reg			[63:0]	ff_pattern1;
	reg			[63:0]	ff_pattern2;
	reg			[63:0]	ff_pattern3;
	reg			[63:0]	ff_pattern4;
	reg			[63:0]	ff_pattern5;
	reg			[63:0]	ff_pattern6;
	reg			[63:0]	ff_pattern7;
	reg			[63:0]	ff_pattern8;
	reg			[63:0]	ff_pattern9;
	reg			[63:0]	ff_pattern10;
	reg			[63:0]	ff_pattern11;
	reg			[63:0]	ff_pattern12;
	reg			[63:0]	ff_pattern13;
	reg			[63:0]	ff_pattern14;
	reg			[63:0]	ff_pattern15;
	reg			[11:0]	ff_color0;
	reg			[11:0]	ff_color1;
	reg			[11:0]	ff_color2;
	reg			[11:0]	ff_color3;
	reg			[11:0]	ff_color4;
	reg			[11:0]	ff_color5;
	reg			[11:0]	ff_color6;
	reg			[11:0]	ff_color7;
	reg			[11:0]	ff_color8;
	reg			[11:0]	ff_color9;
	reg			[11:0]	ff_color10;
	reg			[11:0]	ff_color11;
	reg			[11:0]	ff_color12;
	reg			[11:0]	ff_color13;
	reg			[11:0]	ff_color14;
	reg			[11:0]	ff_color15;
	reg			[9:0]	ff_x0;
	reg			[9:0]	ff_x1;
	reg			[9:0]	ff_x2;
	reg			[9:0]	ff_x3;
	reg			[9:0]	ff_x4;
	reg			[9:0]	ff_x5;
	reg			[9:0]	ff_x6;
	reg			[9:0]	ff_x7;
	reg			[9:0]	ff_x8;
	reg			[9:0]	ff_x9;
	reg			[9:0]	ff_x10;
	reg			[9:0]	ff_x11;
	reg			[9:0]	ff_x12;
	reg			[9:0]	ff_x13;
	reg			[9:0]	ff_x14;
	reg			[9:0]	ff_x15;
	reg			[7:0]	ff_mgx0;
	reg			[7:0]	ff_mgx1;
	reg			[7:0]	ff_mgx2;
	reg			[7:0]	ff_mgx3;
	reg			[7:0]	ff_mgx4;
	reg			[7:0]	ff_mgx5;
	reg			[7:0]	ff_mgx6;
	reg			[7:0]	ff_mgx7;
	reg			[7:0]	ff_mgx8;
	reg			[7:0]	ff_mgx9;
	reg			[7:0]	ff_mgx10;
	reg			[7:0]	ff_mgx11;
	reg			[7:0]	ff_mgx12;
	reg			[7:0]	ff_mgx13;
	reg			[7:0]	ff_mgx14;
	reg			[7:0]	ff_mgx15;
assign w_read_pattern12	= { pattern[0] , pattern[1] , pattern[2] , pattern[3] , pattern[4] , pattern[5] , pattern[6] , pattern[7]  };

	always @( posedge clk ) begin
		if( !reset_n ) begin
			ff_pattern0 <= 64'd0;
			ff_pattern1 <= 64'd0;
			ff_pattern2 <= 64'd0;
			ff_pattern3 <= 64'd0;
			ff_pattern4 <= 64'd0;
			ff_pattern5 <= 64'd0;
			ff_pattern6 <= 64'd0;
			ff_pattern7 <= 64'd0;
			ff_pattern8 <= 64'd0;
			ff_pattern9 <= 64'd0;
			ff_pattern10 <= 64'd0;
			ff_pattern11 <= 64'd0;
			ff_pattern12 <= 64'd0;
			ff_pattern13 <= 64'd0;
			ff_pattern14 <= 64'd0;
			ff_pattern15 <= 64'd0;
		end
		else if( reg_sprite_mode3 ) begin
			if( pattern_left_en ) begin
				case( makeup_plane )
				4'd0:		ff_pattern0[ 31: 0]	<= pattern;
				4'd1:		ff_pattern1[ 31: 0]	<= pattern;
				4'd2:		ff_pattern2[ 31: 0]	<= pattern;
				4'd3:		ff_pattern3[ 31: 0]	<= pattern;
				4'd4:		ff_pattern4[ 31: 0]	<= pattern;
				4'd5:		ff_pattern5[ 31: 0]	<= pattern;
				4'd6:		ff_pattern6[ 31: 0]	<= pattern;
				4'd7:		ff_pattern7[ 31: 0]	<= pattern;
				4'd8:		ff_pattern8[ 31: 0]	<= pattern;
				4'd9:		ff_pattern9[ 31: 0]	<= pattern;
				4'd10:		ff_pattern10[31: 0]	<= pattern;
				4'd11:		ff_pattern11[31: 0]	<= pattern;
				4'd12:		ff_pattern12[31: 0]	<= pattern;
				4'd13:		ff_pattern13[31: 0]	<= pattern;
				4'd14:		ff_pattern14[31: 0]	<= pattern;
				4'd15:		ff_pattern15[31: 0]	<= pattern;
				default:	ff_pattern0[ 31: 0]	<= pattern;
				endcase
			end
			else if( pattern_right_en ) begin
				case( makeup_plane )
				4'd0:		ff_pattern0[ 63:32]	<= pattern;
				4'd1:		ff_pattern1[ 63:32]	<= pattern;
				4'd2:		ff_pattern2[ 63:32]	<= pattern;
				4'd3:		ff_pattern3[ 63:32]	<= pattern;
				4'd4:		ff_pattern4[ 63:32]	<= pattern;
				4'd5:		ff_pattern5[ 63:32]	<= pattern;
				4'd6:		ff_pattern6[ 63:32]	<= pattern;
				4'd7:		ff_pattern7[ 63:32]	<= pattern;
				4'd8:		ff_pattern8[ 63:32]	<= pattern;
				4'd9:		ff_pattern9[ 63:32]	<= pattern;
				4'd10:		ff_pattern10[63:32]	<= pattern;
				4'd11:		ff_pattern11[63:32]	<= pattern;
				4'd12:		ff_pattern12[63:32]	<= pattern;
				4'd13:		ff_pattern13[63:32]	<= pattern;
				4'd14:		ff_pattern14[63:32]	<= pattern;
				4'd15:		ff_pattern15[63:32]	<= pattern;
				default:	ff_pattern0[ 63:32]	<= pattern;
				endcase
			end
		end
		else begin
			if( pattern_left_en ) begin
				case( makeup_plane )
				4'd0:		ff_pattern0[ 7: 0]	<= w_read_pattern12;
				4'd1:		ff_pattern1[ 7: 0]	<= w_read_pattern12;
				4'd2:		ff_pattern2[ 7: 0]	<= w_read_pattern12;
				4'd3:		ff_pattern3[ 7: 0]	<= w_read_pattern12;
				4'd4:		ff_pattern4[ 7: 0]	<= w_read_pattern12;
				4'd5:		ff_pattern5[ 7: 0]	<= w_read_pattern12;
				4'd6:		ff_pattern6[ 7: 0]	<= w_read_pattern12;
				4'd7:		ff_pattern7[ 7: 0]	<= w_read_pattern12;
				4'd8:		ff_pattern8[ 7: 0]	<= w_read_pattern12;
				4'd9:		ff_pattern9[ 7: 0]	<= w_read_pattern12;
				4'd10:		ff_pattern10[ 7: 0]	<= w_read_pattern12;
				4'd11:		ff_pattern11[ 7: 0]	<= w_read_pattern12;
				4'd12:		ff_pattern12[ 7: 0]	<= w_read_pattern12;
				4'd13:		ff_pattern13[ 7: 0]	<= w_read_pattern12;
				4'd14:		ff_pattern14[ 7: 0]	<= w_read_pattern12;
				4'd15:		ff_pattern15[ 7: 0]	<= w_read_pattern12;
				default:	ff_pattern0[ 7: 0]	<= w_read_pattern12;
				endcase
			end
			else if( pattern_right_en ) begin
				case( makeup_plane )
				4'd0:		ff_pattern0[15: 8]	<= w_read_pattern12;
				4'd1:		ff_pattern1[15: 8]	<= w_read_pattern12;
				4'd2:		ff_pattern2[15: 8]	<= w_read_pattern12;
				4'd3:		ff_pattern3[15: 8]	<= w_read_pattern12;
				4'd4:		ff_pattern4[15: 8]	<= w_read_pattern12;
				4'd5:		ff_pattern5[15: 8]	<= w_read_pattern12;
				4'd6:		ff_pattern6[15: 8]	<= w_read_pattern12;
				4'd7:		ff_pattern7[15: 8]	<= w_read_pattern12;
				4'd8:		ff_pattern8[15: 8]	<= w_read_pattern12;
				4'd9:		ff_pattern9[15: 8]	<= w_read_pattern12;
				4'd10:		ff_pattern10[15: 8]	<= w_read_pattern12;
				4'd11:		ff_pattern11[15: 8]	<= w_read_pattern12;
				4'd12:		ff_pattern12[15: 8]	<= w_read_pattern12;
				4'd13:		ff_pattern13[15: 8]	<= w_read_pattern12;
				4'd14:		ff_pattern14[15: 8]	<= w_read_pattern12;
				4'd15:		ff_pattern15[15: 8]	<= w_read_pattern12;
				default:	ff_pattern0[15: 8]	<= w_read_pattern12;
				endcase
			end
		end
	end

	always @( posedge clk ) begin
		if( !reset_n ) begin
			ff_color0  <= 12'd0;
			ff_color1  <= 12'd0;
			ff_color2  <= 12'd0;
			ff_color3  <= 12'd0;
			ff_color4  <= 12'd0;
			ff_color5  <= 12'd0;
			ff_color6  <= 12'd0;
			ff_color7  <= 12'd0;
			ff_color8  <= 12'd0;
			ff_color9  <= 12'd0;
			ff_color10 <= 12'd0;
			ff_color11 <= 12'd0;
			ff_color12 <= 12'd0;
			ff_color13 <= 12'd0;
			ff_color14 <= 12'd0;
			ff_color15 <= 12'd0;
		end
		else if( color_plane_x_en ) begin
			case( makeup_plane )
			4'd0:		ff_color0	<= { palette_set, color };
			4'd1:		ff_color1	<= { palette_set, color };
			4'd2:		ff_color2	<= { palette_set, color };
			4'd3:		ff_color3	<= { palette_set, color };
			4'd4:		ff_color4	<= { palette_set, color };
			4'd5:		ff_color5	<= { palette_set, color };
			4'd6:		ff_color6	<= { palette_set, color };
			4'd7:		ff_color7	<= { palette_set, color };
			4'd8:		ff_color8	<= { palette_set, color };
			4'd9:		ff_color9	<= { palette_set, color };
			4'd10:		ff_color10	<= { palette_set, color };
			4'd11:		ff_color11	<= { palette_set, color };
			4'd12:		ff_color12	<= { palette_set, color };
			4'd13:		ff_color13	<= { palette_set, color };
			4'd14:		ff_color14	<= { palette_set, color };
			4'd15:		ff_color15	<= { palette_set, color };
			default:	ff_color0	<= { palette_set, color };
			endcase
		end
	end

	always @( posedge clk ) begin
		if( !reset_n ) begin
			ff_x0 <= 10'd0;
			ff_x1 <= 10'd0;
			ff_x2 <= 10'd0;
			ff_x3 <= 10'd0;
			ff_x4 <= 10'd0;
			ff_x5 <= 10'd0;
			ff_x6 <= 10'd0;
			ff_x7 <= 10'd0;
			ff_x8 <= 10'd0;
			ff_x9 <= 10'd0;
			ff_x10 <= 10'd0;
			ff_x11 <= 10'd0;
			ff_x12 <= 10'd0;
			ff_x13 <= 10'd0;
			ff_x14 <= 10'd0;
			ff_x15 <= 10'd0;
		end
		else if( color_plane_x_en ) begin
			case( makeup_plane )
			4'd0:		ff_x0	<= plane_x;
			4'd1:		ff_x1	<= plane_x;
			4'd2:		ff_x2	<= plane_x;
			4'd3:		ff_x3	<= plane_x;
			4'd4:		ff_x4	<= plane_x;
			4'd5:		ff_x5	<= plane_x;
			4'd6:		ff_x6	<= plane_x;
			4'd7:		ff_x7	<= plane_x;
			4'd8:		ff_x8	<= plane_x;
			4'd9:		ff_x9	<= plane_x;
			4'd10:		ff_x10	<= plane_x;
			4'd11:		ff_x11	<= plane_x;
			4'd12:		ff_x12	<= plane_x;
			4'd13:		ff_x13	<= plane_x;
			4'd14:		ff_x14	<= plane_x;
			4'd15:		ff_x15	<= plane_x;
			default:	ff_x0	<= plane_x;
			endcase
		end
	end

	always @( posedge clk ) begin
		if( !reset_n ) begin
			ff_mgx0		<= 8'd0;
			ff_mgx1		<= 8'd0;
			ff_mgx2		<= 8'd0;
			ff_mgx3		<= 8'd0;
			ff_mgx4		<= 8'd0;
			ff_mgx5		<= 8'd0;
			ff_mgx6		<= 8'd0;
			ff_mgx7		<= 8'd0;
			ff_mgx8		<= 8'd0;
			ff_mgx9		<= 8'd0;
			ff_mgx10	<= 8'd0;
			ff_mgx11	<= 8'd0;
			ff_mgx12	<= 8'd0;
			ff_mgx13	<= 8'd0;
			ff_mgx14	<= 8'd0;
			ff_mgx15	<= 8'd0;
		end
		else if( color_plane_x_en ) begin
			case( makeup_plane )
			4'd0:		ff_mgx0		<= info_mgx;
			4'd1:		ff_mgx1		<= info_mgx;
			4'd2:		ff_mgx2		<= info_mgx;
			4'd3:		ff_mgx3		<= info_mgx;
			4'd4:		ff_mgx4		<= info_mgx;
			4'd5:		ff_mgx5		<= info_mgx;
			4'd6:		ff_mgx6		<= info_mgx;
			4'd7:		ff_mgx7		<= info_mgx;
			4'd8:		ff_mgx8		<= info_mgx;
			4'd9:		ff_mgx9		<= info_mgx;
			4'd10:		ff_mgx10	<= info_mgx;
			4'd11:		ff_mgx11	<= info_mgx;
			4'd12:		ff_mgx12	<= info_mgx;
			4'd13:		ff_mgx13	<= info_mgx;
			4'd14:		ff_mgx14	<= info_mgx;
			4'd15:		ff_mgx15	<= info_mgx;
			default:	ff_mgx0		<= info_mgx;
			endcase
		end
	end

	// --------------------------------------------------------------------
	
assign probe[0*94 +: 94] = {ff_pattern0,ff_color0,ff_x0,ff_mgx0};
assign probe[1*94 +: 94] = {ff_pattern1,ff_color1,ff_x1,ff_mgx1};
assign probe[2*94 +: 94] = {ff_pattern2,ff_color2,ff_x2,ff_mgx2};
assign probe[3*94 +: 94] = {ff_pattern3,ff_color3,ff_x3,ff_mgx3};
assign probe[4*94 +: 94] = {ff_pattern4,ff_color4,ff_x4,ff_mgx4};
assign probe[5*94 +: 94] = {ff_pattern5,ff_color5,ff_x5,ff_mgx5};
assign probe[6*94 +: 94] = {ff_pattern6,ff_color6,ff_x6,ff_mgx6};
assign probe[7*94 +: 94] = {ff_pattern7,ff_color7,ff_x7,ff_mgx7};
assign probe[8*94 +: 94] = {ff_pattern8,ff_color8,ff_x8,ff_mgx8};
assign probe[9*94 +: 94] = {ff_pattern9,ff_color9,ff_x9,ff_mgx9};
assign probe[10*94 +: 94] = {ff_pattern10,ff_color10,ff_x10,ff_mgx10};
assign probe[11*94 +: 94] = {ff_pattern11,ff_color11,ff_x11,ff_mgx11};
assign probe[12*94 +: 94] = {ff_pattern12,ff_color12,ff_x12,ff_mgx12};
assign probe[13*94 +: 94] = {ff_pattern13,ff_color13,ff_x13,ff_mgx13};
assign probe[14*94 +: 94] = {ff_pattern14,ff_color14,ff_x14,ff_mgx14};
assign probe[15*94 +: 94] = {ff_pattern15,ff_color15,ff_x15,ff_mgx15};
endmodule
