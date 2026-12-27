# Run with Vivado 2019.2 from any directory. No board store required.
set pkg [file dirname [file normalize [info script]]]
set src [file join $pkg src]
set project_name traffic_city_v4
set out [file join $pkg Vivado]
set part xc7a100tcsg324-1
if {[file exists $out]} {error "Vivado folder exists. Work on a copy and rename that folder first."}
if {![llength [get_parts -quiet $part]]} {error "Install Artix-7 device support."}
create_project $project_name $out -part $part
set_property target_language Verilog [current_project]
set_property target_simulator XSim [current_project]
set source_list {}
foreach rel {../traffic_plus/panel_inputs.v ../traffic_plus/traffic_controller.v ../traffic_plus/plus_digits.v ../traffic_plus/modes.vh atmosphere.v city_accel.v city_audio.v city_controller.v city_scene.v city_vehicle_sim.v hud_text.v mode_toggle.v traffic_art.v traffic_city_core.v traffic_city_top.v vga_640x480.v colors.mem hanzi.mem streets.mem} {
    lappend source_list [file normalize [file join $src $rel]]
}
add_files -fileset sources_1 -norecurse $source_list
add_files -fileset constrs_1 -norecurse [file join $src traffic_city.xdc]
add_files -fileset sim_1 -norecurse [file join $src traffic_city_sim.v]
set hook [file join $src synth_pre.tcl]
add_files -fileset utils_1 -norecurse $hook
set_property STEPS.SYNTH_DESIGN.TCL.PRE $hook [get_runs synth_1]
foreach fs {sources_1 sim_1} {
    set_property include_dirs [list [file normalize [file join $src ../traffic_plus]]] [get_filesets $fs]
}
set_property top traffic_city_top [get_filesets sources_1]
set_property top traffic_city_sim [get_filesets sim_1]
set_property xsim.simulate.runtime 5ms [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "PROJECT_CREATED $project_name"
close_project
