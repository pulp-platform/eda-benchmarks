# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

foreach liberty_file $tech_cells {
    yosys read_liberty -ignore_miss_func $liberty_file
}
yosys write_verilog -noattr $env(BENCH_CELL_MODELS)

proc update_latch_models {pattern} {
    global env

    set model_file [open $env(BENCH_CELL_MODELS) r]
    set models [read $model_file]
    close $model_file

    set updated_models {}
    set latch_module {}
    set updated_outputs 0
    foreach line [split $models "\n"] {
        if {[regexp $pattern $line]} {
            set latch_module $line
        } elseif {$latch_module ne {} && [regexp {^  assign Q = (\w+);$} $line _ state]} {
            lappend updated_models {  reg read_q;} \
                "  always @($state) read_q <= $state;" {  assign Q = read_q;}
            incr updated_outputs
            set latch_module {}
            continue
        } elseif {$latch_module ne {} && $line eq {endmodule}} {
            error "Could not locate the Q assignment in $latch_module"
        }
        lappend updated_models $line
    }
    if {$updated_outputs == 0} {
        error "Could not update the generated latch models matching $pattern"
    }

    set model_file [open $env(BENCH_CELL_MODELS) w]
    puts -nonewline $model_file [join $updated_models "\n"]
    close $model_file
}
