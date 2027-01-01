# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

proc common_slang_args {} {
    set args [list --compat=vcs --allow-use-before-declare \
        --ignore-assertions --unroll-limit=100000]
    if {$::env(BENCH_INTRA_THREADS) ne ""} {
        lappend args -j $::env(BENCH_INTRA_THREADS)
    }
    if {[info exists ::env(BENCH_PROBES)]} {
        switch -- $::env(BENCH_PROBES) {
            0 {}
            1 { lappend args -DPULP_BENCHMARK_PROBES }
            default { error "PROBES must be 0 or 1" }
        }
    }
    return $args
}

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
    return $args
}
