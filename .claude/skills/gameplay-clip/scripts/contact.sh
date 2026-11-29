#!/bin/bash
# contact.sh VIDEO START DURATION STEP OUT.png  -- tile of frames every STEP seconds (input-seeks, low memory)
set -e; V=$1; S=$2; D=$3; STEP=${4:-2}; OUT=${5:-contact.png}
ffmpeg -v error -y -ss "$S" -t "$D" -i "$V" -vf "fps=1/$STEP,scale=384:-1,tile=5x4" -frames:v 1 "$OUT"; echo "$OUT"
