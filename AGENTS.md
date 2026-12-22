# AGENTS.md

Guidance for AI agents (and humans) working in this repo. Read this before making
changes, and follow [`VERIFICATION.md`](VERIFICATION.md) before calling any change done.

## What this project is

**Pigeon Simulator** — a third-person 3D flight game in Godot. You are a pigeon in a
city: eat bread to survive, and earn points by pooping on tourists and their cars.
Design rationale lives in [`docs/DESIGN.md`](docs/DESIGN.md); work is tracked in
[`docs/tickets/`](docs/tickets/README.md).

**The world (T-177 cutover):** the game boots **Ames, Iowa** — the resident baked
world (`scripts/ames_world.gd` over the committed `data/ames/` pack + chunk bake),
spawn over Central Campus near the campanile. The world is selected by the
`Game.world` setting (`"ames"` is the default AND the only legal value since the
cutover; the pilot's `PIGEON_WORLD`/`AMES_AUTOPLAY` switches are accepted aliases).
The old procedural **Windrow city was retired at the cutover** (owner fork
2026-11-09, master plan §11.2 — no debug toggle): `city.tscn`/`city.gd` survive only
as the staged node `main.tscn` swaps away at `_ready` and as the base-class seam
(`AmesWorld extends City`) the citizen systems read — and since the **T-184 R2
cutover the town is ALIVE at every boot, nothing flag-gated**: since T-178 the
TRAFFIC system drives the real street graph (`scripts/ames_traffic_graph.gd`: a
live 14-moving + 12-parked car fleet with right-hand lanes, speed classes and the
rail-crossing facts), T-179 ported the T-166 calm etiquette onto those graph
routes, T-180 painted the real corners (crosswalks, stop bars, signals the
fleet obeys — and since **T-245 (2026-12-06)** each of the 410 stop signs
wears its "STOP" legend, one MultiMesh of textured quads over a baked Oswald
image at the real sign's proportion, visual-only, outside the R4 text
ledger), since T-181 the PEDESTRIAN ZONES put the people where Ames
actually has them (`scripts/ames_ped_zones.gd`: the Welch strip, downtown
Main, Central Campus, the LaVerne shore and the MU corner — pinned caps, T-165
gait constants, benches at the T-163 sit law, the crossing fence at T-180's
bands), T-182 staged the PARKING stock on the census curbs and lots
(`scripts/ames_parking.gd`; T-241's depot rule dresses the first NAMED lot —
the CyRide bus yard, twelve buses in one livery MultiMesh — and stands its
building on the true 34-node L outline as a runtime hero, the first to retire
a bake dress entry; T-249 paints every dressed lot with asphalt in ONE flat family,
`ParkingLots/LotFlats`, and makes the bake's core box the stall guard's first check —
the two lots past the east edge are cut to it), and T-183 put the FAVOR economy on the real
gathering places (the zone benches seat the favor elders — campus 3 + downtown
2 + shore 2, each with its bread spot at the toss line; the trust/share loop
runs there). Since the **T-196 R3 cutover the town's LANDMARKS are the real
ones at every boot** (the R3 heroes all live default-on, no flags): the
LaVerne swans (T-185), the campanile hero in buff/tan (T-186), the Central
Campus lawn with its crossing axes + fountain (T-187), the campus row west
heroes (T-188), the MU + Parks pair at the corrected corner (T-189), the
Marston water tower (T-190), the Jack Trice bowl + Hilton drum + tailgate
lots (T-191; T-237 later gave the bowl its football grammar, the ISU brand
seat pair carried LINEAR — the MultiMesh instance path takes colors as
linear — and four corner light towers), the downtown bandshell/civic pair +
Main Street fabric
(T-192), the civic water tanks with their AMES diamonds (T-193), the rail
corridor's depot/crossbucks/coal drag (T-194) and the SE grain-elevator
cluster (T-195) — every placeholder slot these heroes own is superseded
1:1 (`r3_cutover_swap_set` pins the swap set complete and the venue-fixup
gray boxes as honest LOD0); the fidelity walk (F-01..F-24) lives in
T-196's ticket. Since the **T-202 R4 cutover the town has its NAME on
things at every boot — all R4 text lives default-on, no flags**: the
T-197 text capability (the `SignText` component — Oswald letterforms
through a pinned per-typology legibility budget: plaque 140 / box 200 /
blade 160 / street 200 / pole 260 metres of readable distance per metre
of capital height, visual-only, no colliders) carries the tier-1 venue
signs (T-198 — the fourteen names a student says first; 13 placed + The
Cafe staged for T-205), the tiers 2–3 venue signs + the mourned ghost
plaques (T-199 — 27 signed of the 34 tier-2/3 POIs, the unsigned set
closed with reasons; 11 memorial plaques at their closed rooms), the
MUTCD street-name blades (T-200 — 85 green blades over the 70 pinned
spine corners at the R4 landing; T-203's bbox east pinned four more
all-way corners on East Lincoln Way, taking the set to 89 blades over
74 corners, mast stacks at signals, posts at the all-way stops; T-204's
bbox south pinned the south fabric's spine corners — South Duff's and
South Grand's crossings of 16th, with Lincoln Way × University Boulevard
— taking the set to 99 blades over 79 corners; **T-242 (2026-12-06) put
the SOUTH SPINE itself on the pin law** (owner, "for now": McCarthy Road
× Beach Avenue stays bare) — University Boulevard, both 16th spellings
and Mortensen under both of the data's spellings pin 29 more corners
(143 pinned / 40 signals) and carry 34 more blades: 164 over 139
corners, every spine name signing, the unreached ledger EMPTY (it stood
at [Mortensen Road, Stange Road] before)) and
the campus + civic name plaques (T-201 — the nominative names in plain
type on the heroes' own faces + the Marston base marker; T-204 placed
Reiman Gardens on its ticket's own hero, so the table places all 12 —
no marks anywhere, names and years only).
`r4_cutover_text_ledger` pins the whole ring joined: every family live
at its pinned count on the default boot with the legibility law re-run
over all 162 texts (T-204's re-pin: the blades ring 99 + the placed
Reiman plaque 12; T-203's re-pin had carried the 151-text ring) — the
cutover's Gate 3 is the owner's
fly-to-your-bar test (the fly-by-reading sign-off recorded in T-202's
ticket closes the ring). The tank diamond's letterforms stay the legal
pass's honest remainder — no R4 ticket staged them. **T-238 (2026-12-05)
made four of those signs findable** — Hickory Park's pylon on its
building's west face over S Duff Avenue (the pack POI's facing now follows
its NAMED frontage street through the distiller's `POI_FRONTAGE`), Cy's
Roost's blade under the boulevard crown, The Cafe's plaque at the one
station both tree rows leave open, the depot band's letter at its face
maximum — and `venue_signs_tier1` probes every tier-1 sign against the
flora layer, so no sign sits in a tree again. **T-239 (2026-12-06)
found the roofs' real defect in the MESH, not the colour** — every hero
loft and the campanile cap were wound as back faces, so with culling off
the renderer flipped each normal and the roofs LIT INSIDE-OUT (the
Memorial Union's 110 m hip rendered its sunward slopes shaded and its 30 m
top deck on the sky's dark ground hemisphere — the "black wedge"); both
quad builders now wind clockwise-seen-from-the-shaded-side (Godot's front
face) and `hero_mesh_winding` audits every `Hero*` mesh; beside it the
dark shingles are lifted (`#4B4B52` / `#45454B`), every roof past
`BIG_ROOF_AREA` wears the weathered head (bake re-pinned) and the MU +
Morrill slate rides #5A6068. Since the **T-203
bbox east the playable core reaches Bandshell Park**: the game-core box
grew +248 m east (E edge −93.6100 → −93.6070, data pack v2), landing
Bandshell Park's block inside the
core (the T-192 bandshell hero's ground is now playable around, the
census §5 ⚠ closed) and the S Duff corridor's east context blocks with
it; every count the citizen systems pin carries its recorded v1 + strip
delta, diff-proven by the `ames_bbox_east` Gate 1b scenario. Since the
**T-204 bbox south the town has its garden gate**: the core box grew
+1.0 km south (S edge 42.0120 → 42.0030, data pack v3 — SUMMARY §3's
planned window), landing Reiman Gardens' whole 73,202 m² grounds, the
ISU Vet Med campus and the south blocks inside; the QA's biggest
blocks-build find got its structural fix here (the conservatory hero
builds as the WHOLE 59 × 88 m building — way/180765068, superseded 1:1 —
with the named Hughes glasshouse a DISTINCT 465 m² volume in the scene
tree), the wing-form blue-glass roof + the butterfly-wing entrance
canopy (spans UNVERIFIED, the estimate recorded) carry the silhouette,
8 ambient butterflies dress the entrance beds (count ≤ 12, ambient
only), and the T-201 plaque reads the arrival face; the south strip's
census §6 rule split is 47/9/657 over 713 buildings, and the tailgate
zone's lat/lon window revealed its southern tail (19 → 33 lots /
8.9 → 11.9 ha — the game's tailgate stock grows with the map). Since the
**T-205 bbox north the town has its NORTH gate — Ada Hayden and The
Cafe — at every boot** (data pack v4): the core box grew north to
42.0780 (N 42.0355 → 42.0780, +4,720.6 m — past the whole Ada Hayden
Heritage Park, because the ticket's twin-lakes/trail-ring criteria need
the park AT data geometry and walkable, and the survey's own "+1.6 km
north" sketch stops ~2 km short of it; the override is recorded in the
pack's version history), landing the park's 180-ha
tract with the 52.1-ha **Ada Hayden Lake** stored as DATA on the entry
(`holes` — the bake subtracts the hole from the park's lawn
triangulation, because the flats stack lawn above water and the unmarked
polygon would paint the lake into mown lawn; the lawn flat ends at the
water's edge, area re-pinned 1,278,476 m² = tract − lake), the
twin-lobed quarry lake ringed by the pale gravel shore
band (`bank: "quarry"` — the shore family's per-entry color override
riding at lawn level) and the **north parks' trail ring** (the pack's
new `trails` layer: 69 runs / 9.36 km across Ada Hayden, Inis Grove and
Moore Memorial — 83 runs / 11.24 km since T-240 joined the ISU
Arboretum's 14 mapped runs — 7 of 8 compass bearings from the lake
center cross a
trail within 650 m; the bake paints them as the v4 bake's new
`trail_quads` family, #B9A984, the survey's prairie-trail hex), Moore
Memorial's two disjoint rings as two park entries, Calhoun Park, the
north residential fabric (the census §6 rule's THIRD strip: 5,622
buildings, 65 named) and **The Cafe** (2616 Northridge Pkwy — the
T-198 staged sign PLACED at last on its own landed massing, the tier-1
staged set empty; its T-175 fixup box joined, buried in its own
massing like the eleven). The named-water rule joined (named
natural=water ways ≥ 1 ha in core → lake entries; **since T-236
(2026-12-05) the pack's one `kind: "river"` entry is the South Skunk
River** — its MAPPED bank polygon (OSM relation 1782893's outer ways,
stitched into two banks, each clipped to the core box), not a ribbon of
estimated width: a 4.9 km reach that enters and leaves through the core's
EAST edge, 14.7 ha, baked on the lakes' own path — triangles on the water
material in the family blue at `RIVER_Y` 0.065 plus a 6 m mud bank band at
`RIVER_BANK_Y` 0.045, both ABOVE the lawn because the reach runs through
park polygons (no `holes` cut); it carries NO `centerlines`, so the T-176
crumb ring does not ride it and the pinned spot count never moved, and
the creeks list stays hard-coded on purpose — "every named stream" is a
crumb-economy change (T-236's Record)), the UP line's north
tail revealed five MORE at-grade crossings (9 → 14: West 190th Street,
Bloomington Road, 24th, 20th, 16th — the crossbucks grew with them; all
five sit on the UP **Jewell Subdivision** branch, whose track the distiller
dropped until **T-232**: every rail way that is still `rail` but not the
Clinton main now distils into `rail.branch_centerlines` beside the main
line's `centerlines`, the baker draws ballast + ties over BOTH lists, and
the train route + fences keep reading `centerlines` only — the coal drag
stays on the main; each crossing carries a `rail_kind` so a crossing on a
lifted way can be told from one on live track),
the street graph doubled (560 → 1,035 entries, 261.27 km; the traffic
graph 2,044 runs / 1,003 stops; the blades 99 → 130 over the north
spine corners — the unreached-spine ledger stood at [Mortensen Road,
Stange Road] until T-242 pinned the south spine itself: 164 blades over
139 corners, the ledger empty), the text ledger 162 → 194 (228 since
T-242), and the bake
grew 251 → 552 tiles / 8.26 MB (the draw ceiling scales with the tile
set: 800 × 551/251 ≈ 1800). Since the **R5 ring the town gained its
weight and its cover, then the cutover said "complete"** — all R5 work
lives default-on, no flags: **T-206** dressed the anonymous buildings
(the 10,101 procedural massings carry per-district roof variants —
9,163 gable prisms + 7,223 dressing boxes at landing — 8,921 + 7,465 since
**T-231** moved the 242 over-scale boxes (a side past 25 m: schools, the Vet
Med complex, the bus depot) from gables to parapets: porch deck+canopy pairs and
ridge chimneys on the house-scale stock, cornices downtown, the scruff
parapet/flat/penthouse mix in Campustown, rooftop mechanical screens on
the campus big blocks — footprints machine-pinned identical, the bake
schema `ames_chunks/v5`; **T-248 (2026-12-06)** re-wound the gable prism —
the unit gable under all 8,921 of those roofs was wound inside-out on every
triangle and drawn double-sided, so each slope shaded with a flipped normal
(every anonymous gable in town lit where the sun was not) and a rendered-lit
slope shadow-acned (The Cafe's roof crosshatch); now wound outward,
single-sided and bottom-less (its bottom sat coplanar with its own box top),
and `hero_mesh_winding` walks the prism — and, through `_roof_basis`, every
one of its 8,921 instance bases — the T-239 law reaches the massing stock);
**T-258 (2026-12-06)** mitered the creek and trail ribbons — at every bend
the two segment quads now run `(width / 2) × tan(θ / 2)` past the joint (held to
half the shorter arm) so their outer corners meet, the runs joined across way and
entry boundaries first; re-bake `62c44523…`: 555 tiles, every count unchanged,
`ribbon_joint_miter` pins four joints; **T-207** planted the canopy (all 6,753
mapped `natural=tree` nodes — oak 4,587 / boulevard 2,050 / shore 116 —
one MultiMesh per archetype present per tree-bearing tile (172), a
deterministic sway hint, NO collision: the pigeon brushes through; bake
`ames_chunks/v6`, 553 tiles / 12.84 MB, the whole-world draw ceiling
2100); **T-240 (2026-12-06) planted the ISU Arboretum** — OSM maps no
`natural=tree` node in a real tree collection, so the canopy left it the
barest lawn in town: a provenance-tagged `trees_planted` overlay (nine
hand-placed groves / 436 oaks, expanded by a fixed hash jitter and held
clear of the park's own mapped paths, College Creek and its two named
sub-areas — the mapped count and its 1:1 census claim never move) bakes
through the same law as the mapped nodes, 7,189 trees / oak 5,023 / 176
tree MultiMeshes, pinned by the `arboretum_planted` row (the grove LAYOUT
is geometric — no published map of the collection's beds was found); the
park's 14 mapped trail runs / 1.88 km joined the `trails` layer with it
(83 runs / 11.24 km); **T-208** dressed the game-day lots (a STATIC Friday-afternoon
read on the stadium-adjacent census lots — 191 tents / 47 RVs / 107
table clusters / 29 flags in three distance tiers off the bake's own
Jack Trice pitch anchor (near 9 / mid 4 / far 13, far car-only), the
tent-canopy mix 73 cardinal / 55 gold / 63 white — colors carry the
joke, no marks, no NPCs, nothing interactive); **T-209** ran the perf
audit (the memory ledger: 2,001 MultiMeshes / 60,186 instances /
9.83 MB resident buffers, cruise 841 / hover 81 pose draws vs the 1800
pose budget — T-231's re-bake re-pinned the MultiMeshes 2,018,
T-232's branch-track re-bake 2,023 / 62,080 / 10.42 MB with the poses at
837 / 80, T-235's water split 2,037 / 62,080 / 10.42 MB with the poses at
838 / 80, T-236's river 2,067 / 63,156 / 10.49 MB with the poses at
838 / 80, and T-240's Arboretum 2,072 / 63,728 / 10.53 MB with the poses at
838 / 80 (T-241's depot hero, no re-bake: 63,726 / 10.53 MB, the poses
unchanged); the one budget miss — the tailgate-zone
traffic storm — escalated as T-214); **T-215** then FIXED that storm (the traffic
graph's brute-force placement queries now indexed, machine-pinned by
the `traffic_placement_budget` row) and gave the entry-hardware gate
box a real 30 fps floor. **T-210 is the R5 CUTOVER — the campaign's
last scheduled default-flip: the whole town at every boot** — the five
rings' work (the base bake, the living citizens, the landmarks, the
names, the edges + weight) joined and machine-pinned by the
`r5_cutover_ledger` Gate 1b row (the ring report table + the bake
identity + the v4 bbox consts + the variant/canopy/dressing joins +
the T-209 audit numbers re-measured on the default boot); its Gate 3 is
the owner's GRAND TOUR — spawn → Central Campus → stadium → S Duff →
Reiman → Ada Hayden → downtown, the whole town in one flight, with the
perf pass's build under his hands; sign-off closes the ring. After
T-210: ROADMAP.md refresh (the M4 campaign section) is the campaign's
closing doc pass, and R6 begins only with owner picks from master plan
§9.

## Stack & tooling

- **Engine:** Godot 4.7, standard build (no .NET). Language is GDScript 2.0 — no C#, no GDExtension.
- **Godot runs on the basement box, never on this desktop** (owner rule 2026-12-18, T-261 —
  "The box rule" below). The door is `tests/tools/box.py`; the local binary
  (`~/bin/Godot_v4.7.2-stable_win64.exe`) is the OWNER's own editor, not an agent path.
- **Version control:** git. Never commit `.godot/`. Do commit the `*.import` and `*.uid`
  files Godot generates next to assets and scripts.
- **Addons/plugins:** don't add any without agreeing with the user first.

## Layout

```
project.godot   engine config: input actions, physics layer names, main scene
scenes/         .tscn files, snake_case, one gameplay entity per scene
scripts/        .gd files, snake_case
tests/          headless sim harness (VERIFICATION.md Gate 1b)
assets/         art / audio / fonts; third-party credits in assets/CREDITS.md
tools/          owner ops scripts (web deploy: tools/deploy-web.sh)
docs/           DESIGN.md and tickets/
```

## Conventions

### GDScript
- **Tabs** for indentation. snake_case for files, functions and variables; PascalCase
  for node names inside scenes.
- Static typing wherever the language allows (`var speed: float`, `-> void`, typed signals).
- Use `##` docstrings on scripts and non-obvious functions.
- Node access: `@onready var label := %StatsLabel` with "unique name in owner" set on the
  target node. Avoid `get_node("A/B/C")` chains into other nodes' subtrees.
- Prefer composition (child nodes + signals) over deep inheritance.
- Game-wide state (score, hunger, settings) belongs in autoload singletons under
  `scripts/` — add one only when a ticket calls for it; don't stash globals on `Main`.

### Input
- All input actions are declared in `project.godot` under `[input]` and referenced by
  name only (`Input.is_action_pressed("flap")`). Never use raw keycodes in scripts.
- Current actions: `flap` (Space), `poop` (F), `pitch_up`/`pitch_down` (W/S),
  `turn_left`/`turn_right` (A/D), `boost` (Shift), `pause` (Esc), `map` (Tab).
- Adding or changing an action requires updating the controls tables in `README.md`
  and `VERIFICATION.md` in the same change.

### Physics
- Use the named collision layers from `project.godot` and set **layer and mask**
  deliberately on every physics body:
  1 `world` · 2 `player` · 3 `npc` · 4 `vehicle` · 5 `pickup` · 6 `projectile` ·
  7 `flora` (T-217 tree collision — trunks/crowns are solid to the bird only;
  no citizen mask carries it) · 8 `water` (T-234 — the water bodies' trigger
  areas: a trigger layer nothing collides with, seen by the bird alone) ·
  9 `updraft` (T-262 — thermal columns, a trigger the bird alone sees)

### Scenes
- New entity → new scene + its script (`scenes/tourist.tscn` + `scripts/tourist.gd`).
- Keep `.tscn` files hand-editable: translation-only transforms are fine in the file;
  do rotations in `_ready()`/scripts (the Sun in `main.gd` shows the pattern) so
  scene files stay free of hand-computed basis matrices.

## The box rule (owner, 2026-12-18 — read before launching anything)

**Godot runs on the basement Ubuntu box. Nothing starts on this desktop** — not a
window, not a hidden or off-screen pilot session, not a headless process. The owner's
words: "I would like to never have a godot window open on this desktop … Even if it's
hidden, or off the screen somewhere. I want to move all that usage to the ubuntu box in
the basement." The box (`sean@192.168.1.247`, key `~/.ssh/basement_box`) has the 4.7.2
Linux binary and the `:98` hardware-GL display; the door is `tests/tools/box.py`
(T-261), run from the checkout root in Git Bash:

- `python tests/tools/box.py sync` ships the WORKING TREE — uncommitted edits included,
  nothing pushed — to `~/lanes/<checkout-name>/` on the box, then imports it.
- `python tests/tools/box.py godot -- <godot args…>` runs the box's Godot in that lane:
  the gate commands of [`VERIFICATION.md`](VERIFICATION.md) behind a two-word prefix.
  `--headless` passes straight through; a rendered run goes to `:98` under the GPU lock.
- `python tests/tools/box.py run -- <command…>` runs anything else in the lane (a
  listing, a probe's own helper); `pull <path> [local]` copies one file back —
  Gate 2's screenshots live on the box under `.godot/autoplay/`. Git Bash
  rewrites a POSIX path (`/tmp/…`) into a Windows one before Python sees it, so
  a `run` line that carries one needs `MSYS_NO_PATHCONV=1` in front (the door
  refuses the damaged argument and says so).
- `python tests/tools/box.py gate <ref>` runs the gate runner (`tools/gate-box.sh`) on a
  PUSHED ref — all three gates on the box in one line.
- `python tests/tools/pilot.py <verb>` — every verb — runs on the box by default
  ("Agent play: pilot harness" below).

- **Never launch the local binary.** Not `godot --headless`, not the editor, not a
  bridge play session (the godot-mcp section below is the OWNER's editor tooling).
  `--local` on `pilot.py` is the owner's opt-in for a session on this desktop, exactly
  as `--sound` is for audio: an agent passes it only when the owner asks for that
  specific session.
- **Fail closed.** Box unreachable, lane missing, ssh refused — say so and stop. A
  local run is never the fallback.
- **The box is shared.** Gate 2 measures frame rate there and its floor has no margin:
  rendered runs take the GPU lock shared and never overlap it; stop sessions when done;
  `~/lanes/` and `~/gate-runs/` are the box's disk, not an infinite one.

## The sound rule (owner, 2026-11-23 — read before launching anything)

**Players hear the game. Agents never make it audible.** An exported game boots
with sound on (T-219). Every launch an AGENT makes is a run from source, and a run
from source boots silent — the engine tells the two apart (`OS.has_feature("editor")`),
so the default already protects the owner's ears on every path: the editor bridge,
`godot --path .`, the pilot harness, every gate and probe. Do not defeat it:

- **Never opt a session in.** `--sound`, `PIGEON_SOUND=1` and `pilot.py --sound`
  are the OWNER's opt-in for a sound-design session. An agent passes them only
  when the owner asks for that specific session.
- **The hosted build is an export — it boots AUDIBLE.** To check a deployed build in
  a browser, never start a run before muting the game through its own Settings →
  Muted on the title screen (the title screen is silent; only a run plays ambience).
  That checkbox is saved in that browser's copy of the game: untick it again
  afterwards, or reset the saved data, so the owner does not inherit a silent game.
  An embedded browser with no tab-mute has no other safe way to run the game.
- **The owner's opt-in leaks through the editor.** A bridge play session runs
  with the editor's Main Run Args — if those carry `--sound`, that session is
  audible. Before any `godot_runtime_play_scene`, make sure Debug → Customize
  Run Instances → Main Run Args is clear; otherwise play through the pilot
  harness, which is silent by construction.
- **Redundant guards stay.** `pilot.py` sets `PIGEON_MUTE=1` and the windowed
  Gate 2 passes `--audio-driver Dummy`. They are belt-and-braces, not the rule —
  keep them.
- **Verify audio logically** — `Sfx.played_counts`, bus flags, stream state —
  never "I listened". A check that seems to need ears is a Gate 3 line for the
  owner.
- `--headless` runs have no audio device at all.

## Agent play: godot-mcp (eyes-on verification)

**Not an agent path since the box rule (T-261).** Everything below opens the editor
— and its play sessions — on this desktop, which only the OWNER may do. It is kept
for the owner's own sessions; agents play through the pilot harness, on the box.

An MCP server lets agents launch the game, inject input, and capture screenshots.
Wiring lives in `.zcode/config.json` (`godot` → `http://127.0.0.1:9090/mcp`), the
editor-side pieces in `addons/godot_mcp/` (editor plugin + the `MCPRuntimeProbe`
autoload — the probe no-ops outside debug sessions, leave both in place).

- **Shared server first.** The server is shared with the cozy-carnival suite and
  lives in that sibling checkout — this repo deliberately names no foreign path
  (the suite was renamed once already). If port 9090 isn't answering, start it
  before opening the editor:
  `cmd //c .zcode/tools/serve-godot-mcp.cmd` (run it in the background; it
  resolves the suite — `GODOT_MCP_REPO` env var or sibling probe — and keeps the
  suite's identity-checked shared server. If the suite's packaged launcher dies
  silently, as it does as of 2026-10-12, the wrapper falls back to a direct
  `python -m` start that the suite's port checker still classifies as OURS).
  Idempotent. Editor bridge: `ws://127.0.0.1:9080`.
- **One editor per bridge.** Open this project's editor
  (`~/bin/Godot_v4.7.2-stable_win64.exe --path . --editor`) and preflight with
  `godot_get_server_info` before any runtime tool — if `bridge_connected` is false,
  the tool is talking to nobody (or another project).
- **A fresh MCP session has only core+inspection.** Enable what the session needs
  once: `godot_enable_toolset` with category `runtime`, `input`, `testing` (and
  `editor` for editor screenshots).
- **Play loop:** `godot_runtime_play_scene` (e.g. `res://scenes/menu.tscn`) →
  `godot_runtime_capture_game_screenshot` → input → screenshot → … →
  `godot_runtime_stop_scene`.
- **Input must be press+release pairs.** A lone `pressed=true` may never complete
  (the focused button waits for release). Use `godot_input_play_sequence` with a
  down event and an up event ~120 ms apart; confirm delivery via
  `godot_input_get_stats` (`injected` count). This is how the title screen's Space
  shortcut was proven to start a run.
- **Gameplay input is action events, not raw keys.** The movement bindings use
  *physical* keycodes, which synthesized `{"type":"key"}` events don't carry —
  a raw W press moves nothing. Use `{"type":"action","action":"pitch_up"}`-style
  events for in-game driving; raw keys only reach menus (Space works either way).
- **Known defects (2026-09-17, from the cozy-carnival suite):** screenshots can wedge
  after game events — capture first, and restart the play session if one times out;
  `monitor_property` sampling pauses the SceneTree and drops injected input — arm it
  while idle and never interleave with input. Bridge acting up: run
  `../cozy-carnival/tools/port-doctor.cmd`; ports are identity-checked, a SQUAT is a
  foreign process, not our server.
- **More defects (2026-10-12 session, 3 runs / 120 injected events):** any capture
  wedges while the SceneTree is *paused* — the game-over screen pauses the tree
  (`game_over_screen.gd`), so death screenshots time out every time. Grab the
  window at the OS level instead:
  `powershell -File ../cozy-carnival/tools/window-shot.ps1 "Pigeon Simulator (DEBUG)" out.png`.
  After the menu→main scene swap, `godot_runtime_get_game_scene_tree` and
  `is_playing`'s scene field can serve stale data (they kept reporting
  `menu.tscn` mid-run) — trust screenshots over them.

Without the bridge (headless CI), `tests/` Gate 1b still works — the MCP path is
for the eyes-on human-judgement gate (feel, look, sound).

## Agent play: pilot harness (standalone, multi-instance)

For gameplay verification — and always when more than one agent needs to play at
the same time — use the standalone pilot harness instead of the editor bridge
(editor play sessions freeze during real gameplay, and the bridge is one-editor-
only). Sessions are isolated by id, need no ports, and scale with the box's
CPU/GPU only. **On Windows every verb runs on the box** (T-261): `start` syncs
this checkout's working tree to its lane and boots the session there; no Godot
process exists on this desktop. The commands are unchanged:

```bash
python tests/tools/pilot.py start --session <your-unique-id>   # boots menu.tscn ON THE BOX (syncs the tree first)
python tests/tools/pilot.py wait  --session <id> --scene Menu  # Menu → Main after Space
python tests/tools/pilot.py send  --session <id> '{"key":"Space","frames":2}'
python tests/tools/pilot.py send  --session <id> '{"action":"flap","frames":7}'
python tests/tools/pilot.py send  --session <id> '{"dev":"hunger_lock"}'    # dev verbs: freeze the
python tests/tools/pilot.py send  --session <id> '{"dev":"hunger_refill"}'  #   survival clock (refill to max),
python tests/tools/pilot.py send  --session <id> '{"dev":"hunger_unlock"}'  #   then resume the drain
python tests/tools/pilot.py send  --session <id> '{"dev":"freeze_traffic","on":true}'  # verb pack: hold every car,
python tests/tools/pilot.py send  --session <id> '{"dev":"spawn_car"}'      #   spawn one NEAR the pigeon (ack names node + p),
python tests/tools/pilot.py send  --session <id> '{"dev":"teleport","x":<p.x>,"y":<p.y+1.6>,"z":<p.z>}'  #   hop onto THAT car (read p off the ack),
python tests/tools/pilot.py send  --session <id> '{"dev":"car_blinker","side":"left","on":true}'  #   force ITS lights (the ack's car must equal the spawn node),
python tests/tools/pilot.py send  --session <id> '{"dev":"teleport","x":<p.x>,"y":<p.y+9.0>,"z":<p.z-9.0>,"yaw_deg":180}'  #   pose overhead, then `shot`
python tests/tools/pilot.py send  --session <id> '{"dev":"call","node":"Game.hunger","method":"eat","args":[10.0]}'  # call verb: ONE method on ONE node (see the fence below)
python tests/tools/pilot.py state --session <id>               # last world-state JSONL line
python tests/tools/pilot.py events --session <id> --tail 20    # what happened
python tests/tools/pilot.py shot  --session <id>               # OS grab of that window, PULLED BACK to .captures/session_<id>/window.png
python tests/tools/pilot.py fetch --session <id> --last 12     # pull the newest frame PNGs into the local session dir
python tests/tools/pilot.py stop  --session <id>               # graceful quit
python tests/tools/pilot.py list / clean                       # the lane's sessions / sweep dead dirs
```

- **One session id per agent, unique while you live.** Your channel is
  `.captures/session_<id>/` (state/events JSONL + frame PNGs + the command
  queue) — on the box for the game, locally for what you pull back (`shot`,
  `fetch`) and the `remote.json` marker that routes your verbs; nobody else's
  commands can reach your instance. `start` refuses an id
  owned by a live process — pick a fresh one rather than reusing.
- **Session defaults are safe for fleets:** muted audio (for an agent it stays
  that way — The sound rule above; `--sound` is the owner's opt-in), high-score
  persistence OFF (`--persist` to opt in), frame PNGs every 0.2 s (`--images
  off|N`; they run 10–20 MB/s per session, written on the BOX — `fetch` pulls
  the ones you need, `clean` once reviewed). The title
  screen to run transition is `{"key":"Space"}` — real key events reach menus,
  action commands (`flap`, `poop`, …) only reach gameplay.
- **Nothing opens on this desktop (T-261).** A box session is `--shown --gl` on
  `:98` — a display nobody looks at (X11 cannot grab an off-screen window, so
  `--shown` is what `shot` needs there) — rendered in GL Compatibility on the
  Intel HD 530, not the Forward+/Vulkan a Windows session used to render:
  box screenshots are the evidence, and they differ in renderer from the old
  ones. Sessions overlap each other freely on that display (`shot` raises its
  window first); each holds the GPU lock SHARED for its life, so a session
  never shares the display with a Gate 2 measurement — and a Gate 2 in flight
  holds a `start` for its ~2 minutes. `--shown`/`--pos` mean something only
  with `--local`.
- **`--local` is the owner's opt-in.** It is the historical launch on THIS
  desktop — the T-170 hidden off-screen window by default, a visible cascade
  window with `--shown` — and the only way a Godot process starts here. An
  agent passes it only when the owner asks for that specific session (the
  sound rule's shape). `pilot.py focuscheck`, which proves that hidden-launch
  contract, needs `--local` too; without it it prints SKIP and starts nothing.
- **`--time-scale 0.1` slows the world, not the frames (T-132).** Sets
  `Engine.time_scale` (clamped to [0.01, 1.0], default off): every delta,
  timer and tween runs scaled, so your seconds-per-decision latency buys 10×
  the game time at 0.1× — line up dives instead of recovering from them. The
  flight model per game-second is unchanged. Three slow-mo realities the
  dogfood paid for: the PNG stream timer is a *scaled* Timer (a "0.5 s" stream
  delivers every 0.5 game-seconds — 5 wall-s at 0.1×; game-time sampling
  density is unchanged, and `shot` is an instant unscaled eye); command
  `frames` are wall ticks, so at 0.1× a `{"frames":600}` hold takes 10 wall-s
  and a fat queue of steering holds executes minutes of stale geometry — pace
  one batch at a time; and the hunger clock runs on game time, so a session at
  0.1× has ~60 wall-min per run before starvation. Working presets: 0.1 for
  precision maneuvers, 0.02 for near-turn-based staging.
- **Command files are consumed-and-deleted** by the game oldest-first; queue
  several in one file by passing multiple JSON lines. `state`'s `scene` field
  drives `wait` (`Menu`, `Main`).
- **Dev verbs — `{"dev":...}` lines (T-167).** `hunger_lock` freezes the whole
  survival clock (drain and flap heat — the bar and the HUD just sit), so an
  investigation session stops dying at the ≈3.7-min starvation ceiling and the
  0.1× ~60 wall-min budget; `hunger_refill` refills to max (prevention, not
  revive — it does NOT clear an already-fired game over); `hunger_unlock`
  resumes the drain. Each success acks a `pilot_dev` event with the verb and
  the resulting bar; unknown dev verbs log `pilot_dev_unknown`; debug builds
  only — a release export refuses every verb (`pilot_dev_refused`). The verbs
  flow while the tree is PAUSED (the recorder is PROCESS_MODE_ALWAYS). This
  family is the discovery surface for further verbs — they extend
  `CaptureRecorder._execute_dev`, never bypass it.
- **Dev verb pack — the starter staging verbs (T-168; T-178 world note: the
  traffic graph stages a LIVE car fleet on the resident Ames world, so the
  staging verbs work on it — `spawn_car` parks a car at the nearest free REAL
  curb, `car_blinker` forces the nearest fleet car, `teleport` and
  `freeze_traffic` work world-independently; the full hop-onto-the-spawn
  staging flow below is usable again, with R2·calm-port re-deriving the
  pass/corridor constants for the real lane widths).** `freeze_traffic`
  (`{"on":true|false}`) holds EVERY car: route progress, honk clocks and the
  blinker machine stop, transforms stay put for screenshots, and the
  spawner's spawn cadence is gated — `on:false` resumes exactly where
  everything stopped (no re-pathing, no teleports). `spawn_car` stages ONE
  car near the pigeon through the spawner's own parked spawn path (it joins
  the managed fleet — cleanup, crosswalk yield, quotas — never an orphan;
  parked, so it stays put while you stage): the nearest blocks' nearest free
  curb spot, typically single-digit metres from the pigeon (the round-1
  review — no spawn band, no sightline gate; a dev spawn is meant to be
  seen and used). `car_blinker`
  (`"side":"left"|"right"`, `"on":true|false`) forces the NEAREST car's
  amber pair solid-lit — the T-162 blinkers ARE the car's lights — and
  hands control back on `on:false`; it targets whatever car is nearest the
  pigeon, staged or fleet. `teleport` (`"x"`,`"y"`,`"z"` world coords,
  optional `"yaw_deg"`) calls `Player.reset_flight`, so the pigeon arrives
  with zeroed velocity in a hover-friendly glide. Every verb acks a
  `pilot_dev` event with a machine-checkable payload (`spawn_car`'s node
  path and fleet size, `teleport`'s resolved position, `car_blinker`'s
  car/side/on, `freeze_traffic`'s on); refusals (`no_player`, `no_spawner`,
  `no_car`, `bad_side`, `no_spot`) log `pilot_dev_refused` with the reason.
  `car_blinker` forces the car NEAREST the pigeon at the moment it fires, so
  to dress the car `spawn_car` just made, hop onto it first: the spawn ack's
  `p` is the position — teleport there, THEN blink, and confirm the blink
  ack's `car` equals the spawn ack's `node` (the round-1 review: blinking
  from afar forced a nearer fleet car three runs out of three).
  `car_blinker` `on:false` releases the car THIS SESSION FORCED — remembered
  at force time, not whatever is nearest later (a stray release refuses with
  `no_forced` when nothing is forced) — and a forced tell dies with the
  car's re-staging (recycle re-route and re-park clear it), so T-134/T-162
  blinker observations stay clean. The owner's staging flow is the lines
  above in order: freeze, spawn, hop onto the spawn, blink, pose overhead,
  `shot`.
- **The call verb — one-hop RPC (T-169).** `{"dev":"call","node":"Game.hunger","method":"eat","args":[10.0]}`
  invokes ONE method on ONE resolvable node and acks `pilot_call_result`
  `{node, method, result}` (errors ack `pilot_call_error` `{node, method,
  error}` — the session continues either way; results are events you read
  with `pilot.py events`, not values you get back). `node` is an autoload
  name (`Game`), a dotted path from one (`Game.hunger` — child nodes and
  node-holding script properties resolve), or a `/root/...` path; no
  wildcards, no search. Args pass as raw JSON (float/string/bool/null/
  array/dict) with THE one coercion rule: an array of 2–4 numbers becomes a
  Vector2/3/4 only when the method's declared parameter type demands it.
  The channel delivers every JSON number as a float and typed int
  parameters accept it (the engine converts — `set_blinker_forced [1]`
  works), as String converts into NodePath/StringName/Color parameters.
  Arity refuses pre-call in BOTH directions — over the declared total and
  under the required count (get_method_list's `default_args`; the
  defaulted tail still fills: `reset_flight [pos]` works) — and unknown
  node/method/type-mismatch and denylisted aims refuse pre-call too;
  returns serialize as arrays for math types, `str()` with the type named
  for everything else. **Read the fence before reaching for it:** this
  is a remote procedure call, NOT a scripting console — no expression
  evaluation, no chaining on results (a returned object comes back as inert
  text), no property writes, no global functions, and the denylist covers
  Object's whole enumerable WRITE/DISPATCH family, not a point list:
  everything that dispatches by name (`call`, `callv`, `call_deferred`,
  `call_thread_safe`, `call_deferred_thread_group`, `propagate_call`,
  `emit_signal`), everything that writes by property name or path (`set`,
  `set_deferred`, `set_indexed`, `set_thread_safe`,
  `set_deferred_thread_group`), the destructive `set_script` (strips a
  class from a live node), and the teardown `free` / `queue_free` /
  `_pilot_step` — plus anything resolving inside the CaptureRecorder.
  Review rounds made the family explicit: round 1 — a
  `{"method":"call","args":["queue_free"]}` wrap freed the live Game
  autoload and `propagate_call` on /root reached the recorder itself;
  round 2 — the `*-thread-safe`/`set_indexed` siblings wrote hunger and
  dispatched methods past the six, and a null `set_script` stripped a
  car's script out of the managed fleet. Deliberately NOT denied:
  `notification`/`notify_*` (int codes, no callable payload — not
  arbitrary dispatch), `rpc`/`rpc_id`/`rpc_config` (inert here — the
  engine refuses unconfigured RPCs and this game configures none), and
  the fixed-purpose config setters (`set_name`, `set_process`, `set_meta`,
  …) — ordinary one-hop methods. Debug builds only (release refuses
  behind the `_dev_allowed()` gate); flows while the tree is paused like
  every dev verb. Loosening any of that is a future owner ticket argued
  against this written line.
- **`shot` vs frame PNGs:** `shot` grabs the OS window by its
  `Pigeon pilot <id>` title on the box (xdotool + xwd + convert; it raises the
  window first because sessions share that display; works even with `--images
  off`) and pulls the PNG back into the LOCAL session dir — that local copy is
  the one you open. The frame stream is the in-process viewport, written on the
  box: `fetch --last N` pulls the newest frames before
  `tests/review/summarize.py .captures/session_<id>` or `contact_sheet.py`
  (both take the LOCAL session dir, so they review what you fetched).
- Launch only through `pilot.py` (it syncs and imports the lane before a
  session and owns the liveness checks); `stop` when done — a session left
  running holds the GPU lock, and a Gate 2 then waits on it.

## Ticket workflow

- Backlog: `docs/tickets/` — index in `docs/tickets/README.md`, one file per ticket,
  IDs like `T-004`.
- Statuses: `todo` → `doing` → `done` (or `blocked`, with a note in the file). Update
  the status in both the ticket file and the index table.
- One ticket per change-set; reference the ID in commit messages,
  e.g. `feat(flight): stall behavior (T-001)`.
- A ticket is **done** when: all acceptance criteria are checked off, the
  [`VERIFICATION.md`](VERIFICATION.md) gates pass, and the ticket's status/checkboxes
  are updated in the same commit.

### The ticket loop

Work one ticket at a time, in the build order from the backlog index:

1. Flip the ticket to `doing` in its file and the index table.
2. Implement it (conventions above).
3. **Extend `VERIFICATION.md` in the same change-set.** Every feature, input or
   mechanic that lands gets a matching verification entry: an automated scenario in
   the sim harness (`tests/`, Gate 1b) where one is possible, otherwise a Gate 3
   playtest line. Never ship a feature without a way to re-verify it later.
4. Run the gates from `VERIFICATION.md` and fix until green. Machine-verified
   acceptance criteria get checked off; anything needing human judgement (feel,
   look, sound) is recorded in the ticket as a pending human playtest note.
5. Record tuned values in the ticket, flip it to `done`, commit (one commit per
   ticket, ID in the message) — then pick the next ticket.

## Commit style

Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`) with the ticket ID in
parentheses. Small, focused commits; never mix a gameplay change with .godot cache junk.
