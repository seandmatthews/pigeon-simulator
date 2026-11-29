# T-223 — Web-mobile spike: every lever to a phone-workable build, measured

- **Status:** proposed · **Category:** platform (spike) · **Value (1-5):** 5 ·
  **Risk (1-5):** 1
- **Depends on:** the web-fork pick (T-209 §5 — **Option A, owner 2026-11-28**)
- **Refs:** T-209 §5 (the one-pager this widens) · T-118/T-129/T-131/T-212
  (the web build, the loader, the boot law, the deploy wire) · T-220
  (the chunk bounds that make streaming plausible)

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
the tickets. It touches no production code.

## What (all findings recorded in this ticket; scratch probes only)

### 1 · The download census — measured, not estimated

A byte-accurate breakdown of the current export: pck internals per asset
family (pigeon model, Ames bake, third-party, audio, textures, fonts,
scripts), the wasm and js separately, then **sizes measured over the actual
wire** — the testing deploy (T-212) with Caddy's brotli/gzip really applied.
T-209 said the pck "compresses substantially" without measuring; nothing in
this ticket gets to be an estimate. Tool shape: a headless export plus a pck
directory listing (the PCK format is documented; a small headless listing
scene or a python PCK reader both work). This table is what every other lever
prices against, and T-224's step 1 reads it.

### 2 · Device detection — answer the owner's question

Where it can live, both proven:

- **The loader shell** (`tools/web-shell/index.html` — plain JS before the
  engine boots): `pointer: coarse` media query, `navigator.maxTouchPoints`,
  UA class, screen size. This is the strong form: the shell decides **which
  build to download** (slim phone vs full desktop) and which UI to show
  (the T-119/T-130 touch controls already exist; detection decides who sees
  them) before paying a single byte of wasm.
- **In-engine**: `JavaScriptBridge.eval` on web — a re-check after boot for
  quality tiering.

Honest limits recorded in the findings: tablets and touch-laptops blur the
classes — detect per-capability, never per-brand; detection gates UI tier and
download choice, **never world content** (the T-184/T-202 cutover law). Probe
as a scratch test page run against the real hosted shell via the browser
tooling — the tree's `tools/web-shell/index.html` carries uncommitted owner
work and is not a probe surface.

### 3 · Progressive map streaming — answer the owner's question

The owner's sketch: boot a minimum viable map (the campus itself), download
more as you fly a direction. The terrain is unusually favorable — the bake is
ALREADY 553 independent per-chunk JSON files with a chunk-bounds system
(T-220), and boot is already phased with a paint between steps (T-129). Assess
both shapes and pick one:

- **Chunk-JSON over HTTPRequest** mounted through the same builder path: boot
  downloads the spawn-region chunks + a low-detail halo, prefetches in the
  flight direction (a pigeon at cruise gives a 300 m ring minutes of warning),
  evicts behind.
- **Split pck files** mounted at runtime via `ProjectSettings.load_resource_pack`.

Costs to price honestly:

- wasm parse cost per chunk on the single-threaded build;
- the **resident→windowed world change**: the 2100 whole-world draw ceiling
  and the `ames_world_render_budget` row assume every chunk resident —
  streaming re-derives that law (a resident-window budget with add/evict);
- what lives OUTSIDE the per-chunk files (heroes, citizens, the traffic
  graph's 1,035 street entries, the text ledger) and must ride the core
  download with the spawn region;
- the gate-suite impact: the cutover ledger pins the committed bake identity —
  streaming needs its own pinned law (chunk fetch determinism, the window
  state machine, an eviction budget);
- offline fallback: desktop keeps the single-file resident build; streaming is
  a **web delivery mode**, not a world-content flag — argue that seam against
  the no-flags law in the findings, explicitly.

### 4 · The remaining lever inventory, priced

Every candidate carries four numbers (download MB | boot seconds |
phone-frame impact | effort estimate):

- in-place bird compression (gltfpack/meshopt quantization + decimation — if
  the photoreal-loop bird is dense vertex-colored mesh, this may reach single
  digits with a near-identical bird; priced beside T-224's sourced models),
- texture import policy for web GL (lossless PNG in the pck vs compressed —
  download AND phone RAM),
- the third-party ~4 MB itemized,
- an audio census (never yet counted),
- the boot slice — T-225 carries the work; this spike folds its measured
  numbers into the table,
- Godot 4.7 template/web options that actually exist (no vibes),
- HTTP caching / service-worker behavior for repeat visits (the loader shell
  is the place).

### 5 · The exit

The lever table ranked, and **new tickets minted from the findings** (detection
UI, the slim-build split, streaming — each only if the numbers earn it). The
spike is done when the owner reads the findings and records the build-order
pick in this ticket.

## Acceptance criteria (proposed)

- [ ] The byte census table recorded — per family, measured over the wire with
      the real Caddy config, not estimated
- [ ] The device-detection verdict recorded, with a working probe demonstrated
      against the real hosted shell (mechanism, limits, what it enables)
- [ ] The streaming verdict recorded — possible/not, recommended shape, priced
      costs, what rides the core download, the gate-law impact, the
      no-flags-seam argument
- [ ] The lever table complete — every lever with its four prices
- [ ] New tickets minted from the findings; the owner's build-order pick
      recorded in this ticket
- [ ] No production file changed (docs + scratch probes only)

## Verification (proposed)

No GDScript changes — Gates 1/1b re-run as normal sanity before commit. The
spike's own bar is the recorded evidence plus the owner's read of the findings
(Gate 3): the answers to questions 2 and 3 in plain language, and the pick.
