// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

module bench_latch_low #(
  parameter int WIDTH = 1
) (
  input wire clk_i,
  input wire [WIDTH-1:0] d_i,
  output wire [WIDTH-1:0] q_o
);
  for (genvar i = 0; i < WIDTH; i++) begin : gen_latches
    DLLx1_ASAP7_75t_R latch_i (.CLK(clk_i), .D(d_i[i]), .Q(q_o[i]));
  end
endmodule

(* blackbox *)
module DLLx1_ASAP7_75t_R (
  input wire CLK,
  input wire D,
  output wire Q
);
endmodule

module bench_latch_high #(
  parameter int WIDTH = 1
) (
  input wire clk_i,
  input wire [WIDTH-1:0] d_i,
  output wire [WIDTH-1:0] q_o
);
  for (genvar i = 0; i < WIDTH; i++) begin : gen_latches
    DHLx1_ASAP7_75t_R latch_i (.CLK(clk_i), .D(d_i[i]), .Q(q_o[i]));
  end
endmodule

(* blackbox *)
module DHLx1_ASAP7_75t_R (
  input wire CLK,
  input wire D,
  output wire Q
);
endmodule
