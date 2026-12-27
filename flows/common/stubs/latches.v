// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

module bench_latch_low #(
  parameter integer WIDTH = 1
) (
  input wire clk_i,
  input wire [WIDTH-1:0] d_i,
  output wire [WIDTH-1:0] q_o
);
endmodule

module bench_latch_high #(
  parameter integer WIDTH = 1
) (
  input wire clk_i,
  input wire [WIDTH-1:0] d_i,
  output wire [WIDTH-1:0] q_o
);
endmodule
