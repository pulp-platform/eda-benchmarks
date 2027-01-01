# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0
from pathlib import Path


def generate_sram_wrappers(rtl_sim, macros):
    models = {Path(entry).stem for entry in rtl_sim if '/rams/verilator/' in entry}
    if not macros:
        raise ValueError('Missing NVDLA memory metadata')
    wrappers = []
    for name, macro in macros.items():
        model = macro['type'].split('$')[0]
        if model not in models:
            raise ValueError(f'No NVDLA model for {model}')
        if name == model:
            continue
        pins = []
        for pin, direction, width in macro['ports']:
            if width != 1:
                raise ValueError(f'Expected scalar pin {name}.{pin}')
            pins.append(f'{direction} wire {pin}')
        wrappers.append(f'module \\{name} ({", ".join(pins)});\n  {model} ram (.*);\nendmodule\n')
    return ''.join(wrappers)
