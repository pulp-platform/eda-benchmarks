# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set technology_dir [file normalize [file join [file dirname [info script]] .. technology]]
set liberty_dir [file join $technology_dir LIB NLDM]
set lef_dir [file join $technology_dir LEF]
set rc_file [file join [file dirname [info script]] setRC.tcl]

proc set_rc {} {
    global rc_file
    source $rc_file
}

read_lef [file join $technology_dir techlef_misc asap7_tech_1x_201209.lef]
foreach {vt tag} {RVT R LVT L SLVT SL} {
    set libraries [lsort [glob -nocomplain -directory $liberty_dir \
        [format {asap7sc7p5t_*_%s_TT_nldm_[0-9]*.lib} $vt]]]
    if {![llength $libraries]} {
        error "No extracted ASAP7 $vt TT NLDM Liberty files found in $liberty_dir"
    }
    read_lef [file join $lef_dir "asap7sc7p5t_28_${tag}_1x_220121a.lef"]
    foreach library $libraries {
        read_liberty $library
    }
}
