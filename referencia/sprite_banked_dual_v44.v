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
    // Store the original pattern, not a shifted copy of it. Only the
    // 10-bit coordinate and 7-bit consumed-bit count change per dot.
    // A new load resets the offset implicitly in the separate copy store.
    reg [67:0] work_static [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [9:0] work_x [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [6:0] work_off [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    reg [77:0] copy_mem [0:3] /* synthesis syn_ramstyle="distributed_ram" */;
    localparam [1:0] B = b;
    wire [3:0] slot_id = {index,B};
    wire incoming = load && lane[1:0]==B;
    wire use_copy = step ? source[slot_id] : owner[slot_id];
    wire [77:0] copied = copy_mem[index];
    wire [67:0] stored = work_static[index];
    wire [9:0] x = use_copy ? copied[73:64] : work_x[index];
    wire [6:0] stored_off = work_off[index];
    wire [6:0] off = use_copy ? 7'd0 : stored_off;
    wire [3:0] meta = use_copy ? copied[77:74] : stored[67:64];
    wire [1:0] pri = meta[1:0];
    wire [1:0] sc = meta[3:2];
    wire en = step && present[slot_id];
    wire cur_lane = (index==0) && (b<2);
    wire advance = en && (!mode_now || cur_lane);
    wire area = mode_now ? (x[9:5]==0) : (x[9:4]==0);
    // Select a pair of adjacent nibbles, then the 4-bit window.
    // The extra zero nibble implements a logical left shift at the end.
    wire [67:0] pad = {stored[63:0],4'b0};
    wire [5:0] window_index = {~stored_off[5:2],2'b00};
    wire [7:0] window = pad[window_index +: 8];
    reg [3:0] nibble;
    always @* begin
        case(stored_off[1:0])
            2'd0: nibble = window[7:4];
            2'd1: nibble = window[6:3];
            2'd2: nibble = window[5:2];
            2'd3: nibble = window[4:1];
            default: nibble = 4'bx;
        endcase
    end
    wire [3:0] top = use_copy ? copied[63:60] : stored_off[6] ? 4'd0 : nibble;
    assign hits[b] = advance && area &&
                 (mode_now ? (top[3] && ({sc,pri[1]}!=0)) : ((top!=0) && !pri[0]));
    assign colors[b] = mode_now ? {((sc==0)&&pri[1]),1'b0,pri[0],csp_now,sc}
                                : {1'b0,pri,sc,top};
    // Offsets 64..67 are equivalent (the full pattern is exhausted).
    // Saturate by never incrementing once bit 6 is set; wrapping X
    // after 1024 dots therefore cannot restore exhausted patterns.
    wire [6:0] inc_off = off + (mode_now ? 7'd1 : 7'd4);
    wire [6:0] next_off = (advance && area && !off[6]) ? inc_off : off;
    assign clear_owner[b] = use_copy && (!step || !changed[slot_id]);
    wire wr_work = advance || clear_owner[b];
    always @(posedge clk) begin
       if(reset_n && incoming) copy_mem[lane[3:2]] <= payload;
       if(reset_n && wr_work) begin
           work_x[index] <= advance ? x - 10'd1 : x;
           work_off[index] <= next_off;
           if(use_copy) work_static[index] <= {copied[77:74],copied[63:0]};
       end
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
