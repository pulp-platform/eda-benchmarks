#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
package_root=$(cd -- "$common_dir/.." && pwd)

: "${BENCH_DESIGN:?BENCH_DESIGN is required}"
: "${BENCH_TOP:?BENCH_TOP is required}"

if [[ ! -f $package_root/tools/build/yosys/aig-boundary.so ]]; then
  printf 'Missing Yosys AIG boundary plugin. Run tools/build-yosys-plugins.sh from %s.\n' "$package_root" >&2
  exit 1
fi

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
results_dir=$variant_dir/results/yosys-aig
logs_dir=$variant_dir/logs
log_file=$logs_dir/yosys-aig.log
flow_script=$variant_dir/yosys-aig.tcl
[[ -f $flow_script ]] || flow_script=$common_dir/yosys-aig.tcl

[[ -f $variant_dir/filelist.f ]] || {
  printf 'missing variant file list: %s\n' "$variant_dir/filelist.f" >&2
  exit 1
}

source "$common_dir/yosys-launcher.sh"

"$common_dir/backup.sh" "$results_dir" "$log_file"
mkdir -p "$results_dir" "$logs_dir"

export BENCH_PACKAGE_ROOT=$package_root
export BENCH_RESULTS_DIR=$results_dir
export BENCH_EXTERNAL_SLANG=$external_slang
export BENCH_FULLY_FLATTEN=1
export BENCH_INTRA_THREADS=$threads
export BENCH_SLANG_ARGS_FILE=$variant_dir/yosys-slang.args

printf '\n===== %s [%s] =====\n' "$BENCH_DESIGN" yosys-aig
cd -- "$variant_dir"
"${yosys_command[@]}" -c "$flow_script" 2>&1 | tee "$log_file"
mv -- "$results_dir/.modules.txt.tmp" "$results_dir/modules.txt"
printf 'PASS: %s [%s]\n' "$BENCH_DESIGN" yosys-aig
