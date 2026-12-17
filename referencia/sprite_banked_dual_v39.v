// Four engines, four successive groups. 16 independent state slots.
// Independent copy store + work store; idle flush; one dot per four clocks.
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
 reg [15:0] mask, mask_snap, owner, owner_snap, dirty;
 reg acc_hit;
 assign ready = !busy;
 wire launch = start && !busy;
 wire [15:0] present = launch ? mask : mask_snap;
 wire [15:0] source = launch ? owner : owner_snap;
 wire [15:0] changed = launch ? 16'b0 : dirty;
 wire step = busy || launch;
 wire [1:0] index = launch ? 2'd0 : group;
 wire mode_now = busy ? mode : cursor;
 wire [3:0] csp_now = busy ? csp_latched : csp;
 wire [3:0] hits;
 wire [8:0] colors [0:3];
 wire [3:0] clear_owner;
 wire [3:0] alias_hazard;
 genvar b;
 generate for(b=0;b<4;b=b+1) begin: bank
    // Copy store has its own write port, never competes with work update.
    // Split write enables by fields. A held field need not traverse
    // a feedback mux or be rewritten when the slot advances.
    reg [3:0] work_meta [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [9:0] work_x [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [63:0] work_pat [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [77:0] copy_mem [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    localparam [1:0] B = b;
    wire [3:0] slot_id = {index,B};
    wire incoming = load && lane[1:0]==B;
    wire use_copy = step ? source[slot_id] : owner[slot_id];
    wire [77:0] data = use_copy ? copy_mem[index] : {work_meta[index], work_x[index], work_pat[index]};
    wire en = step && present[slot_id];
    wire cur_lane = (index==0) && (b<2);
    sprite_slot_math m(.slot(data), .valid(en), .cursor(mode_now),
        .cursor_lane(cur_lane), .csp(csp_now), .next_slot(),
        .hit(hits[b]), .color(colors[b]));
    wire advance = en && (!mode_now || cur_lane);
    // Owner can be released only if the copy belongs to this dot or
    // when idle. A load at/after launch must remain the future owner.
    assign clear_owner[b] = use_copy && (!step || !changed[slot_id]);
    wire wr_work = advance || clear_owner[b];
    wire save_copy = use_copy && wr_work;
    wire in_area = mode_now ? (data[73:69] == 0) : (data[73:68] == 0);
    wire shift_pat = advance && in_area;
    // If writing the existing work slot, a write implies an actual
    // advance/shift. Only an unconsumed copy needs the unchanged value.
    wire [9:0] x_write = (save_copy && !advance) ?
                           data[73:64] : data[73:64] - 10'd1;
    wire [63:0] pat_shifted = mode_now ?
                           {data[62:0],1'b0} : {data[59:0],4'b0};
    wire [63:0] pat_write = (save_copy && !shift_pat) ?
                           data[63:0] : pat_shifted;
    always @(posedge clk) begin
       if(reset_n && incoming) copy_mem[lane[3:2]] <= payload;
       if(reset_n && save_copy) work_meta[index] <= data[77:74];
       if(reset_n && (advance || save_copy)) work_x[index] <= x_write;
       if(reset_n && (shift_pat || save_copy)) work_pat[index] <= pat_write;
    end
    // Detect violation of the snapshot invariant (a second load to an
    // old copy before its group has been sampled). Same group on this
    // edge is legal: the pre-edge read is used.
    assign alias_hazard[b] = incoming && step && source[lane] &&
                       !changed[lane] && lane[3:2] > index;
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
       busy<=0; group<=0; mode<=0; csp_latched<=0; mask<=0; mask_snap<=0; owner<=0; owner_snap<=0; dirty<=0;
       done<=0; acc_hit<=0; acc_color<=0; conflict<=0;
       cand_hit<=0; cand_color<=0;
    end else begin
       done<=0;
       if((busy && start) || (|alias_hazard)) conflict<=1;
       // Always service a row, including during idle. Copy to same slot
       // on this edge wins over clearing ownership.
       if(clear_owner[0]) owner[{index,2'd0}]<=0;
       if(clear_owner[1]) owner[{index,2'd1}]<=0;
       if(clear_owner[2]) owner[{index,2'd2}]<=0;
       if(clear_owner[3]) owner[{index,2'd3}]<=0;
       if(load) begin mask[lane]<=valid; owner[lane]<=1; end
       if(launch) begin
          mask_snap<=mask; owner_snap<=owner; dirty<=0;
          if(load) dirty[lane]<=1;
       end else if(busy && load) dirty[lane]<=1;
       if(!step) group<=group+1'b1;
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
