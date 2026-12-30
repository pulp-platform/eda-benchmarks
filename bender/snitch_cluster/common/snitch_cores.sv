// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

`ifdef PULP_BENCHMARK_SNITCH_CLUSTER_CLUSTER_ONLY
`define PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS 3
(* blackbox *) module `PULP_BENCHMARK_SNITCH_CLUSTER_COMPUTE_CORE (
  `include "snitch_core_ports.svh"
);
endmodule
`undef PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS

`define PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS 1
(* blackbox *) module `PULP_BENCHMARK_SNITCH_CLUSTER_DMA_CORE (
  `include "snitch_core_ports.svh"
);
endmodule
`undef PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS

`define PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS NumPorts
module snitch_core_boundary #(
  parameter bit Xdma = 0,
  parameter int NumPorts = 3
) (
  `include "snitch_core_ports.svh"
);
  if (Xdma) begin : gen_dma
    `PULP_BENCHMARK_SNITCH_CLUSTER_DMA_CORE i_core (.*);
  end else begin : gen_compute
    `PULP_BENCHMARK_SNITCH_CLUSTER_COMPUTE_CORE i_core (.*);
  end
endmodule
`undef PULP_BENCHMARK_SNITCH_CLUSTER_TCDM_PORTS
`endif
