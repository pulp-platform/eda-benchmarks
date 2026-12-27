# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) common yosys-routines.tcl]
source blackboxes.tcl

read_rtl
blackbox_srams $sram_blackboxes
synthesize_rtl
export_aig $top
