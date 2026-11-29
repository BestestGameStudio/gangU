# boss_tide.py P R: prints ONE step JSON for the current beat (boss.sh logic + Water Shot Tide swarm control).
# Swarm control: Ctrl+Q (events keydown Ctrl + tap Q) re-aims every parked Tide shot to the aim point.
#   - phase 1: holding Q parks shots on the possessed statue; when the purple star exists, redirect the swarm
#     onto the star; when the possessed host changes, redirect onto the new host
#   - phase 2: every 2nd beat, redirect the swarm onto the general. The general IS the possessed statue
#     (arena.statues[possessed]); no enemy is flagged boss, so aim with aim_possessed.
#     Re-aiming every 2nd beat roughly tripled phase-2 damage (90-130 vs ~30 per beat).
# The Ctrl key is released at the start of the NEXT step (flag file $P/ctrl), because Ctrl must be held during the tap.
import json, math, os, sys
P = sys.argv[1]; R = float(sys.argv[2])
d = json.load(open(P + "/state.json")); a = d.get("arena") or {}
me = d["player"]; C = (576, -960)
g = [s["pos"] for s in a.get("statues", []) if s["possessed"]]
gname = [s["n"] for s in a.get("statues", []) if s["possessed"]]
fire = ["spell_slot_1", "spell_slot_2", "spell_slot_3"]
ctrl_flag = P + "/ctrl"; mode = "normal"
ev = []
if os.path.exists(ctrl_flag):
    ev.append({"keyup": "Ctrl"}); os.remove(ctrl_flag)

def finish(step, ctrl_aim=None):
    global mode
    if ctrl_aim is not None:
        # Ctrl+Q redirect: Ctrl down in this step, Q tapped (not held) so it fires after Ctrl is down
        step["events"] = ev + [{"keydown": "Ctrl"}]
        step["hold"] = [h for h in step.get("hold", []) if h != "spell_slot_3"]
        step["tap"] = ["spell_slot_3"]
        open(ctrl_flag, "w").write("1")
    elif ev:
        step["events"] = ev
    open(P + "/mode", "w").write(mode)
    print(json.dumps(step)); sys.exit()

if str(a.get("state")) != "5":
    if d.get("star"):
        mode = "star-redirect"
        finish({"secs": 0.3, "aim_star": True, "move": [0, 0], "hold": ["spell_slot_2", "spell_slot_1"]}, ctrl_aim="star")
    sts = a.get("statues", [])
    scorps = [e["pos"] for e in d.get("enemies", []) if ((e.get("hp") or 0) >= 300 or e["n"].startswith("Member")) and not e["n"].startswith("Statue")] + [[-233, -960], [978, -558], [978, -1362], [174, -1362], [174, -558]]
    def spot(sp):
        v = (sp[0] - C[0], sp[1] - C[1]); l = math.hypot(*v) or 1
        return (C[0] + v[0] / l * 530, C[1] + v[1] / l * 530)
    gp = g[0] if g else [C[0] + 400, C[1]]
    bl = json.load(open(P + "/blocked")) if os.path.exists(P + "/blocked") else []
    last = json.load(open(P + "/last")) if os.path.exists(P + "/last") else None
    if last and math.hypot(last["goal"][0] - me[0], last["goal"][1] - me[1]) > 70 and math.hypot(last["me"][0] - me[0], last["me"][1] - me[1]) < 20 and not a.get("lanes_soon"):
        last["stuck"] = last.get("stuck", 0) + 1
        if last["stuck"] >= 2: bl.append(last["goal"]); json.dump(bl, open(P + "/blocked", "w"))
    cands = sorted([spot(s_["pos"]) for s_ in sts if not s_["broken"]], key=lambda q: math.hypot(q[0] - gp[0], q[1] - gp[1]))
    cands = [q for q in cands if all(math.hypot(q[0] - b[0], q[1] - b[1]) > 40 for b in bl)]
    goal = cands[0] if cands else spot(gp)
    clear = [q for q in cands if all(math.hypot(q[0] - z[0], q[1] - z[1]) > 300 for z in scorps)]
    if clear: goal = clear[0]
    elif cands:
        goal = max(cands[:4], key=lambda q: min(math.hypot(q[0] - z[0], q[1] - z[1]) for z in scorps))
    st_ = last.get("stuck", 0) if (last and list(last["goal"]) == [round(goal[0]), round(goal[1])] and math.hypot(last["me"][0] - me[0], last["me"][1] - me[1]) < 20) else 0
    json.dump({"goal": [round(goal[0]), round(goal[1])], "me": me, "stuck": st_}, open(P + "/last", "w"))
    step = {"secs": 0.4, "goto": [round(goal[0]), round(goal[1])], "dodge": True, "aim_possessed": True, "hold": fire}
    # host changed since the last beat: redirect the parked swarm onto the new host
    hf = P + "/hostname"; prev = open(hf).read() if os.path.exists(hf) else ""
    cur = gname[0] if gname else ""
    if cur and cur != prev:
        open(hf, "w").write(cur); mode = "host-redirect"
        finish(step, ctrl_aim="host")
    mode = "phase1-park"
    finish(step)

if not g:
    finish({"secs": 0.3, "move": [0, 0]})
g = g[0]; p2 = d.get("p2") or {}
side = int(open(P + "/side").read())
dx, dy = me[0] - g[0], me[1] - g[1]; dist = math.hypot(dx, dy) or 1
ux, uy = dx / dist, dy / dist; tx, ty = -uy * side, ux * side
t = p2.get("t", -1); cue = p2.get("cue", 9); danger = p2.get("locked") and t < cue + 0.45
mv = p2.get("move", 0)
lf = P + "/lockang"
if not danger and os.path.exists(lf): os.remove(lf)
if danger and mv == 0:
    if not os.path.exists(lf): open(lf, "w").write(str(math.atan2(dy, dx)))
    la = float(open(lf).read()) + math.radians(15) * side
    rr = max(dist, 500)
    goal = (g[0] + rr * math.cos(la), g[1] + rr * math.sin(la)); secs = 0.2
elif danger and mv == 3:
    goal = (me[0] + tx * 260 + ux * 200, me[1] + ty * 260 + uy * 200); secs = 0.25
elif danger and mv == 2:
    goal = (g[0] + ux * 420 + tx * 80, g[1] + uy * 420 + ty * 80); secs = 0.25
elif danger:
    goal = (me[0] + tx * 220, me[1] + ty * 220); secs = 0.25
else:
    if t >= cue + 0.45 or t < 0: open(P + "/side", "w").write(str(-side))
    ang = math.atan2(dy, dx) + 0.35 * side
    goal = (g[0] + R * math.cos(ang), g[1] + R * math.sin(ang)); secs = 0.3
tf = P + "/p2t"; el = float(open(tf).read()) if os.path.exists(tf) else 0.0
open(tf, "w").write(str(el + secs))
safe = max(88.0, 500.0 - 412.0 * min((el + 2.0) / 45.0, 1.0)) - 30.0
gx, gy = goal[0] - C[0], goal[1] - C[1]; l = math.hypot(gx, gy)
if l > safe: goal = (C[0] + gx / l * safe, C[1] + gy / l * safe)
n2p = int(open(P + "/n2").read()) if os.path.exists(P + "/n2") else 0
open(P + "/n2", "w").write(str(n2p + 1))
step = {"secs": secs, "goto": [round(goal[0]), round(goal[1])], "hold": fire, "aim_possessed": True}
if n2p % 2 == 0:
    mode = "p2-redirect"
    finish(step, ctrl_aim="boss")
mode = "p2"
finish(step)
