# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

source [file join [file dirname [info script]] slang-args.tcl]

proc read_rtl {top blackboxes extra_args} {
    if {[llength [info commands sv_elaborate]] == 0} {
        error "OPENROAD_COMMAND must point to an OpenROAD build with Syn enabled"
    }

    set args [list --top $top -f filelist.f --compat=vcs \
        --allow-use-before-declare --no-implicit-memories --ignore-assertions \
        -j $::env(BENCH_INTRA_THREADS)]
    foreach module $blackboxes {
        lappend args --blackboxed-module $module
    }

    sv_elaborate {*}$args {*}[read_slang_args syn-slang.args] {*}$extra_args
}

proc synthesize_rtl {} {
    set bitblast_args [list -rca_threshold $::env(BENCH_SYN_RCA_THRESHOLD)]
    foreach {option variable} {-adder BENCH_SYN_ADDER -multiplier BENCH_SYN_MULTIPLIER} {
        if {[info exists ::env($variable)] && $::env($variable) ne ""} {
            lappend bitblast_args $option $::env($variable)
        }
    }

    if {$::env(BENCH_FUSEMACC) eq "1"} {
        if {[llength [info commands syn::fuse_maccs_cmd]] == 0} {
            error "FUSEMACC=1 requires a Syn build with syn::fuse_maccs_cmd"
        }
        syn::fuse_maccs_cmd
    }
    syn::bitblast_cmd false {*}$bitblast_args
    syn::liveness_opt_cmd
    syn::bitblast_cmd true {*}$bitblast_args
    syn::opt_cmd
    syn::check_combinational_loops_cmd
}

proc export_aig {top} {
    if {[llength [info commands syn::write_aig]] == 0} {
        error "syn-aig requires the Syn AIG exporter"
    }

    set results_dir $::env(BENCH_RESULTS_DIR)
    syn::write_aig [file join $results_dir $top.aig] [file join $results_dir $top.json]
    set modules [open [file join $results_dir .modules.txt.tmp] a]
    puts $modules $top
    close $modules
}

proc map_cells {} {
    syn::map_sequentials_cmd
    syn::opt_cmd
    syn::map_combinationals_cmd
    syn::gate_fuse_opt_cmd
    syn::stats
    syn::export_to_odb_cmd
}

proc clear_odb_design {} {
    odb::dbBlock_destroy [ord::get_db_block]
    set library [[ord::get_db] findLib syn_blackboxes]
    if {$library ne "NULL"} {
        odb::dbLib_destroy $library
    }
}

proc restore_child_name {child} {
    if {[llength [info commands odb::dbMaster_rename]] == 0} {
        error "Hierarchical Syn requires dbMaster::rename. Rebuild OpenROAD with tools/install-openroad.sh."
    }

    set library [[ord::get_db] findLib syn_blackboxes]
    set child_master ""
    if {$library ne "NULL"} {
        foreach master [$library getMasters] {
            if {[string match "${child}\$*" [$master getName]]} {
                if {$child_master ne ""} {
                    error "Multiple port signatures for $child"
                }
                set child_master $master
            }
        }
    }
    if {$child_master eq ""} {
        error "Missing child module $child"
    }
    if {![$child_master rename $child]} {
        error "Cannot rename [$child_master getName] to $child"
    }
}

proc write_results {top} {
    set netlist [file join $::env(BENCH_RESULTS_DIR) $top.v]
    write_verilog $netlist

    set filelist [open [file join $::env(BENCH_RESULTS_DIR) filelist.f] a]
    puts $filelist [file tail $netlist]
    close $filelist
}

proc write_sram_ports {sram_blackboxes} {
    set library [[ord::get_db] findLib syn_blackboxes]
    if {$library eq "NULL"} {
        return
    }

    set ports_path [file join $::env(BENCH_RESULTS_DIR) blackbox-ports.tsv]
    set ports ""
    foreach master [$library getMasters] {
        if {[lindex [split [$master getName] {$}] 0] ni $sram_blackboxes} {
            continue
        }
        if {$ports eq ""} {
            set ports [open $ports_path a]
        }
        foreach term [$master getMTerms] {
            puts $ports [join [list [$master getName] [$term getName] \
                [string tolower [$term getIoType]]] "\t"]
        }
    }
    if {$ports ne ""} {
        close $ports
    }
}
