# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

proc report_metrics {report_dir} {
    sta::redirect_file_begin [file join $report_dir area.rpt]
    try {
        report_design_area
    } finally {
        sta::redirect_file_end
    }
    report_wns -max > [file join $report_dir wns.rpt]
    report_checks -path_delay max -group_path_count 1 -sort_by_slack > [file join $report_dir timing.rpt]
}

source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) openroad setup.tcl]
if {[file exists macros.lib]} {
    read_liberty macros.lib
    read_lef macros.lef
}
set filelist [open $env(BENCH_NETLIST_FILELIST) r]
set netlist_dir [file dirname $env(BENCH_NETLIST_FILELIST)]
while {[gets $filelist netlist] >= 0} {
    read_verilog [file join $netlist_dir $netlist]
}
close $filelist
link_design $::env(BENCH_TOP)
read_sdc $::env(BENCH_SDC)
set_rc
set_max_fanout 10 [current_design]

remove_buffers
report_metrics [file join $::env(BENCH_REPORT_DIR) before]
repair_design -pre_placement
repair_timing -setup -verbose
report_metrics [file join $::env(BENCH_REPORT_DIR) after]
write_verilog "$::env(BENCH_TOP).v"
