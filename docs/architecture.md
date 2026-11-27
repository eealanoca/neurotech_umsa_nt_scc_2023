# NeuroProsthesis architecture

NeuroTech UMSA developed the project concept for the NeuroTechX Student Club Competition 2023. This implementation is a reproducible reconstruction of that concept. The 2023 competition context and the dates of technical work are distinct.

## Implementation plan

| Phase | Technical decision | Evidence gate |
| --- | --- | --- |
| 1. Inputs | Preserve MILimbEEG v2 read-only. Audit CSV header, sample count, condition, labels, integrity and trial quality before decoding. Keep raw data and CAD local. | Inventory by subject and condition and count included and excluded files. |
| 2. EEG | Use trailing windows and a subject/run/trial manifest. Fit normalization, covariance and spatial filters on training data. Compare band-power LDA, CSP-LDA, EEGNet and a temporal network. | Trial-level held-out results by subject and window duration. |
| 3. Robot | Import a compact URDF with seven arm coordinates and nine hand joints. An explicit actuation matrix models surrogate coupling. Geometry and inertias are simulation estimates. | Joint tree, numerical kinematics tests, workspace and coupling checks. |
| 4. Control | Compare strategies on matched targets with separate position requests, supervisor and plant. Use a bounded TD3 research environment with simulated intent noise and plant variation. | Reproducible seeded simulation, held-out rollouts and safety tests. |
| 5. Runtime | Separate acquisition and intent decoding from a deterministic supervisor. Adapters log commands and stay disconnected from actuators. | Replay, mock fault injections and target verification before any physical integration. |
| 6. Publication | Compile a preprint and an Elsevier manuscript from shared evidence. | Compare reported values with generated CSVs and published sources. |

## Interfaces and study boundaries

The EEG adapter emits a timestamped channel vector with quality and packet continuity information. A completed trailing window yields a probability vector. Confidence, signal age and channel quality enter the supervisor with arm, sensor, emergency and reset signals. The supervisor emits a rate-limited position request, a mode and a motion permission. The simulated plant follows accepted requests. The URDF defines the visualization and kinematic/dynamic model. The low-order Simulink tracking plant approximates servo response in normalized coordinates and is a separate simulation from the URDF dynamics.

Lab inputs are measured in microvolts. The digital twin uses SI units. The servo benchmark uses normalized actuator coordinates, with zero at the model's neutral pose and asymmetric scaling on either side where appropriate. The projection from actuator requests to joint coordinates is an explicit linear map. Nine hand joints in the surrogate contribute four independent coordinates. The complete surrogate therefore has 16 joint variables and 11 independent coordinates. The available EEG classes, user command dimensions and robot actuation rank are distinct.

Training and test data are kept apart prior to window assembly. The main EEG comparison uses motor-imagery classes for the two hand cues and protocol rest; eyes-open baseline is retained as metadata for suitable analyses. Simulated rest decisions and protocol rest accuracy cannot establish free-running no-action reliability. No actuator transport exists in the embedded bench package.

## Extended evidence and model paths

The publications contain editable LaTeX diagrams for the research pipeline, the two neural models, the independent supervisor, residual policy training and the native deployment path. They describe three distinct dynamical tests:

1. The discrete Simulink plant evaluates accepted references under simulated decoder uncertainty and safety transitions.
2. The three-coordinate environment compares TD3 and SAC with the same reference-only policy using matched seeds.
3. The mesh-equipped Simscape assembly prescribes the full 16-joint motion through the 11-driver coupling map and records joint reactions under nominal mass and gravity.

The native bench exposes recording classification and supervisor replay as separate offline entry points. Host and ARM64-emulator process measurements are retained in the results folder. The package diagram shows the files and conversions required to reproduce it.
