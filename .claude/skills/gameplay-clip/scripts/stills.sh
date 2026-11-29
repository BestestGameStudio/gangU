#!/bin/bash
# stills.sh VIDEO OUTPREFIX T1 [T2 ...]  -- full-res PNG at each timestamp (scaled to 1280 wide)
set -e; V=$1; PRE=$2; shift 2
for t in "$@"; do ffmpeg -v error -y -ss "$t" -i "$V" -frames:v 1 -vf scale=1280:-2 "${PRE}_${t}.png"; echo "${PRE}_${t}.png"; done
