#!/bin/sh
set -eu

version=0.9.4
root=/opt/lightdock
receptor=${root}/share/testdata/2UUY_rec.pdb
ligand=${root}/share/testdata/2UUY_lig.pdb
source_tar=${root}/share/source/lightdock/lightdock-${version}.tar.gz
source_sha256=9a11f2aeb7415011c4f2bf4ecb9c536312b1a039e9906924e7ec0f8261992863
receptor_sha256=fe5cf288e87f5ba5e280ffba90be6a50649b7a603730a00e80ea8bd6cc191d31
ligand_sha256=cb4604c39ed07a24126bc5cd505f47fcd85edafe7fd96bf7b8c69b927256bf4f
tmp=

cleanup() {
  if [ -n "${tmp}" ]; then
    rm -rf "${tmp}"
    tmp=
  fi
}

trap cleanup EXIT HUP INT TERM

new_tmp() {
  cleanup
  tmp=/tmp/taf-lightdock-$1-$$
  mkdir -p "${tmp}"
  cp "${receptor}" "${tmp}/2UUY_rec.pdb"
  cp "${ligand}" "${tmp}/2UUY_lig.pdb"
}

run_setup() {
  (
    cd "${tmp}"
    lightdock3_setup.py \
      2UUY_rec.pdb \
      2UUY_lig.pdb \
      -s 1 \
      -g 4 \
      --seed_points 324324 \
      --noxt \
      --noh \
      --now
  )
  test -s "${tmp}/setup.json"
  test -s "${tmp}/lightdock_2UUY_rec.pdb"
  test -s "${tmp}/lightdock_2UUY_lig.pdb"
  test -s "${tmp}/init/initial_positions_0.dat"
  test -d "${tmp}/swarm_0"
  python3 - "${tmp}/setup.json" <<'PY'
import json
import pathlib
import sys

setup = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
assert setup["setup_version"] == "0.9.4"
assert setup["swarms"] == 1
assert setup["glowworms"] == 4
assert setup["receptor_pdb"].endswith("2UUY_rec.pdb")
assert setup["ligand_pdb"].endswith("2UUY_lig.pdb")
assert setup["noxt"] is True
assert setup["noh"] is True
assert setup["now"] is True
PY
}

validate_gso() {
  test -s "${tmp}/swarm_0/gso_1.out"
  grep -F '#Coordinates' "${tmp}/swarm_0/gso_1.out" >/dev/null
  python3 - "${tmp}/swarm_0/gso_1.out" <<'PY'
import pathlib
import sys

lines = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
records = [line for line in lines if line.startswith("(")]
assert len(records) == 4, len(records)
for record in records:
    coordinates, fields = record.split(")", 1)
    pose = [float(value) for value in coordinates[1:].split(",")]
    assert len(pose) == 7
    values = fields.split()
    assert len(values) >= 4
    float(values[-1])
PY
}

run_docking() {
  (
    cd "${tmp}"
    lightdock3.py setup.json 1 -s fastdfire -c 1 -l 0
  )
  validate_gso
}

identity() {
  test -s "${root}/share/licenses/lightdock/GPL-3.0.txt"
  test -s "${root}/share/provenance/lightdock/source.txt"
  test -s "${root}/share/provenance/lightdock/python-packages.tsv"
  echo "${source_sha256}  ${source_tar}" | sha256sum -c - >/dev/null
  echo "${receptor_sha256}  ${receptor}" | sha256sum -c - >/dev/null
  echo "${ligand_sha256}  ${ligand}" | sha256sum -c - >/dev/null
  grep -Fx 'upstream_version=0.9.4' \
    "${root}/share/provenance/lightdock/source.txt" >/dev/null
  grep -Fx 'upstream_tag=0.9.4' \
    "${root}/share/provenance/lightdock/source.txt" >/dev/null
  grep -Fx 'upstream_commit=eaf05c7c39a3d8fbf715cb74a2dfe2857778107f' \
    "${root}/share/provenance/lightdock/source.txt" >/dev/null
  python3 - <<'PY'
import importlib
import importlib.metadata as metadata

import Bio
import Cython
import freesasa
import mpi4py
import numpy
import prody
import pyparsing
import scipy
from lightdock.version import CURRENT_VERSION
from mpi4py import MPI

expected = {
    "biopython": "1.85",
    "Cython": "0.29.37",
    "freesasa": "2.2.1",
    "lightdock": "0.9.4",
    "mpi4py": "4.1.2",
    "numpy": "1.26.4",
    "ProDy": "2.6.1",
    "pyparsing": "3.1.1",
    "scipy": "1.11.4",
}
for package, version in expected.items():
    assert metadata.version(package) == version, (package, metadata.version(package))

assert CURRENT_VERSION == "0.9.4"
assert MPI.Get_version()[0] >= 3
assert Bio.__version__ == "1.85"
assert Cython.__version__ == "0.29.37"
assert mpi4py.__version__ == "4.1.2"
assert numpy.__version__ == "1.26.4"
assert prody.__version__ == "2.6.1"
assert pyparsing.__version__ == "3.1.1"
assert scipy.__version__ == "1.11.4"

scoring_functions = (
    "cpydock",
    "ddna",
    "dfire",
    "dfire2",
    "dna",
    "fastdfire",
    "mj3h",
    "pisa",
    "sd",
    "sipper",
    "template",
    "tobi",
    "vdw",
)
for scoring_function in scoring_functions:
    module = importlib.import_module(f"lightdock.scoring.{scoring_function}.driver")
    assert hasattr(module, "DefinedScoringFunction")
    assert hasattr(module, "DefinedModelAdapter")

print(
    "LightDock 0.9.4; "
    f"NumPy {numpy.__version__}; SciPy {scipy.__version__}; "
    f"ProDy {prody.__version__}; mpi4py {mpi4py.__version__}"
)
PY
  lightdock3_setup.py --version 2>&1 \
    | grep -Fx 'lightdock3_setup 0.9.4' >/dev/null
  lightdock3.py --version 2>&1 \
    | grep -Fx 'lightdock3 0.9.4' >/dev/null
  mpirun --version 2>&1 | grep -F 'Open MPI' >/dev/null
}

interfaces() {
  setup_help=$(lightdock3_setup.py --help 2>&1)
  printf '%s\n' "${setup_help}" | grep -F -- '--swarms' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--glowworms' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--anm' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--rst' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--membrane' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--transmembrane' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--fixed_distance' >/dev/null
  printf '%s\n' "${setup_help}" | grep -F -- '--ds' >/dev/null

  simulation_help=$(lightdock3.py --help 2>&1)
  printf '%s\n' "${simulation_help}" | grep -F -- '--scoring_function' >/dev/null
  printf '%s\n' "${simulation_help}" | grep -F -- '--cores' >/dev/null
  printf '%s\n' "${simulation_help}" | grep -F -- '--mpi' >/dev/null
  printf '%s\n' "${simulation_help}" | grep -F -- '--min' >/dev/null
  printf '%s\n' "${simulation_help}" | grep -F -- '--listscoring' >/dev/null

  scoring=$(lightdock3.py --listscoring 2>&1)
  for name in \
    cpydock ddna dfire dfire2 dna fastdfire mj3h pisa sd sipper template tobi vdw; do
    printf '%s\n' "${scoring}" | grep -F "${name}" >/dev/null
  done

  lgd_generate_conformations.py --help 2>&1 \
    | grep -F 'lightdock_output' >/dev/null
  lgd_cluster_bsas.py --help 2>&1 \
    | grep -F 'gso_output_file' >/dev/null
  lgd_rank.py --help 2>&1 | grep -F 'num_swarms' >/dev/null
  lgd_top.py --help 2>&1 | grep -F 'lightdock_ranking_file' >/dev/null
  lgd_create_membrane.py --help 2>&1 | grep -F 'membrane' >/dev/null
  lgd_filter_restraints.py --help 2>&1 | grep -F 'restraints' >/dev/null

  for command in \
    ant_thony.py \
    lgd_calculate_diameter.py \
    lgd_calculate_reference_points.py \
    lgd_calculate_scoring.py \
    lgd_cluster_bsas.py \
    lgd_copy_structures.py \
    lgd_create_membrane.py \
    lgd_dummify.py \
    lgd_filter_membrane.py \
    lgd_filter_restraints.py \
    lgd_flatten.py \
    lgd_generate_conformations.py \
    lgd_generate_glowworm_positions.py \
    lgd_generate_trajectory.py \
    lgd_gso_to_csv.py \
    lgd_map_contacts.py \
    lgd_move_anm.py \
    lgd_rank.py \
    lgd_rank_swarm.py \
    lgd_top.py \
    lightdock3.py \
    lightdock3_setup.py; do
    command -v "${command}" >/dev/null
  done
}

setup_path() {
  new_tmp setup
  run_setup
}

docking() {
  new_tmp docking
  run_setup
  run_docking
}

postprocess() {
  new_tmp postprocess
  run_setup
  run_docking
  (
    cd "${tmp}"
    lgd_gso_to_csv.py swarm_0/gso_1.out swarm_0/gso_1.csv
    lgd_generate_conformations.py \
      2UUY_rec.pdb \
      2UUY_lig.pdb \
      swarm_0/gso_1.out \
      4 \
      --setup setup.json
    lgd_cluster_bsas.py swarm_0/gso_1.out
    lgd_rank.py 1 1
    lgd_top.py \
      2UUY_rec.pdb \
      2UUY_lig.pdb \
      rank_by_scoring.list \
      1 \
      --setup setup.json
  )
  test -s "${tmp}/swarm_0/gso_1.csv"
  test -s "${tmp}/swarm_0/lightdock_0.pdb"
  test -s "${tmp}/swarm_0/lightdock_3.pdb"
  test -s "${tmp}/swarm_0/cluster.repr"
  test -s "${tmp}/solutions.list"
  test -s "${tmp}/rank_by_luciferin.list"
  test -s "${tmp}/rank_by_scoring.list"
  test -s "${tmp}/top_1.pdb"
  grep -F 'Coordinates' "${tmp}/rank_by_scoring.list" >/dev/null
  grep -F 'ATOM' "${tmp}/top_1.pdb" >/dev/null
  python3 - "${tmp}/swarm_0/gso_1.csv" <<'PY'
import csv
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
with path.open(newline="", encoding="utf-8") as handle:
    rows = list(csv.reader(handle))
assert len(rows) == 5, len(rows)
assert any("Coordinates" in value for value in rows[0]), rows[0]
PY
}

mpi() {
  new_tmp mpi
  run_setup
  (
    cd "${tmp}"
    mpirun \
      --allow-run-as-root \
      --oversubscribe \
      -np 2 \
      lightdock3.py setup.json 1 -s fastdfire -mpi -l 0
  )
  validate_gso
}

case "${1:-all}" in
  identity) identity ;;
  interfaces) interfaces ;;
  setup) setup_path ;;
  docking) docking ;;
  postprocess) postprocess ;;
  mpi) mpi ;;
  buildtime)
    identity
    interfaces
    ;;
  all)
    identity
    interfaces
    setup_path
    docking
    postprocess
    mpi
    ;;
  *)
    printf 'unknown LightDock smoke mode: %s\n' "$1" >&2
    exit 2
    ;;
esac
