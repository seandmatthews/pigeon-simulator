# T-261 — No Godot on the owner's desktop: the box door (working-tree sync, remote Godot, remote pilot sessions, the Gate 2 GPU lock)

- **Status:** done (Gate 3 open — the owner's look at a box-rendered shot) ·
  **Category:** dev-tooling · **Value (1-5):** 5 · **Risk (1-5):** 2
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
   - `run -- <command…>` runs anything else in the lane; `pull <path> [local]`
     copies one file back (Gate 2's screenshots live on the box).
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

- [x] `python tests/tools/box.py sync` ships the working tree to
      `~/lanes/<lane>/` on the box: a first run is a full ship, a second run
      with no edits ships nothing, an edit ships exactly that file, a deletion
      removes it on the box.
- [x] `python tests/tools/box.py godot …` runs the box's Godot in the lane and
      returns its exit code; Gate 1 and Gate 1b pass through it on this tree.
- [x] On Windows `pilot.py start` starts NO local Godot: the session boots on
      the box and the desktop's process list holds no Godot while it runs.
- [x] `shot` on a box session writes a fresh, non-empty PNG into the LOCAL
      session dir; `fetch` pulls frame PNGs; `send`/`state`/`events`/`wait`/
      `stop` reach the box session through the same commands as before.
- [x] A local launch happens only with `--local`; `focuscheck` without it
      skips and starts nothing.
- [x] `gate-box.sh` runs Gate 2 under the exclusive GPU lock; a rendered
      session holds the lock shared and outlives `pilot.py start`; a busy lock
      makes the runner print `GATE2 SKIP (gpu busy` and
      `GATE-BOX RESULT: INCOMPLETE` and exit 3.
- [x] `python tests/tools/box.py selftest` passes.
- [x] No line of AGENTS.md or VERIFICATION.md tells an agent to launch Godot
      on the desktop.
- [x] Gates 1, 1b and 2 pass on this tree, run through the door.

## Verification

The door is this ticket's own verification path: every gate below ran on the
box through it. The record of each run is in **Record**.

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
`tools/sim_gate.mjs` / `storm_gate.mjs`, retiring the Win32-only legs (`focuscheck`'s body,
`window-shot.ps1`, the T-170 hide and its sim row), and pruning
`~/gate-runs/` + `~/lanes/` on the box.

## Record

**Prove-out, 2026-12-18.** Every run below went through the door; this desktop's
Godot process list (`.zcode/list-godot.ps1`) was empty before, during and
after each.

- **Sync** — the full ship (1,527 tree files, 239 MB, plus the addon copy)
  took 13.3 s and the import 6.2 s; the lane on the box held 0 CR bytes in
  `pilot.py`, `gate-box.sh`, `project.godot` and `export_presets.cfg`. An
  edit ships exactly its file in 0.7–1.2 s (plus a 4.6 s import), a no-op
  costs 0.3–0.4 s, and add → modify → delete each landed — after the delete
  the tree SHA was the pre-scratch value again. The first design shipped
  through `git archive --pathspec-from-file`, which does not exist (rc 129);
  the ship now streams blobs from `git cat-file --batch` into the tar, one
  round trip for a diff of any size.
- **Gate 1** — the boot through the door exits 0. Step 3 (`--check-only`)
  fails on the unmodified tree too (VERIFICATION.md → Known issues).
- **Gate 1b** — on this tree: `SIM SUMMARY: 0 failure(s)`, 199 PASS / 0 FAIL /
  0 `SCRIPT ERROR`, exit 0.
- **Gate 2** — on this tree, through the door: `AUTOPLAY DONE ok=true
  world=ames crumb_target=40 loop_ok=true t=103.0 fps=53 … restart=true`,
  exit 0.
- **Sessions** — `start` synced, imported and booted on `:98`; Space reached
  Main, a flap landed, state and events flowed. `shot` pulled three PNGs into
  the local session dirs (the title screen; and the spawn view — HUD, bread
  pointer, the campus trees — taken while a second session's window overlapped
  it, so the raise-before-shot read it whole); `fetch --last 4` pulled four
  frame PNGs. Two sessions ran at once; both stopped gracefully; no Godot
  process was left on the box.
- **The GPU lock** — with a session alive, `flock -n -x /tmp/pigeon-gpu.lock`
  returned 1 (held); after `stop`, 0.
- **The runner, pass path** (the edited `gate-box.sh`, run from the lane under
  the queue lock): `GATE1 PASS`, `GATE1B PASS checks=198`, `GATE2 PASS
  AUTOPLAY DONE ok=true fps=30 floor=30`, `GATE-BOX RESULT: PASS`, exit 0; the
  lock free afterwards. **It tested `6fff6128`, one commit behind the tip** —
  Finding 1 below.
- **The runner, busy path** (a test lock held exclusively, `GATE2_GPU_WAIT=5`;
  GitHub answered again, so this run stood on the true tip `6e0ebbd`):
  `GATE1 PASS`, `GATE1B PASS checks=199`, `GATE2 SKIP (gpu busy:
  /tmp/pigeon-gpu-test.lock was still held after 5s — Godot processes on the
  box:)`, `GATE-BOX RESULT: INCOMPLETE`, exit 3 — no verdict, not a red.
- **The runner, pass path on the true tip** (GitHub back, same command again;
  the worktree on `6e0ebbd`): `GATE1 PASS`, `GATE1B PASS checks=199`, `GATE2
  PASS AUTOPLAY DONE ok=true fps=53 floor=30`, `GATE-BOX RESULT: PASS`, exit
  0; no Godot process, no lock holder and a free GPU lock afterwards.
- **Fixed on the way, each re-proven:** `shot` had no `DISPLAY` (only `start`
  exported it); a misleading "claim pid != spawned" warning under the lock
  (the launcher had spawned the game's `flock` parent); this side's output
  landing after the box's under a pipe; `fetch` running a pointless remote
  `pilot.py`. **Trap paid for:** Git Bash rewrote `/tmp/pigeon-gate-box.lock`
  into a Windows path before Python saw it (the first runner attempt died on
  flock rc 66) — the door now refuses a Windows path in `run` and `godot` and
  names `MSYS_NO_PATHCONV=1`.

**Findings for the owner — recorded, not changed, except Findings 1 and 2 (both
fixed on 2026-12-18):**

1. **`gate-box.sh` gates a STALE ref when the fetch fails — fixed on
   2026-12-18.** GitHub answered
   503 to both machines during this session; the runner's
   `git fetch … 2>/dev/null || true` swallowed it, reset its worktree to the
   last-known `origin/ames/campaign` and printed `GATE-BOX RESULT: PASS
   ref=ames/campaign` as though it had tested the branch. The lock edit was
   approved; a fail-closed fetch (and the tested SHA on the ref line) was not,
   so it waited for the owner's word. **Fixed on 2026-12-18:** the runner's
   fetch is now fail-closed — a ref that cannot be fetched prints
   `GATE-BOX FAIL: could not fetch … — nothing was gated` and exits 2 before
   anything is staged (a full SHA proceeds only when the commit is already on
   the box), the commit under test is the fetch's own `FETCH_HEAD`, and every
   run that stages prints `GATE-BOX tested sha=<40-hex> ref=<ref>`.
2. **The saved workflows' prompts named this desktop — amended on 2026-12-18.**
   `pigeon-ticket-pipeline` told its implementer to run the headless gates
   "with C:/Users/matth/bin/Godot_v4.7.2-stable_win64_console.exe" and called
   pilot sessions "hidden by default"; the sweep carried the same binary as a
   constant. **Amended on 2026-12-18** (the owner's `/workflow` pass): both
   saved workflows now send every gate, Godot run and pilot session to the box
   and name no desktop binary; each stops a forgotten session before its gates
   (the pipeline before each of its two gates and before the merged worktree is
   removed; the sweep after every play, review and implementer ask, and inside
   the exclusive before the worktree gate); the sweep's gate leg reads the
   runner off the pushed branch; and the pipeline's deploy leg — it would
   export with the Windows binary — now refuses `deploy:true` and flags the run
   instead of deploying. The closing pass also closed, in the sweep, an older
   hazard its fresh reviewer found: the sweep's worktree cleanups force-removed
   worktrees another run was using. Parsed, rehearsed by command and read by
   independent reviewers — the workflows' next real runs are the live proof.
3. **The floor's margin looks bought back on the tip — two readings, not the
   six-run protocol.** The stale `6fff6128` (pre-perf-commit) printed 30 in
   the runner, as the T-222 record says it would; `6e0ebbd`, which carries the
   perf commit, printed **53** twice in one hour — the lane through the door
   and the runner's own post-suite run. The 30-then-29 coin flip in
   VERIFICATION.md predates that commit; whether to re-measure properly and
   rewrite that paragraph is the owner's call.
4. **Box screenshots are GL Compatibility renders.** The spawn shot's
   foreground lawn reads far darker than the Forward+/Vulkan Windows sessions
   showed. That is the renderer the web export ships
   (VERIFICATION.md → Web export), so it is the players' view — a change in
   how the evidence looks, not a change to the game.

**The owner's open line (Gate 3):** one look at a box-rendered shot
(`.captures/t261/t261c_flight.png`, kept untracked) and a read of AGENTS.md's
box rule.
