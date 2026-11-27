#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
if [ "$(uname -m)" = aarch64 ] && [ -x prebuilt/neuroprosthesis-bench ]; then
    cp prebuilt/neuroprosthesis-bench build/neuroprosthesis-bench.new
    mv build/neuroprosthesis-bench.new build/neuroprosthesis-bench
    exit
fi
"${CXX:-c++}" -std=c++17 -O2 -Wall -Wextra -Werror -pedantic bench.cpp -o build/neuroprosthesis-bench.new
mv build/neuroprosthesis-bench.new build/neuroprosthesis-bench
