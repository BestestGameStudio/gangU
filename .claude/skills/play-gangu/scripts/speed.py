# speed.py P R: one step JSON per beat for the Sunbound Sovereign speed fight (Tide swarm must be maxed + parked).
# Ctrl is pressed once on the first beat and kept down for the whole fight (Fire Ball / Mana Volley have no
# alternate mode, so they cast normally); Q is tapped EVERY beat = re-aim the whole Tide swarm at the host/star/general.
import json, math, os, sys
P = sys.argv[1]; R = float(sys.argv[2])
RR = float(os.environ.get("FAN_R", "320"))     # min distance for the 15 deg fan dodge
SPOT = float(os.environ.get("SPOT", "530"))    # phase-1 stand radius (behind the host)
d = json.load(open(P + "/state.json")); a = d.get("arena") or {}
me = d["player"]; C = (576, -960)
g = [s["pos"] for s in a.get("statues", []) if s["possessed"]]
fire = ["spell_slot_1", "spell_slot_2"]
ev = []
if not os.path.exists(P + "/ctrl"):
    ev.append({"keydown": "Ctrl"}); open(P + "/ctrl", "w").write("1")
mode = ""
def onscreen(pt, m=40):
    return abs(pt[0] - me[0]) < 576 - m and abs(pt[1] - me[1]) < 324 - m
def finish(step, q=True):
    if ev: step["events"] = ev
    step["hold"] = fire
    if q: step["tap"] = ["spell_slot_3"]
    open(P + "/mode", "w").write(mode)
    print(json.dumps(step)); sys.exit()

if not a:
    mode = "enter"; st = {"secs": float(os.environ.get("ENTER_S", "0.25")), "goto": [576, -960], "aim": [576, -985], "hold": fire}
    if ev: st["events"] = ev
    print(json.dumps(st)); open(P + "/mode", "w").write(mode); sys.exit()
if str(a.get("state")) != "5":
    if d.get("star"):
        mode = "star"; st = {"secs": 0.2, "aim_star": True, "move": [0, 0]}
        if not onscreen(d["star"]): finish(st, q=False)
        if os.path.exists(P + "/present"):
            st["hold"] = fire
            if ev: st["events"] = ev
            open(P + "/mode", "w").write(mode); print(json.dumps(st)); sys.exit()
        finish(st)
    scorps = [e["pos"] for e in d.get("enemies", []) if ((e.get("hp") or 0) >= 300 or e["n"].startswith("Member")) and not e["n"].startswith("Statue")] + [[-233, -960], [978, -558], [978, -1362], [174, -1362], [174, -558]]
    def spot(sp, r=SPOT):
        v = (sp[0] - C[0], sp[1] - C[1]); l = math.hypot(*v) or 1
        return (C[0] + v[0] / l * r, C[1] + v[1] / l * r)
    gp = g[0] if g else [C[0] + 400, C[1]]
    cands = sorted([spot(s_["pos"]) for s_ in a.get("statues", []) if not s_["broken"]], key=lambda q: math.hypot(q[0] - gp[0], q[1] - gp[1]))
    clear = [q for q in cands[:3] if all(math.hypot(q[0] - z[0], q[1] - z[1]) > 220 for z in scorps)]
    goal = clear[0] if clear else spot(gp, 300)
    TOP = (576, float(os.environ.get("TOP_Y", "-1150")))
    bhp = a.get("boss_hp") or 2400
    dtop = math.hypot(TOP[0] - me[0], TOP[1] - me[1])
    if os.environ.get("TRANS") and (bhp - 1800) / float(os.environ.get("TRANS")) < dtop / 320.0:
        goal = TOP; mode = "p1-totop"
        finish({"secs": 0.25, "goto": list(TOP), "dodge": True, "aim_possessed": True}, q=bool(g) and onscreen([gp[0], gp[1] - 20]))
    mode = "p1"
    step = {"secs": 0.25, "goto": [round(goal[0]), round(goal[1])], "dodge": True, "aim_possessed": True}
    PRE = int(os.environ.get("PRESEND", "0"))
    pf = P + "/present"
    if PRE and (a.get("boss_hp") or 9999) <= PRE:
        if not os.path.exists(pf):
            # send the swarm ahead to where the general appears in phase 2 (top of the ring)
            open(pf, "w").write("1"); mode = "presend"
            step.pop("aim_possessed"); step["aim"] = [576, -1431]
            finish(step)
        mode = "p1-nosw"
        if ev: step["events"] = ev
        step["hold"] = fire
        open(P + "/mode", "w").write(mode); print(json.dumps(step)); sys.exit()
    finish(step)

if not g:
    finish({"secs": 0.25, "move": [0, 0]})
g = g[0]; p2 = d.get("p2") or {}
side = int(open(P + "/side").read()) if os.path.exists(P + "/side") else 1
dx, dy = me[0] - g[0], me[1] - g[1]; dist = math.hypot(dx, dy) or 1
ux, uy = dx / dist, dy / dist; tx, ty = -uy * side, ux * side
t = p2.get("t", -1); cue = p2.get("cue", 9); danger = p2.get("locked") and t < cue + 0.45
mv = p2.get("move", 0)
lf = P + "/lockang"
if not danger and os.path.exists(lf) and not (mv == 0 and not p2.get("locked")): os.remove(lf)
CLEAVE = float(os.environ.get("CLEAVE_R", "420"))
if mv == 0 and not p2.get("locked") and 0 <= t < 0.6 and os.environ.get("FAN_STILL"):
    # Spear Fan tracking: stand still so the locked aim is exactly where we stand now
    open(lf, "w").write(str(math.atan2(dy, dx)))
    goal = (me[0], me[1]); secs = 0.15
elif danger and mv == 0:
    if not os.path.exists(lf): open(lf, "w").write(str(math.atan2(dy, dx)))
    la = float(open(lf).read()) + math.radians(15) * side
    rr = max(dist, RR)
    goal = (g[0] + rr * math.cos(la), g[1] + rr * math.sin(la)); secs = 0.2
elif danger and mv == 3:
    goal = (me[0] + tx * 260 + ux * 200, me[1] + ty * 260 + uy * 200); secs = 0.25
elif danger and mv == 2:
    goal = (g[0] + ux * CLEAVE + tx * 80, g[1] + uy * CLEAVE + ty * 80); secs = 0.25
elif danger:
    goal = (me[0] + tx * 220, me[1] + ty * 220); secs = 0.25
else:
    if t >= cue + 0.45 or t < 0: open(P + "/side", "w").write(str(-side))
    ang = math.atan2(dy, dx) + 0.35 * side
    goal = (g[0] + R * math.cos(ang), g[1] + R * math.sin(ang)); secs = 0.25
tf = P + "/p2t"; el = float(open(tf).read()) if os.path.exists(tf) else 0.0
open(tf, "w").write(str(el + secs))
safe = max(88.0, 500.0 - 412.0 * min((el + 2.0) / 45.0, 1.0)) - 30.0
gx, gy = goal[0] - C[0], goal[1] - C[1]; l = math.hypot(gx, gy)
if l > safe: goal = (C[0] + gx / l * safe, C[1] + gy / l * safe)
mode = "p2-%d%s" % (mv, "-danger" if danger else "")
vis = onscreen([g[0], g[1] - 20])
if not vis: mode += "-offscreen"
finish({"secs": secs, "goto": [round(goal[0]), round(goal[1])], "aim_possessed": True}, q=vis or not os.environ.get("P2VIS"))
