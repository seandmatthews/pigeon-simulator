# T-295 — Binary runtime cache for `ames_core.json` (boot parse & Web WASM RAM)

- **Status:** proposed · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-171, T-228
- **Refs:** `scripts/ames_data_pack.gd`, `data/ames/ames_core.json`, `tools/ames_distill.py`, `tools/bake_ames_chunks.gd`, `export_presets.cfg`.

## Why

At boot, `AmesDataPack` parses the **4.45 MB** `data/ames/ames_core.json` via `JSON.parse_string()` on the main thread. In GDScript/WASM:

- Parsing a multi-megabyte JSON into deeply nested `Dictionary`/`Array` trees takes hundreds of milliseconds of synchronous main-thread work.
- It keeps a large heap of `Variant`s resident in memory — including fields only needed by the offline chunk baker (`ames_baker.gd`), not at runtime — which increases peak WASM memory on iOS Safari where tab OOM limits are tight.

## What

1. Audit which sections/fields of `ames_core.json` are actually read at runtime by `AmesDataPack` vs. only by `tools/bake_ames_chunks.gd`.
2. Generate a compact binary runtime pack (e.g. Godot `FileAccess.store_var()` / binary `.res` resource containing only runtime-needed fields with packed vector arrays where helpful) as part of the offline distill/bake pipeline (`tools/bake_ames_chunks.gd` or a dedicated step).
3. Update `AmesDataPack` to load the binary runtime cache first (falling back to `ames_core.json` in dev if absent) and exclude the raw JSON from Web `.pck` exports once the binary cache is committed and verified.

## Acceptance criteria

- [ ] Runtime pack loader reads a compact binary cache at boot without calling `JSON.parse_string()` on `ames_core.json`
- [ ] Boot load time and Web `index.pck` size before/after are measured and recorded here
- [ ] All `AmesDataPack` accessors return equivalent data; Gate 1 + Gate 1b + Gate 2 pass identically on the basement box
- [ ] Generator script reproduces the binary cache deterministically (never hand-edited under `data/ames/`)

## Verification

Regenerate via the tool script, run Gate 1 + Gate 1b + Gate 2 on the basement box, and compare Web `index.pck` size and boot time before/after.
