lightdock 0.9.4-r1

Purpose:
  Run the complete LightDock macromolecular docking framework: setup,
  simulation, scoring, clustering, ranking, and model generation.

Basic workflow:
  taf-lightdock lightdock3_setup.py REC.pdb LIG.pdb -s 400 -g 200
  taf-lightdock setup.json 100 -s fastdfire -c 8
  taf-lightdock lgd_generate_conformations.py \
    REC.pdb LIG.pdb swarm_0/gso_100.out 10 --setup setup.json
  taf-lightdock lgd_cluster_bsas.py swarm_0/gso_100.out
  taf-lightdock lgd_rank.py 400 100
  taf-lightdock lgd_top.py \
    REC.pdb LIG.pdb rank_by_scoring.list 10 --setup setup.json

Default command:
  taf-lightdock -- --help
  taf-lightdock setup.json 100 -s fastdfire -c 8
  The default command is lightdock3.py. Name setup and post-processing
  executables explicitly.

Setup controls:
  -s/--swarms N and -g/--glowworms N set the search-space size.
  -r/--rst FILE supplies residue restraints.
  -anm, --anm_rec N, and --anm_lig N enable backbone flexibility.
  --membrane and --transmembrane enable membrane-aware filtering.
  --noxt, --noh, and --now remove OXT, hydrogen, or water atoms.

Simulation controls:
  -s/--scoring_function NAME selects a packaged scorer or config file.
  -c/--cores N uses local worker processes; -mpi/--mpi enables MPI.
  -l/--list ID... selects swarms; -min/--min enables minimization.
  --listscoring lists packaged scoring functions.

Packaged scoring:
  cpydock, ddna, dfire, dfire2, dna, fastdfire, mj3h, pisa, sd,
  sipper, template, tobi, vdw

Local MPI:
  taf-lightdock mpirun --allow-run-as-root --oversubscribe -np 8 \
    lightdock3.py setup.json 100 -s fastdfire -mpi
  Open MPI and mpi4py are included. Multi-node scheduling, SSH, shared
  storage, and container networking remain site-specific.

Commands:
  lightdock3_setup.py, lightdock3.py, lgd_generate_conformations.py,
  lgd_cluster_bsas.py, lgd_rank.py, lgd_rank_swarm.py, lgd_top.py,
  ant_thony.py, lgd_calculate_diameter.py,
  lgd_calculate_reference_points.py, lgd_calculate_scoring.py,
  lgd_copy_structures.py, lgd_create_membrane.py, lgd_dummify.py,
  lgd_filter_membrane.py, lgd_filter_restraints.py, lgd_flatten.py,
  lgd_generate_glowworm_positions.py, lgd_generate_trajectory.py,
  lgd_gso_to_csv.py, lgd_map_contacts.py, lgd_move_anm.py

Inputs and outputs:
  Inputs are local receptor and ligand PDB files. Setup writes setup.json,
  init/, swarm_N/, parsed PDBs, masks, and optional ANM data.
  Simulation writes swarm_ID/gso_STEPS.out. Post-processing writes PDB
  models, clusters, ranking lists, CSV, contacts, or trajectories.
  Run each analysis in a fresh working directory.

Runtime:
  Native linux/amd64 and linux/arm64 images are provided. No database,
  model download, network service, or GPU is required.
  NumPy, SciPy, Cython runtime, ProDy, FreeSASA, Biopython, pyparsing,
  Open MPI, mpi4py, and all upstream scoring data are included.

Boundaries:
  Scorers differ by molecule type and ANM support. This app does not choose
  structures, restraints, scoring, sampling, or validation strategies.
  Docking scores are model-dependent and are not experimental affinities.
  ant_thony.py task files contain commands; review them before execution.

Version:
  Upstream distribution and executables: 0.9.4
  lightdock.__version__: protocol-level value 3.0
  taf-lightdock --version: TAFFISH package version

Documentation:
  https://lightdock.org/tutorials
  https://github.com/lightdock/lightdock
  https://github.com/taffish/lightdock

Wrapper options:
  taf-lightdock --help       Show this terminal manual.
  taf-lightdock --version    Show the TAFFISH package version.
  taf-lightdock --compile    Print generated wrapper shell.
  taf-lightdock -- --help    Show lightdock3.py help.
