#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
package_root=$(cd -- "$common_dir/.." && pwd)
: "${BENCH_DESIGN:?BENCH_DESIGN is required}"
: "${BENCH_TECH:?BENCH_TECH is required}"
[[ -f $package_root/technologies/$BENCH_TECH/yosys/setup.tcl ]] || {
  printf 'Unsupported aig-map technology: %s\n' "$BENCH_TECH" >&2
  exit 2
}
flow=aig-map
source=${AIG_SOURCE:?AIG_SOURCE is required}
export BENCH_AIG_MAP_MODE=${AIG_MAP_MODE-separate}
case $BENCH_AIG_MAP_MODE in
  together|separate|direct) ;;
  *) printf 'AIG_MAP_MODE must be separate, together or direct\n' >&2; exit 2 ;;
esac
variant_dir=$package_root/${BENCH_DESIGN%%.*}/variants/${BENCH_DESIGN#*.}
source_dir=$variant_dir/results/$source
results_dir=$variant_dir/$BENCH_TECH/results/$flow/$source
log_file=$variant_dir/$BENCH_TECH/logs/$flow/$source.log

mapfile -t modules < "$source_dir/modules.txt"

source "$common_dir/yosys-launcher.sh"
abc_command=${ABC_COMMAND:-yosys-abc}
abc=$(command -v -- "$abc_command") || {
  printf 'ABC command not found: %s\n' "$abc_command" >&2
  exit 1
}
abc=$(realpath -- "$abc")
export BENCH_ABC_COMMAND=$abc
export BENCH_PACKAGE_ROOT=$package_root
export BENCH_RESULTS_DIR=$results_dir

"$common_dir/backup.sh" "$results_dir" "$log_file"
mkdir -p -- "$results_dir" "$(dirname -- "$log_file")"
printf '===== %s [%s, %s, %s] =====\n' "$BENCH_DESIGN" "$flow" "$BENCH_TECH" "$source"
mapping_dir=$common_dir/aig-map
work_dir=$(mktemp -d "$results_dir/.work.XXXXXX")
trap 'printf "AIG mapping intermediates preserved in %s\n" "$work_dir" >&2' EXIT
(
  "${PYTHON:-python3}" -B "$mapping_dir/prepare_wrapper.py" \
    "$source_dir" "$results_dir" "$work_dir" "$BENCH_AIG_MAP_MODE" "${modules[@]}"
  for module in "${modules[@]}"; do
    cd -- "$work_dir/$module"
    BENCH_TOP=$module "${yosys_command[@]}" -Q -c "$common_dir/aig-map.tcl"
    if [[ $BENCH_AIG_MAP_MODE == direct ]]; then
      "$abc" -c 'read_aiger comb.aig; write_blif comb.blif'
      cat comb.blif >> joint.blif
      "$abc" -f /dev/stdin <<ABC
source libraries.script
read_blif joint.blif
source "$common_dir/aig-map.script"
write_verilog mapped.v
ABC
      cat top.v mapped.v > "$results_dir/$module.v"
    fi
  done
) 2>&1 | tee "$log_file"
printf '%s.v\n' "${modules[@]}" > "$results_dir/filelist.f"
rm -r -- "$work_dir"
trap - EXIT
printf 'PASS: %s [%s, %s, %s]\n' "$BENCH_DESIGN" "$flow" "$BENCH_TECH" "$source"
