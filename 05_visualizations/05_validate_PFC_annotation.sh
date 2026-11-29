#!/usr/bin/env bash
set -euo pipefail

# CONNECT-CAN | Verify that custom FreeSurfer .annot labels match merged ROI labels.
# Usage: bash 05_validate_PFC_annotation.sh [subject_id]

SUBJECT="${1:-111716}"
BASE="${WORK:?WORK is not set}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
FS_ROOT="${BASE}/fs_subjects"
MERGED="${BASE}/merged_labels"
QC="${BASE}/annotation_QC"
mkdir -p "$QC"

if ! command -v mri_annotation2label >/dev/null 2>&1; then
  module load FreeSurfer/8.1.0-1
fi

printf 'Subject: %s\n' "$SUBJECT"
printf 'Checking original merged ROI labels against round-trip annotation labels\n\n'

errors=0
for hemi in lh rh; do
  out="${QC}/${hemi}_decoded"
  mkdir -p "$out"
  echo "Decoding ${hemi}.CONNECT_CAN_PFC.annot"
  mri_annotation2label \
    --subject "$SUBJECT" \
    --hemi "$hemi" \
    --annotation CONNECT_CAN_PFC \
    --sd "$FS_ROOT" \
    --outdir "$out" >"${QC}/${hemi}_decode.log" 2>&1

  for region in DLPFC VLPFC OFC ACC; do
    src="${MERGED}/${hemi}.${region}.label"
    dst="${out}/${hemi}.${region}.label"
    if [[ ! -s "$src" || ! -s "$dst" ]]; then
      echo "FAIL ${hemi} ${region}: missing label file"
      errors=$((errors + 1))
      continue
    fi
    awk 'NR > 2 { print $1 }' "$src" | LC_ALL=C sort -n -u >"${QC}/${hemi}_${region}_input_vertices.txt"
    awk 'NR > 2 { print $1 }' "$dst" | LC_ALL=C sort -n -u >"${QC}/${hemi}_${region}_output_vertices.txt"
    nsrc=$(wc -l <"${QC}/${hemi}_${region}_input_vertices.txt")
    ndst=$(wc -l <"${QC}/${hemi}_${region}_output_vertices.txt")
    if cmp -s "${QC}/${hemi}_${region}_input_vertices.txt" "${QC}/${hemi}_${region}_output_vertices.txt"; then
      echo "PASS ${hemi} ${region}: input=${nsrc}, decoded=${ndst}, vertices identical"
    else
      echo "FAIL ${hemi} ${region}: input=${nsrc}, decoded=${ndst}, vertices differ"
      echo "     input_only=$(comm -23 "${QC}/${hemi}_${region}_input_vertices.txt" "${QC}/${hemi}_${region}_output_vertices.txt" | wc -l)"
      echo "     output_only=$(comm -13 "${QC}/${hemi}_${region}_input_vertices.txt" "${QC}/${hemi}_${region}_output_vertices.txt" | wc -l)"
      errors=$((errors + 1))
    fi
  done
  echo
done

if [[ "$errors" -gt 0 ]]; then
  echo "QC FAILED: ${errors} ROI label comparison(s) differ. Do not use figure until fixed."
  exit 1
fi

echo 'QC PASSED: all eight annotation label sets match the merged input vertex sets.'
