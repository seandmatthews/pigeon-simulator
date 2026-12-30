# VERIFICATION.md

How to prove a change works. Everything runs on the basement box through
`tests/tools/box.py` (see "Three hard rules" in [`AGENTS.md`](AGENTS.md)). If the box is
unreachable there is no verdict: say so, don't run locally.

This file does not list individual checks. The scenarios and their comments in
`tests/sim_test.gd` are that list.

## Which gates to run

| You changed | Run |
| ----------- | --- |
| Docs only | nothing; check your links |
| Any script, scene, data or project setting | Gates 1 and 1b |
| Gameplay, rendering or anything per-frame | Gates 1, 1b and 2 |
| Export preset, web shell, display/rendering settings, streaming | all of the above + Web export |
| What the town looks like | also shoot it with the landmark camera (Gate 3) |
| Look, feel or sound | also add a line to [`docs/PLAYTEST.md`](docs/PLAYTEST.md) |

While iterating, run gates on your working tree with the commands below; for Gate 1b,
`python tests/tools/sim_shards.py` runs the same scenarios in parallel in a few minutes
(`--only takeoff,stall` for a few of them). Don't run it beside a gate. Before calling a
ticket done, push the branch and run all three in one go:

```bash
python tests/tools/box.py gate <branch-or-sha>      # --skip-gate2 for 1 + 1b only
```

It ends with `GATE-BOX RESULT: PASS|FAIL|INCOMPLETE`. Check the `tested sha=` line is the
commit you meant. Exit 2 (could not fetch or stage) and exit 3 (GPU busy) are **no
verdict**, not failures.

## Gate 1: import and boot

```bash
python tests/tools/box.py godot -- --headless --path . --import
python tests/tools/box.py godot -- --headless --path . --quit-after 120
```

**Pass:** both exit 0 with no `ERROR`, `SCRIPT ERROR` or `Parse Error` lines, apart from
the one known issue below.

## Gate 1b: sim harness

```bash
python tests/tools/box.py godot -- --headless --fixed-fps 60 --path . res://tests/sim_test.tscn
```

**Pass:** exit 0, no `SIM FAIL`, and no `SCRIPT ERROR` or unannounced `ERROR` in the log.

It is deterministic, so treat a failure as a regression. The exceptions are the checks that
measure real time, listed as `WALL_CLOCK` in `tests/tools/sim_shards.py`: rerun one of those
once on an idle box before believing it. For trajectory traces, set `SIM_DEBUG=1` on the box side:

```bash
python tests/tools/box.py run -- env SIM_DEBUG=1 '$HOME/bin/Godot_v4.7.2-stable_linux.x86_64' \
    --headless --fixed-fps 60 --path . res://tests/sim_test.tscn
```

**Adding a scenario:** write `_scenario_<name>()` in `tests/sim_test.gd`, register it with
the others in the run list, and comment what it proves. Confirm it fails without your
change. If it provokes an engine error on purpose, call `_expect_error("part of its text")`
first. Never loosen an existing assertion to get green; if the requirement changed, say
so in the ticket.

## Gate 2: autoplay

A scripted pilot plays the real game, rendered: cruise, dive, poop, land, eat, starve, restart.

```bash
python tests/tools/box.py godot -- --path . --rendering-method gl_compatibility \
    --rendering-driver opengl3 --audio-driver Dummy res://tests/autoplay.tscn
```

**Pass:** exit 0, `AUTOPLAY DONE ok=true`, no `SCRIPT ERROR` or `ERROR`, and at least
**30 fps**, both on average (`fps=`) and in the slowest second of flight (`fps_low=`). Each
second under 30 is logged as `AUTOPLAY SLOW` with its place.
Only `box.py gate` enforces the frame rate and wakes the box's display first; a sleeping
display reads about 1 fps and means nothing. Never lower the floor (`GATE2_FPS_MIN`) to pass.

Screenshots are written on the box under `.godot/autoplay/`; `pull` them and look at them.

## Gate 3: playtest

Play what you changed with the pilot harness (AGENTS.md) and look at the screenshots.

The sim harness cannot see, and Godot reports nothing when a mesh or a tint silently goes
missing. So after a change to the town's look, shoot the views it touches and compare them
with photographs of the real place:

```bash
python tests/tools/landmark_shots.py campanile hilton    # by name prefix; --list shows all
```

It prints the path of a contact sheet. Add a view for a new landmark to
`tests/tools/landmark_shots.json`.

After a change to water, ground layers or their depth, run the flicker check: it counts
blinking pixels from seven fixed views (the command is at the top of
`tests/tools/flicker_probe.gd`).

What needs the owner's eyes, ears or thumbs goes in [`docs/PLAYTEST.md`](docs/PLAYTEST.md)
as one line. Report it as pending; never as passed.

## Web export

The web build is single-threaded (**Thread Support off** in `export_presets.cfg`) because
iOS Safari needs that, and it renders with GL Compatibility. The loader page is
`tools/web-shell/index.html`; the game drives it through `window.pigeonReady()` and
`window.pigeonLoading()`.

**A merge to `main` deploys itself.** The box notices within a minute, runs the full gate, and
publishes on a pass (`tools/auto-deploy.sh`). Merge to `main` only when the owner asks. See what it
did, or stop it, with `ssh -i ~/.ssh/basement_box sean@192.168.1.247 'auto-deploy/auto-deploy.sh status'`
(or `off`, `install`). After changing that script, run its `install` on the box again.

`tools/deploy-web.sh` builds, uploads, publishes and verifies. Run from this desktop it exports
with the desktop's Godot, so **only the owner runs it here**. It refuses production unless the
checkout is pushed `main` with a full `box.py gate main` pass on record; the testing site takes
any branch.

```bash
DEPLOY_ENV_FILE="$PWD/.env.deploy.testing" bash tools/deploy-web.sh   # /pigeon-simulator/testing/
bash tools/deploy-web.sh                                              # production by hand, from main only
```

**Pass:** `build/web/` has `index.html`, `.js`, `.wasm` and `.pck`;
`grep -c SharedArrayBuffer build/web/index.wasm` prints 0; and the hosted page boots into
a run in a real browser (mute it first).

## Known issues

- **`addons/godot_mcp/` is required but untracked.** An autoload in `project.godot`
  points at it, so a fresh checkout fails Gate 1 with `mcp_runtime_probe.gd … File not
  found`. Copy the folder, writable, from a checkout that has it.
- With that addon present, `--import` prints one accepted line: `ERROR: N resources still
  in use at exit`.
- `--check-only` cannot compile scripts that name an autoload. Don't use it as a check.

## The gate box

Ubuntu, `sean@192.168.1.247`, key `~/.ssh/basement_box`. Godot is at
`~/bin/Godot_v4.7.2-stable_linux.x86_64`, and `pigeon-xorg.service` provides the hardware
GL display `:98`. Its GPU (Intel HD 530) is the performance target. Runner logs are in
`~/gate-runs/`.

Packages for a rebuild: `python3 xvfb xdotool x11-apps imagemagick xserver-xorg-core
x11-xserver-utils`. After changing the door itself, run `python tests/tools/box.py selftest`.
