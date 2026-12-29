# T-223 — Web-mobile spike: every lever to a phone-workable build, measured

- **Status:** done (one criterion honestly open: the owner's build-order pick) ·
  **Category:** platform (spike) · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** the web-fork pick (T-209 §5 — **Option A, owner 2026-11-28**)
- **Refs:** T-209 §5 (the one-pager this widens) · T-118/T-129/T-131/T-212
  (the web build, the loader, the boot law, the deploy wire) · T-220
  (the chunk bounds that make streaming plausible) · T-224/T-225 (minted at
  the fork) · T-226/T-228 (minted from these findings)

## Why

The owner picked **Option A — re-diet and redeploy** on 2026-11-28
("I would definitely like this to be mobile workable"). T-209's one-pager
measured the fork's first-order numbers (81.7 MB raw download; the pigeon
model two-thirds of the pck; ~10–15 s boot behind the loader; frame-side safe
after T-215) but catalogued only four levers — and the owner added three
things at the pick that the one-pager never asked:

1. Investigate **all possible options** for optimizing the build, not the four.
2. Can the site tell **phone from desktop** when someone visits?
3. Can the map download **progressively** — boot a minimum viable world (the
   campus itself), then fetch more of the map as you fly in a direction?

This spike answers 2 and 3 with evidence, prices every lever for 1, and mints
the tickets. It touched no production code (two evidence probes committed:
`tools/pck_census.py`, `tests/tools/parse_timing_probe.gd`; the detection
probe page + screenshots live under `docs/tickets/media/`).

## Findings (2026-11-28, measured)

### 0 · The census — what the 86 MB first load actually is

Build measured: `build/web/` (the 2026-11-24 testing deploy, d25095b) —
byte-identical to the live server (Content-Lengths match to the byte), and no
game-code change since (docs only). Tool: `tools/pck_census.py` (parses the
engine's PCK format-4 directory; resolves every export remap name back to the
original repo path via md5; 938 files, all unique — no packing waste).

**Wire (as served today — NO compression configured):**

| File | Bytes | MiB |
| --- | --- | --- |
| index.wasm | 39,514,754 | 37.68 |
| index.pck | 46,214,344 | 44.07 |
| index.js | 279,815 | 0.27 |
| index.html | 9,915 | 0.01 |
| **first load** | **86,018,828** | **82.0** |

**pck interior (44.07 MiB, unique bytes):**

| Family | MiB | Notes |
| --- | --- | --- |
| Bird textures — 6 × S3TC ctex | **21.34** | 48% of the pck; two 2048² normal maps (5.33 ea), four 2048² albedo/roughness (2.67 ea) |
| Bird mesh + rig | 1.64 | 64,697 tris / 50,893 verts, 1 skin, the 6 T-109 clips; the 16.8 MB source glb is 77% embedded PNGs that the import already strips |
| Ames chunks — 553 JSON | 13.20 | median 19.7 KB / mean 24.3 KB / max 112 KB per chunk |
| Ames core pack | 4.84 | ames_core.json 4.45 + manifest 0.38 + campus_lawn 0.01 |
| Scenes/scripts/resources | 2.04 | **incl. the test suite** (sim_test.gdc 0.62 + probes) |
| Audio | 1.74 | 16 files — a non-lever |
| Third-party people/cars | ~0.7 | base_character 0.59 + car scn/materials — a non-lever |
| Fonts/icons/misc | ~1.3 | Oswald 0.10, icons, project metadata |

T-209's "the model is 2/3 of the pck" was right in effect and wrong in
mechanism: **it is the bird's TEXTURES (48% of the pck), not its mesh** (2.7%)
— which is exactly the compress-in-place case, and it demotes T-224's
sourced-model route to a style option, not a size necessity (recorded in
T-224).

### 1 · THE DEFECT the census uncovered: the web build ships desktop-only GPU textures

All six bird textures import as `imported_formats: ["s3tc_bptc"]`,
`compress/mode=2` (VRAM-compressed), and the exported pck contains **zero
ETC2/ASTC variants** (verified across all 938 entries). S3TC is the desktop
GPU format; **iOS supports no S3TC at all and many Android GPUs don't either**
— on those devices the six textures cannot upload and the bird renders
broken. Desktop dev GPUs have S3TC, so every desktop-browser test to date has
masked it. This is a hard mobile blocker independent of size, and the same
re-import that fixes it carries the biggest game-side size lever. (One
on-device confirmation owed — the slim-build ticket's first check.)

### 2 · Server compression: NOT configured — the largest lever, and it is one line

Live test (testing deploy): `index.js` downloads at full 279,815 B even with
`Accept-Encoding: br, gzip` (local gzip of the same file: 68,400 B). The vhost
sends `Vary: Accept-Encoding` but no `Content-Encoding` — **Caddy's `encode`
directive is not configured** for the games site. Priced locally (gzip-6,
the conservative bound; brotli does better):

| File | raw MiB | gzip MiB |
| --- | --- | --- |
| index.pck | 44.07 | 14.62 (3.01×) |
| index.wasm | 37.68 | 9.65 (3.91×) |
| index.js | 0.27 | 0.07 |
| **first load** | **82.0** | **~24.7** |

A one-line owner-side change (add `encode zstd br gzip` to the games vhost in
the media-stack Caddyfile) cuts the first load by **~57 MiB — bigger than
every game-side diet combined** — with zero repo code, zero gates touched.
The bake's JSON-heavy interior compresses at 3×.

### 3 · Device detection — ANSWERED: yes, and it slots into the shell cleanly

**Verdict: possible, easy, and the shell is the right place.** The loader
shell (`tools/web-shell/index.html`) is plain JS running before
`engine.startGame()` (line 328) — a device-class decision there decides which
build to fetch and what the loader says before a single byte of the wrong
build is paid. Probe (scratch page, served, browser-verified; screenshots at
`docs/tickets/media/t223-probe-desktop.png` / `t223-probe-phone-sim.png`):
the real desktop browser reports `pointer: fine` + 0 touch points →
`class="desktop"`; simulated coarse pointer + 5 touch points →
`class="phone"`. The rule is **capability-first, never brand-first**:
coarse-pointer media query first, `maxTouchPoints` to corroborate, narrow
viewport as fallback, and a desktop WITH a touchscreen stays desktop (fine
pointer wins the tie — the honest limit, recorded).

The engine-side seam already exists: three `JavaScriptBridge.eval` sites prove
the bridge (menu.gd:65/146, main.gd:431) — the shell passes `deviceClass` via
a window property + query param and the game reads it after boot. The T-119
touch controls are independently driven (`touch_controls.gd:64-68`,
`DisplayServer.is_touchscreen_available()`) and need no change.

### 4 · Progressive map streaming — ANSWERED: feasible, and the city is unusually favorable

**Verdict: feasible; a medium-size architecture ticket.** The code-read + a
measured parse probe:

- **Chunk builds are ~90% independent.** `_build_chunk` (ames_world.gd:1844)
  is a near-pure function of one manifest entry + one ~25 KB JSON + the
  `_hero_ids` set (derived from the 381 KB manifest, not other chunks). Each
  chunk is a self-contained `Chunk_c_c` Node3D whose culling already works
  per-chunk (`custom_aabb` from the manifest, `visibility_range_end`, one
  baked occluder, one StaticBody3D). Boot is already 3-sliced
  (`generate_step_ground/blocks/finish`), with slice 2 the per-chunk loop.
- **The core pack carries everything global** — traffic graph (all 1,035
  streets), ped zones, parking, survival rings, hero ids, water polygons:
  all read `ames_core.json`, never chunk geometry. A spawn-region boot =
  wasm + core pack (4.84 MiB) + the spawn region's chunks (~25 files ≈
  0.6 MiB). Heroes are code-built from pinned constants triggered by chunk
  slot lookups, so heroes ride whatever region contains them.
- **Prefetch math is generous:** 256 m tiles at cruise 13.6 m/s = 18.8 s per
  tile; a 3-tile (768 m) horizon = ~56 s of warning at cruise, ~29 s even at
  the 28.8 dive cap. A chunk fetch is mean 24 KB raw / ~8 KB compressed.
- **Parse cost measured, and it is a non-issue** (`parse_timing_probe.gd`):
  median **0.55 ms** / mean 0.64 / max 1.44 per chunk on desktop headless;
  the whole 553-chunk world parses in 352 ms; the core pack in 88.5 ms. At
  wasm's 2–4× boot factor a 25-chunk spawn region + core parses in
  ~0.5–0.9 s on a phone.
- **The real costs (in priority order):** (1) the **all-resident accounting**
  baked into the renderer and gates — cumulative `_mm_count/_instance_count/
  _buffer_bytes/_chunk_count` counters and the `ames_world_render_budget`
  pins (`chunk_count == 553`, `instances == whole-bake sum`,
  `occluders == massing chunks`, the T-209 audit numbers) plus
  `r5_cutover_ledger`'s tiles/sha/canopy pins all assume one boot-time build
  of everything; streaming must re-derive that law as a **resident-window
  budget** before any chunk mounts late or evicts. (2) `_file_ground_box`
  (ames_world.gd:2372-2392) writes ground records into neighbor tiles, so
  late-mount is safe (append) but **eviction leaves stale records** for
  `ground_height()` — needs an explicit unlink or an append-only window
  without eviction. (3) The fetch layer is greenfield: zero `HTTPRequest`
  usage anywhere today. (4) The bake-identity pins move to a per-chunk-fetch
  determinism law (sha-verify each fetched chunk against the manifest —
  `_build_chunk` already sha-256-checks chunk files, ames_world.gd:1851).
- **Shape choice:** chunk-JSON over `HTTPRequest` mounted through the
  existing `_build_chunk` path (fits exactly; chunk files are already
  separate on disk; per-chunk granularity) over split-pck
  `load_resource_pack` (coarser, no eviction path). Same-origin fetches, no
  CORS; Caddy serves the chunk files statically.
- **The platform seam is precedented, not a flag:** desktop/native keeps the
  single-file resident build; streaming is a **web delivery mode** of the
  identical committed data — the T-131 pattern (`_web_loader_covers_handoff`,
  seam-routed, pinned both ways) and the T-129 `_apply_web_diet` precedent
  (`web_diet_enabled and Game.is_web()`, main.gd:413-425). The world is the
  world; only its delivery differs by platform. Argued explicitly against
  the no-flags law and found honest.

### 5 · The remaining inventory, priced

| # | Lever | download MiB (raw) | boot s | phone frame | effort |
|---|---|---|---|---|---|
| 1 | **Caddy `encode`** (owner-side config) | **−57.3 wire** (82→24.7) | 0 | 0 | **trivial — one line** |
| 2 | **Bird texture re-import** (ETC2/ASTC + 1024² diet, drop/downsize roughness) — fixes finding §1 AND shrinks | **−16→−19 raw** (21.3→~2.5-5) | 0 | less GPU RAM | small (import settings + one owner look pass; lives in T-224) |
| 3 | **Exclude tests/dev from the export** (sim_test.gdc, probes) | −1→−2 raw | 0 | 0 | trivial (export exclude_filter; verify nothing game-side references them) |
| 4 | Meshopt-quantize the bird mesh (scn 1.64 → ~0.8) | −0.8 raw | 0 | 0 | small-mid; T-109 rig contract is the tripwire |
| 5 | **Boot slice (T-225)** — the 3.6 s `city_visuals` frame → N paintable slices | 0 | wasm boot 10-15 s → roughly half | better perceived boot | mid (minted) |
| 6 | **Streaming (T-228)** — spawn-region boot + fetch-on-approach | first load → **~10-13 MiB wire** (wasm+core+spawn region, compressed) | similar-or-less to build | windowed world draws LOWER | large (minted) |
| 7 | Godot 4.7 template/wasm size options | — | — | — | **none honest** (standard build offers no real trim) |
| 8 | HTTP caching/service worker for repeat visits | revisits → ~0 | — | — | comes free with Caddy caching config; streaming's fetch layer subsumes |

### 6 · The exit — tickets minted and the recommended order

- **T-226** — the adaptive shell: device detection in the shell, the
  slim/full build split, export excludes (levers 1-config-adjacent, 2's
  deployment, 3).
- **T-228** — the streamed map (lever 6, carrying §4's cost list and law
  re-derivation).
- **T-224** (already minted) updated with the census answer: the route is
  **compress-in-place** (finding §0) — the sourced-model option stays a style
  fallback the owner may still pick, but no bytes require it.
- **T-225** (already minted) unchanged.

**Recommended build order** (each independent of the next; 1 is not even a
repo change): Caddy `encode` (owner-side, immediate) → T-224 bird diet
(fixes the §1 defect AND the biggest game-side lever) → T-226 adaptive shell
→ T-225 boot slice → T-228 streaming. First load by the end of that chain:
~10-13 MiB, phone-safe textures, sub-6 s perceived boot, and only the flown
region ever downloaded.

## Acceptance criteria

- [x] The byte census table recorded — per family, measured (build
      byte-identical to the live deploy; wire measured, not estimated;
      `tools/pck_census.py` committed as the evidence probe)
- [x] The device-detection verdict recorded, with a working probe demonstrated
      in a real browser (desktop branch live; phone branch via simulated
      signals; screenshots in `docs/tickets/media/`)
- [x] The streaming verdict recorded — feasible, chunk-JSON shape, priced
      costs (parse probe committed; code-read with file:line pointers), what
      rides the core download, the gate-law impact, the no-flags-seam argument
- [x] The lever table complete — every lever with its four prices
- [x] New tickets minted from the findings (T-226, T-228; T-224 updated with
      the census route)
- [ ] **The owner's build-order pick recorded in this ticket** — the one
      criterion honestly open (the T-209 precedent: a pick recorded without
      the owner would be fabricated). The recommendation is §6; the pick is
      the owner's.
- [x] No production file changed (docs + evidence probes only)

## Verification (proposed)

A spike ships no game code — Gates 1/1b unaffected (the two probes are
`tools/`/`tests/tools/` scripts run headless, never wired into the suite; no
re-pins owed). The spike's own bar was the recorded evidence and the owner's
read of the findings (Gate 3): the answers to questions 2 and 3 in plain
language, and the pick.
