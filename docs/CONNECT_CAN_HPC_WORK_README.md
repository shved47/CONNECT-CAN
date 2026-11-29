# CONNECT-CAN | HPC Pilot Workspace

**Project:** CONNECT-CAN — HCP Young Adults structural MRI / cognition pipeline  
**Purpose:** Technical feasibility and reproducibility test (not an inferential study of alcohol effects)  
**Workspace:** `/dss/work/jaza6763/CONNECT_CAN_pilot/`  
**Last documented run:** 2026-11-29  
**Contact:** Project researcher (contact details available via the research team)

## 1. Overview

This directory contains a **pilot-only** set of FreeSurfer-derived structural statistics and processed ROI measures for **40 selected HCP-YA participants** (20 low-alcohol-exposure and 20 regular-alcohol-exposure participants, according to the participant-selection script). Participants were selected using HCP-YA participant-level data merged with SSAGA and were required to report no lifetime cannabis use or other screened illicit-drug use. Consult the participant-selection script and its QC output for the authoritative rules and group counts.

**Important:** Pilot Subject IDs are reserved and must be excluded from all subsequent primary CONNECT-CAN cannabis analyses. The authoritative frozen exclusion registry is kept separately on approved university storage; do not reconstruct or overwrite it from this workspace.

## 2. Directory layout

```text
/dss/work/jaza6763/CONNECT_CAN_pilot/
├── subject_ids/
│   └── pilot_subjects.txt             # 40 HCP Subject IDs; restricted data
├── freesurfer_stats/
│   └── <SubjectID>/
│       ├── lh.aparc.stats             # Left cortical parcels
│       ├── rh.aparc.stats             # Right cortical parcels
│       └── aseg.stats                 # Subcortical segmentation volumes
├── results/
│   ├── freesurfer_file_inventory.csv  # Availability check (40/40 complete)
│   ├── pilot_brain_ROIs.csv           # One row per subject; analysis-ready MRI outcomes
│   └── [other QC / long-format outputs if generated]
├── logs/                               # Optional run logs
├── 02_locate_freesurfer_files.sh       # If copied into this workspace
├── 03_collect_freesurfer_stats.sh     # If copied into this workspace
└── 03_aggregate_ROIs.R                # If copied into this workspace
```

Some scripts may instead be stored only in the GitHub code repository. The files listed as optional are not guaranteed to be present in this workspace; check with `ls`.

## 3. Source data and provenance

- **Dataset:** HCP Young Adults, 2025 structural data release.
- **Read-only shared source:** `/fs/s6k/project/hcpya25/structural_extended/`
- **FreeSurfer source per participant:** `<SubjectID>/T1w/<SubjectID>/stats/`
- **Atlas:** Desikan–Killiany cortical parcellation (`aparc`).
- **No new FreeSurfer reconstruction was run.** The pipeline reads existing HCP-generated `.stats` files. The FreeSurfer software is not needed to aggregate these text-based metrics.
- **R environment used for verified aggregation:** `R/4.3.1-foss-2023a` (`Rscript` 4.3.1).

The pilot selection is defined by a separate R Markdown script. **Do not rerun random sampling or alter reserved pilot IDs** without a documented decision and an updated, controlled registry.

## 4. MRI outcome definitions

| Final region | `aparc.stats` parcel names | Primary measure |
|---|---|---|
| DLPFC | `rostralmiddlefrontal`, `caudalmiddlefrontal` | Bilateral cortical thickness (mm) |
| VLPFC | `parsopercularis`, `parstriangularis`, `parsorbitalis` | Bilateral cortical thickness (mm) |
| OFC | `lateralorbitofrontal`, `medialorbitofrontal` | Bilateral cortical thickness (mm) |
| ACC | `rostralanteriorcingulate`, `caudalanteriorcingulate` | Bilateral cortical thickness (mm) |
| Hippocampus | `Left-Hippocampus`, `Right-Hippocampus` in `aseg.stats` | Bilateral volume (mm³) |

For cortical thickness, first calculate within each hemisphere, then combine hemispheres using the same weights:

```text
ROI thickness = sum(ThickAvg_i * NumVert_i) / sum(NumVert_i)
```

The area-weighted average may be retained as a sensitivity check. The hippocampal outcome is the sum of left and right `Volume_mm3`. **Prefrontal volumes are not among the agreed primary MRI outcomes.** For statistical models with hippocampal volume as the outcome, include ICV as a covariate; ICV is available in HCP phenotypic data (`FS_IntraCranial_Vol`) and its source/units should be verified before modeling.

## 5. Completed steps and QC status

| Step | Status | Evidence / output |
|---|---|---|
| 01. Participant selection and pilot ID reservation | Completed in R | 40 selected IDs; authoritative exclusion registry maintained on approved university storage |
| 02. FreeSurfer file availability | Passed | 40/40 had `lh.aparc.stats`, `rh.aparc.stats`, and `aseg.stats` |
| 03. ROI aggregation with R | Passed technical execution | 40 subjects processed; 0 missing values in the resulting ROI table; output `results/pilot_brain_ROIs.csv` |
| 04. Merge with cognition, demographics, exposure and ICV | Not yet documented here | Pending |
| 05. Statistical pilot / model testing | Not yet documented here | Pending |

**QC caveat:** Successful file parsing and zero missing values do *not* substitute for checking plausible distributions, outliers, source provenance and model assumptions.

## 6. Re-running Step 03 on HPC

From an authorized HPC session, with the original pilot files available:

```bash
module load R/4.3.1-foss-2023a
cd "$WORK/CONNECT_CAN_pilot"
Rscript --vanilla 03_aggregate_ROIs.R
```

If `03_aggregate_ROIs.R` is not present at the workspace root, obtain the approved version from the CONNECT-CAN GitHub code repository and run it using its actual path. **Do not run commands inside the shared HCP source directory or modify source MRI files.** Follow HPC policy for running jobs; move larger or longer-running jobs to a scheduled Slurm compute allocation.

Basic checks (read-only):

```bash
wc -l "$WORK/CONNECT_CAN_pilot/subject_ids/pilot_subjects.txt"    # expected: 40
wc -l "$WORK/CONNECT_CAN_pilot/results/pilot_brain_ROIs.csv"  # expected: 41 (header + 40)
head -n 2 "$WORK/CONNECT_CAN_pilot/results/pilot_brain_ROIs.csv"
```

## 7. Code, access and data handling

**Code and methods** are versioned separately in the private GitHub repository:  
`https://github.com/shved47/CONNECT-CAN`

**Participant-level inputs and outputs** in this workspace are not intended for GitHub. Access to `$WORK` and the shared HCP project is governed by university HPC permissions and HCP data-use conditions. Do not change filesystem permissions or share files publicly. Before inviting a collaborator, confirm that they are authorized to access this HCP release and request access through the HPC/project administrator if necessary.

`$WORK` may have retention and backup limitations. Keep important analysis outputs and the immutable pilot exclusion registry on approved persistent university storage.

## 8. Next analysis step

Merge `results/pilot_brain_ROIs.csv` with the **frozen** pilot metadata (alcohol group, age, gender, education/income if needed, NIH Toolbox cognitive scores and ICV) by `Subject`. Confirm a one-to-one match across all 40 participants before comparing groups or fitting regressions. Use the pilot for pipeline validation, **not** to make inferential claims about alcohol-related brain changes.
