# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0
import re

from generate_tc_sram_wrappers import generate_tc_sram_wrappers


def generate_sram_wrappers(rtl_sim, macros):
    return generate_tc_sram_wrappers(
        macros, ports=1, latency=1,
        srams={
            (64, 46): ('tc_sram', 23),
            (64, 512): ('tc_sram', 8),
            (128, 512): ('tc_sram', 8),
            (256, 32): ('tc_sram', 8),
            (16384, 512): ('tc_sram_simwrapper', 8),
        },
    )


def rename_memory_instances(path, output):
    if path.name != 'mempool_system.v':
        return path
    banks = set()
    cell = re.compile(r'^(\s*\S+\s+)\S*gen_l2_banks\[(\d+)\]\.l2_mem\.\S+(?=\s*\()')
    with path.open() as source, output.open('w') as dest:
        for line in source:
            match = cell.match(line) if 'gen_l2_banks[' in line else None
            if match:
                index = int(match[2])
                if index in banks:
                    raise ValueError(f'Duplicate L2 bank {index}')
                banks.add(index)
                line = f'{match[1]}l2_bank_{index}{line[match.end():]}'
            dest.write(line)
    if banks != set(range(16)):
        raise ValueError(f'Expected 16 L2 banks, found {sorted(banks)}')
    return output
