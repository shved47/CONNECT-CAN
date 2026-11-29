# CONNECT-CAN
Reproducible analysis pipeline for cannabis exposure, brain morphometry and cognition in HCP Young Adults dataset.

Following research questions were put on a plate:

RQ1. Cannabis-Use Patterns and Cognitive Performance

*Do young adults differ in executive functioning and episodic memory across four cannabis-use groups: heavy current users (HCU), non-heavy current users (n-HCU), last-month abstinent users (LMA), and non-users (NU)?*

*Participants are classified using selected SSAGA cannabis-use indicators*
- Heavy Current Users (HCU): Recent cannabis users with a history of almost-daily use, operationalized using MJ3Rec and related recency information.
- Non-Heavy Current Users (n-HCU): Past-month cannabis users without qualifying recent almost-daily use.
- Last-Month Abstinent Users (LMA): Cannabis users reporting use within the past year but not during the past 30 days.
- Non-Users (NU): Individuals reporting no lifetime cannabis use (MJ1 = 0).

*Primary cognitive outcomes*
- Inhibitory control and attention: Flanker_AgeAdj
- Episodic memory: PicSeq_AgeAdj

*Secondary cognitive outcomes*
- Cognitive flexibility: CardSort_AgeAdj
- Working memory: ListSort_AgeAdj
- Processing speed: ProcSpeed_AgeAdj

RQ2 Cannabis Exposure History and Cognitive Performance

*To what extent are lifetime cannabis exposure characteristics and more recent cannabis use associated with executive functioning and episodic memory in young adults?*

Two exposure dimensions are examined:
Lifetime exposure characteristics
- Age of first cannabis use (MJ2AgeOn)
- Time since first cannabis use (current age minus age at first use)
- Age of onset of almost-daily cannabis use (MJ3AgeOn)
- Time since onset of almost-daily cannabis use (current age minus age at onset)
- Longest period of almost-daily cannabis use (MJ3D)
- Lifetime cannabis use (MJ1a)

Recent exposure
- Past-year cannabis consumption (MJ2C)

Associations with Flanker_AgeAdj and PicSeq_AgeAdj will be examined using regression models

RQ3. Cannabis Exposure, Brain Structure, and Cognitive Performance

*Are cannabis exposure characteristics associated with regional brain structure and cognitive performance, and do brain structural measures statistically account for variation in cannabis–cognition associations?*

Used preprocessed tructural MRI outcome, derived from FreeSurfer segmentation and the Desikan–Killiany cortical parcellation.

Final MRI variables include:
*Cortical thickness (four bilateral composite ROIs)*
- Dorsolateral prefrontal cortex (DLPFC)
- Ventrolateral prefrontal cortex (VLPFC)
- Orbitofrontal cortex (OFC)
- Anterior cingulate cortex (ACC)

*Subcortical volume*
- Bilateral hippocampal volume

Cortical thickness is calculated using vertex-weighted aggregation of the selected atlas parcels. Hippocampal volume is analyzed with intracranial volume (ICV) as a covariate.

Analyses will examine associations between cannabis exposure, regional structural measures, and cognitive performance. Exploratory statistical mediation models may be considered where justified by the observed associations.

*Methodological Pilot*

Before applying the analysis pipeline to the primary cannabis sample, an independent methodological pilot is conducted using 40 participants selected according to alcohol exposure (to test also SSAGA questionnaire selection procedure).

- Low alcohol exposure: up to 20 participants consuming alcohol no more than 1–2 days per year
- Regular alcohol exposure: up to 20 participants consuming alcohol at least weekly

The pilot tests participant selection, FreeSurfer data extraction, ROI aggregation, neurocognitive data integration, quality control, and statistical workflows.

Pilot participants are registered in a frozen exclusion list and excluded from subsequent primary CONNECT-CAN analyses. Pilot analyses are methodological and are not intended to establish inferential conclusions about alcohol exposure.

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
Execute these scripts in bash terminal:
- check the presence of the neccesary .stats files https://github.com/shved47/CONNECT-CAN/blob/main/02_MRI_extraction/02_locate_freesurfer_files.sh 
- grab these files and copy them to $WORK directory https://github.com/shved47/CONNECT-CAN/blob/main/02_MRI_extraction/03_collect_freeVentrolateral prefrontal cortex (VLPFC)surfer_stats.sh 

3) Make MRI files aggregation using R in HPC

We aggregare MRI variables according to the Desikan-Killiany atlas https://doi.org/10.1016/j.neuroimage.2006.01.021. Following ROI are combined (freesurfer terms used)
* Dorsolateral prefrontal cortex (DLPFC) = rostralmiddlefrontal+caudalmiddlefrontal. Responsible for top-down processing and working memory
* Ventrolateral prefrontal cortex (VLPFC) = parsopercularis+parstriangularis+parsorbitalis. Inhibitory control,  selection.
* Orbitofrontal cortex (OFC) = lateralorbitofrontal+medialorbitofrontal. Descision making, reward-taking behaviour
* Anterior cingulate cortex (ACC) = rostralanteriorcingulate
caudalanteriorcingulate. Inhibitory control

Execute this script in R https://github.com/shved47/CONNECT-CAN/blob/main/03_ROI_processing/03_aggregate_ROIs.R

4) Building the illustration of the selected ROI using FreeSurfer
We use one random pilot subject annotations data 

Execute this script with sbash https://github.com/shved47/CONNECT-CAN/blob/main/05_visualizations/05_render_PFC_standard_views.sbatch


6) Merging all neccesary variables in one dataset
All the next steps will be performed in RStudio also in HPC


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