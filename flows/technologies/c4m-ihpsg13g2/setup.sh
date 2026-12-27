#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

revision=d5d6f48e2a577cb8f44ae197cb659742bf77a565
repository=https://github.com/lip6/coriolis-pdk-ihpsg13g2-c4m.git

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
