#!/bin/sh
# Process-level measurements on the current host, optionally with ARM64 QEMU.
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$here"
runs="${1:-20}"
case "$runs" in *[!0-9]*|'') exit 2;; esac
test "$runs" -ge 1
test "$runs" -le 100
emulator="${2:-}"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/neuro-bench.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
printf '%s\n' 'Backend,Workload,Replicate,ElapsedMilliseconds,PeakRSSKiB'
measure() {
    backend=$1
    workload=$2
    shift 2
    "$@" >/dev/null
    i=1
    while [ "$i" -le "$runs" ]; do
        before=$(date +%s%N)
        /usr/bin/time -f '%M' -o "$tmp/rss" "$@" >/dev/null
        after=$(date +%s%N)
        awk -v n="$((after-before))" -v b="$backend" -v w="$workload" -v i="$i" \
            '{printf "%s,%s,%d,%.4f,%d\n",b,w,i,n/1e6,$1}' "$tmp/rss"
        i=$((i+1))
    done
}
measure host spectral build/neuroprosthesis-bench --synthetic bandpower-model.csv
measure host replay build/neuroprosthesis-bench --replay settings.csv fixture-input.csv "$tmp/missing"
if [ -n "$emulator" ]; then
    measure arm64-qemu spectral "$emulator" build/neuroprosthesis-bench-arm64 --synthetic bandpower-model.csv
    measure arm64-qemu replay "$emulator" build/neuroprosthesis-bench-arm64 \
        --replay settings.csv fixture-input.csv "$tmp/missing"
fi
