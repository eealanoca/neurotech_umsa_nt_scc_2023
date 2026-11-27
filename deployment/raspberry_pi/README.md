# Raspberry Pi bench package

This directory contains a portable offline C++17 decoder, a command supervisor, trained band-power coefficients and MATLAB-generated fixtures. It targets 64-bit Raspberry Pi OS. Its command output is CSV for bench inspection. It has no actuator interface. The separate MATLAB research code covers BrainFlow live capture, network training and Simulink.

Unpack the ARM64 tarball on the target and run `./install.sh`, which selects its bundled static executable. The source checkout can also build a native executable using an existing C++17 compiler. Run `./test.sh` to compare classifier scores and supervisor traces with the MATLAB fixtures. Run `./run.sh` for the bundled simulated input. An optional numeric CSV argument substitutes a supervisor replay stream. Run `./run.sh --classify path/to/EEG-trial.csv` to compute three LDA discriminant scores for a single 500-sample, 16-channel MILimbEEG record. This mode is offline and its scores are uncalibrated. Run `./stop.sh` to request a replay stop between rows.

The ARM64 tarball includes a statically linked executable. A build made with the source checkout's default host compiler uses the operating system's standard C++ and C libraries. The package needs neither MATLAB, ROS, Python, PyTorch, internet access, a GPU, nor the data corpus. The generated host executable stays under the ignored `build` directory. Record device architecture, target QA, latency, jitter, peak memory, thermal behavior and power on physical Pi hardware before deployment.

## Build the ARM64 tarball

Cross-compile the package with Zig 0.14.1 from this directory:

```sh
mkdir -p build
zig c++ -target aarch64-linux-musl -std=c++17 -O2 -static -s \
    bench.cpp -o build/neuroprosthesis-bench-arm64
./test.sh /path/to/qemu-aarch64-static
./package.sh /absolute/path/to/zig-distribution build/neuroprosthesis-bench-arm64
```

The fixture test under emulation establishes ARM64 numerical parity. A real Raspberry Pi timing, power and acquisition test remains a separate measurement.

## Process benchmark

From a source checkout with the host executable built, run `./benchmark.sh 20` to measure the two offline executable entry points. An optional second argument supplies the absolute path to QEMU and additionally measures `build/neuroprosthesis-bench-arm64`. Each reported process time includes invocation overhead and each RSS measurement is for the process as measured by GNU time. The executable is exercised on the development machine. The process benchmark is separate from Raspberry Pi streaming and device measurements.
