# T-291 — A clean checkout can't boot, and test code ships in the release

- **Status:** proposed · **Category:** dev-tooling · **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** —
- **Refs:** adversarial review 2026-12-23 · `project.godot` `[autoload]` · `.github/workflows/deploy-web.yml` · `tests/capture_recorder.gd`

## Why

Two of the four autoloads are developer tools:
- `MCPRuntimeProbe` points into `addons/godot_mcp/`, which git ignores. A fresh clone
  therefore fails Gate 1 until someone copies the folder in by hand. The GitHub deploy
  workflow checks out a clean copy too; whether its build is affected is untested.
- `CaptureRecorder` ships to players from `tests/`. It refuses commands in release builds,
  but it doesn't need to be there.

## What

1. Remove the `MCPRuntimeProbe` autoload from the committed project, and let the owner's
   editor plugin register it locally.
2. Load `CaptureRecorder` only when a pilot session or recording is requested, and leave it
   out of exports.

## Acceptance criteria

- [ ] A fresh clone, with nothing copied in, passes Gate 1 with no `ERROR` lines
- [ ] The exported pack contains nothing from `tests/` or `addons/godot_mcp/`
- [ ] Pilot sessions and Gate 2 work as before, and the owner's editor bridge still connects
- [ ] The addon notes are removed from `VERIFICATION.md` and `tools/`

## Verification

Clone into a new lane on the box and run Gate 1; list the exported pack with `tools/pck_census.py`.
