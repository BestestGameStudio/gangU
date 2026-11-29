# gangU play learnings

## Status (resume here)
- Goal: beat the desert boss Sunbound Sovereign (2400 HP) with human-style play.
- BEATEN on attempt 7 (run 5): boss 2400 -> 0 with 26 HP left, using exactly the boss.sh in scripts/.
  Earlier best before the fixes: 152/2400 (died to the phase-2 bombardment outside the safe circle).
- After the kill a scorpion walked into the empty arena and killed the idle player: leave the ring right away.
  Other attempts: 1651, 1210, 865 -> 457, 1061. Phase 1 is reliably cleared without breaking a statue.
- Fixes added after the best attempt: stay inside the shrinking safe circle in phase 2 (boss.sh tracks it),
  pick a phase-1 spot >300px from scorpions, Fire Ball Wide Split (x5) + Water Hover claimed for more DPS.
- Next ideas: claim Wide Split before the first boss attempt; in phase 2 keep the fight near the arena center
  early so the closing circle never forces you next to the general; maybe max Water Shot (Ctrl releases).


## Setup that works (cloud container)
- Godot 4.5.1 under `xvfb-run`, `--resolution 1920x1080 --write-movie run.avi --fixed-fps 60 --script scripts/driver.gd`.
- Driver: boots main.tscn, steps = hold actions / steer to a world point / warp mouse; freezes between steps and
  writes shot.png + state.json (hp, pos, enemies, area). Only played frames are recorded.
- UI needs REAL input events (Tab panel, map, clicks): use Input.parse_input_event, not action_press.
- After death the game reloads main: re-resolve `current_scene`, never cache the scene node.
- Godot is killed => AVI header not finalized; `ffmpeg -fflags +genpts -i run.avi` still recovers it.
- Deleting untracked `*.import` files breaks preloads: re-run `--headless --import` before playing.
- Screen<->world: 1920 px window = 1152 world px => 1.667 screen px per world px, player at screen center.

## Controls
- WASD move, Shift dash, LMB/RMB/Q/E/R cast slots 1-5, Space = equipped spell, hold = charge (some spells),
  Ctrl + cast = alternate (Water Shot: redirects shots in flight), Tab = spells/upgrades (no pause!), M = map.

## Strategy
- UPGRADE FIRST. Upgrades unlock by cast count (Fire Ball: 10 casts -> Split Shot x3; Mana Shot -> Mana Volley x3,
  0.5s cd, 560 range). Spam all 3 spells at the opening imps: kills them AND unlocks both upgrades in ~13s at 0 damage.
  Then Tab -> click the spell -> click the unlocked card. Re-check the slot icons: green arrow = still unclaimed.
- Tab panel does not pause: only open it with no enemies near.
- Trees and props block projectiles. Fishy hid behind a tree and ate ~10 volleys. Always get a clear line first.
- Fishy hooks/pulls you in about every 2s; fight it from ~300px with a clear line, dash out after each pull.
- Bandit drops a "Hook Shot" pickup.
- Abandoned Village (north of spawn, ~x 0..700, y 300..700) triggers an AMBUSH of 6+ imps: avoid it.
- Terraces (raised grass plateaus NE of spawn) only open at gaps; their ledges block you. Go around on the far
  east: (1263,1100) -> (1950,1110) -> (1980,0) -> desert.
- Desert boss = Sunbound Sanctum statue circle, center ~(576,-960). "Approach the seal" in the middle to start.
- Desert scorpions (500 HP) hit hard (~40 per hit) and shrug off fireballs. Do not stand still near them; never
  aim at a fixed point (they move) - use aim_nearest. Clear or lose them BEFORE touching the seal.
- Scorpions BURROW (invisible) - it is an AMBUSH, not a safe window: they surface under you and hit hard. Died running past burrowed ones at 60 HP. Approach the desert at full HP, keep moving, never path over where they burrowed.
- Death keeps spell upgrades (unlocked this run); world enemies respawn, you restart at spawn with 100 HP.
- Water Shot chain (strongest when maxed): Hover needs 5 REDIRECTED hits (fire Q off-target, release, press Q again
  with cursor on enemy ~0.25s later), then Reservoir (15 casts), Tide (20 casts). Fire Ball: Split (10) -> Wide split (15).
  Mana Shot -> Mana Volley (no further upgrades). Practice redirects on the bandit from ~400px east (clear line).
- Hover (Water) -> next needs all 3 hovering shots to hit ONE enemy within 0.15s: park 3 shots around a target,
  then hold Ctrl + Q to release them together. Driver now supports {"keydown":"Ctrl"} / {"keyup":"Ctrl"} (next run).
- Bandit's Hook Shot is auto-equipped to E when picked up.

## Sunbound Sovereign (desert boss, 2400 HP) - attempt 1 notes
- Reach it via the east route; slip between the two scorpions (one SE of ring at ~(978,-558), one N at ~(978,-1362))
  entering from the east at ~(1350,-1030), then go straight to the seal at (576,-960). Standing on the seal starts it.
- 12 statues on the ring throw spears every ~1.5s along RED MARKED LANES ("Next spears in X s - dodge the marked
  paths"). Spear = 10 dmg. Lane intersections are death; look at the lanes and stand in a gap, then STAND STILL
  through the volley. Blind circle-strafing cost 50 HP in ~10s; reading the lanes and parking in a gap cost 0.
- Only the POSSESSED statue damages the boss (and the first hit stuns it). Other statues just break (90 HP) and
  do NOT lower the boss bar. Breaking statues is not progress - don't waste the opening on them.
- aim_nearest is BAD here: broken statues stay in the enemies group (hp 0) and soak the aim. Aim manually.
- Still unsolved: a reliable tell for which statue is possessed (purple glow was not it / or it had moved).
  Next time: watch the statue that does NOT throw with the others, or check the arena's possession star visual.
- Enter at FULL HP with Water maxed (user tip: maxed Water Shot is very strong).
- CORRECTION (user hint + code): do NOT break statues. Each broken statue buffs phase 2 (damage, speed, heals it).
- The PURPLE STAR/ORB: after 1-5 volleys the possession flies to another statue as a purple star
  ("INTERCEPT THE PURPLE STAR"). Shoot it (any projectile) or touch it (16 dmg) -> it returns to its origin,
  which is re-possessed AND STUNNED -> free damage window. Parked Hover water shots in its path intercept too.
- Possessed statue = warm gold tint. First hit on it stuns once per host. Phase 2 starts at 75% boss HP (1800).
- Spears only aim at you if a statue SEES you (150 deg inward cone, within 60% of ring radius). Center is unwatched.

## Attempt 2 (run 4): phase 1 CLEARED, died in phase 2 at 1651/2400
- Phase 1 recipe that worked: stand in the outer band directly BEHIND the possessed statue
  (center + dir*505; statues sit at 0.75*arena radius ~413, player can go to ~R 551). No lane reaches there and
  no statue sees you. Point-blank fire all 3 spells at the gold statue. When the purple star launches, shoot it
  (it comes straight back + stun). 2400 -> 1797 with 0 damage taken there (vs 70 dmg standing at the center).
- Phase 2 (THE SOVEREIGN AWAKENS): general moves, attacks deal 18. Moves: Spear Fan, Triple Dash, Frontal Cleave,
  Skyfall, Shield Rush, Spear Throw, Shield Plant; tells TRACKING -> AIM LOCKED -> RELEASE -> RECOVERING (top text).
  Spear Fan = radial fan from the general; gaps widen with distance. Orbiting at 450px avoided it but Fire Ball
  (420 range) cannot reach -> too little DPS (~30/s). Need: stand ~350, sidestep on AIM LOCKED, unload on RECOVERING.
- Enter phase 2 with HP to spare: in phase 1 never stand in the interior.

## Attempts 3-4 (run 5): boss down to 865, 457, then 152/2400
- Phase-2 dodges that work (driver shows move + AIM LOCKED): Spear Fan (19 rays, 10 deg apart, +-90 deg) -> step to
  15 deg off the locked aim at >=500px and hold still; Frontal Cleave reach 245 -> stay >400; Triple Dash / Shield Rush
  / Spear Throw -> hard sidestep 200+; Skyfall lands where you stood at lock -> long diagonal run away.
- Phase 1: stand ~530 from center behind the possessed statue (at 505 the spears aimed AT the statue clip you).
- PHASE 2 BOMBARDMENT: after the start a sand circle shrinks from r=500 to r=88 at the arena CENTER over ~45s;
  outside it you take 12 per pulse. Late fight = stay near the center, inside the circle. (Killed me at 152 HP left.)
- Scorpions sit right outside the ring (SE ~(978,-558), N ~(978,-1362)) and kill you if you stand behind a nearby statue in phase 1: pick the nearest statue spot >300px from any scorpion.
