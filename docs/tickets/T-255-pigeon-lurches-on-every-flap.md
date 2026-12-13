# T-255 — The pigeon lurches on every flap (the "wobble")

- **Status:** done (Gate 3 open: the owner's own flight pass) · **Category:** flight-control · **Ring:** owner finding
  2026-12-06 ("he wobbles when he flys") · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-229 (the clip aliasing and retiming that define the
  beat), T-011 (the presentation's `drive()` contract), T-015 / T-043 (the
  flap impulse), T-254 (if it lands first, the Gate 3 flight happens at the
  new scale — its closer rig makes the per-flap path bob 2.3× bigger on
  screen)
- **Routing:** pipeline — it is flight feel (the six clips are how flapping
  reads), so the reviewer plays it.
- **Owner confirmation (2026-12-06):** "The wobble is the flap" — the
  diagnosis below is the owner's reading as well as the probe's. One
  question stays for Gate 3: once the clip is fixed, does the per-flap path
  bob still read as a wobble? The next-to-last criterion measures it; a yes
  becomes a new camera/impulse ticket.
- **Refs:** [the evidence folder](../references/owner-findings-2026-12-06/research.md)
  · [the probe's recorded run](../references/owner-findings-2026-12-06/flight-probe-2026-12-06.txt)
  · `tests/tools/flight_probe.gd` + `flight_probe_analyse.py`

## What happens (measured on the committed tree `ff5094b`)

The owner's report: "he wobbles when he flys". Flying is flapping, and every
flap is a lurch. `tests/tools/flight_probe.gd` flies the real `player.tscn`
headlessly at a fixed 60 Hz and logs each tick. One clean, isolated flap
(0.6 s after the last one), read every 33 ms:

| | the wings | the body bone | the path |
| -- | -- | -- | -- |
| 0 ms — the flap fires | at the glide pose, +11.6° | — | vertical speed +2.5 m/s |
| 33 ms | **+35.9°: jumped 24° up** | drops 5.7 cm | vertical speed +8.9 m/s — a 6.4 m/s step |
| 70–150 ms | the power stroke: 70° down to −33.7°, peaking at 15.5° a tick | rises 8.3 cm | the bird climbs against the frame |
| 150–310 ms | 81° back up to +47.1°, where the clip **ends** | falls 9.7 cm | |
| 310 ms — the 0.05 s hand-back to glide | **+47.1° → +10.1° in 33 ms: a 37° slam, the fastest move of the whole beat** (18.5° a tick) | pops up 5.4 cm | |
| 310–600 ms | still | still | sinks back; net on-screen bob 2.3% of the screen height |

One flap is a 24° wing pop, the stroke, a 37° wing slam and about 31 cm of
body-bone travel inside a third of a second — on top of the path's own 2.3%
bob. Paced flapping repeats it two to five times a second.

Two more facts from the same run:

- **Flaps faster than one beat get no beat.** The aliased `Fly` clip lasts
  0.3125 s at its 1.6× retiming. A flap that lands while it is still playing
  calls `AnimationPlayer.play()` on the clip that is already playing, which
  does not restart it: the impulse fires and the wings do not. A press every
  0.20 s gave 15 impulses and 8 beats. Flat out (a press every 0.117 s; the
  0.12 s cooldown lets every second one through) gave 8 impulses and 4
  beats. Climbing is exactly this cadence.
- **The only cadence that reads smooth is the one that skips the slam.** At
  0.35 s the next flap fires just after the hand-back, while the wings are
  still up at +47.1°, so they never come down between beats.

## What it is not (checked in the same run)

| Suspect | Read | Verdict |
| -- | -- | -- |
| hands-off glide, 10 s | 0 pitch reversals, 0 roll, 0 screen-Y | no self-oscillation |
| a held turn, then release | bank 40° in 0.17 s, back to 0 in 0.17 s, no overshoot; the heading carries 1.7° past release | clean |
| five steering taps | five bank excursions, one per tap | tracks the input |
| the stall | the flag toggles twice in 6.8 s; the nose drops at a steady 63°/s | no flutter |
| the dive-pose threshold (nose 20.5° down) | hands-off the nose holds its attitude (0 reversals in 10 s) — nothing crosses it on its own | not reproduced; a hysteresis gap is cheap hardening, not the cause |

## Why it happens

1. **The pack's `Fly` is a looping beat.** It starts and ends with the wings
   up (+47°), as a continuously flapping bird would want. The game lays it
   over the glide pose (wings level, +11.6°) as a one-shot with 0.05 s
   blends, so both blends bridge a 24–37° pose gap in three ticks. The
   pack's other flight clips (`TakeOff`, `Land`) start from the folded pose
   and none of them ends at glide — there is no clip to alias that fixes this
   by retiming.
2. **The same clip carries a body translation** the `Glide` clip does not
   share (0.098 m of vertical travel in game), so the body drops at the
   blend in and pops at the blend out. The physics already supplies the
   vertical motion of a flap; the track doubles it.
3. **`trigger_flap()` restarts the overlay with `play()` only**, so a beat
   in flight swallows the next flap.

Not a cause: `WingL`, `WingR` and `HeadPivot` are empty nodes on this skinned
model — their lerps move nothing. Nor is the flight model: nothing oscillates
without a flap.

## Fix (proposed)

The flight model is untouched — `flap_impulse`, the cadence constants and
every bar they pin stay frozen (T-176's law). This is the clip.

1. **A beat that starts and ends at the glide pose.** Re-author
   `pigeon_flap` on the pack's rig by the T-229 Blender path (the way
   `Dive` was authored), or derive the alias at ready from `Fly`: begin
   where the upstroke passes the glide angle and end where it returns to
   it. Bar: the first and last frames within 5° of the `Glide` wing pose
   (today the last frame is 35.5° off).
2. **No body translation in the overlay** — drop or zero the flap clip's Body
   position track. Bar: body-bone vertical travel over one beat ≤ 2 cm
   (today 9.7 cm).
3. **Every flap gets its beat.** A flap arriving during a beat queues onto
   the next one or re-phases the loop; and while flaps keep arriving faster
   than the hand-back, the wings stay in the flap cycle — no slam between
   the beats of a burst. Bar: no impulse swallowed (a burst of N flaps shows
   N beats, less at most the last, or stays in the flap cycle throughout).
4. **Blend times that follow the pose gap** they bridge, with
   `_OVERLAY_BLEND` as the floor — a 5° gap needs almost none.
5. **Measure, don't fix, the path bob.** Record the probe's per-flap
   screen-Y excursion at the scale in play. The owner rules at Gate 3.

## Acceptance criteria (proposed)

- [x] `pigeon_flap_beat` (Gate 1b, new row): drives the real `PigeonVisual`
  through `drive()` + `trigger_flap()` at 60 Hz and samples the wing bones'
  span elevation and the Body bone each tick — (a) the beat's first and
  last frames within 5° of the glide pose; (b) the fastest wing swing at
  either hand-off no faster than the stroke's own peak; (c) body-bone Y
  travel over one beat ≤ 0.02 m; (d) a 15-flap burst at 0.20 s spacing
  swallows no impulse. Proven RED on today's tree with the final row code
- [x] The same numbers from `tests/tools/flight_probe.gd` and its analyser
  (the evidence baseline), before and after, in the Record
- [x] `pigeon_air_poses_track_flight`, `takeoff_3_flaps`,
  `flap_speed_envelope`, `sustained_flap_ceiling`, `stall_drops`,
  `stall_recovers` and every other flight row unchanged and green — the
  flight model did not move
- [x] Gate 2 ok=true, all six poses played — **passed on the gate box on this
  change-set's final commit before sign-off** (the box's own line:
  `import+boot:pass sim:pass autoplay:pass`); never run from this worktree
- [x] The per-flap on-screen bob is recorded in the Record, at the scale then
  in play
- [ ] Gate 3 (owner): fly a climb, a glide and a landing approach — the flap
  reads as a wingbeat, not a lurch (he confirmed on 2026-12-06 that the flap
  is the wobble he meant)

  agent-accepted 2026-12-13: the reviewer signed off on the flap reading as a
  wingbeat (judging the paused step-strip evidence below and playing where a
  still frame could not settle a question); the owner's own pass is pending.

> Pending human gates: none machine-side — Gate 2 passed on the gate box
> (above). The Gate 3 flight is the owner's own pass, with the evidence
> images committed below as its record.

**Evidence images** (committed under
[`docs/references/t-255-pigeon-flap-beat/`](../../references/t-255-pigeon-flap-beat/) —
the paused queue-then-step strip of one beat from the chase camera, one world
tick a frame, each frame's AnimationPlayer state read live and recorded; the
full-resolution set lives in the run's `.captures/review/`):

| Frame | AnimationPlayer read | What it shows |
| -- | -- | -- |
| [flap-beat-glide.jpg](../../references/t-255-pigeon-flap-beat/flap-beat-glide.jpg) | pigeon_glide | The settled cruise glide — the pose the beat must start and end at. |
| [flap-beat-strip-0.jpg](../../references/t-255-pigeon-flap-beat/flap-beat-strip-0.jpg) | pigeon_flap (early) | The beat's first ticks — wings dip INTO the downstroke, no pop up. |
| [flap-beat-strip-1.jpg](../../references/t-255-pigeon-flap-beat/flap-beat-strip-1.jpg) | pigeon_flap @ 0.133 | The power stroke's deep segment — wings below the body plane. |
| [flap-beat-strip-2.jpg](../../references/t-255-pigeon-flap-beat/flap-beat-strip-2.jpg) | pigeon_flap @ 0.236 | The upstroke/return — wings back at the glide pose. |
| [flap-beat-strip-3.jpg](../../references/t-255-pigeon-flap-beat/flap-beat-strip-3.jpg) | pigeon_glide @ 0.0 | The hand-back — the beat ended AT the Glide pose (the unwind tail). |
| [flap-beat-strip-8.jpg](../../references/t-255-pigeon-flap-beat/flap-beat-strip-8.jpg) | pigeon_glide @ 0.328 | Settled glide — the aftermath indistinguishable from the pre-flap pose. |
| [flap-climb-strip-1.jpg](../../references/t-255-pigeon-flap-beat/flap-climb-strip-1.jpg) | pigeon_flap @ 0.154 | A real climb (paused at vy +5.94): the beat's mid-downstroke, the bird gaining height. |
| [flap-climb-strip-3.jpg](../../references/t-255-pigeon-flap-beat/flap-climb-strip-3.jpg) | pigeon_glide @ 0.028 | The climb's hand-back — wings level mid-climb (the +0.86 m climb spans the strip). |

## Verification (proposed)

Gate 1b — the new row. Gate 2 — unchanged. Gate 3 — the flight above.
Evidence — the probe run before and after, and a paused step-strip of one
beat from the chase camera, two ticks a frame (recipe in the evidence
folder; reset the lens node's rotation first if the session ever moved the
camera by the call verb).

## Record (the landed fix, 2026-12-13, round 2)

**What landed** — the ticket's fix, as a derived alias, all in
`scripts/pigeon_visual.gd` (the flight model untouched, every export
byte-identical):

1. `_derive_flap_beat` derives `pigeon_flap` at ready from the pack's `Fly`:
   it samples the wings' span-elevation curve by seeking (121 steps over the
   0.5 s clip) and the `Glide` clip's own oscillation (31 steps), takes the
   glide MEAN as the anchor (measured +9.73° on this pack), trims the beat to
   the FIRST crossing of the anchor on the way down and the LAST on the way
   up (measured window 0.1017 → 0.3592 = 0.2575 clip-s), then a 0.06 clip-s
   UNWIND TAIL carries the wing rotation the rest of the way to the Glide
   pose (the stroke returns at the glide elevation but ~35° of twist away;
   half-way and end keys replace the pack's upstroke continuation). Played at
   the unchanged 1.6× the whole beat is 0.198 s — under the 0.20 s burst
   spacing, so a climb-cadence burst completes every beat. Edge keys are
   interpolated at both ends; the beat starts at the glide elevation and ends
   AT the Glide rotation.
2. The derived alias drops the pack's Body POSITION track (fix 2). The other
   13 tracks (Root/Head position, Body/Head/Tail/legs rotations) trim into
   the window with their own interpolation; the wing rotation tracks run into
   the tail.
3. `trigger_flap()` queues: a flap landing while a beat is still playing
   (`_anim.current_animation == _FLAP_CLIP`) sets `_flap_queue = 1`; when the
   beat finishes, `_on_clip_finished` plays the queued beat at once (fix 3).
   At most one queues, so the wings stop within one beat of the last press
   and `reset_pose()` clears it. `_flap_left` runs on the derived beat's own
   play length (0.198 s) so `flap_beating` mirrors the visible beat.
4. Blend times follow the pose gap (fix 4) on the BLEND-IN:
   `_OVERLAY_BLEND + gap·0.0026 s/°` (floored at `_OVERLAY_BLEND`, capped at
   `_STATE_BLEND` — the rate at which the state crossfade spans the ~70°
   fold↔glide gap; a flap out of a dive pose earns the longer blend). The
   HAND-BACK deliberately has no gap law — the round-1 stretched (~0.14 s)
   hand-back kept `pigeon_flap` in the fade-out blend list and a flap landing
   there whipped the wings (see the review below); the tail moves the unwind
   inside the clip, so the floor blend bridges a ~0° gap. The whole-clip
   fallback (no skeleton / no crossing / a real shipped `pigeon_flap`) keeps
   the pre-T-255 behavior byte for byte.
5. (r2) Every PigeonVisual instance resolves its own state (wing bones, span
   axes, anchor, beat length) from the same deterministic scans of the
   untouched pack clips — the glb's imported AnimationLibrary is CACHED and
   shared, so the SECOND instance (a restart_run, a second harness rig)
   always finds the derived beat already installed and takes only the state;
   the derived resource carries a meta tag distinguishing it from a real
   shipped `pigeon_flap`. Before this, a second instance fell back to the
   0.32 s beat length and the floor blends — reintroducing the r1 hand-back
   dip on every restart.

**Round 1 review (2026-12-13) — what it caught, what changed:**

1. *Mid-hand-back whiplash at the rapid climb/takeoff cadences (0.233–0.283
   s).* The r1 hand-back gap blend kept the flap clip fading out for ~0.14 s;
   a flap arriving in that window popped the wings +11.6…+17.1°/tick ABOVE
   the glide pose then slammed them down up to −25.9°/tick (measured at 14–17
   tick spacings, on `.captures/probe/flight_after_r1.jsonl` and a cadence
   sweep). Fix: the unwind tail (above) + the floor hand-back. The landed
   sweep reads pops ≤ +4.2° and fastest falls 19.8–22.1°/tick (the stroke's
   own peak — at these cadences the second flap chains mid-beat). Gate 1b
   coverage: the new leg C in `pigeon_flap_beat` fires flap pairs at 14/15/16/
   17-tick spacings and bars pops at +6.0° above the live glide pose and any
   downswing faster than the first beat's own stroke.
2. *Shared-library mutation stranded every second PigeonVisual.* The r1 code
   replaced `pigeon_flap` in place and early-returned when it found anything
   but the plain alias — a second instance (restart_run!) kept EMPTY
   per-instance state and ran on fallbacks. Fix: per-instance state always
   resolves (verified V1/V2/V3 identical: beat_len 0.1984, wings [10, 11],
   axes [1, 1], anchor +9.73).
3. *The step-strip screenshots showed no flap* (the r1 evidence run had the
   2-frame flap hold expire while the tree paused — zero `flap` events across
   the strip) and the r1 Record's "never above the glide pose" was false (the
   r1 after-probe read launch −34.3…**+17.9**, mash12 −34.3…**+14.4** — the
   whiplash itself). Recaptured pause-first (action+step queued together, per
   frame verified against `flap` events and the AnimationPlayer's own
   state); this Record's numbers are re-measured on the landed tree.

**Gate 1b, `pigeon_flap_beat`** — red on the pre-fix trees with the FINAL row
code (both proofs), green on the landed tree (185 scenarios, 0 failures,
0 SCRIPT ERROR, exit 0; each stash run for the red proofs: 184 pass + this
one FAIL, exit 1):

| Bar | Pre-fix (RED) | Landed (GREEN) |
| -- | -- | -- |
| (a) beat edges vs the live glide pose | **38.9° off** (bar 5.0) — the beat ended at the pack's wings-up +47.1° | **3.8°** — starts at glide, ends at the Glide rotation |
| (b) fastest hand-off swing vs the stroke's own peak | **22.6°/tick vs 20.8** — the blend pop and the 37° slam | **0.9°/tick vs 20.7** |
| (c) Body-bone Y travel over one beat | 0.019 m (≤ 0.02 — passes ONLY on T-254's 0.44× scale; 9.7 cm on the 2.23× the bar was written on) | **0.003 m** — the track is gone |
| (d) 15-flap burst at 0.20 s | **8 beats for 15 impulses** | **14 beats for 15** (one impulse rides the boundary-tick chain of its predecessor — the bar's "less at most the last"), tail clears to glide |
| (r2) mid-hand-back cadences (14–17 ticks) | r1 tree: **pops +7.8° above glide (bar +6.0)**, slams 25.9°/tick | **pops +0.8°**, slams 22.1 vs stroke 22.1°/tick |

**The probe, before and after** (same `tests/tools/flight_probe.gd` +
analyser; the evidence baseline table in the ticket body was taken on
`ff5094b` at 2.23× — these are at T-254's 0.44×; "r1 after" is the round-1
tree kept in `.captures/probe/flight_after_r1.*`, "after" the landed tree):

| Read | Before | r1 after | After (landed) |
| -- | -- | -- | -- |
| wing elevation range through the flap legs (launch/pace/mash) | −33.7…+47.1 (80.8° — the wings swung past the glide pose to wings-up every beat) | −34.3…+17.9 (launch) / +14.4 (mash12) — **the whiplash pops** | **−34.3…+12.1 (all flap legs)** — never more than ~0.5° above the glide pose |
| clean beat, first tick after the flap | +11.6 → +35.9 in two ticks (+12.1/tick pop) | +10.7, −0.2/tick — no pop | +11.0, −0.1/tick — no pop |
| clean beat, the hand-back | +47.1 → +10.1 in one tick (**−18.5°/tick slam**, the fastest move of the beat) | +9.7 → +11.6 over ~8 ticks (≤ 3.8°/tick unwind) | **+10.7 → +11.2 in one tick (+0.2/tick)** — the tail ends at the Glide pose |
| pace60 (0.6 s cadence) | 6 impulses / 6 beats, body Y travel 0.019 m | 6 / 6, 0.009 m | 6 / 6, 0.009 m |
| pace35 (`flap_interval`) | 10 / 10 | 10 / 10 | 10 / 10 |
| pace20 (0.2 s, the climb cadence) | **15 impulses / 8 beats** | 15 / 15 | **15 impulses / 14 beats** (the boundary-tick merge, within "less at most the last") |
| mash12 (cooldown floor) | 8 impulses / **4 beats** | 8 / 8 | 8 / **8** |
| flight-model legs (glide/turn/taps/stall ranges, speeds, pitch, roll) | baseline | byte-identical | **byte-identical** — the flight model did not move |

**The per-flap on-screen bob, measured not fixed** (criterion 5, at the
scale then in play — T-254's 0.44× bird, the chase camera's own trail): the
probe's screen-Y excursion on the pace60 leg reads **7.6% of the viewport
height before and after** (−13.0%…−5.5%; the 2026-12-06 evidence folder
recorded 6.7% on the pre-T-254 2.23× bird and 2.3% in the ticket table). The
bob is the physics' own climb (a flap adds ~6.4 m/s of vertical speed and the
camera trail follows), so the clip fix does not move it — the owner rules at
Gate 3 whether it still reads as wobble.

**Tuned values** — none moved: `flap_impulse` 10.4, `flap_interval` 0.35,
`flap_cooldown` 0.12, `flap_beat_seconds` 0.32 (now the fallback + pacing
mirror), `_OVERLAY_BLEND` 0.05, `_STATE_BLEND` 0.18, the retiming table's
speeds. New constants: `_POSE_GAP_BLEND_PER_DEG` 0.0026 (blend-in law),
`_FLAP_TAIL_CLIP_SECONDS` 0.06, the `_DERIVED_META` tag.

## Related

T-229 (the aliasing, the retiming, the authored `Dive`), T-011, T-015 /
T-043, T-082 (the hands-off trim, whose 2.6° dead band is why the nose holds
its attitude), T-254.
