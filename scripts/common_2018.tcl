namespace eval game2018 {
    variable root [file normalize [file join [file dirname [info script]] ..]]
    variable project_file [file join $root vivado2018 andigan_2018.xpr]
    variable rtl_names {boolean_top controls video_timing game player_phys map_rom render player_sprite level2 level2_view render_static static_level_top}
    variable tests {
        {sim_1 tb_game {LEVEL1_KEYBOARD_ROUTE_PASS LEVEL3_KEYBOARD_ROUTE_PASS LEVEL1_ROUTE_PASS LEVEL3_ROUTE_PASS TEST_PASS}}
        {sim_level2 tb_level2 {LEVEL2_KEYBOARD_ROUTE_PASS LEVEL2_MECHANISMS_PASS LEVEL2_TIMEOUT_PASS TEST_PASS}}
        {sim_resize tb_resize {RESIZE_REGRESSION_PASS}}
        {sim_visual tb_visual {VISUAL_REGRESSION_PASS}}
        {sim_controls tb_controls {CONTROLS_REGRESSION_PASS}}
        {sim_feel tb_feel {FEEL_REGRESSION_PASS}}
        {sim_static tb_static_level {{PASS: one 800x525 frame wrap and active-video check}}}
        {sim_navigation tb_navigation {NAVIGATION_REGRESSION_PASS}}
    }
}
proc game2018::check_tool {} {
    puts "Vivado [version -short]"
    if {![string match "2018.2*" [version -short]]} {
        puts "WARNING: Validated with Vivado 2018.2 only. Validate this tool version before programming hardware."
    }
}
proc game2018::source_files {} {
    variable root
    variable rtl_names
    set files {}
    foreach name $rtl_names { lappend files [file join $root rtl ${name}.v] }
    foreach name {encode hdmi_tx_v1_0 serdes_10_to_1 srldelay} {
        lappend files [file join $root ip hdmi_tx_1.0 hdl ${name}.v]
    }
    return $files
}
proc game2018::ensure_project {} {
    variable project_file
    variable root
    if {[llength [get_projects -quiet]] > 0} {
        set current_file [file normalize [file join [get_property DIRECTORY [current_project]] [get_property NAME [current_project]].xpr]]
        if {$current_file ne $project_file} { error "Close the currently open project before running this script." }
        return
    }
    if {![file exists $project_file]} { source [file join $root scripts create_2018.tcl] }
    open_project $project_file
}
