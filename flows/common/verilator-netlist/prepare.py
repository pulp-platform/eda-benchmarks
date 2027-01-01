# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

import json
import os
from pathlib import Path
import runpy
import sys


def read_filelist(path):
    return [line.strip() for line in path.read_text().splitlines()
            if line.strip() and not line.lstrip().startswith(('#', '//'))]


def netlist_files(filelist):
    if not filelist.is_file():
        sys.exit(f'Missing netlist file list: {filelist}')
    files = [filelist.parent / entry for entry in read_filelist(filelist)]
    if not files:
        sys.exit(f'Empty netlist file list: {filelist}')
    for path in files:
        if not path.is_file() or not path.stat().st_size:
            sys.exit(f'Missing or empty netlist: {path}')
    return files


def read_metadata(results):
    names = ('blackboxes.json', 'blackbox-ports.tsv', 'blackbox-ports.json')
    path = next((results / name for name in names if (results / name).is_file()), None)
    if path is None:
        return {}
    if path.name == 'blackboxes.json':
        return json.loads(path.read_text())
    common = Path(__file__).resolve().parent.parent
    helpers = runpy.run_path(str(common / 'convert_blackbox_metadata.py'))
    reader = 'syn_metadata' if path.suffix == '.tsv' else 'yosys_metadata'
    return helpers[reader](path)


def main():
    variant, netlist_sim_dir, rtl_sim_dir, build = map(Path, sys.argv[1:])

    results = variant / os.environ['BENCH_TECH'] / 'results' / os.environ['NETLIST_SOURCE']
    netlists = netlist_files(results / 'filelist.f')

    hook_file = netlist_sim_dir / 'prepare.py'
    hooks = {}
    if hook_file.is_file():
        hooks = runpy.run_path(str(hook_file))

    sources = ['+define+PULP_BENCHMARK_POST_SYNTHESIS', '-CFLAGS -DPULP_BENCHMARK_POST_SYNTHESIS']
    sources.extend(read_filelist(netlist_sim_dir / 'filelist.f'))

    if 'generate_sram_wrappers' in hooks:
        rtl_sim = read_filelist(rtl_sim_dir / 'filelist.f')
        wrappers = build / 'sram_wrappers.sv'
        wrappers.write_text(hooks['generate_sram_wrappers'](rtl_sim, read_metadata(results)))
        sources.append(str(wrappers))

    for path in netlists:
        if 'rename_memory_instances' in hooks:
            path = hooks['rename_memory_instances'](path, build / path.name)
        sources.append(str(path))

    (build / 'netlist.f').write_text('\n'.join(sources) + '\n')


if __name__ == '__main__':
    main()
