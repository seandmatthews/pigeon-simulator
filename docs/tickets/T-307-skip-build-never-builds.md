# T-307 — `SKIP_BUILD=1` starts a build when there is none

- **Status:** done · **Category:** platform · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** —
- **Refs:** `tools/deploy-web.sh` · T-306 · T-276 (production deploy)

## Why

`SKIP_BUILD=1` publishes a build made on the box. When `build/web/index.html` was missing, the
script exported one with the owner's desktop Godot instead and published that. This happened
during a testing deploy, after an unpack step failed.

## What

1. With `SKIP_BUILD` set, stop before any network call unless the build is complete: the page,
   the script, the engine, the game and the streamed chunks.
2. Any value but `0` or empty counts as set, so `SKIP_BUILD=true` does not build either.
3. Run from the checkout the script belongs to, whatever folder it is called from.

## Acceptance criteria

- [x] With `SKIP_BUILD=1` and no build, the script stops with an error, starts no Godot and
      contacts nothing
- [x] The same when any one required file, or the chunks, is missing
- [x] A complete build still publishes with `SKIP_BUILD=1`, and starts no Godot
- [x] Without `SKIP_BUILD` the script still builds, then publishes

## Record (2026-12-25)

- Run in a scratch checkout with Godot, `ssh`, `scp`, `curl` and DNS replaced by stand-ins that
  log each call. The old script started Godot and published; the new one gave the results above.
- **Unproven:** a real deploy with this version. The next testing deploy covers it.
