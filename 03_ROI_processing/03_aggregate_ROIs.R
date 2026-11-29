#########################
# FREESURFER ROI AGGREGATION
# Pilot participants 20 low / 20 regular alcohol)
# Desikan-Killiany atlas, preprocessed parcellations .stats (aparc)
# Version: 2026-11-29
#
# Our MRI endpoints:
#   - DLPFC, VLPFC, OFC, ACC: bilateral cortical thickness
#   - Hippocampus: bilateral volume
#
# LH+RH thickness and hipp volumes are saved for additional QC
# PFC volume is NOT included in the analysis output -> we didnt want to use them
# NumVert- and SurfArea-weighted thickness are computed separately
#
# Input on HPC:
#   $WORK/CONNECT_CAN_pilot/subject_ids/pilot_subjects.txt
#   $WORK/CONNECT_CAN_pilot/freesurfer_stats/<ID>/
#       lh.aparc.stats, rh.aparc.stats, aseg.stats
#
# Outputs on HPC ($WORK/CONNECT_CAN_pilot/results/):
#   pilot_brain_ROIs.csv -> analysis-ready MRI endpoints
#   pilot_ROI_long.csv -> hemispheric and bilateral quality check detail
#   pilot_ROI_parcels_long.csv -> raw requested parcel measures
#   pilot_ROI_weighting_QC.csv -> NumVert vs SurfArea differences
#
# used only RStudio
##########################

# 1. Paths and IDs ------------------------------------------
work_dir <- Sys.getenv("WORK", unset = "")
if (!nzchar(work_dir)) stop("WORK environment variable is not set.")

project_dir <- file.path(work_dir, "CONNECT_CAN_pilot")
subject_file <- file.path(project_dir, "subject_ids", "pilot_subjects.txt")
stats_root <- file.path(project_dir, "freesurfer_stats")
results_dir <- file.path(project_dir, "results")

if (!file.exists(subject_file)) stop("Missing subject list: ", subject_file)
if (!dir.exists(stats_root)) stop("Missing stats folder: ", stats_root)
dir.create(results_dir, recursive = TRUE, showWarnings = FALSE)

subjects <- trimws(readLines(subject_file, warn = FALSE))
subjects <- subjects[nzchar(subjects)]
if (length(subjects) != 40L) {
  stop("Expected 40 pilot subjects, found ", length(subjects), ".")
}
if (anyDuplicated(subjects)) stop("Duplicate IDs in subject list.")
if (any(!grepl("^[0-9]+$", subjects))) {
  stop("Unexpected nonnumeric subject ID. Check pilot_subjects.txt.")
}

# 2. Prespecified Desikan-Killiany ROI definitions ---------
roi_map <- list(
  DLPFC = c("rostralmiddlefrontal", "caudalmiddlefrontal"),
  VLPFC = c("parsopercularis", "parstriangularis", "parsorbitalis"),
  OFC   = c("lateralorbitofrontal", "medialorbitofrontal"),
  ACC   = c("rostralanteriorcingulate", "caudalanteriorcingulate")
)
parcel_names <- unique(unlist(roi_map, use.names = FALSE))

# 3. Read FreeSurfer text tables ----------------------------
read_fs_table <- function(path, expected_columns, column_names) {
  if (!file.exists(path)) stop("Missing file: ", path)
  if (file.access(path, 4L) != 0L) stop("Unreadable file: ", path)

  x <- tryCatch(
    read.table(path, header = FALSE, comment.char = "#",
               stringsAsFactors = FALSE, fill = FALSE),
    error = function(e) stop("Cannot parse ", path, ": ", conditionMessage(e))
  )
  if (ncol(x) != expected_columns || nrow(x) == 0L) {
    stop("Unexpected table dimensions (", nrow(x), " rows, ", ncol(x),
         " columns): ", path)
  }
  names(x) <- column_names
  x
}

read_aparc <- function(path) {
  x <- read_fs_table(
    path, 10L,
    c("StructName", "NumVert", "SurfArea", "GrayVol",
      "ThickAvg", "ThickStd", "MeanCurv", "GausCurv",
      "FoldInd", "CurvInd")
  )
  numeric_cols <- c("NumVert", "SurfArea", "GrayVol", "ThickAvg")
  if (any(!vapply(x[numeric_cols], is.numeric, logical(1)))) {
    stop("Non-numeric cortical measurements: ", path)
  }
  x
}

read_aseg <- function(path) {
  x <- read_fs_table(
    path, 10L,
    c("Index", "SegId", "NVoxels", "Volume_mm3", "StructName",
      "normMean", "normStdDev", "normMin", "normMax", "normRange")
  )
  if (!is.numeric(x$Volume_mm3)) stop("Non-numeric aseg volume: ", path)
  x
}

# 4. Cortical ROI aggregation -------------------------------
aggregate_cortical <- function(dat, subject, hemi, roi, parcels) {
  x <- dat[dat$StructName %in% parcels, , drop = FALSE]
  occurrences <- table(factor(x$StructName, levels = parcels))
  if (any(occurrences != 1L)) {
    stop("Missing or duplicate parcels for subject ", subject,
         ", ", hemi, ", ", roi, ": ",
         paste(names(occurrences), occurrences, sep = "=", collapse = ", "))
  }
  needed <- c("NumVert", "SurfArea", "GrayVol", "ThickAvg")
  if (any(!is.finite(as.matrix(x[needed]))) ||
      any(x$NumVert <= 0) || any(x$SurfArea <= 0) ||
      any(x$GrayVol <= 0) || any(x$ThickAvg <= 0)) {
    stop("Invalid cortical measurements: ", subject, " / ", hemi, " / ", roi)
  }
  data.frame(
    Subject = subject, ROI = roi, Hemisphere = hemi,
    NumVert = sum(x$NumVert), SurfArea = sum(x$SurfArea),
    Thickness_NumVert = weighted.mean(x$ThickAvg, x$NumVert),
    Thickness_Area = weighted.mean(x$ThickAvg, x$SurfArea),
    N_parcels = nrow(x), stringsAsFactors = FALSE
  )
}

# 5. Hippocampal volumes -----------------------------------
extract_hippocampus <- function(dat, subject) {
  required <- c("Left-Hippocampus", "Right-Hippocampus")
  x <- dat[dat$StructName %in% required, , drop = FALSE]
  if (nrow(x) != 2L || !setequal(x$StructName, required) ||
      anyDuplicated(x$StructName) || any(!is.finite(x$Volume_mm3)) ||
      any(x$Volume_mm3 <= 0)) {
    stop("Missing/invalid hippocampus volumes for subject ", subject)
  }
  left <- x$Volume_mm3[x$StructName == "Left-Hippocampus"]
  right <- x$Volume_mm3[x$StructName == "Right-Hippocampus"]
  data.frame(
    Subject = subject,
    Hippocampus_LH_Vol = left,
    Hippocampus_RH_Vol = right,
    Hippocampus_Bilateral_Vol = left + right,
    stringsAsFactors = FALSE
  )
}

# 6. Process frozen pilot sample ----------------------------
roi_rows <- list()
parcel_rows <- list()
hippo_rows <- vector("list", length(subjects))

for (i in seq_along(subjects)) {
  subject <- subjects[i]
  cat(sprintf("Processing %d/%d: %s\n", i, length(subjects), subject))
  folder <- file.path(stats_root, subject)
  hemis <- list(
    LH = read_aparc(file.path(folder, "lh.aparc.stats")),
    RH = read_aparc(file.path(folder, "rh.aparc.stats"))
  )
  aseg <- read_aseg(file.path(folder, "aseg.stats"))

  for (hemi in names(hemis)) {
    dat <- hemis[[hemi]]
    parcel_data <- dat[dat$StructName %in% parcel_names,
                       c("StructName", "NumVert", "SurfArea", "GrayVol", "ThickAvg"),
                       drop = FALSE]
    parcel_rows[[length(parcel_rows) + 1L]] <- data.frame(
      Subject = subject, Hemisphere = hemi, parcel_data,
      row.names = NULL, stringsAsFactors = FALSE
    )
    for (roi in names(roi_map)) {
      roi_rows[[length(roi_rows) + 1L]] <- aggregate_cortical(
        dat, subject, hemi, roi, roi_map[[roi]]
      )
    }
  }
  hippo_rows[[i]] <- extract_hippocampus(aseg, subject)
}

roi_hemis <- do.call(rbind, roi_rows)
parcel_long <- do.call(rbind, parcel_rows)
hippocampus <- do.call(rbind, hippo_rows)

# 7. Bilateral thickness (weight across both hemispheres) ---
roi_bilateral <- do.call(rbind, lapply(
  split(roi_hemis, interaction(roi_hemis$Subject, roi_hemis$ROI,
                               drop = TRUE)),
  function(x) {
    if (nrow(x) != 2L || !setequal(x$Hemisphere, c("LH", "RH"))) {
      stop("Incomplete hemispheric pair: ", x$Subject[1], " / ", x$ROI[1])
    }
    data.frame(
      Subject = x$Subject[1], ROI = x$ROI[1], Hemisphere = "Bilateral",
      NumVert = sum(x$NumVert), SurfArea = sum(x$SurfArea),
      Thickness_NumVert = weighted.mean(x$Thickness_NumVert, x$NumVert),
      Thickness_Area = weighted.mean(x$Thickness_Area, x$SurfArea),
      N_parcels = sum(x$N_parcels), stringsAsFactors = FALSE
    )
  }
))
roi_long <- rbind(roi_hemis, roi_bilateral)
row.names(roi_long) <- NULL

# 8. Analysis-ready output (NO PREFRONTAL VOLUMES) ---------
brain_wide <- data.frame(Subject = subjects, stringsAsFactors = FALSE)
for (roi in names(roi_map)) {
  for (hemi in c("LH", "RH", "Bilateral")) {
    sub <- roi_long[roi_long$ROI == roi & roi_long$Hemisphere == hemi, ]
    sub <- sub[match(subjects, sub$Subject), , drop = FALSE]
    if (anyNA(sub$Subject)) stop("Missing region: ", roi, " / ", hemi)
    brain_wide[[paste(roi, hemi, "Thickness", sep = "_")]] <-
      sub$Thickness_NumVert
  }
}
hippocampus <- hippocampus[match(subjects, hippocampus$Subject), ]
if (anyNA(hippocampus$Subject)) stop("Missing hippocampal subject rows")
brain_wide <- cbind(brain_wide, hippocampus[, -1, drop = FALSE])

# 9. QC: expected rows, finite values, aggregation invariants
stopifnot(
  nrow(brain_wide) == 40L,
  nrow(parcel_long) == 40L * 2L * length(parcel_names),
  nrow(roi_hemis) == 40L * 2L * length(roi_map),
  nrow(roi_long) == 40L * 3L * length(roi_map),
  !anyDuplicated(brain_wide$Subject),
  identical(brain_wide$Subject, subjects),
  !anyNA(brain_wide),
  all(vapply(brain_wide[-1], function(x) all(is.finite(x) & x > 0), logical(1)))
)
for (roi in names(roi_map)) {
  for (subject in subjects) {
    rows <- roi_long[roi_long$Subject == subject & roi_long$ROI == roi, ]
    bilateral <- rows[rows$Hemisphere == "Bilateral", ]
    hemis <- rows[rows$Hemisphere %in% c("LH", "RH"), ]
    expected <- weighted.mean(hemis$Thickness_NumVert, hemis$NumVert)
    if (!isTRUE(all.equal(expected, bilateral$Thickness_NumVert,
                          tolerance = 1e-12))) {
      stop("Bilateral weighting QC failed: ", subject, " / ", roi)
    }
  }
}

# QC: difference between two weighting methods (sensitivity only)
weighting_qc <- roi_long[, c("Subject", "ROI", "Hemisphere",
                              "Thickness_NumVert", "Thickness_Area")]
weighting_qc$Difference_NumVert_minus_Area <-
  weighting_qc$Thickness_NumVert - weighting_qc$Thickness_Area

# 10. Export ------------------------------------------------
write.csv(brain_wide, file.path(results_dir, "pilot_brain_ROIs.csv"),
          row.names = FALSE)
write.csv(roi_long, file.path(results_dir, "pilot_ROI_long.csv"),
          row.names = FALSE)
write.csv(parcel_long, file.path(results_dir, "pilot_ROI_parcels_long.csv"),
          row.names = FALSE)
write.csv(weighting_qc, file.path(results_dir, "pilot_ROI_weighting_QC.csv"),
          row.names = FALSE)

cat("\n========================================\n")
cat("CONNECT-CAN ROI AGGREGATION COMPLETED\n")
cat("Subjects:", nrow(brain_wide), "\n")
cat("Primary MRI endpoints: DLPFC/VLPFC/OFC/ACC bilateral thickness;",
    "hippocampal bilateral volume\n")
cat("PFC volumes excluded from analysis-ready CSV.\n")
cat("Missing values:", sum(is.na(brain_wide)), "\n")
cat("Output:", file.path(results_dir, "pilot_brain_ROIs.csv"), "\n")
cat("========================================\n")
print(head(brain_wide[, c("Subject", "DLPFC_Bilateral_Thickness",
                           "VLPFC_Bilateral_Thickness",
                           "OFC_Bilateral_Thickness",
                           "ACC_Bilateral_Thickness",
                           "Hippocampus_Bilateral_Vol")]))
