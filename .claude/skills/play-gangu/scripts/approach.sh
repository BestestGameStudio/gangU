#!/bin/bash
# approach.sh: from the desert edge (~(1650,-550)): claim Wide Split, walk to (720,-1000) just outside the seal while
# casting Water Shot Tide at the ring centre, then stand still until 10 shots are parked there.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}; S="$(dirname "$0")"
near(){ python3 -c "import json,math,sys;d=json.load(open('$P/state.json'));p=d['player'];sys.exit(0 if math.hypot(p[0]-($1),p[1]-($2))<$3 else 1)"; }
tab(){ "$S/step.sh" '{"secs":0.1,"events":[{"key":"Tab"}]}' > /dev/null; }
click(){ "$S/step.sh" '{"secs":0.1,"events":[{"click":['$1']}]}' > /dev/null; }
wide(){ python3 -c "import json,sys;d=json.load(open('$P/state.json'));sys.exit(0 if 'Wide' in d['spells'][0] else 1)"; }
for k in $(seq 1 15); do
  tab; click 450,217; click 1162,610; tab
  wide && break
  "$S/step.sh" '{"secs":1.2,"move":[0,0],"aim_nearest":true,"aim_max_hp":40,"hold":["spell_slot_1","spell_slot_2"]}' | head -1
done
for wp in "1100 -1060" "720 -1000"; do set -- $wp; for k in 1 2 3 4; do "$S/step.sh" '{"secs":0.8,"goto":['$1','$2'],"aim":[576,-985],"hold":["spell_slot_3"]}' | head -1; near $1 $2 30 && break; done; done
"$S/step.sh" '{"secs":1.0,"move":[0,0],"aim":[576,-985],"hold":["spell_slot_3"]}' | head -1
