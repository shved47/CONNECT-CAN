
#!/usr/bin/env bash
set -euo pipefail

# CONNECT-CAN | Step 02
# Check FreeSurfer statistics availability for pilot subjects

HCP_DIR="/fs/s6k/project/hcpya25/structural_extended"
PROJECT_DIR="${WORK:?WORK is not set}/CONNECT_CAN_pilot"

SUBJECT_LIST="$PROJECT_DIR/subject_ids/pilot_subjects.txt"
OUTPUT="$PROJECT_DIR/results/freesurfer_file_inventory.csv"

mkdir -p "$PROJECT_DIR/results"

if [[ ! -f "$SUBJECT_LIST" ]]; then
    echo "ERROR: Subject list not found: $SUBJECT_LIST"
    exit 1
fi

echo "Subject,lh_aparc,rh_aparc,aseg,complete" > "$OUTPUT"

while IFS= read -r subject || [[ -n "$subject" ]]; do
    subject="${subject//$'\r'/}"
    [[ -z "$subject" ]] && continue

    stats_dir="$HCP_DIR/$subject/T1w/$subject/stats"

    lh=0
    rh=0
    aseg=0

    [[ -f "$stats_dir/lh.aparc.stats" ]] && lh=1
    [[ -f "$stats_dir/rh.aparc.stats" ]] && rh=1
    [[ -f "$stats_dir/aseg.stats" ]] && aseg=1

    complete=0
    if [[ $lh -eq 1 && $rh -eq 1 && $aseg -eq 1 ]]; then
        complete=1
    fi

    echo "$subject,$lh,$rh,$aseg,$complete" >> "$OUTPUT"
done < "$SUBJECT_LIST"

echo "Inventory saved to: $OUTPUT"
echo
echo "Total subjects:"
tail -n +2 "$OUTPUT" | wc -l

echo "Complete FreeSurfer sets:"
awk -F, 'NR > 1 && $5 == 1 {n++} END {print n+0}' "$OUTPUT"

echo "Incomplete subjects:"
awk -F, 'NR > 1 && $5 != 1 {print $1}' "$OUTPUT"
