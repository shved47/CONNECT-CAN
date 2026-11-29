#!/usr/bin/env bash
#SBATCH --job-name=CC_PFC_4views
#SBATCH --account=agbiopsych
#SBATCH --partition=all_cpu.p
#SBATCH --qos=normal
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=slurm-%j.out

set -euo pipefail

# CONNECT-CAN: four cortical ROI views from an existing FreeSurfer annotation.
# No structural processing or parcel aggregation is repeated.
SUBJECT="${SUBJECT_ID:-111716}"
BASE="${WORK:?WORK is not defined}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
FS_DIR="${BASE}/fs_subjects/${SUBJECT}"
OUT="${BASE}/four_views"
mkdir -p "$OUT"

module load FreeSurfer/8.1.0-1
if ! command -v Xvfb >/dev/null 2>&1; then
  module load Xvfb/21.1.8-GCCcore-13.1.0
fi
command -v Xvfb >/dev/null 2>&1 || { echo "ERROR: Xvfb not found" >&2; exit 2; }
command -v freeview >/dev/null 2>&1 || { echo "ERROR: Freeview not found" >&2; exit 2; }

# Protect Qt runtime files from an inaccessible /run/user directory.
export XDG_RUNTIME_DIR="${TMPDIR:-/tmp}/cc_qt_${USER}_${SLURM_JOB_ID:-manual}"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
export LIBGL_ALWAYS_SOFTWARE=1
export QT_X11_NO_MITSHM=1
unset DISPLAY || true

# Display number derived from job ID to reduce collisions on shared nodes.
DISPLAY_NUM=$(( 100 + ${SLURM_JOB_ID:-12345} % 20000 ))
export DISPLAY=":${DISPLAY_NUM}"
Xvfb "$DISPLAY" -screen 0 1600x1200x24 +extension GLX +render -noreset >"$OUT/Xvfb_${SLURM_JOB_ID:-manual}.log" 2>&1 &
XVFB_PID=$!
cleanup() {
  kill "$XVFB_PID" 2>/dev/null || true
  wait "$XVFB_PID" 2>/dev/null || true
  rm -rf "$XDG_RUNTIME_DIR"
}
trap cleanup EXIT
sleep 3
kill -0 "$XVFB_PID" 2>/dev/null || { echo "ERROR: Xvfb exited" >&2; exit 3; }

echo "Job ${SLURM_JOB_ID:-manual} running on $(hostname)"
echo "Subject: $SUBJECT | Display: $DISPLAY"
echo "Output: $OUT"

for hemi in lh rh; do
  surface="$FS_DIR/surf/${hemi}.inflated"
  annot="$FS_DIR/label/${hemi}.CONNECT_CAN_PFC.annot"
  [[ -s "$surface" && -s "$annot" ]] || { echo "ERROR: Missing surface or annotation for $hemi" >&2; exit 4; }

  for view in lateral medial; do
    png="$OUT/${SUBJECT}_${hemi}_${view}.png"
    echo "Rendering ${hemi} ${view} -> ${png}"
    # --view supplies named anatomical orientations; --zoom enlarges the cortex.
    # --ss writes a snapshot and quits Freeview after rendering.
    timeout 120s freeview \
      -f "${surface}:annot=${annot}" \
      -layout 1 -viewport 3d \
      -viewsize 1400 1100 \
      -view "$view" \
      -zoom 1.6 \
      -ss "$png"
    [[ -s "$png" ]] || { echo "ERROR: Empty or missing screenshot: $png" >&2; exit 5; }
    ls -lh "$png"
  done
done

# Optional contact sheet, only when ImageMagick is available.
if command -v magick >/dev/null 2>&1; then
  magick montage \
    "$OUT/${SUBJECT}_lh_lateral.png" "$OUT/${SUBJECT}_lh_medial.png" \
    "$OUT/${SUBJECT}_rh_lateral.png" "$OUT/${SUBJECT}_rh_medial.png" \
    -tile 2x2 -geometry +12+12 -background white \
    "$OUT/${SUBJECT}_PFC_4view_montage.png"
  echo "Montage: $OUT/${SUBJECT}_PFC_4view_montage.png"
elif command -v montage >/dev/null 2>&1; then
  montage \
    "$OUT/${SUBJECT}_lh_lateral.png" "$OUT/${SUBJECT}_lh_medial.png" \
    "$OUT/${SUBJECT}_rh_lateral.png" "$OUT/${SUBJECT}_rh_medial.png" \
    -tile 2x2 -geometry +12+12 -background white \
    "$OUT/${SUBJECT}_PFC_4view_montage.png"
  echo "Montage: $OUT/${SUBJECT}_PFC_4view_montage.png"
else
  echo "NOTE: ImageMagick unavailable; four standalone PNG files are complete."
fi

echo "DONE: Four views saved in $OUT"
