#!/bin/bash
# speed.sh N LOW R: the speedrun fight (record 9.1s seal -> kill). Start JUST OUTSIDE the seal with all spells maxed
# and 10 Tide shots parked at the ring centre (approach.sh). speed.py decides each beat: Ctrl held for the whole
# fight, Q tapped every beat (= re-aim the whole swarm), phase-1 spot behind the host, move north near the end of
# phase 1 so the phase-2 spawn is on screen, phase-2 orbit R with per-move dodges. Same logging as boss.sh.
# Record settings:  NOEXIT=1 ENTER_S=0.08 FAN_STILL=1 FAN_R=340 CLEAVE_R=270 TRANS=240 ./speed.sh 80 1 220
#   ENTER_S  length of the step onto the seal (short = fight clock starts sooner)
#   TRANS    move to (576,TOP_Y) when (boss_hp-1800)/TRANS < distance/320 (TOP_Y default -1150)
#   FAN_STILL stand still while the Spear Fan is still aiming; FAN_R / CLEAVE_R dodge distances; SPOT phase-1 radius
#   NOEXIT   skip the walk out after the kill; P2T=<s> restart mid phase 2; PRESEND/P2VIS: tested, not helpful
# Each beat is ~10s of wall time: run it in the background and poll.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}; S="$(dirname "$0")"
N=${1:-40}; LOW=${2:-1}; R=${3:-350}
echo 1 > $P/side; rm -f $P/present $P/p2t $P/lockang $P/blocked $P/last $P/prev_hp $P/hostname $P/ctrl $P/n2 $P/mode; mkdir -p $P/hits
[ -n "$P2T" ] && echo $P2T > $P/p2t   # mid-phase-2 restart: elapsed phase-2 seconds
for i in $(seq 1 $N); do
  c=$(python3 "$S/speed.py" "$P" "$R")
  "$S/step.sh" "$c" > /dev/null
  python3 - "$P" "$i" "$LOW" <<'PY'
import json, math, os, shutil, sys
P, i, LOW = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
d = json.load(open(P + "/state.json")); a = d.get("arena") or {}
hp = d["hp"][0]; me = d.get("player") or [0, 0]
pos = [(s["n"], s["pos"], round(math.hypot(s["pos"][0]-me[0], s["pos"][1]-me[1]))) for s in a.get("statues", []) if s["possessed"]]
near = sorted(((round(math.hypot(e["pos"][0]-me[0], e["pos"][1]-me[1])), e["n"], e["hp"]) for e in d.get("enemies", [])))[:3]
mode = open(P + "/mode").read() if os.path.exists(P + "/mode") else ""
line = f"beat {i} hp {hp} boss {a.get('boss_hp')} state {a.get('state')} host {pos} me {me} mode {mode} p2 {d.get('p2')} star {d.get('star')} nearest {near}"
print(line); open(P + "/boss.log", "a").write(line + "\n")
prev = int(open(P + "/prev_hp").read()) if os.path.exists(P + "/prev_hp") else hp
if hp < prev:
    shutil.copy(P + "/shot.png", f"{P}/hits/beat{i}_hp{hp}.png")
    open(P + "/boss.log", "a").write(f"  HIT -{prev-hp}: screenshot hits/beat{i}_hp{hp}.png\n")
open(P + "/prev_hp", "w").write(str(hp))
boss = a.get("boss_hp")
stop = "kill" if boss == 0 else ("stop" if hp < LOW or (not a and i > 3) else "")
open(P + "/stop", "w").write(stop)
PY
  [ -n "$(cat $P/stop)" ] && break
done
[ -f $P/ctrl ] && { rm -f $P/ctrl; "$S/step.sh" '{"secs":0.1,"events":[{"keyup":"Ctrl"}]}' > /dev/null; }
if [ "$(cat $P/stop)" = "kill" ]; then
  echo "BOSS KILLED"; [ -n "$NOEXIT" ] && { echo BOSS_LOOP_DONE; exit 0; }
  for wp in "1350,-960" "1700,-960" "1980,-600" "1980,-200"; do
    for k in 1 2 3; do "$S/step.sh" "{\"secs\":0.8,\"goto\":[$wp],\"tap\":[\"dash\"],\"aim_nearest\":true,\"aim_max_hp\":40,\"hold\":[\"spell_slot_2\"]}" | head -1; done
  done
fi
echo BOSS_LOOP_DONE
