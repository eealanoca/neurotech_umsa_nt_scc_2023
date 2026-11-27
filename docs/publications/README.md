# Publications

- [Elsevier journal manuscript](NeuroProsthesis-paper.pdf)
- [Preprint with reproduction appendix](NeuroProsthesis-preprint.pdf)
- [Highlights for the manuscript](highlights.txt)

The English journal manuscript uses the Elsevier `elsarticle` 5p two-column format and numbered references. The preprint includes architecture, kinematics, deployment and reproduction appendices. Both share the article source. The front matter uses the public club profile and institutional address. Submission requires the team's approval of individual credits, affiliations and declarations. Both files are local deliverables.

Build using `./build.sh` with TeX Live, Elsevier's `elsarticle` class, BibTeX and latexmk. The values and tables imported by the manuscripts are generated from the verified experiment CSVs by `write_publication_results` in MATLAB.

The revised manuscripts include editable TikZ architectures, PGFPlots measurement curves, a common-holdout model comparison, an independent EEG calibration benchmark and a mesh-equipped Simscape experiment. Regenerate control and common-holdout rows with `write_extension_tables` and independent validation rows with `write_validation_tables` after running the corresponding MATLAB experiments. The package list and figure locations are in the [figure toolchain](figure-toolchain.md).

The three-class revision adds trial-level comparisons of waveform LDA, kernel ridge and shallow log-power CNN alongside the frozen EEGNet reference. The manuscript and preprint import their comparison tables and participant-paired plot from the same MATLAB results. The preprint details layer dimensions, actor and critic branches, hardware interfaces and Simscape kinematics. The figure on motor-imagery cues uses measured poses of the assembled URDF hand.
