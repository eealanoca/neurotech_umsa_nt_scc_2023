# Figure and table toolchain

The journal manuscript and preprint share an Elsevier `elsarticle` source. The design uses single-column vector figures with consistent typography, axes and color. Figures with distinct categories use distinct markers or direct labels as well as color.

| Package | Use in this project |
| --- | --- |
| [PGF and TikZ](https://ctan.org/pkg/pgf) | Editable architecture, network, supervisor, policy and deployment diagrams in `graphics/*.tex`. |
| [PGFPlots](https://ctan.org/pkg/pgfplots) | Vector tracking-error and confidence-threshold plots and participant-bootstrap intervals read directly from versioned CSV files. |
| [TX Fonts](https://ctan.org/pkg/txfonts) | Nimbus Roman text in all three documents and TikZ figures. The MATLAB export uses the same font family. |
| [siunitx](https://ctan.org/pkg/siunitx) | Scientific units, grouped numerals and decimal alignment in comparison tables. |
| [booktabs](https://ctan.org/pkg/booktabs) | Table rules and spacing. |
| [amsmath](https://ctan.org/pkg/amsmath) | Numbered equations and aligned model derivations. |
| [Elsevier LaTeX instructions](https://www.elsevier.com/en-gb/researcher/author/policies-and-guidelines/latex-instructions) | Journal class, editable source and references. |

MATLAB exports vector PDFs for signal diagnostics and Simscape traces, and image panels for the CAD meshes. The confusion matrices use the [ColorBrewer Blues](https://colorbrewer2.org/#type=sequential&scheme=Blues&n=9) sequential palette, a shared row-percentage scale and annotated counts. Use `experiments/regenerate_publication_figures.m` from MATLAB to refresh the figure assets with Nimbus Roman No9 L installed. Versioned results CSVs drive the comparison tables. Run `write_extension_tables` and `write_validation_tables` after regenerating measurements, then `docs/publications/build.sh`.
