#!/bin/bash
P=${GANGU_PLAY_DIR:-/tmp/gangu-play}
N=${1:-40}; LOW=${2:-1}; R=${3:-340}
echo 1 > $P/side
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
    sts=a.get("statues",[]); scorps=[e["pos"] for e in d.get("enemies",[]) if (e.get("hp") or 0)>=300 and not e["n"].startswith("Statue")]
    def spot(sp):
        v=(sp[0]-C[0],sp[1]-C[1]); l=math.hypot(*v) or 1
        return (C[0]+v[0]/l*530, C[1]+v[1]/l*530)
    gp=g[0] if g else [C[0]+400,C[1]]
    cands=sorted([spot(s_["pos"]) for s_ in sts], key=lambda q: math.hypot(q[0]-gp[0],q[1]-gp[1]))
    goal=cands[0] if cands else spot(gp)
    for q in cands:
        if all(math.hypot(q[0]-z[0],q[1]-z[1])>300 for z in scorps): goal=q; break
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
  python3 -c "
import json;d=json.load(open('$P/state.json'));a=d.get('arena') or {}
print('beat',$i,'hp',d['hp'][0],'boss',a.get('boss_hp'),'st',a.get('state'),'p2',d.get('p2'),'star',d.get('star'))
open('$P/stop','w').write('1' if d['hp'][0]<$LOW or not a or (a.get('boss_hp') if a.get('boss_hp') is not None else 1)<=0 else '0')"
  [ "$(cat $P/stop)" = "1" ] && break
done
