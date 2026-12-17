`timescale 1ns/1ps
// v80: lockstep equivalence of geo3d_engine (v80, pipelined heap compare and
// registered D_EDGE decision) against geo3d_engine_v78ref (unchanged v78).
// Both engines get the same Z80 strobes and the same VDP CE every clock; every
// output, the state register and every heap RAM write must match every clock.
// Random scenes: rotations, off-screen and near-plane vertices, axis-aligned
// quads (horizontal edges, rows through vertices), duplicated faces (depth
// ties), up to 160 faces (deep heap), wireframe / faces / textured runs.
module geo_engine_lockstep_tb;
parameter integer SCENES = 120;
parameter integer SEED   = 80;

reg clk = 0; always #5 clk = ~clk;
reg rst = 1;
reg sel = 0, wr_stb = 0, rd_stb = 0;
reg [7:0] din = 0;
reg cmd_ce = 0;

wire [7:0] dout_r, dout_d, cd_r, cd_d, pk_r, pk_d, ps_r, ps_d;
wire [5:0] cn_r, cn_d;
wire cw_r, cw_d, rb_r, rb_d;

geo3d_engine_v78ref #(.AW(10)) ref_e(.clk(clk),.rst(rst),.sel(sel),.wr_stb(wr_stb),.rd_stb(rd_stb),
  .din(din),.dout(dout_r),.cmd_wr(cw_r),.cmd_num(cn_r),.cmd_data(cd_r),.cmd_ce(cmd_ce),
  .run_busy(rb_r),.peek_data(pk_r),.peek_status(ps_r));
geo3d_engine #(.AW(10)) dut(.clk(clk),.rst(rst),.sel(sel),.wr_stb(wr_stb),.rd_stb(rd_stb),
  .din(din),.dout(dout_d),.cmd_wr(cw_d),.cmd_num(cn_d),.cmd_data(cd_d),.cmd_ce(cmd_ce),
  .run_busy(rb_d),.peek_data(pk_d),.peek_status(ps_d));

// ---------------------------------------------------------------- checker
longint cycles = 0, cmds = 0, lines = 0, lrmms = 0;
longint c_edge_hz_hit = 0, c_edge_hz_miss = 0, c_edge_in = 0, c_edge_out = 0;
longint c_up_move = 0, c_up_stop = 0, c_dn_move = 0, c_dn_stop = 0, c_dn_second = 0;
integer max_heap = 0;
always @(posedge clk) begin
  #1;
  cycles = cycles + 1;
  if (!rst) begin
    if ({dout_r,cw_r,cn_r,cd_r,rb_r,pk_r,ps_r} !== {dout_d,cw_d,cn_d,cd_d,rb_d,pk_d,ps_d})
      $fatal(1, "LOCKSTEP OUTPUT DIFF cycle=%0d st=%0d ref{%h %b %0d %h %b %h %h} dut{%h %b %0d %h %b %h %h}",
        cycles, ref_e.st, dout_r,cw_r,cn_r,cd_r,rb_r,pk_r,ps_r, dout_d,cw_d,cn_d,cd_d,rb_d,pk_d,ps_d);
    if (ref_e.st !== dut.st)
      $fatal(1, "LOCKSTEP STATE DIFF cycle=%0d ref=%0d dut=%0d", cycles, ref_e.st, dut.st);
    if ({ref_e.swe, ref_e.swe ? {ref_e.swa, ref_e.swd} : 41'd0} !== {dut.swe, dut.swe ? {dut.swa, dut.swd} : 41'd0})
      $fatal(1, "LOCKSTEP HEAP WRITE DIFF cycle=%0d st=%0d", cycles, ref_e.st);
    if ({ref_e.hole, ref_e.hn, ref_e.xl, ref_e.xr} !== {dut.hole, dut.hn, dut.xl, dut.xr})
      $fatal(1, "LOCKSTEP INTERNAL DIFF cycle=%0d st=%0d", cycles, ref_e.st);
  end
end
// coverage (sampled on the reference, whose decisions the DUT must match)
always @(posedge clk) if (!rst) begin
  if (cw_r && cn_r == 6'd46) begin
    cmds = cmds + 1;
    if (cd_r[7:4] == 4'd7) lines = lines + 1;
    if (cd_r[7:4] == 4'd3) lrmms = lrmms + 1;
  end
  if (ref_e.st == ref_e.D_EDGE) begin
    if (ref_e.eya == ref_e.eyb) begin
      if (ref_e.ycur == ref_e.eya) c_edge_hz_hit++; else c_edge_hz_miss++;
    end else if (ref_e.ycur >= ref_e.ylo && ref_e.ycur <= ref_e.yhi) c_edge_in++;
    else c_edge_out++;
  end
  if (dut.st == dut.H_UP2) begin if (dut.hup_before) c_up_move++; else c_up_stop++; end
  if (dut.st == dut.H_DN3) begin
    if (dut.hmove) c_dn_move++; else c_dn_stop++;
    if (dut.hsecond) c_dn_second++;
  end
  if (ref_e.hn > max_heap) max_heap = ref_e.hn;
end

// ------------------------------------------------------------ VDP CE model
integer ce_left = 0;
always @(posedge clk) begin
  if (rst) begin cmd_ce <= 0; ce_left = 0; end
  else if (cw_r && cn_r == 6'd46) begin
    ce_left = $urandom % 4 == 0 ? 0 : 1 + ($urandom % 120);
    cmd_ce <= (ce_left != 0);
  end else if (ce_left > 0) begin
    ce_left = ce_left - 1;
    cmd_ce <= (ce_left != 0);
  end
end

// ---------------------------------------------------------------- Z80 side
task automatic strobe(input s, input [7:0] d);
  begin
    @(negedge clk); sel = s; din = d; wr_stb = 1;
    @(negedge clk); wr_stb = 0;
    repeat ($urandom % 3) @(negedge clk);
  end
endtask
task automatic greg(input [7:0] idx, input [7:0] d); begin strobe(0, idx); strobe(1, d); end endtask
task automatic gword(input [7:0] idx, input integer v); begin greg(idx, v[7:0]); greg(idx + 8'd1, v[15:8]); end endtask
task automatic sword(input integer v); begin strobe(1, v[7:0]); strobe(1, v[15:8]); end endtask
task automatic status_poll;
  begin @(negedge clk); sel = 0; rd_stb = 1; @(negedge clk); rd_stb = 0; end
endtask

integer vx[0:255], vy_[0:255], vz[0:255];
integer nv, nf, ne;
real PI = 3.14159265358979;

task automatic load_matrix(input real ax, input real ay, input real az, input integer tz, input integer f,
                           input integer w, input integer h);
  real ca, sa, cb, sb, cc, sc;
  real m[0:8];
  begin
    ca = $cos(ax); sa = $sin(ax); cb = $cos(ay); sb = $sin(ay); cc = $cos(az); sc = $sin(az);
    m[0] = cb*cc;            m[1] = -cb*sc;           m[2] = sb;
    m[3] = sa*sb*cc + ca*sc; m[4] = -sa*sb*sc + ca*cc; m[5] = -sa*cb;
    m[6] = -ca*sb*cc + sa*sc; m[7] = ca*sb*sc + sa*cc; m[8] = ca*cb;
    for (int k = 0; k < 9; k++) gword(8'(k*2), $rtoi(m[k] * 16384.0));
    gword(8'h12, ($urandom % 41) - 20); gword(8'h14, ($urandom % 41) - 20); gword(8'h16, tz);
    gword(8'h18, f); gword(8'h1a, w/2 + ($urandom % 21) - 10); gword(8'h1c, h/2 + ($urandom % 21) - 10);
    gword(8'h1e, 16); gword(8'h20, w); gword(8'h22, h);
  end
endtask

task automatic scene(input integer kind, input integer flags);
  integer base_tex, k, a, b, c, d;
  integer nx, ny, nz;
  begin
    // vertices
    nv = (kind == 0) ? 8 : 8 + ($urandom % 120);
    for (k = 0; k < nv; k++) begin
      if (kind == 0) begin                       // axis-aligned cube
        vx[k] = (k & 1) ? 40 : -40; vy_[k] = (k & 2) ? 40 : -40; vz[k] = (k & 4) ? 40 : -40;
      end else if (kind == 1) begin              // grid on a few y levels: horizontal edges
        vx[k] = (($urandom % 9) - 4) * 20; vy_[k] = (($urandom % 5) - 2) * 25; vz[k] = (($urandom % 5) - 2) * 20;
      end else begin                             // free, some off-screen / near plane
        vx[k] = ($urandom % 401) - 200; vy_[k] = ($urandom % 401) - 200; vz[k] = ($urandom % 401) - 200;
      end
    end
    greg(8'h40, 0); greg(8'h68, 0); gword(8'h54, 0); greg(8'h42, nv[7:0]); greg(8'h6a, 0);
    strobe(0, 8'h50);
    for (k = 0; k < nv; k++) begin sword(vx[k]); sword(vy_[k]); sword(vz[k]); end
    // edges
    ne = 1 + ($urandom % 60);
    greg(8'h41, 0); greg(8'h69, 0); gword(8'h66, 0); greg(8'h43, ne[7:0]); greg(8'h6b, 0);
    strobe(0, 8'h51);
    for (k = 0; k < ne; k++) begin strobe(1, 8'($urandom % nv)); strobe(1, 8'($urandom % nv)); end
    // faces (some duplicated: equal depth keys, ties by face number)
    nf = (kind == 0) ? 6 : 1 + ($urandom % 160);
    greg(8'h58, 0); greg(8'h6c, 0); gword(8'h56, 0); greg(8'h59, nf[7:0]); greg(8'h6d, 0);
    strobe(0, 8'h52);
    for (k = 0; k < nf; k++) begin
      if (kind == 0) begin
        case (k)
          0: begin a=0; b=1; c=3; d=2; end 1: begin a=4; b=6; c=7; d=5; end
          2: begin a=0; b=2; c=6; d=4; end 3: begin a=1; b=5; c=7; d=3; end
          4: begin a=0; b=4; c=5; d=1; end default: begin a=2; b=3; c=7; d=6; end
        endcase
      end else if (k > 0 && $urandom % 5 == 0) begin
        a = vx[0] & 0; // duplicate previous face indices below
      end
      if (kind != 0 && !(k > 0 && a == 0 && $urandom % 2 == 0)) begin
        a = $urandom % nv; b = $urandom % nv; c = $urandom % nv;
        d = ($urandom % 3 == 0) ? c : $urandom % nv;        // triangles repeat a vertex
      end
      strobe(1, a[7:0]); strobe(1, b[7:0]); strobe(1, c[7:0]); strobe(1, d[7:0]);
      nx = ($urandom % 32769) - 16384; ny = ($urandom % 32769) - 16384; nz = ($urandom % 32769) - 16384;
      sword(nx); sword(ny); sword(nz);
      strobe(1, 8'(($urandom % 2 ? 8'h80 : 8'h00) | ($urandom % 64)));
    end
    // texture coordinates
    greg(8'h65, 0); greg(8'h6e, 0);
    strobe(0, 8'h53);
    for (k = 0; k < nf * 8; k++) strobe(1, 8'($urandom % 32));
    gword(8'h60, $urandom % 200); gword(8'h62, 256 + ($urandom % 256)); greg(8'h64, 8'($urandom % 40));
    gword(8'h5a, ($urandom % 32769) - 16384); gword(8'h5c, ($urandom % 32769) - 16384); gword(8'h5e, ($urandom % 32769) - 16384);
    greg(8'h44, 8'($urandom)); greg(8'h45, 8'($urandom % 16)); gword(8'h46, $urandom % 1024);
  end
endtask

task automatic run(input [7:0] flags);
  integer t;
  begin
    greg(8'h48, flags);
    t = 0;
    repeat (4) @(negedge clk);
    while (rb_r && t < 4000000) begin @(negedge clk); t++; if (t % 997 == 0) status_poll(); end
    if (rb_r) $fatal(1, "RUN timeout flags=%h", flags);
    repeat (50) @(negedge clk);
  end
endtask

integer s, kind, w, h;
initial begin
  void'($urandom(SEED));
  repeat (5) @(negedge clk); rst = 0; repeat (5) @(negedge clk);
  for (s = 0; s < SCENES; s++) begin
    kind = s % 3;
    w = (s % 5 == 4) ? 128 + ($urandom % 129) : 256;
    h = (s % 5 == 4) ? 100 + ($urandom % 113) : 212;
    load_matrix((kind == 0 && s % 2 == 0) ? 0.0 : ($urandom % 6283) / 1000.0,
                (kind == 0 && s % 2 == 0) ? 0.0 : ($urandom % 6283) / 1000.0,
                ($urandom % 6283) / 1000.0 * ((kind == 0 && s % 2 == 0) ? 0.0 : 1.0),
                (s % 7 == 6) ? 60 + ($urandom % 100) : 180 + ($urandom % 400),
                64 + ($urandom % 200), w, h);
    scene(kind, 0);
    run(8'h01);            // wireframe
    run(8'h03);            // filled faces
    run(8'h07);            // textured faces allowed
  end
  $display("COVER cycles=%0d cmds=%0d line=%0d lrmm=%0d edge_hz_hit=%0d edge_hz_miss=%0d edge_in=%0d edge_out=%0d",
           cycles, cmds, lines, lrmms, c_edge_hz_hit, c_edge_hz_miss, c_edge_in, c_edge_out);
  $display("COVER heap: up_move=%0d up_stop=%0d dn_move=%0d dn_stop=%0d dn_second=%0d max_heap=%0d",
           c_up_move, c_up_stop, c_dn_move, c_dn_stop, c_dn_second, max_heap);
  if (cmds > 0 && c_edge_hz_hit > 0 && c_edge_in > 0 && c_up_move > 0 && c_dn_move > 0 && c_dn_second > 0 && lrmms > 0)
    $display("PASS GEO_ENGINE_LOCKSTEP scenes=%0d runs=%0d cycles=%0d cmds=%0d", SCENES, SCENES*3, cycles, cmds);
  else $display("FAIL GEO_ENGINE_LOCKSTEP coverage");
  $finish;
end
endmodule
