#!/usr/bin/env bash

# CONNECT-CAN
# Step 02: Locate HCP-YA FreeSurfer preprocessed files

HCP_DIR="/fs/s6k/project/hcpya25/structural_extended

echo "Check dir:"
ls -lah "HCP_DIR" | head -30

echo "Searching for first lh.aparc.stats:"
find "$HCP_DIR" -type f -name "lh.aparc.stats" -print -quit
