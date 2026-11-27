# Operation manual

## Research simulation

Run `startup_neuroprosthesis` and then `run_simulation` from the project directory. The generated Simulink controller expects a matrix named `replayInput`, with one timestamp followed by 19 fields at each sample. The fields are 11 normalized requests, confidence, signal age, quality, arm permission, sensor health, emergency stop, reset and movement intent. Boolean fields use 0 or 1. Benchmark conditions feed this input using `Simulink.SimulationInput`. Use `run_control_benchmark` for synthetic replay or `run_posterior_replay` for held-out EEG model outputs. The position request, supervisor mode, permission and simulated plant position are logged separately.

With a disarmed input, the supervisor calibrates after four valid ticks. A fresh, trusted non-rest intent may permit a movement request when armed. Loss of valid packets or confidence suspends updates; restored trust passes through idle before operation resumes. The latch clears only when disarmed and a reset is presented with healthy sensors and the emergency signal released.

## Acquisition bench

Run `acquire_eeg("simulation",[])` to test the bounded signal buffer. Run `acquire_eeg("replay",path)` for one MILimbEEG file. An optional MATLAB function handle receives the completed EEG window, timestamps, quality flag, sample rate and montage. Live acquisition requires the BrainFlow binding. Provide a device structure with `port`, capture duration in `seconds`, verified `electrodes`, and `packetStep` validated for the installed Cyton Daisy firmware. The adapter reports discontinuities and resets its contiguous-window count after a possible gap. Quality and intent should be calibrated on the installed hardware.

## Physical integration gate

Before physical actuation, measure forces, currents, real joint limits, stopping distance and gravitational loads with independent instrumentation. Use hardware current limits, independent limit switches and a hard-wired emergency circuit with an appropriate load-support mechanism. A frozen position command in the simulation is not a tested physical stop. The DRL training environment is simulation-only.
