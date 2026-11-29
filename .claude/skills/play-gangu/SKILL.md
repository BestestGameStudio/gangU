---
name: play-gangu
description: Play gangU like a human player (keyboard + mouse input, no cheats) in a headless cloud session, record the run, and keep improving across sessions. Use when asked to play the game, beat a boss (e.g. the desert Sunbound Sovereign), record "real" gameplay, or resume earlier play attempts.
---

# Play gangU (human-style runs)

Read `learnings.md` in this folder FIRST. It is a playbook: spell leveling (section 1), controls and general
tricks (2), the route and what to avoid (3), the full Sunbound Sovereign recipe with a per-move dodge table (4),
driver notes (5) and an attempt log. Update it after every attempt (keep it a playbook: fix wrong advice in
place, add the attempt to the log).

## Fast path to the desert boss win
1. Launch the game (Setup below), then `scripts/opening.sh`: kills the 3 opening imps, claims Split Shot +
   Mana Volley (+ Wide Split / Hover when ready), closes the panel and checks the equipped spell names
   (exit 1 = a claim failed: open Tab and claim by hand, confirm in shot.png).
2. `scripts/route.sh`: east route around the village and terraces, kills trailing imps, ends on the seal
   (the fight starts).
3. `scripts/boss.sh 170 1 350` IN THE BACKGROUND: each beat is ~10s of wall time (~25 min for 170 beats), e.g.
   `nohup scripts/boss.sh 170 1 350 > $GANGU_PLAY_DIR/boss.out 2>&1 &`, then poll `tail -3 $GANGU_PLAY_DIR/boss.out`
   every few minutes. Phase 1 behind the gold (possessed) statue + purple-star intercepts, phase 2 per-move dodges
   inside the shrinking sandstorm circle; avoids the 4 corner scorpions and the Desert squad.
   **Stronger option:** max Water Shot to Tide first (learnings.md section 1, ~30s of game time on the bandit),
   then run `scripts/boss_tide.sh 170 1 350` instead: same fight plus the Tide swarm parked on the possessed
   statue, fired at the purple star, and re-aimed at the general every 2nd beat (fight took ~14s of game time).
   **Speedrun (record 9.1 s seal -> kill):** opening.sh -> water.sh -> route_speed.sh -> approach.sh -> speed.sh
   with the record settings (learnings.md section 6).
4. On the kill boss.sh stops and walks out east ((1350,-960) -> (1700,-960) -> (1980,-600)): scorpions chase you.
5. If you die: read `$GANGU_PLAY_DIR/boss.log` and the `hits/*.png` screenshots to see what hit you, wait ~5s for
   the respawn, then `opening.sh` (claims Wide Split / Hover, unlocked during the fight), `route.sh`, `boss.sh`.
   Each boss.sh run starts clean.
6. Expect 1-4 attempts; the first possessed statue matters (see learnings.md section 4).
7. Quit with `scripts/step.sh quit` (waits for Godot to exit so run.avi is finalized).

This is not the scripted showcase (`showcase-video` skill): nothing is teleported or buffed. The game boots
`main.tscn` normally and is driven only through input actions, real key/mouse events and a warped mouse.

## Setup (cloud container, ~2 min)
```bash
export GANGU_PLAY_DIR=/tmp/gangu-play; mkdir -p $GANGU_PLAY_DIR
cd $GANGU_PLAY_DIR && curl -sL -o g.zip https://github.com/godotengine/godot/releases/download/4.5.1-stable/Godot_v4.5.1-stable_linux.x86_64.zip && unzip -oq g.zip
G=$GANGU_PLAY_DIR/Godot_v4.5.1-stable_linux.x86_64
cd <repo> && $G --headless --path . --import          # generates .import files: NEVER commit them, delete them when done
# run --import before EVERY launch (another session may have deleted the .import files);
# if other agents share this checkout, copy scripts/ into $GANGU_PLAY_DIR and run the copies
```
Launch (frozen between steps; only played frames are recorded):
```bash
nohup xvfb-run -a -s "-screen 0 1920x1080x24" $G --path . --resolution 1920x1080 \
  --write-movie $GANGU_PLAY_DIR/run.avi --fixed-fps 60 --script .claude/skills/play-gangu/scripts/driver.gd \
  > $GANGU_PLAY_DIR/godot.log 2>&1 &
```

## Driving
- `scripts/step.sh '<json>'` sends one step and prints hp/pos/nearby enemies (and arena info in the boss ring).
  Then Read `$GANGU_PLAY_DIR/shot.png` to see the screen. Step fields:
  `secs`, `goto:[x,y]` (world) or `move:[dx,dy]`, `aim:[x,y]` | `aim_nearest` | `aim_possessed` | `aim_star`,
  `hold:["spell_slot_1",...]`, `tap:["dash"]`, `events:[{"key":"Tab"},{"click":[sx,sy]},{"keydown":"Ctrl"},{"keyup":"Ctrl"}]`,
  `aim_max_hp:N` (with aim_nearest: only targets with HP <= N), `dodge:true` (sidestep out of marked spear lanes
  right before they fire), `quit:true` (finalizes the AVI).
- `scripts/opening.sh`, `scripts/route.sh`: the opening + upgrades and the route to the seal (see Fast path).
- `scripts/water.sh`, `route_speed.sh`, `approach.sh`, `speed.sh` (+`speed.py`): the speedrun chain (learnings section 6).
- `scripts/boss_tide.sh N LOW R`: boss.sh plus the Tide swarm (Water Shot must be maxed). `P2T=<s>` restarts mid phase 2.
- `scripts/boss.sh N LOW R`: the Sunbound Sovereign fight loop (phase 1 behind the possessed statue + star
  intercepts, phase 2 per-move dodges inside the shrinking bombardment circle). Run it from the seal.
- An open Tab panel blocks all casting: close it (Tab again) before fighting or casting for unlocks.
- The cursor is clamped to the window: aims beyond ~576 px horizontally / ~324 px vertically land at the screen edge.
- Panel clicks (1920x1080): slots LMB (450,217), RMB (450,281), Q (450,344); upgrade cards (852,610), (1162,610).
  A card click sometimes needs a second click; confirm with a screenshot.

## Recording and sharing
- Quit with `{"quit":true}` so the AVI is finalized (a killed Godot leaves no index; `ffmpeg -fflags +genpts` recovers it).
- Encode segments one at a time (`-ss/-t` per segment, then concat): one big filter graph got OOM-killed.
- Discord uploads: keep files under 10 MB (960p, crf ~30). Posting used the bot token in env var `bot_token`
  to channel #bestestgamestudio (`1270770472841248789`), only when the user asked.

## Ground rules
- No cheats or state edits; reading arena state only mirrors what is drawn on screen (gold tint, red lanes,
  the AIM LOCKED tell). Say so when you post.
- Never commit `.import` files, videos or `.godot/`.

## Recording -> clip
The driver also appends a `timeline.jsonl` (video timestamp per step) next to the recording. To cut, compress,
screenshot or post a run, use the `gameplay-clip` skill.
