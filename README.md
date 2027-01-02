# LightDock

LightDock generates, scores and ranks models of docked macromolecular complexes.

LightDock is developed by the [LightDock project](https://lightdock.org/). [TAFFISH](https://taffish.com) maintains this package and its container images.

> If you find TAFFISH useful in your research, please [cite our paper](https://doi.org/10.1093/bioinformatics/btag825).

**TAFFISH Tool** · `lightdock` · `0.9.4-r1`

📖 **Documentation** — Find installation instructions and package help on [TAFFISH Hub](https://taffish.github.io/en/apps/lightdock/0.9.4-r1/).\
📦 **Container images** — Available on [Docker Hub](https://hub.docker.com/r/taffish/lightdock) and [GHCR](https://github.com/taffish/lightdock/pkgs/container/lightdock).

**[Installation](#installation) · [Quick Start](#quick-start) · [Usage](#usage) · [Inputs and Outputs](#inputs-and-outputs) · [Technical Details](#technical-details) · [Citation](#license-and-citation)**

## What's Included

LightDock 0.9.4 includes scoring data and local multiprocessing and MPI support. Pass script names like these directly after the launcher.

- **Docking** — `lightdock3.py` is the default simulation program. `lightdock3_setup.py` handles setup.
- **Results** — `lgd_generate_conformations.py` exports conformations, `lgd_cluster_bsas.py` clusters results and `lgd_rank.py` and `lgd_top.py` handle ranking and selection.
- **Scoring and exports** — `lgd_calculate_scoring.py`, `lgd_rank_swarm.py`, `lgd_generate_trajectory.py`, `lgd_gso_to_csv.py` and `lgd_map_contacts.py` are included alongside the Python API.
- **Task files** — `ant_thony.py` executes commands from a task file. Use only trusted files.

Multi-node scheduling and shared storage are external.

## Installation

New to TAFFISH? [Install TAFFISH](https://github.com/taffish/taffish-docs/blob/main/en/quick-start.en.md#install-taffish) and prepare a supported container backend first.

Container platforms: `linux/amd64`, `linux/arm64`.

```sh
taf update
taf install lightdock 0.9.4-r1
```

## Quick Start

Check the available scoring functions before choosing one for a project. No structure files or prior setup are required for this list.

```sh
taf-lightdock-v0.9.4-r1 lightdock3.py --listscoring
```

Read the names of the packaged scoring functions in the terminal.

## Usage

### Main Workflow

Run setup in a dedicated working directory:

```sh
mkdir docking-run
cd docking-run
taf-lightdock lightdock3_setup.py receptor.pdb ligand.pdb -s 400 -g 200
```

Run 100 optimization steps with eight local worker processes:

```sh
taf-lightdock lightdock3.py setup.json 100 -s fastdfire -c 8
```

Generate the ten first conformations from swarm 0:

```sh
taf-lightdock lgd_generate_conformations.py \
  receptor.pdb ligand.pdb swarm_0/gso_100.out 10 --setup setup.json
```

Cluster one swarm, rank all 400 swarms, and generate the top ten models:

```sh
taf-lightdock lgd_cluster_bsas.py swarm_0/gso_100.out
taf-lightdock lgd_rank.py 400 100
taf-lightdock lgd_top.py \
  receptor.pdb ligand.pdb rank_by_scoring.list 10 --setup setup.json
```

Use the [official tutorials](https://lightdock.org/tutorials) for scientific
protocol choices, restraints, flexibility, membrane docking, and interpretation.

### Default Command and Command Mode

The thin app entry point is the official simulation controller:

```sh
taf-lightdock -- --help
taf-lightdock setup.json 100 -s fastdfire -c 8
```

Setup and post-processing are separate upstream executables, so invoke their
names explicitly:

```sh
taf-lightdock lightdock3_setup.py --help
taf-lightdock lgd_rank.py --help
```

TAFFISH automatic command mode also exposes `python3`, `mpirun`, and every other
executable in the same container. `taf-lightdock --version` reports the TAFFISH
package version; use `taf-lightdock lightdock3.py --version` for the upstream
simulation version.

### Setup Features

Important setup controls include:

- `-s/--swarms` and `-g/--glowworms` for search size
- `-r/--rst` for information-driven residue restraints
- `-anm`, `--anm_rec`, and `--anm_lig` for backbone flexibility
- `--membrane` and `--transmembrane` for membrane-aware filtering
- `--fixed_distance`, `--swarms_per_restraint`, and `--ds` for sampling control
- `--noxt`, `--noh`, and `--now` for structure cleanup

Setup writes fixed names such as `setup.json`, `init/`, `swarm_N/`,
`lightdock_<input>.pdb`, masks, and optional normal-mode files into the current
directory. Use a fresh directory for each run. Existing files can be replaced or
mixed with a later run.

### Simulation and Scoring

The packaged scoring names are:

`cpydock`, `ddna`, `dfire`, `dfire2`, `dna`, `fastdfire`, `mj3h`, `pisa`, `sd`,
`sipper`, `template`, `tobi`, and `vdw`.

List them from the actual runtime:

```sh
taf-lightdock lightdock3.py --listscoring
```

`-s NAME` selects one built-in scoring function. It may also point to an upstream
multiple-scoring configuration file. `-c N` controls local multiprocessing,
`-l ID...` limits execution to selected swarms, and `-min` enables local
minimization where supported.

Scoring functions differ in their supported molecule types and ANM behavior.
Choosing a packaged name does not imply that it is scientifically suitable for
every complex; follow the corresponding upstream protocol.

### MPI

Run local MPI workers inside the container:

```sh
taf-lightdock mpirun \
  --allow-run-as-root --oversubscribe -np 8 \
  lightdock3.py setup.json 100 -s fastdfire -mpi
```

The image contains Open MPI and mpi4py and validates a real two-rank docking run.
TAFFISH does not configure a site scheduler, SSH fabric, shared filesystem, or
cross-node container network. Multi-node MPI therefore remains cluster-specific
and must be integrated with the local scheduler/container policy.

For an ordinary single-node run, prefer `-c N`; it is simpler and does not need
an MPI launcher.

### Python API

Run a local Python script in the same validated environment:

```sh
taf-lightdock python3 analysis.py
```

The complete public package and bundled scoring data are retained. This app does
not provide an additional TAFFISH-specific Python API or silently alter upstream
algorithms.

### TAFFISH help

```sh
taf-lightdock-v0.9.4-r1 --help
```

See [this release on TAFFISH Hub](https://taffish.github.io/en/apps/lightdock/0.9.4-r1/) for the original help and, where available, structured guides, parameters and command previews.

## Inputs and Outputs

Primary inputs are local PDB receptor and ligand files. Upstream setup can also
read PDB lists, restraint files, multiple-scoring configurations, and
membrane-related inputs where the selected protocol requires them.

The main simulation result is `swarm_<ID>/gso_<STEPS>.out`. Post-processing can
produce generated PDB models, `cluster.repr`, global and per-swarm rankings, CSV
tables, contact maps, trajectories, and top-ranked structures.

LightDock does not fetch structures by accession. Download and inspect all
biological inputs before starting a run.

## Technical Details

Release: [v0.9.4-r1](https://github.com/taffish/lightdock/tree/v0.9.4-r1) · [Package manifest](https://github.com/taffish/lightdock/blob/1abc6d1818c8bb02e62e011cf3b97c5d5de9a7f4/taffish.toml) · Image: `ghcr.io/taffish/lightdock:0.9.4-r1`

<details>
<summary>Package overview</summary>

`lightdock` packages [LightDock](https://github.com/lightdock/lightdock) for
TAFFISH.

Package identity:

- name: `lightdock`
- command: `taf-lightdock`
- kind: `tool`
- version: `0.9.4-r1`
- license: Apache-2.0 for this TAFFISH app repository
- upstream: LightDock `0.9.4`, GPL-3.0-only

</details>

<details>
<summary>What This App Packages</summary>

LightDock is an information-driven macromolecular docking framework based on
glowworm swarm optimization. This app installs the complete official `0.9.4`
Python distribution rather than a reduced single-command subset:

- setup and simulation with `lightdock3_setup.py` and `lightdock3.py`
- protein-protein, protein-peptide, and protein-nucleic-acid docking
- residue restraints, ANM flexibility, membrane filters, and dense sampling
- all bundled scoring implementations and parameter data
- multiprocessing and local MPI execution
- conformation generation, clustering, ranking, trajectory, contact, membrane,
  and utility commands
- the importable `lightdock` Python API

The image uses exact compatible versions of NumPy, SciPy, Cython, ProDy,
FreeSASA, Biopython, pyparsing, mpi4py, and Open MPI. No external database,
model download, remote service, or GPU runtime is required.

</details>

<details>
<summary>Version Choice</summary>

This package follows the latest stable upstream release and Git tag, `0.9.4`.
The upstream `1.0.0rc` line is a pre-release series and is not presented here as
a stable replacement.

LightDock exposes two different internal version concepts:

- distribution and executable version: `0.9.4`
- `lightdock.__version__`: protocol-level value `3.0`

The app binds and tests the distribution version through
`lightdock.version.CURRENT_VERSION` and package metadata.

</details>

<details>
<summary>Packaged Commands</summary>

Core:

- `lightdock3_setup.py`
- `lightdock3.py`
- `lgd_generate_conformations.py`
- `lgd_cluster_bsas.py`
- `lgd_rank.py`
- `lgd_rank_swarm.py`
- `lgd_top.py`

Additional official utilities:

- `ant_thony.py`
- `lgd_calculate_diameter.py`
- `lgd_calculate_reference_points.py`
- `lgd_calculate_scoring.py`
- `lgd_copy_structures.py`
- `lgd_create_membrane.py`
- `lgd_dummify.py`
- `lgd_filter_membrane.py`
- `lgd_filter_restraints.py`
- `lgd_flatten.py`
- `lgd_generate_glowworm_positions.py`
- `lgd_generate_trajectory.py`
- `lgd_gso_to_csv.py`
- `lgd_map_contacts.py`
- `lgd_move_anm.py`

`ant_thony.py` executes commands listed in a user-provided task file. Treat such
files as executable input and review them before use.

</details>

<details>
<summary>Resources and Platform</summary>

Native `linux/amd64` and `linux/arm64` images are built from the same source and
dependency versions. CPU time and disk use grow with swarms, glowworms, scoring
cost, flexibility, and optimization steps. Production docking can be expensive;
the smoke suite intentionally uses one swarm, four glowworms, and one step.

No external database is needed. The scoring tables distributed by upstream are
runtime package data and remain inside the image.

</details>

<details>
<summary>Reproducibility and Boundaries</summary>

The exact official source archive, upstream GPL license, dependency licenses,
package manifests, source checksum, release commit, and tiny offline test fixture
are retained under `/opt/lightdock/share/`.

The container makes the declared runtime reproducible. It does not select a
biologically correct receptor/ligand state, protonation protocol, restraints,
scoring model, sampling depth, clustering threshold, or validation strategy.
Docking scores are model-dependent and are not experimental binding affinities.

Optional third-party preparation tools, custom scoring modules, schedulers, and
multi-node infrastructure are not hidden dependencies of this app.

</details>

<details>
<summary>Testing</summary>

Independent offline smoke modes verify:

- source, license, provenance, exact package identity, Python imports, and every
  bundled scoring driver
- setup/simulation/help interfaces and all installed upstream executables
- a real one-swarm setup
- a real FastDFire multiprocessing docking step
- CSV conversion, conformation generation, BSAS clustering, global ranking, and
  top-model generation
- a separate real two-rank MPI docking step

These tests validate packaging and representative runtime behavior. They do not
replace scientific benchmarking, convergence analysis, or production-scale
validation.

</details>

## License and Citation

TAFFISH packaging: `Apache-2.0`.

Upstream license information: GPL-3.0-only.

The TAFFISH app repository is Apache-2.0 licensed. LightDock and its retained
source remain GPL-3.0-only; dependency licenses are preserved in the image.

Please cite:

> Jiménez-García B, Roel-Touris J, Romero-Durana M, Vidal M,
> Jiménez-González D, Fernández-Recio J. LightDock: a new multi-scale approach
> to protein-protein docking. Bioinformatics. 2018;34(1):49-55.
> https://doi.org/10.1093/bioinformatics/btx555

Upstream project: https://github.com/lightdock/lightdock

Official tutorials: https://lightdock.org/tutorials

### Citing TAFFISH

Han K et al. [TAFFISH: shell-native command-level reproducibility for bioinformatics](https://doi.org/10.1093/bioinformatics/btag825). *Bioinformatics*. 2026;42(12):btag825.
