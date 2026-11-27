#!/bin/sh
set -eu
cd "$(dirname "$0")"
test "$#" -eq 2 || { printf '%s\n' 'Usage: package.sh ZIG_DISTRIBUTION ARM64_BINARY' >&2; exit 2; }
zig_home=$1
binary=$2
test -x "$binary"
readelf -h "$binary" | grep -q 'Machine:.*AArch64'
if readelf -l "$binary" | grep -q INTERP; then
    printf '%s\n' 'Expected a self-contained static executable.' >&2
    exit 3
fi
dir=dist/NeuroProsthesis-RaspberryPi-ARM64
mkdir -p "$dir/prebuilt" "$dir/licenses"
cp bench.cpp supervisor.hpp settings.csv bandpower-model.csv README.md \
   install.sh run.sh stop.sh test.sh fixture-input.csv fixture-lda-scores.csv \
   fixture-supervisor-output.csv "$dir/"
cp "$binary" "$dir/prebuilt/neuroprosthesis-bench"
cp ../../licenses/ATTRIBUTION.md "$dir/licenses/project-sources.md"
cp "$zig_home/LICENSE" "$dir/licenses/zig.txt"
cp "$zig_home/lib/libc/musl/COPYRIGHT" "$dir/licenses/musl.txt"
for library in libcxx libcxxabi libunwind; do
    cp "$zig_home/lib/$library/LICENSE.TXT" "$dir/licenses/$library.txt"
done
tar -C dist -czf dist/NeuroProsthesis-RaspberryPi-ARM64.tar.gz NeuroProsthesis-RaspberryPi-ARM64
