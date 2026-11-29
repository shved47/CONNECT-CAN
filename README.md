# CONNECT-CAN
Reproducible analysis pipeline for cannabis exposure, brain morphometry and cognition in HCP Young Adults dataset
All processess will be performed in HPC cluster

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