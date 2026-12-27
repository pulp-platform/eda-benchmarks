#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
package_root=$(cd -- "$common_dir/.." && pwd)

usage() {
  printf 'Usage: %s [--intra-threads count] <design.variant>\n' "$0" >&2
  exit 2
}

threads=${BENCH_INTRA_THREADS:-}
case ${1:-} in
  --intra-threads)
    [[ ${2:-} =~ ^[1-9][0-9]*$ ]] || usage
    threads=$2
    shift 2
    ;;
esac
[[ -z $threads || $threads =~ ^[1-9][0-9]*$ ]] || {
  printf 'intra-target threads must be a positive integer: %s\n' "$threads" >&2
  exit 2
}
[[ $# == 1 ]] || usage
target=$1

family=${target%%.*}
variant=${target#*.}
variant_dir=$package_root/$family/variants/$variant
[[ -f $variant_dir/filelist.f ]] || {
  printf 'missing variant file list: %s\n' "$variant_dir/filelist.f" >&2
  exit 1
}
[[ -f $common_dir/elaborate.tcl ]] || {
  printf 'missing common elaboration flow: %s\n' "$common_dir/elaborate.tcl" >&2
  exit 1
}

source "$common_dir/yosys-launcher.sh"

logs_dir=$variant_dir/logs
log_file=$logs_dir/elaborate.log
"$common_dir/backup.sh" "$log_file"
mkdir -p "$logs_dir"

export BENCH_FULLY_FLATTEN=${BENCH_FULLY_FLATTEN-0}
export BENCH_INTRA_THREADS=$threads
export BENCH_EXTERNAL_SLANG=$external_slang
export BENCH_AST=${BENCH_AST:-0}
export BENCH_SLANG_ARGS_FILE=$variant_dir/yosys-slang.args

cd -- "$variant_dir"
"${yosys_command[@]}" -c "$common_dir/elaborate.tcl" 2>&1 | tee "$log_file"
