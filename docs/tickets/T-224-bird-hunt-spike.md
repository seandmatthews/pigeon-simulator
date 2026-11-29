# T-224 — The bird hunt: find / import / animate a better pigeon from the internet

- **Status:** doing · **Category:** visual-design (spike phase) ·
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

## Acceptance criteria (spike phase)

- [ ] The candidate table recorded: ≥ 8 screened across ≥ 4 sources, each
      with license / price / poly / textures / clips / format / URL
- [ ] Every no-login free candidate downloaded and inspected (stats + clip
      list + license text)
- [ ] The in-engine render set recorded: every viable candidate + the
      current bird, same three vantages, same scale reference
- [ ] The animation-gap column filled for every candidate
- [ ] The owner's pick recorded in this ticket; the implementation
      ticket(s) minted from the pick
- [ ] No repo code changed (docs + scratch probes only; the repo's bird is
      untouched until the pick)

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
