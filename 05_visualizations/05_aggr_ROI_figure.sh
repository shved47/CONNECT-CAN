#!/usr/bin/env bash
set -euo pipefail

# CONNECT-CAN, one-subject PFC cluster visualization
# Uses FreeSurfer tools 
# We take parameters of one of the selected subjects/
# Outputs: custom lh/rh .annot files + optional Freeview PNGs
# Does not write to the original HCP directory

SUBJECT="${1:-111716}"
HCP_ROOT="/fs/s6k/project/hcpya25/structural_extended"
SRC="${HCP_ROOT}/${SUBJECT}/T1w/${SUBJECT}"
OUT="${WORK:?WORK variable is not set}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
LOCAL_SUBJECT="${OUT}/fs_subjects/${SUBJECT}"
FS_ROOT="${OUT}/fs_subjects"
LABELS="${OUT}/parcel_labels"
MERGED="${OUT}/merged_labels"
CTAB="${OUT}/CONNECT_CAN_PFC.ctab"

for tool in mri_annotation2label mri_mergelabels mris_label2annot freeview; do
  command -v "$tool" >/dev/null || { echo "Missing $tool: load FreeSurfer module first" >&2; exit 1; }
done
for hemi in lh rh; do
  for path in "$SRC/label/${hemi}.aparc.annot" "$SRC/surf/${hemi}.white" "$SRC/surf/${hemi}.inflated"; do
    [[ -r "$path" ]] || { echo "Missing HCP file: $path" >&2; exit 1; }
  done
done
mkdir -p "$LABELS" "$MERGED" "${LOCAL_SUBJECT}/label" "${LOCAL_SUBJECT}/surf"
# Link surface files only, leaving original HCP output untouched.
for hemi in lh rh; do
  for suffix in white inflated pial orig sulc; do
    [[ -f "$SRC/surf/${hemi}.${suffix}" ]] && \
      ln -sfn "$SRC/surf/${hemi}.${suffix}" "${LOCAL_SUBJECT}/surf/${hemi}.${suffix}"
  done
  ln -sfn "$SRC/label/${hemi}.aparc.annot" "${LOCAL_SUBJECT}/label/${hemi}.aparc.annot"
done

# FreeSurfer color lookup table format: index name R G B A
# 0 is the background, remaining entries are our four final clusters.
cat > "$CTAB" <<'CTABEOF'
0 unknown 190 190 190 0
1 DLPFC 48 112 188 0
2 VLPFC 24 154 126 0
3 OFC 226 150 44 0
4 ACC 157 93 171 0
CTABEOF

create_cluster() {
  local hemi="$1" cluster="$2"; shift 2
  local args=() parcel path
  for parcel in "$@"; do
    path="${LABELS}/${hemi}.${parcel}.label"
    [[ -s "$path" ]] || { echo "Missing parcel: $path" >&2; exit 1; }
    args+=( -i "$path" )
  done
  mri_mergelabels "${args[@]}" -o "${MERGED}/${hemi}.${cluster}.label"
}

for hemi in lh rh; do
  echo "Extracting atlas parcels: $hemi"
  mri_annotation2label --subject "$SUBJECT" --hemi "$hemi" \
    --sd "$FS_ROOT" --outdir "$LABELS"

  create_cluster "$hemi" DLPFC rostralmiddlefrontal caudalmiddlefrontal
  create_cluster "$hemi" VLPFC parsopercularis parstriangularis parsorbitalis
  create_cluster "$hemi" OFC lateralorbitofrontal medialorbitofrontal
  create_cluster "$hemi" ACC rostralanteriorcingulate caudalanteriorcingulate

  echo "Building custom annotation: $hemi"
  mris_label2annot --s "$SUBJECT" --h "$hemi" --sd "$FS_ROOT" \
    --ctab "$CTAB" --a CONNECT_CAN_PFC \
    --l "${MERGED}/${hemi}.DLPFC.label" \
    --l "${MERGED}/${hemi}.VLPFC.label" \
    --l "${MERGED}/${hemi}.OFC.label" \
    --l "${MERGED}/${hemi}.ACC.label"
done

cat > "${OUT}/legend.txt" <<'LEGEND'
CONNECT-CAN Desikan-Killiany ROI clusters
DLPFC (blue): rostralmiddlefrontal, caudalmiddlefrontal
VLPFC (green): parsopercularis, parstriangularis, parsorbitalis
OFC   (orange): lateralorbitofrontal, medialorbitofrontal
ACC   (purple): rostralanteriorcingulate, caudalanteriorcingulate
Grey: other cortex, outside selected clusters
LEGEND

printf '\nCustom annotations created in: %s\n' "${LOCAL_SUBJECT}/label"
printf 'Output directory: %s\n' "$OUT"

# Freeview requires an X11 display (MobaXterm X-server or remote desktop).
# On clusters where GUI is restricted, run this visualization in an approved graphical session.
if [[ -z "${DISPLAY:-}" ]]; then
  echo "No DISPLAY found: PNG rendering skipped. Custom .annot files are ready."
  echo "Enable MobaXterm X11 forwarding, then rerun, or open manually with:"
  echo "  freeview -f '${LOCAL_SUBJECT}/surf/lh.inflated:annot=${LOCAL_SUBJECT}/label/lh.CONNECT_CAN_PFC.annot'"
  exit 0
fi

for hemi in lh rh; do
  echo "Rendering ${hemi} lateral screenshot..."
  # -ss makes Freeview save and exit. Other camera views can be set interactively.
  freeview -f "${LOCAL_SUBJECT}/surf/${hemi}.inflated:annot=${LOCAL_SUBJECT}/label/${hemi}.CONNECT_CAN_PFC.annot" \
    -viewport 3d -ss "${OUT}/${SUBJECT}_${hemi}_PFC_clusters.png"
done

cat <<MSG
PNG rendering attempted. Inspect both images in:
$OUT
To obtain an exact medial view, open the annotation in Freeview, rotate the surface,
and use File > Save Screenshot. Camera defaults vary across Freeview versions.
MSG
