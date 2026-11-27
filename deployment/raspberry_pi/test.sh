#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ "$#" -eq 1 ]; then
    "$1" build/neuroprosthesis-bench-arm64 --replay settings.csv fixture-input.csv build/fixture-stop-marker \
        > build/fixture-supervisor-actual.csv
    "$1" build/neuroprosthesis-bench-arm64 --synthetic bandpower-model.csv \
        > build/fixture-lda-actual.csv
else
    if [ ! -x build/neuroprosthesis-bench ]; then
        ./install.sh
    fi
    ./run.sh > build/fixture-supervisor-actual.csv
    build/neuroprosthesis-bench --synthetic bandpower-model.csv > build/fixture-lda-actual.csv
fi
compare() {
    awk -F, 'NR==FNR {
        n=FNR; columns[FNR]=NF
        for(i=1;i<=NF;i++) expected[FNR,i]=$i
        next
    }
    FNR==1 { next }
    {
        row=FNR-1
        if(NF!=columns[row]) exit 2
        for(i=1;i<=NF;i++) {
            delta=($i+0)-expected[row,i]
            if(delta*delta>1e-16) exit 3
        }
    }
    END { if(FNR-1!=n) exit 4 }' "$1" "$2"
}
compare fixture-supervisor-output.csv build/fixture-supervisor-actual.csv
compare fixture-lda-scores.csv build/fixture-lda-actual.csv
printf '%s\n' "Supervisor and LDA MATLAB fixture parity passed."
