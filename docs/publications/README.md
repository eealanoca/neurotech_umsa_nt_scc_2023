# Publications

- [Elsevier journal manuscript](NeuroProsthesis-paper.pdf)
- [Preprint with reproduction appendix](NeuroProsthesis-preprint.pdf)
- [Highlights for the manuscript](highlights.txt)

The journal manuscript uses the Elsevier `elsarticle` 5p two-column format and numbered references. The preprint includes architecture, kinematics, deployment and reproduction appendices. Both share the article source. The front matter uses the public club profile and institutional address. Submission requires the team's approval of individual credits, affiliations and declarations.

From the repository root, run `./docs/publications/build.sh`. The script uses `latexmk`, pdfLaTeX and BibTeX and writes both PDFs here. All figure assets, CSV plot inputs and generated table rows needed for this build are in the repository. See the [toolchain](figure-toolchain.md) for TeX packages.

To update the measurements and rebuild their tables and figures, follow the [MATLAB workflow](../../README.md#reproduce-the-matlab-experiments) from the repository root.

The three-class revision adds trial-level comparisons of waveform LDA, kernel ridge and shallow log-power CNN alongside the frozen EEGNet reference. The manuscript and preprint import their comparison tables and participant-paired plot from the same MATLAB results. The preprint details layer dimensions, actor and critic branches, hardware interfaces and Simscape kinematics. The figure on motor-imagery cues uses measured poses of the assembled URDF hand.
