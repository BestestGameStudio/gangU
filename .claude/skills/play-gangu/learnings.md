# gangU play learnings

## Status (resume here)
- The desert boss **Sunbound Sovereign (2400 HP) is beaten**: attempt 7 took it 2400 -> 0 with 26 HP left,
  using `scripts/boss.sh` as committed. Earlier attempts died at 1651, 1210, 457, 152 and 1061 HP left.
- Fastest reliable run: opening upgrades (sections 1-2) -> east route (section 3) -> seal -> `boss.sh` (section 4).
- Skill test: a fresh agent with only this skill also won (attempt 4, 16 HP left). Its feedback is folded in here
  (Desert squad, all 4 scorpions, opening aim, panel details, boss.sh fixes).
- Second skill test: a fresh HAIKU agent won on attempt 2 (12 HP left, 38s fight) with the scripts as written.
- Biggest remaining variance: which statue the boss possesses first (see "Which host" in section 4).
- Water Shot is maxed to Tide (recipe in section 1), and the **Tide swarm is the strongest boss weapon found**:
  with `scripts/boss_tide.sh` the whole fight took ~14s of game time (Haiku did phase 1, 2400 -> 1758 taking 10
  damage; Opus finished phase 2, 1412 -> 0 taking none). See "Tide swarm tactics" in section 4.
- Open ideas: a full single-agent run with boss_tide.sh from the start; other areas and bosses.

## 1. Leveling up spells
Upgrades unlock by USING the spell, then must be CLAIMED: Tab -> click the spell's slot -> click the unlocked
card -> Tab again to close. A green arrow on a slot icon = an upgrade is ready but unclaimed. `scripts/opening.sh`
does all of this. Upgrades survive death (they belong to the run), so claim them as soon as they unlock.
- Panel positions (1920x1080): slots LMB (450,217), RMB (450,281), Q (450,344); cards 1/2/3 at (852,610),
  (1162,610), (1472,610). Fire Ball: Split = card 1, Wide Split = card 2. Mana Volley = card 1 on RMB.
  Hover = card 1 on Q. Clicking a card that is not ready does nothing. Single clicks usually work; confirm with
  a screenshot (the claimed card turns gold, the slot name changes).
- Casts made before Split Shot is claimed do NOT count toward Wide Split (it shows 0/15 right after claiming).

| Spell (slot) | Base | Upgrade 1 | Upgrade 2 | Upgrade 3 |
|---|---|---|---|---|
| Fire Ball (LMB) | 25 dmg, 1.2s, 420 range | **Split Shot**: 3 fireballs. Unlock: 10 casts | **Wide Split**: 5 fireballs x 20 dmg (100 per cast). Unlock: 15 more casts | none shown |
| Mana Shot (RMB) | 6 dmg | **Mana Volley**: 3 shots, 0.5s cd, 560 range. Unlock: casts (~10) | no further upgrades | |
| Water Shot (Q) | 12 dmg, 0.5s, 1280 range; press Q again mid-flight to redirect toward the cursor | **Hover**: shots stop at the aim point for 2s (up to 3); Ctrl+Q releases/redirects them. Unlock: 5 REDIRECTED hits | **Reservoir**: hover 5s, up to 5, pierces. Unlock: "Hit one enemy with all 3 shots within 0.15s" | **Tide** (final): hover forever, up to 10, contact 12 dmg / 0.5s, Ctrl+Q re-aims the whole swarm (it hovers again at the target). Unlock: **5 casts** |
| Hook Shot (E) | dropped by **Fishy** (not the bandit) west of spawn; auto-equips to E | | | |

Tricks:
- **Opening (0 damage, ~13s, `scripts/opening.sh`):** stand at spawn and hold LMB+RMB+Q at the 3 imps that run at
  you. They die in ~6s; keep casting at empty ground (NOT `aim_nearest`, which then moves on to Fishy, statues or
  scorpions) until Fire Ball has 10 casts. Use `aim_max_hp: 40` to restrict aiming to imps.
- **Wide Split** unlocks naturally during the first boss attempt (lots of casts). Claim it after the first death
  if you did not have it yet; it is the biggest damage jump.
- **Maxing Water Shot (one run, ~30s game time, no deaths; tested):**
  1. `opening.sh` already counts redirects: holding Q at the moving imps left Hover at 3/5.
  2. Hover: stand ~400px from the bandit (~(-280,1550)), e.g. at (120,1600). Pairs of
     `{"secs":0.3,"aim":[-280,1350],"tap":["spell_slot_3"]}` (fire 200px beside it) then
     `{"secs":1.0,"aim_nearest":true,"tap":["spell_slot_3"]}` (2nd press redirects onto it). 2 pairs -> 5/5.
     From ~1180px nothing reaches. Claim: Tab, click (450,344), click card 1 (852,610).
  3. Reservoir (worked first try): stand ~260px from the bandit, park 3 shots on ONE point ~140px short of it on
     your side (3 x `{"secs":0.55,"aim":[<point>],"tap":["spell_slot_3"]}`), then release all at once:
     `{"secs":0.5,"aim":[<bandit>],"events":[{"keydown":"Ctrl"}],"tap":["spell_slot_3"]}` +
     `{"secs":0.1,"events":[{"keyup":"Ctrl"}]}` -> 3 x 12 hit together, 1/1. Claim card 2 (1162,610).
  4. Tide: just cast Water Shot 5 more times (kite away from Fishy while doing it). Claim card 3 (1472,610).
  - Fishy hooks you in on every step near it, and Tab does not pause: claim cards with nothing next to you.
- **Tide in practice:** shots never expire (a parked orb was still there 210s later; they only vanish on a hit, on a
  tree/prop, or when an 11th shot pushes the oldest out). Re-aim (Ctrl+Q) has no cooldown. Against a single small
  enemy it measured only ~25-30 DPS, but against the boss it is the best weapon by far when you KEEP RE-AIMING it
  (see section 4, "Tide swarm tactics").
- Mana Volley has the best range for chip damage (560), Water Shot the longest reach (1280).
- Hold all three casts at once whenever a fight starts: there is no reason to leave a spell idle.

## 2. Controls and general tricks
- WASD move, Shift dash, LMB/RMB/Q/E/R cast slots 1-5, Space = equipped spell, hold = charge (some spells),
  Ctrl + cast = alternate (Water: release hover / redirect), Tab = spells/upgrades, M = map. **Tab does NOT pause.**
- Trees and props block projectiles. Fishy hid behind a tree and ate ~10 volleys. Get a clear line first.
- Fishy hooks you in about every 2s: fight it from ~300px with a clear line, dash out after each pull.
- Death: you respawn at spawn with 100 HP, upgrades kept, world enemies respawn, boss resets to phase 1.

## 3. Route to the desert boss (and what to avoid)
- **Avoid the Abandoned Village** (north of spawn, ~x 0..700, y 300..700): 6+ imp ambush.
- **Avoid the terraces** (raised plateaus NE of spawn): their ledges block you except at gaps.
- East route (`scripts/route.sh`): (1263,1100) -> (1950,1110) -> (1980,300) -> (1980,-200) -> (1650,-550). Kill the
  1-2 imps that trail you at the desert edge with `aim_max_hp: 40` (plain `aim_nearest` picks statues/scorpions).
- **Scorpions (500 HP): FOUR of them, one at each diagonal corner of the ring**: NE (978,-1362), SE (978,-558),
  SW (174,-558), NW (174,-1362). They hit for 25-40, their shell blocks normal shots, and when they burrow it is
  an ambush, not a safe window. They also CHASE across the map (one followed a player ~2400px almost to spawn;
  dashing every 0.7s did not shake it). Don't fight them, don't idle near them, never path through the ring interior.
- **Desert squad**: 5 members (60 HP each, `Member1`..`Member5`) placed around (-233,-960), just WEST of the ring
  (godot.log prints "Desert squad placed"). They attack you behind the west statues (Statue09-11).
- Enter the ring from the east at (1350,-1030), dash to the seal at (576,-960). Standing on it starts the fight.

## 4. Beating the Sunbound Sovereign
### Phase 1 (2400 -> 1800): statues and the purple star
- 12 statues on a ring (radius ~413) throw spears every ~1.5s along RED MARKED LANES (10 dmg each).
- Only the **POSSESSED statue** (warm gold tint) takes boss damage. The first hit on a new host stuns it.
- **Do NOT break other statues**: each broken one buffs phase 2 (damage, speed, and heals the general).
- **Best spot: the outer band right BEHIND the possessed statue**, about 530px from the center. The player can go to
  ~551. Lanes end at the statues, and statues only see inward (150 deg cone, 60% of ring radius), so nothing
  reaches you there. Standing in the interior cost 30-70 HP every time; behind the statue cost 0.
  At 505px the spears aimed AT that statue still clip you, so stay at ~530.
- **Which host** (statue numbers go clockwise from north): Statue01 N (576,-1373), 04 E (989,-960), 07 S (576,-547),
  10 W (163,-960). The CORNER hosts (02-03 NE, 05-06 SE, 08-09 SW, 11-12 NW) have their back spot next to a corner
  scorpion, and 09-11 are also near the Desert squad. Wins started on hosts 07 (S) and 01 (N); phase-1 deaths
  started on 11 (NW), 10 (W, twice), 06 (SE) and 01 (N, before the avoid list had all 4 scorpions). Small sample:
  corner and west hosts look worst, but any host can be won. boss.sh moves you to a clear neighbour's back spot.
- If that spot is within 300px of a scorpion or the Desert squad, stand behind the nearest statue that is clear
  instead. `boss.sh` does this with the fixed hazard positions above (the driver's enemy list is capped, so it
  also hard-codes them; if every nearby spot is unsafe it takes the safest of the 4 closest), skips broken statues, and gives up on a spot after 2 beats without progress (the west
  spots behind Statue10 were unreachable at x~205 in the test run, leaving the player inside the lanes).
- **The purple star**: after 1-5 volleys the possession flies to another statue as a purple star
  ("INTERCEPT THE PURPLE STAR"). Shoot it with anything (or touch it, 16 dmg): it flies back, its origin is
  re-possessed AND STUNNED -> free damage. Mana Volley at the star is the easiest intercept.

### Phase 2 (1800 -> 0): THE SOVEREIGN AWAKENS
The general moves and attacks for 18. Each move shows TRACKING -> AIM LOCKED -> RELEASE -> RECOVERING at the top.
Dodge on AIM LOCKED, keep firing the rest of the time. Orbit at ~350px (inside Fire Ball's 420 range).

`p2.move` in state.json: 0 Spear Fan, 1 Triple Dash, 2 Frontal Cleave, 3 Skyfall, 4 Shield Rush, 5 Spear Throw,
6 Shield Plant.

| Move | What it is | Dodge that worked |
|---|---|---|
| Spear Fan | 19 spears, 10 deg apart, over +-90 deg from the locked aim | step to **15 deg off** the locked aim at >=500px and **stand still** (backing straight away keeps you on the middle ray; a 30 deg sidestep lands on a ray) |
| Frontal Cleave | sector, reach 245px, wide | be >400px away |
| Triple Dash / Shield Rush | charges along the locked line (hit radius 56) | hard sidestep 200px+ |
| Spear Throw | single aimed spear | sidestep |
| Skyfall | jumps and lands where you stood at lock | long diagonal run away (sideways AND outward) |
| Shield Plant | plants a shield that regenerates the general ("SHIELD REGENERATING") | keep up damage |

### Tide swarm tactics (`scripts/boss_tide.sh`; needs Water Shot maxed to Tide)
- Phase 1: from the safe spot, hold Q at the possessed statue: the shots park on it and keep hitting. When the purple
  star flies, Ctrl+Q the whole swarm onto the star (intercept + stun). When the host changes, Ctrl+Q onto the new host.
- Phase 2: **re-aim the swarm onto the general every 2nd beat** (Ctrl down + tap Q with `aim_possessed`, release Ctrl
  on the next beat), keep LMB+RMB+Q held otherwise, and dodge exactly as boss.sh does. Re-aiming roughly tripled
  damage: 90-130 per 0.25-0.3s beat vs ~30 when the swarm was left where phase 1 parked it.
- The general in phase 2 IS the possessed statue (`arena.statues[possessed].pos`); it is NOT in `enemies` and no
  enemy has `boss: true`. Aim with `aim_possessed`. Unlabelled `@CharacterBody2D@NNNN` enemies with 500 HP are the
  corner scorpions, not the boss.
- Ctrl must be held during the Q tap: send `{"keydown":"Ctrl"}` in `events` (events run before taps) and
  `{"keyup":"Ctrl"}` at the start of the next step. Release Ctrl when the loop ends.
- Restarting a fight loop mid-phase-2: pass `P2T=<seconds of phase 2 so far>` so the sandstorm circle is right
  (boss.sh and boss_tide.sh otherwise assume phase 2 just started).

- **Sandstorm bombardment**: from the start of phase 2 a safe circle shrinks from r=500 to r=88 around the arena
  CENTER over ~45s; outside it you take 12 per pulse. Late in the fight stay near the center. Ignoring it killed
  the 152-HP-left attempt.
- After the kill, **leave the ring east** along y=-960: (1350,-960) -> (1700,-960) -> (1980,-600), dashing
  (boss.sh does this). Every test run died to a scorpion right after the kill. Expect ~2-3 steps right after the
  kill where movement does nothing (post-kill freeze).
  Unverified: whether the boss stays defeated after you die.

### Common deaths, in order of how often they happened
1. Standing in the ring interior in phase 1 (spear lanes).
2. Spear Fan while sidestepping or backing straight away.
3. Bombardment from orbiting outside the shrinking circle.
4. Scorpions near the phase-1 spot or after the kill.

## 5. Driver and recording notes (cloud container)
- Godot 4.5.1 under `xvfb-run`, `--resolution 1920x1080 --write-movie run.avi --fixed-fps 60 --script scripts/driver.gd`.
- The driver boots main.tscn, freezes between steps, writes shot.png + state.json; only played frames are recorded.
- UI needs REAL input events (Tab, map, clicks): Input.parse_input_event, not action_press.
- After death the game reloads main: always re-resolve `current_scene`.
- `aim_nearest` ignores broken statues and dead enemies; add `aim_max_hp` to limit it to weak targets; in the
  boss ring use `aim_possessed` / `aim_star`.
- state.json `enemies` = the 12 nearest non-statue enemies (statues are under `arena`). Before this fix statues
  filled the list and hid scorpions/the squad.
- `boss.sh` logs every beat to `boss.log` (hp, boss hp, host, position, p2 move, nearest enemies) and saves
  `hits/beat<N>_hp<H>.png` whenever HP drops: read those after a death instead of guessing.
- `step.sh quit` sends the quit step and waits for Godot to exit (no state is written after a quit).
- state.json `spells` = the equipped spell names per slot (e.g. "Fire Ball Split Wide"); use it to confirm claims.
- `boss.sh` resets its own files (p2t, lockang, blocked, last) at the start of each run; older copies did not, so
  the phase-2 safe circle started half-closed on the next attempt.
- Recordings are big: ~4.8 GB for 285 s at 1080p. `timeline.jsonl` (video time, hp, pos, boss state per step)
  sits next to run.avi; use the `gameplay-clip` skill to cut clips.
- Quit with `{"quit":true}` to finalize the AVI; a killed Godot leaves no index (`ffmpeg -fflags +genpts` recovers it).
- Deleting untracked `*.import` files breaks preloads (blank grid, equip_panel.gd parse errors): re-run
  `--headless --import` before EVERY launch (another agent may have cleaned them). Never commit them.
- Several agents sharing one checkout: copy `scripts/` to `$GANGU_PLAY_DIR` and run the copies, so an edit to the
  repo scripts mid-run cannot break you ("unexpected EOF"). Only one Godot fits in memory: wait for `pgrep -f Godot`.
- Screen<->world: 1.667 screen px per world px at 1920x1080, player at screen center.
- Encode clips segment by segment (one big filter graph was OOM-killed); Discord limit 10 MB -> 960p, crf ~30.

## Attempt log
| Attempt | Result | Lesson |
|---|---|---|
| Runs 1-2 | died to Fishy / village ambush | upgrade first, avoid village, clear lines |
| Run 3 | reached boss, 13 HP, boss untouched | breaking statues is not damage; find the gold one |
| 1 (run 4) | phase 1 cleared, died at 1651 | stand behind the possessed statue; shoot the star |
| 2 (run 5) | died at 1210 | sidestepping does not dodge Spear Fan |
| 3 | 865 -> 457 | 15 deg fan dodge, keep >400 from Cleave, run from Skyfall |
| 4 | died at 152 | bombardment circle: stay inside it |
| 5 | died in phase 1 | scorpion next to the phase-1 spot |
| 6 | died at 1061 | variance; more DPS needed -> claimed Wide Split + Hover |
| 7 | **WIN** (26 HP left) | the full recipe above |
| Fresh-agent test 1-3 | 827, 2058, 1856 | west hosts: Desert squad + unreachable spot; NW scorpion near Statue11/12 |
| Fresh-agent test 4 | **WIN** (16 HP left) | fixed hazard list + stuck detection (now in boss.sh) |
| Verify run (host 01, N) | died in phase 1 | cause unknown (no hit logging yet); SW scorpion was missing from the avoid list |
| Haiku test 1 (host 11, NW) | died at 1961, phase 1 | same corner host; cause unknown (no hit logging yet -> added) |
| Haiku test 2 (host 01, N) | **WIN** (12 HP left) | cardinal host; won even without Wide Split |
| Tide swarm run (Haiku -> Opus, host 10, W) | **WIN** (72 HP left, ~14s fight) | Haiku: swarm parked on the host in phase 1; stopped mid phase 2 (its re-aim waited for a "boss" enemy that never exists); Opus took over and re-aimed every 2nd beat |
