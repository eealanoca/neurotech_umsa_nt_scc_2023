#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
archive=data/external/MILimbEEG-v2.zip
mkdir -p data/external
if [ ! -f "$archive" ]; then
    part=$(mktemp data/external/MILimbEEG-v2.XXXXXX)
    trap 'rm -f "$part"' EXIT HUP INT TERM
    curl -fSL --retry 1 --max-filesize 500000000 \
        "https://data.mendeley.com/public-api/zip/x8psbz3f6x/download/2?download=$(date +%s)" \
        -o "$part"
    model_checksum=$(awk 'NR==1 {print $1}' data/manifests/MILimbEEG-v2-archive.sha256)
    printf '%s  %s\n' "$model_checksum" "$part" | sha256sum -c -
    mv "$part" "$archive"
else
    sha256sum -c data/manifests/MILimbEEG-v2-archive.sha256
fi
