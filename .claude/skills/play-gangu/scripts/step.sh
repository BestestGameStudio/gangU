#!/bin/bash
# usage: step.sh '<json without seq>'   (or: step.sh quit)
# Sends one step to the driver, waits for it to finish, prints a short state summary.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}
CMD=$1; [ "$CMD" = "quit" ] && CMD='{"quit":true}'
cur=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["seq"])' "$P/state.json")
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);d["seq"]=int(sys.argv[2])+1;json.dump(d,open(sys.argv[3],"w"))' "$CMD" "$cur" "$P/cmd.json"
if python3 -c 'import json,sys;sys.exit(0 if json.loads(sys.argv[1]).get("quit") else 1)' "$CMD"; then
  # no state is written after a quit: wait for Godot to exit instead (finalizes run.avi)
  for i in $(seq 1 120); do pgrep -f Godot_v4.5.1 >/dev/null || { echo "godot exited"; exit 0; }; sleep 1; done
  echo "godot still running after 120s" >&2; exit 1
fi
for i in $(seq 1 600); do n=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["seq"])' "$P/state.json" 2>/dev/null); [ "$n" = "$((cur+1))" ] && break; sleep 0.5; done
python3 - "$P/state.json" <<'PY' 2>/dev/null || true
import json, sys
d = json.load(open(sys.argv[1]))
try:
    print("seq", d["seq"], "area", d.get("area"), "hp", d.get("hp"), "pos", d.get("player"), "spells", d.get("spells"))
    for e in d["enemies"][:6]:
        print("  ", e)
    a = d.get("arena")
    if a:
        print("  ARENA state", a["state"], "boss", a["boss_hp"], "alive", sum(1 for x in a["statues"] if not x["broken"]),
              "possessed", [(x["n"], x["pos"]) for x in a["statues"] if x["possessed"]])
    sys.stdout.flush()
except BrokenPipeError:
    pass
PY
