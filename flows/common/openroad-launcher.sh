# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

threads=${BENCH_INTRA_THREADS:-1}
[[ $threads =~ ^[1-9][0-9]*$ ]] || {
  printf 'intra-target threads must be a positive integer: %s\n' "$threads" >&2
  exit 2
}

launcher=${OPENROAD_COMMAND:-openroad}
executable=$(command -v -- "$launcher") || {
  printf 'OpenROAD launcher not found: %s\n' "$launcher" >&2
  exit 127
}
[[ $executable == /* ]] || executable=$PWD/$executable
