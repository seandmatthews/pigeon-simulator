# T-229 — The MuteAssets pigeon swap: the $2.99 bird becomes the player pigeon

- **Status:** done (Gate 3 open: the owner flies the new bird) ·
  **Category:** visual-design · **Value (1-5):** 5 ·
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

- [x] The purchased files inspected and recorded (stats + clip list + the
      dive-gap confirmation) BEFORE any repo change — glb_stats: 2,060 tris /
      12 bones (Root/Body/Head/Tail/WingL/R + legs) / the 10 clips verified
      against the README's table; license text read and shipped beside the
      asset
- [x] The player bird is the MuteAssets pigeon; the old glb removed from the
      asset tree (recoverable from history); `assets/CREDITS.md` credited
- [x] The six `drive()` clips resolve to the new sources — five aliased
      (stand←Idle, waddle←Walk, peck←Peck, flap←Fly, glide←Glide) and **Dive
      authored, not stubbed**: wings slerped Glide→Idle 0.65 (the old
      dive_lift 0.05 / dive_sweep 1.0 intent, rebuilt in the pack's own
      quaternion convention), legs trailing from Fly, keyed at Blender 5.2.2
      headless into the committed glb (11 clips total)
- [x] Scale/collision pins re-pinned and green — the scene row is now
      `pigeon_muteassets_visual` (2.23× — body length matches the old
      sculpt's 0.80 m gameplay read; the model's feet sit on its origin so
      the −0.292 drop is gone; the pivot pose-tracking arms unchanged)
- [x] `web_bird_bytes` row green: bird source footprint 0.41 MiB (≤ 1.5);
      **the export census answers the ETC2 question better than planned** —
      the embedded texture imports LOSSLESS (81 KB ctex, no `.s3tc`), so the
      build ships ZERO VRAM-compressed textures at all: the T-223 §1 phone
      defect is dead by construction, not by variant management
- [x] Full Gate 1b green — 0 failures, 167 checks (the suite grew by one
      row); Gate 2 ok=true — `poses=DIVE,FLAP,GLIDE,PECK,STAND,WADDLE` all
      played by the aliased clips, splats=19, eaten=8, 140 fps
- [ ] **Gate 3 (owner): fly the new bird** — the look pick confirmed in
      motion, not just in stills. **The agent frame-step flight pass rode
      alongside (2026-11-29, sessions `t229fly`/`t229face`, the T-140
      pause/step protocol): all six poses verified in-engine at game speed —
      STAND (feet planted on the lawn, ground line holds), Idle (subtle held
      looks), WADDLE (stride + head-thrust compose, no double-bob), GLIDE
      (wings open, clean flying silhouette), FLAP (wings-up mid-beat distinct
      from glide), DIVE (the authored clip: wings swept to the flanks, legs
      trailing — the stooping read), PECK (dip-and-return complete at the
      retimed 0.4 s), landing (wings fold tight, the face reads friendly).**

      **THE FIRST FLIGHT PASS HAD A HOLE THE OWNER'S QUESTION CAUGHT: "and
      the bird is the right way 'round?" — it wasn't.** The pack's glb is
      authored facing +Z (the glTF front convention) while the game's yaw
      treats -Z as forward, so every first-pass frame showed the bird's FACE
      to the chase camera while it moved away — flying backwards. The agent
      pass graded pose reads and missed the facing entirely (the
      fresh-eyes lesson, again: recognition beats inspection in one's own
      evidence). Fixed by the PI flip on the Model in `_ready`
      (pigeon_visual.gd — rotations live in scripts per repo convention) and
      re-verified in motion: walking away shows the back and trailing tail
      (`t229-facing-ground-back.png`), a 90° turn shows the head leading and
      the dark-tipped tail trailing (`t229-facing-turn-tail-trails.png`),
      and the glide shows back + tail-fan toward the camera, head into the
      flight (`t229-facing-glide.png`). The original backwards-facing
      evidence frames were removed. Three style notes stand for the owner's
      own flight: the pink legs are quite saturated (toy-bright), the neck
      texture smears slightly at the mid-peck bend, and the idle is very
      still (pigeon-true, tunable via `idle_head_bob`). The owner's own
      flight stays the sign-off.**

## The bytes (the census, before → after)

| Measure | T-108 sculpt | MuteAssets pigeon |
|---|---|---|
| pck total | 44.07 MiB | **21.30 MiB** |
| bird share | 22.98 MiB (48% of pck) | **0.19 MiB** |
| textures | six 2048² S3TC ctex, 21.34 MiB | one 1024² lossless ctex, 81 KB |
| shipped VRAM-compressed textures | 6 (S3TC-only — phone-broken) | **0** |

## Implementation record (2026-11-29, direct loop — the routing note)

The ticket planned pipeline routing per T-124; the implementing session ran
it direct instead (the pipeline workflow tooling is not reachable from that
session), with the full machine gate set run live (Gate 1/1b/2 above) and
the owner's Gate 3 deferred open. The Blender authoring path (headless
5.2.2, the pack's slotted-action API, keyframe_insert with the original
.blend never saved) is recorded in the ticket for the next sculpt work.

## Verification (proposed)

Gate 1b — re-pins (scale/collision/silhouette rows) + the new
`web_bird_bytes` row; Gate 2 autoplay; the before/after probe renders ride
the ticket. Routing note above.
