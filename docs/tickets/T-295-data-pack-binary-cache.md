# T-295 — Binary runtime cache for `ames_core.json` (boot parse & Web WASM RAM)

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-171, T-228
- **Refs:** `scripts/ames_data_pack.gd` (`load_pack`, `_read_cache`, `_read_json`), `tools/bake_pack_cache.gd`, `data/ames/ames_core.bin`, `export_presets.cfg`, T-274.

## Why

At boot, `AmesDataPack` parses the **4.45 MB** `data/ames/ames_core.json` via `JSON.parse_string()` on the main thread. In GDScript/WASM:

- Parsing a multi-megabyte JSON into deeply nested `Dictionary`/`Array` trees takes hundreds of milliseconds of synchronous main-thread work.
- It keeps a large heap of `Variant`s resident in memory — including fields only needed by the offline chunk baker (`ames_baker.gd`), not at runtime — which increases peak WASM memory on iOS Safari where tab OOM limits are tight.

## What

1. Audit which sections/fields of `ames_core.json` are actually read at runtime by `AmesDataPack` vs. only by `tools/bake_ames_chunks.gd`.
2. Generate a compact binary runtime pack (e.g. Godot `FileAccess.store_var()` / binary `.res` resource containing only runtime-needed fields with packed vector arrays where helpful) as part of the offline distill/bake pipeline (`tools/bake_ames_chunks.gd` or a dedicated step).
3. Update `AmesDataPack` to load the binary runtime cache first (falling back to `ames_core.json` in dev if absent) and exclude the raw JSON from Web `.pck` exports once the binary cache is committed and verified.

## Acceptance criteria

- [x] Runtime pack loader reads a compact binary cache at boot without calling `JSON.parse_string()` on `ames_core.json` — it reads `data/ames/ames_core.bin`; "compact" it is not (it is 4% larger than the JSON — the Record has the numbers)
- [x] Boot load time and Web `index.pck` size before/after are measured and recorded here
- [x] All `AmesDataPack` accessors return equivalent data; Gate 1 + Gate 1b + Gate 2 pass identically on the basement box — the cache equals a fresh parse of the committed JSON tree for tree and the pack the accessors hold is that parse; `ames_bake_determinism` re-bakes the committed manifest hash from the cache. `box.py gate 61e3b05`: GATE1 PASS, GATE1B PASS checks=208 (207 + this ticket's row), GATE2 PASS ok=true fps=58 floor=30. Web export on the same tree: `index.html/.js/.wasm/.pck` present, 0 `SharedArrayBuffer` matches, the pack carries the cache and no JSON
- [x] Generator script reproduces the binary cache deterministically (never hand-edited under `data/ames/`)

## Verification

Regenerate via the tool script, run Gate 1 + Gate 1b + Gate 2 on the basement box, and compare Web `index.pck` size and boot time before/after.

## Record (2026-12-24)

**Measured before touching anything** (`tools/probe_boot_breakdown.tscn`, the box, headless): the parse is **105–123 ms** native — not "hundreds" — and it is the one-time cost that lands in whichever boot slice first reads the city (`city_visuals_0` until T-292 found it). It also holds the JSON as a `String` while parsing: 4,707,591 characters, **18.8 MB** of UTF-32 on top of the 34.1 MB tree.

**The audit.** Runtime readers are the parking system (parking, water, rail, buildings for the depot rule), the traffic graph (streets, rail, meta), the world (water, streets, rail, parks, pois, buildings at one site), ped zones, updrafts, venue signs and the pigeon map. Only `trees`, `trails` and `trees_planted` are baker-only — 147 KB of 4.7 MB — and the test harness re-bakes in-scene through the same loader. So the cache carries the whole tree and nothing was trimmed: **resident memory is the same tree either way**. What a binary cache can remove is the parse and the text buffer.

**What landed.** `tools/bake_pack_cache.gd` (a `SceneTree` tool, run through the box door like the chunk baker; AGENTS.md names the step) writes `data/ames/ames_core.bin`: the magic `AMESPKC1`, the source JSON's SHA-256, then the parsed pack as one Variant. It writes to a scratch file, reads that back, and only lets it take the name if the read equals the parse. `AmesDataPack.load_pack()` reads the cache first. The JSON stays the authority wherever it ships (a checkout, the harness): a cache stamped with another pack's hash is refused with an error naming the generator, and boot reads the JSON. The web export ships the cache alone. The cache is optional by construction — delete it and the loader reads the JSON again.

**The numbers** (the box, idle):

| | JSON | cache |
| --- | ---: | ---: |
| file | 4,708,724 B | 4,897,680 B (+4%) |
| gzip -9, a stand-in for the server's zstd | 569,004 B | 678,523 B (**+19%**) |
| native load (the row, 6 runs) | 97–100 ms | **64–67 ms** |
| cold `pack_load` in the probe | 105–123 ms | 75 ms |
| resident tree | 34,078,944 B | 32,985,156 B |
| peak while loading | ~52.9 MB (tree + text) | ~37.9 MB (tree + file buffer) |
| `index.pck` | 7,838,164 B | 8,041,756 B (+2.6%) |

**The trade-off, stated.** JSON text compresses better than binary doubles (a short decimal carries less entropy than a 52-bit mantissa), so the wire pays about **+110 KB** — 3.5% of the pack, 0.8% of a ~13.2 MB first load — for a third off the native parse and 15 MB off the load's peak. That is landed because the ticket asks for it and because the peak matters on iOS Safari. **Not measured:** the boot time under WASM, which is where the ticket expected its gain — only the native ratio (0.66) is. If T-274's wire budget wins instead, dropping the cache is deleting one file and two preset lines; no code changes.

**The trap the Web export check caught.** With the JSON excluded, the first export carried **no pack at all**: `all_resources` exports a `.json` (a known resource) and not a loose `.bin`. The cache is now named in `include_filter`, with the reason beside it. Census of the exported pack: `data/ames/ames_core.bin` 4,897,680 B in, no `ames_core.json`, `index.wasm` unchanged at 39,514,754 B with 0 `SharedArrayBuffer` matches, thread support off.

**The new Gate 1b row, `pack_cache`:** the harness's pack came from the cache; the cache is stamped with the committed JSON's SHA-256; the cache equals a fresh parse of that JSON tree for tree, and so does the pack the accessors hold; and `var_to_bytes` over the loaded tree is byte for byte the committed file's body — the generator reproduces it. `ames_bake_determinism` re-bakes from the cache and reproduces the committed manifest hash. **Red-proofs in the lane:** a cache with one stamp byte flipped → `was baked from another ames_core.json (stale) — run tools/bake_pack_cache.gd; reading the JSON`, the row FAIL naming both facts; no cache → the row FAIL `no pack cache … run tools/bake_pack_cache.gd`.

**T-292's number, closed here:** with the cache the cold water slice is its own 43 ms plus a 66–75 ms pack read, about 110 ms — under the 150 ms that ticket struck.

**Harness, riding this ticket:** `SIM_ONLY` runs now await one physics frame before the first scenario — a filtered run could open with a scenario the full list reaches only after many awaited frames, and `add_child` onto a busy tree root failed (`stepped_boot_pins` run alone died mid-flight; nothing in the game was wrong).
