# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0
from generate_tc_sram_wrappers import generate_tc_sram_wrappers


def generate_sram_wrappers(rtl_sim, macros):
    return generate_tc_sram_wrappers(
        macros, ports=1, latency=1,
        srams={
            (128, 16): ('tc_sram', 1),
            (256, 23): ('tc_sram', 1),
            (256, 84): ('tc_sram', 1),
            (256, 196): ('tc_sram', 1),
            (512, 7): ('tc_sram', 1),
            (512, 22): ('tc_sram', 1),
            (512, 44): ('tc_sram', 1),
            (512, 52): ('tc_sram', 1),
            (512, 54): ('tc_sram', 1),
            (512, 59): ('tc_sram', 1),
            (1024, 64): ('tc_sram', 1),
            (2048, 32): ('tc_sram', 1),
        },
    )
