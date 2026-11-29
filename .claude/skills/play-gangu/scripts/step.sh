#!/bin/bash
# usage: step.sh '<json without seq>'
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}
cur=$(python3 -c 'import json;print(json.load(open("'$P'/state.json"))["seq"])')
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);d["seq"]=int(sys.argv[2])+1;json.dump(d,open(sys.argv[3],"w"))' "$1" "$cur" $P/cmd.json
for i in $(seq 1 600); do n=$(python3 -c 'import json;print(json.load(open("'$P'/state.json"))["seq"])' 2>/dev/null); [ "$n" = "$((cur+1))" ] && break; sleep 0.5; done
python3 -c 'import json;d=json.load(open("'$P'/state.json"));print("seq",d["seq"],"area",d.get("area"),"hp",d.get("hp"),"pos",d.get("player"));[print("  ",e) for e in d["enemies"][:6]];[print("  gate",g) for g in d["gates"]];a=d.get("arena");a and print("  ARENA state",a["state"],"boss",a["boss_hp"],"alive",sum(1 for x in a["statues"] if not x["broken"]),"possessed",[ (x["n"],x["pos"]) for x in a["statues"] if x["possessed"]])'
