#!/bin/sh
set -eu
bench_root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
bench="$bench_root/build/neuroprosthesis-bench"
if [ "${1:-}" = "--classify" ]; then
    test "$#" -eq 2
    exec "$bench" --classify "$bench_root/bandpower-model.csv" "$2"
fi
test "$#" -le 1
mkdir -p "$bench_root/build"
exec 9>"$bench_root/build/replay.lock"
flock -n 9
rm -f "$bench_root/build/stop"
exec "$bench" --replay "$bench_root/settings.csv" "${1:-$bench_root/fixture-input.csv}" "$bench_root/build/stop"
