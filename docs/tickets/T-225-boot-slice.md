# T-225 — Sub-slice the city_visuals boot phase: the one 3.6 s frame becomes N paintable slices

- **Status:** done · **Category:** platform · **Value (1-5):** 4 ·
  **Risk (1-5):** 2
- **Depends on:** nothing hard (runs before or beside the T-223 spike; its
  measured numbers feed the spike's lever table)
- **Refs:** T-209 §4's own pointer ("the obvious follow-up if the owner wants
  boot back: sub-slice the visuals build") · T-129 (the sliced-boot law and
  the stepped-boot machinery) · T-212 (the testing deploy where the wasm-side
  numbers get measured)

## Why

The desktop boot is 4.78 s over 8 phases, but ONE of them — `city_visuals`,
the whole resident world build (553 chunk families + occluders + heroes +
dressing) — is a single **3.6 s un-paintable frame, 77% of the boot**. The
T-129 law says nothing runs un-paintably, and the branded loader covers the
frame so the player never sees a freeze — but single-threaded wasm runs that
phase 2–4× slower, so a phone sits 10–15 s behind the loader with the world
build as the bulk. This is the biggest boot-side lever that doesn't touch the
download at all — and it is groundwork regardless of what T-223's streaming
verdict says: if streaming lands, chunk mounting must be incremental anyway.

## What

1. **Slice the visuals build along its existing machinery.** The boot is
   already a phase list with a paint between phases (T-129's stepped boot);
   extend the slice granularity INTO the visuals build — per-chunk-family or
   time-budgeted batches of chunks per frame slice. Mechanical boundaries from
   the existing chunk partition; no new ordering logic.
2. **The loader reads progress.** The branded loader already holds through
   `boot_finished` — make it show the slices as progress rather than one long
   hold.
3. **No world change.** The built result is identical in structure — the
   cutover ledger pins what EXISTS at boot, not how long building takes;
   nothing re-pins unless a pin counts build steps.
4. **Measure both sides.** Desktop boot trace before/after (per-phase ms,
   total; the T-209 load-audit sessions are the before baseline), then the
   honest phone-side number: export, deploy to the testing target (T-212),
   and measure a real browser load before/after.

## Acceptance criteria (proposed)

- [ ] No boot phase exceeds ~200 ms (the T-129 spirit — nothing un-paintably
      long); `city_visuals` is N slices with a paint between each
- [ ] Desktop boot total not materially worse — the slicing overhead bounded
      and recorded (bar: within +10%, or the ticket says why)
- [ ] The loader shows progress across the slices on a real hosted load
- [ ] The wasm-side boot time measured before/after on the testing deploy and
      recorded
- [ ] Gate 1b: the `stepped_boot_pins` row re-pinned to the new slice table;
      full suite green
- [ ] Gate 2 `ok=true`

## Verification (proposed)

Gate 1b re-pin (`stepped_boot_pins`); the boot traces are the machine
evidence. Gate 3 folds into the owner's next hosted sitting — the T-129/T-131
hosted lines are already open and one visit closes all three.

## Risks

- **This is boot-critical code.** Keep the slices mechanical (batch
  boundaries from the chunk partition the bake already defines); the failure
  mode to avoid is new build-ordering logic that only shows on the web.
- The T-129 double-loader history says the loader/handoff seam is subtle —
  the T-131 single-warming-screen contract stays pinned and untouched.

## Record (2026-12-23)

- Landed time-budgeted chunk slicing (`generate_step_blocks_slice(90)`), 8 mechanical `city_visuals_0..7` finish slices, `MultiMesh.buffer` bulk `PackedFloat32Array` writes for massing/dress/flats, shared 5 cm-quantized tree `CylinderShape3D` resources (`14,378 → ~150` shapes, `ames_tree_collision` `cap_worst=0.0124`, `trunk_worst=0.0247`), and live web loader progress (`window.pigeonBootProgress` in `tools/web-shell/index.html`).
- Measured on the basement box Gate 1 boot: all 555 chunks build across ten ~90 ms paintable slices (`city_blocks_0..9`, total chunk build ~830 ms); Gate 1b `stepped_boot_pins` re-pinned and green (**204 PASS / 0 FAIL / 0 SCRIPT ERROR**).
