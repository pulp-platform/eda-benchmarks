# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common syn-routines.tcl]
source blackboxes.tcl

set blackboxes [list {*}$sram_blackboxes bench_latch_low bench_latch_high]
set rtl_args {-DPULP_BENCHMARK_SYN ../../../common/stubs/latches.v}

set top snitch_cluster_synth
puts "\n===== Synthesizing $top ====="
read_rtl $top $blackboxes $rtl_args
synthesize_rtl
export_aig $top

set child $top
set top $env(BENCH_TOP)
puts "\n===== Synthesizing $top ====="
read_rtl $top [list {*}$blackboxes $child] \
    [list {*}$rtl_args -DPULP_BENCHMARK_SNITCH_CLUSTER_PARENT_ONLY]
synthesize_rtl
export_aig $top
puts "Wall time (s): [elapsed_run_time]"
