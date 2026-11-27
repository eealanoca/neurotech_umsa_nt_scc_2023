# Verification and limitations

The reproduction used MATLAB R2025b on x86-64 Linux. Product and feature probes are recorded in `results/matlab_environment.txt` and `results/matlab_features.csv`. The reported runs used CPU execution. BrainFlow was absent from the MATLAB installation.

| Evidence | Result |
| --- | --- |
| Data acquisition and audit | Official v2 archive verified with SHA-256. 7,440 EEG trials from 60 numbered subjects and one annotation CSV. The audit flagged 186 exact or confirmed near-duplicate pairs between subjects. 6,357 eligible trials remained across MI and ME. |
| Offline EEG | Classical and deep results, split records and confusion counts are in `results`. The fixed 0.70 confidence gate abstained on all 435 held-out EEG trials. The threshold sweep and MATLAB–Simulink decision parity are recorded in the posterior results. Full replay probabilities are local working data. |
| Robot description | URDF imported with 16 joint variables and an explicit rank-11 driver map. Jacobian, inverse kinematics and inverse/forward dynamics consistency were checked numerically. |
| Simscape Multibody | A primitive model imported from the surrogate URDF ran for 0.2 s. Joint coupling for kinematic checks was applied explicitly in Robotics System Toolbox. |
| Simulink tracking | 192 synthetic rollouts across six assigned dimensions and four strategies. No accepted request changed in a blocked interval. |
| Policy experiment | Compact TD3 and SAC policies were trained on the separate simulated servo. On 24 paired evaluation seeds, the reference-only controller had lower terminal error than either policy. MATLAB's exported TD3 evaluation function was called on host. |
| Native bench | C++ supervisor and band-power LDA produced MATLAB-equivalent outputs on supplied fixtures on x86-64 and in ARM64 QEMU. The tarball packages a static ARM64 binary. MATLAB Coder generated an independent C++ supervisor build whose host fixture matched all 23 MATLAB rows. |
| Physical work | Live EEG acquisition, CAD mates/inertial validation, calibrated contact dynamics, final actuator and interlock integration, and Raspberry Pi timing, power, thermal and processor-in-the-loop tests require hardware. |

The study cannot establish the number of independent commands a human can reliably supply. The servo tracks assigned simulation targets. The nominal mechanical model has unresolved manufacturing and actuator parameters. A battery-powered acquisition bench, independent electrical and mechanical limits, and prospective ethics approval would be required before new human trials.

## Reproduce the generated C++ check

Run `export_supervisor_coder()` in MATLAB. Set `MATLAB_ROOT` to the path returned by `matlabroot` and run the following commands from the repository root.

```sh
c++ -std=c++17 -O2 -I .work/coder_supervisor -I "$MATLAB_ROOT/extern/include" \
    tests/coder_fixture.cpp .work/coder_supervisor/supervisor_step.cpp \
    .work/coder_supervisor/all.cpp -o .work/coder_supervisor/coder-fixture
.work/coder_supervisor/coder-fixture deployment/raspberry_pi/fixture-input.csv \
    deployment/raspberry_pi/fixture-supervisor-output.csv
```

## Regenerate process measurement summaries

Build the x86-64 binary and, for the emulated measurements, build the ARM64 binary using the [deployment guide](../deployment/raspberry_pi/README.md). Run the following from the repository root with GNU `time` installed and the QEMU path set to the local executable.

```sh
./deployment/raspberry_pi/benchmark.sh 20 /absolute/path/to/qemu-aarch64-static \
    > results/deployment_process_runs.csv
```

Run `summarize_runtime_bench()` in MATLAB to regenerate the process summary. Timing and peak memory depend on the development host and emulator. The supplied CSVs preserve the measurements reported in the papers.

## Extended verification

- The four decoders were evaluated on one common subject holdout. Re-scoring the saved neural models reproduced the original EEGNet and TCN confusion counts. New CSVs contain per-class counts, ranking metrics, confidence calibration, threshold coverage and subject-level results.
- A spatial model selected on MILimbEEG validation reached 0.306 balanced accuracy on the subject holdout compared with 0.374 for the fixed EEGNet. The validation grid, locked configuration and paired difference are in `results/eeg_revision_*.csv`.
- In the independent PhysioNet two-class benchmark, the tangent-space classifier achieved 0.661 mean subject balanced accuracy across held-out runs and 0.643 on the chronological final run. Temperature chosen from precursory runs reduced final-run stable log loss from 5.383 to 0.633 and ECE from 0.331 to 0.062. These results used labeled calibration runs for each participant. All 111 selected EDFs matched the published checksums. Thirty-five subjects passed the montage and sampling-rate checks.
- The registered CAD variant represents 26 source STL parts with 23,800 triangles. The five-second Simscape prescribed motion preserved the nominal coupling and produced joint position, force and torque traces. The mechanics model uses nominal inertias and retains the primitive collision envelopes.
- Matched tracking intervals and policy intervals resample scenario pairs. The replay analysis distinguishes correct, opposite and protocol-rest commands at four thresholds.
- The deployment process benchmark measures launched offline workloads on x86-64 and ARM64 QEMU. Each observed workload has 20 measured executions after a warm-up. Values include process overhead and, for ARM64, emulator overhead.

## Development-locked three-class comparison

Three CPU-only families used the same 34 training, 11 validation and 11 test participants. The waveform comparison included an auxiliary execution-protocol training condition. All models were selected on imagery-protocol validation trials. The primary family and the SHA-256 of each selected settings file are recorded in `results/milimb_comparison_lock.csv`. The 435 test recordings had previously been used to evaluate EEGNet. There were 55 left-hand cues, 54 right-hand cues and 326 rest cues.

The selected waveform LDA scored 0.389 mean subject balanced accuracy versus 0.374 for EEGNet. The paired 95% participant-bootstrap interval for the difference was −8.9 to +11.7 percentage points. An independent pass through the exported MATLAB readout reproduced all 435 saved probability vectors within 1e-12. The other family winners scored 0.300 (kernel ridge) and 0.339 (shallow log-power CNN). The model comparison CSV also contains pooled accuracy, macro F1, ROC area, Brier score, log loss and expected calibration error.

The trial-end Simulink replay used a fresh armed decision at 4 s in each of 435 cold starts. At confidence 0.70 it gave 14 correct and six opposite-pose requests across 109 hand cues, and 70 requests across 326 rest cues. The model asserted that no earlier tick moved the request and that every authorization produced the expected 0.09 increment. Event-level results are in `results/milimb_finalist_replay_events.csv`.
