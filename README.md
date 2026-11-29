# CONNECT-CAN
Reproducible analysis pipeline for cannabis exposure, brain morphometry and cognition in HCP Young Adults dataset

Repository uses GitVersion control and posted in https://github.com/shved47/CONNECT-CAN 

All processes will be performed in HPC cluster. All working scripts described below are laying in the $WORK directory of the user and executed from there

We will use several environments and software:

Environments:
- bash - for working with the HPC filesystem, searching for the correct .stat files in the datasets;
- R and RStudio - for the participant selection (in SSAGA questionnaire); reading .stats files; final ROI aggregation and statistical tests running

Software:
- RStudio
- VSCode
- MobaXterm
- Git+GitHub

*The whole general pipeline looks like this*
1) select the targeted participants using agreed criterias in the restricted HCP-YA SSAGA questionnaire variables and generate the selected participants textfile with IDs. We used RStudio and this script https://github.com/shved47/CONNECT-CAN/blob/main/01_Sample_selection/01_select_alcohol_pilots.rmd 
2) find target preprocessed MRI values using the following path in the HCP dataset structural_extended/participatID/T1w/participantID/stats/. We need these files: aseg.stats (subcortical values); ; lh.aparc.stats and rh.aparc.stats (cortical values).
Use these scripts with bash commands:
- check the presence of the neccesary .stats files https://github.com/shved47/CONNECT-CAN/blob/main/02_MRI_extraction/02_locate_freesurfer_files.sh 
- grab these files and copy them to $WORK directory https://github.com/shved47/CONNECT-CAN/blob/main/02_MRI_extraction/03_collect_freesurfer_stats.sh 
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