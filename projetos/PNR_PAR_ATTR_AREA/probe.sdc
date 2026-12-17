# Timing constraints for the candidate WonderTANG clock tree.
create_clock -name clk27m -period 37.037037 [get_ports {clk27m}]
create_generated_clock -name clk85m -source [get_ports {clk27m}] -master_clock clk27m -multiply_by 19 -divide_by 6 [get_nets {clk85m}]
create_generated_clock -name clk85m_p -source [get_ports {clk27m}] -master_clock clk27m -multiply_by 19 -divide_by 6 -phase 180 [get_pins {u_pll_base/CLKOUTP}]
create_generated_clock -name clk42g -source [get_nets {clk85m}] -master_clock clk85m -divide_by 2 [get_nets {clk42g}]
create_generated_clock -name dvi_serial_clk -source [get_nets {clk85m}] -master_clock clk85m -multiply_by 5 -divide_by 2 [get_nets {dvi_serial_clk}]
create_generated_clock -name dvi_rgb_clk -source [get_nets {dvi_serial_clk}] -master_clock dvi_serial_clk -divide_by 5 [get_nets {dvi_rgb_clk}]
set_clock_uncertainty 0.5 -from [get_clocks {clk85m}] -to [get_clocks {clk42g}]
set_clock_uncertainty 0.5 -from [get_clocks {clk42g}] -to [get_clocks {clk85m}]
# Clocks remain related; do not hide crossing timing failures with false paths.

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
