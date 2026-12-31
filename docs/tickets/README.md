# Tickets

One file per ticket. Workflow and statuses: [`AGENTS.md`](../../AGENTS.md). Gates:
[`VERIFICATION.md`](../../VERIFICATION.md). Phases: [`ROADMAP.md`](../ROADMAP.md).

**Open work:** the [adversarial review](#adversarial-review-2026-12-23) tickets below,
then T-216, T-218, T-226, T-253, T-259, T-120 and
the pre-Ames sweep tickets T-149…T-161 (check those against the current game first: T-290).
T-213 is blocked. Next free ID: **T-361**.

## Adversarial review (2026-12-23)

Tickets from a full review of the game and the code, in suggested order: exposed or broken
first, then the game itself, then the code. Severity: **A** broken or badly hurting the game,
**B** important, **C** cleanup; **A?** means serious if confirmed.

| ID | Ticket | Area | Severity | Depends on | Status |
| -- | ------ | ---- | -------- | ---------- | ------ |
| T-270 | [The paid pigeon model is downloadable from the public repo](T-270-paid-pigeon-out-of-public-repo.md) | platform | A | T-229 | blocked (GitHub support must purge old commits) |
| T-271 | [A map chunk that fails to load leaves a hole in the town](T-271-failed-chunks-leave-holes.md) | platform | A | T-228 | done |
| T-272 | [The web build loses downtown's cornices and most rooftop bread](T-272-web-build-missing-cornices-and-roof-bread.md) | platform | A | T-228 | done |
| T-273 | [The web streaming path has no automated test](T-273-streaming-has-no-tests.md) | dev-tooling | B | T-228 | proposed |
| T-274 | [The first web load is several times over its budget](T-274-first-load-is-heavy.md) | platform | B | T-228, T-269 | proposed (server step is the owner's) |
| T-275 | [Check that visitors over IPv4 get a valid certificate](T-275-check-certificate-from-outside.md) | platform | A? | — | proposed (needs a check from outside) |
| T-276 | [The public play link still serves the game from before Ames](T-276-public-link-serves-old-game.md) | platform | B | T-270, T-271, T-272 | proposed (after its blockers) |
| T-277 | [Flapping as you starve skips the score screen](T-277-death-skips-score-screen.md) | gameplay | A | T-010 | done |
| T-278 | [Restarting mid-run throws away a new high score](T-278-high-score-lost-on-restart.md) | gameplay | A | T-073 | done |
| T-279 | [A new player who only presses Space sinks or gets stuck on a wall](T-279-space-only-flight-fails-new-players.md) | flight-control | A | T-015, T-133, T-262 | proposed (feel: owner playtest) |
| T-280 | [Building and ground colours are washed out: sRGB values used as linear](T-280-building-colours-washed-out.md) | visual-design | A | T-237 (same bug, fixed for one landmark) | done |
| T-281 | [Most of the town is empty: 24 people in 42 square kilometres](T-281-empty-town-people-near-the-bird.md) | gameplay | A | T-181, T-267 | done (owner look in PLAYTEST.md) |
| T-282 | [Thousands of parked cars ignore being pooped on](T-282-lot-cars-ignore-poop.md) | gameplay | A | T-182, T-208 | done (owner look in PLAYTEST.md) |
| T-283 | [One parked car can be farmed forever, and combos never stop growing](T-283-score-farming-and-endless-combo.md) | gameplay | A | T-147, T-160 | proposed (combo cap landed with T-282) |
| T-284 | [Favor and score reward different things, and elders tax you for bread](T-284-favor-and-score-pull-apart.md) | gameplay | B | T-281, T-282, T-283 | proposed |
| T-285 | [Nothing in the town pushes back](T-285-nothing-pushes-back.md) | gameplay | B | T-281, T-284 | proposed (the loss is shown and unpaid) |
| T-286 | [Shift is bound to a boost that does not exist](T-286-boost-does-nothing.md) | flight-control | C | — | proposed |
| T-287 | [Split ames_world.gd: 10,509 lines doing a dozen jobs](T-287-split-ames-world.md) | code-optimization | B | T-271, T-272, T-280 | proposed |
| T-288 | [Split sim_test.gd and stop pinning incidental numbers](T-288-split-sim-test-and-pins.md) | dev-tooling | B | — | proposed |
| T-289 | [Remove the retired city's leftover code](T-289-remove-windrow-code.md) | code-optimization | C | T-281 | proposed |
| T-290 | [81 finished tickets still have unticked criteria](T-290-tickets-marked-done-with-open-boxes.md) | dev-tooling | C | — | proposed |
| T-291 | [A clean checkout can't boot, and test code ships in the release](T-291-clean-checkout-and-release-autoloads.md) | dev-tooling | C | — | proposed |

The owner answered the open questions on 2026-12-23; each decision is in its ticket (T-270,
T-276, T-283 to T-286).

## Milestone 1 — vertical slice

| ID | Ticket | Priority | Size | Depends on | Status |
| -- | ------ | -------- | ---- | ---------- | ------ |
| T-001 | [Flight feel v1](T-001-flight-feel.md) | P0 | L | — | done |
| T-002 | [Chase camera v1](T-002-chase-camera.md) | P0 | S | T-001 | done |
| T-003 | [Land, walk, take off](T-003-land-walk-takeoff.md) | P1 | M | T-001 | done |
| T-004 | [City blockout v1](T-004-city-blockout.md) | P0 | L | — | done |
| T-005 | [Bread & hunger](T-005-bread-and-hunger.md) | P0 | M | T-003, T-004 | done |
| T-006 | [Poop mechanic](T-006-poop-mechanic.md) | P0 | M | T-001 | done |
| T-007 | [Tourists v1](T-007-tourists.md) | P0 | M | T-004, T-006 | done |
| T-008 | [Cars v1](T-008-cars.md) | P0 | M | T-004, T-006 | done |
| T-009 | [Scoring & combos](T-009-scoring-and-combos.md) | P0 | M | T-006, T-007, T-008 | done |
| T-010 | [Game flow](T-010-game-flow.md) | P0 | S | T-005 | done |
| T-011 | [Pigeon presentation v1](T-011-pigeon-presentation.md) | P1 | M | T-001, T-003 | done |
| T-012 | [Audio v1](T-012-audio.md) | P1 | M | T-005, T-006, T-007, T-008 | done |
| T-013 | [Juice pass v1](T-013-juice-pass.md) | P1 | M | T-006, T-009 | done |
| T-014 | [Multi-instance pilot harness](T-014-pilot-multi-instance.md) | P1 | M | — | done |
| T-015 | [Flap envelope](T-015-flap-envelope.md) | P1 | S | T-001 | done |
| T-016 | [Pigeon silhouette & readable backdrops](T-016-pigeon-silhouette.md) | P1 | S | T-011, T-013 | done |
| T-017 | [Shopfront ground floors](T-017-shopfronts.md) | P1 | S | T-004, T-013 | done |
| T-018 | [Performance budget pass](T-018-performance-budget.md) | P1 | M | T-004, T-007, T-008 | done |
| T-019 | [HUD legibility & hunger warning](T-019-hud-legibility.md) | P0 | S | T-005, T-010 | done |
| T-020 | [Park elders share bread](T-020-park-elders.md) | P1 | S | T-004, T-005, T-007 | done |

## Sweep backlog (agent sweeps)

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-021 | [Stick the landing: settle shallow touchdowns on contact](T-021-stick-the-landing.md) | flight-control | 4 | 2 | done |
| T-022 | [Give pitch-up a real flare near the ground instead of a balloon](T-022-pitch-flare.md) | flight-control | 4 | 3 | done |
| T-023 | [Edge-of-world guard: nudge the pigeon home past the apron](T-023-edge-of-world-guard.md) | flight-control | 3 | 3 | done |
| T-024 | [Make the bird read at cruise: trim the FOV kick and arm](T-024-cruise-readability.md) | flight-control | 3 | 1 | superseded (T-044) |
| T-025 | [Make the falling dropping trackable: bigger ball, soft emission](T-025-poop-ball-visibility.md) | visual-design | 3 | 1 | superseded (adopted by T-086) |
| T-026 | [Re-value the ground planes: stop the sidewalk/plaza blowout, lift the road](T-026-ground-palette-retune.md) | visual-design | 4 | 2 | done |
| T-027 | [Fix the grounded read: thin the folded wing chord at the rig level](T-027-folded-wing-chord.md) | visual-design | 3 | 2 | done (T-048) |
| T-029 | [Plaza landmark: statue on a plinth at the square's center](T-029-plaza-landmark.md) | worldbuilding | 3 | 2 | done |
| T-030 | [Tree the parks (prototyped live: 4 MultiMesh trees per park block)](T-030-park-trees.md) | worldbuilding | 3 | 1 | done |
| T-031 | [Cafe life under the awnings: tables with seated tourists on shop fronts](T-031-cafe-tables.md) | worldbuilding | 4 | 2 | done |
| T-032 | [Give roofs a reason to exist: rooftop clutter and roof bread spots](T-032-roof-clutter.md) | worldbuilding | 4 | 2 | done |
| T-033 | [Same-seed restart skips the city rebuild](T-033-same-seed-restart-skip.md) | code-optimization | 4 | 2 | done |
| T-034 | [Extract the duplicated spawner band/recycle machinery](T-034-spawner-band-extraction.md) | code-optimization | 3 | 3 | superseded (T-054) |
| T-035 | [Stop the per-frame redundant presentation writes](T-035-redundant-presentation-writes.md) | code-optimization | 2 | 1 | superseded (T-055) |
| T-036 | [Guard the off-world fall with a return to the spawn corridor](T-036-off-world-fall-respawn.md) | code-optimization | 4 | 2 | done (adopted by T-042) |
| T-037 | [HUD bread pointer & off-city "city that way"](T-037-hud-bread-pointer.md) | ui-ux | 4 | 2 | done |
| T-038 | [Show the style bonus in the score popup](T-038-style-tag-in-popup.md) | ui-ux | 3 | 1 | done |
| T-039 | [Teach the controls on the title screen](T-039-title-controls.md) | ui-ux | 3 | 1 | done |
| T-040 | [HUD combo strip & hit marker: make every scored hit readable](T-040-combo-strip-hit-marker.md) | ui-ux | 4 | 2 | done |
| T-041 | [Land the pitch-up flare: brake-sink instead of balloon (adopt T-022)](T-041-flare-brake-sink.md) | flight-control | 4 | 3 | superseded (T-084) |
| T-042 | [Guard the off-world void: respawn at the spawn corridor (adopt T-036)](T-042-off-world-void-respawn.md) | flight-control | 4 | 2 | done |
| T-043 | [Cap the sustained-flap throttle so dives own the top end](T-043-sustained-flap-cap.md) | flight-control | 3 | 3 | done |
| T-044 | [Trim the pinned FOV kick and pull the arm in at speed (adopt T-024)](T-044-fov-arm-trim.md) | flight-control | 3 | 1 | done |
| T-045 | [Give the bird a pale rump/wing-bar anchor that survives roads and roofs](T-045-pale-rump-anchor.md) | visual-design | 3 | 1 | superseded (T-085) |
| T-046 | [Add a predicted-impact ring for drops — the bombsight behind T-086's bigger ball](T-046-poop-impact-ring.md) — superseded by T-105 (the persistent live/frozen reticle; its undamped-march bias fixed there) | visual-design | 4 | 2 | superseded (T-105) |
| T-047 | [Build a readable rim at the city edge — trees/hedge ring instead of the infinite flat apron](T-047-city-edge-rim.md) | visual-design | 3 | 2 | superseded (T-088) |
| T-048 | [Adopt T-027's folded-wing chord fix — confirmed live, plus an elder-read accent](T-048-folded-wing-chord-adoption.md) | visual-design | 3 | 2 | done |
| T-049 | [Fit facade windows to each building's real floor count](T-049-facade-floors.md) | worldbuilding | 3 | 1 | done |
| T-050 | [Put a skyline on the horizon so the world doesn't end at a cliff](T-050-horizon-skyline.md) | worldbuilding | 3 | 1 | superseded (T-088) |
| T-051 | [Vary building footprints to break the uniform block grid](T-051-varied-footprints.md) | worldbuilding | 4 | 3 | done |
| T-053 | [Land the off-world fall guard: falling past the apron returns you home](T-053-off-world-fall-guard.md) | code-optimization | 4 | 2 | done |
| T-054 | [Extract BandSpawner and close the unverified car-recycle contract](T-054-band-spawner-extraction.md) | code-optimization | 3 | 3 | done |
| T-055 | [Stop the per-frame redundant presentation writes and the HUD pointer's per-frame array churn](T-055-redundant-writes-pointer-churn.md) | code-optimization | 2 | 1 | done |
| T-057 | [Derive the bread-pointer chevron from screen space; pin Gate 1b to independent ground truth](T-057-screen-space-bread-chevron.md) | ui-ux | 4 | 3 | done |
| T-058 | [Make the off-city void readable: teach the chevron convention and cue the edge](T-058-off-city-turn-around.md) | ui-ux | 3 | 1 | done |
| T-059 | [Retune the world score popup: legible at hit distances, de-cluster chained hits](T-059-score-popup-retune.md) | ui-ux | 3 | 1 | done |
| T-060 | [Make the splat humanly possible and coach the lead](T-060-poop-hitbox-coach.md) | ui-ux | 4 | 2 | done |
| T-061 | [Make a stall fall: grade the velocity-align cut by stall depth](T-061-stall-fall-develops.md) | flight-control | 4 | 3 | superseded (T-081) |
| T-062 | [Fade pitch authority near vertical — no more stuck 68–101° ballooning attitudes](T-062-pitch-authority-falloff.md) | flight-control | 4 | 3 | superseded (T-083) |
| T-069 | [Paint the intersections — crosswalks so streets read as streets](T-069-crosswalk-intersection-paint.md) | worldbuilding | 3 | 1 | done |
| T-073 | [Take the high-score save off the scoring hot path (save once per run, flush at game over)](T-073-highscore-save-off-hot-path.md) | code-optimization | 2 | 2 | done |
| T-074 | [Fix the broken failure diagnostics in two Gate 1b scenarios (string-precedence bug)](T-074-gate1b-fail-diagnostics.md) | code-optimization | 3 | 1 | done |
| T-075 | [Calm the hunger→HUD write storm: emit only on real change, stop rewriting the bar at tick rate (T-055's missed 4th site)](T-075-hunger-hud-write-storm.md) | code-optimization | 2 | 2 | done |
| T-077 | [Give F a readiness cue: three silent failure modes, one glyph](T-077-poop-ready-cue.md) | ui-ux | 4 | 1 | done |
| T-078 | [Make the elder's arm the trust meter — make the hangout learnable](T-078-elder-arm-trust-meter.md) | ui-ux | 3 | 1 | done |
| T-079 | [Acknowledge the combo a landing kills — the loss moment is invisible](T-079-combo-landing-note.md) | ui-ux | 3 | 2 | done |
| T-080 | [Give the hunger bar a dark track/border — the white bar vanishes on bright ground](T-080-hunger-bar-track.md) | ui-ux | 3 | 1 | done |
| T-081 | [Make sub-glide flight fall: key the align cut on lift, not stall depth](T-081-lift-keyed-align-cut.md) | flight-control | 4 | 4 | done |
| T-082 | [Give released pitch inputs a hands-off trim toward the velocity vector](T-082-released-pitch-trim.md) | flight-control | 4 | 3 | done |
| T-083 | [Adopt T-062: bound pitch attitude with authority falloff near vertical](T-083-pitch-attitude-bound.md) | flight-control | 4 | 3 | done |
| T-084 | [Adopt T-041: pitch-up near the ground becomes a brake-sink, not a balloon](T-084-flare-brake-sink.md) | flight-control | 4 | 3 | superseded (T-022 landed the flare; audit 2026-09-30: stale) |
| T-085 | [Adopt T-045's pale rump/underwing anchor — the player bird is a gray smudge on road and roof](T-085-pale-rump-anchor-adoption.md) | visual-design | 3 | 1 | done |
| T-086 | [Adopt T-025's bigger emissive drop ball — A/B-proven live, minus a latent parse bug in the ticket](T-086-poop-ball-visibility-adoption.md) | visual-design | 4 | 1 | done |
| T-087 | [Give the off-world return a visible "came home" beat — today it is a blank frame and a hard cut](T-087-off-world-return-beat.md) | visual-design | 3 | 2 | done |
| T-088 | [Make the city edge legible: T-047's near rim plus T-050's far skyline as one pass](T-088-city-edge-rim-skyline.md) | visual-design | 4 | 2 | done |
| T-089 | [Unclog the band: traffic must move when you stand still](T-089-traffic-recycle-flow.md) | worldbuilding | 4 | 2 | done |
| T-090 | [Signboards over the shop doors](T-090-shop-signboards.md) | worldbuilding | 3 | 1 | done |
| T-091 | [One tall anchor per district — a destination you can steer by](T-091-district-anchors.md) | worldbuilding | 4 | 2 | done |
| T-093 | [Merge the city's 840 single-shape static bodies into one body per group](T-093-city-one-body-per-group.md) | code-optimization | 2 | 2 | done |
| T-094 | [Cafe furniture is ~58% of boot nodes — batch it like the city props](T-094-cafe-furniture-batched.md) | code-optimization | 3 | 3 | done |
| T-095 | [Make the off-world return and the buzz flinch visible to pilot sessions](T-095-pilot-off-world-buzz-events.md) | code-optimization | 3 | 1 | done |
| T-097 | [Stop the title screen's Esc key from hard-quitting the app](T-097-title-esc-no-quit.md) | ui-ux | 3 | 1 | done |
| T-098 | [Give the bread pointer an up/down cue — roof crumbs currently point into walls](T-098-bread-pointer-climb-cue.md) | ui-ux | 4 | 1 | done |
| T-099 | [Put the controls inside the pause menu — the one screen a stuck player opens](T-099-pause-menu-controls.md) | ui-ux | 3 | 1 | done |
| T-100 | [Whisper 'home again' when the off-world guard snaps the pigeon back](T-100-off-world-home-note.md) | ui-ux | 3 | 1 | superseded (T-087) |
| T-101 | [Boot muted: start silent unless a sound-design session opts in](T-101-boot-muted.md) | ui-ux | 3 | 1 | done |
| T-102 | [Zebra stripes run with the traffic: flip T-069's crossing stripes 90°](T-102-crosswalk-stripe-orientation.md) | visual-design | 3 | 1 | done |
| T-103 | [Stand the shop doors up: fix the inverted axis swap that renders them as fins](T-103-shop-door-orientation.md) | worldbuilding | 2 | 1 | done |
| T-104 | [Move the spawn plaza's bins outside the bench ring: today they bury into the diagonal benches](T-104-plaza-bins-outside-bench-ring.md) | worldbuilding | 3 | 2 | done |
| T-105 | [One persistent poop target: the live/frozen reticle that replaces the per-drop ring](T-105-poop-target-reticle.md) | visual-design | 4 | 2 | done |
| T-106 | [Kill the post-loop roll cant: drive the bank controller and leveler from measured roll](T-106-loop-roll-cant.md) | flight-control | 4 | 3 | done |
| T-107 | [Adopt the B6 Merged sculpt as the interim player pigeon](T-107-b6-merged-pigeon.md) | visual-design | 4 | 2 | done |
| T-108 | [Adopt the realistic Blender pigeon as the player bird](T-108-realistic-pigeon-player.md) | visual-design | 5 | 2 | done |
| T-109 | [Articulate the realistic pigeon: rigged wings, head and feet](T-109-realistic-pigeon-rig.md) | visual-design | 5 | 2 | done |
| T-110 | [Reticle live refresh: 10 Hz → 30 Hz](T-110-reticle-live-refresh-30hz.md) | visual-design | 3 | 1 | done |
| T-111 | [The bread globe: a pigeon-frame 3D bread finder replaces the 2D chevron pointer](T-111-bread-globe.md) | ui-ux | 4 | 3 | done |
| T-112 | [Bread belongs at the tables: reweight the crumb spread to ~90% café tabletops, roofs rare](T-112-bread-at-the-tables.md) | worldbuilding | 4 | 2 | done |
| T-113 | [The invasion has a uniform: citizens split into black-and-gold VISITORS, CIVILIAN locals and a rare cardinal-and-gold HOMETOWN SUPERFAN](T-113-citizen-classes.md) | worldbuilding | 4 | 3 | done |
| T-114 | [The favor economy: visitor splats earn the elders' favor, local blood and stolen crumbs spend it, and elder bread is bought with it](T-114-favor-economy.md) | worldbuilding | 4 | 3 | done |
| T-115 | [Sufficiently hostile: the favor-max victory ending](T-115-favor-max-victory.md) | worldbuilding | 5 | 2 | done |
| T-116 | [The meter names the prize: the favor row shows the ceiling and the HUD states the win](T-116-favor-meter-names-the-prize.md) | ui-ux | 4 | 1 | done |
| T-117 | [20% more WASD: the owner responsiveness pass](T-117-wasd-20-percent.md) | flight-control | 4 | 2 | done |
| T-134 | [American four-way stops: multi-block routes, right-of-way, blinker tells and stop-sign props](T-134-four-way-stops.md) | worldbuilding | 4 | 3 | done |
| T-147 | [Favor pays once per target; spent cars churn out of the fleet at the recycle radius](T-147-favor-once-per-target.md) | worldbuilding | 4 | 3 | done |
| T-148 | [Haze the skyline ring: apron monoliths dissolve into the horizon](T-148-skyline-haze.md) | visual-design | 4 | 1 | done |
| T-149 | [Visitor cars get a roof-level tell: the class reads from the dive](T-149-visitor-roof-topper.md) | visual-design | 4 | 2 | proposed |
| T-150 | [Soften the bead juice: dust billows, splat splash flattens](T-150-soften-bead-juice.md) | visual-design | 3 | 1 | proposed |
| T-151 | [Name the class on every hit readout](T-151-hit-feedback-names-the-class.md) | ui-ux | 4 | 2 | done |
| T-152 | [Teach the color code where the favor rule already lives](T-152-teach-the-color-code.md) | ui-ux | 3 | 1 | done |
| T-153 | [Attribute the favor delta to its cause](T-153-favor-note-names-the-cause.md) | ui-ux | 3 | 2 | done (owner look in PLAYTEST.md) |
| T-154 | [Retire the amber civilian shirt — the last gold hue-twin](T-154-retire-amber-civilian-shirt.md) | ui-ux | 3 | 2 | proposed |
| T-155 | [Floor the skyline-ring haze: inner monoliths must read as backdrop](T-155-skyline-haze-floor.md) | visual-design | 4 | 1 | done |
| T-156 | [Fog the far field into the sky-horizon color](T-156-far-field-fog.md) | visual-design | 3 | 2 | proposed |
| T-157 | [Give the splat burst a value that survives white paint](T-157-splat-contrast-on-white-paint.md) | visual-design | 3 | 1 | proposed |
| T-158 | [Give the poop reticle a target tell: name what the pin is on before the drop](T-158-reticle-target-tell.md) | ui-ux | 4 | 2 | done |
| T-159 | [The starved game-over screen should carry the favor goal it ignored all run](T-159-starved-screen-favor-line.md) | ui-ux | 3 | 2 | superseded (T-346) |
| T-160 | [Mark a spent target on repeat hits: "favor paid" on the readout](T-160-favor-paid-suffix.md) | ui-ux | 3 | 2 | proposed |
| T-161 | [Separate the bread crumb from the yellow lane paint — the first verb misreads](T-161-crumb-vs-lane-paint.md) | ui-ux | 3 | 1 | proposed |
| T-162 | [Mount the car blinkers on the body: the four amber lamps float off the stretched sedan's corners](T-162-blinkers-sit-on-the-body.md) | visual-design | 3 | 2 | done |
| T-163 | [One seat-contact law: thighs, knees and shins clear every seat — the café stools and the elder bench](T-163-seat-contact-law.md) | visual-design | 3 | 2 | done |
| T-164 | [Hair that is not a plank: one fitted dome cap on every head (café sitter, elder, tourist)](T-164-rounded-hair-caps.md) | visual-design | 3 | 2 | done |
| T-165 | [Ground the gait: the people-locomotion constants probe — a live census instrument, its recorded ledger, and the rate pins the suite never had](T-165-walk-constants-probe.md) | visual-design | 3 | 2 | done |
| T-166 | [Traffic holds that read calm: honk etiquette, oncoming-gated passes, and a force-commit that checks the box](T-166-traffic-hold-calm.md) | worldbuilding | 4 | 3 | done |
| T-167 | [Dev tool 1: the hunger lock — pilot verbs freeze and refill the survival clock](T-167-dev-hunger-lock.md) | tooling | 4 | 1 | done |
| T-168 | [Dev tool 2: the starter verb pack — spawn a car, blink its lights, teleport the pigeon, freeze traffic](T-168-dev-verb-pack.md) | tooling | 4 | 2 | done |
| T-169 | [Dev tool 3: the call verb — one-hop method invocation on the running world from a JSONL line](T-169-dev-call-verb.md) | tooling | 3 | 3 | done |
| T-170 | [Pilot sessions never steal the desktop: hidden-from-focus launch by default, a `--shown` opt-out](T-170-pilot-hidden-launch.md) | code-optimization | 4 | 2 | done |
| T-211 | [Linux gate box: the pilot harness runs on POSIX (the Ubuntu testing box)](T-211-linux-gate-box.md) | tooling | 4 | 3 | done |
| T-262 | [Thermals over Ames: updrafts that come and go, so a pigeon can cross town on one hunger bar](T-262-thermals-over-ames.md) | flight-control | 4 | 3 | done (Gate 3 open: the owner's fly-into-a-stream feel, the campus-to-downtown bar read, and the looks) |

**Backlog quality audit (2026-09-30):** all 38 proposed tickets were audited —
22 solid, 15 need fixes, 1 stale (T-084). All 16 flagged tickets have since
been re-reviewed and fixed in their files (see the addendum at the end of
[backlog-audit-2026-09-30.md](backlog-audit-2026-09-30.md) for the per-ticket
fixes and commits). Tickets still go stale fast — re-verify a ticket's
current-state section right before building it.

## Milestone 2 — the town's pigeon (3-ticket sequence approved by the owner 2026-10-11)

Direction proposed 2026-10-01 — detail and the four open forks in
[`DESIGN.md`](../DESIGN.md) → Milestone 2. Short version: the town gets memory
and sides — befriend the locals (park elders first), drive off the rowdy
visiting fans, game-day arc, real-US-city setting (Ames — fixed by the split;
US street conventions firm), no quest machinery. The old M2
sketch folds in where it serves that spine (hawk hazard, seagull rivals at the
tailgates, districts as campus/main-street/tailgate palettes, landmark bonus
targets, gamepad, settings, export builds); objectives & missions stay out.
The approved sequence: **T-113** citizen classes (first ticket, above, done) →
**T-114** the favor economy (above, ticket 2, done) → **T-115** the favor-max
victory ending (above, ticket 3, done) — named in T-113 and
forged in order after each lands.

## Mobile — play it on her iPhone (owner-directed 2026-10-14)

The owner wants the game playable on his girlfriend's iPhone. Direction decided
2026-10-14: a single-threaded web build she opens in Safari, hosted on the
owner's own server (re-targeted 2026-10-15 to the basement Linux box at
`games.matthews.mx/pigeon-simulator/` under nginx; the original Cloudflare
Pages call was shelved) — native iOS is ruled out (Godot's iOS export needs
macOS/Xcode plus an Apple developer account). Platform first as the go/no-go
de-risk, touch controls second. Both tickets are done; the hosted-URL and
iPhone Gate 3 passes are the owner's. See the ticket files for the traps list.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-118 | [A web build Safari can run: Compatibility web override, single-threaded export, Cloudflare Pages](T-118-web-safari-build.md) | platform | 3 | 3 | done |
| T-119 | [Thumbs on the city: a virtual joystick and touch buttons for the phone](T-119-touch-controls.md) | ui-ux | 4 | 2 | done |
| T-120 | [Readable thumbs: the touch buttons need an at-a-glance treatment](T-120-readable-touch-buttons.md) | ui-ux | 2 | 1 | proposed |

## M3 wave 1 — the owner's improvement batch (2026-10-17)

Six confirmed, no-further-input ideas folded out of the 2026-10-15/17
brainstorm ([`../IDEAS.md`](../IDEAS.md) — every remaining item there stays
pitched behind its open decision-log forks). Suggested order: T-121 → T-124
(the swap implements T-121's rules on the new models); T-122, T-123, T-125
and T-126 are independent.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-121 | [Unmistakable targets: reserve black-and-gold for the visitors, grow the flag](T-121-unmistakable-targets.md) | visual-design | 4 | 1 | done (Gate 3 pending) |
| T-122 | [Settings v1: invert pitch + volume on the pause menu](T-122-settings-v1.md) | ui-ux | 3 | 2 | done (Gate 3 pending) |
| T-123 | [Sound pass: coos, splat variety, and endings that aren't silent](T-123-sound-pass.md) | audio | 4 | 1 | done (Gate 3 pending) |
| T-124 | [People and cars: swap in Quaternius pedestrians and Kenney cars](T-124-people-and-cars.md) | visual-design | 5 | 3 | done 2026-10-17 |
| T-125 | [Ditch the Godot boot splash](T-125-boot-splash.md) | visual-design | 2 | 1 | done (Gate 3 pending) |
| T-126 | [Hide Quit on the web (a browser tab can't close itself)](T-126-web-quit.md) | platform | 2 | 1 | done (Gate 3 pending) |

## M3 wave 2 — owner picks from the ideas doc (2026-10-18)

Fork-free pitches pulled from [`../IDEAS.md`](../IDEAS.md) plus one
owner-directed platform ticket, run serially through the pipeline (shared
sim_test/VERIFICATION surfaces). Everything else in the ideas doc stays
pitched behind its decision-log forks.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-127 | [Xbox controller: sticks and pads drive the existing actions](T-127-xbox-controller.md) | ui-ux | 4 | 2 | done (Gate 3 pending) |
| T-128 | [Traffic spawns off-screen and drives in](T-128-traffic-spawns-offscreen.md) | worldbuilding | 3 | 2 | done (Gate 3 pending) |
| T-129 | [Web boot paints instead of stalling: sliced city boot + a loading screen that waits for warm](T-129-web-boot-paints.md) | platform | 4 | 3 | done (Gate 3 pending) |

## Mobile follow-up — owner feedback (2026-10-19)

Second hands-on pass on the hosted phone build, verbatim: "the fly button is
too small, and the poop button is too close to it." Size/spacing moves are
deliberately out of T-120's legibility scope, so this is its own
owner-directed ticket; runs through the pipeline per T-119's route note.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-130 | [Thumbs first: a bigger Fly button and real distance from Poop](T-130-bigger-fly-button.md) | ui-ux | 2 | 1 | done |

## Web boot follow-up — double loading screen (2026-10-20)

A friend's hosted-web report: "2 identical loading screens happening in close
proximity." Code-read confirmed — T-129's Fly press paints the title's
"warming up the city" note AND fades the shell's identical loader (same navy,
same words) in over it one frame later. Presentation-only; direct loop per
the T-116 precedent.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-131 | [One warming screen: the web handoff lets the shell's loader do the talking](T-131-web-double-loading.md) | platform | 2 | 1 | done (Gate 3 pending) |

## Agent play tooling — owner ask (2026-10-22)

Agent decision latency vs. realtime game speed is the bottleneck on precision
agent play (lining up dives, staging screenshots). Fix: a pilot opt-in
`--time-scale` flag — slow the simulation via `Engine.time_scale`, never the
render, default 1.0 so every launch path and gate is untouched. Default-off
debug tooling; direct-loop eligible per the T-116 precedent.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-132 | [Slow-mo for agent play: a pilot `--time-scale` flag that slows the world, not the frames](T-132-agent-time-scale.md) | tooling | 3 | 1 | done (Gate 3 pending) |

## Agent play tooling — frame step (owner ask 2026-10-27)

Mid-playtest the owner steered: even at T-132's 0.1× the game is too fast to
aim in — make it frame by frame, advancing only when the agent is ready. The
pilot channel gained pause/step/resume commands plus deferred presses (input
queued while frozen fires on the first running tick), making agent play
turn-based. Proven the same day by an agent run that WON the game (favor 100,
17 car splats, the T-115 victory screen). The economy observation that the
parked-visitor-car fountain may be too easy is an open IDEAS.md B-6 question,
not a defect.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-140 | [Frame-step agent play: pilot pause/step/resume + deferred presses](T-140-pilot-frame-step.md) | tooling | 4 | 1 | done |

## Feel — slower bird, bigger city (owner pick 2026-10-22)

[B-20](../IDEAS.md) forked three ways (cap-only / quartet / full ×0.8); the
owner picked **tine (b)**: scale the coupled speed quartet down together and
leave the turn rates alone — the only tine that buys easier aiming AND tighter
circles at once. Route: pipeline per the T-117 rule (this un-turns the T-117
dial, so its bars re-derive).

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-133 | [Slower bird, bigger city: the speed quartet ×0.8, turn rates untouched](T-133-slower-bird.md) | flight-control | 3 | 2 | done |

## City identity — parks & districts (owner direction 2026-10-23)

Owner pick: one park per district, then give each district a real theme —
campus / main-street / tailgate / residential (the fourth theme
owner-picked), dressing plus one signature silhouette per quadrant, themed
parks included. Two serial tickets: T-135 pins the parks first; T-136 themes
on top and forge-routes first (reference photos — every theme and signature
has a clear real-world counterpart). The quadrant↔theme mapping and the
signature-prop fork are T-136 owner picks at forge sign-off. Follow-up
(2026-10-24, forks picked same day): after a share the elder relocates to a
different district's bench, walking there — T-137, waits behind both.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-135 | [One park per district: pin the park roll to four mirrored blocks](T-135-one-park-per-district.md) | worldbuilding | 4 | 3 | done |
| T-136 | [District theming: four dressed quadrants, one signature silhouette each](T-136-district-theming.md) | worldbuilding | 4 | 3 | done |
| T-137 | [The grandpa shuffle: elders relocate after a share, walking there themselves](T-137-elder-migration.md) | worldbuilding | 3 | 2 | done |

## People rig — owner ask (2026-10-26)

Post-T-137 the elders' baked pose-swap figures read as a different people
model next to the tourists, and the owner dictated the fix: all humans on
one model, all rigged reasonably, walking at least sort of realistically,
sized appropriately against the furniture. Discovery in the ticket: NO human
is rigged at runtime today — T-124 shipped everyone as static pose bakes
(`animation/import=false`); the pack's live 53-joint rig and animation
library have been thrown away at import ever since. T-138 turns the rig on
for every human, retires the bake tool's people half, grows everyone to
adult scale against the furniture (capsule and the splat-read pins grow with
it), and keeps the T-078 trust-arm and T-137 migration contracts passing
UNTOUCHED as the tripwire. Pipeline per the T-124 precedent.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-138 | [One people rig: every human on the live Quaternius skeleton — real walks, sits, adult scale](T-138-one-people-rig.md) | visual-design | 4 | 3 | done |
| T-139 | [Fix the elder's giant far arm: the import split baked the skinned arm's vertices ×100](T-139-arm-mesh-space-fix.md) | visual-design | 5 | 2 | done |
| T-141 | [Fix the seated elder: hips buried in the bench, hunch fold, floating hair](T-141-elder-seated-pose.md) | visual-design | 4 | 2 | done |
| T-142 | [The café sitters wear the one people model: seated-pose bakes replace the box crowd](T-142-cafe-sitters-new-model.md) | visual-design | 4 | 2 | done |
| T-143 | [The stop signs read red: give the red face real relief over the border](T-143-stop-sign-red-face.md) | visual-design | 4 | 1 | done |
| T-144 | [The elders keep their hands down: retire the T-078 trust arm](T-144-retire-the-elder-trust-arm.md) | gameplay | 3 | 2 | done |
| T-145 | [Head props hug the skull: the elder's hair (and the tourist cap) still read as floating planks](T-145-head-props-hug-the-skull.md) | visual-design | 3 | 1 | done |
| T-146 | [The elder sits IN the bench: thighs rest on the seat, no more clipping](T-146-elder-sits-in-the-bench.md) | visual-design | 4 | 1 | done |

## Suggested build order

*(Historical — the M1 sequencing note below predates the sweep and M2; every
ticket through T-116 is done or superseded. Phase status lives in
[`../ROADMAP.md`](../ROADMAP.md).)*

T-001 (feel) and T-004 (world) are independent — run them in parallel. T-002 follows
T-001. T-003 unlocks the ground loop that T-005 needs. T-006 unlocks the target
tickets T-007/T-008, which unlock T-009. T-010 ties the loop together. T-011, T-012
and T-013 are polish that can land any time after their dependencies.

## Ames campaign (ring tickets — drafted from the master plan)

The city becomes real Ames, Iowa — owner mandate 2026-11-08, master plan at
[`../AMES-MASTERPLAN.md`](../AMES-MASTERPLAN.md), research base at
[`../references/ames-survey/INDEX.md`](../references/ames-survey/INDEX.md).
Six rings, layer-by-layer; each ring ends in a cutover ticket that flips the
default world and re-pins the suite. R6 options (day/night, traditions,
ending relocation) are NOT ticketed — they start only on owner picks
(master plan §9). Ring order is build order; IDs were minted by deterministic
scan (T-170 was max; no workflows in flight).

| ID | Ticket | Ring | Depends on | Status |
| -- | ------ | ---- | ---------- | ------ |
| T-171 | [Ames data pack](T-171-ames-data-pack.md) | R1 The Map | survey | done |
| T-172 | [Chunk baker](T-172-ames-chunk-baker.md) | R1 The Map | T-171 | done |
| T-173 | [World renderer](T-173-ames-world-renderer.md) | R1 The Map | T-172 | done |
| T-174 | [Skeleton visuals](T-174-ames-skeleton-visuals.md) | R1 The Map | T-173 | done |
| T-175 | [Landmark placeholders](T-175-ames-landmark-placeholders.md) | R1 The Map | T-173 | done |
| T-176 | [Survival rebase](T-176-ames-survival-rebase.md) | R1 The Map | T-173, T-175 | done |
| T-177 | [R1 cutover](T-177-ames-r1-cutover.md) | R1 The Map | T-174..T-176 | done |
| T-178 | [Traffic graph](T-178-ames-traffic-graph.md) | R2 The Life | T-177 | done |
| T-179 | [Traffic calm port](T-179-ames-traffic-calm-port.md) | R2 The Life | T-178 | done |
| T-180 | [Intersections](T-180-ames-intersections.md) | R2 The Life | T-178, T-179 | done |
| T-181 | [Pedestrian zones](T-181-ames-pedestrian-zones.md) | R2 The Life | T-177, T-180 | done |
| T-182 | [Parking](T-182-ames-parking-lots.md) | R2 The Life | T-178 | done |
| T-183 | [Economy scale](T-183-ames-economy-scale.md) | R2 The Life | T-176, T-181, T-182 | done |
| T-184 | [R2 cutover](T-184-ames-r2-cutover.md) | R2 The Life | T-178..T-183 | done |
| T-185 | [Lake LaVerne + the swans](T-185-laverne-swans.md) | R3 The Landmarks | T-177 | done |
| T-186 | [The campanile](T-186-campanile-hero.md) | R3 The Landmarks | T-177 | done |
| T-187 | [Central Campus](T-187-central-campus.md) | R3 The Landmarks | T-177 | done |
| T-188 | [Campus row west](T-188-campus-row-west.md) | R3 The Landmarks | T-177 | done |
| T-189 | [Memorial Union + Parks Library](T-189-mu-parks-heroes.md) | R3 The Landmarks | T-177 | done |
| T-190 | [Marston Water Tower](T-190-marston-tower-hero.md) | R3 The Landmarks | T-177 | done |
| T-191 | [Jack Trice Stadium complex](T-191-stadium-complex.md) | R3 The Landmarks | T-177 | done |
| T-192 | [Downtown heroes](T-192-downtown-heroes.md) | R3 The Landmarks | T-177 | done |
| T-193 | [Civic water towers](T-193-civic-water-towers.md) | R3 The Landmarks | T-177 | done |
| T-194 | [Rail corridor dressing](T-194-rail-corridor-dressing.md) | R3 The Landmarks | T-177, T-180 | done |
| T-195 | [Grain elevators](T-195-grain-elevators.md) | R3 The Landmarks | T-177 | done |
| T-196 | [R3 cutover](T-196-ames-r3-cutover.md) | R3 The Landmarks | T-185..T-195 | done |
| T-197 | [Text capability](T-197-ames-text-capability.md) | R4 The Names | T-196 | done |
| T-198 | [Venue signs tier 1](T-198-venue-signs-tier1.md) | R4 The Names | T-197 | done |
| T-199 | [Venue signs tiers 2–3 + ghost plaques](T-199-venue-signs-tier2-3.md) | R4 The Names | T-198 | done |
| T-200 | [Street name blades](T-200-street-name-blades.md) | R4 The Names | T-197, T-180 | done |
| T-201 | [Campus name plaques](T-201-campus-name-plaques.md) | R4 The Names | T-197 | done |
| T-202 | [R4 cutover](T-202-ames-r4-cutover.md) | R4 The Names | T-198..T-201 | done |
| T-203 | [Bbox east — Bandshell + S Duff](T-203-ames-bbox-east.md) | R5 The Town | T-202 | done |
| T-204 | [South — Reiman Gardens](T-204-ames-extension-south.md) | R5 The Town | T-203 | done |
| T-205 | [North — Ada Hayden + The Cafe](T-205-ames-extension-north.md) | R5 The Town | T-203 | done |
| T-206 | [Filler dressing](T-206-ames-filler-dressing.md) | R5 The Town | T-177 | done |
| T-207 | [Tree canopy](T-207-ames-tree-canopy.md) | R5 The Town | T-172 | done |
| T-208 | [Tailgate dressing](T-208-ames-tailgate-dressing.md) | R5 The Town | T-191, T-182 | done |
| T-209 | [Performance pass + web fork](T-209-ames-perf-pass.md) | R5 The Town | T-206..T-208 | done |
| T-210 | [R5 cutover](T-210-ames-r5-cutover.md) | R5 The Town | T-203..T-209 | done |
| T-215 | [Entry-hardware performance — the traffic physics storm, re-derive the budget](T-215-entry-hardware-perf.md) | R5 The Town (BLOCKS T-210) | T-209 | done | (T-214 superseded into it) |
| T-216 | [Cross-platform autoplay determinism](T-216-cross-platform-autoplay-determinism.md) | R5 The Town | T-215 | proposed | (the world's citizens diverge by platform; the eat loop itself fixed in T-215) |
| T-217 | [Tree collision — the canopy is solid to the bird](T-217-tree-collision.md) | R6 (owner pick) | T-207, T-175 | done |
| T-218 | [Buildings intersect when they shouldn't — 1,239 interpenetrating massing pairs, one duplicate entry](T-218-building-intersections.md) | R6 (owner pick) | T-172, T-175, T-206 | proposed | (probe: `tests/tools/building_intersect_probe.py`; truth pass: real footprints clean in 1,237/1,239 — AABB render + one z-fighting duplicate church; 2026-12-04 QA addendum: the Lloyd roof over South Riverside Drive, the prism-bottom z-fight, the Reiman conservatory pair the probe cannot see) |
| T-219 | [Players hear the game — exports boot audible, runs from source stay silent](T-219-players-hear-the-game.md) | R6 (owner pick) | T-101, T-122 | done | (the sound rule, owner 2026-11-23) |
| T-220 | [Trails vanish with their chunk's houses — trail_quads join the chunk bounds](T-220-trail-quads-chunk-bounds.md) | R6 (owner pick) | T-172, T-205 | done | (10 chunks / 131 trail quads culled outside their bounds; fixed + re-baked, found by the 2026-11-23 review) |
| T-221 | [The pigeon's map — points of interest and the elder parks](T-221-pigeon-map.md) | R6 (owner pick) | T-198, T-183 | done (Gate 3 open: a new player can name the three elder parks and point at the nearest one from the map — the owner's own pass is pending) | (owner pick 2026-11-24 — the long-term answer to "where are the elders?"; near-term: one sharing elder on a bench in plain sight at spawn; round-1 review fixed the marker's right-turn redraw guard, agent-accepted 2026-12-16) |
| T-222 | [Breadcrumbs at benches — lunch benches with seated eaters](T-222-crumbs-at-benches.md) | R6 (owner pick) | T-260 | done (the owner's exception 2026-12-17: merged with Gate 2's floor print at 29 on the gate box; Gate 3 open — from spawn a lunch bench with someone eating is visible, land, eat, see the crumb come back) | (owner pick 2026-11-24 — the near-term food fix; ten benches, 2 free crumbs each, refill 25 s; the measured frame cost and the owner's ruling are recorded in the ticket) |

**Ames build order:** T-215 (entry-hardware perf — the traffic physics storm; absorbs the superseded T-214) — the gate box canary caught a 1 fps budget on a 2015 machine; blocks T-210's grand tour) precedes T-210. **Ames build order:** R1 serial (T-171→T-172→T-173→T-174/T-175 parallel→
T-176→T-177); R2 mostly parallel after T-178; R3 heroes fully parallel after
their T-177 dependency (recommend the survey's recognition order: stadium →
LaVerne → campanile → campus → rail); R4 serial after T-197; R5 parallel
after T-203. Within-ring parallelism rides the per-ticket worktree lanes;
cross-ring is serial by design. Pipeline runs deploy nothing by default;
`deploy:true` publishes a merged build to the testing site only — production is
never a pipeline target (it deploys from `main`, and its redeploy waits on the
slim build).
| T-212 | [The testing deploy target: the Ames branch at /pigeon-simulator/testing](T-212-testing-deploy-target.md) | tooling | 3 | 1 | done |
| T-213 | [Box gate runner: the machine gates run on the Ubuntu box](T-213-box-gate-runner.md) | tooling | 4 | 2 | blocked (parked 2026-12-08 — revisit later; landed in substance, the saved sweep's gate leg is the remainder — see the ticket's note) |
| T-214 | [Ames · the tailgate-zone traffic storm: the frame halves inside the game-day lot sea](T-214-ames-tailgate-traffic-storm.md) | code-optimization | 4 | 3 | superseded (into T-215 — its measured storm is T-215's lead evidence) |
| T-261 | [No Godot on the owner's desktop: the box door — working-tree sync, remote Godot, remote pilot sessions, the Gate 2 GPU lock](T-261-box-door-no-godot-on-desktop.md) | tooling | 5 | 2 | done (Gate 3 open — the owner's look at a box-rendered shot) |

## QA pass — the Ames world (2026-12-04)

An eyes-on QA review of the whole world (nine muted pilot sessions: an own pass
plus six area passes; ~2,400 saved frames; the cited evidence and its capture
recipe live in
[`../references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md)).
Flight controls and the street map held up; the defects are in how things look.
T-230, T-231, T-232 and T-233 landed on 2026-12-04; T-251, T-235, T-236,
T-237 and T-238 on 2026-12-05; T-239, T-240, T-241, T-242, T-245, T-246, T-247,
T-248, T-249, T-250 and T-258 on 2026-12-06 (each with its Record in the
ticket). The feel-routed remainder went through the ticket pipeline once the
owner picked: T-257 (2026-12-13), T-252 (2026-12-13), T-243 (2026-12-13),
T-234 (2026-12-14) and T-244 (2026-12-15), each done with its Gate 3 flight
open. Two are still `proposed`: T-253 (pipeline-routed — it moves the bread
supply) and T-259 (waiting on the owner's ruling).
Four QA findings did
not become tickets: the lone red "flasher" disc is the Duff Avenue wigwag by
design (noted under T-232); Mother's Pub's sign is present (the report came
from a wrong-building screenshot — corrected in T-238); the "bench in a slot"
on Welch is a café table inside T-218's known fixup overlap; and the Vet Med ×
Lloyd road-under-the-roof and Reiman conservatory interpenetrations are new
symptoms of T-218 (its QA addendum). T-227 was never minted; the batch starts
at T-230.

Severity is the QA report's: **A** plainly broken, **B** "that's odd", **C**
polish.

**Owner decisions recorded (2026-12-04)** — five tickets carry a Decisions
bullet in their header: T-244 lands both halves (the rectangular boundary *and*
the fog); T-234 is splash-and-bounce; T-243 leaves thin sign posts and pole
masts pass-through; T-242 leaves McCarthy × Beach undressed ("for now"); T-230
keeps today's single Esc press, which closes the pause menu and its settings
panel together (the owner's answer was "Probably closes the menu?" — a leaning,
to confirm at pickup).

| ID | Ticket | Area | Severity | Depends on | Status |
| -- | ------ | ---- | -------- | ---------- | ------ |
| T-230 | [Menu panels draw over the screens beneath them and leak keyboard input](T-230-menu-panels-overlap-and-leak-input.md) | menus | A | — | done |
| T-231 | [Hill-sized house roofs on big buildings](T-231-hill-sized-house-roofs.md) | bake · roofs | A | T-172, T-206 | done (bound changed — see its Record) |
| T-232 | [Crossbucks without a railroad: the Jewell Subdivision has crossings but no rails](T-232-crossbucks-without-a-railroad.md) | rail | A | T-174, T-194, T-205 | done (one crossbuck remainder — see its Record) |
| T-233 | [The Carlos Quesadilla food truck stands on the Jack Trice playing field](T-233-truck-on-the-jack-trice-field.md) | stadium | A | T-199, T-208 | done |
| T-234 | [Lakes are solid ground](T-234-lakes-are-solid-ground.md) | water · feel | B | — (pipeline) | done (Gate 3 open: skim / land / waddle in — the read is water, not lawn) |
| T-235 | [Lakes do not read as water](T-235-lakes-do-not-read-as-water.md) | water | B | T-174, T-205 | done (colours changed from the proposal — see its Record) |
| T-236 | [The South Skunk River is missing](T-236-south-skunk-river-missing.md) | water | B | T-174, T-205 | done (a mapped bank polygon, not a ribbon — see its Record) |
| T-237 | [Jack Trice does not read as a football stadium](T-237-jack-trice-reads-as-soccer-pitch.md) | stadium | B | T-191 | done |
| T-238 | [Venue signs the player cannot see](T-238-venue-signs-players-cannot-see.md) | the names | B | T-197, T-198, T-199 | done |
| T-239 | [Roofs that read as holes](T-239-roofs-read-as-holes.md) | heroes · roofs | B | T-189, T-206 | done |
| T-240 | [The ISU Arboretum has no trees](T-240-arboretum-has-no-trees.md) | canopy | B | T-207, T-217 | done |
| T-241 | [The CyRide depot lot is bare grass](T-241-cyride-depot-lot-is-bare.md) | parking | B | T-182, T-208 | done |
| T-242 | [The south spine's corners are undressed](T-242-south-spine-corners-undressed.md) | corners | B | T-180, T-200, T-204 | done |
| T-243 | [Static props have no collision](T-243-static-props-have-no-collision.md) | collision · feel | B | T-182, T-208, T-217 (pipeline) | done (Gate 3 open: land in a tailgate lot and waddle into an RV and a car; try the truck) |
| T-244 | [The world edge is a hard seam into void, and the turn-back cue fires too late](T-244-world-edge-seam.md) | world | B | T-023 (pipeline) | done (Gate 3 open: fly the seam until turned, then the 650 m horizon read — and the along-seam wedge's fate) |
| T-245 | [Stop signs have no STOP legend](T-245-stop-signs-have-no-legend.md) | corners | C | T-143, T-180 | done |
| T-246 | [The poop-ready cue renders as a bare "F"](T-246-poop-ready-cue-bare-F.md) | HUD | C | T-077 | done |
| T-247 | [The game never names Ames](T-247-the-game-never-names-ames.md) | menus | C | T-010, T-197 | done |
| T-248 | [Distance render artifacts](T-248-distance-render-artifacts.md) | render · heroes | C | T-206, T-239 | done |
| T-249 | [Parking lots have no asphalt: cars stand on grass](T-249-parking-lots-have-no-asphalt.md) | parking | C | T-182, T-191 | done |
| T-250 | [Hilton Coliseum's medallion reads as a black hole](T-250-hilton-medallion-reads-as-black-hole.md) | heroes | B (by design — may close) | T-190, T-191 | done |
| T-251 | [A pending fell-out swap survives the restart: the car spawner's retry loop trips on a freed car](T-251-fell-out-swap-survives-restart.md) | traffic | B | T-010, T-183 | done |
| T-252 | [The fleet falls out of the world when the pigeon loiters deep inside a campus block](T-252-fleet-falls-out-inside-campus-block.md) | traffic | B | T-147, T-178, T-183 (pipeline) | done (Gate 3 open: roost Curtiss Hall a minute — the streets keep their cars) |
| T-253 | [Worrell and Clear Creeks are missing: the named-stream rule is a bread-economy change](T-253-worrell-clear-creeks-missing.md) | water | C | T-174, T-176, T-236 (pipeline) | proposed |
| T-257 | [A Gate 1b scenario that dies mid-flight is a silent pass](T-257-gate1b-dead-scenario-is-silent.md) | tooling | B | — | done |
| T-258 | [Ribbon joints: the creek and the trails part at every bend](T-258-ribbon-joints-part-at-bends.md) | water · trails · bake | C | T-174, T-205 | done |
| T-259 | [Shadow edges: a sawtooth fringe on one wall reference, and pavement edges that are not serrated](T-259-shadow-edges-fringe-and-pavement.md) | render · lighting | C | T-209, T-215 | proposed |

**Found while landing the batch (2026-12-04, T-230's Gate 2):** T-251 and
T-252. In the windowed autoplay's last four seconds the whole car fleet falls
out of the world (pre-existing — reproduced on the committed tree), and a
swap still pending at the restart leaves a freed car in the spawner's retry
loop, an intermittent `SCRIPT ERROR` in Gate 2. Evidence:
[`fell-out-autoplay-ab.txt`](../references/qa-2026-12-04/fell-out-autoplay-ab.txt).
**Found while landing T-236 (2026-12-05):** T-253 — the river's ticket
default ("every named stream") would have added up to 768 bread spots, so
the creeks list stayed hard-coded and the generalisation became its own,
pipeline-routed ticket.
**Found while landing T-250 (2026-12-06):** T-257 — a scenario that hits a
script error part-way through reports nothing, is counted nowhere, and the
run stays green: 177 result lines for 178 scenarios, `0 failure(s)`, exit
0. Caught by comparing the pass count by eye. No recorded result is
affected; the gate's pass definition needs the fix.
**Split out of T-248 (2026-12-06):** T-248 landed only its parts C and D —
the gable prism's winding (every anonymous roof in town shaded inverted;
The Cafe's roof crosshatch was its shadow acne). The other two parts became
their own tickets: T-259, the shadow edges — the measurement split that
item in two (the pavement reference is straight at zoom; the wall fringe
is real and was not reproduced) — and T-258, the ribbon joints, a
bake-side miter that landed the same evening.

**Grouping at pickup (no order imposed):**

- *Script-only and small, no re-bake:* T-230, T-233 (one pack POI), T-238,
  T-245, T-246, T-247, T-250.
- *One re-bake cycle covers* T-231, T-235, T-236, T-239 part 2, T-240 and
  T-258 (T-248's ribbon half) — all re-pin the same bake-identity rows, so
  landing them together pays that re-pin once. (Landed one ticket at a time
  in the event — each re-pin ran on its own.)
- *Feel changes — pipeline:* T-234, T-243 and T-244; T-253 moves the
  bread supply.
- *Ledgers that move together:* T-242 (every corner-driven count) and T-232
  (the rail pins).

## Owner findings — the bird and the cars (2026-12-06)

The owner played the build and reported three defects in one breath: "The
pigeon is too large, and he wobbles when he flys" … "it's the size of a car"
… "speaking of cars, they don't have wheels". Each was measured before it
was ticketed — five in-game shots, the car meshes' extents, and a headless
probe that logs every tick of the real `player.tscn` in flight
([`../references/owner-findings-2026-12-06/`](../references/owner-findings-2026-12-06/research.md);
the probe is `tests/tools/flight_probe.gd`). The owner confirmed both bird
readings the same day: a real pigeon, and "the wobble is the flap".

| ID | Ticket | Area | Severity | Depends on | Status |
| -- | ------ | ---- | -------- | ---------- | ------ |
| T-254 | [The pigeon is the size of a car (and hovers 30 cm off the ground)](T-254-pigeon-is-the-size-of-a-car.md) | player · scale · feel | A | T-229, T-002, T-044 (pipeline) | done (Gate 3 open: does the town feel right around this bird — the owner's flight) |
| T-255 | [The pigeon lurches on every flap (the "wobble")](T-255-pigeon-lurches-on-every-flap.md) | flight · feel | A | T-229, T-011 (pipeline) | done (Gate 3 open: the owner's own flight pass — the flap reading as a wingbeat on a climb, a glide and a landing approach) |
| T-256 | [Cars have no wheels on their right side](T-256-cars-have-no-wheels-on-the-right.md) | cars | B | T-124 | done |

**What the measuring found:** the bird is about five times a real pigeon
(1.76–1.95 m long, a 2.26 m wingspan, as tall as a person when it stands) and
its feet hang 0.30 m above the ground. The "wobble" is the flap itself — a
24° wing pop, a 37° wing slam and 31 cm of body travel per beat, and flaps
faster than 0.31 s apart get no beat at all; nothing in the flight model
oscillates on its own. And the bake that fits the Kenney car mirrored the
wheel positions but not the wheel mesh, so the right-hand tires sit 0.32 m
inside their arches.

**Order:** T-256 is independent and small. If both bird tickets are picked,
T-255's Gate 3 flight belongs after T-254 — the real-size rig makes the
per-flap path bob 2.3× bigger on screen.

## Survival geography — the bread pointer (2026-12-15)

T-222 (crumbs at benches) has named an unticketed prerequisite since
2026-11-24: the HUD's bread slot reads "city N m" from nearly the whole Ames
map, because its edge test is the retired city's ring. Minted as its own
ticket when the owner picked it on 2026-12-15, and landed direct — a HUD
read, no feel or bread-supply change. T-222's dependency on it is clear.

| ID | Ticket | Area | Severity | Depends on | Status |
| -- | ------ | ---- | -------- | ---------- | ------ |
| T-260 | [The bread pointer reads "city" from nearly the whole town: its edge test is the retired city's ring](T-260-bread-pointer-off-city-law.md) | HUD · wayfinding | A | — | done (Gate 3 open: from spawn the slot says "bread" and leads to a crumb; past the turn-back cue it says "city") |

## Web mobile — the Option A fork (owner pick 2026-11-28)

The web-fork call from T-209 §5 resolved: **Option A — re-diet and redeploy**
("I would definitely like this to be mobile workable"). T-223 is the spike —
the full lever inventory with a measured download census, and the owner's two
added questions answered (device detection at the site; progressive map
download — boot the campus, fetch chunks as you fly). T-224 and T-225 carry
the two levers already certain regardless of what the spike finds. Prod
redeploy gates on the slim build landing; the testing deploy (T-212) is the
measurement wire.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-223 | [Web-mobile spike: every lever to a phone-workable build, measured — device detection, a streamed map, and the full download census](T-223-web-mobile-spike.md) | platform (spike) | 5 | 1 | done (owner build-order pick open) |
| T-224 | [The bird hunt: find / import / animate a better pigeon from the internet](T-224-bird-hunt-spike.md) | visual-design (spike) | 5 | 3 | done (2026-11-29: 30+ screened, 8 rendered in-engine; **owner picked MuteAssets $2.99**) |
| T-225 | [Sub-slice the city_visuals boot phase: the one 3.6 s frame becomes N paintable slices](T-225-boot-slice.md) | platform | 4 | 2 | done |
| T-226 | [The adaptive shell: the site knows phone from desktop and serves each the right build](T-226-adaptive-web-shell.md) | platform | 4 | 2 | proposed |
| T-228 | [The streamed map: boot the spawn region, fetch chunks as you fly](T-228-streamed-map.md) | platform | 5 | 4 | done (Gate 3 browser flight open) |
| T-229 | [The MuteAssets pigeon swap: the $2.99 bird becomes the player pigeon](T-229-muteassets-pigeon-swap.md) | visual-design | 5 | 3 | done (Gate 3 open: the owner flies the new bird) |

**The spike's findings (2026-11-28):** first load 82.0 MiB wire; the bird's
six S3TC textures are 21.34 MiB of the 44 MiB pck (48%) AND ship with zero
ETC2/ASTC variants (a hard phone defect — iOS has no S3TC); the server has
NO compression configured (one Caddy line: first load → ~24.7 MiB); device
detection verified working in the shell; streaming verified feasible with
parse measured at 0.55 ms/chunk and the real cost being the all-resident
gate accounting (the re-derivation list lives in T-228). **2026-11-29
owner re-route + pick:** the current bird's look failed his bar ("it
sucks"), so T-224 became the bird-hunt spike — 30+ screened, 8 rendered
in-engine — and the owner picked **MuteAssets "Low Poly Birds" ($2.99)**:
T-229 carried the swap and landed with the census's texture law (the diet +
ETC2 fix) on the new bird — done, Gate 3 open.

## Performance pass — mobile 30 fps & PC headroom (owner-directed 2026-12-23)

Following the initial mobile 30 fps tier (`6e0ebbd`) and T-262 thermals, a full
re-review identified remaining GPU, CPU, geometry, boot, and delivery levers
across both mobile WebGL2 and desktop PC. Existing tickets **T-225** and
**T-228** landed alongside T-263…T-269. **Measured on the Intel HD 530 basement
gate box (2026-12-23):** Gate 2 jumped from **29–30 fps → 58 fps** (60 Hz
ceiling), `density_cpu_budget` dropped to **473.2 ms** (budget 750), Gate 1b
passed **204 PASS / 0 FAIL / 0 SCRIPT ERROR**, and Web `index.pck` dropped from
**22.3 MB → 7.6 MB** raw (`0` `SharedArrayBuffer` matches).

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-263 | [Universal & mobile render quick wins: 2-tri flat quads, shadow PCF, tree backface culling, far clip, updraft & material trims](T-263-render-quick-wins.md) | code-optimization | 5 | 1 | done |
| T-264 | [CPU & physics trims: far-car physics LOD, crosswalk scan gate, blinker dirty-check & player ray cache](T-264-cpu-physics-trims.md) | code-optimization | 5 | 2 | done |
| T-265 | [Mobile dynamic 3D resolution governor (30 fps floor)](T-265-mobile-fps-governor.md) | platform | 4 | 1 | done |
| T-266 | [Desktop spatial bucketing for Intersections, Parking & CafeVisuals](T-266-desktop-spatial-bucketing.md) | code-optimization | 5 | 2 | done |
| T-267 | [Decimate PeopleRig / SitBake crowd meshes (~14.4k tris/person → ~2k tris/person)](T-267-people-mesh-decimation.md) | code-optimization | 5 | 2 | done |
| T-268 | [Occluder audit & mobile/web skip](T-268-occluder-audit.md) | code-optimization | 3 | 1 | done |
| T-269 | [Web export slimming & Caddy HTTP compression handoff](T-269-web-export-and-compression.md) | platform | 5 | 1 | done |

## Hunger tuning (owner pick 2026-12-24)

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-301 | [Hunger drains at one steady rate; flapping costs slightly more](T-301-steady-hunger-drain.md) | gameplay | 4 | 2 | done (owner: feel) |

## Does it look like Ames? (owner ask 2026-12-24)

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-302 | [Every Ames landmark is recognizable](T-302-landmarks-recognizable.md) | visual-design | 5 | 3 | done |
| T-303 | [Buildings have their real outlines, turns and heights](T-303-real-building-outlines.md) | visual-design | 5 | 3 | done |
| T-304 | [The old neighborhoods get their street trees](T-304-street-trees.md) | visual-design | 4 | 2 | done |
| T-305 | [The city's water towers stand where they really are](T-305-water-towers-true-positions.md) | visual-design | 4 | 1 | done |
| T-309 | [US 30 and the Duff interchange](T-309-us-30-and-duff-interchange.md) | visual-design | 5 | 3 | done |
| T-310 | [Commercial Ames is paved, and its biggest stores stand](T-310-commercial-lots-and-big-stores.md) | visual-design | 4 | 3 | done |
| T-311 | [No tree stands in a road](T-311-trees-standing-in-roads.md) | visual-design | 4 | 2 | done |
| T-312 | [Woods, prairie and farm fields stand where they are mapped](T-312-woods-prairie-and-fields.md) | visual-design | 5 | 4 | done |

## Performance follow-up — boot freezes, runtime churn & WASM diet (2026-12-23)

Second-pass audit after T-263…T-269 landed: targets the remaining **5.1 s** desktop
(~12–18 s mobile WASM) boot finish freezes (`_build_water`, `_build_survival`,
`_build_parking`), `ames_core.json` parse/RAM overhead, periodic/per-frame CPU and draw-call
churn, WebGL2 first-use shader compile hitches, and the stock 39.5 MB `index.wasm`. (Stripping
`addons/godot_mcp/*` and `tests/` from release exports is already tracked in **T-291**.)

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-292 | [Water boot triangulation (`_build_water`: 1,789 ms → <50 ms)](T-292-water-boot-triangulation.md) | code-optimization | 5 | 1 | done |
| T-293 | [Survival boot speedup (`_build_survival`: 1,895 ms → <150 ms)](T-293-survival-boot-speedup.md) | code-optimization | 5 | 2 | done |
| T-294 | [Parking boot & collider optimization (`_build_parking`: 1,397 ms → <200 ms)](T-294-parking-boot-optimization.md) | code-optimization | 4 | 2 | done |
| T-295 | [Binary runtime cache for `ames_core.json` (boot parse & Web WASM RAM)](T-295-data-pack-binary-cache.md) | platform | 4 | 2 | done |
| T-296 | [BreadSpawner 5-second top-up stall & BreadCrumb overlap/animation trims](T-296-bread-spawner-and-crumb-perf.md) | code-optimization | 4 | 1 | done |
| T-297 | [Per-frame HUD & aiming trims (`bread_pointer`, `living_tourists`, `PoopReticle`)](T-297-hud-and-reticle-per-frame-trims.md) | code-optimization | 3 | 1 | done |
| T-298 | [Train & wildlife CPU/draw-call trims (`AmesTrain`, `Swan`, `Butterfly`)](T-298-train-and-wildlife-perf.md) | code-optimization | 3 | 1 | done |
| T-299 | [WebGL2 first-use shader prewarm (eliminate first-flap/splat/updraft hitches)](T-299-webgl-shader-prewarm.md) | platform | 4 | 1 | done (Gate 3 browser check pending) |
| T-300 | [Custom trimmed Godot 4.7 Web WASM template & `.wav`→`.ogg` SFX diet](T-300-custom-web-wasm-template-and-sfx-ogg.md) | platform | 4 | 2 | done (owner: ears and iOS Safari) |
| T-306 | [A production deploy deletes the testing site](T-306-production-deploy-deletes-testing.md) | platform | 4 | 1 | done |
| T-307 | [`SKIP_BUILD=1` starts a build when there is none](T-307-skip-build-never-builds.md) | platform | 3 | 1 | done |
| T-308 | [Every parked car drives off half a second into a run](T-308-parked-cars-drive-off.md) | gameplay | 4 | 3 | doing |
| T-313 | [The gates pass over engine errors and stalls](T-313-gates-miss-errors-and-stalls.md) | dev-tooling | 4 | 2 | done |
| T-314 | [After a long flight, landing can snap the bird round to face north](T-314-landing-snaps-north-after-long-flight.md) | flight-control | 3 | 1 | done |
| T-315 | [The parallel sim runner and the landmark camera are one command each](T-315-suite-and-camera-tools.md) | dev-tooling | 4 | 1 | done |
| T-316 | [Production can be deployed from any branch, tested or not](T-316-deploy-guard.md) | platform | 4 | 2 | done |
| T-317 | [Six probes are broken, and two gate scripts start Godot on the owner's desktop](T-317-old-probes-and-desktop-gates.md) | dev-tooling | 2 | 1 | done |
| T-318 | [Updrafts carry the pigeon up in a gentle spiral](T-318-updraft-autopilot.md) | flight-control | 5 | 2 | done (the owner's feel check is open) |
| T-319 | [Fly the pigeon turn by turn from an agent: an MCP server](T-319-pilot-mcp.md) | dev-tooling | 4 | 1 | done |
| T-320 | [Boot freezes (`city_visuals_2/3/6/7`, `AmesLandmarks.within`, finish slice balance)](T-320-boot-freezes.md) | code-optimization | 5 | 1 | done |
| T-321 | [Streaming hitches on the web (ground-poly grid, double SHA-256, flight mount budget)](T-321-web-streaming-hitches.md) | code-optimization | 4 | 1 | done |
| T-322 | [Fewer draws (`AmesLandcover` ground buckets + mobile canopy domes + `LunchBenches` bucketing)](T-322-fewer-draws.md) | code-optimization | 4 | 1 | done |
| T-323 | [Tree and landmark colliders without a `CollisionShape3D` node each](T-323-shape-owner-colliders.md) | code-optimization | 4 | 1 | done |
| T-324 | [Five seconds of the web boot are in no phase](T-324-web-boot-unlisted-time.md) | platform | 4 | 2 | done |
| T-325 | [The web build ships data only the baker reads](T-325-web-runtime-data-pack.md) | platform | 5 | 3 | done |
| T-326 | [Landmarks draw at any distance](T-326-landmark-draw-distance.md) | code-optimization | 3 | 3 | done (with T-330) |
| T-327 | [Traffic is the biggest cost of a physics tick](T-327-traffic-physics-on-phones.md) | code-optimization | 4 | 3 | done |
| T-328 | [The web build never unloads the town behind you](T-328-unload-far-chunks-on-web.md) | platform | 3 | 4 | done (a long flight on a real iPhone is open) |
| T-329 | [Updrafts seen from afar look like pale dots](T-329-far-updrafts-look-like-dots.md) | visual-design | 2 | 2 | done (the owner's look is open) |
| T-330 | [From far away the town looks like flat green land](T-330-haze-hides-the-end-of-the-town.md) | visual-design | 5 | 2 | done (the owner's look on a phone is open) |

## Performance re-review — post-Ames overhaul (2026-12-27)

Third-pass audit on `550473a` after the T-302–T-319 visual overhaul and T-320–T-330
streaming/haze/updraft passes landed. Measured via a live stepped-boot + scene-tree census
on the basement box (`city_nodes=7,262`, `gi=4,279`, `no_range=184`, `shadow=1,938`,
`boot_total=2,905 ms`). Complements open tickets **T-324** (5 s unlisted web boot gap),
**T-325** (runtime data pack diet), and **T-327** (traffic physics on phones) with zero overlap.

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-331 | [`AmesMaterials` shader diet: facade distance early-out, ground culling & deduplicated shaders](T-331-ames-materials-shader-diet.md) | code-optimization | 5 | 2 | done |
| T-332 | [Draw-call & scene-node consolidation in `Landcover`, `Intersections`, and `StreetBlades`](T-332-landcover-intersection-blade-batching.md) | code-optimization | 4 | 2 | done |
| T-333 | [Range-cull the 184 infinite-distance `GeometryInstance3D`s behind the T-330 haze](T-333-range-cull-unranged-world-geometry.md) | code-optimization | 4 | 1 | done |
| T-334 | [Skip discarded record builds on streamed chunk mounts & bulk-write `_build_trees()`](T-334-streamed-mount-skip-records-and-tree-buffer.md) | code-optimization | 4 | 1 | done |
| T-335 | [Updraft spiral mobile geometry/overdraw trims & `AmesMaterials` in `ShaderPrewarm`](T-335-updraft-mobile-trims-and-shader-prewarm.md) | platform | 4 | 1 | done |
| T-336 | [Citizen `PeopleRig` mesh/material sharing & signal-driven `Area3D` checks (`Tourist`, `Elder`)](T-336-citizen-rig-sharing-and-area-signals.md) | code-optimization | 3 | 1 | done |

## Owner requests (2026-12-27)

| ID | Ticket | Category | Value | Risk | Status |
| -- | ------ | -------- | ----- | ---- | ------ |
| T-337 | [The swans defend Lake LaVerne](T-337-swans-defend-the-lake.md) | gameplay | 4 | 2 | done (the owner's feel and ears check is open) |
| T-338 | [Swans on every lake, and a splat buys a truce](T-338-swans-every-lake-and-splat-truce.md) | gameplay | 4 | 2 | done (the owner's feel check is open) |
| T-339 | [Single loading screen: mount the title overlay over the live town](T-339-single-loading-screen-title-overlay.md) | ui-ux | 4 | 2 | done (owner browser/scrim check in PLAYTEST.md) |
| T-340 | [Updrafts are white again, not gold](T-340-white-updrafts.md) | visual-design | 3 | 1 | done (the owner's look is open) |
| T-341 | [First car splat causes a massive frame drop on Web (missing shader prewarm)](T-341-first-splat-shader-prewarm.md) | code-optimization | 5 | 1 | done (owner browser check in PLAYTEST.md) |
| T-342 | [Terrain flickering on Web (WebGL2 depth precision, giant ground plate & coplanar flats)](T-342-web-terrain-flicker.md) | visual-design | 5 | 2 | done (owner browser check in PLAYTEST.md) |
| T-343 | [Roof-top flickering (cornice/parapet slabs & coplanar multi-part roofs)](T-343-roof-top-flicker.md) | visual-design | 5 | 1 | done (owner eyes-on in PLAYTEST.md) |
| T-344 | [Keep playing after winning ("Keep playing" on victory screen)](T-344-keep-playing-after-win.md) | gameplay | 4 | 1 | done (owner playtest in PLAYTEST.md) |
| T-345 | [Visual cue when updraft columns are about to despawn](T-345-updraft-despawn-cue.md) | visual-design | 4 | 1 | done (owner look in PLAYTEST.md) |
| T-346 | [The end screens misreport the run](T-346-honest-end-screens.md) | ui-ux | 3 | 1 | done |
| T-347 | [The map shows dots on a blank plate](T-347-map-shows-the-town.md) | ui-ux | 4 | 2 | done (owner look in PLAYTEST.md) |
| T-348 | [Deploy every merge to `main`](T-348-deploy-every-merge-to-main.md) | platform | 4 | 3 | done |
| T-349 | [Web load-time quick wins (PCK diet, ambience OGGs, HTML preloads, precompressed sidecars)](T-349-web-load-time-quick-wins.md) | platform | 5 | 1 | done (owner ears/browser check in PLAYTEST.md) |
| T-350 | [The "F" beside the controls hint looks like a stray button](T-350-remove-the-f-keycap.md) | ui-ux | 2 | 1 | done |
| T-351 | [A slightly fatter pigeon](T-351-slightly-fatter-pigeon.md) | art | 2 | 1 | done (owner look in PLAYTEST.md) |
| T-352 | [The game cannot start in WebKit: its data file is labelled as an archive](T-352-game-file-labelled-as-archive.md) | platform | 5 | 1 | done (iPhone check in PLAYTEST.md) |
| T-353 | [A player still flapping never sees why the run ended](T-353-mashing-skips-the-end-screen.md) | gameplay | 4 | 1 | done |
| T-354 | [Phones tell the player to press keys](T-354-phones-read-key-names.md) | ui-ux | 4 | 1 | done (phone look in PLAYTEST.md) |
| T-355 | [One screen that says what to do and what the buttons are](T-355-how-to-play-screen.md) | ui-ux | 4 | 1 | done (phone look in PLAYTEST.md) |
| T-356 | [Trees grow through the Fisher Theater and other landmarks](T-356-trees-grow-through-buildings.md) | visual-design | 3 | 2 | done |
| T-357 | [A person is worth more than a car](T-357-people-worth-more-than-cars.md) | gameplay | 3 | 2 | done (pace in PLAYTEST.md) |
| T-358 | [The first hit of a run freezes the web build](T-358-first-hit-freezes-the-web-build.md) | performance | 5 | 2 | done (laptop look in PLAYTEST.md) |
| T-359 | [Benches are invisible when you stand beside them](T-359-benches-vanish-up-close.md) | visual-design | 4 | 2 | done (phone frame rate in PLAYTEST.md) |
| T-360 | [Hitting a local costs more than hitting their car](T-360-local-people-cost-more-than-cars.md) | gameplay | 2 | 1 | done |
