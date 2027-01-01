# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

import json
import re


def boundary_wrapper_parts(boundary, removed_outputs, children, known_macros):
    aig_to_top_port = {}
    ports, lines = [], []
    for name in boundary['port_order']:
        port = boundary['ports'][name]
        direction = port['direction']
        if direction not in ('input', 'output'):
            raise ValueError(f'Unsupported AIG port direction {direction}')
        left, right = port['left'], port['right']
        signed = ' signed' if port.get('signed') else ''
        ports.append(f'{direction} wire{signed} [{left}:{right}] {ident(name)}')
        step = 1 if left >= right else -1
        for position, bit in enumerate(port['bits']):
            signal = ident(name) + f'[{right + step * position}]'
            if isinstance(bit, str):
                aig_to_top_port[bit] = signal
            else:
                lines.append(f"assign {signal} = 1'b{bit['constant']};")

    input_tieoffs = boundary.get('input_tieoffs', {})
    internal_ports = set(input_tieoffs) | set(boundary.get('unused_outputs', []))
    for symbol, value in input_tieoffs.items():
        lines.append(f"assign {internal_wire_name(symbol)} = 1'b{value};")

    macros = known_macros.copy()
    stubs = {}
    for number, cell in enumerate(boundary['cells']):
        cell_type = cell['type']
        kind = cell['kind']
        if kind not in ('sequential', 'opaque'):
            raise ValueError(f'Unsupported AIG boundary cell kind {kind}')
        pins, schema, params = [], [], []
        for name, pin in cell['pins'].items():
            direction = pin['direction']
            bits = []
            for bit in reversed(pin['bits']):
                if isinstance(bit, str):
                    if bit not in aig_to_top_port:
                        internal_ports.add(bit)
                    prefix, representative = '', bit
                    if kind == 'sequential' and direction == 'input':
                        prefix, representative = removed_outputs.get(bit, ('', bit))
                    if representative is None:
                        bits.append(prefix)
                    else:
                        signal = (aig_to_top_port.get(representative)
                                  or internal_wire_name(representative))
                        bits.append(prefix + signal)
                else:
                    bits.append(f"1'b{bit['constant']}")
            pins.append(f'.{ident(name)}({{{", ".join(bits)}}})')
            schema.append((name, direction, len(bits)))
        if kind == 'opaque':
            if cell_type in children:
                child = children[cell_type]
                if child is None:
                    raise ValueError(f'{cell_type} must precede {boundary["top"]} in modules.txt')
                if not set(schema).issubset(child):
                    raise ValueError(f'Incompatible pins for {cell_type} in {boundary["top"]}')
                stubs[cell_type, child] = cell_type
            else:
                key = cell_type, tuple(sorted(schema))
                cell_type = macros.setdefault(key, f'opaque_{len(macros)}')
                stubs[key] = cell_type
        else:
            for name, value in cell.get('parameters', {}).items():
                if not isinstance(value, str) or not re.fullmatch('[01xz]+', value, re.I):
                    raise ValueError(f'Invalid parameter {name} on AIG boundary cell {cell_type}')
                params.append(f".{ident(name)}({len(value)}'b{value})")
        parameter = ' #(' + ', '.join(params) + ')' if params else ''
        instance = cell.get('name') or f'cell_{number}'
        lines.append(f'{ident(cell_type)}{parameter} {ident(instance)}({", ".join(pins)});')
    return ports, lines, stubs, macros, aig_to_top_port, internal_ports


def ident(name):
    if not name or any(char.isspace() for char in name):
        raise ValueError(f"Unsupported Verilog identifier {name!r}")
    return name if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_$]*', name) else '\\' + name + ' '


def write_network_stub(path, input_names, output_names):
    ports = ',\n'.join(f'{direction} {ident(name)}'
                       for direction, names in (('input', input_names), ('output', output_names))
                       for name in names)
    path.write_text(f'module comb({ports}); endmodule\n')


def internal_wire_name(name):
    return ident('internal_' + name)


def wrapper_wires(aig_to_top_port, internal_ports, removed_outputs):
    wires = []
    pins = [f'.{ident(name)}({signal})' for name, signal in aig_to_top_port.items()
            if name not in removed_outputs]
    for name in sorted(internal_ports):
        signal = internal_wire_name(name)
        wires.append(f'wire {signal};')
        if name not in removed_outputs:
            pins.append(f'.{ident(name)}({signal})')
    return wires, pins


def write_stubs(output, stubs):
    declarations = []
    for (_, schema), name in stubs.items():
        ports = ', '.join(f'{direction} wire [{width - 1}:0] {ident(pin)}'
                          for pin, direction, width in schema)
        declarations.append(f'module {name}({ports}); endmodule')
    (output / 'blackboxes.v').write_text('\n'.join(declarations) + '\n')


def write_metadata(output, macros):
    (output / 'blackboxes.json').write_text(json.dumps({
        name: {'type': cell_type, 'ports': schema}
        for (cell_type, schema), name in macros.items()
    }, indent=2) + '\n')


def write_wrapper(boundary, output, removed_outputs, children, macros):
    top = boundary['top']
    ports, body, stubs, macros, aig_to_top_port, internal_ports = boundary_wrapper_parts(
        boundary, removed_outputs, children, macros)
    wires, pins = wrapper_wires(aig_to_top_port, internal_ports, removed_outputs)
    for name, (prefix, representative) in removed_outputs.items():
        target = aig_to_top_port.get(name) or internal_wire_name(name)
        value = prefix
        if representative is not None:
            value += aig_to_top_port.get(representative) or internal_wire_name(representative)
        body.append(f'assign {target} = {value};')
    port_list = ',\n'.join(ports)
    core = f'comb u_comb({", ".join(pins)});'
    lines = [f'module {ident(top)}({port_list});', *wires, core, *body, 'endmodule']
    (output / 'wrapper.v').write_text('\n'.join(lines) + '\n')
    write_stubs(output, stubs)
    return macros
