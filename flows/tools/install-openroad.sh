#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
revision=4aac927ba450a5163d02dab33924e9db396c1d1f
repository=https://github.com/The-OpenROAD-Project/OpenROAD.git
usage="Usage: $0 [installation-directory]"

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
  printf '%s\n' "$usage"
  exit 0
fi
if (( $# > 1 )); then
  printf '%s\n' "$usage" >&2
  exit 2
fi

build_dir="$here/build/openroad"
prefix=${1:-$here/install/openroad}
mkdir -p "$prefix" "$build_dir"
prefix=$(cd "$prefix" && pwd)
source_dir="$build_dir/source"
patches=("$here"/patches/openroad/*.patch)

(
  if [[ ! -d $source_dir/.git ]]; then
    git init -q "$source_dir"
    git -C "$source_dir" remote add origin "$repository"
  fi
  if ! git -C "$source_dir" cat-file -e "$revision^{commit}" 2>/dev/null; then
    git -C "$source_dir" fetch --depth 1 origin "$revision"
  fi
  git -C "$source_dir" checkout --detach --force "$revision"
  git -C "$source_dir" submodule update --init --recursive --depth 1
  for patch in "${patches[@]}"; do
    git -C "$source_dir" apply --index "$patch"
  done

  cd "$source_dir"
  BAZELISK_HOME="$build_dir/bazelisk" bazelisk --batch \
    --host_jvm_args=-XX:+PerfDisableSharedMem \
    --output_user_root="$build_dir/bazel" build --config=release --//:platform=cli \
    --repo_env=RULES_PYTHON_PYCACHE_DIR="$build_dir/pycache" \
    --jobs="${JOBS:-1}" --remote_cache= \
    --disk_cache="$build_dir/disk-cache" --repository_cache="$build_dir/repository" \
    --symlink_prefix="$build_dir/bazel-" //:openroad
  install -D "$build_dir/bazel-bin/openroad/openroad" "$prefix/bin/openroad"
  "$prefix/bin/openroad" -version
) >&2

printf '%s\n' "$prefix/bin/openroad"
