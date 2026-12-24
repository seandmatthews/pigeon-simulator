# T-271 — A map chunk that fails to load leaves a hole in the town

- **Status:** proposed · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-228
- **Refs:** adversarial review 2026-12-23 · T-228 (its criterion: a corrupted chunk must fail the boot) · `scripts/ames_world.gd` `stream_boot_spawn_chunks`, `_start_http_fetch`, `stream_update_for_pos` · `tools/deploy-web.sh`

## Why

Found by reading the code; not yet reproduced in a browser. On the web build:
- **At boot**, a chunk that fails to download, or fails its checksum, is counted as done.
  The game starts with a gap where buildings and collision should be.
- **In flight**, a failed chunk is requested again on the next streaming tick, forever,
  with no back-off. One missing file becomes a stream of requests.
- **After a deploy**, chunk filenames don't change. A cached or already-open page can pair
  an old manifest with new chunks, and every changed chunk then fails its checksum.

## What

1. Retry a failed chunk a few times with growing delays, at boot and in flight.
2. If a spawn chunk still fails at boot, show an error with a Retry button on the loader
   page. If one still fails in flight, log it once and try again much later.
3. Put the content hash, or a build ID, in the chunk URL so old and new builds can't mix.
4. Serve chunks as immutable and long-cached; serve `index.html` as no-cache.

## Acceptance criteria

- [ ] A spawn chunk that always returns 404, or a corrupted body, never leads to a playable
      world with a hole: the player sees an error and can retry
- [ ] A chunk that fails twice and then succeeds is mounted, at boot and in flight
- [ ] A permanently missing chunk makes at most a handful of requests per minute
- [ ] A page opened before a deploy keeps working after it, or asks the player to reload

## Verification

Use the harness from T-273 to serve 404s, corrupted bodies and slow responses.
