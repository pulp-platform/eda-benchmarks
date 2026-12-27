# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

[[ ${BENCH_FUSEMACC-} == [01] ]] || {
  printf 'FUSEMACC must be 0 or 1\n' >&2
  exit 2
}

export BENCH_PRUNE_RVFI=${BENCH_PRUNE_RVFI:-0}
[[ $BENCH_PRUNE_RVFI == 0 || $BENCH_PRUNE_RVFI == 1 ]] || {
  printf 'PRUNE_RVFI must be 0 or 1\n' >&2
  exit 2
}

source "$common_dir/openroad-launcher.sh"
