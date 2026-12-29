# T-228 — The streamed map: boot the spawn region, fetch chunks as you fly

- **Status:** done (Gate 3 browser flight open) · **Category:** platform · **Value (1-5):** 5 ·
  **Risk (1-5):** 4
- **Depends on:** T-223 (the spike — feasibility verdict, cost list, and the
  law-re-derivation inventory are all §4) · T-225 (the slice machinery —
  chunk mounting rides the same paintable-slice pattern)
- **Refs:** T-223 §4 (the code-read + parse-probe evidence this ticket
  inherits) · T-220 (chunk bounds) · T-177/T-184/T-202/T-210 (the cutover
  laws the window budget re-derives) · T-131/T-129 (the platform-seam
  precedent this argues under)

## Why

The owner's own sketch, now priced and found feasible by T-223 §4: boot a
minimum viable world (the campus around the campanile spawn) and download
more of the map as you fly a direction. First load drops from ~82 MiB wire
today (and ~24.7 MiB once Caddy compression lands) to **~10–13 MiB** — wasm
+ the 4.84 MiB core pack + ~25 spawn-region chunk files — and a changed map
patch no longer re-downloads the whole world. The city's own shape made this
cheaper than it sounds: chunk builds are near-pure functions of one manifest
entry + one ~25 KB JSON, every chunk node culls per-chunk already, the parse
cost measured at 0.55 ms/chunk, and the flight model gives a 768 m prefetch
horizon ~56 s of warning at cruise.

## What

1. **The web delivery mode** (the seam, argued honestly against the no-flags
   law in T-223 §4): desktop/native keeps the single-file resident build —
   byte-identical gates, zero re-pins there. On web, the boot builds only the
   spawn region; everything else fetches on approach. The world is the same
   committed data either way — delivery differs by platform, the T-131
   pattern.
2. **The fetch layer** (greenfield — zero HTTPRequest usage exists): the
   shell or the world fetches `data/ames/chunks/chunk_c_z.json` from the
   serving path; each chunk is sha-256-verified against the manifest
   (`_build_chunk` already checks, ames_world.gd:1851). The chunk files ship
   as static files beside the pck (the deploy script copies them — they are
   already separate files on disk).
3. **Mount-on-approach**: a flight-direction prefetch ring (~3 tiles / 768 m
   ahead + the current tile), mounted through the existing `_build_chunk`
   path with the T-225 slice pattern (one chunk per paintable slice, wasm
   parse ~2–3 ms + build fraction). Late mount is already safe per the
   code-read (`_file_ground_box` appends cross-tile ground records).
4. **The resident-window law** — the ticket's real weight, re-deriving the
   all-resident accounting T-223 §4 item (1) lists:
   - the cumulative counters (`_mm_count/_instance_count/_buffer_bytes/
     `_chunk_count`) become window-aware;
   - `ames_world_render_budget` re-derives: `chunk_count == 553` becomes the
     resident-window size law (a pinned ceiling, e.g. ≤ 64 chunks resident);
     `instances == whole-bake sum` becomes a window-scan pin; the pose
     ceilings (841/81 frustum draws) survive untouched;
   - `r5_cutover_ledger`'s bake identity pins (schema/sha/tiles) stay as the
     DATA identity; the live-World pins (TREE_MM_NODES 172, the audit
     numbers) re-derive to desktop-boot-only rows or window-scoped rows;
   - desktop keeps every existing pin green unchanged (the seam's proof).
5. **Eviction, carefully**: behind-the-window chunks unload (free their
   nodes); the ground-record cross-tile writes need an explicit unlink
   (T-223 §4 item (2) — the one place late-mount is safe but eviction is
   lossy). If eviction proves riskier than it is worth, the fallback the
   ticket records: append-only window (grow, never evict — a full-map visit
   reaches the old resident count; acceptable, and the memory budget
   re-pin decides). The review picks the branch on the measured numbers.

## Acceptance criteria (proposed)

- [ ] Web boot downloads only wasm + core pack + the spawn region (the fetch
      list recorded; the first-load bytes measured on the testing deploy —
      target ≤ 15 MiB wire with compression configured)
- [ ] Flying from spawn loads the districts as you reach them: a flight to
      the stadium, Reiman, Ada Hayden and downtown each mounts their chunks
      before arrival (a pilot-style session records the fetch/mount ledger;
      no district is ever visible unloaded on arrival)
- [ ] `ground_height()` and the survival/bread systems answer correctly in
      the streamed mode at the spawn region AND after flying to a far
      district (the T-176/T-183 survival pins re-verified on web)
- [ ] The window law is pinned: the resident-window ceiling enforced, the
      window-scoped render-budget row green, desktop rows byte-identical
      (the seam proof)
- [ ] A fetched chunk with a corrupted body FAILS the boot (the sha check
      proven red-before-green)
- [ ] Offline/native build: full Gate 1b green with ZERO changes (the
      no-flags law's proof — the resident build is untouched)
- [ ] Full Gate 1b + Gate 2 green (Gate 2 autoplay runs the web delivery
      mode only if its harness can serve files — otherwise it pins the
      desktop mode and the streamed mode carries its own browser-verified
      pass in-ticket)
- [ ] Gate 3 (owner): the streamed town is indistinguishable in the air —
      fly the spawn → stadium leg and nothing pops in, nothing feels lighter

## Verification (proposed)

Gate 1b — the window-law rows (`ames_window_budget`: window ceiling +
window-scoped instance scan + desktop-identity arms). The streamed-mode
behavioral checks ride a browser-verified pass recorded in-ticket (the sim
harness runs desktop-resident by design). Gate 2 unchanged shape. Gate 3 the
owner's streamed flight.

## Risks

- **The gate re-derivation is the bulk of the work** — the window budget
  must be honest, not tuned to pass (the T-215 lesson: budgets are floors,
  not vibes).
- **Eviction vs the ground-record graph** — the fallback (append-only) is
  pre-declared so the review can pick on numbers, not vibes.
- **The single-threaded wasm fetch cost**: 25 KB × N chunks on approach is
  trivial per-chunk, but a long fast dive crosses tiles every ~9 s — the
  prefetch ring must lead by 2+ tiles at dive speed (the 28.8 m/s math is in
  T-223 §4).
- **This rides the web-only path** — every check it adds must prove the
  desktop-resident build unchanged, or the seam is lying.

## Record (2026-12-23)

- Implemented web-only progressive chunk streaming (`AmesWorld.is_streamed()`, auto-on for `OS.has_feature("web")`, desktop native 100% resident unchanged):
  - Boot fetches & mounts only the 5×5 spawn campus ring (`STREAM_BOOT_RADIUS_TILES = 2`, ~25 chunks) over HTTP from `./chunks/chunk_*.json` with live loader progress and SHA-256 verification.
  - Live flight (`AmesWorld._process` → `stream_update_for_pos`) prefetches a 3-tile (768 m) radius + velocity lead and mounts up to 2 chunks/frame (append-only window, per §5 fallback).
  - `export_presets.cfg` excludes `data/ames/chunks/chunk_*.json` (dropping `index.pck` from **22.3 MB → 7.6 MB** raw) while `tools/deploy-web.sh` copies `chunk_*.json` into `build/web/chunks/` beside `index.html`.
- Added Gate 1b `ames_window_budget` verifying desktop resident identity, streamed spawn-ring boot, flight-approach district mounting (Downtown, Stadium, Reiman Gardens, Ada Hayden), and SHA-256 corruption refusal (**204 PASS / 0 FAIL / 0 SCRIPT ERROR**).
- Gate 3 (owner browser flight on testing deploy) remains open.
