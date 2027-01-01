# Copyright (c) 2026 ETH Zurich and University of Bologna.
# SPDX-License-Identifier: Apache-2.0

list_verilator_testcases() {
  local testcase
  local -a testcases
  if [[ -f $data_dir/testcases.txt ]]; then
    mapfile -t testcases < "$data_dir/testcases.txt"
    (( ${#testcases[@]} > 0 )) || { printf 'No simulation testcases listed\n' >&2; exit 1; }
    local -A seen_testcases=()
    for testcase in "${testcases[@]}"; do
      [[ $testcase =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ && -z ${seen_testcases[$testcase]:-} ]] || {
        printf 'Invalid or duplicate simulation testcase: %s\n' "$testcase" >&2; exit 1;
      }
      seen_testcases[$testcase]=1
    done
    printf '%s\n' "${testcases[@]}"
  else
    printf '@default\n'
  fi
}

check_verilator_inputs() {
  if [[ $operation == build && ${BENCH_PROBES-} != [01] ]]; then
    printf 'PROBES must be 0 or 1\n' >&2
    exit 2
  fi
  if [[ $operation == build && -z ${VERILATOR_COMMAND:-} ]]; then
    printf 'Set VERILATOR_COMMAND to a Verilator executable compatible with the selected design.\n' >&2
    exit 2
  fi
  local make_flags=${MAKEFLAGS:-}
  if [[ $operation != run && ${make_flags%% *} == *n* ]]; then
    printf 'Would invoke %s for %s/%s\n' "$operation" "$target" "$test_name"
    exit
  fi
  if [[ $operation == build ]] && ! command -v -- "$VERILATOR_COMMAND" >/dev/null; then
    printf 'Verilator not found: %s\n' "$VERILATOR_COMMAND" >&2
    exit 127
  fi
  [[ -s $test_dir/filelist.f ]] || {
    printf 'Missing Verilator input: %s/filelist.f\n' "$test_dir" >&2
    exit 2
  }
  [[ $top =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || {
    printf 'Invalid Verilator top: %s\n' "$top" >&2
    exit 2
  }
  [[ $seed =~ ^[1-9][0-9]*$ ]] || {
    printf 'SEED must be a positive integer\n' >&2
    exit 2
  }
  [[ $timeout_seconds =~ ^[0-9]+$ ]] || {
    printf 'TIMEOUT must be a nonnegative integer (0 disables the limit)\n' >&2
    exit 2
  }
  command -v timeout >/dev/null
}

run_timed() {
  local phase=$1 log=$2 status
  shift 2
  timeout --kill-after=5s "${timeout_seconds}s" "$@" 2>&1 | tee "$log" && return 0
  status=$?
  if (( status == 124 )); then
    printf '%s timed out after %s seconds: %s\n' "$phase" "$timeout_seconds" "$log" | tee -a "$log" >&2
  else
    printf '%s failed (exit %s): %s\n' "$phase" "$status" "$log" >&2
  fi
  return "$status"
}

build_verilator() (
  local verilator_executable verilator_filelist=$1 args_file=${2:-}
  local verilator_root args arg directory source entry original_filelist
  local host_cflags host_ldflags
  local -a host_packages extra_args=() cpp_sources=()

  verilator_executable=$(command -v -- "$VERILATOR_COMMAND")
  [[ $verilator_executable == /* ]] || verilator_executable=$PWD/$verilator_executable
  if [[ ${verilator_executable##*/} == verilator-cli ]]; then
    export PATH="${verilator_executable%/*}:$PATH"
    verilator_root=$("${verilator_executable%/*}/python" -c \
      'import pathlib, verilator; print(pathlib.Path(verilator.__file__).resolve().parent)')
    verilator_executable="$verilator_root/bin/verilator"
    export VERILATOR_ROOT="$verilator_root"
    export MAKEFLAGS="${MAKEFLAGS:-} CFG_CXXFLAGS_PCH_I=-include"
    if [[ -z ${CXXFLAGS+x} ]]; then
      export CXXFLAGS='--std=c++20'
    fi
  fi

  cd -- "$variant_dir"
  if [[ $BENCH_PROBES == 1 ]]; then
    extra_args+=(+define+PULP_BENCHMARK_PROBES=1 -CFLAGS -DPULP_BENCHMARK_PROBES=1)
  fi
  if [[ -f $test_dir/verilator.vlt ]]; then
    extra_args+=("$test_dir/verilator.vlt")
  fi
  for args in "$test_dir/verilator.args" "$args_file"; do
    [[ -f $args ]] || continue
    while IFS= read -r arg || [[ -n $arg ]]; do
      [[ -z $arg || $arg == \#* ]] || extra_args+=("$arg")
    done < "$args"
  done

  if [[ -f $test_dir/cpp_include_dirs.txt ]]; then
    while IFS= read -r directory || [[ -n $directory ]]; do
      [[ -n $directory ]] || continue
      extra_args+=(-CFLAGS "-I$variant_dir/$directory")
    done < "$test_dir/cpp_include_dirs.txt"
  fi

  if [[ -f $test_dir/pkg_config.txt ]]; then
    mapfile -t host_packages < "$test_dir/pkg_config.txt"
    command -v pkg-config >/dev/null
    pkg-config --exists "${host_packages[@]}" || {
      printf 'Missing host libraries: %s. Set PKG_CONFIG_PATH to their lib/pkgconfig directory.\n' "${host_packages[*]}" >&2
      exit 1
    }
    host_cflags=$(pkg-config --cflags "${host_packages[@]}")
    host_ldflags=$(pkg-config --libs "${host_packages[@]}")
    [[ -z $host_cflags ]] || extra_args+=(-CFLAGS "$host_cflags")
    [[ -z $host_ldflags ]] || extra_args+=(-LDFLAGS "$host_ldflags")
  fi

  if [[ -f $test_dir/cpp_files.txt ]]; then
    while IFS= read -r source || [[ -n $source ]]; do
      [[ -n $source ]] || continue
      cpp_sources+=("$variant_dir/$source")
    done < "$test_dir/cpp_files.txt"
  fi

  extra_args+=("${@:3}")
  for arg in "${extra_args[@]}"; do
    if [[ $arg == --hierarchical ]]; then
      original_filelist=$verilator_filelist
      verilator_filelist="$build_dir/sources.f"
      : > "$verilator_filelist"
      while IFS= read -r entry || [[ -n $entry ]]; do
        if [[ $entry == +* ]]; then
          extra_args+=("$entry")
        else
          printf '%s\n' "$entry" >> "$verilator_filelist"
        fi
      done < "$original_filelist"
      break
    fi
  done
  MAKE="$common_dir/verilator-make.sh" run_timed Build "$log_dir/build.log" "$verilator_executable" \
    -Wno-fatal \
    --top-module "$top" --Mdir "$build_dir" \
    "${extra_args[@]}" -f "$verilator_filelist" "${cpp_sources[@]}"
)

run_verilator() (
  local testcase=$1 case_data_dir=$data_dir directory arg
  local python_key python_cache python_venv
  local args_file selected_seed=$seed
  local -a args_files=("$test_dir/run.args") run_args=() simulation_command
  if [[ $testcase == @default ]]; then
    directory="$log_dir"
  else
    [[ $testcase =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]] || {
      printf 'Invalid simulation testcase: %s\n' "$testcase" >&2; exit 2;
    }
    directory="$log_dir/$testcase"
    case_data_dir="$data_dir/$testcase"
    args_files+=("$case_data_dir/run.args")
  fi

  for args_file in "${args_files[@]}"; do
    [[ -f $args_file ]] || continue
    while IFS= read -r arg || [[ -n $arg ]]; do
      [[ -z $arg || $arg == \#* ]] && continue
      arg=${arg//'${DATA_DIR}'/$data_dir}
      run_args+=("$arg")
      [[ $arg != +verilator+seed+* ]] || selected_seed=${arg#+verilator+seed+}
    done < "$args_file"
  done

  simulation_command=("$build_dir/V$top")
  if [[ -f $data_dir/run.py ]]; then
    python_key=$(
      {
        sha256sum "$data_dir/requirements.txt"
        "$python_command" -c 'import os, sys; print(os.path.realpath(sys.executable)); print(sys.version)'
      } | sha256sum | cut -d ' ' -f1
    )
    python_cache="$variant_dir/build/python/$test_name"
    python_venv="$python_cache/$python_key"
    mkdir -p "$python_cache" "$log_dir"
    (
      flock 9
      if [[ ! -f $python_venv/.ready || ! -x $python_venv/bin/python ]]; then
        printf 'Preparing Python environment for %s/%s\n' "$target" "$test_name"
        "$python_command" -m venv --clear "$python_venv"
        "$python_venv/bin/python" -m pip install --disable-pip-version-check --no-cache-dir \
          -r "$data_dir/requirements.txt" 2>&1 | tee "$log_dir/python-setup.log"
        touch "$python_venv/.ready"
      fi
    ) 9> "$python_cache/.lock"
    simulation_command=("$python_venv/bin/python" -B "$data_dir/run.py" "$case_data_dir" "$build_dir/V$top")
  fi

  printf 'Running %s/%s/%s (seed %s)\n' "$target" "$test_name" "$testcase" "$selected_seed"
  mkdir -p "$directory/logs"
  cd -- "$directory"
  ln -sfn "$variant_dir/verilator" verilator
  trap 'rm -- verilator' EXIT

  run_timed Simulation "$directory/run.log" "${simulation_command[@]}" \
    "+verilator+seed+$seed" "${run_args[@]}"
  grep -Fxq -- 'TEST PASSED' run.log || {
    printf 'Simulation exited without its success message: %s/run.log\n' "$directory" >&2
    return 1
  }
)
