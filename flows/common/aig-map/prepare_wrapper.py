# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

import argparse
import json
import re
from pathlib import Path

from boundary import write_metadata, write_network_stub, write_stubs, write_wrapper


def read_comb_aig(path):
    with path.open('rb') as stream:
        magic, maximum, inputs, latches, outputs, gates, *extras = stream.readline().split()
        maximum, inputs, latches, outputs, gates = map(int, (maximum, inputs, latches, outputs, gates))
        if magic != b'aig' or latches or maximum != inputs + gates or any(map(int, extras)):
            raise ValueError(f'{path}: expected a binary combinational AIG')
        literals = [int(stream.readline()) for _ in range(outputs)]
        if any(not 0 <= literal <= 2 * maximum + 1 for literal in literals):
            raise ValueError(f'{path}: AIG output literal is out of range')
        data = stream.read()
    end = 0
    for _ in range(2 * gates):
        while end < len(data) and data[end] >= 128:
            end += 1
        if end == len(data):
            raise ValueError(f'{path}: truncated AIGER gate data')
        end += 1
    input_names = [None] * inputs
    output_names = [None] * outputs
    for line in data[end:].splitlines():
        if line == b'c':
            break
        match = re.fullmatch(rb'([io])(\d+) (.+)', line)
        if match:
            names = input_names if match[1] == b'i' else output_names
            index = int(match[2])
            if index >= len(names) or names[index] is not None:
                raise ValueError(f'{path}: invalid or duplicate AIG symbol index {line!r}')
            names[index] = match[3].decode()
    if None in input_names or None in output_names:
        raise ValueError(f'{path}: re-export the AIG with a name for every input and output')
    return input_names, output_names, literals, gates, data[:end]


def write_comb_aig(path, inputs, outputs, gate_count, gates):
    with path.open('wb') as stream:
        stream.write(f'aig {len(inputs) + gate_count} {len(inputs)} 0 {len(outputs)} {gate_count}\n'.encode())
        for _, literal in outputs:
            stream.write(f'{literal}\n'.encode())
        stream.write(gates)
        for index, name in enumerate(inputs):
            stream.write(f'i{index} {name}\n'.encode())
        for index, (name, _) in enumerate(outputs):
            stream.write(f'o{index} {name}\n'.encode())


def prune_outputs(output, aig_path):
    input_names, output_names, literals, gate_count, gates = read_comb_aig(aig_path)
    removed_outputs = {}
    retained = {}
    for name, literal in zip(output_names, literals):
        variable, inverted = divmod(literal, 2)
        if variable == 0:
            removed_outputs[name] = f"1'b{literal}", None
        elif variable <= len(input_names):
            removed_outputs[name] = ('~' if inverted else ''), input_names[variable - 1]
        elif variable in retained:
            representative, representative_literal = retained[variable]
            inversion = '~' if literal != representative_literal else ''
            removed_outputs[name] = inversion, representative
        else:
            retained[variable] = name, literal

    outputs = list(retained.values())
    write_comb_aig(output / 'comb.aig', input_names, outputs, gate_count, gates)
    write_network_stub(output / 'comb_stub.v', input_names, [name for name, _ in outputs])
    return removed_outputs


def prepare_wrappers(source, output, work_dir, mode, modules):
    children = dict.fromkeys(modules)
    macros = {}
    for module in modules:
        work = work_dir / module
        work.mkdir()
        boundary = json.loads((source / f'{module}.json').read_text())
        if boundary['top'] != module:
            raise ValueError(f'Unexpected top in {module}.json')
        aig = source / f'{module}.aig'
        if mode != 'together':
            removed_outputs = prune_outputs(work, aig)
        else:
            (work / 'comb.aig').symlink_to(aig.absolute())
            removed_outputs = {}
        macros = write_wrapper(boundary, work, removed_outputs, children, macros)
        children[module] = tuple((name, port['direction'], len(port['bits']))
                                 for name, port in boundary['ports'].items())
    write_stubs(output, macros)
    write_metadata(output, macros)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('work_dir', type=Path)
    parser.add_argument('mode', choices=['separate', 'together', 'direct'])
    parser.add_argument('modules', nargs='+')
    args = parser.parse_args()
    prepare_wrappers(args.source, args.output, args.work_dir, args.mode, args.modules)
