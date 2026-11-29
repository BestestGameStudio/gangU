#!/bin/bash
# opening.sh: at spawn, kill the 3 opening imps with all spells (aim limited to <=40 HP so nothing else gets
# shot once they are dead), then claims every ready upgrade, closes the panel and checks the equipped spell
# names (exit 1 if Split Shot / Mana Volley are missing). Safe to re-run after a death to claim Wide Split/Hover.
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
"$S/step.sh" '{"secs":0.3,"events":[{"key":"Tab"}]}' > /dev/null       # close panel
# verify from the equipped spell names (no need to trust the clicks)
python3 - "$P/state.json" <<'PY'
import json, sys
sp = (json.load(open(sys.argv[1])).get("spells") or [""] * 5)
print("equipped:", sp)
want = {0: "Split", 1: "Volley"}
missing = [f"slot {i+1} should contain '{w}'" for i, w in want.items() if w not in (sp[i] or "")]
print("Wide Split claimed" if "Wide" in (sp[0] or "") else "Wide Split not claimed (unlocks after 15 Split casts; re-run opening.sh after a death)")
print("Water Hover claimed" if "Hover" in (sp[2] or "") else "Water Hover not claimed (needs 5 redirected hits)")
if missing:
    print("NOT CLAIMED:", "; ".join(missing), "- open Tab, click the slot, click the card, check shot.png"); sys.exit(1)
PY
