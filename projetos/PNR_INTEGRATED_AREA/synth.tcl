open_project budget.gprj
set_option -top_module tangnano20k_vdp_cartridge
set_option -verilog_std sysv2017
set_option -place_option 1
set_option -route_option 1
if {[catch {set_option -opt_goal area} why]} {puts "AVISO opt_goal: $why"}
if {[catch {set_option -convert_sdp32_36_to_sdp16_18 0} why]} {puts "AVISO convert_sdp: $why"}
set_option -replicate_resources 1
run all
