#!/usr/bin/env bash
#SBATCH --job-name=CC_PFC_views
#SBATCH --account=agbiopsych
#SBATCH --partition=all_cpu.p
#SBATCH --qos=normal
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --output=slurm-%j.out

set -euo pipefail

module load FreeSurfer/8.1.0-1
module load Xvfb/21.1.8-GCCcore-13.1.0

SUBJECT=111716
BASE="${WORK}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
SUBJECTS_DIR="${BASE}/fs_subjects"
export SUBJECTS_DIR
LOCAL_SUBJECT="${SUBJECTS_DIR}/${SUBJECT}"
OUT="${BASE}/standard_views"
mkdir -p "${OUT}"

for hemi in lh rh; do
  for path in "${LOCAL_SUBJECT}/surf/${hemi}.inflated" "${LOCAL_SUBJECT}/label/${hemi}.CONNECT_CAN_PFC.annot"; do
    if [[ ! -s "${path}" ]]; then
      echo "ERROR: Missing file ${path}" >&2
      exit 2
    fi
  done
done

export LIBGL_ALWAYS_SOFTWARE=1
export QT_X11_NO_MITSHM=1
export XDG_RUNTIME_DIR="${SLURM_TMPDIR:-/tmp}/cc_xdg_${SLURM_JOB_ID}"
mkdir -p "${XDG_RUNTIME_DIR}"
chmod 700 "${XDG_RUNTIME_DIR}"

# Use a private socket directory and choose an unused virtual display.
XVFB_DIR="${SLURM_TMPDIR:-/tmp}/cc_xvfb_${SLURM_JOB_ID}"
mkdir -p "${XVFB_DIR}"
XVFB_PID=""
cleanup() {
  if [[ -n "${XVFB_PID}" ]]; then
    kill "${XVFB_PID}" 2>/dev/null || true
    wait "${XVFB_PID}" 2>/dev/null || true
  fi
}
trap cleanup EXIT

for display_num in $(seq 100 129); do
  if [[ ! -e "/tmp/.X${display_num}-lock" ]]; then
    export DISPLAY=":${display_num}"
    Xvfb "${DISPLAY}" -screen 0 1600x1200x24 -nolisten tcp \
      > "${OUT}/Xvfb_${SLURM_JOB_ID}.log" 2>&1 &
    XVFB_PID=$!
    sleep 2
    if kill -0 "${XVFB_PID}" 2>/dev/null; then
      break
    fi
    wait "${XVFB_PID}" 2>/dev/null || true
    XVFB_PID=""
  fi
done
if [[ -z "${XVFB_PID}" ]]; then
  echo "ERROR: Xvfb could not start" >&2
  exit 3
fi

echo "Job ${SLURM_JOB_ID} on $(hostname), DISPLAY=${DISPLAY}"
for hemi in lh rh; do
  CMD="${OUT}/${hemi}_standard_views.cmd"
  cat > "${CMD}" <<EOC
--surface ${LOCAL_SUBJECT}/surf/${hemi}.inflated:annot=${LOCAL_SUBJECT}/label/${hemi}.CONNECT_CAN_PFC.annot
--layout 1 --viewport 3d --viewsize 1400 1100 --zoom 1.3 --view lateral --screenshot ${OUT}/${SUBJECT}_${hemi}_lateral.png 1 autotrim
--layout 1 --viewport 3d --viewsize 1400 1100 --zoom 1.3 --view medial --screenshot ${OUT}/${SUBJECT}_${hemi}_medial.png 1 autotrim
--quit
EOC
  echo "Rendering ${hemi} using explicit Freeview camera views"
  freeview --command "${CMD}"
  for view in lateral medial; do
    FILE="${OUT}/${SUBJECT}_${hemi}_${view}.png"
    if [[ ! -s "${FILE}" ]]; then
      echo "ERROR: Missing/empty output ${FILE}" >&2
      exit 4
    fi
    ls -lh "${FILE}"
  done
done

echo "DONE: ${OUT}"
