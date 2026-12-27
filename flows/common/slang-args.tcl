# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

proc read_slang_args {path} {
    set args {}
    if {[file exists $path]} {
        set file [open $path r]
        while {[gets $file arg] >= 0} {
            set arg [string trim $arg]
            if {$arg ne "" && ![string match "#*" $arg]} {
                lappend args $arg
            }
        }
        close $file
    }
    if {[info exists ::env(BENCH_PRUNE_RVFI)] && $::env(BENCH_PRUNE_RVFI) eq "1"} {
        lappend args -DPULP_BENCHMARK_PRUNE_RVFI
    }
    return $args
}
