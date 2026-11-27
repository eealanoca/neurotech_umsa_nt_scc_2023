# Publications

- [Elsevier journal manuscript](NeuroProsthesis-paper.pdf)
- [Preprint with reproduction appendix](NeuroProsthesis-preprint.pdf)
- [Highlights for the manuscript](highlights.txt)

Both English versions use the Elsevier `elsarticle` class, a shared study source and numbered references. The front matter uses the public club profile and institutional address. Submission requires the team's approval of individual credits, affiliations and declarations. Both files are local deliverables.

Build using `./build.sh` with TeX Live, Elsevier's `elsarticle` class, BibTeX and latexmk. The values and tables imported by the manuscripts are generated from the verified experiment CSVs by `write_publication_results` in MATLAB.
