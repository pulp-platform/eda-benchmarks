# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set env(BENCH_RESULTS_DIR) [file dirname $env(BENCH_CELL_MODELS)]
source [file join [file dirname [info script]] setup.tcl]
source [file join $yosys_dir .. .. common derive_functional_models.tcl]

set cell_prefix gf180mcu_fd_sc_mcu9t5v0
update_latch_models [format {^module %s__lat(rn|sn|rsn)?q_[0-9]+\(} $cell_prefix]

set model_file [open $env(BENCH_CELL_MODELS) a]
foreach drive {1 2 4} {
    puts $model_file [format {
module %1$s__icgtn_%2$d(input TE, E, CLKN, output Q);
  wire enable;
  %1$s__latq_1 latch(.D(E | TE), .E(CLKN), .Q(enable));
  assign Q = CLKN | ~enable;
endmodule

module %1$s__icgtp_%2$d(input TE, E, CLK, output Q);
  wire enable;
  %1$s__latq_1 latch(.D(E | TE), .E(~CLK), .Q(enable));
  assign Q = CLK & enable;
endmodule} $cell_prefix $drive]
}
close $model_file
