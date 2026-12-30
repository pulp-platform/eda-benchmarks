// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

package pulp_benchmark_ibex_pkg;
  typedef struct packed {
    logic instr_gnt_i;
    logic instr_rvalid_i;
    logic [31:0] instr_rdata_i;
    logic [6:0] instr_rdata_intg_i;
    logic instr_err_i;
    logic data_gnt_i;
    logic data_rvalid_i;
    logic [31:0] data_rdata_i;
    logic [6:0] data_rdata_intg_i;
    logic data_err_i;
  } ibex_inputs_t;

  typedef struct packed {
    prim_ram_1p_pkg::ram_1p_cfg_rsp_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_tag_o;
    prim_ram_1p_pkg::ram_1p_cfg_rsp_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_data_o;
    logic instr_req_o;
    logic [31:0] instr_addr_o;
    logic data_req_o;
    logic data_we_o;
    logic [3:0] data_be_o;
    logic [31:0] data_addr_o;
    logic [31:0] data_wdata_o;
    logic [6:0] data_wdata_intg_o;
    logic scramble_req_o;
    ibex_pkg::crash_dump_t crash_dump_o;
    logic double_fault_seen_o;
    logic alert_minor_o;
    logic alert_major_internal_o;
    logic alert_major_bus_o;
    logic core_sleep_o;
    ibex_pkg::ibex_mubi_t lockstep_cmp_en_o;
    logic data_req_shadow_o;
    logic data_we_shadow_o;
    logic [3:0] data_be_shadow_o;
    logic [31:0] data_addr_shadow_o;
    logic [31:0] data_wdata_shadow_o;
    logic [6:0] data_wdata_intg_shadow_o;
    logic instr_req_shadow_o;
    logic [31:0] instr_addr_shadow_o;
  } ibex_outputs_t;
`ifdef PULP_BENCHMARK_PROBES
  typedef struct packed {
    logic [63:0] rvfi_order;
    logic [31:0] rvfi_insn;
    logic rvfi_halt;
    logic rvfi_intr;
    logic [1:0] rvfi_mode;
    logic [1:0] rvfi_ixl;
    logic [4:0] rvfi_rs1_addr;
    logic [4:0] rvfi_rs2_addr;
    logic [4:0] rvfi_rs3_addr;
    logic [31:0] rvfi_rs1_rdata;
    logic [31:0] rvfi_rs2_rdata;
    logic [31:0] rvfi_rs3_rdata;
    ibex_cheriot_pkg::cap_t rvfi_rs1_rcap;
    ibex_cheriot_pkg::cap_t rvfi_rs2_rcap;
    ibex_cheriot_pkg::cap_t rvfi_rd_wcap;
    logic [31:0] rvfi_pc_wdata;
    logic [31:0] rvfi_mem_addr;
    logic [3:0] rvfi_mem_rmask;
    logic [3:0] rvfi_mem_wmask;
    logic [31:0] rvfi_mem_rdata;
    logic [31:0] rvfi_mem_wdata;
    ibex_cheriot_pkg::cap_t rvfi_mem_rcap;
    ibex_cheriot_pkg::cap_t rvfi_mem_wcap;
    logic rvfi_mem_is_cap;
    logic rvfi_ext_expanded_insn_valid;
    logic [15:0] rvfi_ext_expanded_insn;
    logic rvfi_valid;
    logic rvfi_ext_nmi;
    logic rvfi_ext_nmi_int;
    logic [31:0] rvfi_ext_pre_mip;
    logic [31:0] rvfi_ext_post_mip;
    logic rvfi_ext_debug_req;
    logic [63:0] rvfi_ext_mcycle;
    logic [12:0][63:0] mhpmcounter;
    logic rvfi_ext_ic_scr_key_valid;
    logic [4:0] rvfi_rd_addr;
    logic [31:0] rvfi_rd_wdata;
    logic [31:0] rvfi_pc_rdata;
    logic rvfi_trap;
    logic rvfi_ext_rf_wr_suppress;
    logic [9:0][31:0] rvfi_ext_mhpmcounters;
    logic [9:0][31:0] rvfi_ext_mhpmcountersh;
    logic misaligned_first;
    logic misaligned_second;
    logic misaligned_error;
    logic m_mode;
  } ibex_probes_t;
`endif
endpackage

module ibex_synth
  import pulp_benchmark_ibex_pkg::*;
#(
  parameter bit PMPEnable = 1'b0,
  parameter int unsigned PMPGranularity = 0,
  parameter int unsigned PMPNumRegions = 4,
  parameter int unsigned MHPMCounterNum = 0,
  parameter int unsigned MHPMCounterWidth = 40,
  parameter ibex_pkg::rv32m_e RV32M = ibex_pkg::RV32MFast,
  parameter ibex_pkg::rv32b_e RV32B = ibex_pkg::RV32BNone,
  parameter ibex_pkg::rv32zc_e RV32ZC = ibex_pkg::RV32ZcaZcbZcmp,
  parameter bit BranchTargetALU = 1'b0,
  parameter bit WritebackStage = 1'b0,
  parameter bit ICache = 1'b0,
  parameter bit ICacheECC = 1'b0,
  parameter bit BranchPredictor = 1'b0,
  parameter bit DbgTriggerEn = 1'b0,
  parameter int unsigned DbgHwBreakNum = 1,
  parameter bit SecureIbex = 1'b0,
  parameter int unsigned LockstepOffset = 1,
  parameter bit MemECC = SecureIbex,
  parameter bit ICacheScramble = 1'b0,
  parameter bit ICacheTweakInfection = SecureIbex
) (
  input  logic          clk_i,
  input  logic          rst_ni,
  input  logic          test_en_i,
  input  prim_ram_1p_pkg::ram_1p_cfg_req_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_tag_i,
  input  prim_ram_1p_pkg::ram_1p_cfg_req_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_data_i,
  input  logic [31:0]   hart_id_i,
  input  logic [31:0]   boot_addr_i,
  input  logic          irq_software_i,
  input  logic          irq_timer_i,
  input  logic          irq_external_i,
  input  logic [14:0]   irq_fast_i,
  input  logic          irq_nm_i,
  input  logic          scramble_key_valid_i,
  input  logic [ibex_pkg::SCRAMBLE_KEY_W-1:0] scramble_key_i,
  input  logic [ibex_pkg::SCRAMBLE_NONCE_W-1:0] scramble_nonce_i,
  input  logic          debug_req_i,
  input  ibex_pkg::ibex_mubi_t fetch_enable_i,
  input  ibex_pkg::ibex_mubi_t mcounteren_writable_i,
  input  logic          scan_rst_ni,
  input  ibex_inputs_t  inputs_i,
`ifdef PULP_BENCHMARK_PROBES
  output ibex_probes_t probes_o,
`endif
  output ibex_outputs_t outputs_o
);

`ifdef PULP_BENCHMARK_PROBES
  logic [31:0] rvfi_ext_mhpmcounters [10];
  logic [31:0] rvfi_ext_mhpmcountersh [10];
  for (genvar i = 0; i < 10; i++) begin : gen_probe_counters
    assign probes_o.rvfi_ext_mhpmcounters[i] = rvfi_ext_mhpmcounters[i];
    assign probes_o.rvfi_ext_mhpmcountersh[i] = rvfi_ext_mhpmcountersh[i];
  end
`endif

  ibex_top #(
    .BaseIsa(ibex_pkg::BaseIsaRV32I),
    .PMPEnable(PMPEnable),
    .PMPGranularity(PMPGranularity),
    .PMPNumRegions(PMPNumRegions),
    .MHPMCounterNum(MHPMCounterNum),
    .MHPMCounterWidth(MHPMCounterWidth),
    .RV32E(1'b0),
    .RV32M(RV32M),
    .RV32B(RV32B),
    .RV32ZC(RV32ZC),
    .RegFile(ibex_pkg::RegFileFF),
    .BranchTargetALU(BranchTargetALU),
    .WritebackStage(WritebackStage),
    .ICache(ICache),
    .ICacheECC(ICacheECC),
    .BranchPredictor(BranchPredictor),
    .DbgTriggerEn(DbgTriggerEn),
    .DbgHwBreakNum(DbgHwBreakNum),
    .SecureIbex(SecureIbex),
    .LockstepOffset(LockstepOffset),
    .MemECC(MemECC),
    .ICacheScramble(ICacheScramble),
    .ICacheTweakInfection(ICacheTweakInfection),
    .DmBaseAddr(32'h0000_0000),
    .DmAddrMask(32'h0000_0fff),
    .DmHaltAddr(32'h0000_0800),
    .DmExceptionAddr(32'h0000_0f00)
  ) i_ibex_top (
`ifdef PULP_BENCHMARK_PROBES
    .rvfi_order(probes_o.rvfi_order),
    .rvfi_insn(probes_o.rvfi_insn),
    .rvfi_halt(probes_o.rvfi_halt),
    .rvfi_intr(probes_o.rvfi_intr),
    .rvfi_mode(probes_o.rvfi_mode),
    .rvfi_ixl(probes_o.rvfi_ixl),
    .rvfi_rs1_addr(probes_o.rvfi_rs1_addr),
    .rvfi_rs2_addr(probes_o.rvfi_rs2_addr),
    .rvfi_rs3_addr(probes_o.rvfi_rs3_addr),
    .rvfi_rs1_rdata(probes_o.rvfi_rs1_rdata),
    .rvfi_rs2_rdata(probes_o.rvfi_rs2_rdata),
    .rvfi_rs3_rdata(probes_o.rvfi_rs3_rdata),
    .rvfi_rs1_rcap(probes_o.rvfi_rs1_rcap),
    .rvfi_rs2_rcap(probes_o.rvfi_rs2_rcap),
    .rvfi_rd_wcap(probes_o.rvfi_rd_wcap),
    .rvfi_pc_wdata(probes_o.rvfi_pc_wdata),
    .rvfi_mem_addr(probes_o.rvfi_mem_addr),
    .rvfi_mem_rmask(probes_o.rvfi_mem_rmask),
    .rvfi_mem_wmask(probes_o.rvfi_mem_wmask),
    .rvfi_mem_rdata(probes_o.rvfi_mem_rdata),
    .rvfi_mem_wdata(probes_o.rvfi_mem_wdata),
    .rvfi_mem_rcap(probes_o.rvfi_mem_rcap),
    .rvfi_mem_wcap(probes_o.rvfi_mem_wcap),
    .rvfi_mem_is_cap(probes_o.rvfi_mem_is_cap),
    .rvfi_ext_expanded_insn_valid(probes_o.rvfi_ext_expanded_insn_valid),
    .rvfi_ext_expanded_insn(probes_o.rvfi_ext_expanded_insn),
    .rvfi_valid(probes_o.rvfi_valid),
    .rvfi_ext_nmi(probes_o.rvfi_ext_nmi),
    .rvfi_ext_nmi_int(probes_o.rvfi_ext_nmi_int),
    .rvfi_ext_pre_mip(probes_o.rvfi_ext_pre_mip),
    .rvfi_ext_post_mip(probes_o.rvfi_ext_post_mip),
    .rvfi_ext_debug_req(probes_o.rvfi_ext_debug_req),
    .rvfi_ext_mcycle(probes_o.rvfi_ext_mcycle),
    .rvfi_ext_ic_scr_key_valid(probes_o.rvfi_ext_ic_scr_key_valid),
    .rvfi_rd_addr(probes_o.rvfi_rd_addr),
    .rvfi_rd_wdata(probes_o.rvfi_rd_wdata),
    .rvfi_pc_rdata(probes_o.rvfi_pc_rdata),
    .rvfi_trap(probes_o.rvfi_trap),
    .rvfi_ext_rf_wr_suppress(probes_o.rvfi_ext_rf_wr_suppress),
    .rvfi_ext_mhpmcounters,
    .rvfi_ext_mhpmcountersh,
    .probe_misaligned_first_o(probes_o.misaligned_first),
    .probe_misaligned_second_o(probes_o.misaligned_second),
    .probe_misaligned_error_o(probes_o.misaligned_error),
    .probe_m_mode_o(probes_o.m_mode),
    .probe_mhpmcounter_o(probes_o.mhpmcounter),
`endif
    .clk_i,
    .rst_ni,
    .test_en_i,
    .ram_cfg_icache_tag_i,
    .ram_cfg_icache_tag_o(outputs_o.ram_cfg_icache_tag_o),
    .ram_cfg_icache_data_i,
    .ram_cfg_icache_data_o(outputs_o.ram_cfg_icache_data_o),
    .cheriot_enable_i(ibex_pkg::IbexMuBiOff),
    .cheriot_enable_shadow_i(ibex_pkg::IbexMuBiOff),
    .cheriot_enable_cmp_i(ibex_pkg::IbexMuBiOff),
    .hart_id_i,
    .boot_addr_i,
    .trvk_heap_base_addr_i('0),
    .instr_req_o(outputs_o.instr_req_o),
    .instr_gnt_i(inputs_i.instr_gnt_i),
    .instr_rvalid_i(inputs_i.instr_rvalid_i),
    .instr_addr_o(outputs_o.instr_addr_o),
    .instr_rdata_i(inputs_i.instr_rdata_i),
    .instr_rdata_intg_i(inputs_i.instr_rdata_intg_i),
    .instr_err_i(inputs_i.instr_err_i),
    .data_req_o(outputs_o.data_req_o),
    .data_gnt_i(inputs_i.data_gnt_i),
    .data_rvalid_i(inputs_i.data_rvalid_i),
    .data_we_o(outputs_o.data_we_o),
    .data_be_o(outputs_o.data_be_o),
    .data_addr_o(outputs_o.data_addr_o),
    .data_wdata_o(outputs_o.data_wdata_o),
    .data_wdata_intg_o(outputs_o.data_wdata_intg_o),
    .data_tag_o(),
    .data_rdata_i(inputs_i.data_rdata_i),
    .data_rdata_intg_i(inputs_i.data_rdata_intg_i),
    .data_tag_i(ibex_pkg::IbexMuBiOff),
    .data_err_i(inputs_i.data_err_i),
    .trvk_revbm_req_o(),
    .trvk_revbm_gnt_i(1'b0),
    .trvk_revbm_rvalid_i(1'b0),
    .trvk_revbm_addr_o(),
    .trvk_revbm_rdata_i('0),
    .trvk_revbm_rdata_intg_i('0),
    .trvk_revbm_err_i(1'b0),
    .irq_software_i,
    .irq_timer_i,
    .irq_external_i,
    .irq_fast_i,
    .irq_nm_i,
    .scramble_key_valid_i,
    .scramble_key_i,
    .scramble_nonce_i,
    .scramble_req_o(outputs_o.scramble_req_o),
    .debug_req_i,
    .crash_dump_o(outputs_o.crash_dump_o),
    .double_fault_seen_o(outputs_o.double_fault_seen_o),
    .fetch_enable_i,
    .mcounteren_writable_i,
    .alert_minor_o(outputs_o.alert_minor_o),
    .alert_major_internal_o(outputs_o.alert_major_internal_o),
    .alert_major_bus_o(outputs_o.alert_major_bus_o),
    .core_sleep_o(outputs_o.core_sleep_o),
    .scan_rst_ni,
    .lockstep_cmp_en_o(outputs_o.lockstep_cmp_en_o),
    .data_req_shadow_o(outputs_o.data_req_shadow_o),
    .data_we_shadow_o(outputs_o.data_we_shadow_o),
    .data_be_shadow_o(outputs_o.data_be_shadow_o),
    .data_addr_shadow_o(outputs_o.data_addr_shadow_o),
    .data_wdata_shadow_o(outputs_o.data_wdata_shadow_o),
    .data_wdata_intg_shadow_o(outputs_o.data_wdata_intg_shadow_o),
    .instr_req_shadow_o(outputs_o.instr_req_shadow_o),
    .instr_addr_shadow_o(outputs_o.instr_addr_shadow_o),
    .trvk_revbm_req_shadow_o(),
    .trvk_revbm_addr_shadow_o()
  );

endmodule
