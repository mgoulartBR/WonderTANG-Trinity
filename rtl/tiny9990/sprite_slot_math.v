// Trinity v0.7 experimental slot datapath. No physical MSX interface.
// Slot format: [77:76] SC, [75:74] PRI, [73:64] X, [63:0] pattern.
// Coordinates and clipping are supplied by the original fetch front end.
module sprite_slot_math(
    input wire [77:0] slot,
    input wire valid, cursor, cursor_lane,
    input wire [3:0] csp,
    output wire [77:0] next_slot,
    output wire hit,
    output wire [8:0] color
);
    wire [9:0] x = slot[73:64];
    wire [1:0] pri = slot[75:74];
    wire [1:0] sc = slot[77:76];
    wire [63:0] pat = slot[63:0];
    wire area = cursor ? (x[9:5] == 0) : (x[9:4] == 0);
    wire active = valid && (!cursor || cursor_lane);
    wire [9:0] nx = x - 10'd1;
    wire [63:0] shifted = cursor ? {pat[62:0],1'b0} : {pat[59:0],4'b0};
    assign next_slot = active ? {sc,pri,nx,area ? shifted : pat} : slot;
    assign hit = active && area && (cursor ? (pat[63] && ({sc,pri[1]} != 0)) : ((pat[63:60] != 0) && !pri[0]));
    assign color = cursor ? {((sc==0) && pri[1]),1'b0,pri[0],csp,sc} : {1'b0,pri,sc,pat[63:60]};
endmodule
