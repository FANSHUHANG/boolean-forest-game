source [file join [file dirname [info script]] common_2018.tcl]
game2018::check_tool
game2018::ensure_project
set_param general.maxThreads 2
reset_run synth_1
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property STATUS [get_runs synth_1]] ne "synth_design Complete!"} { error "Synthesis failed" }
launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
if {[get_property STATUS [get_runs impl_1]] ne "write_bitstream Complete!"} { error "Implementation or bitstream generation failed" }
source [file join [file dirname [info script]] export_2018.tcl]
puts "BUILD_2018_PASS"
