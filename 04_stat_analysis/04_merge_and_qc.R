###########################################################
# Inputs:
# -  pilot metadata (Step 01)
# -  FreeSurfer-derived ROI measures (Step 03)
# -  list of 40 Subject IDs
#
# Output:
# - pilot_analysis_dataset.csv
# - pilot_merge_missingness.csv
#
###########################################################

# 1. Define paths -----------------------------------------

work_dir <- file.path(
  Sys.getenv("WORK"),
  "CONNECT_CAN_pilot"
)

data_dir <- file.path(
  Sys.getenv("DATA"),
  "CONNECT_CAN", "pilots"
)

metadata_file <- file.path(
  data_dir, "subj_select",
  "pilot_subjects_metadata.csv"
)

roi_file <- file.path(
  data_dir, "roi_results",
  "pilot_brain_ROIs.csv"
)

ids_file <- file.path(
  work_dir, "subject_ids",
  "pilot_subjects.txt"
)

output_dir <- file.path(work_dir, "results")
dir.create(output_dir, recursive = TRUE,
           showWarnings = FALSE)

# 2. Verify input files -----------------------------------

required_files <- c(
  metadata_file, roi_file, ids_file
)

if (!all(file.exists(required_files))) {
  stop(
    "Missing input files:\n",
    paste(
      required_files[!file.exists(required_files)],
      collapse = "\n"
    )
  )
}

# 3. Read data --------------------------------------------

metadata <- read.csv(
  metadata_file,
  colClasses = c(Subject = "character"),
  check.names = FALSE
)

brain <- read.csv(
  roi_file,
  colClasses = c(Subject = "character"),
  check.names = FALSE
)

pilot_ids <- trimws(readLines(ids_file))
pilot_ids <- pilot_ids[nzchar(pilot_ids)]

# 4. Validate IDs -----------------------------------------

stopifnot(
  length(pilot_ids) == 40,
  !anyDuplicated(pilot_ids),
  !anyDuplicated(metadata$Subject),
  !anyDuplicated(brain$Subject)
)

if (!setequal(metadata$Subject, pilot_ids)) {
  stop("Metadata IDs do not match frozen pilot IDs.")
}

if (!setequal(brain$Subject, pilot_ids)) {
  stop("MRI IDs do not match frozen pilot IDs.")
}

# 5. Verify five MRI outcomes -----------------------------

mri_outcomes <- c(
  "DLPFC_Bilateral_Thickness",
  "VLPFC_Bilateral_Thickness",
  "OFC_Bilateral_Thickness",
  "ACC_Bilateral_Thickness",
  "Hippocampus_Bilateral_Vol"
)

if (!all(mri_outcomes %in% names(brain))) {
  stop("One or more MRI outcomes are missing.")
}

for (variable in mri_outcomes) {
  x <- brain[[variable]]

  if (!is.numeric(x) ||
        anyNA(x) ||
        any(!is.finite(x)) ||
        any(x <= 0)) {
    stop("Invalid MRI outcome: ", variable)
  }
}

# 6. Merge ------------------------------------------------

overlapping_columns <- intersect(
  setdiff(names(metadata), "Subject"),
  setdiff(names(brain), "Subject")
)

if (length(overlapping_columns) > 0) {
  stop(
    "Overlapping variables: ",
    paste(overlapping_columns, collapse = ", ")
  )
}

analysis_data <- merge(
  metadata,
  brain,
  by = "Subject",
  all = FALSE,
  sort = FALSE
)

# Preserve original participant order
analysis_data <- analysis_data[
  match(pilot_ids, analysis_data$Subject),
]

stopifnot(
  nrow(analysis_data) == 40,
  identical(analysis_data$Subject, pilot_ids)
)

# 7. Check group assignments ------------------------------

possible_group_names <- c(
  "Alcohol_Use_Group",
  "Pilot_Group",
  "Alcohol_Group",
  "Group"
)

group_variable <- intersect(
  possible_group_names,
  names(analysis_data)
)

if (length(group_variable) == 0) {
  cat(
    "Available metadata columns:\n",
    paste(names(metadata), collapse = ", "),
    "\n"
  )
  stop("Alcohol group variable not found.")
}

group_variable <- group_variable[1]

group_counts <- table(
  analysis_data[[group_variable]],
  useNA = "always"
)

print(group_counts)

if (
  length(unique(analysis_data[[group_variable]])) != 2 ||
  anyNA(analysis_data[[group_variable]]) ||
  any(as.integer(table(
    analysis_data[[group_variable]]
  )) != 20)
) {
  stop("Expected exactly two groups of 20 participants.")
}

# 8. Missingness ------------------------------------------

missingness <- data.frame(
  Variable = names(analysis_data),
  Missing_N = sapply(
    analysis_data,
    function(x) sum(is.na(x))
  )
)

print(missingness)

# 9. Check ICV --------------------------------------------

if ("FS_IntraCranial_Vol" %in%
    names(analysis_data)) {

  icv <- suppressWarnings(
    as.numeric(
      analysis_data$FS_IntraCranial_Vol
    )
  )

  if (anyNA(icv) || any(icv <= 0)) {
    warning("Missing or invalid ICV values.")
  }

} else {
  warning("ICV not found in metadata.")
}

# 10. Save results ----------------------------------------

write.csv(
  analysis_data,
  file.path(
    output_dir,
    "pilot_analysis_dataset.csv"
  ),
  row.names = FALSE
)

write.csv(
  missingness,
  file.path(
    output_dir,
    "pilot_merge_missingness.csv"
  ),
  row.names = FALSE
)

cat("\n====================================\n")
cat("CONNECT-CAN STEP 04 COMPLETED\n")
cat("Participants:", nrow(analysis_data), "\n")
cat("Groups:", group_variable, "\n")
cat("MRI outcomes:", length(mri_outcomes), "\n")
cat(
  "Output:",
  file.path(
    output_dir,
    "pilot_analysis_dataset.csv"
  ),
  "\n"
)
cat("====================================\n")
