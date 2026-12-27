if {$::tcl_platform(platform) eq "windows" && ![string is ascii [info hostname]] && [string match "2019.2*" [version -short]]} {
    set_param synth.elaboration.rodinMoreOptions {
        set work_path [file normalize [file join [pwd] .Xil synth_[pid]]]
        file mkdir $work_path
        rt::set_parameter enableSplitFlowPath "$work_path/"
    }
}
