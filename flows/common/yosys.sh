#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
package_root=$(cd -- "$common_dir/.." && pwd)

: "${BENCH_DESIGN:?BENCH_DESIGN is required}"
: "${BENCH_TECH:?BENCH_TECH is required}"
: "${BENCH_TOP:?BENCH_TOP is required}"

export BENCH_CHECK=${BENCH_CHECK:-0}
[[ $BENCH_CHECK == 0 || $BENCH_CHECK == 1 ]] || {
  printf 'CHECK must be 0 or 1\n' >&2
  exit 2
}

export BENCH_BLIF=${BENCH_BLIF:-1}
[[ $BENCH_BLIF == 0 || $BENCH_BLIF == 1 ]] || {
  printf 'BLIF must be 0 or 1\n' >&2
  exit 2
}

export BENCH_PRUNE_RVFI=${BENCH_PRUNE_RVFI:-0}
[[ $BENCH_PRUNE_RVFI == 0 || $BENCH_PRUNE_RVFI == 1 ]] || {
  printf 'PRUNE_RVFI must be 0 or 1\n' >&2
  exit 2
}

threads=${BENCH_INTRA_THREADS:-}
[[ -z $threads || $threads =~ ^[1-9][0-9]*$ ]] || {
  printf 'intra-target threads must be a positive integer: %s\n' "$threads" >&2
  exit 2
}

family=${BENCH_DESIGN%%.*}
variant=${BENCH_DESIGN#*.}
variant_dir=$package_root/$family/variants/$variant
flow_script=$variant_dir/yosys.tcl
[[ -f $flow_script ]] || flow_script=$common_dir/yosys.tcl
results_dir=$variant_dir/$BENCH_TECH/results/yosys
report_dir=$variant_dir/$BENCH_TECH/reports/yosys
logs_dir=$variant_dir/$BENCH_TECH/logs
log_file=$logs_dir/yosys.log

[[ -f $variant_dir/filelist.f ]] || {
  printf 'missing variant file list: %s\n' "$variant_dir/filelist.f" >&2
  exit 1
}

source "$common_dir/yosys-launcher.sh"

# Preserve previous outputs while keeping readback validation free of stale files.
"$common_dir/backup.sh" "$results_dir" "$report_dir" "$log_file"
mkdir -p "$results_dir" "$report_dir" "$logs_dir"
export BENCH_PACKAGE_ROOT=$package_root
export BENCH_RESULTS_DIR=$results_dir
export BENCH_REPORT_DIR=$report_dir
export BENCH_EXTERNAL_SLANG=$external_slang
export BENCH_FULLY_FLATTEN=${BENCH_FULLY_FLATTEN-0}
export BENCH_INTRA_THREADS=$threads
export BENCH_SLANG_ARGS_FILE=$variant_dir/yosys-slang.args

printf '\n===== %s [%s] =====\n' "$BENCH_DESIGN" "$BENCH_TECH"
cd -- "$variant_dir"
"${yosys_command[@]}" -c "$flow_script" 2>&1 | tee "$log_file"
shopt -s nullglob
stubs=("$results_dir/"*.blackboxes.v)
if (( ${#stubs[@]} )); then
  "${yosys_command[@]}" -Q -q -p hierarchy -o "$results_dir/blackbox-ports.json" "${stubs[@]}"
fi
printf 'PASS: %s [%s]\n' "$BENCH_DESIGN" "$BENCH_TECH"
