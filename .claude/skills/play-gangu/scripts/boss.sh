#!/bin/bash
# boss.sh N LOW R -- Sunbound Sovereign fight loop. Start it standing on the seal (route.sh ends there).
#   N beats (0.2-0.4s game time each), stop early if hp < LOW, phase-2 orbit radius R.
# Each beat is ~10s of WALL time (the game freezes between steps), so 170 beats take ~25 min:
# run it in the background (nohup ... > $GANGU_PLAY_DIR/boss.out &) and poll boss.out.
# Writes $P/boss.log (one line per beat) and saves $P/hits/beat<N>_hp<H>.png whenever HP drops,
# so you can see what hit you. After the kill it walks out east, away from the corner scorpions.
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}
N=${1:-40}; LOW=${2:-1}; R=${3:-340}
echo 1 > $P/side; rm -f $P/p2t $P/lockang $P/blocked $P/last $P/prev_hp; mkdir -p $P/hits
# restarting in the middle of phase 2: pass the elapsed phase-2 seconds so the sandstorm circle is right
[ -n "$P2T" ] && echo $P2T > $P/p2t
for i in $(seq 1 $N); do
  c=$(python3 - "$P" "$R" <<'PY'
import json,math,sys
P=sys.argv[1]; R=float(sys.argv[2])
d=json.load(open(P+"/state.json")); a=d.get("arena") or {}
me=d["player"]; C=(576,-960)
g=[s["pos"] for s in a.get("statues",[]) if s["possessed"]]
fire=["spell_slot_1","spell_slot_2","spell_slot_3"]
if str(a.get("state"))!="5":
    if d.get("star"):
        print(json.dumps({"secs":0.3,"aim_star":True,"move":[0,0],"hold":["spell_slot_2","spell_slot_1"]})); sys.exit()
    sts=a.get("statues",[]); scorps=[e["pos"] for e in d.get("enemies",[]) if ((e.get("hp") or 0)>=300 or e["n"].startswith("Member")) and not e["n"].startswith("Statue")]+[[-233,-960],[978,-558],[978,-1362],[174,-1362],[174,-558]]
    def spot(sp):
        v=(sp[0]-C[0],sp[1]-C[1]); l=math.hypot(*v) or 1
        return (C[0]+v[0]/l*530, C[1]+v[1]/l*530)
    gp=g[0] if g else [C[0]+400,C[1]]
    import os
    bl=json.load(open(P+"/blocked")) if os.path.exists(P+"/blocked") else []
    last=json.load(open(P+"/last")) if os.path.exists(P+"/last") else None
    if last and math.hypot(last["goal"][0]-me[0],last["goal"][1]-me[1])>70 and math.hypot(last["me"][0]-me[0],last["me"][1]-me[1])<20 and not a.get("lanes_soon"):
        last["stuck"]=last.get("stuck",0)+1
        if last["stuck"]>=2: bl.append(last["goal"]); json.dump(bl,open(P+"/blocked","w"))
    cands=sorted([spot(s_["pos"]) for s_ in sts if not s_["broken"]], key=lambda q: math.hypot(q[0]-gp[0],q[1]-gp[1]))
    cands=[q for q in cands if all(math.hypot(q[0]-b[0],q[1]-b[1])>40 for b in bl)]
    goal=cands[0] if cands else spot(gp)
    clear=[q for q in cands if all(math.hypot(q[0]-z[0],q[1]-z[1])>300 for z in scorps)]
    if clear: goal=clear[0]
    elif cands:
        # every spot is near a hazard: take the safest of the 4 spots closest to the host
        goal=max(cands[:4], key=lambda q: min(math.hypot(q[0]-z[0],q[1]-z[1]) for z in scorps))
    st_=last.get("stuck",0) if (last and list(last["goal"])==[round(goal[0]),round(goal[1])] and math.hypot(last["me"][0]-me[0],last["me"][1]-me[1])<20) else 0
    json.dump({"goal":[round(goal[0]),round(goal[1])],"me":me,"stuck":st_},open(P+"/last","w"))
    print(json.dumps({"secs":0.4,"goto":[round(goal[0]),round(goal[1])],"dodge":True,"aim_possessed":True,"hold":fire})); sys.exit()
if not g:
    print(json.dumps({"secs":0.3,"move":[0,0]})); sys.exit()
g=g[0]; p2=d.get("p2") or {}
side=int(open(P+"/side").read())
dx,dy=me[0]-g[0],me[1]-g[1]; dist=math.hypot(dx,dy) or 1
ux,uy=dx/dist,dy/dist; tx,ty=-uy*side,ux*side
t=p2.get("t",-1); cue=p2.get("cue",9); danger = p2.get("locked") and t < cue+0.45
mv=p2.get("move",0)
import os
lf=P+"/lockang"
if not danger and os.path.exists(lf): os.remove(lf)
if danger and mv==0:
    if not os.path.exists(lf): open(lf,"w").write(str(math.atan2(dy,dx)))
    la=float(open(lf).read())+math.radians(15)*side
    rr=max(dist,500)
    goal=(g[0]+rr*math.cos(la), g[1]+rr*math.sin(la)); secs=0.2
elif danger and mv==3:
    goal=(me[0]+tx*260+ux*200, me[1]+ty*260+uy*200); secs=0.25
elif danger and mv==2:
    goal=(g[0]+ux*420+tx*80, g[1]+uy*420+ty*80); secs=0.25
elif danger:
    goal=(me[0]+tx*220, me[1]+ty*220); secs=0.25
else:
    if t>=cue+0.45 or t<0: open(P+"/side","w").write(str(-side))
    ang=math.atan2(dy,dx)+0.35*side
    goal=(g[0]+R*math.cos(ang), g[1]+R*math.sin(ang)); secs=0.3
import os
tf=P+"/p2t"; el=float(open(tf).read()) if os.path.exists(tf) else 0.0
open(tf,"w").write(str(el+secs))
safe=max(88.0, 500.0-412.0*min((el+2.0)/45.0,1.0))-30.0
gx,gy=goal[0]-C[0],goal[1]-C[1]; l=math.hypot(gx,gy)
if l>safe: goal=(C[0]+gx/l*safe,C[1]+gy/l*safe)
print(json.dumps({"secs":secs,"goto":[round(goal[0]),round(goal[1])],"aim_possessed":True,"hold":fire}))
PY
)
  "$(dirname "$0")/step.sh" "$c" > /dev/null
  python3 - "$P" "$i" "$LOW" <<'PY'
import json, math, os, shutil, sys
P, i, LOW = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
d = json.load(open(P + "/state.json")); a = d.get("arena") or {}
hp = d["hp"][0]; me = d.get("player") or [0, 0]
pos = [s["n"] for s in a.get("statues", []) if s["possessed"]]
near = sorted(((round(math.hypot(e["pos"][0]-me[0], e["pos"][1]-me[1])), e["n"], e["hp"]) for e in d.get("enemies", [])))[:3]
line = f"beat {i} hp {hp} boss {a.get('boss_hp')} state {a.get('state')} host {pos} me {me} p2 {d.get('p2')} star {d.get('star')} nearest {near}"
print(line); open(P + "/boss.log", "a").write(line + "\n")
prev = int(open(P + "/prev_hp").read()) if os.path.exists(P + "/prev_hp") else hp
if hp < prev:
    shutil.copy(P + "/shot.png", f"{P}/hits/beat{i}_hp{hp}.png")
    open(P + "/boss.log", "a").write(f"  HIT -{prev-hp}: screenshot hits/beat{i}_hp{hp}.png\n")
open(P + "/prev_hp", "w").write(str(hp))
boss = a.get("boss_hp")
stop = "kill" if boss == 0 else ("stop" if hp < LOW or not a else "")
open(P + "/stop", "w").write(stop)
PY
  [ -n "$(cat $P/stop)" ] && break
done
if [ "$(cat $P/stop)" = "kill" ]; then
  echo "BOSS KILLED - walking out east (post-kill freeze: the first steps may not move)"
  for wp in "1350,-960" "1700,-960" "1980,-600" "1980,-200"; do
    for k in 1 2 3; do "$(dirname "$0")/step.sh" "{\"secs\":0.8,\"goto\":[$wp],\"tap\":[\"dash\"],\"aim_nearest\":true,\"aim_max_hp\":40,\"hold\":[\"spell_slot_2\"]}" | head -1; done
  done
fi
