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

SUBJECT=111716
BASE="${WORK:?WORK is not defined}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
SUBJ="${BASE}/fs_subjects/${SUBJECT}"
OUT="${BASE}/screenshots_slurm"
mkdir -p "$OUT"

echo "Job ${SLURM_JOB_ID:-unknown} on $(hostname)"
module load FreeSurfer/8.1.0-1

echo "Freeview: $(command -v freeview || echo MISSING)"
echo "fsxvfb: $(command -v fsxvfb || echo MISSING)"
echo "Xvfb before module: $(command -v Xvfb || echo MISSING)"
echo "xvfb-run before module: $(command -v xvfb-run || echo MISSING)"

# Try site-provided Xvfb modules; don't assume any particular version exists.
if ! command -v Xvfb >/dev/null 2>&1; then
  module -t avail Xvfb 2>&1 | head -n 25 || true
  for mod in Xvfb Xvfb/21.1.8-GCCcore-13.1.0; do
    if module load "$mod" >/dev/null 2>&1 && command -v Xvfb >/dev/null 2>&1; then
      echo "Loaded virtual X server module: $mod"
      break
    fi
  done
fi

if ! command -v Xvfb >/dev/null 2>&1; then
  echo "ERROR: Xvfb executable absent on compute node. Freeview screenshot cannot run here." >&2
  echo "Ask HPC support for Xvfb with GLX / software OpenGL, or a supported graphical job." >&2
  exit 2
fi

echo "Xvfb: $(command -v Xvfb)"

# Make our own virtual-display session; bypass FreeSurfer's fsxvfb wrapper.
unset DISPLAY || true
export LIBGL_ALWAYS_SOFTWARE=1
export QT_X11_NO_MITSHM=1
DISPLAY_NO=""
for d in $(seq 90 110); do
  if [[ ! -e "/tmp/.X${d}-lock" ]]; then DISPLAY_NO=":${d}"; break; fi
done
if [[ -z "$DISPLAY_NO" ]]; then echo "ERROR: no unused virtual display found" >&2; exit 3; fi

Xvfb "$DISPLAY_NO" -screen 0 1600x1200x24 +extension GLX +render -noreset >"${OUT}/Xvfb_${SLURM_JOB_ID:-manual}.log" 2>&1 &
XVFB_PID=$!
cleanup() { kill "$XVFB_PID" 2>/dev/null || true; wait "$XVFB_PID" 2>/dev/null || true; }
trap cleanup EXIT
export DISPLAY="$DISPLAY_NO"
sleep 3
if ! kill -0 "$XVFB_PID" 2>/dev/null; then
  echo "ERROR: Xvfb exited. Inspect ${OUT}/Xvfb_${SLURM_JOB_ID:-manual}.log" >&2
  exit 4
fi

for hemi in lh rh; do
  surface="${SUBJ}/surf/${hemi}.inflated"
  annot="${SUBJ}/label/${hemi}.CONNECT_CAN_PFC.annot"
  [[ -s "$surface" && -s "$annot" ]] || { echo "Missing $surface or $annot" >&2; exit 5; }
  png="${OUT}/${SUBJECT}_${hemi}_PFC_clusters.png"
  echo "Rendering $hemi to $png with DISPLAY=$DISPLAY"
  if ! timeout 120s freeview -f "${surface}:annot=${annot}" -viewport 3d -layout 1 -ss "$png"; then
    echo "ERROR: Freeview rendering failed on $hemi (possibly no working GLX/OpenGL)." >&2
    exit 6
  fi
  [[ -s "$png" ]] || { echo "ERROR: PNG not created: $png" >&2; exit 7; }
  ls -lh "$png"
done

echo "DONE: PNG files in $OUT"
