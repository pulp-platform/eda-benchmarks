# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common syn-routines.tcl]
source module_names.tcl
source blackboxes.tcl

set rtl_args {}
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) syn setup.tcl]

set top $compute_top
puts "\n===== Synthesizing $top ====="
read_rtl $top $sram_blackboxes \
    [list {*}$rtl_args \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_INDEX=0 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS=3 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_MODULE=$top]
synthesize_rtl
map_cells
write_results $top
write_sram_ports $sram_blackboxes
clear_odb_design

set top $dma_top
puts "\n===== Synthesizing $top ====="
read_rtl $top $sram_blackboxes \
    [list {*}$rtl_args \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_INDEX=8 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS=1 \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CORE_MODULE=$top]
synthesize_rtl
map_cells
write_results $top
write_sram_ports $sram_blackboxes
clear_odb_design

set top snitch_cluster_synth
puts "\n===== Synthesizing $top ====="
read_rtl $top $sram_blackboxes \
    [list {*}$rtl_args \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_CLUSTER_ONLY \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_COMPUTE_CORE=$compute_top \
        -DPULP_BENCHMARK_SNITCH_CLUSTER_DMA_CORE=$dma_top]
synthesize_rtl
map_cells
restore_child_name $compute_top
restore_child_name $dma_top
write_results $top
write_sram_ports $sram_blackboxes
clear_odb_design

set child $top
set top $env(BENCH_TOP)
puts "\n===== Synthesizing $top ====="
read_rtl $top $sram_blackboxes \
    [list {*}$rtl_args -DPULP_BENCHMARK_SNITCH_CLUSTER_PARENT_ONLY]
synthesize_rtl
map_cells
restore_child_name $child
write_results $top
write_sram_ports $sram_blackboxes
