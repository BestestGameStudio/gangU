#!/bin/bash
# water.sh: right after opening.sh. Water Shot -> Hover -> Reservoir -> Tide on the bandit (~(-280,1550)),
# holding Fire Ball (aimed away) whenever the aim is not the bandit so Wide Split casts keep counting.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}; S="$(dirname "$0")"
near(){ python3 -c "import json,math,sys;d=json.load(open('$P/state.json'));p=d['player'];sys.exit(0 if math.hypot(p[0]-($1),p[1]-($2))<$3 else 1)"; }
tab(){ "$S/step.sh" '{"secs":0.1,"events":[{"key":"Tab"}]}' > /dev/null; }
click(){ "$S/step.sh" '{"secs":0.1,"events":[{"click":['$1']}]}' > /dev/null; }
bandit(){ python3 -c "
import json,math
d=json.load(open('$P/state.json'))
c=[e for e in d['enemies'] if e['n']!='Fishy' and (e.get('hp') or 0)<=150 and (e.get('hp') or 0)>40]
c.sort(key=lambda e: math.hypot(e['pos'][0]+280,e['pos'][1]-1550))
print('%d,%d'%tuple(c[0]['pos']) if c else '-280,1550')"; }
for k in 1 2 3 4 5 6; do "$S/step.sh" '{"secs":1.0,"goto":[120,1600],"hold":["spell_slot_1"],"aim":[1500,1700]}' | head -1; near 120 1600 30 && break; done
for k in 1 2; do
  b=$(bandit); bx=${b%,*}; by=${b#*,}
  "$S/step.sh" '{"secs":0.3,"aim":['$bx','$((by-200))'],"tap":["spell_slot_3"]}' > /dev/null
  "$S/step.sh" '{"secs":1.0,"aim":['$b'],"tap":["spell_slot_3"]}' | head -1
done
tab; click 450,344; click 852,610; tab                       # Hover
# Reservoir: stand ~260 from the bandit, park 3 shots 140 short of it, release them together
"$S/step.sh" '{"secs":0.4,"goto":[0,1620],"tap":["dash"]}' > /dev/null
b=$(bandit); pp=$(python3 -c "
import json,math
d=json.load(open('$P/state.json')); m=d['player']; b=[$b]
v=(m[0]-b[0],m[1]-b[1]); l=math.hypot(*v) or 1
print('%d,%d'%(b[0]+v[0]/l*min(140,l*0.55), b[1]+v[1]/l*min(140,l*0.55)))")
for k in 1 2 3; do "$S/step.sh" '{"secs":0.55,"aim":['$pp'],"tap":["spell_slot_3"]}' > /dev/null; done
b=$(bandit)
"$S/step.sh" '{"secs":0.4,"aim":['$b'],"events":[{"keydown":"Ctrl"}],"tap":["spell_slot_3"]}' | head -1
"$S/step.sh" '{"secs":0.1,"events":[{"keyup":"Ctrl"}]}' > /dev/null
tab; click 450,344; click 1162,610; tab                      # Reservoir
"$S/step.sh" '{"secs":2.2,"goto":[1263,1100],"aim":[1500,1000],"hold":["spell_slot_1","spell_slot_3"],"tap":["dash"]}' | head -1
tab; click 450,344; click 1472,610; tab                      # Tide
python3 -c "import json;d=json.load(open('$P/state.json'));print('spells',d['spells'],'hp',d['hp'],'t',d['video_s'])"
for k in 1 2 3; do
  python3 -c "import json,sys;d=json.load(open('$P/state.json'));sys.exit(0 if 'Tide' in d['spells'][2] else 1)" && break
  "$S/step.sh" '{"secs":0.6,"goto":[1263,1100],"aim":[1500,1000],"hold":["spell_slot_1","spell_slot_3"]}' > /dev/null
  tab; click 450,344; click 1472,610; tab
done
python3 -c "import json;d=json.load(open('$P/state.json'));print('spells',d['spells'],'hp',d['hp'],'t',d['video_s'])"
