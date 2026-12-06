# Owner findings, 2026-12-06 — the car-sized pigeon, its flap lurch, the cars' missing right wheels

The owner's report, verbatim: *"The pigeon is too large, and he wobbles when
he flys."* → *"Okay but it's the size of a car"* → *"Also, speaking of cars,
they don't have wheels."* Tickets: [T-254](../../tickets/T-254-pigeon-is-the-size-of-a-car.md),
[T-255](../../tickets/T-255-pigeon-lurches-on-every-flap.md),
[T-256](../../tickets/T-256-cars-have-no-wheels-on-the-right.md).
Everything below was taken on the committed tree `ff5094b`.

## The shots

One muted pilot session (`t254ev`, hidden window, 1280×720). The pigeon was
teleported, a car was staged with `spawn_car` (node
`/root/Main/CarSpawner/@CharacterBody3D@15693`, parked at (375.94, 0, −204.17)
facing west on Lincoln Way's north kerb), traffic was frozen, and the camera
was moved by the call verb while the tree was paused (recipe below).

| File | What it shows | Bird at | Camera → target |
| -- | -- | -- | -- |
| [`pigeon-chase-cam-grounded.jpg`](pigeon-chase-cam-grounded.jpg) | The default view on the ground arm: the bird fills about 30% of the screen height | (378.5, 0.30, −209.6), lawn | the chase camera, untouched |
| [`pigeon-beside-car.jpg`](pigeon-beside-car.jpg) | Standing on the road beside the sedan: the pigeon's head is level with the roof, and its feet hang above the tarmac | (380.3, 0.26, −204.35), road, facing south | (380.6, 0.55, −198.2) → (377.6, 0.7, −204.6) |
| [`car-road-side.jpg`](car-road-side.jpg) | The car's LEFT flank (road side): tires in both arches | (378.5, 0.30, −209.6) | (376.5, 0.8, −197.0) → (376.0, 0.6, −204.2) |
| [`car-curb-side.jpg`](car-curb-side.jpg) | The car's RIGHT flank (kerb side): two empty black arches | (380.3, 0.26, −204.35) | (376.2, 0.75, −208.3) → (376.0, 0.5, −204.2) |
| [`car-front-three-quarter.jpg`](car-front-three-quarter.jpg) | Front-left three-quarter, the pigeon's head above the rear | (380.3, 0.26, −204.35) | (372.0, 0.5, −201.0) → (376.5, 0.55, −204.6) |

## The measurements

- [`flight-probe-2026-12-06.txt`](flight-probe-2026-12-06.txt) — the flight
  probe's own print lines on this tree (the bird's posed size per clip, where
  the feet rest on a slab) and its analyser's summary (per-leg ranges, the
  oscillation check, impulses versus beats at four flap cadences, one clean
  beat tick by tick, the turn and the stall).
- The car meshes' AABBs (`assets/generated/models/cars/*.res`, car-local
  metres): paint x ±0.950 / y 0.50–1.30; glass and trim x ±0.823 / y from
  0.15–0.20; lights x ±0.950 / y 0.15–1.22; the wheel mesh x −0.380…+0.063,
  y and z ±0.380. Wheel seats: FL and RL at x −0.38 (tire −0.760…−0.317),
  FR and RR at x +0.38 (tire 0.000…0.443); z ±1.139; centre y 0.38.

## Recipes

### Free camera on a paused pilot session (the call verb)

```
python tests/tools/pilot.py send --session <id> '{"pause":true}'
# CAM=/root/Main/Player/ChaseCamera/SpringArm3D/Camera3D
python tests/tools/pilot.py send --session <id> "{\"dev\":\"call\",\"node\":\"$CAM\",\"method\":\"set_global_position\",\"args\":[[x,y,z]]}"
python tests/tools/pilot.py send --session <id> "{\"dev\":\"call\",\"node\":\"$CAM\",\"method\":\"look_at\",\"args\":[[tx,ty,tz],[0,1,0],false]}"
python tests/tools/pilot.py shot --session <id> --out <abs path>.jpg
```

- **`look_at` outlives the pause.** The chase camera re-writes its position
  and the rig's rotation every physics tick, but never the lens node's own
  x/y rotation — after `{"resume":true}` the game keeps pointing wherever the
  last `look_at` left it. Before any chase-cam capture in the same session:
  `{"dev":"call","node":"$CAM","method":"set_rotation","args":[[0,0,0]]}`.
- Keep the lens above ~0.4 m. A ground-level camera sits inside the ground
  flats and the shot is an occluded band.

### The flight probe

```
PROBE_OUT=<abs path>.jsonl <godot> --headless --path . --fixed-fps 60 res://tests/tools/flight_probe.tscn
python -I tests/tools/flight_probe_analyse.py <abs path>.jsonl
```

### Staging the bird beside a car

`{"dev":"freeze_traffic","on":true}` → `{"dev":"spawn_car"}` (the ack carries
the node and its `p`) → `{"dev":"teleport","x":…,"y":0.8,"z":…,"yaw_deg":180}`.
A teleport zeroes velocity: in the air the bird stalls before a separately
queued flap arrives, so put the first flap in the SAME command file as an
airborne teleport (`printf '{"dev":"teleport",…}\n{"action":"flap","frames":2}\n' | pilot.py send …`).
