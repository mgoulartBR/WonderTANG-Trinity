// Four engines, four successive groups. 16 independent state slots.
// Immutable versioned pattern store + dynamic position; one dot per four clocks.
module sprite_banked_dual(
 input wire clk, reset_n, load, start, cursor,
 input wire [3:0] lane, csp,
 input wire valid,
 input wire [77:0] payload,
 output wire ready,
 output reg done,
 output wire [8:0] pixel,
 output reg conflict
);
 reg busy;
 reg [1:0] group;
 reg mode;
 reg [3:0] csp_latched;
 // Each slot has two immutable load versions. A load writes the opposite
 // version. The current dot snapshots version, validity and freshness.
 // At least 16 clocks between writes to a slot (producer contract);
 // the four-cycle dot therefore cannot lose a snapshotted payload.
 reg [15:0] mask, mask_snap, tag, tag_snap, fresh, fresh_snap, dirty;
 reg acc_hit;
 assign ready = !busy;
 wire launch = start && !busy;
 wire step = busy || launch;
 // Group is always zero when idle; no launch-dependent RAM address mux.
 wire [1:0] index = group;
 wire mode_now = busy ? mode : cursor;
 wire [3:0] csp_now = busy ? csp_latched : csp;
 wire [3:0] hits;
 wire [8:0] colors [0:3];
 wire [3:0] clear_fresh;
 wire [3:0] alias_hazard;
 // v53: decode the next row directly from the four legal sequencer
 // states. Idle always has group=0; busy has group=1,2,3.
 // A shared one-hot decode replaces cascaded dynamic slot muxes.
 // Group alone encodes the active state: group==0 iff !busy.
 // Avoid routing busy through the prefetch address and tag decode.
 wire idle_row = group==2'd0;
 wire row0 = (idle_row && !start) || group==2'd3;
 wire row1 = idle_row && start;
 wire row2 = group==2'd1;
 wire row3 = group==2'd2;
 wire [1:0] pre_row = {group[1]^group[0], idle_row ? start : !group[0]};
 genvar b, bit_i, nib_i, col_i, group_i;
 generate for(b=0;b<4;b=b+1) begin: bank
    // One write port for loads, one asynchronous lookahead read port.
    // Its output is captured a cycle before rendering.
    reg [77:0] patterns [0:7] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [9:0] work_x [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [6:0] work_off [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    // Store the predecoded window index alongside the binary offset.
    // It is initialized and updated by exactly the same writes, so the
    // read path no longer decodes a binary distributed-RAM output.
    // v64: two one-hot 4-way selectors, stored in the same write.
    reg [3:0] work_coarse [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [3:0] work_fine [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    localparam [1:0] B = b;
    wire [3:0] slot_id = {group,B};
    wire incoming = load && lane[1:0]==B;
    // The same decoded row selects tag, freshness and validity.
    // Rows 0/1 use the live state, rows 2/3 use the dot snapshot.
    wire pre_tag = (row0 & tag[{2'd0,B}]) |
                   (row1 & tag[{2'd1,B}]) |
                   (row2 & tag_snap[{2'd2,B}]) |
                   (row3 & tag_snap[{2'd3,B}]);
    wire pre_fresh = (row0 & fresh[{2'd0,B}]) |
                     (row1 & fresh[{2'd1,B}]) |
                     (row2 & fresh_snap[{2'd2,B}]) |
                     (row3 & fresh_snap[{2'd3,B}]);
    wire pre_valid = (row0 & mask[{2'd0,B}]) |
                     (row1 & mask[{2'd1,B}]) |
                     (row2 & mask_snap[{2'd2,B}]) |
                     (row3 & mask_snap[{2'd3,B}]);
    // Row-zero concurrent loads forward new data and metadata.
    wire pre_bypass = row0 && incoming && lane[3:2]==0;
    reg selected_tag, selected_fresh, selected_valid;
    always @(posedge clk or negedge reset_n) begin
       if(!reset_n) begin
           selected_tag<=0; selected_fresh<=0; selected_valid<=0;
       end else begin
           selected_tag<=pre_bypass ? ~tag[{2'd0,B}] : pre_tag;
           selected_fresh<=pre_bypass | pre_fresh;
           selected_valid<=pre_bypass ? valid : pre_valid;
       end
    end
    // v66: split the coarse and fine window selectors at the existing
    // prefetch edge. No additional cycle in the four-group schedule.
    wire [77:0] pre_pattern = patterns[{pre_tag,pre_row}];
    wire [6:0] pre_off = work_off[pre_row];
    wire [67:0] pre_pad = {pre_pattern[63:0],4'b0};
    // A window consists of two adjacent nibbles. First choose a
    // 5-nibble block (including the next group's first nibble), then
    // select an adjacent pair. The final padded nibble is zero.
    // This factors the overlapping 16 windows into 4 groups.
    // v65: late fresh bypass; raw selectors never depend on pre_fresh.
    wire [3:0] coarse_sel = work_coarse[pre_row];
    wire [3:0] fine_sel = work_fine[pre_row];
    wire [19:0] block_data;
    for(col_i=0;col_i<20;col_i=col_i+1) begin: coarse_bit
        wire [3:0] terms;
        for(group_i=0;group_i<4;group_i=group_i+1) begin: coarse_group
            assign terms[group_i] = coarse_sel[group_i] &
                     pre_pad[48-16*group_i+col_i];
        end
        assign block_data[col_i] = |terms;
    end
    // Capture raw coarse block, fine mask and initial byte in parallel.
    // Neither fresh nor bypass is on the coarse data path. Metadata
    // selected_fresh is captured on the same edge as these fields.
    reg [19:0] block_q;
    reg [3:0] fine_q;
    reg [7:0] initial_window_q;
    wire [7:0] fine_window;
    for(bit_i=0;bit_i<8;bit_i=bit_i+1) begin: fine_bit
        wire [3:0] terms;
        for(nib_i=0;nib_i<4;nib_i=nib_i+1) begin: fine_nibble
            assign terms[nib_i] = fine_q[nib_i] &
                       block_q[12-4*nib_i+bit_i];
        end
        assign fine_window[bit_i] = |terms;
    end
    wire [7:0] window = selected_fresh ? initial_window_q : fine_window;
    reg [9:0] x;
    reg [6:0] off;
    reg [3:0] meta;
    always @(posedge clk) begin
       block_q <= block_data;
       fine_q <= fine_sel;
       initial_window_q <= pre_bypass ? payload[63:56] : pre_pattern[63:56];
       x <= pre_bypass ? payload[73:64] :
            pre_fresh ? pre_pattern[73:64] : work_x[pre_row];
       off <= (pre_bypass || pre_fresh) ? 7'd0 : pre_off;
       meta <= pre_bypass ? payload[77:74] : pre_pattern[77:74];
    end
    wire [1:0] pri = meta[1:0];
    wire [1:0] sc = meta[3:2];
    wire cur_lane = (group==0) && (b<2);
    wire advance = step && selected_valid && (!mode_now || cur_lane);
    wire area = mode_now ? (x[9:5]==0) : (x[9:4]==0);
    reg [3:0] nibble;
    always @* begin
        case(off[1:0])
            2'd0: nibble = window[7:4];
            2'd1: nibble = window[6:3];
            2'd2: nibble = window[5:2];
            2'd3: nibble = window[4:1];
            default: nibble = 4'bx;
        endcase
    end
    wire [3:0] top = off[6] ? 4'd0 : nibble;
    assign hits[b] = advance && area &&
                 (mode_now ? (top[3] && ({sc,pri[1]}!=0)) : ((top!=0) && !pri[0]));
    assign colors[b] = mode_now ? {((sc==0)&&pri[1]),1'b0,pri[0],csp_now,sc}
                                : {1'b0,pri,sc,top};
    wire [6:0] inc_off = off + (mode_now ? 7'd1 : 7'd4);
    wire [6:0] next_off = (advance && area && !off[6]) ? inc_off : off;
    // A fresh slot must initialize its dynamic state even if invalid or
    // not advanced in cursor mode. A later load always wins freshness.
    assign clear_fresh[b] = step && selected_fresh &&
                            (!busy || !dirty[slot_id]);
    always @(posedge clk) begin
       if(reset_n && incoming) patterns[{~tag[lane],lane[3:2]}] <= payload;
       if(reset_n && step && (advance || selected_fresh)) begin
           work_x[group] <= advance ? x - 10'd1 : x;
           work_off[group] <= next_off;
           work_coarse[group] <= 4'b0001 << next_off[5:4];
           work_fine[group] <= 4'b0001 << next_off[3:2];
       end
    end
    // A second write while a not-yet-read old version is live would
    // overwrite the snapshot. This is outside the producer contract.
    assign alias_hazard[b] = incoming && busy && lane[3:2]>group &&
                             (~tag[lane] == tag_snap[lane]);
 end endgenerate
 // Capture raw lane candidates before priority. Group N is computed
 // while group N-1 is reduced. At done, groups 0..2 are accumulated,
 // and group 3 is in candidate registers; the final comb result is
 // valid for consumption by the following rising edge (next dot).
 reg [3:0] cand_hit;
 reg [35:0] cand_color;
 reg [8:0] acc_color;
 wire group_hit = |cand_hit;
 wire [3:0] winner = {cand_hit[3] & !(|cand_hit[2:0]),
                      cand_hit[2] & !(|cand_hit[1:0]),
                      cand_hit[1] & !cand_hit[0], cand_hit[0]};
 wire [8:0] group_color = ({9{winner[0]}} & cand_color[8:0]) |
                           ({9{winner[1]}} & cand_color[17:9]) |
                           ({9{winner[2]}} & cand_color[26:18]) |
                           ({9{winner[3]}} & cand_color[35:27]);
 assign pixel = acc_hit ? acc_color : group_hit ? group_color : {mode,2'b01,6'b0};
 always @(posedge clk or negedge reset_n) begin
    if(!reset_n) begin
       busy<=0; group<=0; mode<=0; csp_latched<=0; mask<=0; mask_snap<=0; tag<=0; tag_snap<=0; fresh<=0; fresh_snap<=0; dirty<=0;
       done<=0; acc_hit<=0; acc_color<=0; conflict<=0;
       cand_hit<=0; cand_color<=0;
    end else begin
       done<=0;
       if((busy && start) || (|alias_hazard)) conflict<=1;
       if(clear_fresh[0]) fresh[{index,2'd0}]<=0;
       if(clear_fresh[1]) fresh[{index,2'd1}]<=0;
       if(clear_fresh[2]) fresh[{index,2'd2}]<=0;
       if(clear_fresh[3]) fresh[{index,2'd3}]<=0;
       if(load) begin mask[lane]<=valid; tag[lane]<=~tag[lane]; fresh[lane]<=1; end
       if(launch) begin
          mask_snap<=mask; tag_snap<=tag; fresh_snap<=fresh; dirty<=0;
          if(load) dirty[lane]<=1;
       end else if(busy && load) dirty[lane]<=1;
       if(step) begin
          cand_hit<=hits;
          cand_color<={colors[3],colors[2],colors[1],colors[0]};
       end
       if(launch) begin
          busy<=1; group<=1; mode<=cursor; csp_latched<=csp;
          acc_hit<=0; acc_color<=0;
       end else if(busy) begin
          if(!acc_hit && group_hit) begin acc_hit<=1; acc_color<=group_color; end
          if(group==3) begin busy<=0; done<=1; group<=0; end
          else group<=group+1'b1;
       end
    end
 end
endmodule
