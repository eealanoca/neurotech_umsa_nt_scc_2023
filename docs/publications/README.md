# Publications

- [Elsevier journal manuscript](NeuroProsthesis-paper.pdf)
- [Preprint with reproduction appendix](NeuroProsthesis-preprint.pdf)
- [Architecture and assembly diagrams](NeuroProsthesis-architecture.pdf)
- [Highlights for the manuscript](highlights.txt)

Both English versions use the Elsevier `elsarticle` class, a shared study source and numbered references. The front matter uses the public club profile and institutional address. Submission requires the team's approval of individual credits, affiliations and declarations. Both files are local deliverables.

Build using `./build.sh` with TeX Live, Elsevier's `elsarticle` class, BibTeX and latexmk. The values and tables imported by the manuscripts are generated from the verified experiment CSVs by `write_publication_results` in MATLAB.

The revised manuscripts include editable TikZ architectures, PGFPlots measurement curves, a common-holdout model comparison, an independent EEG calibration benchmark and a mesh-equipped Simscape experiment. Regenerate control and common-holdout rows with `write_extension_tables` and independent validation rows with `write_validation_tables` after running the corresponding MATLAB experiments. The package list and figure locations are in the [figure toolchain](figure-toolchain.md).

The three-class revision adds trial-level comparisons of waveform LDA, kernel ridge and shallow log-power CNN alongside the frozen EEGNet reference. The manuscript and preprint import their comparison tables and participant-paired plot from the same MATLAB results. The expanded architecture atlas traces neural feature shapes, actor and critic branches, motor-imagery cues and measured Simscape poses.
