# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common yosys-routines.tcl]
source blackboxes.tcl

# Synthesize the implementation shared by all 48 Occamy cluster instances.
set parent_top $top
set top snitch_cluster_synth
puts "\n===== Synthesizing $top ====="
read_rtl $top
blackbox_srams $sram_blackboxes
synthesize_rtl
export_aig $top

# Release the child implementation before elaborating the parent.
yosys design -reset
set top $parent_top
puts "\n===== Synthesizing $top ====="
read_rtl $top [list +define+PULP_BENCHMARK_SNITCH_CLUSTER_PARENT_ONLY]
blackbox_srams $sram_blackboxes
synthesize_rtl
export_aig $top
