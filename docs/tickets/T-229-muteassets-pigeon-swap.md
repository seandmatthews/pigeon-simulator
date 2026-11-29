# T-229 — The MuteAssets pigeon swap: the $2.99 bird becomes the player pigeon

- **Status:** proposed · **Category:** visual-design · **Value (1-5):** 5 ·
  **Risk (1-5):** 3
- **Depends on:** T-224's pick (2026-11-29 — MuteAssets "Low Poly Birds") ·
  **THE OWNER'S $2.99 PURCHASE** at muteassets.itch.io/low-poly-birds (the
  one step this repo cannot do — the files must exist before anything below
  runs) · T-223's census law (the winner's textures get the diet + ETC2 fix)
- **Refs:** T-224 (the spike: candidate table, gap analysis, probe lessons) ·
  T-108/T-109 (the current bird + the drive() contract this swap re-derives) ·
  T-124 (the people/cars swap precedent — routing) · T-223 §1 (the ETC2
  defect this swap's textures fix)

## Why

The owner played the render-off and picked the MuteAssets pack (2026-11-29):
a pigeon whose **10 authored clips already cover the game's six verbs**
(Idle≈stand, Walk≈waddle, Peck≈peck, Flap≈flap, Fly≈flap-flight, Glide≈glide,
Take Off/Land≈transitions, Hit/Death≈spare) on a deliberately Godot-targeted
.glb with a Blender 5.2 source, at 1,628–2,060 tris and one shared 1024²
texture — the bird's pck contribution drops from ~23 MiB to well under 1 MiB,
and the ETC2 fix rides the new textures. Style: chunky low-poly matching the
Quaternius people + Kenney cars the city already uses.

## What

1. **Acquire** (owner): buy the pack, download, hand over the files (or point
   at the download dir). License text saved beside the asset;
   `assets/CREDITS.md` gains the MuteAssets line.
2. **Baseline first**: run `tools/glb_stats.py` + `tests/tools/bird_probe.gd`
   on the purchased pigeon glb BEFORE any change (the exact tri count the
   listing gives only as a pack range, plus its true rest pose, scale, and
   clip list) — the swap's before/after evidence.
3. **The swap**: replace `assets/models/pigeon_realistic/` as the player bird
   (the old glb stays in git history per the T-108 precedent). Scale
   re-derived to the pigeon reference (36 cm body; the T-108/T-109 scale/yaw
   pins re-pinned deliberately). The 6-clip remap: stand←Idle, waddle←Walk,
   peck←Peck, flap←Flap, glide←Glide, **dive←authored** (the pack has no
   dive — one wings-tucked pose authored in Blender on its 12-bone rig, the
   authorized animation-rebuild budget). The `drive()` contract re-derives:
   same 6 clip NAMES, same call surface, new sources.
4. **Texture work**: the pack's shared 1024² texture re-imported with
   **ETC2/ASTC variants enabled** (the T-223 §1 defect dies with this swap);
   VRAM sizes pinned; `web_bird_bytes` Gate 1b row lands (bird pck share +
   zero S3TC-only textures in the web export).
5. **Feel re-derivation**: the flap cadence drives the flight model — the
   swap may change flap timing feel; the flight-model constants stay frozen
   (T-176 law) unless a bar re-derives, and the reviewer flies the swap.

## Acceptance criteria (proposed)

- [ ] The purchased files inspected and recorded (stats + clip list + the
      dive-gap confirmation) BEFORE any repo change
- [ ] The player bird is the MuteAssets pigeon; the old glb removed from the
      asset tree (recoverable from history); `assets/CREDITS.md` credited
- [ ] The six `drive()` clips resolve to the new sources (dive authored, not
      stubbed); scale/collision pins re-pinned and green
- [ ] `web_bird_bytes` row green: bird pck share ≤ 1.5 MiB, ETC2/ASTC
      variants present, zero S3TC-only textures in the web export
- [ ] Full Gate 1b green (the citizen/scale rows re-pinned as needed); Gate 2
      ok=true with the new bird flying/eating/landing
- [ ] Gate 3 (owner): fly the new bird — the look pick confirmed in motion,
      not just in stills

## Verification (proposed)

Gate 1b — re-pins (scale/collision/silhouette rows) + the new
`web_bird_bytes` row; Gate 2 autoplay; the before/after probe renders ride
the ticket. Routing: pipeline per the T-124 precedent (the bird is the
presentation core; its bars re-derive).
