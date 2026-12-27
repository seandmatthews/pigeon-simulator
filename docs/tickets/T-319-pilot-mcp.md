# T-319 — Fly the pigeon turn by turn from an agent: an MCP server

- **Status:** done · **Category:** dev-tooling · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** — · **Refs:** T-018, T-140 (the pilot and its frame-step mode) · T-261 (the box)

## Why

Owner, 2026-12-26: "do we have an MCP that allows you, moment by moment, to control the pigeon to
accomplish whatever goal you have?" The pilot could do it, but one move took a send, a guess at how
long to wait, a state read and a screenshot.

## What

1. `pilot.py act`: freeze, run commands, advance N ticks, freeze, and report state, events and a
   picture as one line of JSON. The recorder logs `pilot_step_done`, so nothing guesses at waits.
2. `tests/tools/pilot_mcp.py`, a server over it with five tools: start, fly, place, stage, stop.
   It gives distances and left/right angles to nearby cars, people and bread. No new dependency.
3. It keeps the hard rules: the game runs on the box, silent, and a session left open is stopped
   when the client goes away.

## Acceptance criteria

- [x] Look at a building: `pigeon_place` with `campanile_south` shows the Campanile
- [x] Test an updraft: placed one, flew in, rode it from 50 m to 98 m, steered out
- [x] Poop on a car: dropped from 9 m over a street car, `car_splatted`, 30 points
- [x] A turn costs its game time plus about 0.7 s; starting takes 12–20 s
- [x] A client that leaves without stopping leaves no session running
- [x] `python tests/tools/pilot_mcp.py --selftest` passes

A dropping aimed in flight at a car parked among trees missed: that was the aiming script.
