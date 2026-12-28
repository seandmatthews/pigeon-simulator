class_name Swan
extends Node3D
## One mute swan — Lancelot or Elaine of Lake LaVerne, the town's beloveds
## restored (T-185, TRADITIONS §2), or one of Ada Hayden's (T-338) — and none
## of them shares its lake (T-337). A calm bird swims a closed circuit the world
## hands it (`AmesWorld.SWAN_HOMES`, a 27 m round), bobs on its own wake as
## it paddles, and rustles a slow wing-tuck idle on a per-bird offset clock.
##
## The rig is this script's own primitive build (the §1.2 mute-swan read at
## 1:1 scale: white #F4F2EC body over an S-neck with the black basal knob and
## the orange bill, wings folded flat on two live pivots). It is deliberately
## NOT the T-138 people rig and carries nothing the T-165 gait law touches —
## no imported clips, no AnimationPlayer, no citizen machinery.
##
## (T-298) The build is three meshes, not eleven: the hull, tail, bill, knob,
## neck and head are baked into one vertex-coloured surface (`MeshKit.bake`),
## each folded wing into one more, and all the swans share the three with one
## material. The wing pivots stay live nodes — the gate samples their bases
## over time — and the pose (a pure function of the two clocks) is skipped
## while the camera is far past the birds' visibility range, never on a
## headless run, where the harness reads the rig.
##
## (T-337) A pigeon flying low over the water near a swan gets a warning — the
## swan turns to face it, arches its wings and hisses — and then a chase. The
## swan is slower than a cruising pigeon, never flies above `ceiling` and never
## leaves the water, so height, speed and the bank are all ways out. A blow
## goes to `Player.take_strike`; then the swan flies home and rests.
##
## (T-338) A dropping that hits a swan drives it back to the water, where it
## leaves the pigeon alone for `splat_truce_seconds`.
##
## The swan owns NO physics body and NO area: its strike and a dropping's hit
## are distance checks. Not perchable, not bread-able.

## Fired when a dropping hits the swan.
signal splatted(swan: Swan)

## Where a swan is in its quarrel. WARNING and CHASING are the angry ones.
enum Mood { CALM, WARNING, CHASING, GOING_HOME }

## The water flat's baked top (the baker's y-stack law — the swan floats ON it).
const WATER_TOP := 0.02

## --- presentation (MODELING-SPECS §1.2 palette) -----------------------------

const COLOR_PLUMAGE := Color(0.957, 0.949, 0.925) ## #F4F2EC swan white.
const COLOR_BILL := Color(0.90, 0.55, 0.15) ## Mute-swan orange bill.
const COLOR_KNOB := Color(0.09, 0.09, 0.09) ## The black basal knob + mask.
const ROUGHNESS := 0.9 ## The plumage's. (The bill and knob shaded at 0.8 as
## ## their own materials; a 16 cm bill and a 7 cm knob wear the one material
## now, and the difference is not readable at any distance they are drawn.)

## --- motion (the ambient read; all time-based, zero RNG of any stream) ------

## Paddle pace (m/s) — a mute swan's unhurried cruise.
@export var speed: float = 0.8
## Start position around the circuit, as an arc fraction [0, 1).
@export var phase: float = 0.0
## The idle clock offset (s) — the two birds do not rustle in sync.
@export var tuck_phase: float = 0.0

## The closed loop this bird swims (world-local XZ at the water top; the
## parent is the world root, the pack frame). Set by the world BEFORE the
## node enters the tree.
var circuit: PackedVector3Array = PackedVector3Array()

@export_group("Temper") ## T-337
@export var notice_range: float = 26.0 ## Flat metres at which a low pigeon over the water annoys the swan.
@export var ceiling: float = 7.0 ## Height (m) over the water above which the swan neither notices nor follows.
@export var warning_seconds: float = 0.8 ## The hiss before the chase: the player's time to turn or climb.
@export var chase_speed: float = 11.0 ## Under the pigeon's 13.6 m/s cruise, so a bird that keeps its speed gets away.
@export var chase_accel: float = 20.0 ## m/s² — how hard the swan can turn after a dodging pigeon.
@export var chase_seconds: float = 5.0 ## The swan loses interest after this long.
@export var home_speed: float = 6.0 ## Flight speed back to the circuit.
@export var strike_range: float = 0.9 ## Metres from the swan's breast to the pigeon that land a blow.
@export var rest_seconds: float = 8.0 ## Time after a chase before the swan can be annoyed again.
@export var splat_truce_seconds: float = 60.0 ## T-338: how long a swan hit by a dropping leaves the pigeon alone.
@export var turn_rate: float = 5.0 ## Rad/s the body yaws while angry or going home.

const BREAST := Vector3(0.0, 0.45, 0.0) ## The point that aims and strikes, over the hull's origin.
const BACK_HEIGHT := 0.46 ## Top of the hull: where a splat sits.
const SPLAT_RANGE := 0.9 ## Metres from the breast a falling dropping hits: half the hull plus the ball.
const SPLAT_RANGE_WINGS := 0.5 ## Added to it with the wings spread: a swan on the wing is a wider target.
const TERRITORY_SLACK := 2.0 ## Metres past the swan's own reach a pigeon still counts as over its water.
const LEAD_SECONDS_MAX := 0.8 ## The furthest ahead of the pigeon the swan aims.

## The wings' two poses. The folded shell lies along the hull; opened, it turns
## square to the body, stretches into a wing and slides out past the flank.
const WING_OPEN_SCALE := Vector3(4.0, 0.35, 1.7)
const WING_OPEN_SLIDE := -0.2 ## Shell offset (m, before the stretch): the wing's root stays sunk in the hull, so no gap shows.
const WING_OPEN_SECONDS := 0.35
const WING_ARCH := 0.9 ## Rad the wings are held up in the warning.
const WING_BEAT := 0.75 ## Rad of each wingbeat in flight.
const WING_BEAT_RATE := 3.2 ## Wingbeats per second.

## The pigeon to defend the lake from; the world hands it over. null: a swan
## with nobody to chase stays calm.
var prey: Player = null
## The swan's territory: how far it may go from `reach_centre` (the parent's
## XZ) in evenly spaced directions from +X towards +Z, so every point inside
## is over water. Empty: the swan has no territory and stays calm.
var reach: PackedFloat32Array = PackedFloat32Array()
var reach_centre := Vector2.ZERO

var mood := Mood.CALM
var is_angry: bool:
	get: return mood == Mood.WARNING or mood == Mood.CHASING

var _velocity := Vector3.ZERO
var _mood_time := 0.0 ## Seconds spent in the present mood.
var _rest_left := 0.0
var _truce_left := 0.0 ## Seconds left of a splatted swan's truce; runs in every mood.
var _wings_open := 0.0 ## 0 folded .. 1 spread.

## Wake bob: cycles per second and amplitude (m) — a gentle paddle rock.
const BOB_RATE := 0.9
const BOB_AMP := 0.025
## Hull roll wobble (rad) riding the same wake, out of phase with the bob.
const ROLL_RATE := 0.6
const ROLL_AMP := 0.03

## The wing-tuck idle: once every TUCK_PERIOD seconds the folded wings ease
## tighter against the body (pivot chord squeeze + a small lift) and settle
## back. The wave is a smooth bump over the first TUCK_HOLD fraction.
const TUCK_PERIOD := 9.0
const TUCK_HOLD := 0.55 ## Fraction of the period the rustle occupies.
const TUCK_SQUEEZE := 0.82 ## Wing pivot Z scale at the tuck's deepest.
const TUCK_LIFT := 0.14 ## Wing pivot lift (rad) at the tuck's deepest.

## (T-298) The shared draw horizons: the swans are drawn this far, and pose
## themselves until the camera is twice as far out.
const VIS_RANGE_DESKTOP := 350.0
const VIS_RANGE_MOBILE := 220.0
const POSE_RANGE_MULT := 2.0
const CAMERA_CHECK_TICKS := 30 ## How often a far bird asks where the camera is.

## The live wing pivots (the gate samples their bases across time to prove
## the idle moves the fold) — built in `_build_visual`.
var wing_l: Node3D
var wing_r: Node3D

## Internal clock and arc-table state.
var _clock: float = 0.0
var _arc: float = 0.0
var _total: float = 0.0
var _cum: PackedFloat32Array = PackedFloat32Array()

## (T-298) The camera, read every CAMERA_CHECK_TICKS; null on a headless run
## or a rig without one, where the bird always poses.
var _camera: Camera3D = null
var _ticks_to_camera_check: int = 0
var _pose_range := 0.0

## (T-298) The three baked meshes and the material, built once and shared by
## every swan.
static var _body_mesh: ArrayMesh = null
static var _wing_meshes: Array[ArrayMesh] = []


func _ready() -> void:
	_build_visual()
	_build_arc_table()
	_arc = fposmod(phase, 1.0) * _total
	_pose_range = POSE_RANGE_MULT * _vis_range()
	if circuit.size() >= 2:
		var p := _point_at(_arc)
		position = Vector3(p.x, WATER_TOP, p.z)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _total <= 0.0:
		return
	_mood_time += delta
	_truce_left = maxf(_truce_left - delta, 0.0)
	match mood:
		Mood.WARNING:
			_warn(delta)
			return
		Mood.CHASING:
			_chase(delta)
			return
		Mood.GOING_HOME:
			_go_home(delta)
			return
	_rest_left = maxf(_rest_left - delta, 0.0)
	if _rest_left <= 0.0 and _minds_prey(notice_range):
		_set_mood(Mood.WARNING)
		Sfx.play_at("swan_hiss", global_position)
		return
	## Advance along the circuit at the paddle pace, then place the hull.
	_arc = fposmod(_arc + speed * delta, _total)
	if _far_from_camera():
		return ## The clocks go on; the pose waits for the bird to be in sight.
	_pose()


## The pose at the two clocks' current values.
func _pose() -> void:
	var p := _point_at(_arc)
	var dir := _dir_at(_arc)
	var bob := sin(_clock * TAU * BOB_RATE) * BOB_AMP
	position = Vector3(p.x, WATER_TOP + bob, p.z)
	## The tourist's own heading law (−Z forward), plus the wake roll.
	rotation = Vector3(
		0.0, atan2(-dir.x, -dir.y), sin(_clock * TAU * ROLL_RATE) * ROLL_AMP)
	_drive_wing_tuck()


## --- the quarrel (T-337) ---------------------------------------------------
## Positions here are the parent's (the world root, the circuit's own frame).


## Drops any quarrel at once: back on the circuit, wings folded, not resting.
func calm_down() -> void:
	mood = Mood.CALM
	_mood_time = 0.0
	_rest_left = 0.0
	_truce_left = 0.0
	_velocity = Vector3.ZERO
	_wings_open = 0.0
	if _total > 0.0:
		_pose_wings(0.0)
		_pose()


## (T-338) How near the breast a dropping has to pass to hit, in metres.
func splat_range() -> float:
	return SPLAT_RANGE + SPLAT_RANGE_WINGS * _wings_open


## (T-338) A dropping hit the swan: it honks, breaks off any quarrel and flies
## home, and the truce starts. The same call every splat target answers.
func on_splatted(_impact_velocity: Vector3) -> void:
	_truce_left = splat_truce_seconds
	Sfx.play_at("swan_honk", global_position)
	if is_angry:
		_set_mood(Mood.GOING_HOME)
	splatted.emit(self)


## How far the swan may go from `reach_centre` towards `p`: the smaller of the
## two measured directions either side.
func reach_towards(p: Vector2) -> float:
	var n := reach.size()
	if n == 0:
		return 0.0
	var slot := fposmod((p - reach_centre).angle(), TAU) / TAU * n
	var i := int(slot) % n
	return minf(reach[i], reach[(i + 1) % n])


func _set_mood(new_mood: Mood) -> void:
	mood = new_mood
	_mood_time = 0.0


func _prey_at() -> Vector3:
	return (get_parent() as Node3D).to_local(prey.global_position)


## True while the pigeon is fair game: flying, low, over the swan's water,
## within `within` flat metres, and not still reeling from the last blow. Never
## during a truce.
func _minds_prey(within: float) -> bool:
	if _truce_left > 0.0 or prey == null or not is_instance_valid(prey) or reach.is_empty() \
			or prey.is_grounded or prey.is_reeling:
		return false
	var at := _prey_at()
	if at.y > ceiling:
		return false
	var flat := Vector2(at.x, at.z)
	return flat.distance_to(Vector2(position.x, position.z)) <= within \
			and flat.distance_to(reach_centre) <= reach_towards(flat) + TERRITORY_SLACK


## The warning: sits on the water facing the pigeon, wings arched.
func _warn(delta: float) -> void:
	if not _minds_prey(notice_range):
		_set_mood(Mood.GOING_HOME)
		return
	var to_prey := _prey_at() - position
	_turn_to(Vector2(to_prey.x, to_prey.z), delta)
	position.y = WATER_TOP + sin(_clock * TAU * BOB_RATE) * BOB_AMP
	_open_wings(1.0, WING_ARCH, delta)
	if _mood_time >= warning_seconds:
		_velocity = Vector3.ZERO
		_set_mood(Mood.CHASING)


func _chase(delta: float) -> void:
	if _mood_time > chase_seconds or not _minds_prey(INF):
		_leave_quarrel()
		return
	var to_prey := _prey_at() - (position + BREAST)
	if to_prey.length() <= strike_range:
		prey.take_strike(global_position)
		Sfx.play_at("swan_honk", global_position)
		_leave_quarrel()
		return
	## Aim where the pigeon will be, not where it is.
	var lead := minf(to_prey.length() / chase_speed, LEAD_SECONDS_MAX)
	var aim := to_prey + prey.velocity * lead
	_fly(aim.normalized() * chase_speed, delta)
	_open_wings(1.0, _beat(), delta)


func _leave_quarrel() -> void:
	_rest_left = rest_seconds
	_set_mood(Mood.GOING_HOME)


## Flies to the nearest point of the circuit, lands, and turns to swim on.
func _go_home(delta: float) -> void:
	var nearest := 0
	for i: int in circuit.size():
		if circuit[i].distance_squared_to(position) < circuit[nearest].distance_squared_to(position):
			nearest = i
	var goal := Vector3(circuit[nearest].x, WATER_TOP, circuit[nearest].z)
	var to_goal := goal - position
	if to_goal.length() > 0.3:
		_fly(to_goal.normalized() * minf(home_speed, to_goal.length() * 3.0 + 0.5), delta)
		var flying := position.y > WATER_TOP + 0.3
		_open_wings(1.0 if flying else 0.0, _beat() if flying else 0.0, delta)
		return
	_velocity = Vector3.ZERO
	position = position.move_toward(goal, home_speed * delta)
	_open_wings(0.0, 0.0, delta)
	var course := _dir_at(_cum[nearest] + 0.01)
	if _turn_to(course, delta) and _wings_open <= 0.0:
		_arc = _cum[nearest]
		_set_mood(Mood.CALM)


## One tick of flight towards a wanted velocity, held over the swan's water
## and under its ceiling.
func _fly(wanted: Vector3, delta: float) -> void:
	_velocity = _velocity.move_toward(wanted, chase_accel * delta)
	position += _velocity * delta
	position.y = clampf(position.y, WATER_TOP, ceiling)
	var flat := Vector2(position.x, position.z) - reach_centre
	flat = flat.limit_length(reach_towards(reach_centre + flat))
	position.x = reach_centre.x + flat.x
	position.z = reach_centre.y + flat.y
	_turn_to(Vector2(_velocity.x, _velocity.z), delta)


## Yaws the body towards a flat direction; true once it points there.
func _turn_to(flat: Vector2, delta: float) -> bool:
	if flat.length_squared() < 0.0001:
		return true
	var yaw := atan2(-flat.x, -flat.y)
	rotation = Vector3(0.0, rotate_toward(rotation.y, yaw, turn_rate * delta), 0.0)
	return absf(angle_difference(rotation.y, yaw)) < 0.02


func _beat() -> float:
	return sin(_clock * TAU * WING_BEAT_RATE) * WING_BEAT


func _open_wings(target: float, raise: float, delta: float) -> void:
	_wings_open = move_toward(_wings_open, target, delta / WING_OPEN_SECONDS)
	_pose_wings(raise)


## Both wings at `_wings_open`, lifted `raise` radians at the shoulder.
func _pose_wings(raise: float) -> void:
	for side: float in [1.0, -1.0]:
		var pivot := wing_l if side > 0.0 else wing_r
		pivot.basis = Basis(Vector3.BACK, side * raise * _wings_open) \
				* Basis(Vector3.UP, -side * PI * 0.5 * _wings_open) \
				* Basis.from_scale(Vector3.ONE.lerp(WING_OPEN_SCALE, _wings_open))
		(pivot.get_child(0) as Node3D).position.z = WING_OPEN_SLIDE * _wings_open


## The wing-tuck idle wave: 0 at rest → 1 at the deepest fold → back, once
## per period, offset by this bird's `tuck_phase`. Smoothstep in and out so
## the rustle never snaps.
func _tuck_wave() -> float:
	var t := fposmod(_clock / TUCK_PERIOD + tuck_phase, 1.0)
	if t > TUCK_HOLD:
		return 0.0
	var half := TUCK_HOLD * 0.5
	if t < half:
		return smoothstep(0.0, half, t)
	return 1.0 - smoothstep(half, TUCK_HOLD, t)


func _drive_wing_tuck() -> void:
	var w := _tuck_wave()
	var lift := TUCK_LIFT * w
	wing_l.rotation = Vector3(0.0, 0.0, lift)
	wing_r.rotation = Vector3(0.0, 0.0, -lift)
	var squeeze := 1.0 - (1.0 - TUCK_SQUEEZE) * w
	wing_l.scale = Vector3(1.0, 1.0, squeeze)
	wing_r.scale = Vector3(1.0, 1.0, squeeze)


## (T-298) TRUE when the camera is past the pose range. Never on a headless
## run, and never without a camera: there nothing is drawn, and the harness
## samples the rig, so the bird always poses.
func _far_from_camera() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	_ticks_to_camera_check -= 1
	if _ticks_to_camera_check <= 0:
		_ticks_to_camera_check = CAMERA_CHECK_TICKS
		_camera = get_viewport().get_camera_3d() if is_inside_tree() else null
	return _camera != null \
			and _camera.global_position.distance_squared_to(global_position) \
					> _pose_range * _pose_range


func _vis_range() -> float:
	return VIS_RANGE_MOBILE if Game.is_mobile() else VIS_RANGE_DESKTOP


## --- the primitive rig (the §1.2 mute-swan read) ---------------------------
## (T-298) Three nodes: the baked body and the two wing shells on their
## pivots. The meshes and the material are statics — every swan shares them.


func _build_visual() -> void:
	_build_shared_meshes()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _body_mesh
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visibility_range_end = _vis_range()
	add_child(body)
	wing_l = _wing_pivot(1.0)
	wing_r = _wing_pivot(-1.0)


## The shared meshes, built on the first swan: the body as the ten primitives
## it always was, each wing shell with its outward tip baked in.
static func _build_shared_meshes() -> void:
	if _body_mesh != null:
		return
	var unit := SphereMesh.new()
	unit.radius = 0.5
	unit.height = 1.0
	unit.radial_segments = 16
	unit.rings = 8
	var parts: Array = [
		_part(unit, Vector3(0.52, 0.44, 1.2), Vector3(0.0, 0.22, 0.0), COLOR_PLUMAGE), ## Hull.
		_part(unit, Vector3(0.18, 0.10, 0.3), Vector3(0.0, 0.30, 0.62), COLOR_PLUMAGE), ## Tail.
		_part(unit, Vector3(0.045, 0.05, 0.16), Vector3(0.0, 0.86, -0.30), COLOR_BILL), ## Bill.
		_part(unit, Vector3(0.07, 0.07, 0.07), Vector3(0.0, 0.895, -0.345), COLOR_KNOB), ## Knob.
	]
	## The S-neck: five shrinking beads from the hull's front up to the head.
	var neck: Array[Vector3] = [Vector3(0.0, 0.34, -0.50), Vector3(0.0, 0.50, -0.56),
			Vector3(0.0, 0.64, -0.56), Vector3(0.0, 0.75, -0.51),
			Vector3(0.0, 0.83, -0.44)]
	var neck_r: Array[float] = [0.075, 0.07, 0.065, 0.06, 0.055]
	for i: int in neck.size():
		var r: float = neck_r[i]
		parts.append(_part(unit, Vector3(r * 2.0, r * 2.0, r * 2.0), neck[i], COLOR_PLUMAGE))
	parts.append(_part(unit, Vector3(0.14, 0.14, 0.15), Vector3(0.0, 0.88, -0.38), COLOR_PLUMAGE)) ## Head.
	_body_mesh = MeshKit.bake(parts, ROUGHNESS)
	var shell := SphereMesh.new()
	shell.radius = 0.5
	shell.height = 1.0
	shell.radial_segments = 12
	shell.rings = 6
	_wing_meshes = [
		MeshKit.bake([_wing_shell(shell, 1.0)], ROUGHNESS),
		MeshKit.bake([_wing_shell(shell, -1.0)], ROUGHNESS),
	]


## One scaled, placed, painted primitive.
static func _part(mesh: Mesh, size: Vector3, pos: Vector3, color: Color) -> Dictionary:
	return {"mesh": mesh, "xf": Transform3D(Basis.from_scale(size), pos), "color": color}


## The folded wing's shell in its PIVOT's frame: flattened along the body,
## tipped slightly outward (the `side` ±1 sign carries across).
static func _wing_shell(mesh: Mesh, side: float) -> Dictionary:
	var xf := Transform3D(Basis.IDENTITY, Vector3(0.05 * side, 0.02, -0.05)) \
			* Transform3D(Basis(Vector3.BACK, -0.06 * side), Vector3.ZERO) \
			* Transform3D(Basis.from_scale(Vector3(0.11, 0.14, 0.62)), Vector3.ZERO)
	return {"mesh": mesh, "xf": xf, "color": COLOR_PLUMAGE}


## One folded wing: the live pivot on the hull's flank (`side` ±1) carrying
## the shared baked shell.
func _wing_pivot(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.26 * side, 0.36, 0.05)
	add_child(pivot)
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = _wing_meshes[0] if side > 0.0 else _wing_meshes[1]
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.visibility_range_end = _vis_range()
	pivot.add_child(shell)
	return pivot


## --- the arc table (uniform-speed travel along the closed loop) ------------


func _build_arc_table() -> void:
	_cum = PackedFloat32Array()
	_total = 0.0
	var n := circuit.size()
	_cum.resize(n + 1)
	_cum[0] = 0.0
	for i: int in n:
		var a := circuit[i]
		var b := circuit[(i + 1) % n]
		_total += Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
		_cum[i + 1] = _total


## The circuit point at arc distance `s` (wraps at the loop's total length).
func _point_at(s: float) -> Vector3:
	var n := circuit.size()
	if n < 2:
		return circuit[0] if n > 0 else Vector3.ZERO
	var target := clampf(s, 0.0, _total)
	var lo := 0
	var hi := n ## _cum has n+1 entries; the last equals _total.
	while lo < hi:
		var mid := (lo + hi) >> 1
		if _cum[mid + 1] < target:
			lo = mid + 1
		else:
			hi = mid
	lo = mini(lo, n - 1)
	var seg_start := circuit[lo]
	var seg_end := circuit[(lo + 1) % n]
	var seg := _cum[lo + 1] - _cum[lo]
	var t := 0.0 if seg <= 0.0 else (target - _cum[lo]) / seg
	return Vector3(
		lerpf(seg_start.x, seg_end.x, t), WATER_TOP, lerpf(seg_start.z, seg_end.z, t))


## The unit travel direction at arc distance `s` (the segment's tangent).
func _dir_at(s: float) -> Vector2:
	var n := circuit.size()
	if n < 2:
		return Vector2(0.0, -1.0)
	var target := clampf(s, 0.0, _total)
	var lo := 0
	var hi := n
	while lo < hi:
		var mid := (lo + hi) >> 1
		if _cum[mid + 1] < target:
			lo = mid + 1
		else:
			hi = mid
	lo = mini(lo, n - 1)
	var seg_start := circuit[lo]
	var seg_end := circuit[(lo + 1) % n]
	var d := Vector2(seg_end.x - seg_start.x, seg_end.z - seg_start.z)
	return d.normalized() if d.length_squared() > 1e-12 else Vector2(0.0, -1.0)
