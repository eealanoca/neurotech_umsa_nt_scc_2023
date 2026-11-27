# Publications

- [Elsevier journal manuscript](NeuroProsthesis-paper.pdf)
- [Preprint with reproduction appendix](NeuroProsthesis-preprint.pdf)
- [Architecture and assembly diagrams](NeuroProsthesis-architecture.pdf)
- [Highlights for the manuscript](highlights.txt)

Both English versions use the Elsevier `elsarticle` class, a shared study source and numbered references. The front matter uses the public club profile and institutional address. Submission requires the team's approval of individual credits, affiliations and declarations. Both files are local deliverables.

Build using `./build.sh` with TeX Live, Elsevier's `elsarticle` class, BibTeX and latexmk. The values and tables imported by the manuscripts are generated from the verified experiment CSVs by `write_publication_results` in MATLAB.

The revised manuscripts include editable TikZ architectures, PGFPlots measurement curves, a common-holdout model comparison, and a mesh-equipped Simscape experiment. [The figure toolchain](figure-toolchain.md) lists the packages and source locations. Regenerate the additional table rows with `write_extension_tables` after running the corresponding MATLAB experiments.
