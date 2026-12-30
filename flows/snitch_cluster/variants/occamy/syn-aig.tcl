# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common syn-routines.tcl]
source module_names.tcl
source blackboxes.tcl

set blackboxes [list {*}$sram_blackboxes bench_latch_low bench_latch_high]
set rtl_args {-DPULP_BENCHMARK_SYN ../../../common/stubs/latches.v}

set top $compute_top
puts "\n===== Synthesizing $top ====="
read_rtl $top $blackboxes \
    [list {*}$rtl_args \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_INDEX=0 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS=3 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_MODULE=$top]
synthesize_rtl
export_aig $top

set top $dma_top
puts "\n===== Synthesizing $top ====="
read_rtl $top $blackboxes \
    [list {*}$rtl_args \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_INDEX=8 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS=1 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_MODULE=$top]
synthesize_rtl
export_aig $top

set top snitch_cluster_synth
puts "\n===== Synthesizing $top ====="
read_rtl $top $blackboxes \
    [list {*}$rtl_args \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CLUSTER_ONLY \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_COMPUTE_CORE=$compute_top \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_DMA_CORE=$dma_top]
synthesize_rtl
export_aig $top

set top $env(BENCH_TOP)
puts "\n===== Synthesizing $top ====="
read_rtl $top $blackboxes \
    [list {*}$rtl_args -DPULP_BENCHMARK_SNITCH_CLUSTER_PARENT_ONLY]
synthesize_rtl
export_aig $top
puts "Wall time (s): [elapsed_run_time]"
