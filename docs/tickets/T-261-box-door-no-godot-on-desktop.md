# T-261 — No Godot on the owner's desktop: the box door (working-tree sync, remote Godot, remote pilot sessions, the Gate 2 GPU lock)

- **Status:** doing · **Category:** dev-tooling · **Value (1-5):** 5 · **Risk (1-5):**
  2
- **Depends on:** T-213 (the gate runner + the `:98` hardware-GL display) · T-211
  (the POSIX pilot leg)
- **Refs:** T-170 (the hidden launch — it stops being the default) · T-014 (pilot
  harness) · owner rule 2026-12-18
- **Routing:** landed direct — the box is the only machine allowed to run Godot
  while this ticket is built, so the pipeline's own gate legs are its proof

## Why

Owner, 2026-12-18: "I would like to never have a godot window open on this
desktop … Even if it's hidden, or off the screen somewhere. I want to move all
that usage to the ubuntu box in the basement." It sharpens the 2026-11-17
directive behind T-213 ("I just want to offload all the testing to this box").
T-213 moved the gate VERDICTS: `tools/gate-box.sh` runs Gates 1, 1b and 2 on the
box and the saved pipeline's gate leg calls it over ssh. What still ran here:

- **Pilot sessions** — the implementer's screenshots and the reviewer's play, on
  Windows the T-170 off-screen window: a boot blip and a taskbar button each.
- **The implementer's own gate loop** — Gate 1 and 1b with the Windows binary
  (headless: no window, still Godot on this machine).
- **`pilot.py focuscheck`** — boots a visible `--shown` session every run.
- **Gate 2 by hand and the perf probes** — windowed commands.

The gap was never the box: probed 2026-12-18 it has the 4.7.2 binary, the
`:98` display on the Intel HD 530 (3840×1080, autoplay 51–60 fps), xdotool,
xwd, convert and python3, at load 0.2. The gap is that the box only ever saw
PUSHED refs (`gate-box.sh` fetches from origin), so nothing could run a work in
progress, and every pilot verb was a local process launch.

The owner keeps the local editor: deleting the Windows binaries was offered and
declined. So "never" is enforced by the tools, not by removal — on Windows the
box is the tools' DEFAULT and a local launch takes an explicit opt-in, the same
shape as the sound rule's `--sound`.

## What

1. **`tests/tools/box.py` — the door** (one module, also imported by pilot.py):
   - `sync` ships the WORKING TREE to `~/lanes/<lane>/` on the box — uncommitted
     edits included, nothing pushed. Content is what git would store (a temporary
     index + `write-tree`, so CRLF working copies arrive LF, exactly as a Linux
     checkout would); the lane remembers its last tree on the box
     (`.box-tree`), later runs ship only the diff and delete what went away.
     The lane name is the checkout's directory name (`t-261` for a worktree,
     `pigeon-simulator` for the main checkout); `PIGEON_BOX_LANE` overrides.
     A sync ends in the headless import, so new assets load.
   - `godot <godot args…>` syncs, then runs the box's Godot in the lane and
     returns its exit code. `--headless` passes straight through; a rendered
     run goes to `:98` under the GPU lock.
   - `run -- <command…>` runs anything else in the lane.
   - `gate <ref> [--skip-gate2]` is the by-hand runner line: the runner read off
     the pushed branch, under the box's queue lock.
   - `selftest` pins the pure parts (lane name, rendered-or-headless, the sync
     plan, the remote command).
2. **`pilot.py` goes remote by default on Windows.** `start` syncs the lane,
   then boots the session ON THE BOX (`--shown --gl` on `:98` — `shot` cannot
   read an off-screen window on X11, and under a virtual display `--shown`
   disturbs nobody). Every later verb (`send`, `state`, `events`, `wait`,
   `shot`, `stop`) finds the session's channel marker and follows it there.
   `shot` pulls the PNG back into the local session dir so the Read tool can
   open it; new `fetch` pulls frame PNGs (they are written on the box now —
   the desktop stops absorbing 10–20 MB/s per session).
3. **`--local`** — the owner's opt-in: the historical Windows launch, the only
   way a Godot process starts on this desktop. `focuscheck` needs it too.
4. **The GPU lock** (owner-approved 2026-12-18). Gate 2 measures frame rate and
   the floor has no margin left, so nothing rendered may share the display
   with it: `gate-box.sh` takes `/tmp/pigeon-gpu.lock` EXCLUSIVE for the
   autoplay; every rendered session takes it SHARED for its life (sessions
   overlap each other freely, never a Gate 2). A Gate 2 that cannot get the
   display in `GATE2_GPU_WAIT` seconds (default 1200) prints
   `GATE2 SKIP (gpu busy …)` and `GATE-BOX RESULT: INCOMPLETE`, exit 3 — no
   verdict, which the saved pipeline already treats as "reached no gate"
   rather than a red.
5. **Docs** — AGENTS.md states the law and rewrites the pilot section;
   VERIFICATION.md's Godot-binary header and gate commands become the door's.

## Acceptance criteria

- [ ] `python tests/tools/box.py sync` ships the working tree to
      `~/lanes/<lane>/` on the box: a first run is a full ship, a second run
      with no edits ships nothing, an edit ships exactly that file, a deletion
      removes it on the box.
- [ ] `python tests/tools/box.py godot …` runs the box's Godot in the lane and
      returns its exit code; Gate 1 and Gate 1b pass through it on this tree.
- [ ] On Windows `pilot.py start` starts NO local Godot: the session boots on
      the box and the desktop's process list holds no Godot while it runs.
- [ ] `shot` on a box session writes a fresh, non-empty PNG into the LOCAL
      session dir; `fetch` pulls frame PNGs; `send`/`state`/`events`/`wait`/
      `stop` reach the box session through the same commands as before.
- [ ] A local launch happens only with `--local`; `focuscheck` without it
      skips and starts nothing.
- [ ] `gate-box.sh` runs Gate 2 under the exclusive GPU lock; a rendered
      session holds the lock shared and outlives `pilot.py start`; a busy lock
      makes the runner print `GATE2 SKIP (gpu busy` and
      `GATE-BOX RESULT: INCOMPLETE` and exit 3.
- [ ] `python tests/tools/box.py selftest` passes.
- [ ] No line of AGENTS.md or VERIFICATION.md tells an agent to launch Godot
      on the desktop.
- [ ] Gates 1, 1b and 2 pass on this tree, run through the door.

## Verification

The door is this ticket's own verification path: every gate below ran on the
box through it. The record of each run is in **Record** once proven.

```bash
python tests/tools/box.py selftest
python tests/tools/box.py sync
python tests/tools/box.py godot --headless --path . --import
python tests/tools/box.py godot --headless --fixed-fps 60 --path . res://tests/sim_test.tscn
python tests/tools/pilot.py start --session <id>   # desktop process list: no Godot
python tests/tools/pilot.py shot --session <id>    # a PNG lands locally
```

## Out of scope — the next ticket

The godot-mcp editor section of AGENTS.md (retire it for agents), the Windows
default binary in `tools/deploy-web.sh`, the stale Desktop paths in
`tools/sim_gate.mjs` / `storm_gate.mjs`, the two saved workflows' prompts (the
owner's `/workflow` pass), retiring the Win32-only legs (`focuscheck`'s body,
`window-shot.ps1`, the T-170 hide and its sim row), and pruning
`~/gate-runs/` + `~/lanes/` on the box.

## Record
