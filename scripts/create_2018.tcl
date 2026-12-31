source [file join [file dirname [info script]] common_2018.tcl]
game2018::check_tool
set root $game2018::root
if {[llength [get_projects -quiet]] > 0} { error "Close the current project before creating this project." }
if {[file exists $game2018::project_file]} {
    error "Project already exists. Open vivado2018/andigan_2018.xpr, or rename vivado2018 before recreating it."
}
set source_files [game2018::source_files]
set headers {}
foreach name $game2018::headers { lappend headers [file join $root rtl $name] }
set xdc [file join $root constraints boolean.xdc]
foreach path [concat $source_files $headers [list $xdc]] {
    if {![file exists $path]} { error "Missing required file $path" }
}
create_project andigan_2018 [file join $root vivado2018] -part xc7s50csga324-1
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]
add_files -norecurse -fileset sources_1 $source_files
add_files -norecurse -fileset sources_1 $headers
foreach header $headers { set_property file_type {Verilog Header} [get_files $header] }
set_property include_dirs [list [file join $root rtl]] [get_filesets sources_1]
set_property top boolean_top [get_filesets sources_1]
set_property top_auto_set false [get_filesets sources_1]
add_files -norecurse -fileset constrs_1 $xdc
foreach test $game2018::tests {
    lassign $test simset top markers
    if {$simset ne "sim_1"} { create_fileset -simset $simset }
    set tb [file join $root sim ${top}.sv]
    if {$top eq "tb_static_level"} { set tb [file join $root sim ${top}.v] }
    add_files -norecurse -fileset $simset $tb
    set_property SOURCE_SET sources_1 [get_filesets $simset]
    set_property include_dirs [list [file join $root rtl]] [get_filesets $simset]
    set_property top $top [get_filesets $simset]
    set_property top_auto_set false [get_filesets $simset]
    set_property xsim.simulate.runtime all [get_filesets $simset]
    update_compile_order -fileset $simset
}
update_compile_order -fileset sources_1
close_project
puts "CREATE_2018_PASS $game2018::project_file"
