# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]
source [file join $env(BENCH_PACKAGE_ROOT) common yosys-routines.tcl]
source blackboxes.tcl

read_rtl
blackbox_srams $sram_blackboxes
synthesize_rtl
map_latches
map_cells
write_results
write_sram_stubs $sram_blackboxes
check_results
