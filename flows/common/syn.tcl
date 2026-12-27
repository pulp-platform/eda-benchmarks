# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common syn-routines.tcl]
source blackboxes.tcl

set rtl_args {}
source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) syn setup.tcl]

read_rtl $env(BENCH_TOP) $sram_blackboxes $rtl_args
synthesize_rtl
map_cells
write_results $env(BENCH_TOP)
write_sram_ports $sram_blackboxes
