#!/usr/bin/env python3
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

import re
import sys
from pathlib import Path


def clock_stage(match):
    output, source = match.groups()
    return (
        f"reg nb_{output};\n"
        f"    always @({source}) nb_{output} <= {source};\n"
        f"    assign {output} = nb_{output};"
    )


def replace_ram_clock_delays(path):
    source, count = re.subn(
        r"assign #(?:1|0\.1) (\w+clk_d\w+) = (\w+);", clock_stage, path.read_text()
    )
    if count != 11:
        raise SystemExit(f"Expected 11 delayed RAM clock assignments in {path}, found {count}")
    path.write_text("// Modified by the PULP benchmark suite.\n" + source)


if __name__ == "__main__":
    for argument in sys.argv[1:]:
        replace_ram_clock_delays(Path(argument))
