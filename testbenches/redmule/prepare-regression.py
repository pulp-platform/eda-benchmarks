# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0
from pathlib import Path
import re
import shutil
import subprocess
import sys

import yaml

here = Path(__file__).resolve().parent
source, toolchain = map(Path, sys.argv[1:])
build, data = source, here / 'data/redmule_tb'
cases = yaml.safe_load((source / 'scripts/regression.yml').read_text())['redmule_regression']
prepared = []
for name, case in cases.items():
    if name.endswith(('_REORD', '_STALL_WR')):
        continue
    match = re.fullmatch(r'M(\d+)_N(\d+)_K(\d+)(?:_MATMUL|_W_OFFSET(\d+))?', name)
    if match is None:
        raise ValueError(f'Unrecognized upstream case: {name}')
    m, n, k, offset = match.groups()
    if int(n) % 2 or int(k) % 2 or int(offset or 0) % 2:
        continue
    op = 'matmul' if name.endswith('_MATMUL') else 'gemm'
    dims = [f'M={m}', f'N={n}', f'K={k}']
    args = ([f'OP={op}'] if op == 'matmul' else []) + dims
    shape = f'{op}_FP16_{m}x{n}x{k}'
    if offset:
        args.append(f'WColsOffset={offset}')
        shape += f'_w_cols_offset_{offset}'
    golden = case['command'].split(' && ')[0]
    if golden.split() != ['make', 'golden', *args]:
        raise ValueError(f'Unrecognized upstream generator: {golden}')
    subprocess.run(['make', '-C', str(build / 'golden-model'), op, *dims,
                    f'SW={build}/sw/inc/{shape}', f'PENV={here}/.venv'], check=True)
    subprocess.run(['make', '-C', str(build), '-B', 'sw-build', *args,
                    'REDMULE_COMPLEX=0', 'XTEN=imc_zicsr',
                    f'CC={toolchain}/bin/riscv32-unknown-elf-gcc',
                    f'LD={toolchain}/bin/riscv32-unknown-elf-gcc',
                    f'OBJDUMP={toolchain}/bin/riscv32-unknown-elf-objdump',
                    f'OBJCOPY={toolchain}/bin/riscv32-unknown-elf-objcopy',
                    f'PYTHON={here}/.venv/bin/python'], check=True)
    destination = data / name
    destination.mkdir(parents=True, exist_ok=True)
    for kind in ('instr', 'data'):
        shutil.copy2(build / 'sw/build' / shape / f'stim_{kind}.txt', destination)
    (destination / 'run.args').write_text(''.join(
        f'+STIM_{kind.upper()}=${{DATA_DIR}}/{name}/stim_{kind}.txt\n'
        for kind in ('instr', 'data')))
    prepared.append(name)
(data / 'testcases.txt').write_text(''.join(f'{name}\n' for name in prepared))
print(f'Prepared {len(prepared)} RedMulE regression cases')
