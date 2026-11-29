# T-224 — A lighter pigeon: cut the 29 MB bird to single-digit megabytes — sourced replacement or compressed-in-place, the owner picks the look

- **Status:** proposed · **Category:** visual-design · **Value (1-5):** 5 ·
  **Risk (1-5):** 3
- **Depends on:** T-223's byte census — **LANDED 2026-11-28** (its §0/§2
  answer step 1 already)
- **Refs:** T-108/T-109 (the current bird's adoption + the rig contract) ·
  T-209 §5 lever (1) · owner 2026-11-28: "find and download an open source 3D
  model of a pigeon that costs fewer megabytes"

## Why

The bird's model assets are **29 MB — two-thirds of the 44 MB pck** and the
single biggest thing between the game and a phone download (T-209 §5). The
owner directed this lever at the Option A pick. The whole desktop download is
81.7 MB; this ticket is the largest single bite out of it.

## What

### 1 · What the bird cost IS — ANSWERED by the T-223 census (2026-11-28)

The census measured it: the bird is **~23 MiB of the 44 MiB pck, of which
TEXTURES are 21.34 MiB (48% of the whole pck)** — two 2048² normal maps
(5.33 MiB each) and four 2048² albedo/roughness maps (2.67 MiB each), all
S3TC — while the mesh+rig scene is just 1.64 MiB (64.7k tris, the 6 T-109
clips). So the route is decided by data: **compress-in-place** — re-import
the six textures ETC2/ASTC (mobile-safe; see T-223 §1's defect: the pck ships
zero ETC2 variants today) with a resolution diet (albedo stays the
highest-res map; normals 1024²; roughness 1024² or dropped/merged) targets
~2.5–5 MiB for the whole bird with the sculpt untouched. **The sourced-model
route demotes to a style option** — no bytes require it. Meshopt on the 1.64
MiB scn is an optional extra ~0.8 MiB with the T-109 rig contract as the
tripwire.

### 2 · The sourced-candidate route (the owner's named ask)

Open-source pigeon models catalogued, each with **license + bytes + poly
count + animation state** recorded. License bar: CC0 or CC-BY only; CC-BY
attribution goes in `assets/CREDITS.md` per repo convention. The house already
builds on Quaternius people and Kenney cars (T-124), so low-poly sourced
birds have precedent — and they change the player bird's LOOK, which is
exactly why step 3 exists.

### 3 · The look bar is the owner's, and it is high

The current bird was sculpted, variant-explored and personally adopted through
the Blender loop (T-108, 2026-10-05). A silent swap is not acceptable.
Deliverable: **side-by-side in-game renders** — current bird vs
compressed-in-place bird vs each sourced candidate, same vantages, the T-170
hidden-window pattern — with the byte price under each. ONE owner pick
recorded before implementation proceeds.

### 4 · The rig contract is the tripwire

T-109's `drive()` contract — 6 clips, rest pose vertex-identical, scale 2.6 /
y −0.292, the yaw pins — must hold untouched or be re-pinned deliberately. A
sourced model arrives with a different skeleton: **re-rigging cost priced
before the pick**, not discovered after. The people-rig import lessons apply
(import context has no tree; hand-chain bone globals; touching the glb does
not re-import).

### 5 · Mobile texture policy

If textures exist in either route: the web GL renderer's compressed formats,
the import presets per the spike's lever inventory.

## Acceptance criteria (proposed)

- [ ] The census row read; the route decision (compress / replace / both)
      grounded in what the 29 MB actually is
- [ ] Candidates catalogued with license, bytes, poly count, animation state;
      CC-BY credited in `assets/CREDITS.md` if adopted
- [ ] The side-by-side in-game render set recorded (current vs each option,
      same vantages)
- [ ] The owner's look-vs-bytes pick recorded BEFORE implementation
- [ ] The adopted bird's pck share lands at ≤ 5 MiB (the census-backed target:
      textures 21.34 → ~2.5-5 via ETC2/ASTC + the resolution diet; mesh scn
      1.64 optional −0.8 via meshopt), with the before/after byte table — and
      the exported pck contains ETC2/ASTC variants (the T-223 §1 defect fixed:
      zero S3TC-only textures remain in the web export)
- [ ] The T-109 `drive()` contract holds or its re-derivation is recorded;
      the silhouette and scale Gate 1b rows green on the adopted bird
- [ ] Full Gate 1b green; Gate 2 `ok=true`
- [ ] Gate 3 (owner): fly the adopted bird — "does it still read as my
      pigeon" — recorded

## Verification (proposed)

Gate 1b — the existing bird rows (`pigeon_silhouette_contrast`, the
scale/collision pins) re-run and re-pinned as needed, plus a new
`web_bird_bytes` row pinning the pck share. Gate 2 unchanged. Gate 3 the line
above.

## Risks

- **The look trade is real.** A Quaternius-class sourced bird reads stylized
  next to the sculpted current one; the owner may reject every candidate — in
  which case compress-in-place carries the ticket and the byte target bends to
  what the sculpt honestly reaches.
- **Rig re-derivation is the silent trap** (T-139's ×100 arm lesson lives
  here). Price it before the pick.
- **Routing:** implementation rides the pipeline (the bird is the game's
  presentation core; its bars re-derive). The sourcing leg could forge-route
  (research + reference discipline) if the owner wants it — skippable if the
  census narrows the answer to compress-in-place.
