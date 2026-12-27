# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

# Common Yosys synthesis procedures.

if {$env(BENCH_EXTERNAL_SLANG) eq "1"} {
    yosys plugin -i slang.so
}

set top $env(BENCH_TOP)
set fully_flatten $env(BENCH_FULLY_FLATTEN)

source [file join [file dirname [info script]] slang-args.tcl]
set slang_args [read_slang_args $env(BENCH_SLANG_ARGS_FILE)]

proc read_rtl {{read_top ""} {extra_args {}}} {
    global top slang_args

    if {$read_top eq ""} {
        set read_top $top
    }

    set read_args [list --top $read_top -f filelist.f --compat-mode --compat=vcs \
                        --allow-use-before-declare --error-limit=10000 --best-effort-hierarchy]
    foreach arg $slang_args {
        lappend read_args $arg
    }
    if {$::env(BENCH_INTRA_THREADS) ne ""} {
        lappend read_args -j $::env(BENCH_INTRA_THREADS)
    }
    foreach arg $extra_args {
        lappend read_args $arg
    }
    yosys read_slang {*}$read_args
}

proc synthesize_rtl {} {
    global top fully_flatten

    set synth_command $::env(BENCH_YOSYS_SYNTH)
    set booth $::env(BENCH_YOSYS_BOOTH)
    set fusemacc $::env(BENCH_FUSEMACC)
    foreach {option value} [list YOSYS_BOOTH $booth FUSEMACC $fusemacc] {
        if {$value ni {0 1}} {
            error "$option must be 0 or 1"
        }
    }
    if {$booth && $fusemacc} {
        if {[llength $synth_command]} {
            error "YOSYS_BOOTH=1 with FUSEMACC=1 requires the custom Yosys flow"
        }
        set plugin [file join $::env(BENCH_PACKAGE_ROOT) tools build yosys alumacc-booth.so]
        if {![file isfile $plugin]} {
            error "Missing alumacc-booth plugin. Run tools/build-yosys-plugins.sh from $::env(BENCH_PACKAGE_ROOT)."
        }
        yosys plugin -i $plugin
    }
    if {[llength $synth_command]} {
        set args [list -top $top -noabc]
        if {$fully_flatten} {
            yosys setattr -mod -unset keep_hierarchy
            yosys setattr -unset keep_hierarchy
            lappend args -flatten
        }
        if {!$fusemacc} {
            lappend args -noalumacc
        }
        if {$booth} {
            lappend args -booth
        }
        yosys {*}$synth_command {*}$args
        return
    }

    yosys hierarchy -check -top $top
    yosys proc -noopt
    yosys opt_clean
    yosys memory_collect
    if {$fully_flatten} {
        yosys setattr -mod -unset keep_hierarchy
        yosys setattr -unset keep_hierarchy
    }
    if {!$fully_flatten} {
        yosys setattr -mod -set keep_hierarchy 1 =A:blackbox
        yosys keep_hierarchy -min_cost 5000
    }
    yosys flatten
    yosys opt -noff -hier
    yosys check
    yosys memory_map
    yosys wreduce
    yosys peepopt
    if {$booth && $fusemacc} {
        yosys alumacc-booth
    } elseif {$booth} {
        yosys booth
    } elseif {$fusemacc} {
        yosys alumacc
    }
    yosys techmap
    yosys opt -noff
    yosys opt_dff
    yosys opt_clean
}

proc export_aig {top} {
    set plugin [file join $::env(BENCH_PACKAGE_ROOT) tools build yosys aig-boundary.so]
    yosys plugin -i $plugin

    yosys aigmap

    set results_dir $::env(BENCH_RESULTS_DIR)
    yosys bench_aig_boundary [file join $results_dir $top.json]
    yosys setundef -undriven -zero
    yosys write_aiger -symbols [file join $results_dir $top.aig]
    set modules [open [file join $results_dir .modules.txt.tmp] a]
    puts $modules $top
    close $modules
}

proc map_cells {{report_label ""} {truncate_report true}} {
    global tech_cell_args liberty_args

    set report_dir $::env(BENCH_REPORT_DIR)
    set report_path "$report_dir/synthesis.rpt"

    yosys dfflibmap {*}$tech_cell_args
    yosys abc {*}$tech_cell_args -script "+strash;&get,-n;&nf;&put"
    yosys check

    set report_mode [expr {$truncate_report ? "w" : "a"}]
    set report_file [open $report_path $report_mode]
    if {$report_label ne ""} {
        puts $report_file "===== $report_label ====="
        puts "===== $report_label ====="
    }
    close $report_file
    yosys tee -a $report_path stat {*}$liberty_args
}

proc write_results {} {
    global top

    set results_dir $::env(BENCH_RESULTS_DIR)

    yosys write_verilog -noattr "$results_dir/$top.v"
    set filelist [open [file join $results_dir filelist.f] a]
    puts $filelist "$top.v"
    close $filelist
    if {![info exists ::env(BENCH_BLIF)] || $::env(BENCH_BLIF) eq "1"} {
        yosys write_blif -top $top "$results_dir/$top.blif"
    }
}

proc sram_module_patterns {modules prefix} {
    set patterns {}
    foreach module $modules {
        lappend patterns "$prefix$module" "$prefix${module}\$*"
    }
    return $patterns
}

proc blackbox_srams {modules} {
    if {[llength $modules]} {
        yosys blackbox {*}[sram_module_patterns $modules N:]
    }
}

proc write_sram_stubs {modules} {
    if {[llength $modules]} {
        write_blackboxes [sram_module_patterns $modules =N:]
    }
}

proc write_blackboxes {patterns} {
    global top

    set results_dir $::env(BENCH_RESULTS_DIR)

    yosys select -clear
    yosys select {*}$patterns
    yosys write_verilog -selected -blackboxes "$results_dir/$top.blackboxes.v"
}

proc check_results {} {
    global liberty_args

    if {![info exists ::env(BENCH_CHECK)] || $::env(BENCH_CHECK) ne "1"} {
        puts "Skipping final netlist readback check (enable with CHECK=1)."
        return
    }

    yosys design -reset
    yosys logger -werror {Resizing cell port}
    source [file join $::env(BENCH_PACKAGE_ROOT) technologies $::env(BENCH_TECH) yosys setup.tcl]

    set results_dir $::env(BENCH_RESULTS_DIR)
    set filelist [open [file join $results_dir filelist.f] r]
    while {[gets $filelist netlist] >= 0} {
        set path [file join $results_dir $netlist]
        set stubs [file rootname $path].blackboxes.v
        if {[file exists $stubs]} {
            yosys read_verilog $stubs
        }
        yosys read_verilog $path
    }
    close $filelist
    yosys hierarchy -check -top $::env(BENCH_TOP)
    yosys check -mapped -assert
    yosys tee -o [file join $::env(BENCH_REPORT_DIR) linked.rpt] stat {*}$liberty_args
}
