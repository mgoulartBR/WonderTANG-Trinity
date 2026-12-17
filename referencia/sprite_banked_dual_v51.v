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
 genvar b;
 generate for(b=0;b<4;b=b+1) begin: bank
    // One write port for loads, one asynchronous lookahead read port.
    // Its output is captured a cycle before rendering.
    reg [77:0] patterns [0:7] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [9:0] work_x [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [6:0] work_off [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    localparam [1:0] B = b;
    wire [3:0] slot_id = {group,B};
    wire incoming = load && lane[1:0]==B;
    // Read controls are prepared at the preceding edge. Group 0 follows
    // live loads while idle; other rows use the launch-time snapshot.
    // This removes launch, busy and variable mask selection from RAM ADDR.
    reg selected_tag, selected_fresh, selected_valid;
    wire [1:0] next_group = group + 2'd1;
    wire [3:0] next_slot = {next_group,B};
    always @(posedge clk or negedge reset_n) begin
       if(!reset_n) begin
           selected_tag<=0; selected_fresh<=0; selected_valid<=0;
       end else if(launch) begin
           selected_tag<=tag[{2'd1,B}];
           selected_fresh<=fresh[{2'd1,B}];
           selected_valid<=mask[{2'd1,B}];
       end else if(busy && group!=2'd3) begin
           selected_tag<=tag_snap[next_slot];
           selected_fresh<=fresh_snap[next_slot];
           selected_valid<=mask_snap[next_slot];
       end else begin
           if(incoming && lane[3:2]==0) begin
               selected_tag<=~tag[{2'd0,B}];
               selected_fresh<=1;
               selected_valid<=valid;
           end else begin
               selected_tag<=tag[{2'd0,B}];
               selected_fresh<=fresh[{2'd0,B}];
               selected_valid<=mask[{2'd0,B}];
           end
       end
    end
    // Prefetch the exact next row/version in parallel with its metadata.
    // A row-zero load in idle (or the last group) forwards its new payload,
    // rather than relying on distributed RAM read-during-write semantics.
    // On a step, the next row differs from the row whose work state is
    // updated. In idle there is no work-state write.
    // Speculatively read the next group even during idle. START/DCLK_EN
    // controls only the final register update, not RAM addresses or the
    // variable window selector. The current row-zero cache can hold
    // indefinitely because no work-state write occurs in idle.
    wire [1:0] pre_row = next_group;
    wire pre_snapshot = busy && group!=2'd3;
    wire pre_tag = pre_snapshot ? tag_snap[next_slot] : tag[next_slot];
    wire pre_fresh = pre_snapshot ? fresh_snap[next_slot] : fresh[next_slot];
    // Row-zero writes win when idle without a launch, or on final group.
    wire pre_bypass = incoming && lane[3:2]==0 && (!step || group==2'd3);
    // Keep only the upcoming 8-bit pattern window, not the full pattern.
    wire [77:0] pre_pattern = patterns[{pre_tag,pre_row}];
    wire [6:0] pre_off = work_off[pre_row];
    wire [67:0] pre_pad = {pre_pattern[63:0],4'b0};
    wire [5:0] pre_index = {~pre_off[5:2],2'b00};
    wire [7:0] pre_window = pre_pad[pre_index +: 8];
    reg [7:0] window;
    reg [9:0] x;
    reg [6:0] off;
    reg [3:0] meta;
    always @(posedge clk) if(step || pre_bypass) begin
       window <= pre_bypass ? payload[63:56] :
                 pre_fresh ? pre_pattern[63:56] : pre_window;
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
