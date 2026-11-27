#!/bin/sh
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$here"
mkdir -p ../../.work/latex
for version in paper preprint architecture; do
    latexmk -silent -pdf -interaction=nonstopmode -halt-on-error -outdir=../../.work/latex "$version.tex"
    cp "../../.work/latex/$version.pdf" "NeuroProsthesis-$version.pdf"
done
