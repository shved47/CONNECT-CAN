#!/usr/bin/env Rscript
# CONNECT-CAN | Diagnose FreeSurfer annotation codes versus original ROI vertices.
# Usage: Rscript --vanilla 05_diagnose_PFC_annotation.R [subject_id]

args <- commandArgs(trailingOnly = TRUE)
subject <- if (length(args) > 0) args[[1]] else "111716"
work <- Sys.getenv("WORK")
if (!nzchar(work)) stop("WORK environment variable is not set")
base <- file.path(work, "CONNECT_CAN_pilot", "results", "roi_figures", subject)
roi_names <- c("DLPFC", "VLPFC", "OFC", "ACC")
colors <- list(unknown=c(190,190,190), DLPFC=c(48,112,188),
               VLPFC=c(24,154,126), OFC=c(226,150,44), ACC=c(157,93,171))
color_code <- function(rgb) rgb[1] + 256 * rgb[2] + 65536 * rgb[3]
expected <- vapply(colors, color_code, numeric(1))

for (hemi in c("lh", "rh")) {
  annot <- file.path(base, "fs_subjects", subject, "label",
                     paste0(hemi, ".CONNECT_CAN_PFC.annot"))
  if (!file.exists(annot)) stop("Missing annotation: ", annot)
  con <- file(annot, open="rb")
  n <- readBin(con, what=integer(), n=1, size=4, endian="big")
  if (length(n) != 1L || n < 1L || n > 2000000L) stop("Invalid vertex count: ", annot)
  entries <- readBin(con, what=integer(), n=2L*n, size=4, endian="big")
  close(con)
  if (length(entries) != 2L*n) stop("Truncated annotation: ", annot)
  vertices <- entries[seq.int(1L, 2L*n, by=2L)]
  codes <- entries[seq.int(2L, 2L*n, by=2L)]
  if (anyDuplicated(vertices) || any(vertices < 0L) || any(vertices >= n))
    stop("Annotation vertex IDs are invalid or duplicated: ", annot)
  code_by_vertex <- integer(n)
  code_by_vertex[vertices+1L] <- codes

  cat("\n=== ", hemi, " | ", n, " vertices ===\n", sep="")
  cat("Expected annotation RGB codes:\n")
  print(data.frame(ROI=names(expected), RGB_code=unname(expected),
                   Actual_count=vapply(expected,
                     function(x) sum(code_by_vertex == x), integer(1))),
        row.names=FALSE)
  cat("All codes present in annotation (including unexpected values):\n")
  print(sort(table(code_by_vertex), decreasing=TRUE))

  for (roi in roi_names) {
    label <- file.path(base, "merged_labels", paste0(hemi,".",roi,".label"))
    if (!file.exists(label)) stop("Missing original merged ROI: ", label)
    tab <- read.table(label, skip=2, header=FALSE)
    ids <- as.integer(tab[[1]])
    if (any(ids < 0L | ids >= n)) stop("Invalid label vertices: ", label)
    got <- sort(table(code_by_vertex[ids+1L]), decreasing=TRUE)
    cat("\nOriginal ", hemi, ".", roi, " (", length(ids),
        " vertices) maps to annotation code(s):\n", sep="")
    print(got)
  }
}
