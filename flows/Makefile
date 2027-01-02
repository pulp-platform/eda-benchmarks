# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

SHELL := /usr/bin/env bash
.SHELLFLAGS := -eu -o pipefail -c

YOSYS_COMMAND ?= yosys
ABC_COMMAND ?= yosys-abc
AIG_SOURCE ?=
AIG_OUTPUT ?=
export AIG_OPT_COMMANDS ?=
AIG_MAP_MODE ?= separate
NETLIST_SOURCE ?=
OPENROAD_COMMAND ?= openroad
YOSYS_SYNTH ?=
YOSYS_FULLY_FLATTEN ?= 0
YOSYS_BOOTH ?= 0
FUSEMACC ?= 1
SYN_ADDER ?=
SYN_MULTIPLIER ?=
SYN_RCA_THRESHOLD ?= 4
DESIGN ?=
INTRA_THREADS ?=
AST ?= 0
CHECK ?= 0
BLIF ?= 1
PROBES ?= 1
VERILATOR_COMMAND ?=
VERILATOR_MODE ?= all
ifeq ($(and $(filter 1,$(words $(VERILATOR_MODE))),$(filter all build run,$(VERILATOR_MODE))),)
$(error VERILATOR_MODE must be all, build, or run)
endif
TEST ?=
TESTCASE ?=
TIMEOUT ?= 0
SEED ?= 1
TECH ?=

include targets.mk
include testbenches.mk

SELECTED_DESIGNS := $(if $(DESIGN),$(filter $(TARGETS),$(DESIGN)),$(TARGETS))
TECHS := $(sort $(TECH))

# Synthesis environment and goals
elaborate_env = BENCH_INTRA_THREADS='$(INTRA_THREADS)' BENCH_AST='$(AST)' BENCH_PROBES='$(PROBES)' \
    BENCH_FULLY_FLATTEN='$(YOSYS_FULLY_FLATTEN)' YOSYS_COMMAND='$(YOSYS_COMMAND)'

yosys-aig_env = BENCH_INTRA_THREADS='$(INTRA_THREADS)' BENCH_FUSEMACC='$(FUSEMACC)' \
    BENCH_YOSYS_SYNTH='$(YOSYS_SYNTH)' BENCH_YOSYS_BOOTH='$(YOSYS_BOOTH)' \
    BENCH_PROBES='$(PROBES)' YOSYS_COMMAND='$(YOSYS_COMMAND)'
yosys_env = $(yosys-aig_env) BENCH_FULLY_FLATTEN='$(YOSYS_FULLY_FLATTEN)' \
    BENCH_CHECK='$(CHECK)' BENCH_BLIF='$(BLIF)'
syn-aig_env = BENCH_INTRA_THREADS='$(INTRA_THREADS)' BENCH_FUSEMACC='$(FUSEMACC)' BENCH_PROBES='$(PROBES)' \
    OPENROAD_COMMAND='$(OPENROAD_COMMAND)' BENCH_SYN_ADDER='$(SYN_ADDER)' \
    BENCH_SYN_MULTIPLIER='$(SYN_MULTIPLIER)' BENCH_SYN_RCA_THRESHOLD='$(SYN_RCA_THRESHOLD)'
syn_env = $(syn-aig_env)

aig-opt_env = AIG_SOURCE='$(AIG_SOURCE)' AIG_OUTPUT='$(AIG_OUTPUT)' ABC_COMMAND='$(ABC_COMMAND)'
aig-map_env = BENCH_INTRA_THREADS='$(INTRA_THREADS)' YOSYS_COMMAND='$(YOSYS_COMMAND)' ABC_COMMAND='$(ABC_COMMAND)' \
    AIG_SOURCE='$(AIG_SOURCE)' AIG_MAP_MODE='$(AIG_MAP_MODE)'
repair-netlist_env = BENCH_INTRA_THREADS='$(INTRA_THREADS)' OPENROAD_COMMAND='$(OPENROAD_COMMAND)' \
    NETLIST_SOURCE='$(NETLIST_SOURCE)'

ELABORATE_GOALS := $(addprefix elaborate-,$(TARGETS))
YOSYS_AIG_GOALS := $(addprefix yosys-aig-,$(TARGETS))
SYN_AIG_GOALS := $(addprefix syn-aig-,$(TARGETS))
AIG_OPT_GOALS := $(addprefix aig-opt-,$(TARGETS))

SYNTHESIS_FLOWS := yosys syn aig-map repair-netlist

# Verilator environment and goals
verilator-netlist_env = NETLIST_SOURCE='$(NETLIST_SOURCE)' YOSYS_COMMAND='$(YOSYS_COMMAND)'
verilator_env = TIMEOUT='$(TIMEOUT)'
verilator_build_env = $(verilator_env) BENCH_PROBES='$(PROBES)' \
    VERILATOR_COMMAND='$(VERILATOR_COMMAND)' BENCH_MAKE='$(MAKE)'
verilator_run_env = $(verilator_env) SEED='$(SEED)'

target_family = $(word 1,$(subst ., ,$(1)))
target_variant = $(word 2,$(subst ., ,$(1)))
target_dir = $(call target_family,$(1))/variants/$(call target_variant,$(1))
verilator_tests = $(notdir $(patsubst %/,%,$(dir $(wildcard $(call target_dir,$(1))/verilator/*/filelist.f))))
selected_verilator_tests = $(if $(TEST),$(filter $(TEST),$(call verilator_tests,$(1))),$(call verilator_tests,$(1)))
selected_verilator_testcases = \
    $(if $(TESTCASE),$(filter $(verilator_testcases_$(1)_$(2)),$(TESTCASE)),$(verilator_testcases_$(1)_$(2)))
SELECTED_VERILATOR_GOALS = $(foreach target,$(SELECTED_DESIGNS), \
    $(foreach test,$(call selected_verilator_tests,$(target)), \
        $(if $(call selected_verilator_testcases,$(target),$(test)), \
            $(if $(filter build,$(VERILATOR_MODE)),prepare-)$(target)-$(test))))

.PHONY: help list elaborate check-design-selection \
        yosys-aig syn-aig verilator verilator-netlist check-verilator-selection \
        $(YOSYS_AIG_GOALS) $(SYN_AIG_GOALS) $(ELABORATE_GOALS)

.PHONY: aig-opt $(AIG_OPT_GOALS)

help:
	@printf '%s\n' \
	  'Usage' \
	  '  make list          Show designs, supported technologies, and tests' \
	  '  make <flow> [DESIGN=<design.variant>] [-j<count>] [options]' \
	  '' \
	  'Elaboration and synthesis' \
	  '  make elaborate' \
	  '      [AST=0] [PROBES=1] [YOSYS_FULLY_FLATTEN=0]' \
	  '      [INTRA_THREADS=<count>] [YOSYS_COMMAND=yosys]' \
	  '' \
	  '  make yosys TECH=<technology>' \
	  '      [CHECK=0] [BLIF=1] [PROBES=1] [YOSYS_FULLY_FLATTEN=0]' \
	  '      [YOSYS_SYNTH=""] [FUSEMACC=1] [YOSYS_BOOTH=0]' \
	  '      [INTRA_THREADS=<count>] [YOSYS_COMMAND=yosys]' \
	  '' \
	  '  make syn TECH=<technology>' \
	  '      [SYN_ADDER=han_carlson] [SYN_MULTIPLIER=wallace] [SYN_RCA_THRESHOLD=4]' \
	  '      [FUSEMACC=1] [PROBES=1] [INTRA_THREADS=1] [OPENROAD_COMMAND=openroad]' \
	  '' \
	  'AIG export, optimization, and mapping' \
	  '  make yosys-aig' \
	  '      [YOSYS_SYNTH=""] [FUSEMACC=1] [YOSYS_BOOTH=0] [PROBES=1]' \
	  '      [INTRA_THREADS=<count>] [YOSYS_COMMAND=yosys]' \
	  '' \
	  '  make syn-aig' \
	  '      [SYN_ADDER=han_carlson] [SYN_MULTIPLIER=wallace] [SYN_RCA_THRESHOLD=4]' \
	  '      [FUSEMACC=1] [PROBES=1] [INTRA_THREADS=1] [OPENROAD_COMMAND=openroad]' \
	  '' \
	  '  make aig-opt AIG_SOURCE=<directory>' \
	  '      [AIG_OUTPUT=<directory>] [AIG_OPT_COMMANDS=<commands>] [ABC_COMMAND=yosys-abc]' \
	  '' \
	  '  make aig-map TECH=<technology> AIG_SOURCE=<directory>' \
	  '      [AIG_MAP_MODE=separate] [YOSYS_COMMAND=yosys] [ABC_COMMAND=yosys-abc]' \
	  '' \
	  'Netlist repair' \
	  '  make repair-netlist TECH=<technology> NETLIST_SOURCE=<directory>' \
	  '      [INTRA_THREADS=1] [OPENROAD_COMMAND=openroad]' \
	  '' \
	  'Simulation' \
	  '  make verilator [PROBES=1]' \
	  '  make verilator-netlist TECH=<technology> NETLIST_SOURCE=<directory>' \
	  '      [PROBES=1] [YOSYS_COMMAND=yosys]' \
	  '' \
	  '  Shared simulation options' \
	  '      [TEST=<test>] [TESTCASE=<testcase>] [TIMEOUT=0] [SEED=1]' \
	  '      [VERILATOR_MODE=all] [VERILATOR_COMMAND=<path>]'

list: yosys_techs = $(patsubst technologies/%/yosys/setup.tcl,%,$(wildcard technologies/*/yosys/setup.tcl))
list: syn_techs = $(patsubst technologies/%/syn/setup.tcl,%,$(wildcard technologies/*/syn/setup.tcl))
list: openroad_techs = $(patsubst technologies/%/openroad/setup.tcl,%,$(wildcard technologies/*/openroad/setup.tcl))
list: netlist_sim_techs = $(patsubst technologies/%/yosys/derive_functional_models.tcl,%, \
    $(wildcard technologies/*/yosys/derive_functional_models.tcl))
list:
	@printf '%-32s %-43s %-16s %-16s %-43s %s\n' DESIGN YOSYS/AIG-MAP SYN OPENROAD VERILATOR-NETLIST TESTS
	@$(foreach target,$(TARGETS),printf '%-32s %-43s %-16s %-16s %-43s %s\n' '$(target)' \
	  '$(or $(yosys_techs),-)' '$(or $(syn_techs),-)' '$(or $(openroad_techs),-)' \
	  '$(or $(netlist_sim_techs),-)' '$(or $(call verilator_tests,$(target)),-)';)

elaborate: $(if $(DESIGN),elaborate-$(DESIGN),$(ELABORATE_GOALS))

yosys-aig: check-design-selection $(addprefix yosys-aig-,$(SELECTED_DESIGNS))
syn-aig: check-design-selection $(addprefix syn-aig-,$(SELECTED_DESIGNS))

aig-opt: check-design-selection $(addprefix aig-opt-,$(SELECTED_DESIGNS))

$(AIG_OPT_GOALS): aig-opt-%: | check-design-selection
	@BENCH_DESIGN='$*' $(aig-opt_env) ./common/aig-opt.sh

.PHONY: check-tech-selection
check-tech-selection: check-design-selection
	@if [[ -z '$(TECHS)' ]]; then \
	  printf 'Set TECH to select a technology.\n' >&2; exit 2; \
	fi

define declare_synthesis_flow
.PHONY: $(1)
$(1): check-tech-selection $(addprefix $(1)-,$(SELECTED_DESIGNS))
endef

define declare_synthesis_design
.PHONY: $(1)-$(2)
$(1)-$(2): $(addprefix $(1)-$(2)-,$(TECHS)) | check-tech-selection
endef

define declare_synthesis_job
.PHONY: $(1)-$(2)-$(3)
$(1)-$(2)-$(3): | check-tech-selection
	@BENCH_DESIGN='$(2)' BENCH_TOP='$($(2).TOP)' BENCH_TECH='$(3)' \
	 $($(1)_env) ./common/$(1).sh
endef

$(foreach flow,$(SYNTHESIS_FLOWS),$(eval $(call declare_synthesis_flow,$(flow))))
$(foreach flow,$(SYNTHESIS_FLOWS), \
    $(foreach target,$(TARGETS), \
        $(eval $(call declare_synthesis_design,$(flow),$(target)))))
$(foreach flow,$(SYNTHESIS_FLOWS), \
    $(foreach target,$(TARGETS), \
        $(foreach tech,$(TECHS), \
            $(eval $(call declare_synthesis_job,$(flow),$(target),$(tech))))))

check-design-selection:
	@if [[ -n '$(filter-out $(TARGETS),$(DESIGN))' ]]; then \
	  printf 'Unknown design: %s\n' '$(filter-out $(TARGETS),$(DESIGN))' >&2; exit 2; \
	fi

$(YOSYS_AIG_GOALS): yosys-aig-%: | check-design-selection
	@BENCH_DESIGN='$*' BENCH_TOP='$($*.TOP)' $(yosys-aig_env) ./common/yosys-aig.sh

$(SYN_AIG_GOALS): syn-aig-%: | check-design-selection
	@BENCH_DESIGN='$*' BENCH_TOP='$($*.TOP)' $(syn-aig_env) ./common/syn-aig.sh

check-verilator-selection: check-design-selection
	@if [[ -z '$(strip $(SELECTED_VERILATOR_GOALS))' ]]; then \
	  printf 'No Verilator tests match DESIGN=%s TEST=%s TESTCASE=%s. Run make list.\n' '$(DESIGN)' '$(TEST)' '$(TESTCASE)' >&2; exit 2; \
	fi

ifneq ($(filter verilator verilator-%,$(MAKECMDGOALS)),)
MAKEFLAGS += --keep-going
endif

define declare_verilator_testcase
.PHONY: $(3)-$(1)-$(2)-$(5)
$(3)-$(1)-$(2)-$(5): $(3)-prepare-$(1)-$(2)
	@BENCH_TOP='$($(1).$(2).TOP)' $(if $(4),BENCH_TECH='$(4)' $(verilator-netlist_env)) \
	 $(verilator_run_env) ./common/verilator$(if $(4),-netlist).sh run '$(1)' '$(2)' '$(5)'
endef

define discover_verilator_testcases
verilator_testcases_$(1)_$(2) := $$(shell ./common/verilator.sh list '$(1)' '$(2)' || printf ' @error')
$$(if $$(filter @error,$$(verilator_testcases_$(1)_$(2))),$$(error Invalid testcase list for $(1)/$(2)))
endef

define declare_verilator_rule
.PHONY: $(3)-$(1)-$(2) $(3)-prepare-$(1)-$(2)
$(3)-prepare-$(1)-$(2): | check-verilator-selection $(if $(4),check-tech-selection)
	+@BENCH_TOP='$($(1).$(2).TOP)' $(if $(4),BENCH_TECH='$(4)' $(verilator-netlist_env)) \
	 $(verilator_build_env) ./common/verilator$(if $(4),-netlist).sh \
	   $(if $(filter run,$(VERILATOR_MODE)),check,build) '$(1)' '$(2)'
$(3)-$(1)-$(2): $$(foreach testcase,$$(call selected_verilator_testcases,$(1),$(2)),$(3)-$(1)-$(2)-$$(testcase))
	@printf 'PASS: %s/%s\n' '$(1)' '$(2)'
$$(foreach testcase,$$(verilator_testcases_$(1)_$(2)), \
    $$(eval $$(call declare_verilator_testcase,$(1),$(2),$(3),$(4),$$(testcase))))
endef

$(foreach target,$(TARGETS), \
    $(foreach test,$(call verilator_tests,$(target)), \
        $(eval $(call discover_verilator_testcases,$(target),$(test))) \
        $(eval $(call declare_verilator_rule,$(target),$(test),verilator)) \
        $(foreach tech,$(TECHS), \
            $(eval $(call declare_verilator_rule,$(target),$(test),verilator-netlist-$(tech),$(tech))))))

verilator: check-verilator-selection $(addprefix verilator-,$(SELECTED_VERILATOR_GOALS))
verilator-netlist: check-tech-selection check-verilator-selection \
    $(foreach tech,$(TECHS),$(addprefix verilator-netlist-$(tech)-,$(SELECTED_VERILATOR_GOALS)))

$(ELABORATE_GOALS): elaborate-%:
	@if [[ '$(AST)' != 0 && '$(AST)' != 1 ]]; then \
	  printf 'AST must be 0 or 1: %s\n' '$(AST)' >&2; \
	  exit 2; \
	fi
	@printf '\n===== %s =====\n' '$*'
	@BENCH_TOP='$($*.TOP)' $(elaborate_env) ./common/elaborate.sh '$*'
	@printf 'PASS: %s\n' '$*'
