# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
source [file join $env(BENCH_PACKAGE_ROOT) common yosys-routines.tcl]
source blackboxes.tcl

# Synthesize the implementation shared by all 48 Occamy cluster instances.
set parent_top $top
set top snitch_cluster_synth
puts "\n===== Synthesizing $top ====="
read_rtl $top
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top true
write_results
write_sram_stubs $sram_blackboxes

# Release the child implementation before elaborating and mapping the parent.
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
check_results
