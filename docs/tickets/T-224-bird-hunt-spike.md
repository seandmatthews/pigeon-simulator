# T-224 — The bird hunt: find / import / animate a better pigeon from the internet

- **Status:** done (2026-11-29: 30+ screened, 8 rendered in-engine; the
  owner picked MuteAssets "Low Poly Birds" — carried into T-229) ·
  **Category:** visual-design (spike phase) ·
  **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-223's census (the byte law the winner inherits) · owner
  direction 2026-11-29
- **Refs:** T-108/T-109 (the current bird's adoption + rig contract) ·
  T-223 §0 (textures are the bytes — 21.34 MiB of the pck; mesh only 1.64) ·
  the people-rig import lessons (retargeting burns) · the fresh-eyes critic
  lessons (the owner's eye outranks agent self-judgment)

## Why — the owner's call, 2026-11-29

"The current bird sucks and we need a better one. We can rebuild the
animations if we have to. Get a spike together for finding / importing /
animating a bird from the internet. Free is preferred, but we could shell out
a couple bucks if we wanted."

That re-routes this ticket: the sourced-model route is now the PRIMARY route,
look-driven, with animation rebuild explicitly authorized as a cost — not a
disqualifier. The texture-diet plan (the census's compress-in-place route)
demotes to the zero-risk fallback column in the comparison AND as the fix
that must land for whichever bird wins (the T-223 §1 defect — zero ETC2/ASTC
variants in the web export, bird broken on iOS — applies to ANY bird's
textures). Budget: free preferred; paid acceptable up to ~$25 ("a couple
bucks" read generously).

## What the spike does

1. **Screen the market** (this phase, findings in-ticket): pigeon/dove/bird
   candidates across Sketchfab, CGTrader (the owner's link — 160 results),
   BlendKit (the owner's nomination — "Fully Rigged Pigeon", 8.3k polys,
   rigged, NO animations, subscription-gated), TurboSquid, itch.io,
   Quaternius/Kenney (CC0, house precedent — the people and cars are
   Quaternius/Kenney), OpenGameArt, Poly Pizza. Per candidate: license,
   price, poly count, texture sizes, clips included vs the six the game
   drives (dive / flap / glide / peck / stand / waddle — the T-109 set),
   format, URL. Sketchfab note: downloads are account-gated — that lane
   needs the owner's account or stays screening-only.
2. **Download what fetches without an account** into scratch
   (`bird-spike-scratch/`, outside the repo; downloads never run as code).
   Paid candidates get price-flagged for the owner to purchase if wanted.
3. **Inspect**: per-file stats (glb JSON parse — the T-223 census tooling
   pattern), skeleton shape, clip list, texture inventory, license text
   saved beside the file.
4. **In-engine probe**: import each viable candidate into a scratch Godot
   scene at the pigeon's scale (2.6 / y −0.292 reference), rendered at the
   SAME vantages for every candidate — close-up grounded (the peck read),
   mid-air glide, the silhouette vantage — PLUS the current bird at the same
   vantages as the baseline (the owner's "sucks" gets a face, so the delta
   is judgeable).
5. **Animation-gap analysis**: per candidate, the six needed clips vs what
   ships — "ships all six", "ships flappable subsets (flap/glide/walk)",
   "rig-only, all six rebuilt" — with a rebuild-cost read (Blender 5.2.2 is
   installed; the people-rig lessons apply: hand-chain bone globals,
   touch-the-glb doesn't re-import).
6. **The deliverable**: the candidate table + the render set, recorded in
   this ticket. The OWNER picks the bird (Gate 3 — the look is theirs, per
   the fresh-eyes lesson: agents don't grade their own bird). The pick mints
   the implementation ticket(s): swap + animate + the texture/ETC2 fix the
   census already prices.

## What the winner inherits (from T-223, non-negotiable)

- **Textures are the bytes**: the winner's textures get the same treatment
  (resolution diet, ≤ ~5 MiB bird contribution target) — a 4K-textured
  marketplace bird re-created the 21.34 MiB problem the day it landed.
- **ETC2/ASTC variants must ship in the web export** (the T-223 §1 defect)
  for the winner's textures.
- **The T-109 `drive()` contract re-derives deliberately** — 6 clips by
  those names, the scale/collision pins re-pinned — never silently.
- License: CC0/CC-BY/royalty-free only; CC-BY credited in
  `assets/CREDITS.md`; paid licenses' terms recorded beside the asset.

## Findings (2026-11-29 — the spike executed)

### The candidate table

Screening: 30+ candidates across Sketchfab, CGTrader, TurboSquid (403-blocked
from this environment — rows unverified at page level), BlendKit, itch.io,
OpenGameArt, poly.pizza. Two researchers; the free-direct ones downloaded and
parsed (marked verified). Disqualified on license: PSX Pigeon + British Show
Racer (CC-BY-**NC**), Sketchfab "Free Standard" listings, all white-dove
wrong-species variants.

**A · Free, no account — downloaded, converted, RENDERED in-engine**
(probe: `tests/tools/bird_probe.gd`; every bird normalized to a 36 cm body
on the same stage; close-up renders in `docs/tickets/media/t224-*.png`):

| Candidate | License | Look (close-up) | Tris | Rig | Clips shipped | Gap vs the 6 verbs |
|---|---|---|---|---|---|---|
| **Mourning Dove** (Poly by Google, poly.pizza) | CC-BY | **best free look rendered** — clean warm low-poly dove, proper feet/eye | 966 | **none** | none | ALL 6: rig + clips from scratch |
| dudecon Bird (peripheralarbor.com + Sketchfab) | CC-BY | passable white/dark pigeon, FLYING rest pose | 1,420 | 422-bone feather rig | 2 exported (Flapping, Landing; source claims 5 — idle/gliding/takeoff stashed in the .blend) | 4 (idle, peck, stand, waddle) |
| Quaternius "Pigeon" (poly.pizza) | CC0 | **a purple cartoon BLOB bird** ("Pigeon_Blob_Eyes" — cute, wrong species-read) | 2,184 | yes (4 bones) | 9: Idle, Walk, Bite_Front, Dance, Death, HitReceive, Jump, No, Yes | flight set (flap/glide/dive) + retexture |
| OGA mujtaba pigeon (rigged) | CC0 | untextured white, messy bind pose | 1,530 | yes (13 bones) | 3: flap-wings, idle, legs-up | textures + 3-4 clips |
| OGA gonzalfj bird | CC0 | untextured white flying | 1,428 | yes (19) | 1 | textures + 5 clips |
| OGA PantherOne bird | CC-BY 3.0 | untextured blob | 324 | yes (10) | 1 | everything |
| Quaternius "Ernest" / Trash Dove | CC0/CC-BY | toy birds, wrong read | ~1k | none | none | everything |

**B · Free, gated behind a FREE Sketchfab account** (screened via API, not
rendered): **Pigeon Quest: The Warrior** (Ourka art, CC-BY — 15,360 tris,
6× 2048² maps, the best free close-range LOOK found, but zero rig → full
6-clip rebuild), xyina124 Animated pigeon (59.6k tris, 4K textures — as heavy
as the bird being replaced), kenchoo Pigeon (6.9k tris, 2× 1024², 1 clip),
plus 6 more CC-BY rows in the run record.

**C · Paid, IN budget (owner purchase):**
- **MuteAssets "Low Poly Birds" — $2.99** (muteassets.itch.io): 5 birds incl.
  a pigeon, **10 clips each — Idle, Walk, Peck, Flap, Take Off, Fly, Glide,
  Land, Hit, Death — the game's six verbs covered almost name-for-name**,
  Godot-targeted .glb + .blend (Blender 5.2) source, clean commercial
  license. The budget champion on total effort by a wide margin.
- SoltorchGames "Animated Low Poly Birds – Lowlands" — $5: mourning dove with
  **29 clips** (peck, preen, flight...), consistent names, .blend rigs.
- Inletzone "Super Pigeon" — ~$12-25: 9 clips, 31 bones, 5 skins; caveat:
  560 faces (subdivision-surface sculpt — bakes needed or it facets in Godot).
- vertexcat common birds — $7: no rig; skip.

**D · Paid, over budget (the premium option):**
- **holylights02 "Realistic Animated Rock Pigeon" — $129 list (has hit ~$50
  on CGTrader sales; verified page 2026-11-29)**: LODs 12,469→954 polys,
  4K PBR set, royalty-free, **34 named animations — the game's six map 1:1
  (flying/gliding/descending/eating×3/lookingAround/walking) PLUS `pooping`,
  landing, takeoff, air+ground turns, attack, sleep/stretch/clean cycles**.
  Buyer review: "for 50 bucks this is the best option on CGTrader if you're
  on a budget." The perfect-fit premium pick; ~4K textures will need the
  T-223 diet either way.

**E · Fallback:** the current bird dieted per T-223 §0 (bird 23 → ~6 MiB,
zero rig risk) + the ETC2 fix — the do-nothing path if every candidate fails
the owner's eye.

### What the baseline render showed

The current bird at the same vantage (`t224-baseline_current-closeup.png`):
a smooth, near-featureless white-gray body, a smeared green neck patch,
hard slab-like tail plates — the owner's "it sucks" has a face: it reads as a
plastic ornament, not a pigeon.

### Probe lessons (reusable, paid for in debugging)

- During a SceneTree script's `_init`, nodes do not report in-tree — every
  `global_transform` silently falls back to LOCAL, dropping baked parent
  scales (the Quaternius armature's ×100). The probe waits two frames before
  measuring anything.
- Skinned candidates need their scale basis from the largest real mesh's
  global AABB (bind-pose boxes and bone-union heuristics both lie in
  different directions); degenerate (flat/empty) meshes are skipped, and
  manual `BIRD_SCALE`/`BIRD_NO_CENTER` overrides exist for stubborn rigs.

### Animation-gap read (the six verbs: dive / flap / glide / peck / stand / waddle)

Only the PAID candidates ship the verb set today: MuteAssets ($2.99, all six
+ Hit/Death), Soltorch ($5, 29 clips), holylights02 ($129, all six + poop).
Among the free rendered candidates the best cases are dudecon (2 flight
clips + a working feather rig; 4 ground verbs to author) and the Quaternius
blob (Idle/Walk/Bite exist; flight + species-look wrong). Every free LOOK
leader (mourning dove, Pigeon Quest) needs the full rig+clip build — which
the owner has authorized, but it is the expensive path.

## Acceptance criteria (spike phase)

- [x] The candidate table recorded: ≥ 8 screened across ≥ 4 sources, each
      with license / price / poly / textures / clips / format / URL
- [x] Every no-login free candidate downloaded and inspected (stats + clip
      list + license text; two converted .blend→.glb via Blender 5.2.2
      headless)
- [x] The in-engine render set recorded: every viable candidate + the
      current bird, same three vantages, same 36 cm normalization
- [x] The animation-gap column filled for every candidate
- [x] **The owner's pick recorded — 2026-11-29: MuteAssets "Low Poly Birds"
      ($2.99)**, the budget champion (all six verbs + Hit/Death authored,
      Godot-targeted GLB, Blender 5.2 source, house style). The
      implementation ticket is minted as
      [T-229](T-229-muteassets-pigeon-swap.md); the owner purchases the pack
      ($2.99, itch.io) as the first step — the files are the one thing this
      repo cannot fetch itself.
- [x] No repo code changed (docs + evidence probes only; the repo's bird is
      untouched until the pick — `tests/tools/bird_probe.gd` is the one
      committed tool; candidate files stay untracked in scratch)

## Verification (proposed)

A spike — no game code, no gates moved. The evidence is the candidate table,
the downloads' inspection records, and the render set. The owner's read of
the renders is the Gate 3; their pick closes the spike phase and mints the
implementation work.

## Risks

- **The rig-bridge cost is real** (the people-rig marathon's lessons live
  here) — but the owner pre-authorized animation rebuild, so the spike's job
  is to PRICE it per candidate, not to scare off the route.
- **Sketchfab's login wall** caps the free-candidate pool; if the best
  candidates sit there, the owner's account (or the ~$25 purchase lane)
  unblocks it.
- **"Better" is the owner's eye** — the spike's renders must include the
  current bird as baseline so the pick is a delta, not a vibe.
- **The tone fence holds**: no trademarked mascots (no real-university
  Cy-lookalikes); a plain rock dove / city pigeon family only.
