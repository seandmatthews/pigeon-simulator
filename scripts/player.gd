class_name Player
extends CharacterBody3D
## Arcade flight model for the pigeon (T-001) plus the ground game (T-003):
## paced flap impulses, speed-generated lift, dive/pull-up energy exchange,
## banked turns and a stall below minimum airspeed in the air; gentle floor
## touches settle into a slow comedic waddle and flap takes off again. Hard
## touchdowns just skid — no damage model in M1. Every tunable is an @export
## for live tweaking. Since T-015 the airborne flap is mostly lift: its
## forward shove fades out across `flap_push_taper`, and since T-043 the
## impulse itself fades with the same blend (`flap_sustained_fade`) — pacing
## flaps converge in the low 20s of m/s and dives own the top end. Since T-036
## a fall past the `off_world_y` guard line — off the world's edge — quietly
## snaps home to `respawn_point` (Main wires the spawn corridor in). Since
## T-083 the input pitch term fades to zero across `pitch_auth_full_deg` /
## `pitch_auth_zero_deg` of |body pitch|, so held pitch-up asymptotes the nose
## just under the zero line instead of stacking degrees past vertical —
## symmetric, so steep dive entries past -50° fade progressively too. Since
## T-082 a RELEASED pitch input eases the nose toward the velocity vector
## (`trim_rate`) — hands-off flight settles into a real glide instead of
## preserving whatever deck angle the last input left. Since T-106 the bank is
## MEASURED off the body basis every frame (`_measured_roll`) and no roll
## bookkeeping exists — the same fix class pitch already had: the bank
## controller, the chase camera and the ground leveler all close on truth, the
## trim decomposes into a world-up heading turn plus a body-right pitch step
## (the only rotations that cannot apply an untracked roll), and the ground
## leveler slerps the whole basis to upright at the measured heading. Since
## T-081 the
## velocity-align chase itself is graded by lift deficiency: below
## `glide_speed` its rate fades toward `mush_align_fraction`, so a slow,
## nose-high mush heaves over into a real sink instead of the aligner bending
## the fall back along the nose into a hover (the stall machinery is untouched).
## Since T-023 an airborne pigeon past the off-world cue edge — the T-244
## engage rectangle `home_rect_half` about `home_center`, Main-wired, zero
## half disabled — gains a ramped home-bank share in `_steer`
## that makes straight-line escape impossible ahead of the T-042 guard, without
## ever over-powering a held player turn.

## Emitted when the pigeon lands or takes off — the HUD swaps its control hint.
signal grounding_changed(grounded: bool)

## Emitted every time a flap impulse actually fires — hunger (T-005) drains
## faster while flapping, and the juice pass (T-013) hooks into it too.
signal flapped

## Emitted every time a poop drop leaves the pigeon (T-006) — tests and the
## autoplay pilot count drops through it; HUD/ammo readouts may later too.
signal pooped(poop: Poop)

## Emitted when the off-world guard snaps the pigeon home (T-095) — fired right
## before `reset_flight(respawn_point)`, so a synchronous handler still reads
## the void position. Since T-087 the emission carries that departure position
## as `from`; Main's return-beat handler (the feather poof marks it) and the
## sim/pilot evidence listen.
signal off_world_reset(from: Vector3)

## Emitted at every water touch (T-234): the splash-and-bounce fired — the
## landing was cancelled and the bird is back in the air. `at` is the touch
## position; the sim harness and the pilot recorder count these (a graze
## counts exactly once; the backstop beat below is a separate `off_world_reset`).
signal splashed(at: Vector3)

## Emitted when a swan lands a blow (T-337); `at` is where the pigeon was hit.
signal struck(at: Vector3)

## AIR covers flying *and* the skid after a hard touchdown; GROUND is the waddle.
enum State { AIR, GROUND }

@export_group("Flap")
@export var flap_impulse: float = 10.4 ## Up+forward impulse of a fully rested flap (m/s). (T-133: ×0.8 of 13.0 — the coupled speed quartet; paces the slower cruise.)
@export var flap_interval: float = 0.35 ## Seconds since the last flap for full strength; faster flaps are weaker.
@export var flap_min_fraction: float = 0.25 ## Impulse fraction when mash-spamming with no rest.
@export var flap_cooldown: float = 0.12 ## Hard floor between two flaps.
@export var flap_push_taper: float = 8.0 ## (T-015) m/s band over which the airborne flap's forward shove fades: full 45° shove at glide_speed - taper, pure lift at glide_speed — flaps climb and pace, dives add speed. Tune-safe: values ≤ 0 degrade to the old fixed 45° flap. (T-133: ×0.8 of 10.0 — the band ends at `glide_speed`, so it scales with the quartet or the shove-fade zone swallows sub-glide flight.)
@export var flap_sustained_fade: float = 0.5 ## (T-043) Fraction of the flap impulse removed at full taper blend, so sustained flapping converges below the dive cap instead of at it. Tune 0.35–0.6 in playtest; 0 keeps the old full-power flap. Ground takeoffs and stall-recovery flaps (blend == 0) keep full power by construction.

@export_group("Lift & stall")
@export var gravity: float = 12.0
@export var glide_speed: float = 13.6 ## Forward speed at which lift is maximal. (T-133: ×0.8 of 17.0 — the lift model keys off `forward_speed / glide_speed`, so scaling the quartet keeps mush onset and align authority proportionally intact.)
@export var min_gravity_fraction: float = 0.2 ## Gravity fraction left at full lift (never fully cancels).
@export var stall_speed: float = 4.0 ## Below this airspeed lift collapses and the nose drops. (T-133: ×0.8 of 5.0 — the stall margin stays proportional.)
@export var stall_gravity_scale: float = 1.7 ## Gravity multiplier while stalled.
@export var stall_nose_drop_rate: float = 1.1 ## Rad/s the nose pitches down while stalled.

@export_group("Handling")
@export var max_speed: float = 28.8 ## (T-117) The WASD ×1.2 pass raised the cap 30 → 36. (T-133: ×0.8 → 28.8 — tames the dive and keeps it the speed tool.)
@export var drag: float = 0.06
@export var max_bank_deg: float = 40.0
@export var bank_rate: float = 4.2 ## Rad/s the body rolls toward the target bank. (T-117: ×1.2)
@export var full_bank_yaw_rate: float = 1.8 ## Yaw rate (rad/s) at full bank, before authority scaling. (T-117: ×1.2)
@export var pitch_speed: float = 2.64 ## Rad/s pitch rate, before authority scaling. (T-117: ×1.2)
@export var min_control_authority: float = 0.35 ## Control floor at zero airspeed so stall recovery inputs still work.
@export var pitch_auth_full_deg: float = 50.0 ## (T-083) |Body pitch| at or below which the input pitch term keeps full authority; symmetric — the falloff bites pitch-down past -50° too.
@export var pitch_auth_zero_deg: float = 85.0 ## (T-083) |Body pitch| at or above which the input pitch term reaches zero — the attitude bound that stops held pitch-up from parking the nose at or past vertical.
@export var velocity_align_rate: float = 3.5 ## How hard velocity chases the nose (1/s); this is the energy exchange.
@export var mush_align_fraction: float = 0.15 ## (T-081) Fraction of `velocity_align_rate` left at total lift deficiency (zero or backward forward speed; the clamp catches backward drift). The align rate fades linearly in `forward_speed / glide_speed` from full authority at glide speed down to this floor, so sub-glide flight's sink develops instead of being bent back along a nose-high attitude into a hover — T-061's lane-tested tail value.
@export var trim_rate: float = 0.7 ## (T-082) Rad/s the nose eases toward the velocity vector on released pitch input, before `authority` scaling — a hands-off glide settles onto its flow instead of freezing the deck angle. 0 disables the trim.
@export var ground_friction: float = 14.0 ## Horizontal decel while sliding on the ground; landings skid to a stop.

@export_group("Flare") ## T-022: pitch-up in a shallow descent sheds airspeed into a nose-high sink instead of trading it all into a climb.
@export var flare_drag: float = 0.8 ## Extra 1/s drag on the horizontal velocity while flaring, scaled by pitch input (tune 0.5–0.8; 0.8 tuned — see T-022).
@export var flare_max_sink: float = 6.4 ## Lower edge of the flare band (m/s): sinks steeper than this are dives — the speed tool — and keep their speed. (T-133: ×0.8 of 8.0 — the shallower-sinking bird shifts the dive-vs-flare edge down with it.)

@export_group("Bounds") ## T-042: the off-world guard — under the world there is no floor and no fail state but starvation.
@export var off_world_y: float = -5.0 ## The guard line (m). Unreachable over real terrain — the lowest walkable surface is the ground plate at GROUND_SEAT — so only the void past the apron ever dips below it.

@export_group("Edge nudge") ## T-023: the prevention layer ahead of the T-042 guard — past the apron nothing bent the course home, so straight-line escape was free until the fall. The nudge makes it impossible; the guard stays for anyone who fights it. (T-244) the engage shape is a RECTANGLE about `home_center`, not a circle: the world's seam is the plate's straight edge, so the cue must be per-axis (the circle fired kilometres late on the short axes).
@export var home_center: Vector3 = Vector3.ZERO ## Flat-world home the nudge steers toward — Main wires the city origin in (`_ready()`), the same Main-only wiring as `respawn_point` (Player has no City reference). Rectangle centre as well: the four engage edges sit `home_rect_half` out from it, world-axis-aligned.
@export var home_rect_half: Vector2 = Vector2.ZERO ## (T-244) Engage rectangle half extents (m, x/z) about `home_center`, world axes: past ANY of the four edges the nudge engages and Main's edge hint shows. **Vector2.ZERO (or either half ≤ 0) disables the nudge entirely** — every scene and scenario that never wires it is unaffected by construction. Replaces the T-023 `home_radius` circle.
@export var home_nudge_rate: float = 0.35 ## Nudge strength: the share of the bank envelope (max_bank_deg) the nudge commands at full ramp blend — 0.35 → a 14° home bank, well under the player's own 40°, so a held turn input always overpowers it.
@export var home_nudge_ramp: float = 100.0 ## Ramp width (m) past the rectangle's nearest edge over which the nudge strength grows from 0 to full — the engagement is gentle at the edge, firm deep past it (per axis; the T-244 rectangle read of the old radial ramp).

## Where the guard sends the pigeon (T-042): LOCAL coordinates, matching
## reset_flight's position convention. Main wires the spawn corridor in _ready()
## (Player has no City reference); the sim harness sets it directly.
var respawn_point: Vector3 = Vector3.ZERO
## Times the guard has fired this run (T-042): test evidence, and proof the
## reset cannot oscillate — the corridor sits ~360 m inside the world box, so a
## second fire would mean the respawn point itself is off-world.
var off_world_resets: int = 0

## (T-254 r2) The longest single motion call (m): the engine's motion test for
## this small sphere missed ground crossings at one-tick motions of 0.2-0.5 m,
## so longer flight motions split into even sub-calls (slides carry forward).
## A collision-integration cap, not a flight constant — no speed/pacing value
## changes. Keep it well under the collider's diameter (0.21 m, player.tscn):
## a step near that size can carry the whole sphere under the ground's face.
const COLLISION_SUBSTEP_MOTION := 0.15
## Floor-snap reach (m). The engine's snap can overshoot by most of its own
## length, so the default 0.1 pushes a sphere this small half into the ground
## for a tick while the bird skids.
const FLOOR_SNAP := 0.03
## A contact faster than IMPACT_SCRUB_SPEED (m/s) keeps only this share of the
## slid speed, once per tick: it sets how far a top-speed dive skids. Slower
## contacts, cruise landings included, keep all of it.
const IMPACT_SCRUB_SPEED := 15.0
const IMPACT_SPEED_KEPT := 0.4

@export_group("Landing & waddle")
@export var max_land_speed: float = 16.0 ## Total speed below which a floor touch settles into the waddle; faster ones skid. (T-021 raised 12 → 16: the model's own trim glide touches down at 15.3–17.2 m/s, so the bar must sit above the natural arrival. T-133 re-measured at the ×0.8 pace — the trim glide now arrives ~12–14 m/s — and KEPT 16: the bar sits further above the natural arrival, so landings are more forgiving.)
@export var max_land_angle_deg: float = 30.0 ## Steepest descent angle that still counts as a gentle touchdown.
@export var skid_settle_speed: float = 2.0 ## (T-021) Speed a rejected touch's skid must bleed under before it may still settle near rest — the touch itself was already judged (and rejected) on first contact.
@export var walk_speed: float = 2.64 ## Waddle speed (m/s) — slow on purpose. (T-117: ×1.2)
@export var walk_accel: float = 12.0 ## How fast waddling reaches walk speed (m/s²). (T-117: ×1.2)
@export var walk_decel: float = 22.0 ## How fast waddling kills leftover landing momentum (m/s²).
@export var waddle_turn_rate: float = 3.12 ## Rad/s turn rate while waddling. (T-117: ×1.2)
@export var ground_level_rate: float = 6.0 ## Rad/s the body rights its pitch/roll while on a floor.

@export_group("Water") ## T-234: water is not a landing surface — the splash-and-bounce.
@export var water_bounce_up: float = 4.6 ## Up impulse (m/s) of the splash-and-bounce — a skim off the surface, not a launch.
@export var water_bounce_damp: float = 0.4 ## Horizontal speed kept at each splash — deflected 75% toward the nearest shore and the bird spun to face it, so the water refuses a crossing.
@export var water_hold_limit: float = 2.0 ## Seconds of continuous water contact before the off-world beat fires from the nearest shore — the backstop for a hold, not a graze.
@export var splash_ring_scene: PackedScene = preload("res://scenes/splash_ring.tscn") ## The one-off ripple the splash leaves on the water.

@export_group("Swan strike") ## T-337: what a blow from an angry swan does to the flight.
@export var strike_speed_kept: float = 0.3 ## Share of the pigeon's own velocity left after the blow.
@export var strike_push: float = 6.0 ## Speed (m/s) the blow adds, away from the swan.
@export var strike_lift: float = 4.0 ## Upward speed (m/s) the blow adds: room to flap before the water.
@export var strike_grace: float = 3.0 ## Seconds after a blow in which no swan minds the pigeon.
@export var strike_shake: float = 0.8 ## Camera-shake fraction of a blow.

@export_group("Updraft") ## T-262: the thermal columns — rising air the wing flies through.
@export var updraft_climb_speed: float = AmesUpdrafts.RISE_SPEED ## Vertical wind (m/s) of a full-strength column; the circling bird climbs about 1 m/s slower than this, twice what flapping manages.
@export var updraft_assist: bool = true ## (T-318) Fly the spiral for the player inside a column; off leaves the raw thermal.

## The world whose water the bird reads (T-234). Main wires the resident
## Ames world in at the spawn corridor (`_place_pigeon_on_corridor`, the
## same Main-only wiring as `respawn_point` — Player has no City reference
## of its own); the sim harness sets it directly. null disables the whole
## response: the flat rig worlds carry no water areas and never set it.
var water_world: AmesWorld = null

## (T-262) The world whose thermal columns the bird reads — the twin of
## `water_world`, wired by Main at the spawn corridor beside it; the sim
## harness sets it directly. null disables the whole thing: an unwired bird
## (every flat rig world) polls nothing and flies byte-today.
var updraft_world: AmesWorld = null

## (T-262) The last poll's column strength the bird stood in (0..1) —
## read by the evidence only (the state stream's `updraft`, the pilot's lift
## checks); the hunger clock ignores it. 0.0 when unwired or in still air;
## zeroed while grounded (lift is airborne-only).
var updraft_lift: float = 0.0

## (T-262) Airborne ticks this run spent at strength > 0 — the autoplay
## DONE line's informational `updraft_ticks`.
var updraft_ticks: int = 0

## (T-262) This tick's vertical wind inside a column (m/s): the air the
## wing feels moves UP at `updraft_climb_speed × strength`; the airborne
## model runs air-relative on it and the wind is added back at the end.
var _updraft_w: float = 0.0

## (T-318) The autopilot that spirals the bird up a column.
var updraft_rider := UpdraftRider.new()

## True while the autopilot is flying: the HUD hint and the state stream read it.
var is_riding_updraft: bool:
	get: return updraft_rider.active

## Water touches this run (T-234) — the sim scenario's and the pilot's
## machine evidence ("splash counter incremented").
var splashes: int = 0
@export var dive_pose_nose: float = -0.35 ## Nose-pitch sine below which the wings sweep into the dive pose (~20° down).
@export var dive_pose_min_speed: float = 7.2 ## Forward speed (m/s) the dive pose demands — slow mushes stay glide. (T-133: ×0.8 of 9.0 — maneuvers that showed the dive pose keep showing it.)

@export_group("Poop")
@export var poop_scene: PackedScene = preload("res://scenes/poop.tscn") ## Projectile the poop action spawns.
@export var poop_cooldown: float = 1.0 ## Seconds between drops — mashing F stays at one dropping per second.
@export var poop_drop_offset: float = 0.13 ## Spawn distance below the body (m). (T-254: ×0.44 with the bird.)

@export_group("Audio") ## T-012: the sounds ride the state machine's own events.
@export var effort_climb_speed: float = 1.6 ## Upward speed (m/s) the pigeon must ALREADY be climbing at for a flap to also play the strained wing-beat effort sound (the impulse itself would flatter every flap). (T-133: ×0.8 of 2.0 — climbs at the slower pace are shallower.)

@export_group("Juice") ## T-013: the one-shots ride the same state events.
@export var feather_scene: PackedScene = preload("res://scenes/feather_poof.tscn") ## Feathers poof off a hard flap.
@export var dust_scene: PackedScene = preload("res://scenes/dust_puff.tscn") ## Dust kicks up on a touchdown.
@export var feather_flap_fraction: float = 0.85 ## Rested fraction a flap needs before it poofs feathers.
@export var feather_min_interval: float = 0.9 ## Hard floor between feather poofs — paced flapping never featherscreens.
@export var dust_impact_min: float = 1.2 ## Downward speed (m/s) a touchdown needs to kick up dust. (T-133: ×0.8 of 1.5 — the ticket's named trap: the ×0.8 sinks measure 1.72 on the developed trim glide (was ~1.8) and 1.23 on the short hop, so the predicted ~1.44 developed sink grazed the old 1.5 and the hop sat under it either way; 1.2 keeps every landing that dusted before dusting and widens the hop in.)
@export var land_shake: float = 0.45 ## Camera-shake fraction of a max-speed touchdown (the camera scales it by impact).

var forward_speed: float
var stalled: bool
var state: State = State.AIR

## Current bank angle in radians — the chase camera and later HUD read this.
## (T-106) Measured off the body basis, not bookkept: during any transient
## where another rotation path has moved the body, the camera follows the true
## cant, not a stale number.
var bank_angle: float:
	get: return _measured_roll()


## True while the pigeon is in the grounded waddle state — HUD and tests read this.
var is_grounded: bool:
	get: return state == State.GROUND


## True for `strike_grace` seconds after a blow (T-337): the swans let it be.
var is_reeling: bool:
	get: return _strike_grace_left > 0.0


## True while the poop cooldown has elapsed — the F readiness cue (T-077) reads this.
var poop_ready: bool:
	get: return _poop_timer <= 0.0

@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var pigeon: PigeonVisual = $Pigeon ## The T-011 presentation, driven from this state machine.

var _flap_timer: float = 0.0
var _time_since_flap: float = 10.0
var _poop_timer: float = 0.0
var _time_since_poof: float = 10.0 ## Seconds since the last feather poof — throttles the flap juice (T-013).
var _strike_grace_left: float = 0.0
var _touchdown_velocity: Vector3 = Vector3.ZERO ## Velocity of the first floor contact in flight — the landing juice reads this, not the skid's leftovers (T-013).
var _air_grace: int = 0 ## Frames after a teleport where is_on_floor() is stale and must not trigger a landing.
var _water_time: float = 0.0 ## (T-234) Seconds of continuous water-area contact — the hold backstop's clock; resets on the first dry frame.
## (T-264) Pre-allocated substep ground-approach ray — zero per-tick allocations.
var _substep_ray: PhysicsRayQueryParameters3D = null


func _ready() -> void:
	flapped.connect(pigeon.trigger_flap) ## Every real flap impulse plays a wing beat (T-011).
	_substep_ray = PhysicsRayQueryParameters3D.new()
	_substep_ray.exclude = [get_rid()]
	floor_snap_length = FLOOR_SNAP


## Hard-reset position, orientation and motion (sim harness, later restart flow).
func reset_flight(pos: Vector3, yaw_deg: float = 0.0) -> void:
	position = pos
	rotation = Vector3(0.0, deg_to_rad(yaw_deg), 0.0)
	velocity = Vector3.ZERO
	_flap_timer = 0.0
	_poop_timer = 0.0
	_strike_grace_left = 0.0
	_time_since_flap = 10.0
	_time_since_poof = 10.0
	_touchdown_velocity = Vector3.ZERO
	forward_speed = 0.0
	stalled = false
	updraft_lift = 0.0 ## (T-262) a teleport starts clean; the poll re-reads next tick.
	_updraft_w = 0.0
	updraft_rider.reset()
	_air_grace = 2
	_set_state(State.AIR)
	pigeon.reset_pose()


func _physics_process(delta: float) -> void:
	## (T-042, adopting T-036) Off-world guard: past the apron there is no floor
	## and no fail state but starvation, so the fall would run for minutes with
	## the HUD alive. Below the line, walk the fall back to the respawn corridor
	## with the existing hard reset — quietly (no sound, no popup; the return is
	## the beat) — after which the pigeon drops the short spawn drop and lands
	## normally. The counter makes a double fire loud: the corridor sits ~360 m
	## inside the world box, so a second fire would mean the respawn point
	## itself is off-world.
	if global_position.y < off_world_y:
		off_world_resets += 1
		off_world_reset.emit(global_position) ## (T-095, T-087) Beside the increment, before the reset — handlers see the void position, carried as `from`.
		reset_flight(respawn_point)
	_flap_timer = maxf(_flap_timer - delta, 0.0)
	_poop_timer = maxf(_poop_timer - delta, 0.0)
	_strike_grace_left = maxf(_strike_grace_left - delta, 0.0)
	_time_since_flap += delta
	_time_since_poof = minf(_time_since_poof + delta, 10.0)
	if _air_grace > 0:
		_air_grace -= 1
	if state == State.GROUND:
		_flap() ## A grounded flap is a takeoff; it flips the state to AIR.
	if state == State.GROUND:
		_waddle(delta)
		move_and_slide()
		if not is_on_floor():
			_set_state(State.AIR) ## Waddled off a ledge — back to flight.
	else:
		_air_physics(delta)
	_update_pose(delta)
	_check_water(delta) ## (T-234) water is not ground — runs after the move, every tick.


## (T-234) The water half of the state machine, polled after the move:
## overlapping a water area while at the surface (grounded, or the skid's
## floor frames) fires the splash-and-bounce — the landing is cancelled and
## the bird is pushed back into the air, its damped horizontal speed washed
## toward the nearest shore; a waddle into water from the shore reads the
## same way and cannot carry the bird across. The poll honours the SAME
## predicate as the touch frame (`is_water_surface`, the one place the dry
## corridor lives — the round-1 review caught the raw overlap splashing the
## bird on the dry asphalt of every bridge): a street or rail line crossing
## water rides its own ribbon above it, so a landing or a hold there is
## pavement — never a splash, never the walk home. A bird that somehow STAYS
## in actual water accumulates `_water_time`; past `water_hold_limit` the
## existing off-world beat fires from the nearest shore point (the reset
## walks home — a hold, never a graze: a single touch leaves contact within
## a tick and the clock resets on the first dry frame).
func _check_water(delta: float) -> void:
	if water_world == null:
		return
	if not water_world.overlaps_water(self):
		_water_time = 0.0
		return
	if not water_world.is_water_surface(global_position):
		_water_time = 0.0 ## Dry corridor over water — the bridge is pavement.
		return
	_water_time += delta
	## The `velocity.y < 1.0` gate is the one-contact-one-splash law: the
	## touch frame's settle gate has already fired the bounce (up velocity on
	## the bird), and the same-frame area poll — whose overlap state lags the
	## move by a flush — must not double it. A real repeated skim clears the
	## gate on every arc's descent.
	if state == State.GROUND or (is_on_floor() and _air_grace <= 0 and velocity.y < 1.0):
		_splash_bounce()
	elif _water_time > water_hold_limit:
		off_world_resets += 1
		off_world_reset.emit(water_world.nearest_shore(global_position))
		reset_flight(respawn_point)


## The splash-and-bounce (T-234): the touch evidence (counter + signal — the
## sim and the pilot count these), the wet slap through `Sfx` (verified by
## `Sfx.played_counts`, never by listening), a one-off ripple ring on the
## water, then the bounce: vertical velocity replaced with the up impulse
## and the damped horizontal speed DEFLECTED toward the nearest shore, the
## bird SPUN TO FACE IT — the water refuses the crossing, so a held-forward
## waddle cannot hop across even a 6 m creek ribbon (every touch washes the
## bird back out toward its entry bank, nose leading) while a fast lake
## arrival keeps most of its skim, washed shoreward. Never settles: the
## state leaves GROUND here so the HUD's "Grounded!" hint cannot stick to a
## lake.
func _splash_bounce() -> void:
	splashes += 1
	splashed.emit(global_position)
	Sfx.play_at("splash", global_position)
	var ring: SplashRing = splash_ring_scene.instantiate()
	add_child(ring)
	ring.top_level = true
	## The ripple sits ON the water (the world's own surface read), never
	## riding the bouncing bird.
	ring.global_position = Vector3(global_position.x,
			water_world.water_surface_y(global_position), global_position.z)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	var out := Vector3.ZERO
	if speed > 0.05:
		var shore := water_world.nearest_shore(global_position) - global_position
		shore.y = 0.0
		var skim := flat / speed
		if shore.length_squared() > 0.0001:
			var home := shore.normalized()
			out = (skim.lerp(home, 0.75).normalized() * speed
					* water_bounce_damp).limit_length(max_speed)
			## The splash spins the bird to face its bounce. The flight
			## model's velocity-aligner chases the nose every airborne frame,
			## so a nose still pointing across the water bends every shoreward
			## deflection straight back into the crossing (measured in the
			## round-1 probe: a held-forward waddle pogo-sticks the whole
			## ribbon nose-first); facing the shore, the aligner washes the
			## bird back onto its entry bank instead.
			rotation.y = atan2(-home.x, -home.z)
		else:
			out = skim * speed * water_bounce_damp
	velocity = Vector3(out.x, water_bounce_up, out.z)
	_touchdown_velocity = Vector3.ZERO
	if state == State.GROUND:
		_set_state(State.AIR) ## The bounce, not a landing.


## (T-337) A blow from a swan at `from`: knocks the pigeon up and away, sheds
## feathers and shakes the camera. False, and nothing happens, for a grounded
## pigeon or one still reeling. The hunger it costs is `Hunger.lose_to_strike`.
func take_strike(from: Vector3) -> bool:
	if is_grounded or is_reeling:
		return false
	var away := global_position - from
	away.y = 0.0
	if away.length_squared() < 0.0001:
		away = global_transform.basis.z
		away.y = 0.0
	velocity = (velocity * strike_speed_kept + away.normalized() * strike_push
			+ Vector3.UP * strike_lift).limit_length(max_speed)
	_strike_grace_left = strike_grace
	_poof_feathers()
	chase_camera.add_shake(strike_shake)
	struck.emit(global_position)
	return true


## (T-262) The updraft poll — the twin of the water poll's per-tick shape:
## one read of the wired world per airborne tick. The strength the bird
## stands in becomes this tick's vertical wind (the air-relative model in
## `_apply_flight_forces`), `updraft_lift` records it for the evidence
## reads, `updraft_ticks` counts the lifted ticks. Unwired — every flat rig world, columns off — reads zero
## and touches nothing.
func _poll_updraft() -> void:
	if updraft_world == null or updraft_world.updrafts == null:
		updraft_lift = 0.0
		_updraft_w = 0.0
		updraft_rider.reset()
		return
	var lift := updraft_world.updrafts.lift_at(global_position)
	updraft_lift = lift
	_updraft_w = updraft_climb_speed * lift
	if lift > 0.0:
		updraft_ticks += 1
	if updraft_assist:
		updraft_rider.update(self, updraft_world.updrafts,
				Input.get_axis("turn_right", "turn_left"), Game.pitch_axis(), get_physics_process_delta_time())
	else:
		updraft_rider.reset()


## The airborne half of the state machine: the full flight model, or the skid
## after a hard touchdown (flight forces + friction, no steering, body levels).
func _air_physics(delta: float) -> void:
	_poll_updraft() ## (T-262) the column read — once per airborne tick.
	var was_on_floor := is_on_floor()
	if not was_on_floor:
		_steer(delta)
		if velocity.y < 0.0:
			_touchdown_velocity = velocity ## Descending toward something — remember how hard (T-013).
	else:
		_level_attitude(delta)
	_flap()
	_try_poop()
	_apply_flight_forces(delta, was_on_floor)
	var pre_vy := velocity.y
	var pre_speed := velocity.length()
	## (T-254 r2) The flight move is SUBSTEPPED (see _move_substepped): the
	## round-2 tree-deflected dive crossed the ground plate at one-tick
	## motions the engine's motion test missed and slid 24-56 m beneath the
	## lawn; no single motion call may exceed COLLISION_SUBSTEP_MOTION.
	_move_substepped(delta)
	if not is_on_floor() or _air_grace > 0:
		return
	if not was_on_floor:
		## (T-021) First floor-contact frame: judge the touch itself on the
		## pre-move velocity — the same touch velocity `_touchdown_velocity`
		## recorded. Judging it once here is what makes a shallow glide settle
		## on the contact frame instead of ghost-sliding through it in AIR.
		_try_settle(pre_vy, pre_speed)
	elif velocity.length() < skid_settle_speed:
		## (T-021) A later AIR frame on the floor is the T-003 skid: its touch
		## was already judged and rejected, so it may only settle near rest.
		_try_settle(velocity.y, velocity.length())


## (T-254 r2/r3) The flight move, split so no single motion call exceeds
## COLLISION_SUBSTEP_MOTION and the tick moves EXACTLY the distance
## its velocity states: each sub-call takes the EVEN SHARE `full / sub`, and
## only a slide/contact adopts the slid value into `full` for the remaining
## sub-calls (scaled back up from its share, so the speed kept never depends
## on the sub-call count). Contact-free sub-calls leave `full` untouched.
## The first cuts of this loop got the share wrong twice:
## the round-2 cut divided the carried value again (the dive moved only 2/3
## per tick and bent three flight rows), and the round-3 cut shrank the
## divisor without shrinking `full` — the last sub-call then took the whole
## remaining motion, moving the bird 1.5x its stated travel above 15 m/s
## (live: the steady-dive lens-to-bird 1.941 m vs the round-2 1.732 m).
## The gate is a downward RAY along the tick's motion, self-excluded: high
## flight pays the ray and nothing more (the density budget keeps its
## headroom), while ground approaches substep — including the SHALLOW
## crown-slide-off crossings a descent-speed gate would skip (the pigeon's
## cruise always sinks a little; a vy gate cannot exclude it).
func _move_substepped(delta: float) -> void:
	var motion := velocity.length() * delta
	if motion <= COLLISION_SUBSTEP_MOTION:
		move_and_slide()
		return
	var space := get_world_3d().direct_space_state
	if _substep_ray == null:
		_substep_ray = PhysicsRayQueryParameters3D.new()
		_substep_ray.exclude = [get_rid()]
	_substep_ray.from = global_position
	_substep_ray.to = global_position + velocity * delta + Vector3(0.0, -0.5, 0.0)
	_substep_ray.collision_mask = collision_mask
	if space.intersect_ray(_substep_ray).is_empty():
		move_and_slide()
		return
	var sub := ceili(motion / COLLISION_SUBSTEP_MOTION)
	var full := velocity
	var kept := IMPACT_SPEED_KEPT if full.length() > IMPACT_SCRUB_SPEED else 1.0
	for i in sub:
		velocity = full / float(sub)
		move_and_slide()
		if get_slide_collision_count() > 0:
			full = velocity * float(sub) * kept
			kept = 1.0
	velocity = full


## Floor contact while airborne: the touch frame judges the pre-move velocity —
## a shallow, slow enough touch settles into the waddle; anything harder keeps
## skidding (flight forces + friction) and only settles again once the skid has
## bled under `skid_settle_speed`.
func _try_settle(impact_vy: float, impact_speed: float) -> void:
	## (T-234) WATER IS NOT GROUND — the touch frame judges water first, on
	## the geometry (the area overlap state flushes a tick behind the move,
	## and the touch frame must never read "Grounded!"): the landing is
	## cancelled and the splash-and-bounce fires instead of a settle, dust
	## included.
	if water_world != null and water_world.is_water_surface(global_position):
		_splash_bounce()
		return
	if impact_vy > 1.0: ## Moving up — a takeoff touch, not a landing.
		return
	if impact_speed > max_land_speed:
		return
	if impact_speed > 0.5 \
			and rad_to_deg(asin(clampf(-impact_vy / impact_speed, -1.0, 1.0))) > max_land_angle_deg:
		return
	_land_effects(impact_vy, impact_speed) ## Dust + shake, scaled by the touchdown (T-013).
	_set_state(State.GROUND)


## Landing juice (T-013): a puff of dust at the feet when the drop was real,
## and a small camera shake scaled by how hard the pigeon arrived — a tick,
## not a jolt. The impact is the recorded first-contact velocity: a straight
## drop settles a frame later with its speed already eaten by the slide, and
## the juice must still read the hit that actually happened.
func _land_effects(impact_vy: float, impact_speed: float) -> void:
	var impact := _touchdown_velocity if _touchdown_velocity != Vector3.ZERO \
			else Vector3(0.0, impact_vy, 0.0).limit_length(impact_speed)
	_touchdown_velocity = Vector3.ZERO
	if -impact.y >= dust_impact_min:
		var puff: OneShotBurst = dust_scene.instantiate()
		add_child(puff)
		## (T-254) The old −0.15 aimed from a hover-seated origin (0.3 m up) at
		## the lawn between it and the feet; the seated collider puts the origin
		## ON the surface, so the puff keeps its scaled 0.15 × 0.44 height ABOVE
		## it — world-down −0.066 would bury the burst under the lawn.
		puff.global_position = global_position + Vector3(0.0, 0.07, 0.0)
	chase_camera.add_shake(land_shake * clampf(impact.length() / max_land_speed, 0.15, 1.0))


## Flap juice (T-013): feathers poof off a fully-rested "hard" flap, throttled
## by `feather_min_interval` so paced flapping never featherscreens.
func _poof_feathers() -> void:
	_time_since_poof = 0.0
	var poof: OneShotBurst = feather_scene.instantiate()
	add_child(poof)
	poof.global_transform = Transform3D(OneShotBurst.basis_from_dir(global_transform.basis.y),
			global_position + global_transform.basis.y * 0.09) ## (T-254: ×0.44 with the bird.)


## (T-123) The grounded voice — cadence knobs for the idle and waddle coos.
@export var coo_idle_interval: float = 9.0 ## Seconds between grounded idle coos.
@export var coo_waddle_interval: float = 6.0 ## Seconds between coos while waddling.
var _coo_clock: float = 0.0


## Grounded locomotion: W/S shuffles along the body axis, A/D turns in place.
func _waddle(delta: float) -> void:
	stalled = false
	forward_speed = 0.0
	updraft_lift = 0.0 ## (T-262) lift is airborne-only — a grounded bird feels no column, and the evidence reads must not see a stale strength.
	_updraft_w = 0.0
	updraft_rider.reset()
	## (T-254 r2) The floor-contact push shrank 2.0 -> 0.25: the recovery
	## equilibrium under this push IS the ground sink (measured 3.7 cm at
	## -2.0 on both the legacy and the seated collider — the round-2 finding
	## put the feet 2.7 cm under the lawn and 7.7 cm under street ribbon),
	## and the sink scales with the push. -0.25 holds floor contact on the
	## flat world and settles the sink to ~5 mm.
	velocity.y = -0.25 ## Keep floor contact while waddling.
	var walk_input := Input.get_axis("pitch_down", "pitch_up")
	var turn_input := Input.get_axis("turn_right", "turn_left")
	rotate_y(turn_input * waddle_turn_rate * delta)
	## (T-123) A soft coo now and then — chattier while walking. The raw axis
	## reads the waddle, not pitch (inversion is a flight notion).
	_coo_clock += delta
	var waddling := absf(walk_input) > 0.01
	if _coo_clock >= (coo_waddle_interval if waddling else coo_idle_interval):
		_coo_clock = 0.0
		Sfx.play("coo_waddle" if waddling else "coo_idle")
	var fwd := -transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var target_vel := fwd * walk_input * walk_speed
	# Slowing down is not the same as speeding up: a landing slide must stop
	# briskly or the pigeon ice-skates off whatever it landed on.
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var rate := walk_decel if hspeed > target_vel.length() + 0.1 else walk_accel
	velocity.x = move_toward(velocity.x, target_vel.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, rate * delta)
	_level_attitude(delta)


## On the floor the body rights itself: the WHOLE basis slerps to upright at
## the measured heading, so the waddle stands exactly level instead of
## face-planting — and, since T-106, instead of standing skewed: the old
## bookkept easing went blind once its tracked variable read 0, so whatever
## true cant flight had leaked survived the landing. The weight reproduces the
## old easing scale (ground_level_rate 6.0 ≈ 0.1 per 60 Hz frame, the old step
## clamp) so the waddle keeps its smooth right-up rather than a snap, but the
## terminal state is now exactly upright — measured roll and pitch 0, yaw
## whatever the waddle turn left. Basis.slerp needs orthonormal inputs: a long
## flight's rotations add up to enough float drift that it refuses the basis and
## starts from identity, which turns the landed bird to face north. So the
## basis is orthonormalized before the slerp as well as after it.
func _level_attitude(delta: float) -> void:
	var fwd := -transform.basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length_squared() > 0.000001:  # a vertical nose cannot stand on a floor; guard the skid anyway
		var yaw := atan2(-flat.x, -flat.z)  # Basis(UP, yaw).z == (sin yaw, 0, cos yaw) == -fwd_flat
		var level := Basis(Vector3.UP, yaw)
		transform.basis = transform.basis.orthonormalized().slerp(level, clampf(ground_level_rate * delta, 0.0, 1.0)).orthonormalized()


## The presentation (T-011) mirrors this state machine every physics frame:
## glide/dive in the air, waddle/stand on the ground — the picture is derived
## from the physics state, so pose and model cannot desync. Flap beats ride on
## the `flapped` signal (wired in _ready); the eat peck arrives via `peck()`.
func _update_pose(delta: float) -> void:
	var walking := state == State.GROUND and Vector2(velocity.x, velocity.z).length() > 0.3
	var diving := state == State.AIR and not stalled \
			and forward_speed > dive_pose_min_speed \
			and (-transform.basis.z).y < dive_pose_nose
	pigeon.drive(state == State.GROUND, walking, diving, delta)


## The eat peck (T-011): Main wires the bread service's crumb_eaten relay here,
## so every swallowed crumb plays the comedic head-slam. The defaulted argument
## lets the crumb's restore-amount signal connect directly.
func peck(_amount: float = 0.0) -> void:
	pigeon.trigger_peck()
	Sfx.play("peck") ## The beak tap is audible too (T-012).


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	grounding_changed.emit(new_state == State.GROUND)


func _flap() -> void:
	if not Input.is_action_just_pressed("flap") or _flap_timer > 0.0:
		return
	var rested := clampf(_time_since_flap / flap_interval, flap_min_fraction, 1.0)
	var power := 1.0
	var flap_dir: Vector3
	if state == State.GROUND:
		# A startled takeoff fires up-and-forward from level attitude — the body
		# may still be nose-down right after a touchdown, and flapping along it
		# would lunge along the pavement instead of launching. Full power: the
		# sustained fade below is airborne-branch-only by construction.
		var fwd := -transform.basis.z
		fwd.y = 0.0
		flap_dir = (Vector3.UP + fwd.normalized()).normalized()
	else:
		# In the air the flap is mostly lift (T-015): its forward shove fades
		# out across `flap_push_taper` — the full 45° shove at low speed (so
		# stall recovery keeps its old bite), pure body-up lift at cruise. A
		# flap buys climb and pacing, never the top end; only diving adds real
		# speed. The maxf guard makes taper ≤ 0 degrade to the old fixed flap.
		# Since T-043 the impulse itself also fades with the same blend — at
		# cruise a flap is half strength, so sustained flapping converges below
		# the dive cap instead of at it (`flap_sustained_fade`; the ground
		# branch never computes `blend`, so takeoffs and blend == 0 recoveries
		# keep the exact old bite).
		var blend := clampf(
				(forward_speed - (glide_speed - flap_push_taper)) / maxf(flap_push_taper, 0.5),
				0.0, 1.0)
		power = 1.0 - flap_sustained_fade * blend
		flap_dir = (transform.basis.y - transform.basis.z).normalized().slerp(
				transform.basis.y, blend).normalized()
	var pre_vy := velocity.y ## The climb the pigeon was already working with.
	velocity += flap_dir * flap_impulse * rested * power
	_flap_timer = flap_cooldown
	_time_since_flap = 0.0
	if state == State.GROUND:
		_set_state(State.AIR) ## Takeoff.
	flapped.emit()
	Sfx.play("flap") ## Every impulse whooshes (T-012).
	if pre_vy >= effort_climb_speed:
		Sfx.play("effort") ## Paced flaps up a real climb earn the strained wing-beat too.
	if rested >= feather_flap_fraction and _time_since_poof >= feather_min_interval:
		_poof_feathers() ## Fully-rested flaps shed a feather or two (T-013).


## The poop action (T-006): air-only. The dropping inherits the pigeon's full
## velocity — the pilot leads moving targets with it — and gravity does the
## rest. Grounded pigeons don't drop; mashing is throttled by the cooldown.
func _try_poop() -> void:
	if not Input.is_action_just_pressed("poop") or _poop_timer > 0.0:
		return
	var poop: Poop = poop_scene.instantiate()
	poop.water_world = water_world ## (T-234) the drop reads water itself — no splat stands on a lake.
	add_child(poop)
	poop.top_level = true
	poop.global_position = global_position - global_transform.basis.y * poop_drop_offset
	poop.linear_velocity = velocity
	_poop_timer = poop_cooldown
	pooped.emit(poop)


## Bank measured off the body basis (the yaw-pitch-roll roll): atan2(right.y, up.y).
## 0 for an upright bird, signed left-positive exactly like the input term —
## turn_left drives target_roll positive and lifts the right wing, the same sign
## `banked_left_turn` already asserts (basis.x.y > 0, tests/sim_test.gd).
## (T-106) No roll bookkeeping exists: every controller closes its loop on
## this read, the same fix class pitch already had (`asin((-basis.z).y)`).
## Godot's atan2(0, 0) is 0, not NaN, so the measurement's pole — the nose at
## vertical, both y-components → 0 — degrades to 0 rather than blowing up;
## T-083's falloff asymptotes input flight just under 85°, so the pole is
## transient in real flight.
func _measured_roll() -> float:
	return atan2(transform.basis.x.y, transform.basis.y.y)


func _steer(delta: float) -> void:
	var authority := clampf(forward_speed / glide_speed, min_control_authority, 1.0)
	var turn_input := Input.get_axis("turn_right", "turn_left")
	var max_bank := deg_to_rad(max_bank_deg)
	# (T-023) The edge nudge adds its own home-bank share into the same target
	# the input term commands, so the whole nudge rides the existing bank->yaw
	# path (the yaw below follows whatever the body is banked at). It can never
	# command more than `home_nudge_rate` of the envelope — well under a full
	# player input — and the clamp keeps the SUM inside the modeled ±max_bank.
	# (T-106) The chase below runs on the MEASURED bank: hands-off (target 0)
	# it now actively drives whatever cant other rotation paths leaked back
	# inside the ±max_bank envelope at the normal bank_rate — the cant becomes
	# a transient instead of a state, and roll feels the same both ways.
	var roll := _measured_roll()
	var riding := updraft_rider.active ## (T-318) The autopilot's commands stand in for the player's.
	var target_roll := updraft_rider.bank if riding \
			else clampf(turn_input * max_bank + _home_nudge_bank(), -max_bank, max_bank)
	var new_roll := move_toward(roll, target_roll, bank_rate * authority * delta)
	rotate_object_local(Vector3.BACK, new_roll - roll)
	if absf(new_roll) > 0.01:
		# Yaw follows the bank: pigeon-like, not tank-like.
		rotate_y((new_roll / max_bank) * full_bank_yaw_rate * authority * delta)
	var pitch_input := updraft_rider.pitch_command if riding \
			else Game.pitch_axis() ## (T-122) Invert-pitch flows through the one helper.
	# (T-083, adopting T-062) Bound the attitude at the input: the pitch term
	# fades to zero across the band from `pitch_auth_full_deg` to
	# `pitch_auth_zero_deg` of |body pitch| — the same nose-sine read the sim's
	# `_pitch_until` uses — so held or tapped W asymptotes the nose just under
	# the zero line instead of stacking degrees past vertical. Symmetric by
	# design (the tested variant): steep dive entries past -50° lose authority
	# progressively too. Roll is already bounded by `max_bank_deg` above; the
	# falloff scales the input term only — the stall nose drop in
	# `_apply_flight_forces` and the no-input attitude freeze are untouched.
	var pitch := asin(clampf((-transform.basis.z).y, -1.0, 1.0))
	var fade := clampf(
			(deg_to_rad(pitch_auth_zero_deg) - absf(pitch))
					/ deg_to_rad(pitch_auth_zero_deg - pitch_auth_full_deg),
			0.0, 1.0)
	rotate_object_local(Vector3.RIGHT, pitch_input * pitch_speed * authority * fade * delta)
	# (T-082) Hands-off trim: with the pitch input released, ease the nose toward
	# the velocity direction, so a released glide settles onto its flow instead of
	# preserving whatever deck angle the last input left. The guards keep every
	# existing owner in charge: the stall path owns the nose (its own drop rate
	# below), a held input keeps full manual authority — the trim never fights
	# the pilot — and a degenerate flow vector (at or under stall speed) never
	# steers. Scaled by the same `authority` as the input terms so slow flight
	# trims gently. No auto-centering to the horizon: the trim targets the flow,
	# so a hands-off dive stays a dive.
	# (T-106) The rotation is DECOMPOSED, no longer one free shortest-arc
	# quaternion: a world-up heading turn (a pre-multiplication — it leaves
	# every basis column's y-component, hence pitch AND measured roll, exactly
	# unchanged) plus a body-right pitch step (leaves the right column
	# untouched). The old shortest arc rolls the bird once the nose passes
	# vertical — its axis tilts toward the body's forward axis exactly where
	# the loop repro flies — and nothing bookkept the leak. The decomposition
	# is not perfectly commutative at large pitch (the body-right step shifts
	# measured roll a little when up is far from vertical), but that residual
	# is MEASURED — the bank controller above closes on it the very next frame.
	if not stalled and not riding and absf(pitch_input) < 0.01:
		# (T-262) The trim's speed guard and flow read the AIR-relative
		# velocity: inside a column the nose chases the bird's motion through
		# the rising air, so "a hands-off dive stays a dive" holds there too —
		# the handling the owner already knows is unchanged; only the air
		# moves. Still air: `trim_air` is `velocity` — byte-today.
		var trim_air := velocity - Vector3.UP * _updraft_w
		if trim_air.length() > stall_speed:
			var nose := -transform.basis.z
			var flow := trim_air.normalized()
			var d := nose.dot(flow)
			if absf(d) < 0.999:  # near-parallel needs no rotation; ANTIparallel is the degenerate 180° slerp — refuse to steer it
				var target := nose.slerp(flow, clampf(trim_rate * authority * delta, 0.0, 1.0)).normalized()
				var flat_nose := nose; flat_nose.y = 0.0
				var flat_target := target; flat_target.y = 0.0
				if flat_nose.length_squared() > 0.000001 and flat_target.length_squared() > 0.000001:
					var heading := flat_nose.normalized().signed_angle_to(flat_target.normalized(), Vector3.UP)
					transform.basis = Basis(Vector3.UP, heading) * transform.basis
				var pitch_step := asin(clampf(target.y, -1.0, 1.0)) - asin(clampf(nose.y, -1.0, 1.0))
				rotate_object_local(Vector3.RIGHT, pitch_step)


## (T-244) The shared edge test — true when the flat horizontal position sits
## outside the engage rectangle (past ANY of the four edges; world-axis-aligned
## about `home_center`, half extents `home_rect_half`). The nudge bank and
## Main's HUD hint BOTH read this one method, so the course bend and the
## turn-back cue can never disagree about where the edge is. Disabled (either
## half ≤ 0 — never wired) and inside-the-rectangle both answer false.
func past_home_edge() -> bool:
	if home_rect_half.x <= 0.0 or home_rect_half.y <= 0.0:
		return false
	var d := Vector2(global_position.x - home_center.x,
			global_position.z - home_center.z)
	return absf(d.x) > home_rect_half.x or absf(d.y) > home_rect_half.y


## (T-023, the T-244 rectangle re-pin) The edge nudge's target-bank
## contribution (radians, signed left-positive like the input term): while
## airborne past the engage rectangle — `past_home_edge()`, the shared edge
## test — steer a share of the bank envelope back toward home, growing from 0
## at the nearest rectangle edge to `home_nudge_rate` of max_bank at
## `home_nudge_ramp` metres past it (the ramp measures the Chebyshev overshoot
## past the rectangle, per axis, where the old circle ramp measured radial
## distance). The bearing-to-home is the flat signed angle clamped at ±90°, so
## a dead-away heading (the sine's zero) commands the full share instead of
## stalling — atan2's +π picks the left side deterministically — and the turn
## decays to nothing on its own as the nose comes onto home. An unwired
## rectangle (either half ≤ 0) returns 0.0: the nudge is disabled entirely by
## construction. A full opposite player input always overpowers the share, and
## `reset_flight` touches none of these exports, so the nudge survives a T-042
## guard reset (whose respawn corridor sits well back inside the rectangle)
## unchanged.
func _home_nudge_bank() -> float:
	if home_rect_half.x <= 0.0 or home_rect_half.y <= 0.0:
		return 0.0
	var flat_fwd := -transform.basis.z
	flat_fwd.y = 0.0
	var to_home := home_center - global_position
	to_home.y = 0.0
	var flat_dist := to_home.length()
	if not past_home_edge() or flat_fwd.length_squared() < 0.0001:
		return 0.0
	var d := Vector2(global_position.x - home_center.x,
			global_position.z - home_center.z)
	var edge_overshoot := maxf(absf(d.x) - home_rect_half.x,
			absf(d.y) - home_rect_half.y)
	var blend := clampf(edge_overshoot / home_nudge_ramp, 0.0, 1.0)
	var bearing := flat_fwd.normalized().signed_angle_to(to_home / flat_dist, Vector3.UP)
	var steer := clampf(bearing / (PI * 0.5), -1.0, 1.0)
	return steer * blend * home_nudge_rate * deg_to_rad(max_bank_deg)


func _apply_flight_forces(delta: float, grounded: bool) -> void:
	# (T-262) The airborne model runs AIR-RELATIVE inside an updraft column:
	# `air` is the velocity the wing feels. Inside a live column the air
	# itself rises at `updraft_climb_speed × strength`, so the bird is flown
	# exactly as it is in still air — through air that is going up — and the
	# wind is added back at the end. At strength 0 `air` IS `velocity` and
	# this whole function is byte-today.
	var air := velocity - Vector3.UP * _updraft_w
	forward_speed = air.dot(-transform.basis.z)
	stalled = forward_speed < stall_speed and not grounded
	var lift := clampf(forward_speed / glide_speed, 0.0, 1.0)
	var softening := 1.0 - (1.0 - min_gravity_fraction) * lift
	if stalled:
		air += Vector3.DOWN * (gravity * (stall_gravity_scale - 1.0)) * delta
		rotate_object_local(Vector3.RIGHT, -stall_nose_drop_rate * delta)
	var speed := air.length()
	if speed > 0.05:
		var vdir := air / speed
		var along := -vdir.y ## >0 descending, <0 climbing.
		# Gravity along the flight path is never softened: dives accelerate and
		# climbs pay, whatever the speed. Only the path-bending (sinking) part
		# yields to lift — that is the "lift softens gravity" feel. (T-262) A
		# bird rising WITH its air is level in the air frame, so the "climbs
		# pay" term it pays here is zero and it keeps its speed.
		var g_along := vdir * (gravity * along)
		var g_perp := Vector3.DOWN * gravity - g_along
		air += (g_along + g_perp * softening) * delta
	air *= 1.0 - drag * delta
	# Flare (T-022): holding pitch-up while descending in the shallow band bleeds
	# HORIZONTAL speed, scaled by the input — the brake-sink that makes slow
	# landings settable instead of trading the whole glide into a balloon. The
	# band keeps both neighbors honest: climbs and level flight sit above it
	# (no mid-flight airbrake — the flare only ever fires while descending),
	# dives sit below `flare_max_sink` (the speed tool keeps its speed), and the
	# grounded skid keeps its own friction.
	var pitch_input := Game.pitch_axis() ## (T-122) The flare gate reads the inverted axis too.
	if not grounded and pitch_input > 0.0 and not updraft_rider.active \
			and air.y < 0.0 and air.y > -flare_max_sink: ## (T-262) air-relative descent.
		var bleed := 1.0 - flare_drag * pitch_input * delta
		air.x *= bleed
		air.z *= bleed
	# Velocity direction chases the nose (magnitude preserved — a lerp here would
	# bleed speed during maneuvers): pitching down converts height into speed,
	# pulling up converts it back. This is the arcade energy exchange.
	# (T-081) The chase is graded by lift deficiency: at or above glide_speed the
	# wing carries the flow and keeps the full rate; below it the rate fades to
	# `mush_align_fraction`, so the above-stall-speed mush (lift only ~0.39 at
	# fwd ~6.6, `stalled` still false) can no longer bend its own sink back
	# along the nose every frame — gravity accumulates into a real fall. Keyed
	# on lift, not stall depth: the mush equilibrium sits ABOVE `stall_speed`,
	# where a depth key is exactly 0 by construction. The stall machinery
	# (stall gravity, nose drop, the flap's recovery bite) is untouched; this
	# only stops the wing from steering a fall it is not carrying.
	# (T-262) The aligner runs on the AIR-relative velocity: run on the ground
	# velocity it would drag any added vertical speed back toward a level nose
	# every tick, so a level-nosed bird would accelerate downhill instead of
	# rising. In the air frame the nose is the bird's attitude in the rising
	# air and the wind passes through untouched.
	speed = air.length()
	if speed > 0.05:
		var deficiency := 1.0 - clampf(forward_speed / glide_speed, 0.0, 1.0)
		var align_rate := velocity_align_rate * lerpf(1.0, mush_align_fraction, deficiency)
		var dir := (air / speed).slerp(-transform.basis.z, clampf(align_rate * delta, 0.0, 1.0)).normalized()
		air = dir * speed
	velocity = (air + Vector3.UP * _updraft_w).limit_length(max_speed)
	if grounded:
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, ground_friction * delta)
