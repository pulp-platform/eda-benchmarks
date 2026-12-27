# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set rtl_args [list -DPULP_BENCHMARK_SYN ../../../technologies/asap7/syn/latches.sv]

set syn_dir [file dirname [file normalize [info script]]]
set technology_dir [file join [file dirname $syn_dir] technology]
set liberty_dir [file join $technology_dir LIB NLDM]
set libraries [lsort [glob -nocomplain -directory $liberty_dir asap7sc7p5t_*_RVT_TT_nldm_*.lib]]
if {[llength $libraries] == 0} {
    error "No extracted ASAP7 RVT TT NLDM Liberty files found in $liberty_dir"
}
foreach library $libraries {
    read_liberty $library
}

read_lef [file join $technology_dir techlef_misc asap7_tech_1x_201209.lef]
read_lef [file join $technology_dir LEF asap7sc7p5t_28_R_1x_220121a.lef]
