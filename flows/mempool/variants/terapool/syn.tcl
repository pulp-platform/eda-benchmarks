# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common syn-routines.tcl]
source blackboxes.tcl

set rtl_args {}
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) syn setup.tcl]

set top mempool_tile
puts "\n===== Synthesizing $top ====="
read_rtl $top $sram_blackboxes [list {*}$rtl_args -G BootAddr=0]
synthesize_rtl
map_cells
write_results $top
write_sram_ports $sram_blackboxes
clear_odb_design

set child $top
set top mempool_group
puts "\n===== Synthesizing $top ====="
read_rtl $top [list {*}$sram_blackboxes $child] \
    [list {*}$rtl_args -G BootAddr=0 -DPULP_BENCHMARK_MEMPOOL_GROUP_ONLY]
synthesize_rtl
map_cells
restore_child_name $child
write_results $top
write_sram_ports $sram_blackboxes
clear_odb_design

set child $top
set top $env(BENCH_TOP)
puts "\n===== Synthesizing $top ====="
read_rtl $top [list {*}$sram_blackboxes $child] \
    [list {*}$rtl_args -DPULP_BENCHMARK_MEMPOOL_PARENT_ONLY]
synthesize_rtl
map_cells
restore_child_name $child
write_results $top
write_sram_ports $sram_blackboxes
