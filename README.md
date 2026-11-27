# NeuroProsthesis

An EEG-controlled upper-limb research project originally conceived by NeuroTech UMSA for the **NeuroTechX Student Club Competition 2023**. The reproducible reconstruction includes an audited EEG evaluation, an anthropomorphic URDF, a Simscape Multibody import, a simulated shared controller and a compact Raspberry Pi bench package.

## Run the research project

From this directory, start MATLAB R2025b or a compatible newer release. Run:

```matlab
cfg = startup_neuroprosthesis();
check_environment();
run_simulation();
workspace_probe();
run_assembly_motion();
```

The project was tested with CPU-only MATLAB R2025b. `run_simulation` exercises the supervisor, rebuilds both `.slx` models and regenerates the control benchmark. An offline reference run and a short Simscape import simulation are documented in [the evidence notes](docs/verification.md).

Fetch the official archive with `experiments/fetch-milimb.sh` and extract it as described in [the data guide](docs/data.md). Run:

```matlab
run_eeg('audit');
run_eeg('all');
eeg_descriptives();
run_posterior_replay();
export_bench_decoder();
train_position_policy("TD3",48);
train_position_policy("SAC",48);
evaluate_common_holdout();
evaluate_decoder_revision();
evaluate_control_evidence();
```

For the separate within-subject benchmark, run `experiments/fetch-eegmmidb.sh` from the shell and then `evaluate_eegmmidb()` in MATLAB. Run `write_validation_tables()` after the two validation experiments to regenerate the publication tables and the confidence-interval plot inputs.

The classical and neural EEG stages read one recording at a time when assembling estimates or compact training arrays. Decoders train on CPU. Compact trained networks and policies are saved under `data/processed`. The deployed C++ bench decoder uses exported LDA coefficients. Live acquisition requires the BrainFlow MATLAB binding, a hardware-verified electrode map, and an acquisition bench. The project does not issue commands to physical actuators.

## Open the deliverables

| Component | Location |
| --- | --- |
| Preprint and journal manuscript | [Publications](docs/publications/README.md) |
| URDF, registered Hanson meshes and nominal joint parameters | [Robot descriptions](hardware/urdf/README.md) |
| Original bill of materials and CAD provenance | [BOM](hardware/bom) and [CAD](hardware/cad/README.md) |
| Simulink controller and 16-joint prescribed-motion assembly | [Simulink and Simscape models](simulink) |
| Study design | [Architecture](docs/architecture.md) |
| Results and scientific plots | [Evidence](results) and [Figures](figures) |
| Native Raspberry Pi bench | [ARM64 tarball](deployment/raspberry_pi/dist/NeuroProsthesis-RaspberryPi-ARM64.tar.gz) and [deployment guide](deployment/raspberry_pi/README.md) |
| Operation, capabilities and external inputs | [Manual](docs/operation.md), [verification](docs/verification.md) and [sources](docs/sources.md) |

Contact [NeuroTech UMSA](https://github.com/neurotech-umsa) at [neurotech.umsa@gmail.com](mailto:neurotech.umsa@gmail.com). Original datasets, CAD working copies and generated training caches are excluded from Git. See [source attribution](licenses/ATTRIBUTION.md) before redistributing third-party materials.
