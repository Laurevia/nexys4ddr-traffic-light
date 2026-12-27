set project_path [file dirname [file normalize [info script]]]
set_param board.repoPaths [list [file join [file dirname $project_path] boards]]
set dcp [file join [file dirname $project_path] Vivado traffic_city_v4.runs synth_1 traffic_city_top.dcp]
open_checkpoint $dcp
if {[get_property PART [current_design]] ne "xc7a100tcsg324-1"} {error "Device mismatch"}
set br [get_cells -hier -filter {REF_NAME =~ RAMB*}]
puts "ROM_MEMORY_CELLS [llength $br]"
foreach r $br {
    puts "V4_ROM_CELL $r [get_property REF_NAME $r] [string range [get_property INIT_00 $r] 0 20]"
}
if {[llength [filter $br {NAME =~ *labels/pixels*}]] != 4 || [llength [filter $br {NAME =~ *word_out*}]] != 48} {error "Check map and font memories"}
set text_cells [get_cells -hier -filter {NAME =~ *scene/labels/*}]
puts "HUD_TEXT_CELLS [llength $text_cells]"
report_utilization -hierarchical -hierarchical_depth 4 -file v4_hierarchy.rpt
close_design
exit
