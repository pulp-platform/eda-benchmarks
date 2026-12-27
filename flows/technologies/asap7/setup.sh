#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

revision=c16552dd5663bc29c8926ac808889f26f8adaa45
repository=https://github.com/The-OpenROAD-Project/asap7sc7p5t_28.git

if [[ -e technology || -L technology ]]; then
  printf '%s/technology already exists\n' "$PWD" >&2
  exit 1
fi

checkout=$(mktemp -d .technology.XXXXXX)
trap 'rm -rf -- "$checkout"' EXIT
git init -q "$checkout"
git -C "$checkout" remote add origin "$repository"
git -C "$checkout" fetch --depth 1 --filter=blob:none origin "$revision"
git -C "$checkout" sparse-checkout set --cone LIB/NLDM LEF techlef_misc
git -C "$checkout" checkout --detach FETCH_HEAD

liberty=$checkout/LIB/NLDM
for vt in RVT LVT SLVT; do
  for archive in "$liberty"/asap7sc7p5t_*_"${vt}"_TT_nldm_*.lib.7z; do
    7z e -y -o"$liberty" "$archive"
  done
done

mv -T -- "$checkout" technology
trap - EXIT
