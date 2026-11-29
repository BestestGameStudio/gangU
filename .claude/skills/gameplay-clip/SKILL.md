---
name: gameplay-clip
description: Turn a gangU play-driver recording (run.avi from the play-gangu skill) into shareable clips and screenshots - find the boss fight, phase 2, the kill or deaths by timestamp, cut and compress under Discord's 10 MB limit, grab stills, and (only when asked) post to Discord. Use when asked to capture, cut, record, share or post a gameplay run, a boss fight or "the best attempt".
---

# Capture and share a gameplay recording

Works on the AVI the `play-gangu` driver writes (`$GANGU_PLAY_DIR/run.avi`, 1920x1080, 60 fps, only played
frames, so video time != wall-clock time). For the scripted showcase video use the `showcase-video` skill instead.
Scripts live in `.claude/skills/gameplay-clip/scripts/`; ffmpeg is preinstalled.

## 1. Make sure the recording is finalized
- Stop the game with a `{"quit":true}` step (`play-gangu/scripts/step.sh '{"quit":true}'`) and wait for Godot to
  exit. Only then is the AVI index written.
- A killed or still-running Godot leaves an unindexed AVI: re-encode with `ffmpeg -fflags +genpts -i run.avi ...`
  to recover it, and expect seeking to be slow.
- Rename the file right away (`mv run.avi run_<name>.avi`): the next launch overwrites `run.avi`.
- Recordings are big (6 GB for ~6 min) and live in scratch space only: never commit them.

## 2. Find the moments
```bash
python3 .claude/skills/gameplay-clip/scripts/moments.py $GANGU_PLAY_DIR/timeline.jsonl
```
The driver appends one line per step to `timeline.jsonl` (`video_s`, hp, boss_hp, arena_state). `moments.py`
prints the video timestamps of: boss fight start, phase 2 start, BOSS KILLED, player deaths and fight resets.
The timeline resets only if you delete it; delete it before a new recording so times match the new run.avi.
Fight time starts at the end of the step that crosses the seal; speedruns keep that step short (0.08 s).
The timeline can drift a few seconds from the video (seen: ~3s in one run, exact in another), so always
confirm with a contact sheet around the moment and pad cuts by a few seconds.

No timeline (older recordings)? Make contact sheets and look at them:
```bash
.claude/skills/gameplay-clip/scripts/contact.sh run.avi 300 40 2 sheet.png   # 40s from 300s, a frame every 2s
```
Signs to look for: boss bar text at the top ("SUNBOUND SOVEREIGN 2400/2400" = phase 1, "PHASE 2 · THE SOVEREIGN
AWAKENS"), red spear lanes, the boss bar disappearing = kill, "YOU DIED" = death.

## 3. Cut the clip
```bash
.claude/skills/gameplay-clip/scripts/clip.sh run.avi boss_win.mp4 326-382            # one segment
.claude/skills/gameplay-clip/scripts/clip.sh run.avi highlight.mp4 45-60 117-142     # several, joined
```
- Each segment is encoded on its own (one big filter graph over a multi-GB AVI got OOM-killed), then joined and
  re-encoded at 960p with rising CRF until the file is under 9.5 MB. `WIDTH=640` or a shorter cut if it still fails.
- Good boss clip: ~10s before "boss fight starts" through ~3s after "BOSS KILLED" (about 45-60s).
- Verify before sharing: make a contact sheet of the MP4 and look at it (not black, right moments).

## 4. Screenshots
```bash
.claude/skills/gameplay-clip/scripts/stills.sh run.avi boss 343 362 378
```
Pick: phase 1 with the red lanes, phase 2 mid-fight, and the moment right after the kill. Read each PNG before
posting it.

## 5. Post (only when the user asks)
```bash
.claude/skills/gameplay-clip/scripts/post_discord.sh "message" boss_win.mp4 boss_343.png boss_362.png
```
- Uses the bot token in env var `bot_token` (never print it); channel defaults to #bestestgamestudio
  (`DISCORD_CHANNEL_ID` overrides). Up to 10 files, each under 10 MB.
- In the message say how it was played (real keyboard + mouse input via the driver, no cheats, the driver reads
  only what is on screen) and any recording-only quirks. Don't claim more than the footage shows.
- Report the posted message id to the user.
