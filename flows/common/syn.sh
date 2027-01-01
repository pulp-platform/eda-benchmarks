#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
package_root=$(cd -- "$common_dir/.." && pwd)
: "${BENCH_DESIGN:?BENCH_DESIGN is required}"
variant_dir=$package_root/${BENCH_DESIGN%%.*}/variants/${BENCH_DESIGN#*.}
: "${BENCH_TOP:?BENCH_TOP is required}"
: "${BENCH_TECH:?Set TECH to select a technology for make syn}"
[[ -f $package_root/technologies/$BENCH_TECH/syn/setup.tcl ]] || {
  printf 'Unsupported syn technology: %s\n' "$BENCH_TECH" >&2
  exit 2
}
flow_dir=$variant_dir/$BENCH_TECH
results_dir=$flow_dir/results/syn
log_file=$flow_dir/logs/syn.log
flow_script=$variant_dir/syn.tcl
[[ -f $flow_script ]] || flow_script=$common_dir/syn.tcl

[[ -f $variant_dir/filelist.f ]] || {
  printf 'missing variant file list: %s\n' "$variant_dir/filelist.f" >&2
  exit 1
}

source "$common_dir/syn-launcher.sh"

"$common_dir/backup.sh" "$results_dir" "$log_file"
mkdir -p -- "$results_dir" "$(dirname -- "$log_file")"

export BENCH_PACKAGE_ROOT=$package_root
export BENCH_RESULTS_DIR=$results_dir
export BENCH_INTRA_THREADS=$threads

printf '\n===== %s [%s] =====\n' "$BENCH_DESIGN" "$BENCH_TECH"
cd -- "$variant_dir"
"$executable" -threads "$threads" -no_init -exit "$flow_script" 2>&1 | tee "$log_file"
[[ -s $results_dir/$BENCH_TOP.v ]] || {
  printf 'Syn did not write the mapped netlist: %s\n' "$results_dir/$BENCH_TOP.v" >&2
  exit 1
}
printf 'PASS: %s [%s]\n' "$BENCH_DESIGN" "$BENCH_TECH"
