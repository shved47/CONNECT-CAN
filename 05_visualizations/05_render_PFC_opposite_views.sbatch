#!/usr/bin/env bash
#SBATCH --job-name=CC_PFC_camera
#SBATCH --account=agbiopsych
#SBATCH --partition=all_cpu.p
#SBATCH --qos=normal
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=slurm-%j.out

set -euo pipefail

# CONNECT-CAN | subject-specific cortical ROI visualization
# Camera experiment: default view vs 180-degree azimuth rotation.
# We intentionally avoid calling views lateral/medial until visually verified.
SUBJECT="${SUBJECT_ID:-111716}"
BASE="${WORK:?WORK is not defined}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
FS_DIR="${BASE}/fs_subjects/${SUBJECT}"
OUT="${BASE}/camera_test"
mkdir -p "$OUT"

module load FreeSurfer/8.1.0-1
if ! command -v Xvfb >/dev/null 2>&1; then
  module load Xvfb/21.1.8-GCCcore-13.1.0
fi
command -v Xvfb >/dev/null 2>&1 || { echo "ERROR: Xvfb unavailable" >&2; exit 2; }
command -v freeview >/dev/null 2>&1 || { echo "ERROR: Freeview unavailable" >&2; exit 2; }

export SUBJECTS_DIR="${BASE}/fs_subjects"
export LIBGL_ALWAYS_SOFTWARE=1
export QT_X11_NO_MITSHM=1
export XDG_RUNTIME_DIR="${TMPDIR:-/tmp}/cc_qt_${USER}_${SLURM_JOB_ID:-manual}"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# Choose an unused display number on the allocated compute node.
DISP_NUM=""
for d in $(seq 90 200); do
  if [[ ! -e "/tmp/.X${d}-lock" ]]; then DISP_NUM="$d"; break; fi
done
[[ -n "$DISP_NUM" ]] || { echo "ERROR: No virtual display available" >&2; exit 3; }
export DISPLAY=":${DISP_NUM}"
Xvfb "$DISPLAY" -screen 0 1600x1200x24 +extension GLX +render -noreset >"$OUT/Xvfb_${SLURM_JOB_ID:-manual}.log" 2>&1 &
XVFB_PID=$!
cleanup() {
  kill "$XVFB_PID" 2>/dev/null || true
  wait "$XVFB_PID" 2>/dev/null || true
  rm -rf "$XDG_RUNTIME_DIR"
}
trap cleanup EXIT
sleep 3
kill -0 "$XVFB_PID" 2>/dev/null || { echo "ERROR: Xvfb exited" >&2; exit 4; }

echo "Job: ${SLURM_JOB_ID:-manual} | Host: $(hostname) | Display: $DISPLAY"
for hemi in lh rh; do
  surface="$FS_DIR/surf/${hemi}.inflated"
  annotation="$FS_DIR/label/${hemi}.CONNECT_CAN_PFC.annot"
  [[ -s "$surface" && -s "$annotation" ]] || { echo "ERROR: Missing surface or annotation for $hemi" >&2; exit 5; }
  command_file="$OUT/${hemi}_camera_commands.txt"
  # The -cam command rotates from the initial camera orientation.
  # Screenshots taken from the same Freeview session so rotation is cumulative.
  cat > "$command_file" <<COMMANDS
-viewport 3d
-hide-3d-frames
-zoom 1.5
-ss ${OUT}/${SUBJECT}_${hemi}_view_A.png
-cam azimuth 180
-ss ${OUT}/${SUBJECT}_${hemi}_view_B.png
-quit
COMMANDS
  echo "Rendering $hemi (default and opposite camera views)"
  timeout 120s freeview \
    -f "${surface}:annot=${annotation}" \
    -layout 1 -viewport 3d -viewsize 1400 1100 \
    -cmd "$command_file"
  for view in A B; do
    png="$OUT/${SUBJECT}_${hemi}_view_${view}.png"
    [[ -s "$png" ]] || { echo "ERROR: Missing $png" >&2; exit 6; }
    ls -lh "$png"
  done
done

if command -v montage >/dev/null 2>&1; then
  montage "$OUT/${SUBJECT}_lh_view_A.png" "$OUT/${SUBJECT}_lh_view_B.png" \
          "$OUT/${SUBJECT}_rh_view_A.png" "$OUT/${SUBJECT}_rh_view_B.png" \
          -tile 2x2 -geometry +12+12 -background white \
          "$OUT/${SUBJECT}_camera_comparison.png" || true
fi

echo "DONE: Camera comparison images saved in $OUT"
