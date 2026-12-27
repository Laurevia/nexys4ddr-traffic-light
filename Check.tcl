# Run on a clean copy, with other projects closed.
set pkg [file dirname [file normalize [info script]]]
open_project [file join $pkg Vivado traffic_city_v4.xpr]
if {[get_property PART [current_project]] ne "xc7a100tcsg324-1"} {error "Part mismatch"}
if {[get_property TOP [get_filesets sources_1]] ne "traffic_city_top"} {error "Wrong top"}
if {[get_property TOP [get_filesets sim_1]] ne "traffic_city_sim"} {error "Wrong simulation top"}
set actual [get_files -all]
set expected 22
if {[llength $actual] != $expected} {error "Unexpected file count [llength $actual] vs $expected"}
foreach f $actual {
    if {![file isfile $f] || [string first "$pkg/" [file normalize $f]] != 0} {error "Missing or external source $f"}
}
foreach fs {sources_1 sim_1} {
    update_compile_order -fileset $fs
    foreach inc [get_property include_dirs [get_filesets $fs]] {
        if {![file isdirectory $inc] || [string first "$pkg/" [file normalize $inc]] != 0} {error "External include $inc"}
    }
}
set hook [get_property STEPS.SYNTH_DESIGN.TCL.PRE [get_runs synth_1]]
if {[file normalize $hook] ne [file join $pkg src synth_pre.tcl]} {error "Unexpected pre-hook $hook"}
puts "PORTABLE_PROJECT_OPEN_PASS traffic_city_v4 [llength $actual]"
launch_simulation -mode behavioral
set ok [get_value -radix unsigned /traffic_city_sim/passed]
close_sim
if {$ok ne "1"} {error "XSim test failed"}
puts "PACKAGE_SIM_PASS traffic_city_v4"
close_project
