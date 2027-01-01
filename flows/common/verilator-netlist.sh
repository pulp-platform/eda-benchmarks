#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$common_dir/verilator-routines.sh"

[[ $# -ge 3 && $1 =~ ^(list|build|check|run)$ && $2 =~ ^[a-zA-Z0-9_]+\.[a-zA-Z0-9_]+$ && $3 =~ ^[a-zA-Z0-9_]+$ ]] || {
  printf 'Usage: %s <list|build|check|run> <design.variant> <test> [testcase]\n' "$0" >&2
  exit 2
}

package_root=$(cd -- "$common_dir/.." && pwd)
python_command=${PYTHON:-python3}
operation=$1
target=$2
test_name=$3
top=${BENCH_TOP:-}
timeout_seconds=${TIMEOUT:-0}
seed=${SEED:-1}
variant_dir="$package_root/${target%%.*}/variants/${target#*.}"
test_dir="$variant_dir/verilator/$test_name"
data_dir="$package_root/${target%%.*}/data/$test_name"
[[ ! -d $variant_dir/data/$test_name ]] || data_dir="$variant_dir/data/$test_name"

if [[ $operation == list ]]; then
  list_verilator_testcases
  exit
fi

netlist_sim_dir="$variant_dir/verilator-netlist/$test_name"
[[ -d $netlist_sim_dir ]] || {
  printf 'Missing post-synthesis configuration for %s/%s: %s\n' "$target" "$test_name" "$netlist_sim_dir" >&2
  exit 2
}
: "${BENCH_TECH:?BENCH_TECH is required}"
[[ -f $package_root/technologies/$BENCH_TECH/yosys/derive_functional_models.tcl ]] || {
  printf 'Unsupported verilator-netlist technology: %s\n' "$BENCH_TECH" >&2
  exit 2
}
: "${NETLIST_SOURCE:?NETLIST_SOURCE is required}"

run_dir="verilator-netlist/$NETLIST_SOURCE/$test_name"
build_dir="$variant_dir/$BENCH_TECH/build/$run_dir"
log_dir="$variant_dir/$BENCH_TECH/logs/$run_dir"

check_verilator_inputs
if [[ $operation == run ]]; then
  run_verilator "${4:-@default}"
elif [[ $operation == check ]]; then
  [[ -x $build_dir/V$top ]] || {
    printf 'Missing prebuilt simulator: %s/V%s\n' "$build_dir" "$top" >&2
    exit 2
  }
  printf 'Found simulator %s/V%s\n' "$build_dir" "$top"
else
  "$common_dir/backup.sh" "$build_dir" "$log_dir"
  mkdir -p "$build_dir" "$log_dir"
  printf 'Building %s/%s (top %s)\n' "$target" "$test_name" "$top"
  "$python_command" -B "$common_dir/verilator-netlist/prepare.py" "$variant_dir" "$netlist_sim_dir" \
    "$test_dir" "$build_dir"
  source "$common_dir/yosys-launcher.sh"
  export BENCH_CELL_MODELS="$build_dir/cells.sv"
  "${yosys_command[@]}" -q -c "$package_root/technologies/$BENCH_TECH/yosys/derive_functional_models.tcl"
  build_verilator "$build_dir/netlist.f" "$netlist_sim_dir/verilator.args" \
    --preproc-token-limit 100000 "$BENCH_CELL_MODELS"
fi
