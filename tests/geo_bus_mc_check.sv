`timescale 1ns/1ps
// v81: checks the fact behind the SDC multicycle on the geo3d request bundle.
// Every time req_half captures a new toggle (falling edge), the bundle
// {a_sel, a_wr, a_data} must not have changed at the preceding rising edge,
// and it must not change while a request is pending (busy_f).
// Runs beside geo_bridge_tb (second root, hierarchical references).
module geo_bus_mc_check;
reg [9:0] prev = 0, cur = 0;
reg changed_last = 0;
integer captures = 0, bad = 0, busy_changes = 0;
reg busy_prev = 0;
always @(posedge geo_bridge_tb.clk) begin
  #0.1;
  cur = {geo_bridge_tb.dut.a_sel, geo_bridge_tb.dut.a_wr, geo_bridge_tb.dut.a_data};
  changed_last = (cur !== prev);
  if (changed_last && busy_prev && geo_bridge_tb.dut.busy_f) busy_changes = busy_changes + 1;
  busy_prev = geo_bridge_tb.dut.busy_f;
  prev = cur;
end
always @(negedge geo_bridge_tb.clk) begin
  if (geo_bridge_tb.reset_n && geo_bridge_tb.dut.reset_half_n &&
      geo_bridge_tb.dut.req_t !== geo_bridge_tb.dut.req_half) begin
    captures = captures + 1;
    if (changed_last) bad = bad + 1;
  end
end
final begin
  if (captures > 0 && bad == 0 && busy_changes == 0)
    $display("PASS GEO_BUS_MULTICYCLE captures=%0d", captures);
  else
    $display("FAIL GEO_BUS_MULTICYCLE captures=%0d same_cycle=%0d busy_changes=%0d", captures, bad, busy_changes);
end
endmodule
