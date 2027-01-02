# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

yosys aigmap
set comb $env(BENCH_TOP)_comb
yosys submod -name $comb t:comb {t:$_*}
yosys splitnets -ports $comb

yosys setundef -undriven -zero $comb
yosys select $env(BENCH_TOP)
yosys write_verilog -noattr -selected top.v

yosys select -clear
yosys hierarchy -top $comb
yosys write_blif joint.blif

set script [open libraries.script w]
set merge ""
foreach library $tech_cells {
    puts $script "read_lib -w $merge \"$library\""
    set merge "-m"
}
close $script
