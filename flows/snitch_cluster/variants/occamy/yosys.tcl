# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
source [file join $env(BENCH_PACKAGE_ROOT) common yosys-routines.tcl]
source module_names.tcl
source blackboxes.tcl

# Synthesize core 0 once for all eight compute cores.
set parent_top $top
set top $compute_top
puts "\n===== Synthesizing $top ====="
read_rtl $top [list \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_CORE_INDEX=0 \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS=3 \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_CORE_MODULE=$top]
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top true
write_results
write_sram_stubs $sram_blackboxes

# Core 8 implements DMA and has one TCDM port.
yosys design -reset
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
set top $dma_top
puts "\n===== Synthesizing $top ====="
read_rtl $top [list \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_CORE_INDEX=8 \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS=1 \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_CORE_MODULE=$top]
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top false
write_results
write_sram_stubs $sram_blackboxes

# Synthesize the cluster with both core types blackboxed.
yosys design -reset
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
set top snitch_cluster_synth
puts "\n===== Synthesizing $top ====="
read_rtl $top [list \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_CLUSTER_ONLY \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_COMPUTE_CORE=$compute_top \
    +define+PULP_BENCHMARK_SNITCH_CLUSTER_DMA_CORE=$dma_top]
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top false
write_results
write_sram_stubs $sram_blackboxes

# Reuse the cluster implementation across all 48 instances.
yosys design -reset
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
set top $parent_top
puts "\n===== Synthesizing $top ====="
read_rtl $top [list +define+PULP_BENCHMARK_SNITCH_CLUSTER_PARENT_ONLY]
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top false
write_results
write_sram_stubs $sram_blackboxes
check_results
