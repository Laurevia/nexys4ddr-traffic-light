# User-initiated rebuild only. Original BIT and reports stay intact.
set pkg [file dirname [file normalize [info script]]]
if {![file isfile [file join $pkg Vivado traffic_city_v4.xpr]]} {source [file join $pkg Recreate.tcl]}
source [file join $pkg Check.tcl]
open_project [file join $pkg Vivado traffic_city_v4.xpr]
reset_run synth_1
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "Synthesis failed"}
launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Implementation failed"}
foreach metric {STATS.WNS STATS.WHS} {
    set slack [get_property $metric [get_runs impl_1]]
    if {![string is double -strict $slack] || $slack < 0} {error "Check timing $metric $slack"}
}
set raw [file join [get_property DIRECTORY [get_runs impl_1]] traffic_city_top.bit]
if {![file isfile $raw] || [file size $raw] == 0} {error "Missing new bitstream"}
set dest [file join $pkg rebuilt [clock format [clock seconds] -format %Y%m%d_%H%M%S]]
file mkdir $dest
file copy $raw [file join $dest traffic_city_v4.bit]
puts "BUILD_PASS [file join $dest traffic_city_v4.bit]"
close_project
