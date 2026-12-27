# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

import json
from pathlib import Path
import sys


def yosys_metadata(path):
    modules = json.loads(path.read_text())['modules']
    return {
        name: {'type': name, 'ports': [
            [pin, port['direction'], len(port['bits'])]
            for pin, port in module['ports'].items()
        ]}
        for name, module in modules.items()
    }


def syn_metadata(path):
    masters = {}
    for line in path.read_text().splitlines():
        master, pin, direction = line.split('\t')
        port, separator, bit = pin.rpartition('[')
        if separator and bit.endswith(']') and bit[:-1].isdigit():
            width = int(bit[:-1]) + 1
        else:
            port, width = pin, 1
        pins = masters.setdefault(master, {})
        pins[port, direction] = max(width, pins.get((port, direction), 0))
    return {
        name: {'type': name, 'ports': [
            [port, direction, width] for (port, direction), width in pins.items()
        ]}
        for name, pins in masters.items()
    }


if __name__ == '__main__':
    tool, source, output = sys.argv[1:]
    path = Path(source)
    metadata = {'yosys': yosys_metadata, 'syn': syn_metadata}[tool](path)
    Path(output).write_text(json.dumps(metadata, indent=2) + '\n')
