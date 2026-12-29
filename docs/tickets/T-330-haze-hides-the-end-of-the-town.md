# T-330 — From far away the town looks like flat green land

- **Status:** done (the owner's look on a phone is open) · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-228 (streaming) · T-244 (the fog this replaces) · closes T-326
- **Refs:** `scenes/main.tscn` · `HAZE_END` in `scripts/ames_world.gd` · `GROUND_BIAS` in `scripts/ames_materials.gd`

## Why

Owner, 2026-12-27, on a phone: "We need more fog or something when we're really far away. Otherwise it looks like
flat green land with nothing on it." And: "The water still flickers sometimes, but less, I think."

Three causes, all in how the far distance was put together:

1. The fog, the void below the horizon and the bare ground were all the same grass green.
2. The web build kept only about 768 m of town loaded, but its fog ended at 1,100 m on phones and 2,400 m in desktop
   browsers. On phones buildings also stopped drawing at 750 m. In between lay bare ground, without its lakes.
3. The trick that keeps thin flat layers apart (T-280) pushed water and ground beyond the camera's far limit from
   about 1,000 m on phones, before the fog had covered them, so a lake was sliced off along a line that moved with the bird.

## What

1. The haze is the pale blue of the horizon, and so is the void. It ends at 1,100 m on phones and 1,500 m elsewhere.
2. Loading and every town-wide draw distance follow from where the haze ends (`HAZE_END`, `MOBILE_HAZE_END`).
   Landmarks get a draw distance too, past the haze (T-326).
3. The camera's far limit is further out, and flat layers are kept 2.5 times further apart in depth.
4. The drawn ground runs on past the town's edge until the haze has it.

## Acceptance criteria

- [x] Nothing stops being drawn or loaded before the haze covers it — `world_edge_fog_pins`, both tiers
- [x] The town can still be seen from 200 m and 300 m up on phone settings — `haze_level_200`, `haze_level_300`
- [x] No more cost per frame worth naming — table below
- [ ] Owner: the distance and the lakes on a phone

## Evidence (box, 2026-12-27, phone settings, Compatibility renderer; not a real phone)

| View | Before | After |
| ---- | ------ | ----- |
| Spawn | 5.56 ms, 167 draws | 5.80 ms, 212 draws |
| Campus from 70 m | 5.89 ms, 237 | 6.04 ms, 274 |
| Campustown | 6.56 ms, 238 | 6.63 ms, 303 |
| Downtown | 5.77 ms, 186 | 5.65 ms, 194 |
| High over town | 6.71 ms, 196 | 6.83 ms, 231 |

Flicker probe, blinking pixels before / after: Lake LaVerne low 34 / 20, high 70 / 63; Ada Hayden 4 / 1; campus
62 / 43. Close up there was little left to fix on this GPU. The change is far out: the lakes there are now loaded and
no longer cut off. A phone's own depth precision was not tested.

A first try ended the phone haze at 900 m; from 300 m up the whole town vanished in it.

**Changed requirement, changed assertion:** `world_edge_fog_pins` pinned T-244's green fog at 2,000 to 2,400 m. The
owner asked for more haze, so it now checks the rule above instead of those numbers. `mobile_perf_tier` no longer pins
the desktop far limit at 2,500 m, only that desktop does not get the phone's.
