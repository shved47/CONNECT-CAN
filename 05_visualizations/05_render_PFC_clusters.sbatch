#!/usr/bin/env bash
#SBATCH --job-name=CC_PFC_fig
#SBATCH --account=agbiopsych
#SBATCH --partition=all_cpu.p
#SBATCH --qos=normal
#SBATCH --time=00:15:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=slurm-%j.out

set -euo pipefail

# CONNECT-CAN | Freeview screenshot test via SLURM + virtual X server
# Generated labels already exist. Does NOT rerun FreeSurfer processing.
# Usage: sbatch 05_render_PFC_clusters.sbatch

SUBJECT="111716"
: "${WORK:?WORK environment variable must be set}"
BASE="${WORK}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
LOCAL_SUBJECT="${BASE}/fs_subjects/${SUBJECT}"
OUT="${BASE}/screenshots_slurm"
mkdir -p "${OUT}"

echo "Job: ${SLURM_JOB_ID:-unknown} | host: $(hostname) | date: $(date -Is)"
echo "Subject: ${SUBJECT}"

module load FreeSurfer/8.1.0-1

# A virtual display is required, not the user's SSH-forwarded DISPLAY.
unset DISPLAY || true
export LIBGL_ALWAYS_SOFTWARE=1
export QT_X11_NO_MITSHM=1
export MESA_GL_VERSION_OVERRIDE=2.1

# Find a virtual X server frontend. Neither implies OpenGL is available.
if command -v fsxvfb >/dev/null 2>&1; then
  RUNNER=(fsxvfb)
elif command -v xvfb-run >/dev/null 2>&1; then
  RUNNER=(xvfb-run -a -s '-screen 0 1600x1200x24 +extension GLX +render')
else
  module load Xvfb/21.1.8-GCCcore-13.1.0 2>/dev/null || true
  if command -v fsxvfb >/dev/null 2>&1; then
    RUNNER=(fsxvfb)
  elif command -v xvfb-run >/dev/null 2>&1; then
    RUNNER=(xvfb-run -a -s '-screen 0 1600x1200x24 +extension GLX +render')
  else
    echo 'ERROR: Neither fsxvfb nor xvfb-run found. Ask HPC support for virtual display/GLX.' >&2
    exit 2
  fi
fi
printf 'Runner: %s\n' "${RUNNER[*]}"

for hemi in lh rh; do
  surface="${LOCAL_SUBJECT}/surf/${hemi}.inflated"
  annotation="${LOCAL_SUBJECT}/label/${hemi}.CONNECT_CAN_PFC.annot"
  for file in "$surface" "$annotation"; do
    if [[ ! -r "$file" ]]; then
      echo "ERROR: Missing file: $file" >&2
      exit 3
    fi
  done

  png="${OUT}/${SUBJECT}_${hemi}_PFC_clusters.png"
  echo "Rendering ${hemi} -> ${png}"
  # -ss makes Freeview save the screenshot and exit.
  # timeout prevents a stuck GUI job from consuming resources indefinitely.
  if ! timeout 120s "${RUNNER[@]}" freeview \
      -f "${surface}:annot=${annotation}" \
      -viewport 3d -layout 1 -ss "${png}"; then
    echo "ERROR: Freeview could not render ${hemi}. Check GLX/OpenGL messages above." >&2
    exit 4
  fi

  if [[ ! -s "${png}" ]]; then
    echo "ERROR: Screenshot missing or empty: ${png}" >&2
    exit 5
  fi
  ls -lh "${png}"
done

echo "DONE: screenshots in ${OUT}"
echo "Review the images visually before using them in a presentation."
