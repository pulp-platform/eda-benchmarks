# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join $env(BENCH_PACKAGE_ROOT) technologies $env(BENCH_TECH) yosys setup.tcl]

proc map_sequential_cells {} {
    global tech_cell_args
    yosys opt
    yosys simplemap
    map_latches
    yosys dfflibmap {*}$tech_cell_args
}

yosys read_verilog -lib blackboxes.v
yosys read_verilog -sv -icells wrapper.v

if {$env(BENCH_AIG_MAP_MODE) ne "together"} {
    yosys read_verilog -lib comb_stub.v
    yosys hierarchy -check -top $env(BENCH_TOP)
    map_sequential_cells
    if {$env(BENCH_AIG_MAP_MODE) eq "direct"} {
        source [file join [file dirname [info script]] aig-map export.tcl]
        return
    }
    yosys read_aiger -module_name imported_comb comb.aig
    yosys chtype -map comb imported_comb
} else {
    yosys read_aiger -module_name comb comb.aig
}
yosys hierarchy -check -top $env(BENCH_TOP)
yosys flatten
if {$env(BENCH_AIG_MAP_MODE) eq "together"} {
    map_sequential_cells
}
yosys abc -exe $env(BENCH_ABC_COMMAND) {*}$tech_cell_args -script [file join [file dirname [info script]] aig-map.script]
yosys opt_clean
yosys stat {*}$liberty_args
yosys write_verilog -noattr [file join $env(BENCH_RESULTS_DIR) $env(BENCH_TOP).v]
