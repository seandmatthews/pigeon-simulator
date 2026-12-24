class_name Butterfly
extends Node3D
## One ambient butterfly of the Reiman Gardens entrance beds (T-204) — the
## wing-exhibit read of `images/nature/13` (the survey's own accent-prop
## reference, pass-2 note). DRESSING, NOT A SYSTEM: a tiny count (8, the
## ticket's ≤ 12 cap) hovers the garden beds the way the swans circle the
## lake — nothing reads it, nothing spawns from it, nothing scores it.
##
## The rig is this script's own primitive build at accent scale (~10 cm of
## wing): an amber-forewing pair on two live pivots (the flap), a dark
## body/caber between them. It is deliberately NOT the T-138 people rig and
## carries nothing the T-165 gait law touches — no imported clips, no
## AnimationPlayer, no citizen machinery.
##
## (T-298) The node carries no meshes: it works out its pose and writes the
## slot's three transforms into the swarm's shared MultiMeshes
## (`ButterflySwarm`) — eight accents in three draw calls, where each drew
## six of its own. The pose (a pure function of the clock) is skipped while
## the camera is far past the draw range, never on a headless run.
##
## The scope guard is structural, the swan's law verbatim: the butterfly owns
## NO physics body and NO area — collision_layer stays 0, the pigeon flies
## through it, a dropping falls past it. Not perchable, not splat-able, not
## bread-able; it yields to everything.

## --- presentation (the nature/13 macro read: amber forewing, dark body) -----

const COLOR_WING := Color(0.851, 0.541, 0.169) ## #D98A2B monarch amber.
const COLOR_WING_EDGE := Color(0.30, 0.16, 0.08) ## The dark veins/edge band.
const COLOR_BODY := Color(0.16, 0.12, 0.10) ## Dark body + antennae.

## Accent scale (m): the wingspan read of the photo — a painted lady at arm's
## length, not a system-scale animal.
const WING_SIZE := Vector2(0.16, 0.11)
const BODY_SIZE := Vector3(0.028, 0.028, 0.14)

## --- motion (the ambient read; all time-based, zero RNG of any stream) ------

## The hover wander: a slow drift circle around the home position.
const WANDER_RATE := 0.35 ## Circuits per second — a lazy garden drift.
const WANDER_RADIUS := 0.9 ## m around the home point.
## The hover bob riding the wander: gentle vertical breathing.
const BOB_RATE := 1.1
const BOB_AMP := 0.12
## The flap: wing-pivot z-rock rate and amplitude — a fast shiver, slower at
## the rest fraction of each stroke (the sine's own shape gives that free).
const FLAP_RATE := 11.0
const FLAP_AMP := 1.05 ## rad — near-vertical stroke tips.

## The wing pivots' seat: off the body's flank, a touch forward.
const PIVOT_X := 0.014
const PIVOT_Z := -0.02

## (T-298) The pose runs until the camera is this far out — twice the swarm's
## draw range — and asks where the camera is every few frames.
const POSE_RANGE_MULT := 2.0
const CAMERA_CHECK_FRAMES := 20

## Start offset around the wander circle and the clocks, as fractions [0, 1).
@export var phase: float = 0.0
## The flap/idle clock offset — the eight never shiver in sync.
@export var flap_phase: float = 0.0

## The home position (world-local XZ, y = hover mid). The parent is the
## world root, the pack frame. Set by the world BEFORE the node enters the
## tree; the wander circles it.
var home: Vector3 = Vector3.ZERO

## (T-298) Where this butterfly draws: the swarm's three MultiMeshes and its
## slot in them. Set by the world before the node enters the tree; a node
## without a swarm poses and draws nothing.
var swarm: ButterflySwarm = null
var slot: int = -1

var _clock: float = 0.0

## (T-298) The camera, read every CAMERA_CHECK_FRAMES; null on a headless run
## or a rig without one, where the butterfly always poses.
var _camera: Camera3D = null
var _frames_to_camera_check: int = 0
var _pose_range: float = 0.0


func _ready() -> void:
	var a := TAU * fposmod(phase, 1.0)
	position = home + Vector3(cos(a) * WANDER_RADIUS, 0.0, sin(a) * WANDER_RADIUS)
	_clock = TAU * fposmod(flap_phase, 1.0) / TAU
	_pose_range = POSE_RANGE_MULT * (swarm.vis_range() if swarm != null else ButterflySwarm.VIS_RANGE_DESKTOP)
	_pose()


func _process(delta: float) -> void:
	_clock += delta
	if _far_from_camera():
		return ## The clock goes on; the pose waits for the butterfly to be in sight.
	_pose()


## The pose at the clock's current value, written to the node and the swarm.
func _pose() -> void:
	## The drift circle around the home bed.
	var a := TAU * fposmod(phase, 1.0) + TAU * WANDER_RATE * _clock
	position = home + Vector3(
			cos(a) * WANDER_RADIUS,
			sin(_clock * TAU * BOB_RATE) * BOB_AMP,
			sin(a) * WANDER_RADIUS)
	## Face along the drift.
	rotation.y = atan2(-cos(a), -sin(a))
	if swarm == null or slot < 0:
		return
	## The flap: mirrored z-rock on the two pivots.
	var flap := sin(_clock * TAU * FLAP_RATE) * FLAP_AMP
	swarm.write(slot, transform, transform * _wing_xf(1.0, flap), transform * _wing_xf(-1.0, flap))


## One wing pivot's transform in the butterfly's frame: seated at the flank,
## rocked by the flap (the left wing up is the right wing down).
func _wing_xf(side: float, flap: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(PIVOT_X * side, 0.0, PIVOT_Z)) \
			* Transform3D(Basis(Vector3.BACK, flap * side), Vector3.ZERO)


## (T-298) TRUE when the camera is past the pose range. Never on a headless
## run, and never without a camera: there nothing is drawn, and the harness
## reads the rig, so the butterfly always poses.
func _far_from_camera() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	_frames_to_camera_check -= 1
	if _frames_to_camera_check <= 0:
		_frames_to_camera_check = CAMERA_CHECK_FRAMES
		_camera = get_viewport().get_camera_3d() if is_inside_tree() else null
	return _camera != null \
			and _camera.global_position.distance_squared_to(global_position) \
					> _pose_range * _pose_range
