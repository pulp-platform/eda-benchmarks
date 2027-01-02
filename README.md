# PULP benchmark suite

This repository prepares and exports RTL files of PULP and some external designs with minimalistic synthesis flows and top-level simulation testbenches.


## Get started

Download a prepared benchmark tarball from the release's **Assets** on GitHub's [Releases page](../../releases):

- `pulp-benchmarks-v<version>.tar.gz`: RTL-only package for elaboration and synthesis.
- `pulp-benchmarks-v<version>-simulation.tar.gz`: RTL plus testbenches, firmware, and simulation data.

The simulation package is a superset of the RTL-only package; you only need one archive.

Both archives extract to `pulp-benchmarks-v<version>/`. Extract the one you need into a fresh directory and run the commands below from there. Automatic source-code archives do not contain the prepared RTL. Generating from source is not necessary for normal use.


<details>
<summary>Generate from source</summary>

Generating from source requires Linux with Bash 4 or newer, Git, and GNU utilities. Automatic Bender installation additionally requires curl, tar with xz support, and a SHA-256 utility. To install the prerequisites for all benchmarks on Ubuntu:

```sh
sudo apt-get install bash build-essential ca-certificates cmake coreutils curl findutils \
  autoconf automake bison flex gawk git libgmp-dev libmpfr-dev libmpc-dev \
  libxml-simple-perl openjdk-17-jre-headless perl python3 \
  python3-venv sed tar xz-utils
```

Generation and test preparation require Java 17, Perl with `XML::Simple`, Make, GCC/G++, cpp, CMake 3.24 or newer, and Python 3.10 or newer with `venv` and pip (Python 3.11 or newer for Snitch). Java is selected through `JAVA`, `JAVA_HOME/bin/java`, or `java` from `PATH`, in that order. Set `PYTHON` to select the Python interpreter; setup creates virtual environments for Python dependencies as needed.

From a Git clone of this repository, generate every benchmark with:

```sh
./setup.sh
```

To collect only one variant, pass its target name:

```sh
./setup.sh ibex.minimal
```

The collected, self-contained RTL package is written to `benchmarks/`. If that directory already exists, `setup.sh` leaves it unchanged and exits with an error code. `setup.sh` initializes only the design submodules in `deps/` needed by the selected benchmarks, checks out locked dependencies, applies the required source patches, and generates relocatable file lists. Hardware patches applied during setup live in this repository's `patches/` directory, including copies of required upstream patches.

A custom dependency management tool, Bender, is used. It is set up locally by `setup.sh`, so no separate Bender installation is required. The Bender recipes and automatic dependency/filelist flow are described in [`bender/README.md`](bender/README.md).

Simulation preparation is enabled by default. For each selected design, root setup runs `testbenches/<design>/setup.sh` to prepare firmware, verification sources, and test data before export. Use `SIMULATION=0 ./setup.sh [design.variant]` to export synthesis sources only. Compiler installers under `testbenches/<design>/tools/` pin the firmware toolchains. They reuse the corresponding versioned compiler on `PATH`, or download/build it when absent. `JOBS` controls build parallelism and defaults to 1. Setup retains build tools and virtual environments unless `KEEP_BUILD_TOOLS=0` is set.


## Repository layout

```text
deps/        upstream design repositories pinned through git submodule
bender/      variant-specific Bender recipes and dependency locks
patches/     source patches applied while preparing benchmarks
support/     shared RTL stubs
flows/       flow files
testbenches/ simulation preparation scripts and support files
```

Prepared RTL, headers, variant-specific file lists, constraints, and flow scripts are written to the `benchmarks/` directory. Change directory to the `benchmarks/` directory to run the flows.

</details>

<!-- BEGIN DISTRIBUTION README -->

## Package layout

```text
<design>/
  main/                         primary upstream source tree
  dependencies/                 dependency source trees
  support/                      RTL stubs
  data/                         shared simulation support and test data
  variants/<variant>/
    *.sv                        benchmark top/wrapper sources
    <technology>/default.sdc    technology-specific constraints (ASAP7 only)
    <flow>.tcl                  optional synthesis or AIG export override
    blackboxes.tcl              black-box module names
    <tool>-slang.args           optional Slang arguments for yosys or syn
    filelist.f                  RTL file list
    data/                       variant-specific simulation support and test data
    verilator/<testbench>/      RTL simulation file list and shared test settings
    verilator-netlist/
      <testbench>/              post-synthesis simulation file list and additional test settings
targets.mk                      target list
testbenches.mk                  testbench tops for exported simulation tests
tools/install-verilator.sh      optional installer for the design's pinned simulator
tools/install-openroad.sh       builds OpenROAD with the Syn patches
tools/install-spike.sh          installs the pinned Spike
tools/build-yosys-plugins.sh    builds the Yosys plugins
tools/yosys-plugins/            Yosys plugin sources
tools/patches/openroad/         OpenROAD Syn patches
tools/abc_db/                   bundled ABC Lazy Man's Synthesis library
Makefile                        flow entry point
common/
  <flow>.sh                     flow launcher
  <flow>.tcl                    default Tcl script for flows that use one
  <flow>/                       Python helpers for aig-map, repair-netlist, and verilator-netlist
  <tool>-launcher.sh            shared command setup for yosys, syn, and openroad
  <tool>-routines.tcl           shared routines for yosys and syn
  verilator-routines.sh         shared Verilator routines
  verilator-make.sh             GNU Make jobserver integration
  slang-args.tcl                shared Slang options
  aig-opt.script                ABC optimization script
  stubs/latches.v               generic latch boundaries for Syn AIG export
  convert_blackbox_metadata.py  shared black-box metadata conversion
  backup.sh                     timestamped output backups
technologies/common/derive_functional_models.tcl
                                shared functional model generation and latch handling
technologies/<technology>/
  setup.sh                      technology setup
  technology/                   user-provided technology collateral
  <tool>/setup.tcl              technology setup for yosys, syn, or openroad
  yosys/derive_functional_models.tcl
                                functional cell model generation for simulation
LICENSE                         license and third-party notices
```


## Included designs

Cell counts are approximate estimates. Clock periods are approximate synthesis targets for ASAP7 recorded in the included SDC files, not measured or guaranteed achieved frequencies. The ASAP7 SDC files express time values in picoseconds; the table shows clock periods in nanoseconds. Clock periods marked `TBD` are to be determined, and the corresponding SDC values are provisional.

| Design         | Variant         | Cell count | Clock period | Description                                             |
| -------------- | --------------- | ---------: | -----------: | ------------------------------------------------------- |
| Ara            | `default`       |         1M |       1.0 ns | RISC-V vector accelerator.                              |
| Cheshire       | `default`       |       500k |       1.0 ns | Linux-capable RISC-V SoC built around CVA6.             |
| CV32E40P       | `default`       |        20k |       1.0 ns | Compact 32-bit embedded RISC-V core.                    |
| CVA6           | `default`       |       200k |       1.0 ns | 64-bit application-class RISC-V core.                   |
| CVFPU          | `fp32_fma`      |        10k | (I/O) 1.5 ns | FP32 fused multiply-add datapath (combinational).       |
| CVFPU          | `full`          |       200k |       2.0 ns | Multi-format floating-point unit.                       |
| Ibex           | `minimal`       |        20k |       1.0 ns | Compact 32-bit RISC-V core configuration.               |
| Ibex           | `full`          |       500k |       1.0 ns | Feature-rich 32-bit RISC-V core configuration.          |
| ITA            | `default`       |       500k |       1.0 ns | Integer transformer-attention accelerator.              |
| MemPool        | `minpool`       |         1M |       3.0 ns | Shared-L1 many-core system with 16 RISC-V cores.        |
| MemPool        | `mempool`       |        10M |          TBD | Shared-L1 many-core system with 256 RISC-V cores.       |
| MemPool        | `terapool`      |        50M |          TBD | Shared-L1 many-core system with 1024 RISC-V cores.      |
| NVDLA          | `top`           |         1M |       1.0 ns | NVIDIA deep-learning accelerator (`nv_small_256_full`). |
| O-POPE         | `default`       |       500k |       1.0 ns | Pipelined outer-product GEMM accelerator.               |
| PULP C910      | `default`       |         1M |       1.0 ns | AXI-wrapped 64-bit T-Head C910 RISC-V core.             |
| RedMulE        | `default`       |         5M |       1.5 ns | Reduced-precision matrix-multiplication accelerator.    |
| Serial Link    | `default`       |        10k |       0.5 ns | PULP chip-to-chip serial-link controller.               |
| Snitch Cluster | `minimal`       |         1M |       1.0 ns | Minimal cluster with one compute and one DMA core.      |
| Snitch Cluster | `default`       |         2M |       2.0 ns | Default cluster with eight compute and one DMA core.    |
| Snitch Cluster | `default_latch` |         2M |       2.0 ns | Default cluster using latch-based core register files.  |
| Snitch Cluster | `occamy`        |       100M |          TBD | Occamy-scale aggregate of 48 default clusters.          |
| Spatz          | `default`       |         2M |       2.0 ns | Compact RISC-V vector coprocessor cluster.              |
| SPI Host       | `default`       |        20k |       0.5 ns | PULP-maintained OpenTitan SPI host controller.          |


## Synthesis tools

While Yosys 0.67 and newer include the Slang-based SystemVerilog frontend and do not require a separate plugin, older Yosys versions must be able to find the `slang.so` plugin. The flow detects the Yosys version and loads the plugin only when necessary.

By default the flow executes `yosys`. Set `YOSYS_COMMAND` to select a specific installation or executable path:

```sh
make <flow> YOSYS_COMMAND="/path/to/yosys"
```

Build the pinned OpenROAD command-line executable with the bundled Syn patches using Git and Bazelisk. The installer builds in `tools/build/openroad/` and prints the executable path, which defaults to `tools/install/openroad/bin/openroad`.

```sh
OPENROAD_COMMAND=$(bash tools/install-openroad.sh) && export OPENROAD_COMMAND
```


## Elaboration check

Run the AST compilation check for every variant with:

```sh
make elaborate AST=1 INTRA_THREADS=8
```

Run the full Yosys elaboration check for a selected variant with `DESIGN`.

```sh
make elaborate DESIGN=ibex.minimal
```

Design variants are listed in `targets.mk`. To list designs with their available technologies and simulation tests, run:

```sh
make list
```

By default, the flow converts the compiled design into Yosys IR, checks its hierarchy, and prints statistics. With `AST=1`, it stops after Slang fully compiles the AST, before conversion to Yosys IR. This avoids full Yosys elaboration, but large variants can still require substantial RAM. With `AST=1 INTRA_THREADS=8`, measured peak RAM was approximately 32 GiB for `mempool.terapool` and 57 GiB for `snitch_cluster.occamy`.

`INTRA_THREADS` sets the number of Slang workers within each process, while GNU Make's `-j` controls how many variants run concurrently. With `AST=0`, set `YOSYS_FULLY_FLATTEN=1` to flatten the elaborated design before reporting statistics.

Internally, `common/elaborate.sh` changes to each variant directory and invokes `common/elaborate.tcl` with the local `filelist.f`. An optional `yosys-slang.args` supplies additional Slang arguments used by both elaboration and synthesis.

Elaboration logs are written to `<design>/variants/<variant>/logs/elaborate.log`. Before each run, an existing log is renamed to `elaborate-<timestamp>.log` in the same directory.


## Synthesis

### Technology setup

All four technologies support Yosys synthesis, AIG mapping, and post-synthesis simulation. Syn and netlist repair currently support only ASAP7.

To automate the steps below, run `bash technologies/<technology>/setup.sh` from the package root. The script exits with an error if `technologies/<technology>/technology` already exists.

For ASAP7, Yosys, Syn, AIG mapping, and post-synthesis simulation use the RVT TT NLDM Liberty files in `technologies/asap7/technology/LIB/NLDM/`. Syn also needs the technology LEF in `techlef_misc/` and the RVT cell LEF in `LEF/`. Netlist repair additionally requires the LVT and SLVT TT NLDM Liberty files and matching cell LEFs.

If you already have an ASAP7 checkout with the required Liberty files extracted, link it into place:

```sh
ln -s /path/to/asap7 technologies/asap7/technology
```

To prepare a fresh ASAP7 checkout for all flows, run the following commands from the package root with Git and `7z` installed.

```sh
technology=technologies/asap7/technology
revision=c16552dd5663bc29c8926ac808889f26f8adaa45
git init "$technology"
git -C "$technology" remote add origin https://github.com/The-OpenROAD-Project/asap7sc7p5t_28.git
git -C "$technology" fetch --depth 1 --filter=blob:none origin "$revision"
git -C "$technology" sparse-checkout set --cone LIB/NLDM LEF techlef_misc
git -C "$technology" checkout --detach FETCH_HEAD
for vt in RVT LVT SLVT; do
  for archive in "$technology"/LIB/NLDM/asap7sc7p5t_*_"${vt}"_TT_nldm_*.lib.7z; do
    7z e -y -o"$technology/LIB/NLDM" "$archive"
  done
done
```

<details>
<summary>Set up other technologies</summary>

For `gf180mcu_7t`, `gf180mcu_9t`, and `c4m-ihpsg13g2`, you can link an existing checkout or fetch the pinned revision.

<details>
<summary>Instructions for gf180mcu_7t</summary>

Link an existing native 7-track library checkout:

```sh
ln -s /path/to/globalfoundries-pdk-libs-gf180mcu_fd_sc_mcu7t5v0 technologies/gf180mcu_7t/technology
```

Or fetch the pinned library revision with Git.

```sh
technology=technologies/gf180mcu_7t/technology
revision=43beb45e4d323a76239de436db2df6732e9a689b
git init "$technology"
git -C "$technology" remote add origin https://github.com/google/globalfoundries-pdk-libs-gf180mcu_fd_sc_mcu7t5v0.git
git -C "$technology" fetch --depth 1 origin "$revision"
git -C "$technology" checkout --detach FETCH_HEAD
```

Setup combines the header `liberty/gf180mcu_fd_sc_mcu7t5v0__tt_025C_5v00.lib` with matching per-cell files under `cells/` (TT, 25 degrees Celsius, 5 V). Yosys writes the assembled Liberty file to `results/yosys/`. Post-synthesis simulation assembles its own copy in the simulator build directory. Select this flow with `TECH=gf180mcu_7t`.

</details>

<details>
<summary>Instructions for gf180mcu_9t</summary>

Link an existing native 9-track library checkout:

```sh
ln -s /path/to/globalfoundries-pdk-libs-gf180mcu_fd_sc_mcu9t5v0 technologies/gf180mcu_9t/technology
```

Or fetch the pinned library revision with Git.

```sh
technology=technologies/gf180mcu_9t/technology
revision=3781fd2951da6e3dc4600e52d997398a9463caeb
git init "$technology"
git -C "$technology" remote add origin https://github.com/google/globalfoundries-pdk-libs-gf180mcu_fd_sc_mcu9t5v0.git
git -C "$technology" fetch --depth 1 origin "$revision"
git -C "$technology" checkout --detach FETCH_HEAD
```

Setup combines the header `liberty/gf180mcu_fd_sc_mcu9t5v0__tt_025C_5v00.lib` with matching per-cell files under `cells/` (TT, 25 degrees Celsius, 5 V). Yosys writes the assembled Liberty file to `results/yosys/`. Post-synthesis simulation assembles its own copy in the simulator build directory. Select this flow with `TECH=gf180mcu_9t`.

</details>

<details>
<summary>Instructions for c4m-ihpsg13g2</summary>

Link an existing packaged C4M/IHP library checkout:

```sh
ln -s /path/to/coriolis-pdk-ihpsg13g2-c4m technologies/c4m-ihpsg13g2/technology
```

Or fetch the pinned library revision with Git.

```sh
technology=technologies/c4m-ihpsg13g2/technology
revision=d5d6f48e2a577cb8f44ae197cb659742bf77a565
git init "$technology"
git -C "$technology" remote add origin https://github.com/lip6/coriolis-pdk-ihpsg13g2-c4m.git
git -C "$technology" fetch --depth 1 origin "$revision"
git -C "$technology" checkout --detach FETCH_HEAD
```

Setup uses `libs.ref/StdCellLib/liberty/StdCellLib_nom.lib` (nominal core cells). This flow uses the C4M library rather than upstream IHP's `sg13g2_stdcell` library.

</details>

These technologies do not include SDC files. The synthesis flows perform cell mapping without reading timing constraints.

</details>


### Yosys flow

After installing the technology files and confirming that the design elaborates successfully, run Yosys synthesis with:

```sh
make yosys DESIGN=ibex.minimal TECH=asap7
```

Set `TECH` explicitly for `yosys`, `syn`, `aig-map`, `repair-netlist`, and `verilator-netlist`. To select multiple technologies, use a space-separated list such as `TECH="asap7 gf180mcu_7t"` for Yosys. Omitting `DESIGN` runs Yosys on every exported variant for the selected technologies. With `CHECK=0` (the default), the highest measured peak RAM was approximately 104 GiB for `mempool.terapool`, followed by the second-highest at approximately 36 GiB for `redmule.default`.

For each target, `common/yosys.sh` enters the variant directory and runs the variant's `yosys.tcl` when present, otherwise `common/yosys.tcl`. The flow uses common routines in `common/yosys-routines.tcl` as well as the variant's `blackboxes.tcl` and any optional `yosys-slang.args`.

The provided synthesis script is minimalistic. It uses `proc -noopt`, then `opt_clean` and `memory_collect` to prepare cells for hierarchy cost estimation, preserves black-box boundaries, and partially flattens the design using `keep_hierarchy -min_cost 5000` followed by `flatten`. The shared custom flow runs `opt -noff -hier`, `check`, `memory_map`, `wreduce`, and `peepopt`. It then applies the selected Booth and MACC passes before `techmap`, followed by `opt -noff`, `opt_dff`, and `opt_clean`. Each technology defines `map_latches` in its `yosys/setup.tcl` to map latches before flip-flop and combinational cell mapping. Flip-flop legalization is handled internally by `dfflibmap`.

Set `YOSYS_SYNTH=synth` to use the built-in flow of Yosys. Pass additional options in the same string, for example `YOSYS_SYNTH="synth -noshare"`. The flow adds `-noabc` and the top module. By default, `YOSYS_SYNTH` is empty and the custom flow runs. Set `YOSYS_FULLY_FLATTEN=1` on `make yosys` to flatten synthesizable hierarchy (within each synthesis stage for mempool and snitch_cluster variants).

Word-level multiply-accumulate fusion is used by default. Set `FUSEMACC=0` to disable fusion. When using built-in `synth`, this passes `-noalumacc` to built-in `synth`. `YOSYS_BOOTH=1 FUSEMACC=0` runs Yosys's native `booth` pass. With `YOSYS_BOOTH=1 FUSEMACC=1`, the custom flow runs `alumacc-booth` for fused multiply-accumulate cells, then native `booth` for any remaining multipliers. Build the plugin first with `tools/build-yosys-plugins.sh`. The plugin follows the native pass's minimum widths of 4 bits per operand and 8 bits for the result. `YOSYS_BOOTH` defaults to `0`.

By default, `PROBES=1` exposes optional outputs used by the testbenches. Set `PROBES=0` to omit them during elaboration, Yosys or Syn synthesis, or AIG export.

The largest variants use hierarchical synthesis to avoid elaborating and mapping the entire design at once. All three MemPool variants synthesize one shared tile implementation, the group interconnect, and the top-level system as separate stages. `snitch_cluster.default` and `snitch_cluster.default_latch` synthesize one shared implementation for the eight compute cores, a separate DMA core, and then the cluster. `snitch_cluster.occamy` uses the same core and cluster stages, then synthesizes the top level with 48 instances of the shared cluster. Each synthesized child becomes a boundary while its parent is processed. With `CHECK=1`, the emitted netlists are reloaded together for the final structural check.

The intermediate `check` calls above report RTL and mapped-design diagnostics without terminating synthesis. Enable the optional final netlist readback check with `make yosys TECH=asap7 CHECK=1` (default: `CHECK=0`). With this enabled, `check_results` clears the in-memory design, reloads the emitted netlists, and performs strict structural validation. Missing modules, port-width resizing, structural errors, and unmapped cells cause the Make target to fail. Note that enabling this check may substantially increase peak RAM usage compared with synthesis alone.

Yosys writes mapped Verilog (`.v`) and BLIF (`.blif`) netlists to `<design>/variants/<variant>/<technology>/results/yosys/`. Set `BLIF=0` to disable BLIF output. For hierarchical synthesis, `filelist.f` lists the mapped Verilog files in read order, with child implementations before their parents. Otherwise, it lists only `<top>.v`. For designs with SRAM black boxes, Yosys also writes `*.blackboxes.v` stubs and `blackbox-ports.json` separately. Yosys writes statistics to `<design>/variants/<variant>/<technology>/reports/yosys/synthesis.rpt`. With `CHECK=1`, it also writes `linked.rpt` in the same directory after checking the hierarchy. The log is `<design>/variants/<variant>/<technology>/logs/yosys.log`. Existing result and report directories and the log are backed up with timestamps before each run.


### Syn flow

The package also includes a flow for OpenROAD Syn. For ASAP7, use the Liberty files described above and place or link `asap7_tech_1x_201209.lef` under `technologies/asap7/technology/techlef_misc/` and `asap7sc7p5t_28_R_1x_220121a.lef` under `technologies/asap7/technology/LEF/`.

```sh
make syn DESIGN=serial_link.default TECH=asap7
```

Set `OPENROAD_COMMAND` to the path to the patched executable, which defaults to `openroad` on `PATH`. Syn writes mapped Verilog netlists to `<design>/variants/<variant>/<technology>/results/syn/`. Syn follows the same hierarchical synthesis and `filelist.f` conventions as Yosys. For designs with SRAM black boxes, `blackbox-ports.tsv` records their ports. The log is `<design>/variants/<variant>/<technology>/logs/syn.log`.

Syn supports four arithmetic options.

- `SYN_ADDER` accepts `han_carlson` (Han-Carlson, Syn's default) or `brent_kung` (Brent-Kung).
- `SYN_MULTIPLIER` accepts `wallace` (Syn's default Wallace tree), `yosys` (Yosys-style lowering), or `booth` (Booth encoding).
- `SYN_RCA_THRESHOLD` sets the maximum adder width that uses ripple carry. It defaults to `4`. Set it to `0` to disable the width-based cutoff.
- `FUSEMACC` enables word-level multiply-accumulate fusion by default (`1`). Set it to `0` to disable fusion.


### AIG flows

AIG flows export AIGs before technology mapping, flattening the logic (within each stage for hierarchical targets). Both flows accept the same options as the `yosys` and `syn` flows such as `FUSEMACC` and other arithmetic options, except flattening controls, `CHECK`, and `BLIF`.

Before running `make yosys-aig`, run `tools/build-yosys-plugins.sh` from the generated package. It builds the boundary exporter under `tools/build/yosys/` with `yosys-config` and a C++ compiler. Set `YOSYS_CONFIG` when running the script to use the command from the same installation as `YOSYS_COMMAND`. Yosys runs `setundef -undriven -zero` before writing each AIG.

```sh
make yosys-aig DESIGN=serial_link.default
make syn-aig DESIGN=serial_link.default
```

In the variant's `results/yosys-aig/` or `results/syn-aig/` directory, `modules.txt` lists module names. Non-hierarchical targets list only the top module, whereas hierarchical targets list one module per stage in child-first order. Each `<module>.aig` contains the combinational logic, and `<module>.json` describes how to reconnect ports, state, child instances, and black boxes.

#### Optimize an exported AIG

Export the AIG first, then select its result directory with `AIG_SOURCE`.

```sh
make aig-opt DESIGN=serial_link.default AIG_SOURCE=yosys-aig
make aig-opt DESIGN=serial_link.default AIG_SOURCE=syn-aig
```

The ABC path can be specified by `ABC_COMMAND` (default `yosys-abc`). By default, the target optimizes each AIG in `results/<AIG_SOURCE>/` by running `resyn`, LMS, `if -K 6`, `mfs2`, `strash`, `resyn`, LMS, `resyn2`, LMS, and `resyn2rs` in that order. Each LMS step runs `if -y -K 6` using the precomputed AIG database `tools/abc_db/lazy_man_synth_library.aig`. Alternatively, set `AIG_OPT_COMMANDS` to specify the sequence of ABC commands to apply. Set `AIG_OUTPUT` to name the output subdirectory. It defaults to `AIG_SOURCE`. The target writes the optimized AIGs, unchanged JSON files, and `modules.txt` to `results/aig-opt/<output>/`, the ABC transcript to `logs/aig-opt/<output>.log`, and the formatted report to `reports/aig-opt/<output>/`.

#### Map an exported AIG

Set `AIG_SOURCE` to a path relative to the variant's `results/` directory. The source directory must contain `modules.txt` and the corresponding AIG and JSON files.

```sh
make aig-map DESIGN=serial_link.default TECH=asap7 AIG_SOURCE=aig-opt/yosys-aig
make aig-map DESIGN=serial_link.default TECH=asap7 AIG_SOURCE=aig-opt/yosys-aig AIG_MAP_MODE=together
```

`aig-map` maps each module independently in Yosys. The default, `AIG_MAP_MODE=separate`, restores constant, pass-through, duplicate, and complementary AIG outputs in the wrapper, then runs `opt` and maps sequential cells before importing the AIG of the combinational part. With `AIG_MAP_MODE=together`, the flow imports the AIG before running `opt` and mapping sequential cells. Both modes then run the ABC mapping pass, mapping the AIG logic together with any logic introduced during flop mapping. Mapped netlists are written to `<design>/variants/<variant>/<technology>/results/aig-map/<AIG_SOURCE>/<module>.v`.

Alternatively, `AIG_MAP_MODE=direct` maps sequential cells as in `separate`. ABC reads the original combinational logic and the logic added during sequential mapping as a hierarchical BLIF file, flattens them, and maps them together. The output file contains the sequential wrapper and a `<module>_comb` child module written by ABC.

The target uses Python 3, `YOSYS_COMMAND`, `ABC_COMMAND`, and the selected technology's Yosys Liberty setup. Alongside the netlists, `aig-map` writes `filelist.f` following the Yosys read order, black-box stubs in `blackboxes.v`, and the original macro types and port definitions in `blackboxes.json`. The log is `<design>/variants/<variant>/<technology>/logs/aig-map/<AIG_SOURCE>.log`.

#### Repair and evaluate a mapped netlist

Run the mapping or synthesis target first. Set `NETLIST_SOURCE` to its output directory relative to `<design>/variants/<variant>/<technology>/results/`. OpenROAD reads the mapped Verilog files listed in that directory's `filelist.f`.

```sh
make repair-netlist DESIGN=serial_link.default TECH=asap7 NETLIST_SOURCE=aig-map/aig-opt/yosys-aig
```

OpenROAD loads the technology libraries and the variant's `default.sdc`, removes buffers, then runs electrical repair and setup timing repair before placement. It writes the repaired netlist `<top>.v` and a `filelist.f` listing only that file under `<design>/variants/<variant>/<technology>/results/repair-netlist/<NETLIST_SOURCE>/`. The `before/` and `after/` directories under `<design>/variants/<variant>/<technology>/reports/repair-netlist/<NETLIST_SOURCE>/` each contain `area.rpt`, `wns.rpt`, and `timing.rpt`. The ASAP7 setup requires RVT, LVT, and SLVT TT Liberty files and their matching LEFs. The flow copies `blackboxes.json` when available or generates it from Syn or Yosys black-box port data. It uses this metadata to generate zero-area, zero-delay macro views.


## Simulation tools

Use the simulation archive for the commands in this section and the simulation flows below. The RTL-only archive omits the required testbenches, firmware, and data.

Simulation requires Verilator, a C++ compiler, GNU Make, GNU `timeout`, Z3 (pinned version: 4.13.3), `libelf-dev`, MPFR/GMP development libraries, `pkg-config`, and lowRISC Spike (pinned commit: `aadf648`).

RTL and post-synthesis simulation use the same Verilator version for each design. The prebuilt `verilator==5.54.0` package requires Python 3.11 or newer.

| Designs                            | Verilator pin                    |
| ---------------------------------- | -------------------------------- |
| Ara                                | 06263ec7 (5.047 development)     |
| MemPool and Snitch Cluster         | f723789f (5.055 development)     |
| Spatz                              | `verilator==5.48.0`              |
| All other supported designs        | `verilator==5.54.0`              |

Expose the Spike installation's `riscv-riscv`, `riscv-disasm`, and `riscv-fdt` pkg-config files before building:

```sh
export PKG_CONFIG_PATH="/path/to/spike/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
```

The optional tool installation scripts are prepared for Linux x86-64. The pinned Verilator version for a design can be installed using the command below. Square brackets indicate optional parts. The installation directory defaults to `tools/install/verilator/`, and `JOBS` defaults to 1. The installer prints the executable path:

```text
[JOBS=<workers>] bash tools/install-verilator.sh ibex.minimal [<installation-directory>]
```

The installer avoids duplicating the same Verilator versions if already installed. Source builds require autoconf, bison, flex (including `libfl-dev` on Ubuntu), help2man, and Git. The source build defaults to `clang-18` and `clang++-18`. Set `CC` and `CXX` to select other compilers. Python-package installation requires Python (selectable via `PYTHON`) with `venv` and pip. The installed `verilator-cli` can be used without activating the venv. The runner supplies the Python package's required compiler settings automatically.

The pinned Spike build can be installed by the command below. The installer defaults to `tools/install/spike/` and prints the installation directory:

```text
bash tools/install-spike.sh [<installation-directory>]
```


## Simulation

The `verilator` target runs top-level testbenches with RTL designs and upstream behavioral memory models. Set `VERILATOR_COMMAND` explicitly to a Verilator version appropriate for the selected design. This may be a source-installed `verilator` or the Python package's `verilator-cli`:

```sh
make verilator DESIGN=ibex.minimal TEST=ibex_simple_system_tb VERILATOR_COMMAND=/path/to/verilator
```

Run `make list` to find available testbenches. Use `DESIGN` to select a variant and `TEST` to select a testbench. With neither `DESIGN` nor `TEST` specified, the flow runs all exported tests.

Testbenches with multiple testcases list them in `<design>/data/<testbench>/testcases.txt` or `<design>/variants/<variant>/data/<testbench>/testcases.txt`. By default, each testbench runs all its testcases. Use `TESTCASE` to select one.

```sh
make verilator DESIGN=ibex.minimal TEST=ibex_riscv_compliance_tb TESTCASE=rv32i_I-ADD-01 VERILATOR_COMMAND=/path/to/verilator
```

GNU Make's `-j` shares a worker limit across C++ compilation and testcase execution. Both `verilator` and `verilator-netlist` accept these options.

| Option           | Meaning                                                     | Default         |
| ---------------- | ----------------------------------------------------------- | --------------- |
| `VERILATOR_MODE` | `all` builds and runs, `build` builds only, `run` runs only | `all`           |
| `PROBES`         | Enable optional testbench probes when building              | `1`             |
| `SEED`           | Default testcase seed                                       | `1`             |
| `TIMEOUT`        | Timeout in seconds per Verilator build or testcase          | `0` (unlimited) |

`VERILATOR_MODE=run` checks only that the simulator executable exists. Rebuild after changing sources, netlists, or build options.

Under `<design>/variants/<variant>/`, `build/verilator/<testbench>/` contains generated C++, object files, and the simulation executable. `logs/verilator/<testbench>/` contains `build.log` and a `<testcase>/` subdirectory for each testcase containing `run.log` and generated outputs. Benches without a testcase list write their `run.log` and outputs directly into `logs/verilator/<testbench>/`. Existing build and log directories are backed up with timestamps.


### Post-synthesis simulation

The `verilator-netlist` target runs the same testbenches against a synthesized netlist. Set `TECH` to the technology used to map the netlist. Keep `PROBES=1` for synthesis and simulation when the testbench needs probe outputs.

First synthesize the design, then set `NETLIST_SOURCE` to the output directory relative to `<design>/variants/<variant>/<technology>/results/`.

```sh
make yosys DESIGN=ibex.minimal TECH=asap7
make verilator-netlist DESIGN=ibex.minimal TECH=asap7 NETLIST_SOURCE=yosys \
    TEST=ibex_simple_system_tb VERILATOR_COMMAND=/path/to/verilator
```

For Syn, run `make syn` with the same design and technology and set `NETLIST_SOURCE=syn`. For a mapped AIG, use `NETLIST_SOURCE=aig-map/<AIG_SOURCE>`, for example `NETLIST_SOURCE=aig-map/aig-opt/yosys-aig`.

The simulator build uses Yosys to generate functional Verilog models from Liberty files. The technology scripts add models for C4M latches and GF180MCU clock gates that Yosys skips. Set `YOSYS_COMMAND` if `yosys` is unavailable on your `PATH`.

Under `<design>/variants/<variant>/<technology>/`, the build and log directories are `build/verilator-netlist/<NETLIST_SOURCE>/<testbench>/` and `logs/verilator-netlist/<NETLIST_SOURCE>/<testbench>/`. The log layout matches RTL simulation.


### Testbenches

Both simulation targets use the build and runtime settings under `<design>/variants/<variant>/verilator/<testbench>/`.

| File                          | Purpose                                                    |
| ----------------------------- | ---------------------------------------------------------- |
| cpp_files.txt                 | C++ source files, relative to the variant directory        |
| cpp_include_dirs.txt          | C++ include directories, relative to the variant directory |
| pkg_config.txt                | Host library package names                                 |
| verilator.args, verilator.vlt | Simulator build arguments and optional configuration       |
| run.args                      | Simulator runtime arguments, one per line                  |

RTL simulation reads `verilator/<testbench>/filelist.f`. For post-synthesis simulation, `verilator-netlist/<testbench>/filelist.f` lists the testbench and support sources. The selected result directory's `filelist.f` lists the synthesized Verilog files. The `verilator-netlist/<testbench>/` directory may also contain extra `verilator.args`, a hierarchy configuration, or a `prepare.py` script for memory models.

Shared simulation data is under `<design>/data/`. Variant-specific data is under `<design>/variants/<variant>/data/`. Both use the following structure, with files varying by testbench:

```text
data/
  host/                      simulation support sources and headers
  <testbench>/
    README.*                 provenance, toolchain versions, and exclusions
    LICENSE*                 licenses for included software and data
    testcases.txt            testcase names, when provided
    <testcase>/
      run.args               testcase arguments, including firmware paths
      firmware.elf           ELF firmware, when used
      firmware.bin           binary firmware, when used
      firmware.txt           memory initialization image, when used
      ...                    test vectors and expected outputs
    ...                      testbench-wide files
```

#### Ara

The upstream C++ driver and CVA6-based harness run 272 ISA programs and 16 CI applications. `roi_align` is excluded because its upstream licensing remains unresolved.

#### Cheshire

The package runs Hello World, 1D/2D DMA, and uncached-SPM execution through JTAG. AXI-RT and CLIC tests are excluded because those features are disabled. The serial-link DMA test is excluded because the testbench lacks a remote device and memory.

#### CV32E40P

The package runs Hello World and interrupt/memory-stall programs. FP and hardware-loop tests are excluded because those features are disabled.

#### CVA6

The package runs 220 programs from four upstream legacy CI lists using the programs' checks. Spike trace comparison is excluded. The UVM regression is excluded because the tested Verilator versions cannot compile parts of its coverage code.

#### CVFPU

The package runs six available upstream UVM classes for each wrapper, each with 50 seeds and 10 transactions. Coverage is scalar FP32/FP64/FP16, with `fp32_fma` restricted to FP32 arithmetic. Other formats, vector/PACE/dot-product operations, and tests whose sources are missing from the pinned upstream revision are excluded. Vectors involving improperly NaN-boxed operands in DIV/SQRT, infinity inputs in float-to-float conversion, overflow in integer-to-float conversion, or underflow rounding to the smallest normal value in FMA/add/multiply are skipped.

#### Ibex

The package runs Hello World, 84 compliance programs, and Spike co-simulation. The full variant adds PMP and DIT programs. Four upstream-known compliance failures and the [secure dummy-instruction/branch-prediction failure](https://github.com/lowRISC/ibex/issues/1479) are excluded. The upstream UVM testbench is excluded because its clocking declaration is unsupported by the tested Verilator versions.

#### ITA

The package runs seven upstream standalone testcases and the identity testcase. HWPE benches are excluded. A separate nonblocking assignment updates the latch read value to avoid a race in Verilator.

#### MemPool

The package includes Hello World, the upstream CI matrix-multiplication testcase, and 126 RTL ISA programs for each variant. Other baremetal and OpenMP test suites are excluded.

#### NVDLA

The package runs all 85 upstream traces for `nv_small_256_full`, with CRC checks. The upstream UVM testbench is excluded because its UVMConnect interface is unsupported by the tested Verilator versions.

#### O-POPE

The package runs all 17 upstream CI testcases using FP16 and FP8FP16.

#### PULP C910

The package runs twelve standalone assembly/C programs, including a two-iteration CoreMark functional check. Debug, interrupt, and sleep testcases are excluded because they depend on interfaces or peripherals absent from this integration.

#### RedMulE

The package runs 62 upstream FP16 GEMM and MATMUL testcases. Testcases requiring misaligned memory accesses, transaction reordering, or an array width of 8 are excluded.

#### Serial Link

The package runs all 16 upstream one-channel traffic combinations. Upstream four-channel traffic and calibration tests are excluded.

#### Snitch Cluster

The `default` and `default_latch` variants run 154 upstream runtime/ISA and kernel cases, including Python-verified kernels. The `minimal` variant runs 151 cases, excluding GELU, correlation, and K-means because it lacks floating-point divide/square-root hardware. A shared venv is created automatically for the Python verifiers. A separate nonblocking assignment updates the latch read value to avoid a race in Verilator.

The Occamy variant aggregates 48 default clusters and has no simulation testbench.

#### Spatz

The package runs all 155 programs from the three upstream CTest suites. The illegal-instruction testcase passes when it returns the expected exit code.

#### SPI Host

The package runs eleven dedicated upstream sequences, each with two seeds, against the PULP synthesis wrapper. Tests for passthrough, alerts, and TileLink integrity are excluded because those interfaces are absent from the PULP integration. Functional coverage is disabled.

OpenTitan's verification environment is adapted to the PULP register bus using `tlul_adapter_reg`, with register and agent configuration for three chip selects. Compatibility patches work around Verilator's inherited weighted constraints and high-impedance writes through virtual interfaces, using per-lane output enables for the latter.


## Limitations

### Simulation

- The simulation flow does not validate propagation of unknown (`X`) values.

### Synthesis

- Elaboration and synthesis use Slang with `--ignore-assertions` for all designs.

### Design configurations

- `cva6.default` and `cheshire.default` use fixed boot addresses in CVA6's controller and CSR logic: `0x80000000` for `cva6.default` and `0x02000000` for `cheshire.default`, matching Cheshire's default boot ROM. This makes the asynchronous reset values constant for synthesis. The `boot_addr_i` port in `cva6.default` is retained, but changing it does not change the fixed boot address; a different boot address requires updating the benchmark patches.
- `ibex.full` leaves I-cache scrambling disabled, despite enabling secure mode, lockstep, and memory ECC.
- `cvfpu.full` uses the upstream-default THMULTI divider, which does not support FP8/FP8alt division or square root. Those formats remain enabled for other operations. Its upstream warning is retained for simulation and excluded from synthesis for Yosys-Slang compatibility.

### Physical design

- No physical design flow is provided. ASAP7 SDC files are included with each variant, but the elaboration and synthesis flows do not read them. Synthesis performs cell mapping and structural validation; it does not establish timing closure.
- SRAM macros are not provided in this package. Simulation uses behavioral memory implementations, whereas synthesis replaces them with black-box stubs. Specifically, the upstream `tc_sram` implementation is replaced with `tc_sram_blackbox`, and NVDLA's simulation RAM models are replaced with corresponding black boxes. Physical design requires SRAM macros with appropriate mappings and views, such as Liberty for physical synthesis and LEF/GDS for backend use.
