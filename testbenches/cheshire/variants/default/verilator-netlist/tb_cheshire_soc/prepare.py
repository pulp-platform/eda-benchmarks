# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0
from generate_tc_sram_wrappers import generate_tc_sram_wrappers


def generate_sram_wrappers(rtl_sim, macros):
    return generate_tc_sram_wrappers(
        macros, ports=1, latency=1,
        srams={
            (256, 36): ('tc_sram', 36),
            (256, 45): ('tc_sram', 8),
            (256, 128): ('tc_sram', 8),
            (256, 512): ('tc_sram', 8),
            (2048, 64): ('tc_sram', 8),
        },
    )
