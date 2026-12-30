# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

SHELL := /usr/bin/env bash
.SHELLFLAGS := -eu -o pipefail -c

YOSYS_COMMAND ?= yosys
ABC_COMMAND ?= yosys-abc
AIG_SOURCE ?=
AIG_OUTPUT ?=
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
PROBES ?= 0
ifneq ($(PROBES),0)
ifneq ($(PROBES),1)
$(error PROBES must be 0 or 1)
endif
endif
export BENCH_PROBES := $(PROBES)
VERILATOR_COMMAND ?=
VERILATOR_MODE ?= all
ifeq ($(filter $(VERILATOR_MODE),all build run),)
$(error VERILATOR_MODE must be all, build, or run)
endif
TEST ?=
TESTCASE ?=
TIMEOUT ?= 0
SEED ?= 1

include targets.mk
include testbenches.mk

target_family = $(word 1,$(subst ., ,$(1)))
target_variant = $(word 2,$(subst ., ,$(1)))
target_dir = $(call target_family,$(1))/variants/$(call target_variant,$(1))
TECH ?=

ELABORATE_GOALS := $(addprefix elaborate-,$(TARGETS))
SELECTED_DESIGNS := $(if $(DESIGN),$(DESIGN),$(TARGETS))
SELECTED_FLOW_DESIGNS := $(filter $(TARGETS),$(SELECTED_DESIGNS))
YOSYS_AIG_GOALS := $(addprefix yosys-aig-,$(TARGETS))
SYN_AIG_GOALS := $(addprefix syn-aig-,$(TARGETS))
AIG_OPT_GOALS := $(addprefix aig-opt-,$(TARGETS))

SYNTHESIS_FLOWS := yosys syn aig-map repair-netlist
tech_setup_flow = $(if $(filter aig-map,$(1)),yosys,$(if $(filter repair-netlist,$(1)),openroad,$(1)))
flow_techs = $(sort $(patsubst technologies/%/$(call tech_setup_flow,$(1))/setup.tcl,%, \
    $(wildcard technologies/*/$(call tech_setup_flow,$(1))/setup.tcl)))
selected_techs = $(if $(TECH),$(filter $(TECH),$(call flow_techs,$(1))),$(call flow_techs,$(1)))

yosys_env = BENCH_FULLY_FLATTEN='$(YOSYS_FULLY_FLATTEN)' BENCH_FUSEMACC='$(FUSEMACC)' \
    BENCH_YOSYS_SYNTH='$(YOSYS_SYNTH)' BENCH_YOSYS_BOOTH='$(YOSYS_BOOTH)' \
    BENCH_CHECK='$(CHECK)' BENCH_BLIF='$(BLIF)' \
    YOSYS_COMMAND='$(YOSYS_COMMAND)'
aig-map_env = YOSYS_COMMAND='$(YOSYS_COMMAND)' ABC_COMMAND='$(ABC_COMMAND)' \
    AIG_SOURCE='$(AIG_SOURCE)' AIG_MAP_MODE='$(AIG_MAP_MODE)'
repair-netlist_env = OPENROAD_COMMAND='$(OPENROAD_COMMAND)' NETLIST_SOURCE='$(NETLIST_SOURCE)'
syn_env = BENCH_FUSEMACC='$(FUSEMACC)' \
    OPENROAD_COMMAND='$(OPENROAD_COMMAND)' BENCH_SYN_ADDER='$(SYN_ADDER)' \
    BENCH_SYN_MULTIPLIER='$(SYN_MULTIPLIER)' BENCH_SYN_RCA_THRESHOLD='$(SYN_RCA_THRESHOLD)'

verilator_tests = $(notdir $(patsubst %/,%,$(dir $(wildcard $(call target_dir,$(1))/verilator/*/filelist.f))))
VERILATOR_GOALS := $(foreach target,$(TARGETS),$(foreach test,$(call verilator_tests,$(target)),verilator-$(target)-$(test)))
selected_verilator_cases = $(if $(TESTCASE),$(filter $(verilator_cases_$(1)_$(2)),$(TESTCASE)),$(verilator_cases_$(1)_$(2)))
SELECTED_VERILATOR_GOALS = $(foreach target,$(SELECTED_DESIGNS),$(foreach test,$(if $(TEST),$(filter $(TEST),$(call verilator_tests,$(target))),$(call verilator_tests,$(target))),$(if $(call selected_verilator_cases,$(target),$(test)),verilator-$(target)-$(test))))

.PHONY: help list elaborate check-design-selection \
        yosys-aig syn-aig verilator check-verilator-selection \
        $(YOSYS_AIG_GOALS) $(SYN_AIG_GOALS) $(ELABORATE_GOALS) $(VERILATOR_GOALS)

.PHONY: aig-opt $(AIG_OPT_GOALS)

help:
	@printf '%s\n' \
	  '  make elaborate [DESIGN=<design.variant>] [AST=0] [PROBES=0] [YOSYS_FULLY_FLATTEN=0]' \
	  '                 [INTRA_THREADS=<count>]' \
	  '                 [YOSYS_COMMAND=yosys]' \
	  '  make yosys [DESIGN=<design.variant>] [TECH=<technology>]' \
	  '             [INTRA_THREADS=<count>] [YOSYS_COMMAND=yosys] [CHECK=0] [BLIF=1]' \
	  '             [PROBES=0] [YOSYS_FULLY_FLATTEN=0] [YOSYS_SYNTH=""] [FUSEMACC=1]' \
	  '             [YOSYS_BOOTH=0]' \
	  '  make syn [DESIGN=<design.variant>] [TECH=<technology>] [OPENROAD_COMMAND=openroad]' \
	  '           [INTRA_THREADS=1] [SYN_ADDER=han_carlson] [SYN_MULTIPLIER=wallace]' \
	  '           [SYN_RCA_THRESHOLD=4]' \
	  '           [FUSEMACC=1] [PROBES=0]' \
	  '  make syn-aig [DESIGN=<design.variant>] [OPENROAD_COMMAND=openroad]' \
	  '               [INTRA_THREADS=1] [SYN_ADDER=han_carlson] [SYN_MULTIPLIER=wallace]' \
	  '               [SYN_RCA_THRESHOLD=4]' \
	  '               [FUSEMACC=1] [PROBES=0]' \
	  '  make yosys-aig [DESIGN=<design.variant>] [YOSYS_COMMAND=yosys]' \
	  '                 [INTRA_THREADS=<count>] [YOSYS_SYNTH=""] [FUSEMACC=1]' \
	  '                 [YOSYS_BOOTH=0] [PROBES=0]' \
	  '  make aig-opt [DESIGN=<design.variant>] AIG_SOURCE=<directory> [AIG_OUTPUT=<directory>]' \
	  '               [ABC_COMMAND=yosys-abc]' \
	  '  make aig-map [DESIGN=<design.variant>] [TECH=<technology>] AIG_SOURCE=<directory>' \
	  '               [AIG_MAP_MODE=separate] [YOSYS_COMMAND=yosys] [ABC_COMMAND=yosys-abc]' \
	  '  make repair-netlist [DESIGN=<design.variant>] [TECH=<technology>] NETLIST_SOURCE=<directory>' \
	  '                      [OPENROAD_COMMAND=openroad] [INTRA_THREADS=1]' \
	  '  make verilator [DESIGN=<design.variant>] [TEST=<test>] [TESTCASE=<testcase>]' \
	  '                VERILATOR_COMMAND=<path> [-j<count>]' \
	  '                [TIMEOUT=0] [SEED=1]' \
	  '                [VERILATOR_MODE=all]' \
	  '  make list'

list:
	@printf '%-32s %-42s %-16s %s\n' DESIGN YOSYS SYN TESTS
	@$(foreach target,$(TARGETS),printf '%-32s %-42s %-16s %s\n' '$(target)' \
	  '$(or $(call flow_techs,yosys),-)' '$(or $(call flow_techs,syn),-)' \
	  '$(or $(call verilator_tests,$(target)),-)';)

elaborate: $(if $(DESIGN),elaborate-$(DESIGN),$(ELABORATE_GOALS))

yosys-aig: check-design-selection $(addprefix yosys-aig-,$(SELECTED_FLOW_DESIGNS))
syn-aig: check-design-selection $(addprefix syn-aig-,$(SELECTED_FLOW_DESIGNS))

aig-opt: check-design-selection $(addprefix aig-opt-,$(SELECTED_FLOW_DESIGNS))

$(AIG_OPT_GOALS): aig-opt-%: | check-design-selection
	@BENCH_DESIGN='$*' AIG_SOURCE='$(AIG_SOURCE)' AIG_OUTPUT='$(AIG_OUTPUT)' \
	 ABC_COMMAND='$(ABC_COMMAND)' ./common/aig-opt.sh

define declare_synthesis_flow
.PHONY: $(1) check-$(1)-selection
$(1): check-$(1)-selection $(addprefix $(1)-,$(SELECTED_FLOW_DESIGNS))

check-$(1)-selection: check-design-selection
	@if [[ -n '$(filter-out $(call flow_techs,$(1)),$(TECH))' ]]; then \
	  printf 'Unknown %s technology: %s\n' '$(1)' '$(filter-out $(call flow_techs,$(1)),$(TECH))' >&2; exit 2; \
	fi
endef

define declare_synthesis_design
.PHONY: $(1)-$(2)
$(1)-$(2): $(addprefix $(1)-$(2)-,$(call selected_techs,$(1))) | check-$(1)-selection
endef

define declare_synthesis_job
.PHONY: $(1)-$(2)-$(3)
$(1)-$(2)-$(3): | check-$(1)-selection
	@BENCH_DESIGN='$(2)' BENCH_TECH='$(3)' BENCH_TOP='$($(2).TOP)' \
	 BENCH_INTRA_THREADS='$(INTRA_THREADS)' $($(1)_env) ./common/$(1).sh
endef

$(foreach flow,$(SYNTHESIS_FLOWS),$(eval $(call declare_synthesis_flow,$(flow))))
$(foreach flow,$(SYNTHESIS_FLOWS), \
    $(foreach target,$(TARGETS), \
        $(eval $(call declare_synthesis_design,$(flow),$(target)))))
$(foreach flow,$(SYNTHESIS_FLOWS), \
    $(foreach target,$(TARGETS), \
        $(foreach tech,$(call flow_techs,$(flow)), \
            $(eval $(call declare_synthesis_job,$(flow),$(target),$(tech))))))

check-design-selection:
	@if [[ -n '$(filter-out $(TARGETS),$(DESIGN))' ]]; then \
	  printf 'Unknown design: %s\n' '$(filter-out $(TARGETS),$(DESIGN))' >&2; exit 2; \
	fi

$(YOSYS_AIG_GOALS): yosys-aig-%: | check-design-selection
	@BENCH_DESIGN='$*' BENCH_TOP='$($*.TOP)' BENCH_INTRA_THREADS='$(INTRA_THREADS)' \
	 BENCH_FUSEMACC='$(FUSEMACC)' BENCH_YOSYS_SYNTH='$(YOSYS_SYNTH)' BENCH_YOSYS_BOOTH='$(YOSYS_BOOTH)' \
	 YOSYS_COMMAND='$(YOSYS_COMMAND)' ./common/yosys-aig.sh

$(SYN_AIG_GOALS): syn-aig-%: | check-design-selection
	@BENCH_DESIGN='$*' BENCH_TOP='$($*.TOP)' BENCH_INTRA_THREADS='$(INTRA_THREADS)' \
	 $(syn_env) ./common/syn-aig.sh

check-verilator-selection:
	@if [[ -n '$(DESIGN)' && -z '$(filter $(DESIGN),$(TARGETS))' ]]; then \
	  printf 'Unknown design: %s\n' '$(DESIGN)' >&2; exit 2; \
	fi
	@if [[ -z '$(strip $(SELECTED_VERILATOR_GOALS))' ]]; then \
	  printf 'No Verilator tests match DESIGN=%s TEST=%s TESTCASE=%s. Run make list.\n' '$(DESIGN)' '$(TEST)' '$(TESTCASE)' >&2; exit 2; \
	fi

ifneq ($(filter verilator verilator-%,$(MAKECMDGOALS)),)
MAKEFLAGS += --keep-going
endif

define declare_verilator_testcase
.PHONY: verilator-$(1)-$(2)-$(3)
verilator-$(1)-$(2)-$(3): verilator-build-$(1)-$(2)
	@BENCH_TOP='$($(1).$(2).TOP)' TIMEOUT='$(TIMEOUT)' SEED='$(SEED)' \
	 ./common/verilator.sh run '$(1)' '$(2)' '$(3)'
endef

define declare_verilator_rule
verilator_cases_$(1)_$(2) := $$(shell ./common/verilator.sh list '$(1)' '$(2)' || printf ' @error')
$$(if $$(filter @error,$$(verilator_cases_$(1)_$(2))),$$(error Invalid testcase list for $(1)/$(2)))
.PHONY: verilator-build-$(1)-$(2)
verilator-build-$(1)-$(2):
	+@BENCH_TOP='$($(1).$(2).TOP)' VERILATOR_COMMAND='$(VERILATOR_COMMAND)' \
	 BENCH_MAKE='$(MAKE)' TIMEOUT='$(TIMEOUT)' \
	 VERILATOR_MODE='$(VERILATOR_MODE)' \
	 ./common/verilator.sh build '$(1)' '$(2)'
verilator-$(1)-$(2): $$(foreach testcase,$$(call selected_verilator_cases,$(1),$(2)),verilator-$(1)-$(2)-$$(testcase))
	@printf 'PASS: %s/%s\n' '$(1)' '$(2)'
$$(foreach testcase,$$(verilator_cases_$(1)_$(2)),$$(eval $$(call declare_verilator_testcase,$(1),$(2),$$(testcase))))
endef

$(foreach target,$(TARGETS),$(foreach test,$(call verilator_tests,$(target)),$(eval $(call declare_verilator_rule,$(target),$(test)))))

verilator: check-verilator-selection $(if $(filter build,$(VERILATOR_MODE)),$(patsubst verilator-%,verilator-build-%,$(SELECTED_VERILATOR_GOALS)),$(SELECTED_VERILATOR_GOALS))

$(ELABORATE_GOALS): elaborate-%:
	@if [[ '$(AST)' != 0 && '$(AST)' != 1 ]]; then \
	  printf 'AST must be 0 or 1: %s\n' '$(AST)' >&2; \
	  exit 2; \
	fi
	@printf '\n===== %s =====\n' '$*'
	@BENCH_TOP='$($*.TOP)' \
	 BENCH_INTRA_THREADS='$(INTRA_THREADS)' \
	 BENCH_AST='$(AST)' BENCH_FULLY_FLATTEN='$(YOSYS_FULLY_FLATTEN)' \
	 YOSYS_COMMAND='$(YOSYS_COMMAND)' \
	 ./common/elaborate.sh '$*'
	@printf 'PASS: %s\n' '$*'
