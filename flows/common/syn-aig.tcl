# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common syn-routines.tcl]
source blackboxes.tcl

set blackboxes [list {*}$sram_blackboxes bench_latch_low bench_latch_high]
read_rtl $env(BENCH_TOP) $blackboxes {-DPULP_BENCHMARK_SYN ../../../common/stubs/latches.v}
synthesize_rtl
export_aig $env(BENCH_TOP)
puts "Wall time (s): [elapsed_run_time]"
