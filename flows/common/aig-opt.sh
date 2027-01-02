#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

common_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
package_root=$(cd -- "$common_dir/.." && pwd)
: "${BENCH_DESIGN:?BENCH_DESIGN is required}"
source=${AIG_SOURCE:?AIG_SOURCE is required}
output=${AIG_OUTPUT:-$source}
variant_dir=$package_root/${BENCH_DESIGN%%.*}/variants/${BENCH_DESIGN#*.}
flow=aig-opt
source_dir=$variant_dir/results/$source
results_dir=$variant_dir/results/$flow/$output
log_file=$variant_dir/logs/$flow/$output.log
report_dir=$variant_dir/reports/$flow/$output
mapfile -t modules < "$source_dir/modules.txt"

source_path=$(realpath -- "$source_dir")
results_path=$(realpath -m -- "$results_dir")
if [[ $source_path == "$results_path" || $source_path == "$results_path"/* ]]; then
  printf 'AIG output directory must not equal or contain the source: %s\n' "$results_dir" >&2
  exit 1
fi

abc_command=${ABC_COMMAND:-yosys-abc}
abc=$(command -v -- "$abc_command") || {
  printf 'ABC command not found: %s\n' "$abc_command" >&2
  exit 1
}
abc=$(realpath -- "$abc")
library=$package_root/tools/abc_db/lazy_man_synth_library.aig
[[ -f $library ]] || { printf 'Missing ABC LMS library: %s\n' "$library" >&2; exit 1; }
if [[ -n ${AIG_OPT_COMMANDS:-} ]]; then
  commands="$AIG_OPT_COMMANDS
echo STAGE_custom; print_stats; time"
else
  commands="source \"$common_dir/aig-opt.script\""
fi

"$common_dir/backup.sh" "$results_dir" "$log_file" "$report_dir"
mkdir -p -- "$results_dir" "$(dirname -- "$log_file")" "$report_dir"
printf '===== %s [%s, %s] =====\n' "$BENCH_DESIGN" "$flow" "$output"

for module in "${modules[@]}"; do
  source_aig=$source_dir/$module.aig
  output_aig=$results_dir/$module.aig
  printf '===== %s =====\n' "$module" >> "$log_file"
  abc_status=0
  "$abc" -f /dev/stdin >> "$log_file" 2>&1 <<ABC || abc_status=$?
source "$common_dir/aig-opt-aliases.script"
rec_start3 "$library"
echo STAGE_load_lms_library; time
read_aiger "$source_aig"
strash
echo STAGE_read_aig_and_strash; print_stats; time
$commands
write_aiger -s "$output_aig"
echo ABC_COMPLETE_$module
ABC

  if (( abc_status != 0 )) || [[ ! -s $output_aig ]] ||
      ! awk -v marker="ABC_COMPLETE_$module" '$1 == marker && NF == 1 { found = 1 } END { exit !found }' "$log_file"; then
    cat -- "$log_file" >&2
    exit 1
  fi
  cp -- "$source_dir/$module.json" "$results_dir/"
done
cp -- "$source_dir/modules.txt" "$results_dir/"

awk '
  /^===== / || /^STAGE_/ || /^[[:space:]]*elapse:/ || /[[:space:]](and|nd)[[:space:]]*=/ {
    gsub(/\033\[[0-9;]*m/, "")
    sub(/[[:space:]]+$/, "")
    print
  }
' "$log_file" > "$report_dir/abc.rpt"

printf 'PASS: %s [%s, %s]\n' "$BENCH_DESIGN" "$flow" "$output"
