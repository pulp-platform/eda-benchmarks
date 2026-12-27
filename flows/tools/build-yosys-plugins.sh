#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
build_dir="$here/build/yosys"
mkdir -p "$build_dir"

for name in aig-boundary alumacc-booth; do
  plugin="$build_dir/$name.so"
  rm -f -- "$plugin"
  "${YOSYS_CONFIG:-yosys-config}" --build "$plugin" "$here/yosys-plugins/$name.cc"
done
