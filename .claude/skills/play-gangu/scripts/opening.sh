#!/bin/bash
# opening.sh: at spawn, kill the 3 opening imps with all spells (aim limited to <=40 HP so nothing else gets
# shot once they are dead), then claim every ready upgrade and close the panel.
# Upgrade cards: Fire Ball (LMB slot) Split = card 1, Wide Split = card 2; Mana Volley = card 1 on RMB;
# Water Hover = card 1 on Q. Claiming a card that is not ready does nothing, so clicking them all is safe.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}; S="$(dirname "$0")"
for k in $(seq 1 12); do
  "$S/step.sh" '{"secs":1.0,"move":[0,0],"aim_nearest":true,"aim_max_hp":40,"hold":["spell_slot_1","spell_slot_2","spell_slot_3"]}' > /dev/null
  imps=$(python3 -c "import json;d=json.load(open('$P/state.json'));print(sum(1 for e in d['enemies'] if e['hp'] and e['hp']<=40 and e['d']<900))")
  [ "$imps" = "0" ] && [ $k -ge 6 ] && break
done
# keep casting at nothing until the first unlocks are in (10 casts at 1.2s for Fire Ball)
"$S/step.sh" '{"secs":7,"move":[0,0],"aim":[896,1300],"hold":["spell_slot_1","spell_slot_2"]}' > /dev/null
claim(){ "$S/step.sh" '{"secs":0.3,"events":[{"click":['$1']}]}' > /dev/null; "$S/step.sh" '{"secs":0.3,"events":[{"click":['$2']}]}' > /dev/null; }
"$S/step.sh" '{"secs":0.3,"events":[{"key":"Tab"}]}' > /dev/null       # open panel
claim "450,217" "852,610"; claim "450,217" "1162,610"                  # Fire Ball: Split, Wide Split
claim "450,281" "852,610"                                              # Mana Shot: Mana Volley
claim "450,344" "852,610"                                              # Water Shot: Hover
"$S/step.sh" '{"secs":0.3,"events":[{"click":[450,217]}]}' > /dev/null # show Fire Ball for the screenshot
echo "panel open on Fire Ball: Read \$GANGU_PLAY_DIR/shot.png to confirm, then close with {\"events\":[{\"key\":\"Tab\"}]}"
