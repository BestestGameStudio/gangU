#!/usr/bin/env python3
"""Print video timestamps of key moments from the play driver's timeline.jsonl.
usage: moments.py [timeline.jsonl]   (default: $GANGU_PLAY_DIR/timeline.jsonl)"""
import json, os, sys
path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.environ.get("GANGU_PLAY_DIR", "/tmp/gangu-play"), "timeline.jsonl")
rows = [json.loads(l) for l in open(path) if l.strip()]
prev = None
fight_start = None
for r in rows:
    t = r["video_s"]; st = r.get("arena_state"); boss = r.get("boss_hp"); hp = r.get("hp")
    pst = prev.get("arena_state") if prev else None
    if st is not None and pst is None:
        fight_start = t; print(f"{t:8.2f}s  boss fight starts (boss {boss})")
    if st == "5" and pst != "5":
        print(f"{t:8.2f}s  phase 2 starts (boss {boss}, player hp {hp})")
    if boss == 0 and (prev or {}).get("boss_hp") not in (0,):
        print(f"{t:8.2f}s  BOSS KILLED (player hp {hp}); fight lasted {t - (fight_start or t):.1f}s")
    if hp == 0 and (prev or {}).get("hp") not in (0, None):
        print(f"{t:8.2f}s  player died (boss {boss})")
    if st is None and pst is not None and boss != 0:
        print(f"{t:8.2f}s  left/reset the fight")
    prev = r
print(f"{rows[-1]['video_s']:8.2f}s  end of timeline ({len(rows)} steps)")
