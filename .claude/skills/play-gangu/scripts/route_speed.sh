#!/bin/bash
# route_speed.sh: route.sh's east route to the desert edge (~(1650,-550)) while casting Fire Ball (so Wide Split
# casts keep counting) + Mana Volley, then kills trailing imps. The Tab panel must be CLOSED (it blocks casting).
# Next: approach.sh (claims Wide Split, pre-parks the Tide swarm, stops just outside the seal).
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}; S="$(dirname "$0")"
near(){ python3 -c "import json,math,sys;d=json.load(open('$P/state.json'));p=d['player'];sys.exit(0 if math.hypot(p[0]-($1),p[1]-($2))<$3 else 1)"; }
for wp in "1263 1100" "1950 1110" "1980 300" "1980 -200" "1650 -550"; do set -- $wp
  for k in $(seq 1 10); do "$S/step.sh" '{"secs":1.0,"goto":['$1','$2'],"aim_nearest":true,"aim_max_hp":40,"hold":["spell_slot_1","spell_slot_2"],"tap":["dash"]}' | head -1; near $1 $2 40 && break; done
done
for k in 1 2 3 4 5; do
  imps=$(python3 -c "import json;d=json.load(open('$P/state.json'));print(sum(1 for e in d['enemies'] if e['hp'] and e['hp']<=40 and e['d']<300))")
  [ "$imps" = "0" ] && break
  "$S/step.sh" '{"secs":1.0,"move":[0,0],"aim_nearest":true,"aim_max_hp":40,"hold":["spell_slot_1","spell_slot_2","spell_slot_3"]}' | head -1
done
