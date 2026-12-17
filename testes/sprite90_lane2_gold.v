module sprite90_lane2_gold(
input CLK, RESET_n, DISABLE, DCLK_EN, spr_out_flag, cur_out_flag, IS_CUR,
input [4:0] copy_count, fetch_visible_count,
input [63:0] curr_copy_pat,
input [31:0] curr_copy_atr,
output wire [77:0] probe
);
localparam [3:0] v_num = 2;
localparam MAX_CUR_PLANE_COUNT=2;
wire copy_visible = copy_count < fetch_visible_count;
reg [63:0] view_pat;
reg [9:0] view_x;
reg [1:0] view_pri,view_sc;
reg view_valid;
wire spr_area = view_x[9:4]==0;
wire cur_area = view_x[9:5]==0;
            // 表示範囲内に入ったら X 座標値をシフト
            always @(posedge CLK) begin
                if(!RESET_n) begin
                    view_pat <= 0;
                    view_x <= 0;
                    view_pri <= 0;
                    view_sc <= 0;
                end
                else if(DISABLE) begin
                end

                // 表示データの初期設定
                else if({1'b0, v_num} == copy_count) begin
                    if(v_num >= fetch_visible_count) begin
                        view_pat <= 0;
                        view_x <= 0;
                        view_pri <= 2'b01;
                        view_sc <= 0;
                    end
                    else begin
                        // パターンをコピー
                        view_pat <= curr_copy_pat;

                        // アトリビュートをコピー
                        view_x <= {curr_copy_atr[25:24], curr_copy_atr[23:16]} + (IS_CUR ? 6'd32 : 5'd16);
                        view_pri <= curr_copy_atr[29:28];
                        view_sc <= curr_copy_atr[31:30];
                    end
                end

                // X 座標をデクリメントして 0~15 になったら出力
                else if(DCLK_EN && spr_out_flag) begin
                    view_x <= view_x - 1'd1;
                    if(spr_area) view_pat <= {view_pat[64-4-1:0], 4'b0000};
                end

                // X 座標をデクリメントして 0~31 になったら出力
                else if(DCLK_EN && cur_out_flag && v_num < MAX_CUR_PLANE_COUNT) begin
                    view_x <= view_x - 1'd1;
                    if(cur_area) view_pat <= {view_pat[64-1-1:0], 1'b0};
                end
            end

assign probe = {view_pat,view_x,view_pri,view_sc};
endmodule
