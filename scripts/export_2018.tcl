# Validate and export an already completed implementation without rebuilding.
source [file join [file dirname [info script]] common_2018.tcl]
game2018::check_tool
game2018::ensure_project
if {[get_property STATUS [get_runs impl_1]] ne "write_bitstream Complete!"} { error "Run build_2018.tcl first. Implementation is incomplete or stale." }
open_run impl_1
set out [file join $game2018::root outputs validation]
file mkdir $out
report_timing_summary -file [file join $out timing_summary_2018.rpt]
report_drc -file [file join $out drc_2018.rpt]
report_utilization -file [file join $out utilization_2018.rpt]
report_route_status -file [file join $out route_status_2018.rpt]
report_methodology -file [file join $out methodology_2018.rpt]
set errors [get_drc_violations -quiet -filter {SEVERITY == Error}]
if {[llength $errors]} { error "Error-severity DRC violations remain" }
foreach kind {-setup -hold} {
    set paths [get_timing_paths $kind -max_paths 1 -nworst 1]
    if {![llength $paths]} { error "No timing paths found for $kind" }
    if {[get_property SLACK [lindex $paths 0]] < 0} { error "Timing failed for $kind" }
}
set bit [file join $game2018::root vivado2018 andigan_2018.runs impl_1 boolean_top.bit]
file copy -force $bit [file join $game2018::root outputs boolean_top_2018.bit]
close_project
puts "EXPORT_2018_PASS"
