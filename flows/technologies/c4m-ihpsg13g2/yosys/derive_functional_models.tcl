# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join [file dirname [info script]] setup.tcl]
source [file join $yosys_dir .. .. common derive_functional_models.tcl]

set model_file [open $env(BENCH_CELL_MODELS) a]
foreach cell {nsnrlatch_x0 nsnrlatch_x1} {
    puts $model_file [format {
module %s(input nset, nrst, output reg q, nq);
  reg iq, inq;
  always @* begin
    if (!nset || !nrst) begin
      iq = !nset;
      inq = !nrst;
    end
  end
  always @(iq) q <= iq;
  always @(inq) nq <= inq;
endmodule} $cell]
}
close $model_file
