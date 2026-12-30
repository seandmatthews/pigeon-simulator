class_name Tourist
extends CharacterBody3D
## One low-poly tourist (T-007): a layer-3 `npc` pedestrian that strolls a
## sidewalk loop (from `City.sidewalk_loop`) in loose groups. The reactions are
## the charm — a poop splat arriving through the duck-typed `on_splatted`
## convention (T-006) triggers a panic: sprint away from where the dropping
## came from, arms up, shirt flushing red, fist shake at the end; a close
## high-speed flyby of the pigeon through the buzz zone earns a flinch duck
## without full panic. Every splat emits `splatted` — the score event the
## spawner relays (T-009 scoring listens later). All tunables are @export.
## Since T-113 the tourist wears one of three citizen classes: CIVILIAN is
## exactly the original single-shirt look, VISITOR stacks the black-and-gold
## invader pairing (plus the raised foam finger on a share), SUPERFAN wears
## the head-to-toe cardinal-and-gold stack with cap and permanent mitt. The
## panic flush stays a torso-material write; arms keep their class colors.
## Since T-138 the visual is the ONE shared rigged people scene (`Visual`, a
## PeopleRig): the stroll is the live `Rig|Walk` clip rate-matched to the
## move speed, panic sprints on `Rig|Sprint`, standing idles on `Rig|Idle`,
## and the arms are the rig's rigid bone-mounted meshes that the script raise
## over the clip base — the T-011 comedy layer (bob, lean, fist shake, duck
## squash, flush) rides on top exactly as before.

## Fired on every splat this tourist takes — the spawner relays it into the
## Game autoload's score table (T-009).
signal splatted(tourist: Tourist)

## WALK strolls the loop · PANIC sprints away from a splat · FLINCH ducks a
## buzz while strolling on.
enum Mood { WALK, PANIC, FLINCH }

const SHIRT_PALETTE: Array[Color] = [
	Color(0.86, 0.30, 0.28), Color(0.95, 0.68, 0.20), Color(0.30, 0.55, 0.83),
	Color(0.42, 0.72, 0.40), Color(0.85, 0.45, 0.70), Color(0.92, 0.90, 0.86),
	Color(0.55, 0.35, 0.65), Color(0.20, 0.68, 0.66),
]
const SKIN := Color(0.87, 0.68, 0.55)
const PANIC_TINT := Color(0.92, 0.22, 0.18)

@export_group("Walk")
@export var walk_speed: float = 1.3 ## Stroll speed along the loop (m/s), before the per-tourist pace factor.
@export var walk_turn_rate: float = 7.0 ## 1/s yaw easing toward the current leg.
@export var waypoint_reach: float = 0.7 ## Distance (m) at which the next waypoint is adopted.
@export var bob_rate: float = 9.0 ## Walk bob cycles per second.
@export var bob_height: float = 0.045 ## Walk bob amplitude (m).

@export_group("Panic")
@export var panic_speed: float = 4.2 ## Sprint speed straight away from the splat (m/s).
@export var panic_seconds: float = 2.6 ## How long the panic sprint lasts before the stroll resumes.
@export var panic_bob_scale: float = 2.2 ## Bob-rate multiplier while panicking (frantic steps).
@export var arm_raise_rate: float = 8.0 ## 1/s the arms sweep up when panic starts.
@export var panic_shout_at: float = 0.8 ## Panic seconds left at which the indignant shout plays — together with the fist shake (T-012).

@export_group("Buzz")
@export var buzz_speed: float = 12.0 ## Player speed (m/s) that turns a near miss into a flinch.
@export var buzz_cooldown: float = 2.0 ## Seconds between flinches — one buzz, one duck.
@export var flinch_seconds: float = 0.5 ## Length of the flinch duck.
@export var flinch_squash: float = 0.72 ## Visual Y scale at the bottom of the duck.

@export_group("Crossing") ## (T-181) The zone-walk crossing gate — the curb
## hold before a marked crossing leg, the elder's T-137 law on the tourist.
@export var curb_car_radius: float = 15.0 ## CURB_WAIT radius (m): no car inside it may be closing before a crossing.

## Sidewalk loop (global coords) this tourist patrols — assigned by the
## spawner. Empty means stand still (the sim harness freezes targets with it).
var path: PackedVector3Array = PackedVector3Array()
## (T-181) Per waypoint: the leg ARRIVING at `path[i]` crosses road asphalt
## (inside a pinned crosswalk band). Empty = no crossing legs (the block-loop
## law). While a crossing leg is pending the tourist holds the curb until no
## car is within `curb_car_radius` and closing, then commits to the far curb
## (a mid-leg hold would stand it in the lane).
var path_cross: Array[bool] = []
## (T-181) Open zone paths bounce (the walk reverses at the ends) instead of
## wrapping — the Ames zone sidewalks are there-and-back strolls, not rings.
var path_bounce: bool = false
## (T-181) The pedestrian zone that owns this walker ("" on the block-loop
## law) — tests and the pilot read the zone crowd through it.
var zone_id: String = ""
var waypoint_index: int = 0
var mood: Mood = Mood.WALK
## Global center of the block whose loop this tourist walks — tests and the
## recycle scan group "loose groups" by it.
var block_center: Vector3 = Vector3.ZERO
## Spawner-injected player reference for distance LOD (null in bare rigs).
var player: Player = null
var shirt_color: Color = SHIRT_PALETTE[0] ## The calm TORSO albedo for every class — the spawner assigns it before _ready (the class draw for VISITOR/SUPERFAN, the palette round-robin for CIVILIAN).
var citizen_class: CitizenClass.Kind = CitizenClass.Kind.CIVILIAN ## The worn uniform (T-113) — assigned by the spawner before _ready, never re-rolled on recycle.
var carries_finger: bool = false ## Whether the raised right hand carries the gold foam finger (T-113) — the spawner draws it (`finger_share`; superfans always carry).
var pace: float = 1.0 ## Per-tourist speed factor (0.85–1.2) so groups walk loosely.
## Flinches taken so far — evidence for tests and the autoplay DONE line.
var buzz_count: int = 0
## (T-147) The once-per-target favor book: true after this tourist's FIRST
## splat of the run. Main's `_on_tourist_splatted` gates ONLY the
## `Game.splat_favor` call on it — a repeat splat still yelps, still panics
## and still scores, but books zero favor (including the negatives: a second
## hit on a superfan adds 0, not another −8). Set by `on_splatted` AFTER its
## `splatted.emit` — the order is load-bearing: Godot signals are
## synchronous, so Main's handler runs DURING the emit and reads the flag
## false exactly on the first splat; that read IS the whole gate (pinned by
## the `splat_favor_once_per_target` Gate 1b scenario). The tourist spawner's
## teleport-recycle moves the SAME node, so a spent tourist stays spent
## through `recycle_to` — there is no fleet churn on the pedestrian side.
var splatted_once: bool = false

var _panic_left: float = 0.0
var _panic_dir := Vector3.RIGHT
var _shouted: bool = true ## True except mid-panic — the shout fires once per panic (T-012).
var _flinch_left: float = 0.0
var _buzz_cd: float = 0.0
var _bounce_dir: int = 1 ## (T-181) The bounce walk's direction along `path`.
var _cross_committed: bool = false ## (T-181) Mid-crossing commit (the elder's law).
var _arm_raise: float = 0.0 ## 0 = arms down, 1 = arms up; doubles as the panic tint intensity.
var _arm_r_raise: float = 0.0 ## The right arm's own raise — finger carriers hold the raised baseline (T-113).
var _tint_panic: bool = false ## (T-055) Panic state the shirt material last showed — false matches _ready's initial shirt_color write, so the flush is written only on a change, not every tick.
const SIM_LOD_DIST_DESKTOP := 140.0
const SIM_LOD_DIST_MOBILE := 90.0

var _phase: float = 0.0
var _lod_primed_ticks: int = 0

static var _shared_shirt_mats: Dictionary = {} ## (T-336) Shared StandardMaterial3D by [base_mat, Color].

var _calm_mat: StandardMaterial3D = null
var _panic_mat: StandardMaterial3D = null
var _buzz_player: Player = null

@onready var _visual: PeopleRig = $Visual
@onready var _body_mesh: MeshInstance3D = _visual.body_mesh
@onready var _arm_l: MeshInstance3D = _visual.arm_l_rigid
@onready var _arm_r: MeshInstance3D = _visual.arm_r_rigid
@onready var _mitt: MeshInstance3D = $Mitt
@onready var _cap: MeshInstance3D = $Cap
@onready var _buzz_zone: Area3D = $BuzzZone


func _ready() -> void:
	## (T-138) Both arms are the rig's rigid bone-mounted meshes (the script
	## raise rides the clip base); the skinned ArmL hides — no doubled
	## geometry. Props mount onto the bone slots (mitt on the hand, cap on
	## the head).
	_visual.show_rigid_arms(true)
	_visual.mount_prop(_mitt, PeopleRig.Mount.HAND_R)
	## (T-164) The cap is the fitted dome: the placeholder box's own gold
	## rides onto the generated mesh and the node origin never moves — the
	## T-145 mount law is untouched, only the mesh swaps (the class tell is
	## a rounded cap, not a gold slab). Visibility stays the class law.
	_cap.mesh = PeopleRig.hair_cap_mesh(_visual.head_aabb(),
			PeopleRig.HAIR_CAP_BASE_DROP, _cap.mesh.surface_get_material(0))
	_visual.mount_prop(_cap, PeopleRig.Mount.HEAD)
	# (T-336) Shared shirt material by palette/class color + one shared panic
	# flush material swapped on panic — zero per-tourist material duplication.
	var base_mat := _body_mesh.mesh.surface_get_material(0)
	_calm_mat = _shared_shirt_mat(base_mat, shirt_color)
	_panic_mat = _shared_shirt_mat(base_mat, PANIC_TINT)
	_body_mesh.material_override = _calm_mat
	match citizen_class:
		CitizenClass.Kind.VISITOR:
			_dress_arms(CitizenClass.TEAM_GOLD \
					if shirt_color.is_equal_approx(CitizenClass.VISITOR_BLACK) \
					else CitizenClass.VISITOR_BLACK)
		CitizenClass.Kind.SUPERFAN:
			_dress_arms(CitizenClass.TEAM_GOLD)
			_cap.visible = true ## The gold cap tops the head-to-toe stack (research: steeler-superfan.jpg).
		_:
			_arm_l.material_override = _calm_mat
			_arm_r.material_override = _calm_mat
	if carries_finger:
		_mitt.visible = true
		_arm_r_raise = 1.0 ## The permanent baseline raise — the mitt rides above the head line while strolling (the rig aims the raised arm; T-113).
	_buzz_zone.body_entered.connect(_on_buzz_body_entered)
	_buzz_zone.body_exited.connect(_on_buzz_body_exited)


static func _shared_shirt_mat(base: Material, color: Color) -> StandardMaterial3D:
	var key := [base, color]
	if _shared_shirt_mats.has(key):
		return _shared_shirt_mats[key] as StandardMaterial3D
	var mat := base.duplicate() as StandardMaterial3D
	mat.albedo_color = color
	_shared_shirt_mats[key] = mat
	return mat


## Puts the class's arm color on both arms (T-113): a separate material from
## the torso so the pairing — not any single albedo — is the class read.
func _dress_arms(arm_color: Color) -> void:
	var arm_mat := _shared_shirt_mat(_body_mesh.mesh.surface_get_material(0), arm_color)
	_arm_l.material_override = arm_mat
	_arm_r.material_override = arm_mat


func _physics_process(delta: float) -> void:
	_buzz_cd = maxf(_buzz_cd - delta, 0.0)
	var far := _lod_primed_ticks >= 2 and _is_far()
	if not far and _buzz_cd <= 0.0 and mood != Mood.PANIC:
		_check_buzz()
	match mood:
		Mood.PANIC:
			_panic(delta)
		_:
			_walk(delta, far)
	if mood == Mood.FLINCH:
		_flinch_left -= delta
		if _flinch_left <= 0.0:
			mood = Mood.WALK
	if far:
		_visual.set_anim_active(false)
	else:
		_visual.set_anim_active(true)
		_animate(delta)
		if _lod_primed_ticks < 2:
			_lod_primed_ticks += 1


func _is_far() -> bool:
	if player == null or not is_instance_valid(player) or mood != Mood.WALK:
		return false
	var dx := global_position.x - player.global_position.x
	var dz := global_position.z - player.global_position.z
	var lim := SIM_LOD_DIST_MOBILE if Game.is_mobile() else SIM_LOD_DIST_DESKTOP
	return dx * dx + dz * dz > lim * lim


## Poop hit (T-006 duck-typed convention): panic away from where the dropping
## came from — the horizontal mirror of its impact velocity — and raise the
## score event for whoever listens. A straight drop has no horizontal mirror,
## so any direction is "away". (T-147) Every splat also spends the target:
## `splatted_once` flips AFTER the emit — deliberate, see the field's
## docstring.
func on_splatted(impact_velocity: Vector3) -> void:
	var away := Vector3(-impact_velocity.x, 0.0, -impact_velocity.z)
	if away.length() < 0.5:
		away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	_panic_dir = away.normalized()
	mood = Mood.PANIC
	_panic_left = panic_seconds
	_shouted = false ## The indignant shout waits for the fist shake (T-012).
	splatted.emit(self)
	## (T-147) AFTER the emit, deliberately — Godot signals are synchronous, so
	## Main's favor gate runs during the line above and reads false exactly on
	## the first splat. Setting this before the emit would silently kill
	## first-splat favor (the `splat_favor_once_per_target` scenario pins it).
	splatted_once = true
	Sfx.play_at("yelp", global_position) ## The hit itself earns a yelp (T-012).
	if Game.tourist_hits % 2 == 0: ## (T-123) Every other splat earns the pigeon a smug coo.
		Sfx.play("coo_smug")


## Teleport-recycle onto a new loop (spawner, T-007): the same node, a new
## place — no allocation, and with the spawner's minimum spawn distance no
## pop-in either.
func recycle_to(pos: Vector3, new_path: PackedVector3Array, new_block: Vector3) -> void:
	global_position = pos
	path = new_path
	block_center = new_block
	mood = Mood.WALK
	velocity = Vector3.ZERO
	_panic_left = 0.0
	_flinch_left = 0.0
	_shouted = true
	_retarget_nearest_waypoint()


## (T-281) A roaming tourist taken from where the bird has left and set down
## as somebody new: same uniform, but a person who has not been hit yet.
func arrive_as_newcomer(pos: Vector3, new_path: PackedVector3Array) -> void:
	splatted_once = false
	_bounce_dir = 1
	_cross_committed = false
	recycle_to(pos, new_path, pos)
	if new_path.size() >= 2: ## Already strolling, not turning on the spot.
		var to := new_path[mini(waypoint_index + 1, new_path.size() - 1)] - pos
		if Vector2(to.x, to.z).length() > 0.1:
			rotation.y = atan2(-to.x, -to.z)


## Adopts the nearest path point as the current target — after a recycle or a
## panic sprint that left the tourist somewhere mid-loop.
func _retarget_nearest_waypoint() -> void:
	var best := 0
	var best_d := INF
	for i in path.size():
		var d := global_position.distance_squared_to(path[i])
		if d < best_d:
			best_d = d
			best = i
	waypoint_index = best


func _walk(delta: float, far: bool = false) -> void:
	if path.size() >= 2:
		var crossing := _leg_is_crossing()
		if crossing and not _cross_committed and not _road_clear():
			velocity.x = 0.0 ## Hold the curb — the crossing waits for a gap
			velocity.z = 0.0 ## (the elder's T-137 law; cars never yield).
		else:
			if crossing:
				_cross_committed = true
			var to_target := path[waypoint_index] - global_position
			to_target.y = 0.0
			if to_target.length() < waypoint_reach:
				_advance_waypoint()
			else:
				var dir := to_target / to_target.length()
				velocity.x = dir.x * walk_speed * pace
				velocity.z = dir.z * walk_speed * pace
				_face(dir, delta, walk_turn_rate)
	else:
		velocity.x = 0.0 ## No loop (spawner tests freeze targets this way): stand still.
		velocity.z = 0.0
	if far:
		global_position.x += velocity.x * delta
		global_position.z += velocity.z * delta
		return
	velocity.y = -2.0 ## Stay glued to the slab.
	move_and_slide()


## (T-181) Whether the leg the tourist is ABOUT to walk crosses road
## asphalt: `path_cross` is LEG-indexed (leg i joins waypoints i and i+1),
## so the read is the lower of the two waypoints the walk spans — loops
## arrive at `waypoint_index` from i−1, bounce walks run i±1 by
## `_bounce_dir`. Empty `path_cross` (the block-loop law) never crosses.
func _leg_is_crossing() -> bool:
	if path_cross.is_empty() or path.size() < 2:
		return false
	var leg: int
	if path_bounce:
		leg = mini(waypoint_index, waypoint_index - _bounce_dir)
	else:
		leg = (waypoint_index - 1 + path.size()) % path.size()
	return leg >= 0 and leg < path_cross.size() and path_cross[leg]


## (T-181) The next waypoint along `path`: zone bounce paths reverse at the
## ends; loops wrap as always.
func _advance_waypoint() -> void:
	if path_bounce:
		var next := waypoint_index + _bounce_dir
		if next >= path.size() or next < 0:
			_bounce_dir = -_bounce_dir
			next = waypoint_index + _bounce_dir
		waypoint_index = next
	else:
		waypoint_index = (waypoint_index + 1) % path.size()
	_cross_committed = false


## (T-181) The crossing gate's road read — the elder's `_road_blocked` rule:
## any car within `curb_car_radius` whose velocity carries it toward this
## tourist holds the crossing. Parked cars (velocity ≈ 0) never block.
func _road_clear() -> bool:
	for car: Car in Car._fleet:
		if car == null or not is_instance_valid(car):
			continue
		var flat := Vector2(car.global_position.x - global_position.x,
				car.global_position.z - global_position.z)
		if flat.length() >= curb_car_radius:
			continue
		if Vector2(car.velocity.x, car.velocity.z).dot(-flat) > 0.0:
			return false ## Within the radius and closing.
	return true


func _panic(delta: float) -> void:
	_panic_left -= delta
	velocity.x = _panic_dir.x * panic_speed
	velocity.z = _panic_dir.z * panic_speed
	_face(_panic_dir, delta, walk_turn_rate * 1.5)
	velocity.y = -2.0
	move_and_slide()
	if not _shouted and _panic_left <= panic_shout_at:
		_shouted = true
		Sfx.play_at("panic", global_position) ## Shaking the fist, shouting about it (T-012).
	if _panic_left <= 0.0:
		mood = Mood.WALK
		_retarget_nearest_waypoint()


func _on_buzz_body_entered(body: Node3D) -> void:
	if body is Player:
		_buzz_player = body as Player


func _on_buzz_body_exited(body: Node3D) -> void:
	if body == _buzz_player:
		_buzz_player = null


## The pigeon crossing the buzz zone faster than buzz_speed — a near miss, not
## a landing — earns a flinch duck. Panicking tourists are too busy to flinch.
## (T-336) Signal-tracked player reference instead of 60 Hz overlap polling.
func _check_buzz() -> void:
	if _buzz_player == null or not is_instance_valid(_buzz_player):
		_buzz_player = null
		return
	if _buzz_player.velocity.length() >= buzz_speed:
		buzz_count += 1
		_buzz_cd = buzz_cooldown
		mood = Mood.FLINCH
		_flinch_left = flinch_seconds


func _face(dir: Vector3, delta: float, rate: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-rate * delta))


## Cosmetic layer (T-138): the clip base — `Rig|Walk` / `Rig|Sprint` /
## `Rig|Idle`, rate-matched to the move speed so the feet don't skate — plus
## the script comedy layer riding on top: the walk bob, the panic lean + arms
## up + fist shake, the flinch duck and the panic flush on the shirt.
func _animate(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var panicking := mood == Mood.PANIC
	_visual.play_locomotion(hspeed, panicking)
	if hspeed > 0.2:
		_phase += bob_rate * (panic_bob_scale if panicking else 1.0) * delta
		_visual.position.y = bob_height * sin(_phase)
	else:
		_visual.position.y = move_toward(_visual.position.y, 0.0, bob_height * delta)
	_arm_raise = move_toward(_arm_raise, 1.0 if panicking else 0.0, arm_raise_rate * delta)
	_arm_r_raise = move_toward(_arm_r_raise,
			1.0 if panicking or carries_finger else 0.0, arm_raise_rate * delta)
	var shake := sin(_phase * 3.0) * 0.6 \
			if panicking and _panic_left < 0.8 else 0.0 ## The fist shake.
	_visual.set_arm_pose(PeopleRig.ARM_L, _arm_raise)
	_visual.set_arm_pose(PeopleRig.ARM_R, _arm_r_raise, shake)
	_visual.rotation.x = _arm_raise * 0.3 ## Lean into the sprint.
	var duck := flinch_squash if mood == Mood.FLINCH else 1.0
	_visual.scale.y = lerpf(_visual.scale.y, duck, 1.0 - exp(-18.0 * delta))
	## (T-055, T-336) Swap between the shared calm and panic materials only when
	## the state flips (never mutating a shared material in place).
	if panicking != _tint_panic:
		var target_mat := _panic_mat if panicking else _calm_mat
		_body_mesh.material_override = target_mat
		if citizen_class == CitizenClass.Kind.CIVILIAN:
			_arm_l.material_override = target_mat
			_arm_r.material_override = target_mat
		_tint_panic = panicking
