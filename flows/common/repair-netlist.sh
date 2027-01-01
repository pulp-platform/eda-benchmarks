#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
python_command=${PYTHON:-python3}
if [[ $python_command == */* && $python_command != /* ]]; then
  python_command=$PWD/$python_command
fi
package_root=$(cd -- "$common_dir/.." && pwd)
: "${BENCH_DESIGN:?BENCH_DESIGN is required}"
: "${BENCH_TECH:?BENCH_TECH is required}"
[[ -f $package_root/technologies/$BENCH_TECH/openroad/setup.tcl ]] || {
  printf 'Unsupported repair-netlist technology: %s\n' "$BENCH_TECH" >&2
  exit 2
}
: "${BENCH_TOP:?BENCH_TOP is required}"
source=${NETLIST_SOURCE:?NETLIST_SOURCE is required}
variant_dir=$package_root/${BENCH_DESIGN%%.*}/variants/${BENCH_DESIGN#*.}/$BENCH_TECH
source_dir=$variant_dir/results/$source
results_dir=$variant_dir/results/repair-netlist/$source
log_file=$variant_dir/logs/repair-netlist/$source.log
report_dir=$variant_dir/reports/repair-netlist/$source

export BENCH_REPORT_DIR=$report_dir
export BENCH_NETLIST_FILELIST=$source_dir/filelist.f
export BENCH_SDC=$variant_dir/default.sdc
export BENCH_PACKAGE_ROOT=$package_root
for input in "$BENCH_NETLIST_FILELIST" "$BENCH_SDC"; do
  if [[ ! -s $input ]]; then
    printf 'Missing repair-netlist input: %s\n' "$input" >&2
    exit 1
  fi
done

source "$common_dir/openroad-launcher.sh"

"$common_dir/backup.sh" "$results_dir" "$log_file" "$report_dir"
mkdir -p -- "$results_dir" "$(dirname -- "$log_file")" "$report_dir"/{before,after}
(
  metadata=$results_dir/blackboxes.json
  if [[ -s $source_dir/blackboxes.json ]]; then
    cp -- "$source_dir/blackboxes.json" "$metadata"
  elif [[ -s $source_dir/blackbox-ports.tsv ]]; then
    "$python_command" -B "$common_dir/convert_blackbox_metadata.py" \
      syn "$source_dir/blackbox-ports.tsv" "$metadata"
  elif [[ -s $source_dir/blackbox-ports.json ]]; then
    "$python_command" -B "$common_dir/convert_blackbox_metadata.py" \
      yosys "$source_dir/blackbox-ports.json" "$metadata"
  fi
  cd -- "$results_dir"
  if [[ -s $metadata ]]; then
    "$python_command" -B "$common_dir/repair-netlist/write_dummy_macro_views.py" "$metadata"
  fi
  "$executable" -threads "$threads" -no_init -exit "$common_dir/repair-netlist.tcl"
  test -s "$BENCH_TOP.v"
) 2>&1 | tee "$log_file"
printf '%s.v\n' "$BENCH_TOP" > "$results_dir/filelist.f"
printf 'PASS: %s [repair-netlist, %s, %s]\n' "$BENCH_DESIGN" "$BENCH_TECH" "$source"
