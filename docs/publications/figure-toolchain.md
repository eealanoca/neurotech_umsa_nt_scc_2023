# Figure and table toolchain

The journal manuscript and preprint share an Elsevier `elsarticle` source. The design uses single-column vector figures with consistent typography, axes and color. Figures with distinct categories use distinct markers or direct labels as well as color.

| Package | Use in this project |
| --- | --- |
| [PGF and TikZ](https://ctan.org/pkg/pgf) | Editable architecture, network, supervisor, policy and deployment diagrams in `graphics/*.tex`. |
| [PGFPlots](https://ctan.org/pkg/pgfplots) | Vector tracking-error and confidence-threshold plots read directly from versioned CSV files. |
| [siunitx](https://ctan.org/pkg/siunitx) | Scientific units, grouped numerals and decimal alignment in comparison tables. |
| [booktabs](https://ctan.org/pkg/booktabs) | Table rules and spacing. |
| [amsmath](https://ctan.org/pkg/amsmath) | Numbered equations and aligned model derivations. |
| [Elsevier LaTeX instructions](https://www.elsevier.com/en-gb/researcher/author/policies-and-guidelines/latex-instructions) | Journal class, editable source and references. |

MATLAB exports vector PDFs for signal diagnostics and Simscape traces, and image panels for the CAD meshes. Versioned results CSVs drive the comparison tables. Run `evaluate_control_evidence` and `write_extension_tables` after regenerating measurements, then `docs/publications/build.sh`. Figures remain editable through the generating MATLAB or LaTeX sources rather than in the compiled manuscript PDFs.
