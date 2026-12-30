# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

[[ ${BENCH_FUSEMACC-} == [01] ]] || {
  printf 'FUSEMACC must be 0 or 1\n' >&2
  exit 2
}

source "$common_dir/openroad-launcher.sh"
