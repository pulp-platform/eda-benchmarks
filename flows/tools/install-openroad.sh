#!/usr/bin/env bash
# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
revision=5fdd3182fe927db38d80aaf82111b47540d912a9
repository=https://github.com/The-OpenROAD-Project/OpenROAD.git
usage="Usage: $0 [installation-directory | --name | --check installation-directory]"

recipe_key() {
  (
    cd "$here"
    sha256sum install-openroad.sh patches/openroad/*.patch patches/openroad/LICENSE.Yosys
  ) | sha256sum | cut -d' ' -f1
}

case ${1:-} in
  --name) printf 'openroad-%s\n' "$(recipe_key | cut -c1-12)"; exit 0 ;;
  --check)
    install_dir=${2:?Pass the installation directory}
    [[ -x $install_dir/bin/openroad && -f $install_dir/.setup-key ]] &&
      [[ $(<"$install_dir/.setup-key") == "$(recipe_key)" ]] || exit 1
    exit 0 ;;
esac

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
    --jobs="${JOBS:-1}" --remote_cache= --experimental_remote_downloader= \
    --disk_cache="$build_dir/disk-cache" --repository_cache="$build_dir/repository" \
    --symlink_prefix="$build_dir/bazel-" //:openroad //openroad/web:third_party_licenses
  install -D "$build_dir/bazel-bin/openroad/openroad" "$prefix/bin/openroad"
  version=$("$prefix/bin/openroad" -version | awk 'NR == 1 {print $1}')
  printf '%s\n' "$version"

  licenses="$prefix/share/licenses/openroad"
  mkdir -p "$licenses"
  cp packaging/release/LICENSE.* "$here"/patches/openroad/LICENSE.Yosys "$licenses/"
  cp LICENSE "$licenses/LICENSE.BSD-3-Clause"
  cp openroad/sta/LICENSE "$licenses/LICENSE.GPL-3.0"
  cp openroad/web/fonts/LICENSE "$licenses/LICENSE.DejaVu-Bitstream-Vera"
  cp third-party/linenoise/LICENSE "$licenses/LICENSE.linenoise"
  cp openroad/ppl/src/munkres/LICENSE "$licenses/LICENSE.munkres"
  cp third-party/gif-h/LICENSE "$licenses/LICENSE.gif-h"
  cp openroad/gui/resources/google_icons/LICENSE "$licenses/LICENSE.google-icons"
  cp openroad/odb/src/def/LICENSE.TXT "$licenses/LICENSE.def-lef"
  cp "$build_dir/bazel-bin/openroad/web/bundle/THIRD_PARTY_LICENSES.txt" "$licenses/THIRD-PARTY-LICENSES-WEB.txt"
  render_notice() {
    sed -e "s|@VERSION@|$version|g" \
        -e "s|@SOURCE_URL@|${repository%.git}/tree/$revision|g" \
        -e 's|/usr/share/|share/|g; s|usr/bin/openroad|bin/openroad|' \
        -e 's|, and Qt Charts (GPL-3.0-only), together with Qt Base|,|' \
        -e 's|^GLPK (GPL-3.0-or-later), and Qt Charts (GPL-3.0-only)|and GLPK (GPL-3.0-or-later)|' \
        -e 's|^OpenROAD includes, embeds, or statically links the following third-party$|These notices also cover GUI components omitted from the CLI. Third-party|' \
        "packaging/release/$1.template"
  }
  render_notice copyright > "$licenses/copyright"
  render_notice third-party-notices > "$licenses/THIRD-PARTY-NOTICES"
  recipe_key > "$prefix/.setup-key"
) >&2

printf '%s\n' "$prefix/bin/openroad"
