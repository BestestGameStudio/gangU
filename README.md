# gangU

2D top-down arcade shooter (Brawlstars-like). Solo play and experimental [two-player overworld co-op](docs/plans/multiplayer.md) via Esc → Online co-op.
Spells only, no weapons. Solo-Leveling-style gates: a hub, an overworld full of dungeon
entrances, normal gates (retreat anytime) and red gates (clear-or-die).

Design decisions and their code locations: [ARCHITECTURE.md](ARCHITECTURE.md).
Contributor working agreements: [INSTINCT.md](INSTINCT.md). Agent notes: [CLAUDE.md](CLAUDE.md).

## Tech

- **Godot 4.5.1-stable** (exact version pinned - use this one) + **GDScript**
- Targets all non-mobile desktop platforms and **must run in the browser** (Web/HTML5 export)

## Repo layout

- `project.godot` - project config and the shared input actions.
- `export_presets.cfg` - Web export preset (see "Web export" below).
- `game/core/main.tscn` - main scene (Player + FollowCamera). `game/core/main.gd` mounts every
  run service in code (#512: `AreaLoader` mounts and swaps areas, `TravelService` owns
  fast/map travel, `MusicDirector` owns all music): overworld with outdoor hub services
  (`game/world/overworld.tscn`) <-> dungeons (`game/world/dungeon_*.tscn`).
- `game/` - production scripts grouped by feature, with their scenes alongside them.
- `tests/<feature>/` - existing core harnesses; `tests/support/` holds shared fixtures.
- `data/` - data: spells, enemies, rewards, terrain maps and palettes, gate offering.
- `assets/` - art and audio.
- `tools/showcase/` - scripted gameplay recordings; `tools/sprites/` - sprite packing tools.
- `.github/workflows/` - web build/deploy, the test gate and the Claude agent jobs (ARCHITECTURE.md D20).
- `build/` - local export output, git-ignored.

## Controls

| Input                     | Action                                   |
|---------------------------|------------------------------------------|
| W / A / S / D             | Move (`move_up/left/down/right`)         |
| LMB, RMB, Q, E, R, F      | Cast the spell in slots 1-6              |
| Space                     | Cast the equipped spell (`cast`)         |
| Shift                     | Dash (`dash`)                            |
| Tab                       | Equip / upgrade panel (does not pause)   |
| M                         | Map                                      |
| Esc                       | Settings                                 |

The movement, `cast` and `dash` actions live in `project.godot`; the slot keys are registered
at runtime by `game/spells/spell_caster.gd`. Manual aim only, no aim assist; keyboard + mouse,
trackpad friendly.

**Web export contract:**

- Preset name: `Web`, output: `build/web/index.html`
- **Thread support OFF** (`variant/thread_support=false`) so the build runs on plain static
  hosting (e.g. GitHub Pages) without COOP/COEP headers. Keep it off unless hosting changes.
- Renderer: `gl_compatibility` (required for broad WebGL2 browser support).

## Setup

1. Install Godot 4.5.1-stable (standard, not .NET): https://godotengine.org/download/archive/4.5.1-stable/
2. Install the matching export templates: in the editor, Editor > Manage Export Templates > Download and Install.
3. Open the project: Project > Import, select this repo's `project.godot`.

## Run (editor)

Open the project and press F5. The game starts beside the shop, spell directory and bestiary in the overworld plains.
Walk south to the beach, or head inland toward the abandoned village and northern desert.

## Web export (headless/CI)

```bash
godot --headless --path . --import
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
```

Every push to `main` builds and deploys this to GitHub Pages (`.github/workflows/deploy.yml`);
pull requests get a build-only run.

## Web export (editor)

Project > Export > select the `Web` preset > Export Project to `build/web/index.html`.

## Test the browser build locally

```bash
cd build/web && python3 -m http.server 8123
# open http://localhost:8123/
```

The game must load into the hub with no console errors.

## Testing

Harnesses are `tests/<feature>/test*.gd` scripts that `extend SceneTree`. The suite is deliberately small:
core contracts only (runner/uid hygiene, run state, collision layers, spawn and dungeon data, damage and
on-hit, stats, enemies, spells and progression, shop/currency/relics/rewards, boot and area travel,
death reset, objectives, terrain generation/motion/pathing, save compatibility). Extend the harness that
owns a system instead of adding a per-issue one. A harness passes when its process exits 0 with no script diagnostics.

Run them with the runner. It runs each harness in its own `--headless --fixed-fps 60` process, in
parallel, with a per-test timeout, then prints a summary. It exits 1 if any harness fails, times out
or reports a script error or fails to load:

```bash
godot --headless --path . --script res://tools/run_tests.gd -- terrain mustache   # name filters (substring, any match)
godot --headless --path . --script res://tools/run_tests.gd -- test348 -j 4 --timeout 120
godot --headless --path . --script res://tools/run_tests.gd -- --list            # show what would run
```

Every `.gd` script needs its `.gd.uid` committed next to it (generate it with Godot 4.5.1, e.g.
`godot --headless --path . --import`). `tests/unit/test519_uid_files.gd` fails on a tracked `.gd`
without a tracked `.uid`, or on an orphan `.uid`.

- While iterating locally, pass a filter for the area you changed. The `Tests` workflow
  (`.github/workflows/tests.yml`) runs the whole suite on every pull request and on every push to `main`.
- One harness by hand: `godot --headless --fixed-fps 60 --path . --script res://tests/<feature>/testNNN_topic.gd`.
