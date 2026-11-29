
#!/usr/bin/env bash
set -euo pipefail

# CONNECT-CAN | Step 03
# Collect FreeSurfer .stats for 40 pilot subjects

HCP_DIR="/fs/s6k/project/hcpya25/structural_extended"
PROJECT_DIR="${WORK:?WORK is not set}/CONNECT_CAN_pilot"

SUBJECT_LIST="$PROJECT_DIR/subject_ids/pilot_subjects.txt"
OUTPUT_DIR="$PROJECT_DIR/freesurfer_stats"

mkdir -p "$OUTPUT_DIR"

while IFS= read -r subject || [[ -n "$subject" ]]; do
    subject="${subject//$'\r'/}"
    [[ -z "$subject" ]] && continue

    SOURCE="$HCP_DIR/$subject/T1w/$subject/stats"
    TARGET="$OUTPUT_DIR/$subject"

    for file in lh.aparc.stats rh.aparc.stats aseg.stats; do
        if [[ ! -r "$SOURCE/$file" ]]; then
            echo "ERROR: Missing or unreadable $SOURCE/$file" >&2
            exit 1
        fi
    done

    mkdir -p "$TARGET"

    cp "$SOURCE/lh.aparc.stats" "$TARGET/"
    cp "$SOURCE/rh.aparc.stats" "$TARGET/"
    cp "$SOURCE/aseg.stats" "$TARGET/"

    echo "Collected: $subject"
done < "$SUBJECT_LIST"

echo "Collection completed."
echo "LH files: $(find "$OUTPUT_DIR" -name 'lh.aparc.stats' | wc -l)"
echo "RH files: $(find "$OUTPUT_DIR" -name 'rh.aparc.stats' | wc -l)"
echo "ASEG files: $(find "$OUTPUT_DIR" -name 'aseg.stats' | wc -l)"
