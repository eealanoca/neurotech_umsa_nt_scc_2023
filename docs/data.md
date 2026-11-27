# EEG data and replication

Run `./experiments/fetch-milimb.sh` from the repository root to download [MILimbEEG v2](https://doi.org/10.17632/x8psbz3f6x.2) to `data/external/MILimbEEG-v2.zip` and verify its registered SHA-256 checksum. The download scripts use `curl`, `sha256sum` and standard Linux shell utilities. If downloading manually, use the same archive path and run `sha256sum -c data/manifests/MILimbEEG-v2-archive.sha256` from the repository root.

In MATLAB, run `startup_neuroprosthesis()` and then `extract_milimb()` once. This creates `data/raw/MILimbEEG-v2`, matching the relative paths in the tracked trial manifest. Allow space for the 473 MB archive and about 1.12 GB of extraction.

The original CSVs contain a blank or NaN corner cell, numeric EEG slots 0–15, a consecutive sample-index column and 16 voltage columns in microvolts. The decoder uses the order in `project_config.m`. Extra suffixes of rest files identify a preceding task and its repetition. The metadata CSV is hashed separately and excluded from model fitting. Cross-subject signal copies are flagged by matching SHA-256 hashes or verified full-trial correlation of the aligned signals. Both records are excluded to keep copies out of training and test. The manifest preserves the trial path, identifiers and hash. Under `results`, the audit aggregates inclusion and exclusion reasons. Band and deep pipelines select the same hand-closure and rest labels while retaining MI and ME in separate strata.

## Independent binary benchmark

`experiments/fetch-eegmmidb.sh` downloads 111 EDFs (approximately 270 MB) from [PhysioNet EEGMMIDB 1.0.0](https://physionet.org/content/eegmmidb/1.0.0/) under `data/raw/EEGMMIDB-1.0.0`. The script verifies all selected files against the official SHA-256 manifest. Runs 04, 08 and 12 contain unilateral hand motor imagery, with `T1` assigned to the left fist and `T2` to the right fist. `evaluate_eegmmidb` records montage exclusions in `results/eegmmidb_audit.csv` and fits models using labeled runs from the same participant. The chronological experiment trains on runs 04 and 08 and tests on run 12.

## Complementary sources

| Dataset | Local preparation contract |
| --- | --- |
| [MI OpenBCI](https://openneuro.org/datasets/ds003810) | Preserve BIDS events, sampling frequency, montage, units and participant/session splits. |
| [Finger-BCI](https://doi.org/10.1184/R1/29104040) | The 2025 release is a later supplemental source of approximately 503 GB. Before selecting a subset, separate execution from imagery and preserve finger labels as an independent target. |
| [BCI Competition IV](https://www.bbci.de/competition/iv/) | Select the sub-dataset before mapping classes, montage, reference and trial boundaries. Use official evaluation labels where available. |

`harmonize_eeg` offers explicit channel selection and anti-aliased resampling for inputs converted from those formats to the stated interface. A transfer study requires dataset-specific adapters and independent validation. It must keep incompatible montages, reference schemes and classes separate.

The `eeg_descriptives` routine estimates pooled task spectra, mu/beta power by electrode, and within-recording channel correlations. The eyes-open recording is a separate baseline, so the repository does not interpret between-file contrasts as within-trial ERD/ERS.
