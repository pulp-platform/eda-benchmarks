# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0


def generate_tc_sram_wrappers(macros, *, ports, latency, srams):
    if not macros:
        raise ValueError('The selected test requires SRAM port metadata')
    wrappers = []
    for name, macro in macros.items():
        if macro['type'].split('$')[0] != 'tc_sram_blackbox':
            raise ValueError(f'Unsupported memory type {name}')
        pins = {pin: width for pin, _, width in macro['ports']}

        data_width = pins['wdata_i'] // ports
        addr_width = pins['addr_i'] // ports
        words = 1 << addr_width

        if (words, data_width) not in srams:
            raise ValueError(f'No SRAM configuration for {name} ({words} x {data_width})')
        module, byte_width = srams[words, data_width]
        enables = (data_width + byte_width - 1) // byte_width
        expected = {
            'clk_i': 1, 'rst_ni': 1, 'req_i': ports, 'we_i': ports,
            'addr_i': addr_width * ports, 'be_i': enables * ports,
            'wdata_i': data_width * ports, 'rdata_o': data_width * ports,
        }
        if pins != expected:
            raise ValueError(f'Unexpected ports for {name}: {pins}')
        decl = ',\n  '.join(f'{direction} wire [{width - 1}:0] {pin}'
                            for pin, direction, width in macro['ports'])
        wrappers.append(f'''module \\{name} (
  {decl}
);
  {module} #(.NumWords({words}), .DataWidth({data_width}), .ByteWidth({byte_width}),
            .NumPorts({ports}), .Latency({latency})) ram (.*);
endmodule
''')
    return ''.join(wrappers)
