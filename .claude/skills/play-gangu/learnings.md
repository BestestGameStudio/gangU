# gangU play learnings

## Status (resume here)
- The desert boss **Sunbound Sovereign (2400 HP) is beaten**: attempt 7 took it 2400 -> 0 with 26 HP left,
  using `scripts/boss.sh` as committed. Earlier attempts died at 1651, 1210, 457, 152 and 1061 HP left.
- Fastest reliable run: opening upgrades (sections 1-2) -> east route (section 3) -> seal -> `boss.sh` (section 4).
- Open ideas: max Water Shot (Reservoir needs Ctrl releases, Tide after that); explore other areas/bosses.

## 1. Leveling up spells
Upgrades unlock by USING the spell, then must be CLAIMED: Tab -> click the spell's slot -> click the unlocked
card (sometimes needs a second click). A green arrow on a slot icon = an upgrade is ready but unclaimed.
Upgrades survive death (they belong to the run), so claim them as soon as they unlock.

| Spell (slot) | Base | Upgrade 1 | Upgrade 2 | Upgrade 3 |
|---|---|---|---|---|
| Fire Ball (LMB) | 25 dmg, 1.2s, 420 range | **Split Shot**: 3 fireballs. Unlock: 10 casts | **Wide Split**: 5 fireballs x 20 dmg (100 per cast). Unlock: 15 more casts | none shown |
| Mana Shot (RMB) | 6 dmg | **Mana Volley**: 3 shots, 0.5s cd, 560 range. Unlock: casts (~10) | no further upgrades | |
| Water Shot (Q) | 12 dmg, 0.5s, 1280 range; press Q again mid-flight to redirect toward the cursor | **Hover**: shots stop at the aim point for 2s (up to 3), Ctrl+Q launches them. Unlock: 5 REDIRECTED hits | "Hit one enemy with all 3 hovering shots within 0.15s" (park 3, then Ctrl+Q). The spell directory calls this Reservoir | Tide (directory: 20 casts) |
| Hook Shot (E) | dropped by the bandit west of spawn; auto-equips to E | | | |

Tricks:
- **Opening (0 damage, ~13s):** stand at spawn and hold LMB+RMB+Q at the 3 imps that run at you. They die and
  Fire Ball + Mana Shot both reach their first unlock. Claim both before moving on.
- **Wide Split** unlocks naturally during the first boss attempt (lots of casts). Claim it after the first death
  if you did not have it yet; it is the biggest damage jump.
- **Redirect practice for Hover:** fire Q off to the side of the bandit, release, then press Q again ~0.25s later
  with the cursor on the target. Shooting the boss's purple star seems to count too (Hover unlocked during boss attempts).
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
- East route: (1263,1100) -> (1950,1110) -> (1980,300) -> (1980,-200) -> (1650,-550). Kill the 1-2 imps that
  trail you at the desert edge before entering the ring.
- **Scorpions (500 HP)** sit just outside the ring (SE ~(978,-558), N ~(978,-1362)). They hit for 25-40, their shell
  blocks normal shots, and when they burrow it is an ambush, not a safe window. Don't fight them, don't idle near them.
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
- If that spot is within 300px of a scorpion, stand behind the nearest statue that is clear of scorpions instead.
- **The purple star**: after 1-5 volleys the possession flies to another statue as a purple star
  ("INTERCEPT THE PURPLE STAR"). Shoot it with anything (or touch it, 16 dmg): it flies back, its origin is
  re-possessed AND STUNNED -> free damage. Mana Volley at the star is the easiest intercept.

### Phase 2 (1800 -> 0): THE SOVEREIGN AWAKENS
The general moves and attacks for 18. Each move shows TRACKING -> AIM LOCKED -> RELEASE -> RECOVERING at the top.
Dodge on AIM LOCKED, keep firing the rest of the time. Orbit at ~350px (inside Fire Ball's 420 range).

| Move | What it is | Dodge that worked |
|---|---|---|
| Spear Fan | 19 spears, 10 deg apart, over +-90 deg from the locked aim | step to **15 deg off** the locked aim at >=500px and **stand still** (backing straight away keeps you on the middle ray; a 30 deg sidestep lands on a ray) |
| Frontal Cleave | sector, reach 245px, wide | be >400px away |
| Triple Dash / Shield Rush | charges along the locked line (hit radius 56) | hard sidestep 200px+ |
| Spear Throw | single aimed spear | sidestep |
| Skyfall | jumps and lands where you stood at lock | long diagonal run away (sideways AND outward) |
| Shield Plant | plants a shield that regenerates the general ("SHIELD REGENERATING") | keep up damage |

- **Sandstorm bombardment**: from the start of phase 2 a safe circle shrinks from r=500 to r=88 around the arena
  CENTER over ~45s; outside it you take 12 per pulse. Late in the fight stay near the center. Ignoring it killed
  the 152-HP-left attempt.
- After the kill, **leave the ring**: a scorpion walked into the empty arena and killed the idle player.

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
- `aim_nearest` ignores broken statues and dead enemies; in the boss ring use `aim_possessed` / `aim_star`.
- Quit with `{"quit":true}` to finalize the AVI; a killed Godot leaves no index (`ffmpeg -fflags +genpts` recovers it).
- Deleting untracked `*.import` files breaks preloads: re-run `--headless --import` before playing. Never commit them.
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
