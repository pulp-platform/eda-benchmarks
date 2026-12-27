// Copyright (c) 2026 ETH Zurich and University of Bologna.
// SPDX-License-Identifier: Apache-2.0

#include "kernel/yosys.h"
#include "kernel/macc.h"
#include "booth-rows.h"

USING_YOSYS_NAMESPACE
PRIVATE_NAMESPACE_BEGIN

void append_booth_rows(Module *module, Macc &macc, const Macc::term_t &term, int width)
{
	SigSpec a = term.in_a;
	SigSpec b = term.in_b;

	int operand_width = std::max(GetSize(a), GetSize(b));
	operand_width += operand_width % 2;
	a.extend_u0(operand_width, term.is_signed);
	b.extend_u0(operand_width, term.is_signed);

	BoothRowGenerator generator{module};
	const int product_width = 2 * operand_width;
	const SigSpec product_shape(State::S0, product_width);
	for (const auto &row : generator.CreateBoothMult(module, a, b, product_shape, term.is_signed))
		macc.terms.push_back({row.extract(0, std::min(width, product_width)), {}, false, term.do_subtract});

	if (width > product_width) {
		SigSpec correction(State::S0, product_width);
		correction.append(SigSpec(State::S1, term.do_subtract ? 1 : width - product_width));
		macc.terms.push_back({correction, {}, false, false});
	}
}

struct AlumaccBoothPass : public Pass {
	AlumaccBoothPass() : Pass("alumacc-booth", "fuse multiply-accumulates with radix-4 Booth encoding") {}

	void help() override
	{
		log("\n");
		log("    alumacc-booth\n");
		log("Encode products with both operands at least 4 bits and a MACC output\n");
		log("of at least 8 bits, matching the native booth pass width cutoff.\n");
		log("Run the native booth pass on remaining multipliers.\n");
		log("\n");
	}

	void execute(std::vector<std::string> args, Design *design) override
	{
		log_header(design, "Executing ALUMACC-BOOTH pass.\n");
		extra_args(args, 1, design, false);
		Pass::call_on_selection(design, RTLIL::Selection::FullSelection(design), "alumacc");

		int mapped = 0;
		for (auto module : design->modules()) {
			if (module->get_blackbox_attribute())
				continue;
			std::vector<Cell *> candidates;
			for (auto cell : module->cells())
				if (cell->type.in(ID($macc), ID($macc_v2)))
					candidates.push_back(cell);

			for (auto cell : candidates) {
				const int width = GetSize(cell->getPort(ID::Y));
				if (width < 8)
					continue;
				Macc original;
				original.from_cell(cell);
				const auto booth_eligible = [](const Macc::term_t &term) {
					return GetSize(term.in_a) >= 4 && GetSize(term.in_b) >= 4;
				};
				if (std::none_of(original.terms.begin(), original.terms.end(),
						booth_eligible))
					continue;

				Macc replacement;
				for (const auto &term : original.terms) {
					if (booth_eligible(term))
						append_booth_rows(module, replacement, term, width);
					else
						replacement.terms.push_back(term);
				}

				cell->unsetPort(ID::A);
				cell->unsetPort(ID::B);
				cell->unsetPort(ID::C);
				cell->parameters.clear();
				replacement.to_cell(cell);
				cell->setParam(ID::Y_WIDTH, width);
				++mapped;
			}
		}

		log("Booth-encoded products in %d MACC cells.\n", mapped);
		Pass::call_on_selection(design, RTLIL::Selection::FullSelection(design), "booth");
	}
} AlumaccBoothPass;

PRIVATE_NAMESPACE_END
