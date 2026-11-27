# NeuroProsthesis

An EEG-controlled upper-limb research project originally conceived by NeuroTech UMSA for the **NeuroTechX Student Club Competition 2023**. The reproducible reconstruction includes an audited EEG evaluation, an anthropomorphic URDF, a Simscape Multibody import, a simulated shared controller and a compact Raspberry Pi bench package.

## Quick checks from a fresh clone

The [papers](docs/publications/README.md), source files, compact trained models, figures and benchmark CSVs are included. The following commands run the C++ fixture checks and rebuild both PDFs using the included results. These checks require a C++17 compiler and the [LaTeX toolchain](docs/publications/figure-toolchain.md).

```sh
./deployment/raspberry_pi/install.sh
./deployment/raspberry_pi/test.sh
./docs/publications/build.sh
```

## Reproduce the MATLAB experiments

Start MATLAB in the repository root. The experiments were run on x86-64 Linux with MATLAB R2025b on CPU. The simulations use Simulink, Simscape, Simscape Multibody and Robotics System Toolbox. The EEG workflow uses Deep Learning Toolbox, Signal Processing Toolbox and Statistics and Machine Learning Toolbox. Policy retraining uses Reinforcement Learning Toolbox. The separate C++ code-generation check in the [verification notes](docs/verification.md) uses MATLAB Coder and a C++ compiler.

### Robot and controller

```matlab
startup_neuroprosthesis();
check_environment();
run_simulation();
workspace_probe();
run_assembly_motion();
render_cue_hands();
```

`run_simulation` checks the supervisor, rebuilds the controller and primitive Multibody model and reruns the control benchmark. `run_assembly_motion` uses the registered meshes from the repository and rebuilds the prescribed-motion model, traces and motion panels. To regenerate the registered meshes from their upstream source, follow the [CAD guide](hardware/cad/README.md) and run `build_cad_visuals()` first.

### EEG and replay

From the repository root, download and verify the official archive with `./experiments/fetch-milimb.sh`. Run `extract_milimb()` once in the MATLAB session initialized above. The [data guide](docs/data.md) gives disk requirements and dataset versions.

```matlab
run_eeg("audit");
run_eeg("all");
eeg_descriptives();
run_posterior_replay();
export_bench_decoder();
evaluate_common_holdout();
evaluate_decoder_revision();
run_milimb_comparison("develop");
run_milimb_comparison("test");
run_finalist_replay();
export_milimb_waveform();
```

The `develop` stage trains the three candidate families and fixes their settings on the validation participants. The `test` stage checks those settings and scores the 11 held-out participants. The kernel fit is stored locally in `.work`, so a fresh clone needs `develop` before `test`. `run_posterior_replay()` uses the local EEGNet window probabilities produced by `run_eeg("all")`. `run_finalist_replay()` uses the trial-end waveform predictions, which are also included with the [published comparison](results/milimb_finalist_comparison.csv).

For the independent two-class benchmark, run `./experiments/fetch-eegmmidb.sh` from the shell and then `evaluate_eegmmidb()` in MATLAB. For offline waveform inference, `predict_milimb_waveform(raw)` accepts a 500-by-16 matrix in microvolts ordered as in `project_config().channels`. The Raspberry Pi bench uses separate exported band-power LDA coefficients and writes results to CSV.

### Policy experiments and paper outputs

The saved TD3 and SAC rollout results can be used directly for tables. To retrain the policies and audit the network layers, run the following in MATLAB.

```matlab
train_position_policy("TD3",48);
train_position_policy("SAC",48);
audit_network_layers();
```

After the relevant simulations and EEG benchmarks, regenerate the paper inputs in MATLAB.

```matlab
evaluate_control_evidence();
write_publication_results();
write_extension_tables();
write_validation_tables();
```

Run `./docs/publications/build.sh` again from the shell. The [figure toolchain](docs/publications/figure-toolchain.md) describes regenerating MATLAB figure assets. Use the [operation manual](docs/operation.md) for simulated and live capture. Live acquisition requires BrainFlow and a hardware-verified electrode map.

## Open the deliverables

| Component | Location |
| --- | --- |
| Preprint and journal manuscript | [Publications](docs/publications/README.md) |
| URDF, registered Hanson meshes and nominal joint parameters | [Robot descriptions](hardware/urdf/README.md) |
| Original bill of materials and CAD provenance | [BOM](hardware/bom) and [CAD](hardware/cad/README.md) |
| Simulink controller and 16-joint prescribed-motion assembly | [Simulink and Simscape models](simulink) |
| Model architecture and hardware interfaces | [Preprint appendices](docs/publications/NeuroProsthesis-preprint.pdf) |
| Results and scientific plots | [Evidence](results) and [Figures](figures) |
| Native Raspberry Pi bench | [ARM64 tarball](deployment/raspberry_pi/dist/NeuroProsthesis-RaspberryPi-ARM64.tar.gz) and [deployment guide](deployment/raspberry_pi/README.md) |
| Operation, capabilities and external inputs | [Manual](docs/operation.md), [verification](docs/verification.md) and [sources](docs/sources.md) |

Contact [NeuroTech UMSA](https://github.com/neurotech-umsa) at [neurotech.umsa@gmail.com](mailto:neurotech.umsa@gmail.com). Git excludes raw recordings, CAD working copies and generated training caches. See the [source attribution](licenses/ATTRIBUTION.md) for third-party materials and their licenses.
