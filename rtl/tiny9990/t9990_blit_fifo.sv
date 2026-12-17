//
// t9990_blit_fifo.sv
//
// BSD 3-Clause License
// 
// Copyright (c) 2024, Shinobu Hashimoto
// 
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
// 
// 1. Redistributions of source code must retain the above copyright notice, this
//    list of conditions and the following disclaimer.
// 
// 2. Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
// 
// 3. Neither the name of the copyright holder nor the names of its
//    contributors may be used to endorse or promote products derived from
//    this software without specific prior written permission.
// 
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
// DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
// FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
// DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
// SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
// CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
// OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
// OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//

`default_nettype none

module T9990_BLIT_FIFO (
    input wire          RESET_n,
    input wire          CLK,
    input wire          CLK_EN,

    input wire [1:0]    CLRM,           // カラーモード
    output reg [5:0]    FREE_COUNT,     // FIFO 空き数
    output reg [5:0]    AVAIL_COUNT,    // FIFO 格納数

    input wire          CLEAR,          // FIFO クリアフラグ

    input wire          ENQUEUE,        // FIFO 格納フラグ
    input wire [4:0]    ENQUEUE_COUNT,  // FIFO 格納ドット数
`ifdef TEST
    input wire [3:0]    ENQUEUE_SHIFT,  // FIFO 格納ビットシフト数
`endif
    input wire [31:0]   ENQUEUE_DATA,   // 2BPP/4BPP/8BPP/16BPP データ入力

    input wire          DEQUEUE,        // FIFO 取り出しフラグ
    input wire [4:0]    DEQUEUE_COUNT,  // FIFO 取り出しドット数
    input wire [3:0]    DEQUEUE_SHIFT,  // FIFO 格納ビットシフト数
    output reg [31:0]   DEQUEUE_DATA    // 2BPP データ出力
);
    /***************************************************************
     * ENQUEUE
     ***************************************************************/
    reg enq[0:15];
    reg w_inc;
    reg [4:0] w_inc_val;
    always_ff @(posedge CLK) begin
        if(CLK_EN && ENQUEUE && CLRM == T9990_REG::CLRM_2BPP) begin
            enq[ 0] <= (ENQUEUE_COUNT >  0);
            enq[ 1] <= (ENQUEUE_COUNT >  1);
            enq[ 2] <= (ENQUEUE_COUNT >  2);
            enq[ 3] <= (ENQUEUE_COUNT >  3);
            enq[ 4] <= (ENQUEUE_COUNT >  4);
            enq[ 5] <= (ENQUEUE_COUNT >  5);
            enq[ 6] <= (ENQUEUE_COUNT >  6);
            enq[ 7] <= (ENQUEUE_COUNT >  7);
            enq[ 8] <= (ENQUEUE_COUNT >  8);
            enq[ 9] <= (ENQUEUE_COUNT >  9);
            enq[10] <= (ENQUEUE_COUNT > 10);
            enq[11] <= (ENQUEUE_COUNT > 11);
            enq[12] <= (ENQUEUE_COUNT > 12);
            enq[13] <= (ENQUEUE_COUNT > 13);
            enq[14] <= (ENQUEUE_COUNT > 14);
            enq[15] <= (ENQUEUE_COUNT > 15);
            w_inc <= 1;
            w_inc_val <= ENQUEUE_COUNT;
        end
        else if(CLK_EN && ENQUEUE && CLRM == T9990_REG::CLRM_4BPP) begin
            enq[ 0] <= (ENQUEUE_COUNT > 0);
            enq[ 1] <= (ENQUEUE_COUNT > 0);
            enq[ 2] <= (ENQUEUE_COUNT > 1);
            enq[ 3] <= (ENQUEUE_COUNT > 1);
            enq[ 4] <= (ENQUEUE_COUNT > 2);
            enq[ 5] <= (ENQUEUE_COUNT > 2);
            enq[ 6] <= (ENQUEUE_COUNT > 3);
            enq[ 7] <= (ENQUEUE_COUNT > 3);
            enq[ 8] <= (ENQUEUE_COUNT > 4);
            enq[ 9] <= (ENQUEUE_COUNT > 4);
            enq[10] <= (ENQUEUE_COUNT > 5);
            enq[11] <= (ENQUEUE_COUNT > 5);
            enq[12] <= (ENQUEUE_COUNT > 6);
            enq[13] <= (ENQUEUE_COUNT > 6);
            enq[14] <= (ENQUEUE_COUNT > 7);
            enq[15] <= (ENQUEUE_COUNT > 7);
            w_inc <= 1;
            w_inc_val <= {ENQUEUE_COUNT[3:0], 1'b0};
        end
        else if(CLK_EN && ENQUEUE && CLRM == T9990_REG::CLRM_8BPP) begin
            enq[ 0] <= (ENQUEUE_COUNT > 0);
            enq[ 1] <= (ENQUEUE_COUNT > 0);
            enq[ 2] <= (ENQUEUE_COUNT > 0);
            enq[ 3] <= (ENQUEUE_COUNT > 0);
            enq[ 4] <= (ENQUEUE_COUNT > 1);
            enq[ 5] <= (ENQUEUE_COUNT > 1);
            enq[ 6] <= (ENQUEUE_COUNT > 1);
            enq[ 7] <= (ENQUEUE_COUNT > 1);
            enq[ 8] <= (ENQUEUE_COUNT > 2);
            enq[ 9] <= (ENQUEUE_COUNT > 2);
            enq[10] <= (ENQUEUE_COUNT > 2);
            enq[11] <= (ENQUEUE_COUNT > 2);
            enq[12] <= (ENQUEUE_COUNT > 3);
            enq[13] <= (ENQUEUE_COUNT > 3);
            enq[14] <= (ENQUEUE_COUNT > 3);
            enq[15] <= (ENQUEUE_COUNT > 3);
            w_inc <= 1;
            w_inc_val <= {ENQUEUE_COUNT[2:0], 2'b00};
        end
        else if(CLK_EN && ENQUEUE && CLRM == T9990_REG::CLRM_16BPP) begin
            enq[ 0] <= (ENQUEUE_COUNT > 0);
            enq[ 1] <= (ENQUEUE_COUNT > 0);
            enq[ 2] <= (ENQUEUE_COUNT > 0);
            enq[ 3] <= (ENQUEUE_COUNT > 0);
            enq[ 4] <= (ENQUEUE_COUNT > 0);
            enq[ 5] <= (ENQUEUE_COUNT > 0);
            enq[ 6] <= (ENQUEUE_COUNT > 0);
            enq[ 7] <= (ENQUEUE_COUNT > 0);
            enq[ 8] <= (ENQUEUE_COUNT > 1);
            enq[ 9] <= (ENQUEUE_COUNT > 1);
            enq[10] <= (ENQUEUE_COUNT > 1);
            enq[11] <= (ENQUEUE_COUNT > 1);
            enq[12] <= (ENQUEUE_COUNT > 1);
            enq[13] <= (ENQUEUE_COUNT > 1);
            enq[14] <= (ENQUEUE_COUNT > 1);
            enq[15] <= (ENQUEUE_COUNT > 1);
            w_inc <= 1;
            w_inc_val <= {ENQUEUE_COUNT[1:0], 3'b000};
        end
        else begin
            enq[ 0] <= 0;
            enq[ 1] <= 0;
            enq[ 2] <= 0;
            enq[ 3] <= 0;
            enq[ 4] <= 0;
            enq[ 5] <= 0;
            enq[ 6] <= 0;
            enq[ 7] <= 0;
            enq[ 8] <= 0;
            enq[ 9] <= 0;
            enq[10] <= 0;
            enq[11] <= 0;
            enq[12] <= 0;
            enq[13] <= 0;
            enq[14] <= 0;
            enq[15] <= 0;
            w_inc <= 0;
        end
    end

`ifdef TEST
    reg [31:0] enqueue_shift_data;
    always_ff @(posedge CLK) begin
        if(CLK_EN && ENQUEUE) begin
            case (ENQUEUE_SHIFT)
                4'd0:   enqueue_shift_data <=  ENQUEUE_DATA;
                4'd1:   enqueue_shift_data <= {ENQUEUE_DATA[29:0],  2'b0};
                4'd2:   enqueue_shift_data <= {ENQUEUE_DATA[27:0],  4'b0};
                4'd3:   enqueue_shift_data <= {ENQUEUE_DATA[25:0],  6'b0};
                4'd4:   enqueue_shift_data <= {ENQUEUE_DATA[23:0],  8'b0};
                4'd5:   enqueue_shift_data <= {ENQUEUE_DATA[21:0], 10'b0};
                4'd6:   enqueue_shift_data <= {ENQUEUE_DATA[19:0], 12'b0};
                4'd7:   enqueue_shift_data <= {ENQUEUE_DATA[17:0], 14'b0};
                4'd8:   enqueue_shift_data <= {ENQUEUE_DATA[15:0], 16'b0};
                4'd9:   enqueue_shift_data <= {ENQUEUE_DATA[13:0], 18'b0};
                4'd10:  enqueue_shift_data <= {ENQUEUE_DATA[11:0], 20'b0};
                4'd11:  enqueue_shift_data <= {ENQUEUE_DATA[ 9:0], 22'b0};
                4'd12:  enqueue_shift_data <= {ENQUEUE_DATA[ 7:0], 24'b0};
                4'd13:  enqueue_shift_data <= {ENQUEUE_DATA[ 5:0], 26'b0};
                4'd14:  enqueue_shift_data <= {ENQUEUE_DATA[ 3:0], 28'b0};
                4'd15:  enqueue_shift_data <= {ENQUEUE_DATA[ 1:0], 30'b0};
            endcase
        end
    end

    wire [1:0] in_pixel_2[0:15];
    assign in_pixel_2[ 0] = enqueue_shift_data[31:30];
    assign in_pixel_2[ 1] = enqueue_shift_data[29:28];
    assign in_pixel_2[ 2] = enqueue_shift_data[27:26];
    assign in_pixel_2[ 3] = enqueue_shift_data[25:24];
    assign in_pixel_2[ 4] = enqueue_shift_data[23:22];
    assign in_pixel_2[ 5] = enqueue_shift_data[21:20];
    assign in_pixel_2[ 6] = enqueue_shift_data[19:18];
    assign in_pixel_2[ 7] = enqueue_shift_data[17:16];
    assign in_pixel_2[ 8] = enqueue_shift_data[15:14];
    assign in_pixel_2[ 9] = enqueue_shift_data[13:12];
    assign in_pixel_2[10] = enqueue_shift_data[11:10];
    assign in_pixel_2[11] = enqueue_shift_data[ 9: 8];
    assign in_pixel_2[12] = enqueue_shift_data[ 7: 6];
    assign in_pixel_2[13] = enqueue_shift_data[ 5: 4];
    assign in_pixel_2[14] = enqueue_shift_data[ 3: 2];
    assign in_pixel_2[15] = enqueue_shift_data[ 1: 0];
`else
    wire [1:0] in_pixel_2[0:15];
    assign in_pixel_2[ 0] = ENQUEUE_DATA[31:30];
    assign in_pixel_2[ 1] = ENQUEUE_DATA[29:28];
    assign in_pixel_2[ 2] = ENQUEUE_DATA[27:26];
    assign in_pixel_2[ 3] = ENQUEUE_DATA[25:24];
    assign in_pixel_2[ 4] = ENQUEUE_DATA[23:22];
    assign in_pixel_2[ 5] = ENQUEUE_DATA[21:20];
    assign in_pixel_2[ 6] = ENQUEUE_DATA[19:18];
    assign in_pixel_2[ 7] = ENQUEUE_DATA[17:16];
    assign in_pixel_2[ 8] = ENQUEUE_DATA[15:14];
    assign in_pixel_2[ 9] = ENQUEUE_DATA[13:12];
    assign in_pixel_2[10] = ENQUEUE_DATA[11:10];
    assign in_pixel_2[11] = ENQUEUE_DATA[ 9: 8];
    assign in_pixel_2[12] = ENQUEUE_DATA[ 7: 6];
    assign in_pixel_2[13] = ENQUEUE_DATA[ 5: 4];
    assign in_pixel_2[14] = ENQUEUE_DATA[ 3: 2];
    assign in_pixel_2[15] = ENQUEUE_DATA[ 1: 0];
`endif

    // Trinity v02: collapse the 16 pointers into one circular pointer per
    // direction. The offsets were always (pointer + lane) modulo 32.
    // Preserve delayed enqueue controls, no data reset, and partial dequeue
    // updates exactly as the original pipeline.
    reg [4:0] w_ptr, r_ptr;
    always_ff @(posedge CLK or negedge RESET_n) begin
        if(!RESET_n || CLEAR) w_ptr <= 0;
        else if(w_inc) w_ptr <= w_ptr + w_inc_val;
    end
    reg [4:0] r_step;
    always_comb begin
        case(CLRM)
            T9990_REG::CLRM_2BPP:  r_step = DEQUEUE_COUNT;
            T9990_REG::CLRM_4BPP:  r_step = {DEQUEUE_COUNT[3:0],1'b0};
            T9990_REG::CLRM_8BPP:  r_step = {DEQUEUE_COUNT[2:0],2'b0};
            T9990_REG::CLRM_16BPP: r_step = {DEQUEUE_COUNT[1:0],3'b0};
            default:             r_step = 0;
        endcase
    end
    always_ff @(posedge CLK or negedge RESET_n) begin
        if(!RESET_n || CLEAR) r_ptr <= 0;
        else if(DEQUEUE && CLK_EN) r_ptr <= r_ptr + r_step;
    end

    // v38: 32 two-bit lanes, two 16-lane banks. Exactly the same
    // modulo-32 location as the old 64-bit circular barrel. Each
    // operation touches at most 16 distinct lanes, so rotate the
    // 32-bit payload once and select the bank per physical lane.
    reg [63:0] buffer;
    wire [31:0] w_data [0:4];
    wire [15:0] w_mask [0:4];
    wire [31:0] r_data [0:4];
    // v51: combine the read rotation and output alignment in one barrel.
    // Bank selection still refers to the ORIGINAL read pointer; using
    // the effective rotation for bank selection would corrupt wraparound.
    // For output lane j, the old source was (r_ptr + 15-j-shift) mod 16.
    // The high lanes excluded by DEQUEUE_SHIFT retain their previous data.
    wire [3:0] r_rotate = r_ptr[3:0] - DEQUEUE_SHIFT;

    genvar lane, stage;
    generate
        for(lane=0; lane<16; lane=lane+1) begin: bank_lanes
            localparam [3:0] LANE = lane;
            wire w_bank = w_ptr[4] ^ (LANE < w_ptr[3:0]);
            wire r_bank = r_ptr[4] ^ (LANE < r_ptr[3:0]);
            assign w_data[0][2*lane+:2] = in_pixel_2[lane];
            assign w_mask[0][lane] = enq[lane];
            assign r_data[0][2*lane+:2] =
                r_bank ? buffer[32+2*lane+:2] : buffer[2*lane+:2];
            always_ff @(posedge CLK) begin
                if(w_mask[4][lane] && !w_bank)
                    buffer[2*lane+:2] <= w_data[4][2*lane+:2];
                if(w_mask[4][lane] && w_bank)
                    buffer[32+2*lane+:2] <= w_data[4][2*lane+:2];
            end
        end
        for(stage=0; stage<4; stage=stage+1) begin: rotate
            localparam integer LANES = (1<<stage);
            localparam integer BITS = 2*LANES;
            assign w_data[stage+1] = w_ptr[stage] ?
                {w_data[stage][31-BITS:0],w_data[stage][31:32-BITS]} : w_data[stage];
            assign w_mask[stage+1] = w_ptr[stage] ?
                {w_mask[stage][15-LANES:0],w_mask[stage][15:16-LANES]} : w_mask[stage];
            assign r_data[stage+1] = r_rotate[stage] ?
                {r_data[stage][BITS-1:0],r_data[stage][31:BITS]} : r_data[stage];
        end
    endgenerate

    wire [31:0] dequeue_word;
    generate
        for(lane=0; lane<16; lane=lane+1) begin: read_lanes
            assign dequeue_word[31-2*lane-:2] = r_data[4][2*lane+:2];
        end
    endgenerate
    // The rotation absorbs the shift; the per-lane write enable
    // below still prevents wrapped bits from updating the output.
    generate
        for(lane=0; lane<16; lane=lane+1) begin: dequeue_lanes
            always_ff @(posedge CLK or negedge RESET_n) begin
                if(!RESET_n || CLEAR) begin
                    // Original holds stored data through reset/clear.
                end
                else if(DEQUEUE && CLK_EN && DEQUEUE_SHIFT<=15-lane)
                    DEQUEUE_DATA[2*lane+:2] <= dequeue_word[2*lane+:2];
            end
        end
    endgenerate

    /***************************************************************
     * counter
     ***************************************************************/
    always_ff @(posedge CLK or negedge RESET_n) begin
        if(!RESET_n || CLEAR) begin
            AVAIL_COUNT <= 0;
        end
        else if(CLK_EN && ENQUEUE && DEQUEUE) begin
            AVAIL_COUNT <= AVAIL_COUNT + ENQUEUE_COUNT - DEQUEUE_COUNT;
        end
        else if(CLK_EN && ENQUEUE) begin
            AVAIL_COUNT <= AVAIL_COUNT + ENQUEUE_COUNT;
        end
        else if(CLK_EN && DEQUEUE) begin
            AVAIL_COUNT <= AVAIL_COUNT - DEQUEUE_COUNT;
        end
    end

    always_ff @(posedge CLK or negedge RESET_n) begin
        if(!RESET_n || CLEAR) begin
            FREE_COUNT <= 0;
        end
        else if(CLK_EN) begin
            case (CLRM)
                T9990_REG::CLRM_2BPP:  FREE_COUNT <= 6'd32 - AVAIL_COUNT;
                T9990_REG::CLRM_4BPP:  FREE_COUNT <= 6'd16 - AVAIL_COUNT;
                T9990_REG::CLRM_8BPP:  FREE_COUNT <= 6'd 8 - AVAIL_COUNT;
                T9990_REG::CLRM_16BPP: FREE_COUNT <= 6'd 4 - AVAIL_COUNT;
            endcase
        end
    end
endmodule

`default_nettype wire
