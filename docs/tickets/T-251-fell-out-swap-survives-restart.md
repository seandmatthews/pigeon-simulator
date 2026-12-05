# T-251 — A pending fell-out swap survives the restart: the car spawner's retry loop trips on a freed car

- **Status:** proposed · **Category:** gameplay · **Ring:** found by T-230's
  Gate 2 (2026-12-04) · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-183 (round 1 — the fell-out swap), T-010 (the restart
  path); rides with T-252 (the cascade that keeps a swap pending)
- **Routing:** a freed-object guard, not a feel change — small enough for the
  direct loop if the owner agrees; otherwise pipeline like T-252.
- **Refs:** the A/B log excerpt
  [`fell-out-autoplay-ab.txt`](../references/qa-2026-12-04/fell-out-autoplay-ab.txt)

## What happens

Gate 2 (the windowed autoplay) ends `AUTOPLAY DONE ok=true … restart=true`
but prints one `SCRIPT ERROR` at the restart instant:

```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
   at: CarSpawner._swap_fell_out (res://scripts/car_spawner.gd:305)
```

Intermittent by timing: 2 of 2 runs on the T-230 working tree, 0 of 2 on the
committed tree the same hour. The gate's pass rule ("no SCRIPT ERROR lines")
therefore flips on a coin toss until this is fixed.

**Update, later the same evening (T-232's Gate 2, A/B):** T-231's tree 0 of 3,
T-232's tree 2 of 2. The re-bake changes nothing the fleet reads —
`ames_parking.gd` and `_rail_chain_route()` read `centerlines` only, the
traffic graph takes just `grade` + `pos` from each crossing, and the
spawner's seed is the constant `city.seed_value` — so the tree decides it
only through run timing (a different boot cost moves the autoplay's restart
relative to the fleet's fell-out cascade). Expect the error on any tree until
the two-line fix lands; it is the first gate result to check each morning.

## Why it happens (verified — read the code, watched it in the A/B logs)

- `_fell_out: Array[Car]` (`scripts/car_spawner.gd:93`) holds cars awaiting a
  like-for-like replacement that the strict placement gates keep refusing;
  `_swap_fell_out()` retries them on every 0.5 s scan (`:302-309`, called from
  `_recycle_far()` `:327`).
- `_populate()` (`:203` — the restart / regeneration path) frees every fleet
  car and clears `_cars`, but never `_fell_out`.
- `_swap_fell_out()`'s `for car: Car in pending:` (`:305`) is a TYPED loop:
  assigning a freed instance errors there, before the `is_instance_valid`
  guard on the next line can run.
- So whenever a swap is still pending as the restart wipes the fleet, the
  next scan errors. In the A/B logs: run B reaches `_populate` with
  `pending=1`, run A with `pending=0` — same cascade (T-252), different luck.

## Fix (proposed)

1. `_populate()` drops the retry list with the fleet: `_fell_out.clear()`
   beside `_cars.clear()`.
2. The retry loop survives a stale entry: iterate untyped (`for car in pending:`)
   so the existing validity check does its job — or filter the valid
   instances before the loop.
3. Gate: extend the T-183 round-1 fell-out row (the scenario that reads
   `churn_spawner._fell_out`, `tests/sim_test.gd:7067`) with a leg that parks
   a pending entry, frees that car, calls `_swap_fell_out()` and
   `_populate()`, and asserts `_fell_out` is empty afterwards.

## Acceptance criteria (proposed)

- [ ] Gate 2 logs carry no `SCRIPT ERROR` on three consecutive runs (with
      T-252's cascade still present)
- [ ] The new leg is green; full Gate 1b green
- [ ] The VERIFICATION.md row for the extended scenario says so

## Verification (proposed)

Gate 1b — the extended row. Gate 2 — the three clean logs. Repro for an
agent: run `godot --path . --audio-driver Dummy res://tests/autoplay.tscn`
three times and grep `SCRIPT ERROR` (never `--sound`).

## Related

T-252 (why a swap is pending at all), T-183.
