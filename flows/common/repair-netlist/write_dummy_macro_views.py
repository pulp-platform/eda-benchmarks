# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

import json
from pathlib import Path
import re
import sys


def write_macro_views(macros):
    if not macros:
        return

    liberty = [
        'library (ideal_macro_boundary) {',
        'delay_model : table_lookup;',
        'time_unit : "1ps";',
        'voltage_unit : "1V";',
        'current_unit : "1mA";',
        'capacitive_load_unit (1,ff);',
    ]
    lef = ['VERSION 5.8 ;', 'BUSBITCHARS "[]" ;', 'DIVIDERCHAR "/" ;']
    widths = {width for cell in macros.values() for _, _, width in cell['ports'] if width > 1}
    for width in sorted(widths):
        liberty.append(
            f'type (bus_{width}) {{ base_type : array; data_type : bit; '
            f'bit_width : {width}; bit_from : {width - 1}; bit_to : 0; downto : true; }}'
        )

    for master, data in macros.items():
        cell = re.sub(r'(?<!\\)([\[\]])', r'\\\1', master)
        ports = data['ports']
        clocks = {name for name, direction, width in ports
                  if direction == 'input' and width == 1 and name in ('clk_i', 'CLK', 'CLK_R', 'CLK_W')}
        liberty.extend((f'cell ("{cell}") {{', 'area : 0;'))
        lef.extend((f'MACRO {cell}', ' CLASS BLOCK ;', ' ORIGIN 0 0 ;', ' SIZE 0 BY 0 ;'))
        for name, direction, width in ports:
            if width > 1:
                liberty.append(f'bus ("{name}") {{ bus_type : bus_{width}; direction : {direction};')
            clock = name in clocks
            related_clock = min(clocks, default=None)
            if {'CLK_R', 'CLK_W'} <= clocks:
                reads = direction == 'output' or name.startswith(('RD', 'RADR')) or name == 'RE'
                related_clock = 'CLK_R' if reads else 'CLK_W'
            for bit in range(width):
                pin = name if width == 1 else f'{name}[{bit}]'
                liberty.append(f'pin ("{pin}") {{ direction : {direction};')
                if clock:
                    liberty.append('clock : true;')
                elif related_clock is not None:
                    if direction == 'output':
                        liberty.append(f'timing () {{ related_pin : "{related_clock}"; timing_type : rising_edge;')
                        for table in ('cell_rise', 'cell_fall', 'rise_transition', 'fall_transition'):
                            liberty.append(f'{table} (scalar) {{ values ("0"); }}')
                        liberty.append('}')
                    else:
                        for check in ('setup', 'hold'):
                            liberty.extend((
                                f'timing () {{ related_pin : "{related_clock}"; timing_type : {check}_rising;',
                                'rise_constraint (scalar) { values ("0"); }',
                                'fall_constraint (scalar) { values ("0"); }',
                                '}',
                            ))
                liberty.append('}')
                use = 'CLOCK' if clock else 'SIGNAL'
                lef.extend((f' PIN {pin}', f'  DIRECTION {direction.upper()} ;',
                            f'  USE {use} ;', f' END {pin}'))
            if width > 1:
                liberty.append('}')
        liberty.append('}')
        lef.append(f'END {cell}')

    Path('macros.lib').write_text('\n'.join([*liberty, '}', '']))
    Path('macros.lef').write_text('\n'.join([*lef, 'END LIBRARY', '']))


if __name__ == '__main__':
    metadata, = sys.argv[1:]
    write_macro_views(json.loads(Path(metadata).read_text()))
