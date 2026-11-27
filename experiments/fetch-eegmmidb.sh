#!/bin/sh
# Fetch public unilateral motor-imagery runs only. Raw files remain local.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
target=data/raw/EEGMMIDB-1.0.0
mkdir -p "$target"
if [ ! -s "$target/official-sha256.txt" ]; then
    curl -fsSL --connect-timeout 15 --max-time 65 --retry 2 \
        'https://physionet.org/files/eegmmidb/1.0.0/SHA256SUMS.txt' -o "$target/official-sha256.txt.part"
    mv "$target/official-sha256.txt.part" "$target/official-sha256.txt"
fi
manifest="$target/subset.sha256"
for subject in $(seq 1 3 109); do
    for run in 04 08 12; do printf 'S%03d/S%03dR%s.edf\n' "$subject" "$subject" "$run"; done
done | awk 'NR==FNR {wanted[$1]=1; next} $2 in wanted {print $1 "  " $2; n++}
            END {if (n!=111) exit 1}' - "$target/official-sha256.txt" > "$manifest"
cd "$target"
xargs -n 2 -P 6 sh -c '
    digest=$1
    path=$2
    if [ -f "$path" ] && printf "%s  %s\n" "$digest" "$path" | sha256sum --check --status; then
        exit 0
    fi
    mkdir -p "$(dirname "$path")"
    url="https://physionet.org/files/eegmmidb/1.0.0/$path"
    curl -fsSL --connect-timeout 15 --max-time 65 --retry 2 "$url" -o "$path.part" &&
        printf "%s  %s\n" "$digest" "$path.part" | sha256sum --check --status && mv "$path.part" "$path"
' sh < subset.sha256
sha256sum --check --quiet subset.sha256
