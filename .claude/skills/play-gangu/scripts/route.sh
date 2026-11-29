#!/bin/bash
# route.sh: spawn -> east route around the village and terraces -> desert edge -> clear trailing imps -> seal.
# Ends standing on the seal (the boss fight starts). Run boss.sh right after.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}; S="$(dirname "$0")"
near(){ python3 -c "import json,math,sys;d=json.load(open('$P/state.json'));p=d['player'];sys.exit(0 if math.hypot(p[0]-($1),p[1]-($2))<$3 else 1)"; }
for wp in "1263 1100" "1950 1110" "1980 300" "1980 -200" "1650 -550"; do set -- $wp
  for k in $(seq 1 10); do "$S/step.sh" '{"secs":1.0,"goto":['$1','$2'],"aim_nearest":true,"aim_max_hp":40,"hold":["spell_slot_2"]}' | head -1; near $1 $2 40 && break; done
done
# kill only the weak trailing imps (aim_max_hp keeps the aim off statues and scorpions)
for k in 1 2 3 4 5; do
  imps=$(python3 -c "import json;d=json.load(open('$P/state.json'));print(sum(1 for e in d['enemies'] if e['hp'] and e['hp']<=40 and e['d']<700))")
  [ "$imps" = "0" ] && break
  "$S/step.sh" '{"secs":1.2,"move":[0,0],"aim_nearest":true,"aim_max_hp":40,"hold":["spell_slot_1","spell_slot_2","spell_slot_3"]}' | head -1
done
for k in 1 2 3 4; do "$S/step.sh" '{"secs":0.8,"goto":[1350,-1030]}' | head -1; near 1350 -1030 30 && break; done
for k in 1 2 3 4 5; do "$S/step.sh" '{"secs":0.7,"goto":[576,-960],"tap":["dash"]}' | grep -E "seq|ARENA"; near 576 -960 20 && break; done
