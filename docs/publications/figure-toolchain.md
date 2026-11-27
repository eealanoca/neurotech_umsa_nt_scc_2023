# Figure and table toolchain

The journal manuscript and preprint share an Elsevier `elsarticle` source. The journal uses the 5p two-column layout, with wide figures spanning both columns. The preprint includes extended architecture and deployment appendices. Figures with distinct categories use distinct markers or direct labels as well as color.

Use `latexmk` with TeX Live. On Debian or Ubuntu, the package sets are `latexmk`, `texlive-publishers`, `texlive-latex-extra`, `texlive-fonts-recommended`, `texlive-pictures` and `texlive-science`.

| Package | Use in this project |
| --- | --- |
| [PGF and TikZ](https://ctan.org/pkg/pgf) | Editable architecture, network, supervisor, policy and deployment diagrams in `graphics/*.tex`. |
| [TikZ 3D drawing library](https://tikz.dev/library-3d) | Oblique EEG tensors, feature-map stacks and class readouts. The drawing conventions were reviewed against [PlotNeuralNet](https://github.com/HarisIqbal88/PlotNeuralNet). |
| [PGFPlots](https://ctan.org/pkg/pgfplots) | Vector tracking-error and confidence-threshold plots and participant-bootstrap intervals read directly from versioned CSV files. |
| [TX Fonts](https://ctan.org/pkg/txfonts) | Nimbus Roman text in both documents and TikZ figures. The MATLAB export uses the same font family. |
| [siunitx](https://ctan.org/pkg/siunitx) | Scientific units, grouped numerals and decimal alignment in comparison tables. |
| [booktabs](https://ctan.org/pkg/booktabs) | Table rules and spacing. |
| [amsmath](https://ctan.org/pkg/amsmath) | Numbered equations and aligned model derivations. |
| [sttools](https://ctan.org/pkg/sttools) | `stfloats` and `flushend` for the two-column layout. |
| [Elsevier LaTeX instructions](https://www.elsevier.com/en-gb/researcher/author/policies-and-guidelines/latex-instructions) | Journal class, editable source and references. |

MATLAB exports vector PDFs for signal diagnostics and Simscape traces, and orthographic image panels for the registered CAD meshes. The cue plate uses measured open and flexed poses, with the right-hand model reflected for left-hand cues. The confusion matrices use the [ColorBrewer Blues](https://colorbrewer2.org/#type=sequential&scheme=Blues&n=9) sequential palette, a shared row-percentage scale and annotated counts.

To refresh MATLAB figure assets, install Nimbus Roman No9 L and extract MILimbEEG as described in the [data guide](../data.md). Run `startup_neuroprosthesis()` and `regenerate_publication_figures()` from the repository root in MATLAB. The regeneration uses the supplied trained networks and simulation traces. Follow the [paper output workflow](../../README.md#policy-experiments-and-paper-outputs) when regenerating the underlying results and tables.
