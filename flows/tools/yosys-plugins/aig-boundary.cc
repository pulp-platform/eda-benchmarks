// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

#include "kernel/yosys.h"
#include "kernel/celltypes.h"
#include "kernel/json.h"

#include <fstream>

USING_YOSYS_NAMESPACE
PRIVATE_NAMESPACE_BEGIN

std::string name_of(RTLIL::Design *design, RTLIL::IdString id)
{
#ifdef YOSYS_TWINE_H
    return design->twines().unescaped_str(id);
#else
    return RTLIL::unescape_id(id);
#endif
}

RTLIL::IdString boundary_id(RTLIL::Design *design, int index)
{
    auto name = RTLIL::escape_id("__bench_aig_" + std::to_string(index));
#ifdef YOSYS_TWINE_H
    return design->twines().add(name);
#else
    return name;
#endif
}

Json::object encode_constants(RTLIL::Design *design, const dict<RTLIL::IdString, RTLIL::Const> &values)
{
    Json::object result;
    for (const auto &entry : values) {
        const auto &value = entry.second;
        result[name_of(design, entry.first)] = value.flags & RTLIL::CONST_FLAG_STRING
            ? value.decode_string() : value.as_string();
    }
    return result;
}

Json::array aig_symbols(RTLIL::Design *design, const RTLIL::Wire *wire)
{
    Json::array symbols;
    const auto name = name_of(design, wire->name);
    for (int bit = 0; bit < wire->width; ++bit)
        symbols.emplace_back(wire->width == 1 ? name : name + "[" + std::to_string(bit) + "]");
    return symbols;
}

struct BenchAigBoundaryPass : Pass
{
    BenchAigBoundaryPass() : Pass("bench_aig_boundary", "cut state and opaque cell pins for AIG export") {}

    void help() override
    {
        log("    bench_aig_boundary <output.json>\n");
        log("\n");
        log("Expose state and black-box pins on a flattened top module after aigmap.\n");
        log("Write the original cells and their AIG port names to the specified JSON file.\n");
    }

    void execute(std::vector<std::string> args, RTLIL::Design *design) override
    {
        if (args.size() != 2)
            log_cmd_error("Expected a boundary JSON output path.\n");

        auto *module = design->top_module();
        if (!module)
            log_cmd_error("A top module is required for AIG export.\n");

        CellTypes cell_types(design);
        CellTypes ff_types;
        ff_types.setup_internals_ff();
        ff_types.setup_stdcells_mem();
        Json::object ports;
        Json::array port_order, boundary_cells;
        for (auto port : module->ports) {
            auto *wire = module->wire(port);
            const int low = wire->start_offset, high = low + wire->width - 1;
            port_order.emplace_back(name_of(design, port));
            ports[name_of(design, port)] = Json::object{
                {"direction", wire->port_input ? (wire->port_output ? "inout" : "input") : "output"},
                {"left", wire->upto ? low : high},
                {"right", wire->upto ? high : low},
                {"signed", wire->is_signed},
                {"bits", aig_symbols(design, wire)},
            };
        }

        int next_port = 0;
        int port_id = GetSize(module->ports);
        std::vector<RTLIL::Cell *> removed;
        for (auto *cell : module->cells()) {
            if (cell->type.in(ID($_AND_), ID($_NOT_)))
                continue;
            removed.push_back(cell);
            if (cell->type == ID($scopeinfo))
                continue;
            auto *definition = design->module(cell->type);
            bool opaque = definition && definition->get_bool_attribute(ID::blackbox);
            if (!opaque && !ff_types.cell_known(cell->type))
                log_cmd_error("Unsupported AIG cell %s of type %s.\n",
                    name_of(design, cell->name).c_str(), name_of(design, cell->type).c_str());

            Json::object pins;
            for (const auto &entry : cell->connections()) {
                auto pin = entry.first;
                const auto &signal = entry.second;
                auto pin_name = name_of(design, pin);
                bool input = cell_types.cell_input(cell->type, pin);
                bool output = cell_types.cell_output(cell->type, pin);
                if (input == output)
                    log_cmd_error("Unsupported boundary pin %s.%s.\n", name_of(design, cell->name).c_str(), pin_name.c_str());
                if (signal.empty())
                    continue;

                RTLIL::IdString port_name;
                do {
                    port_name = boundary_id(design, next_port++);
                } while (module->wire(port_name));
                auto *port = module->addWire(port_name, GetSize(signal));
                port->port_id = ++port_id;
                port->port_input = output;
                port->port_output = input;
                if (input)
                    module->connect(port, signal);
                else
                    module->connect(signal, port);
                pins[pin_name] = Json::object{
                    {"direction", input ? "input" : "output"},
                    {"bits", aig_symbols(design, port)},
                };
            }
            Json::object record{
                {"kind", opaque ? "opaque" : "sequential"},
                {"type", name_of(design, cell->type)},
                {"pins", std::move(pins)},
            };
            if (opaque)
                record["name"] = name_of(design, cell->name);
            else if (!cell->parameters.empty())
                record["parameters"] = encode_constants(design, cell->parameters);
            boundary_cells.push_back(std::move(record));
        }
        for (auto *cell : removed)
            module->remove(cell);
        module->fixup_ports();

        std::ofstream out(args[1]);
        out << Json(Json::object{
            {"top", name_of(design, module->name)},
            {"ports", std::move(ports)},
            {"port_order", std::move(port_order)},
            {"cells", std::move(boundary_cells)},
        }).dump() << '\n';
        out.close();
        if (!out)
            log_cmd_error("Cannot write AIG boundary metadata to %s.\n", args[1].c_str());
    }
} BenchAigBoundaryPass;

PRIVATE_NAMESPACE_END
