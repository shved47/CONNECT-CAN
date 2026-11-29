#!/usr/bin/env bash
set -euo pipefail

# CONNECT-CAN | Four-panel PFC ROI figure
# Assemble native Freeview PNGs. No FreeSurfer reprocessing required.
# Usage: bash 06_assemble_PFC_Figure.sh [INPUT_DIR] [OUTPUT_DIR]

SUBJECT=111716
ROOT="${WORK:-/dss/work/${USER}}/CONNECT_CAN_pilot/results/roi_figures/${SUBJECT}"
INPUT_DIR="${1:-${ROOT}/standard_views}"
OUTPUT_DIR="${2:-${ROOT}/final_figure}"
mkdir -p "$OUTPUT_DIR"

if ! command -v magick >/dev/null 2>&1 && ! command -v convert >/dev/null 2>&1; then
  if type module >/dev/null 2>&1; then
    module load ImageMagick 2>/dev/null || true
  fi
fi
if command -v magick >/dev/null 2>&1; then
  IM=(magick)
elif command -v convert >/dev/null 2>&1; then
  IM=(convert)
else
  echo "ERROR: ImageMagick not found. Run: module avail ImageMagick" >&2
  exit 2
fi

for name in lh_lateral lh_medial rh_lateral rh_medial; do
  test -s "$INPUT_DIR/${SUBJECT}_${name}.png" || {
    echo "ERROR: Missing file $INPUT_DIR/${SUBJECT}_${name}.png" >&2
    exit 3
  }
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/cc_figure.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

for name in lh_lateral lh_medial rh_lateral rh_medial; do
  "${IM[@]}" "$INPUT_DIR/${SUBJECT}_${name}.png" \
     -resize '1140x550' -background black -gravity center \
     -extent '1140x550' "$TMP/${name}.png"
done

OUT="$OUTPUT_DIR/CONNECT_CAN_PFC_ROIs_subject_${SUBJECT}_Figure1.png"
"${IM[@]}" -size 2520x1790 xc:white \
  -font DejaVu-Sans-Bold -fill '#1D2939' -pointsize 58 \
  -gravity northwest -annotate +90+49 'CONNECT-CAN | Prefrontal cortical ROIs' \
  -font DejaVu-Sans -fill '#475467' -pointsize 28 \
  -annotate +90+123 'FreeSurfer Desikan-Killiany atlas | Subject 111716 | Inflated surface' \
  "$TMP/lh_lateral.png" -geometry +90+200 -composite \
  "$TMP/lh_medial.png"  -geometry +1290+200 -composite \
  "$TMP/rh_lateral.png" -geometry +90+875 -composite \
  "$TMP/rh_medial.png"  -geometry +1290+875 -composite \
  -fill '#1D2939' -font DejaVu-Sans-Bold -pointsize 32 \
  -annotate +92+765 'A. Left hemisphere - lateral' \
  -annotate +1292+765 'B. Left hemisphere - medial' \
  -annotate +92+1440 'C. Right hemisphere - lateral' \
  -annotate +1292+1440 'D. Right hemisphere - medial' \
  -fill '#475467' -font DejaVu-Sans -pointsize 29 \
  -annotate +93+1550 'Cortical thickness ROIs (bilateral):' \
  -fill '#3070BC' -draw 'roundrectangle 700,1548 752,1600 9,9' \
  -fill '#189A7E' -draw 'roundrectangle 1150,1548 1202,1600 9,9' \
  -fill '#E2962C' -draw 'roundrectangle 1600,1548 1652,1600 9,9' \
  -fill '#9D5DAB' -draw 'roundrectangle 2020,1548 2072,1600 9,9' \
  -fill '#1D2939' -font DejaVu-Sans-Bold -pointsize 32 \
  -annotate +769+1552 'DLPFC' -annotate +1219+1552 'VLPFC' \
  -annotate +1669+1552 'OFC' -annotate +2089+1552 'ACC' \
  -fill '#667085' -font DejaVu-Sans -pointsize 25 \
  -annotate +93+1680 'Representative participant; composite regions defined using Desikan-Killiany parcels.' \
  "$OUT"

printf 'Figure created: %s\n' "$OUT"
if command -v identify >/dev/null 2>&1; then
  identify "$OUT"
fi
