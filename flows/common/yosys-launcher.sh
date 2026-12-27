# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

if command -v -- "${YOSYS_COMMAND:-yosys}" >/dev/null 2>&1; then
  yosys_command=("${YOSYS_COMMAND:-yosys}")
else
  read -r -a yosys_command <<<"${YOSYS_COMMAND:-yosys}"
fi
yosys_executable=$(command -v -- "${yosys_command[0]}") || {
  printf 'Yosys launcher not found: %s\n' "${yosys_command[0]}" >&2
  exit 127
}
if [[ $yosys_executable != /* ]]; then
  yosys_executable=$PWD/$yosys_executable
fi
yosys_command[0]=$yosys_executable

if version_output=$("${yosys_command[@]}" -V 2>&1); then
  :
else
  version_status=$?
  printf 'Yosys version check failed (exit %s): %s -V\n' \
    "$version_status" "${YOSYS_COMMAND:-yosys}" >&2
  printf '%s\n' "$version_output" >&2
  exit "$version_status"
fi
if [[ $version_output =~ Yosys[[:space:]]+([0-9]+)\.([0-9]+) ]]; then
  major=${BASH_REMATCH[1]}
  minor=${BASH_REMATCH[2]}
else
  printf 'cannot determine Yosys version from: %s -V\n' "${YOSYS_COMMAND:-yosys}" >&2
  exit 1
fi

external_slang=0
if (( major == 0 && minor < 67 )); then
  external_slang=1
fi
