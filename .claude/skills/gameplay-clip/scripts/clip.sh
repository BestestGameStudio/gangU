#!/bin/bash
# clip.sh VIDEO OUT.mp4 START-END [START-END ...]
# Encodes each segment separately (a single filter graph over a multi-GB AVI got OOM-killed), joins them,
# and re-encodes with more compression until the file is under MAX_MB (default 9.5, Discord's limit is 10).
set -e; V=$1; OUT=$2; shift 2; MAX_MB=${MAX_MB:-9.5}; W=${WIDTH:-960}
TMP=$(mktemp -d); i=0; : > $TMP/list.txt
for seg in "$@"; do
  s=${seg%-*}; e=${seg#*-}; d=$(python3 -c "print($e-$s)")
  ffmpeg -v error -y -ss "$s" -t "$d" -i "$V" -vf "scale=1280:-2:flags=neighbor,fps=30" -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p -an "$TMP/seg$i.mp4"
  echo "file '$TMP/seg$i.mp4'" >> $TMP/list.txt; i=$((i+1))
done
ffmpeg -v error -y -f concat -safe 0 -i $TMP/list.txt -c copy "$TMP/joined.mp4"
for crf in 26 28 30 32 34 36; do
  ffmpeg -v error -y -i "$TMP/joined.mp4" -vf "scale=$W:-2:flags=neighbor" -c:v libx264 -preset medium -crf $crf -pix_fmt yuv420p -movflags +faststart -an "$OUT"
  mb=$(python3 -c "import os;print(os.path.getsize('$OUT')/1e6)")
  if python3 -c "import sys;sys.exit(0 if $mb <= $MAX_MB else 1)"; then echo "$OUT ${mb} MB (crf $crf)"; rm -rf $TMP; exit 0; fi
done
echo "still over ${MAX_MB} MB at crf 36: cut a shorter segment or set WIDTH=640" >&2; rm -rf $TMP; exit 1
