# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join [file dirname [info script]] setup.tcl]
source [file join $yosys_dir .. .. common derive_functional_models.tcl]

update_latch_models {^module (DHL|DLL)x[0-9]+_ASAP7_75t_R\(}
