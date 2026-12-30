// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

module snitch_cluster_default_synth
  import pulp_benchmark_snitch_cluster_pkg::*;
  import snitch_cluster_wrapper_pkg::*;
(
  input  logic                     clk_i,
  input  logic                     rst_ni,
  input  logic [NrCores-1:0]       debug_req_i,
  input  logic [NrCores-1:0]       meip_i,
  input  logic [NrCores-1:0]       mtip_i,
  input  logic [NrCores-1:0]       msip_i,
  input  snitch_cluster_pkg::hart_id_t hart_base_id_i,
  input  logic [AddrWidth-1:0]     cluster_base_addr_i,
  input  logic [AddrWidth-1:0]     cluster_base_offset_i,
  input  logic                     clk_d2_bypass_i,
  input  sram_cfg_t                sram_cfg_tcdm_i,
  input  sram_cfg_t [NrHives-1:0] sram_cfg_icache_tag_i,
  input  sram_cfg_t [NrHives-1:0] sram_cfg_icache_data_i,
  input  snitch_cluster_inputs_t   inputs_i,
  output snitch_cluster_outputs_t  outputs_o
);

  snitch_cluster_synth i_cluster (.*);

endmodule
