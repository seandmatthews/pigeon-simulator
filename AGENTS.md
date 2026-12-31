# AGENTS.md

Instructions for working in this repo. [`VERIFICATION.md`](VERIFICATION.md) says how to
prove a change works.

**This file and VERIFICATION.md hold instructions, not history.** Measurements, dates,
rationale and "what landed" go in the ticket; how a check works goes in a comment beside
the check. Edit these two files only when an instruction changes, and replace text rather
than append to it. Keep each under 200 lines. This overrides any prompt that says to log
a feature here.

## The project

Pigeon Simulator: a third-person flight game in Godot 4.7, set in a true-scale Ames, Iowa.
Eat bread to survive, poop on visitors and their cars, win the town's favor.

- Design: [`docs/DESIGN.md`](docs/DESIGN.md) · Phases: [`docs/ROADMAP.md`](docs/ROADMAP.md)
- Work: [`docs/tickets/`](docs/tickets/README.md) · Owner playtests: [`docs/PLAYTEST.md`](docs/PLAYTEST.md)
- `ames/campaign` is the integration branch; every merge to `main` deploys to production by itself.

## Three hard rules

### 1. Godot runs on the basement box, never on this desktop

No window, no hidden session, no headless process, no editor. The local Godot binary and
the godot-mcp editor bridge belong to the owner. Go through the door, from the checkout
root in Git Bash:

| Command | Does |
| ------- | ---- |
| `python tests/tools/box.py sync` | ships the working tree (uncommitted edits included) to `~/lanes/<checkout>/` and imports it |
| `python tests/tools/box.py godot -- <args>` | syncs, then runs Godot there; `--no-sync` before `--` skips the sync |
| `python tests/tools/box.py run -- <command>` | runs anything else in the lane |
| `python tests/tools/box.py pull <path> [local]` | copies one file back |
| `python tests/tools/box.py gate <ref>` | runs all gates on a **pushed** ref |

- If the box is unreachable, say so and stop. A local run is never the fallback.
- `--local` on `pilot.py` is the owner's opt-in; pass it only when asked for that session.
- `run` with a POSIX path such as `/tmp/x` needs `MSYS_NO_PATHCONV=1` in front.
- The box is shared: stop your sessions, clean up your lanes, and never touch its
  `user://` data. Rendered runs take a GPU lock, so a leaked session blocks Gate 2.

### 2. Agents never make the game audible

Runs from source boot silent; exported builds boot with sound.

- Never pass `--sound` or set `PIGEON_SOUND=1`. Leave the existing mute guards in place.
- Before starting a run on the hosted build, tick Settings → Muted on the title screen,
  and untick it when you finish.
- Verify audio through `Sfx.played_counts`, bus flags and stream state. Anything that
  needs ears is an owner playtest line.

### 3. Protect the repo and the owner's accounts

- Never commit `.godot/`, `.env.deploy*`, `addons/godot_mcp/` or `.zcode/`. Do commit
  generated `*.import` and `*.uid` files.
- The GitHub repo is public. Check an asset's license allows redistribution before
  committing it, and log it in `assets/CREDITS.md`.
- No new addons without the owner's agreement.

## Where things are

```
scenes/ scripts/     one scene + script per gameplay entity, snake_case
scripts/game.gd      autoload: score, combo, favor, hunger, settings
scripts/main.gd      wires player, world and HUD; restart and win/lose flow
scripts/ames_world.gd   the world at runtime: loads chunks, mounts landmarks
scripts/ames_baker.gd   offline: data pack -> chunks
data/ames/           ames_core.json (data pack) and chunks/ (bake output)
tests/               sim harness, autoplay, capture recorder; tests/tools/ has the box + pilot CLIs
tools/               distill, bake, deploy, gate runner
docs/references/     research and ticket evidence
```

**World data is generated; never hand-edit `data/ames/`.** Change the generator, then run
`python -I tools/ames_distill.py` (survey → pack) and/or `--headless --path . --script
tools/bake_ames_chunks.gd` through `box.py godot` (pack → chunks). The bake writes in the
lane: tar `data/ames/chunks` there with `run`, `pull` the archive, unpack it here. After a
re-distill also `--script tools/bake_pack_cache.gd` the same way (pack → `ames_core.bin` and
web `ames_runtime.bin`) and `pull` both files. After any chunk bake, or a
change to a hero building's roof, run `res://tools/bake_chunk_records.tscn` through `box.py
godot` and `pull` `data/ames/chunk_records.bin`: web placement reads it. After adding a
landmark or moving its walls, run `res://tools/bake_landmark_footprints.tscn` the same way, `pull`
`tools/ames_landmark_footprints.json` and re-distill: it keeps trees out of the walls.

`city.gd` / `city.tscn` are the retired procedural city. `AmesWorld extends City` still
uses them as its interface; add nothing new there.

## Conventions

**GDScript** — tabs; snake_case files, functions and variables; PascalCase node names;
static types everywhere the language allows; `##` docs on scripts and non-obvious
functions. Reach nodes with `@onready var x := %UniqueName`, not paths into other
subtrees. Prefer child nodes and signals to inheritance. Game-wide state goes in the
existing autoloads; add another only if a ticket calls for it.

**Comments** say what the code does and why it must be so. Ticket history stays in the ticket.

**Input** — declare actions in `project.godot` and refer to them by name, never by
keycode. A new or changed action also updates the controls table in `README.md`.

**Physics** — set layer *and* mask deliberately on every body: 1 `world`, 2 `player`,
3 `npc`, 4 `vehicle`, 5 `pickup`, 6 `projectile`, 7 `flora` (solid to the bird only),
8 `water` and 9 `updraft` (triggers only the bird sees).

**Scenes** — keep `.tscn` files hand-editable: translations only; do rotations in `_ready()`.

**Meshes and colors** — wind triangles clockwise seen from outside (Godot's front face).
Shader and instance colors are linear; authored hex values are sRGB, so convert them.

**Tests** — assert behavior and invariants. Pin an exact count only when that number is
itself the requirement.

## Playing the game: the pilot harness

Sessions run on the box, are isolated by id, and can overlap.

If you have the `pigeon_*` tools (`tests/tools/pilot_mcp.py`), use those: one call presses, advances
the frozen world, and returns readings and a picture. Otherwise, or for anything they lack:

```bash
python tests/tools/pilot.py start --session <unique-id>      # syncs, boots the title screen
python tests/tools/pilot.py send  --session <id> '{"key":"Space","frames":2}'
python tests/tools/pilot.py wait  --session <id> --scene Main
python tests/tools/pilot.py send  --session <id> '{"action":"flap","frames":7}'
python tests/tools/pilot.py state --session <id>             # world state; `events --tail 20` for events
python tests/tools/pilot.py shot  --session <id>             # PNG lands in .captures/session_<id>/
python tests/tools/pilot.py fetch --session <id> --last 12   # newest frame PNGs
python tests/tools/pilot.py stop  --session <id>             # always
```

- Menus react to `key`, gameplay to `action`. Lines in one `send` start on the same tick.
- `start --images off` saves the box's disk; `--time-scale 0.1` runs in slow motion.
- For turn-based play send `{"pause":true}`, then queue actions **in the same send** as
  `{"step":30}`; `{"resume":true}` leaves. Keys sent while paused wait for the next step.
- The recorder's own `t_ms` is engine time, not wall time. Yaw 0 faces north (−Z).

Staging verbs, debug builds only. Each logs a `pilot_dev` event, or a refusal with a reason:

| Verb | Effect |
| ---- | ------ |
| `{"dev":"hunger_lock"}` / `hunger_unlock` / `hunger_refill` | stop, resume or refill the hunger clock |
| `{"dev":"teleport","x":0,"y":30,"z":0,"yaw_deg":180}` | move the bird, velocity zeroed |
| `{"dev":"freeze_traffic","on":true}` | hold every car |
| `{"dev":"spawn_car"}` | park a car near the bird; the event gives its position |
| `{"dev":"car_blinker","side":"left","on":true}` | force the nearest car's blinker |
| `{"dev":"call","node":"Game.hunger","method":"eat","args":[10.0]}` | call one method on one node; the result comes back as a `pilot_call_result` event |

`call` is deliberately fenced: no property writes, no chaining, no dispatch or teardown
methods. Don't loosen it without an owner ticket. The rules are documented in
`tests/capture_recorder.gd`, where new verbs also belong (`_execute_dev`).

## Tickets

One file per ticket in `docs/tickets/`, indexed in its `README.md`. Statuses: `proposed`,
`doing`, `done`, `blocked`, `superseded`. Keep the file and the index row in step.

1. Set the ticket to `doing`.
2. Implement it, with a sim scenario in `tests/sim_test.gd` for anything a machine can check.
3. Run the gates in `VERIFICATION.md` until green.
4. In the ticket: tick every criterion you proved, note tuned values and evidence. Say
   plainly what is unproven. A criterion that no longer applies is struck out with a
   reason, not left blank.
5. If the owner must judge something, add one line to `docs/PLAYTEST.md`.
6. Set it to `done` and commit.

**A ticket with unexplained empty boxes is not done.** One ticket per commit.

## Commits

Conventional Commits with the ticket ID: `feat(flight): stall behavior (T-001)`. Small and
focused; the subject line fits in 72 characters and details go in the body.
