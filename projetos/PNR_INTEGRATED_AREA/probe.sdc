# Timing constraints for the candidate WonderTANG clock tree.
create_clock -name clk27m -period 37.037037 [get_ports {clk27m}]
create_generated_clock -name clk85m -source [get_ports {clk27m}] -master_clock clk27m -multiply_by 19 -divide_by 6 [get_nets {clk85m}]
create_generated_clock -name clk85m_p -source [get_ports {clk27m}] -master_clock clk27m -multiply_by 19 -divide_by 6 -phase 180 [get_pins {u_pll_base/CLKOUTP}]
create_generated_clock -name clk42g -source [get_nets {clk85m}] -master_clock clk85m -divide_by 2 [get_nets {clk42g}]
create_generated_clock -name dvi_serial_clk -source [get_nets {clk85m}] -master_clock clk85m -multiply_by 5 -divide_by 2 [get_nets {dvi_serial_clk}]
create_generated_clock -name dvi_reset_clk -source [get_nets {clk85m}] -master_clock clk85m -multiply_by 5 -divide_by 2 -phase 0 [get_nets {dvi_reset_clk}]
create_generated_clock -name dvi_rgb_clk -source [get_nets {dvi_serial_clk}] -master_clock dvi_serial_clk -divide_by 5 [get_nets {dvi_rgb_clk}]
set_clock_uncertainty 0.5 -from [get_clocks {clk85m}] -to [get_clocks {clk42g}]
set_clock_uncertainty 0.5 -from [get_clocks {clk42g}] -to [get_clocks {clk85m}]
# Clocks remain related; do not hide crossing timing failures with false paths.

# v81: the ONLY timing exception in the project, and it is a multicycle,
# not a false path. geo3d_bus loads {a_sel, a_wr, a_data} and toggles req_t
# one clk85m cycle later (req_go); the bundle then stays stable until the
# engine acknowledges (busy_f). req_half and the *_half payload are captured
# on the falling edge, so the payload is stable >= 1 full cycle before the
# falling edge at which req_half can first see the toggle. Setup gets one
# more cycle (R -> next-but-one F = 17.544 ns); hold returns to the normal
# edge. Fact checked in simulation by tests/geo_bus_mc_check.sv (V80 RTL
# fails it, V81 passes). req_t -> req_half itself stays single-cycle.
set_multicycle_path -setup 2 -from [get_regs {u_geo3d/a_data*}] -to [get_regs {u_geo3d/data_half*}]
set_multicycle_path -hold 1  -from [get_regs {u_geo3d/a_data*}] -to [get_regs {u_geo3d/data_half*}]
set_multicycle_path -setup 2 -from [get_regs {u_geo3d/a_sel*}]  -to [get_regs {u_geo3d/sel_half*}]
set_multicycle_path -hold 1  -from [get_regs {u_geo3d/a_sel*}]  -to [get_regs {u_geo3d/sel_half*}]
set_multicycle_path -setup 2 -from [get_regs {u_geo3d/a_wr*}]   -to [get_regs {u_geo3d/wr_half*}]
set_multicycle_path -hold 1  -from [get_regs {u_geo3d/a_wr*}]   -to [get_regs {u_geo3d/wr_half*}]
# report them explicitly so the new relation can be checked in budget.tr
report_timing -setup -from [get_regs {u_geo3d/a_data*}] -to [get_regs {u_geo3d/data_half*}] -max_paths 8
report_timing -hold  -from [get_regs {u_geo3d/a_data*}] -to [get_regs {u_geo3d/data_half*}] -max_paths 8

# Detailed timing tables; check every pair (including cross-clock paths).
report_timing -setup -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk27m}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {clk27m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -recovery -max_paths 50
report_timing -removal -max_paths 50

# v0.2: global path reports, including any automatically generated clocks.
report_timing -setup -max_paths 150
report_timing -hold -max_paths 150

# v0.4: report both SDRAM crossings explicitly. No paths excluded.
report_timing -setup -from_clock [get_clocks {clk85m_p}] -to_clock [get_clocks {clk85m}] -max_paths 100
report_timing -hold -from_clock [get_clocks {clk85m_p}] -to_clock [get_clocks {clk85m}] -max_paths 100
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk85m_p}] -max_paths 100
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {clk85m_p}] -max_paths 100

# v68 diagnostic only: report the full reset path window across both
# latch clock domains. No changes to timing constraints or exceptions.
# The previous global top 50 removal list was dominated by pixel logic.
report_timing -recovery -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 200
report_timing -removal -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 200
report_timing -recovery -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 150
report_timing -removal -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 150
report_timing -recovery -max_paths 200
report_timing -removal -max_paths 200

# v69 additional reset launch-clock reports; no exceptions.
report_timing -setup -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk85m}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {clk85m}] -max_paths 50
report_timing -setup -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {clk42g}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {clk42g}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_serial_clk}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_rgb_clk}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 50
report_timing -setup -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -hold -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_reset_clk}] -max_paths 50
report_timing -recovery -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 200
report_timing -removal -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_serial_clk}] -max_paths 200
report_timing -recovery -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 200
report_timing -removal -from_clock [get_clocks {dvi_reset_clk}] -to_clock [get_clocks {dvi_rgb_clk}] -max_paths 200
