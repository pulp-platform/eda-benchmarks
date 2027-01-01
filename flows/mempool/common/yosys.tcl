# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
source [file join $env(BENCH_PACKAGE_ROOT) common yosys-routines.tcl]
source blackboxes.tcl

# Synthesize one tile, shared by every tile instance in the design.
set parent_top $top
set top mempool_tile
puts "\n===== Synthesizing $top ====="
read_rtl $top
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top true
write_results
write_sram_stubs $sram_blackboxes

# Map the group interconnect with the already-mapped tile as its boundary.
yosys design -reset
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
set top mempool_group
puts "\n===== Synthesizing $top ====="
read_rtl $top [list +define+PULP_BENCHMARK_MEMPOOL_GROUP_ONLY]
# Check the child specialization before removing its RTL parameter overrides.
foreach {parameter value} {TCDMBaseAddr 0 BootAddr 32'h80000000 NumCaches 1 NumCoresPerDivsqrt 4} {
    yosys select -assert-none t:mempool_tile r:$parameter=$value %d
    yosys setparam -unset $parameter t:mempool_tile
}
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top false
write_results
write_sram_stubs $sram_blackboxes

# Release the group implementation before elaborating and mapping the parent.
yosys design -reset
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
set top $parent_top
puts "\n===== Synthesizing $top ====="
read_rtl $top [list +define+PULP_BENCHMARK_MEMPOOL_PARENT_ONLY]
# Check the child specialization before removing its RTL parameter overrides.
foreach {parameter value} {TCDMBaseAddr 0 BootAddr 32'h80000000 GroupId 0} {
    yosys select -assert-none t:mempool_group r:$parameter=$value %d
    yosys setparam -unset $parameter t:mempool_group
}
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells $top false
write_results
write_sram_stubs $sram_blackboxes
check_results
