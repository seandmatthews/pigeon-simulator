# Pigeon Simulator 🐦

A third-person pigeon flight sim built with Godot 4. Wander the city, eat bread to
survive, and earn points by pooping on tourists and their cars.

> **Status:** the resident **Ames, Iowa** world (the R5 cutover) — a realistic
> Blender-modeled pigeon flies over the whole baked town: the real street grid
> with a live car fleet and pedestrians, the campus and downtown landmarks, the
> named venues and street blades, the gabled neighborhoods under their tree
> canopy, and the game-day lot sea by the stadium. Lands on roofs, sidewalks and
> the spawn lawn, waddles around, runs on a hunger clock fed by breadcrumbs —
> land and walk into a crumb to eat — and lobs poop splats over the town with
> **F** while flying, past the tourists strolling their zones (a direct hit
> triggers a panic) and the cars parked at the curbs and driving the blocks
> (a direct hit earns a honk). Every splat scores: tourists 100, cars 30,
> consecutive hits without landing multiply (×1 → ×2 → ×3…), fast low dive hits
> pay +50%, and the high score persists between runs. The game boots to a title
> screen (Space to fly), pauses on Esc, and starvation ends the run on a score
> screen — restart regenerates the same town so scores stay comparable.
> The roadmap lives in [`docs/tickets/`](docs/tickets/README.md).

## Play online

You can play the latest build in your browser at
**https://games.matthews.mx/pigeon-simulator/** — no install, works on desktop
and phones (phones get the touch stick and buttons).

## Run it

1. Get Godot 4.7 (the exact binary used for this project: `~/bin/Godot_v4.7.2-stable_win64.exe`).
2. Open this folder as a project in Godot, or run `godot --path .` from a terminal.
3. Press **F5**.

**Sound:** players hear the game — an exported build is audible from boot
(T-219). A run from source (the editor, `godot --path .`, the pilot harness) is
silent unless you opt in for a sound-design session: run
`godot --path . -- --sound` (note the `--`), set `PIGEON_SOUND=1`, or launch the
pilot harness with `--sound`. In the editor, put `--sound` in Debug → Customize Run
Instances → Main Run Args. Agents never opt in — see "The sound rule" in
[`AGENTS.md`](AGENTS.md).

## Controls

| Input | Action |
| ----- | ------ |
| W / S | pitch up / down · waddle fwd / back while grounded |
| A / D | turn left / right · turn while waddling |
| Space | flap · takes off when grounded · starts a run from the title screen · fly again on the score screen |
| F | poop — lobs a splat dropping while airborne · a direct hit panics a tourist · honks a car (30 pts) |
| Shift | boost *(not implemented yet)* |
| Esc | pause — everything freezes; Esc again resumes · does nothing on the title screen (T-097) |
| R | restart the run — from the pause menu or the score screen |
| M | back to the title screen — from the pause menu or the score screen |
| Q | quit the game — from the pause menu or the title screen · desktop only (hidden on the web build — a browser tab cannot close itself, T-126) |
| Tab | toggle the pigeon's map — the whole town's points of interest (tier-1 venues and the stadium named, the rest as dots), the elder parks shaded and named (Central Campus, Downtown Main Street, Lake LaVerne shore), and your own position and heading (T-221) |
| Touch (phone only) | left on-screen stick steers — up/down pitch, left/right turn, same actions as W/S/A/D with analog strength · on-screen FLAP / POOP buttons (Space / F) · small Pause (Esc) and Map (Tab) buttons on the top row · shows only on touch devices; desktop preview: launch with `PIGEON_TOUCH=1` (T-119) |
| Xbox controller | left stick steers — up/down pitch, left/right turn, the W/S/A/D actions with analog strength (half-deflection trims the rate) · **A** flap — starts a run from the title screen, presses the focused menu button, flies again on the score screen · **RT** (or **X**) poop · **Start** pause / resume — opens a run from the title too · **B** backs out of the pause menu · D-pad or left stick moves menu focus (T-127). Restart / M / Q / Shift stay keyboard-side; no rumble in v1 |

## Docs

- [`AGENTS.md`](AGENTS.md) — conventions for working in this repo (read this first)
- [`VERIFICATION.md`](VERIFICATION.md) — the test gates every change must pass
- [`docs/DESIGN.md`](docs/DESIGN.md) — the game design
- [`docs/ROADMAP.md`](docs/ROADMAP.md) — phase plan: what's being built now and what's next
- [`docs/tickets/`](docs/tickets/README.md) — backlog and ticket workflow

## Credits

- Map data of the Ames world: **Map data © OpenStreetMap contributors** (ODbL —
  see [`docs/references/ames-survey/ODBL-NOTE.md`](docs/references/ames-survey/ODBL-NOTE.md);
  the in-game credits screen lands with T-197 — until then this line is the
  attribution surface, and the string lives in `AmesDataPack.ATTRIBUTION`).
