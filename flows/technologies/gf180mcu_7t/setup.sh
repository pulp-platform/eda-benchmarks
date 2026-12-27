#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

revision=43beb45e4d323a76239de436db2df6732e9a689b
repository=https://github.com/google/globalfoundries-pdk-libs-gf180mcu_fd_sc_mcu7t5v0.git

if [[ -e technology || -L technology ]]; then
  printf '%s/technology already exists\n' "$PWD" >&2
  exit 1
fi

checkout=$(mktemp -d .technology.XXXXXX)
trap 'rm -rf -- "$checkout"' EXIT
git init -q "$checkout"
git -C "$checkout" remote add origin "$repository"
git -C "$checkout" fetch --depth 1 origin "$revision"
git -C "$checkout" checkout --detach FETCH_HEAD

mv -T -- "$checkout" technology
trap - EXIT
