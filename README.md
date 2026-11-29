# CONNECT-CAN
Reproducible analysis pipeline for cannabis exposure, brain morphometry and cognition in HCP Young Adults dataset

All processess will be performed in HPC cluster.
We will use several environments:

1. bash - for working with the HPC filesystem, searching for the correct .stat files in the datasets;
2. R and RStudio - for the participant selection (in SSAGA questionnaire); reading .stats files; final ROI aggregation and statistical tests running

The whole general pipeline looks like this:
1) select the targeted participants using agreed criterias in the restricted HCP-YA SSAGA questionnaire variables and generate the selected participants textfile with IDs. For this use script 01_select_alcohol_pilots.
2) find in the unrestricted structural_extended MRI selected participants preprocessed .stats files of prefrontal variables and subcortical variables (structural_extended/participatID/T1w/participantID/stats/). aseg.stats - for the subcortical values; lh/rh.aparc.stats for the prefrontal
3) transfer the selected .stats files to $WORK directory on HPC
4) 

First try will be made with non-targeted for the main analysis population.
After the testing the pipeline, we will register our analysis at OSF and will do the main analysis

Step 02 — FreeSurfer file structure and ROI availability verified for test subject 126628.

### Step 03 — ROI Aggregation

**Status:** Completed (29 November 2026)

- Sample: 40/40 pilot subjects
- FreeSurfer files: StructuralExtended
- Atlas: Desikan–Killiany
- R version: 4.3.1
- PFC measures: bilateral NumVert-weighted cortical thickness
- Hippocampus: bilateral volume
- Missing MRI values: 0

Output: `pilot_brain_ROIs.csv`

Note: Pilot subject IDs are excluded from the primary CONNECT-CAN cannabis analysis.