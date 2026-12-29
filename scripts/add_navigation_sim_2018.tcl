open_project [file normalize [file join [file dirname [info script]] .. vivado2018 andigan_2018.xpr]]
if {[llength [get_filesets -quiet sim_navigation]] == 0} { create_fileset -simset sim_navigation }
set root [file normalize [file join [file dirname [info script]] ..]]
add_files -norecurse -fileset sim_navigation [file join $root sim tb_navigation.sv]
set_property SOURCE_SET sources_1 [get_filesets sim_navigation]
set_property include_dirs [list [file join $root rtl]] [get_filesets sim_navigation]
set_property top tb_navigation [get_filesets sim_navigation]
set_property top_auto_set false [get_filesets sim_navigation]
set_property xsim.simulate.runtime all [get_filesets sim_navigation]
update_compile_order -fileset sim_navigation
close_project
