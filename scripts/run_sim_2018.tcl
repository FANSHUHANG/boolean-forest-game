source [file join [file dirname [info script]] common_2018.tcl]
game2018::check_tool
set selected {}
if {[info exists argv]} { set selected $argv }
set known {}
foreach test $game2018::tests { lappend known [lindex $test 1] }
foreach top $selected {
    if {[lsearch -exact $known $top] < 0} { error "Unknown test $top. Choose from $known" }
}
game2018::ensure_project
set out [file join $game2018::root outputs validation]
file mkdir $out
proc game2018::run_test {test out} {
    variable root
    lassign $test simset top markers
    puts "REGRESSION_START $top"
    set_property xsim.simulate.runtime all [get_filesets $simset]
    # Level 2's background tile atlas is loaded at runtime by $readmemh.
    # Put it where xsim runs (behav/xsim) before launching the simulator.
    set xsimdir [file join $root vivado2018 andigan_2018.sim $simset behav xsim]
    file mkdir $xsimdir
    foreach hexname {level2_bg_map.hex level2_bg_tiles0.hex level2_bg_tiles1.hex} {
        file copy -force [file join $root rtl $hexname] [file join $xsimdir $hexname]
    }
    launch_simulation -simset $simset -mode behavioral
    # runtime=all already runs to completion. Do not resume after $finish.
    close_sim
    set logfile [file join $root vivado2018 andigan_2018.sim $simset behav xsim simulate.log]
    if {![file exists $logfile]} { error "Missing simulator log $logfile" }
    set fd [open $logfile r]
    set data [read $fd]
    close $fd
    file copy -force $logfile [file join $out ${top}.log]
    if {[regexp -line -nocase {^\s*(fatal:|error:|error[[:space:]]*\[)} $data]} { error "Simulator reported an error in $top" }
    foreach marker $markers {
        if {[string first $marker $data] < 0} { error "Missing pass marker $marker in $top" }
    }
}
set passed {}
set failed {}
set summary [list "Vivado [version -short]"]
foreach test $game2018::tests {
    set top [lindex $test 1]
    if {[llength $selected] && [lsearch -exact $selected $top] < 0} { continue }
    if {[catch {game2018::run_test $test $out} reason]} {
        catch {close_sim}
        lappend failed $top
        lappend summary "FAIL $top - $reason"
        puts "REGRESSION_FAIL $top - $reason"
    } else {
        lappend passed $top
        lappend summary "PASS $top"
        puts "REGRESSION_PASS $top"
    }
}
set fd [open [file join $out simulation_summary.txt] w]
puts $fd [join $summary \n]
close $fd
close_project
if {[llength $failed]} { error "REGRESSION_SUITE_FAIL $failed" }
puts "REGRESSION_SUITE_PASS [llength $passed]"
