class_name PigeonVisual
extends Node3D
## The pigeon presentation, driven by the player's flight state machine
## through `drive()` every physics frame. Since T-229 the visible bird is the
## MuteAssets low-poly pigeon (`assets/models/muteassets_pigeon/pigeon.glb`,
## the owner's T-224 pick); since T-254 it is instanced at 0.44x — a real
## rock pigeon (standing length ≈ 0.35 m, the owner's pick over the T-229
## 2.23x that read 1.76 m, "the size of a car") and the metre cosmetics below
## ride the same factor the old 0.80 m sculpt's proportions carried. The
## model's feet sit on the model origin, and the player's collider is seated
## so its underside is that same feet line — the origin stands ON the ground.
## The drive() clip contract is UNCHANGED
## (pigeon_glide/dive/waddle/stand + the pigeon_flap/pigeon_peck one-shots);
## at ready the six contract names alias the pack's clips through
## `_CLIP_SOURCES` (same Animation resources, per-clip retiming: the pack's
## Peck plays 6x to match `peck_seconds`, Fly 1.6x to match
## `flap_beat_seconds`; Dive is authored on the pack's rig — the one clip the
## pack ships nothing for). The wing and head joint targets stay live for the
## sim harness exactly as before — the pivots keep mirroring the physics
## state (GLIDE / DIVE / WADDLE / STAND) — and the ROOT cosmetics still play
## (grounded squat, waddle bob + sway, peck body lean) on top of the clips.
## All tunables are @export for live tweaking.

## The base poses — which one is active follows the player's state machine.
enum Pose { GLIDE, DIVE, WADDLE, STAND }

## The sculpt clip crossfaded in for each base pose (T-109).
const _STATE_CLIPS := {
	Pose.GLIDE: "pigeon_glide",
	Pose.DIVE: "pigeon_dive",
	Pose.WADDLE: "pigeon_waddle",
	Pose.STAND: "pigeon_stand",
}
const _FLAP_CLIP := "pigeon_flap"
const _PECK_CLIP := "pigeon_peck"
const _STATE_BLEND := 0.18 ## Crossfade seconds between pose clips.
const _OVERLAY_BLEND := 0.05 ## Fast blend in/out for one-shot flap/peck.

## The T-229 clip aliasing: every drive()-contract name maps onto the
## MuteAssets pack's own clips (same Animation resources, no re-export). The
## speed column retimes each alias so the pack's clip lengths match the
## feel constants below: Peck (2.4 s of eat) plays at 6x to land on
## `peck_seconds` 0.4; Fly (one 0.5 s wingbeat) at 1.6x to land on
## `flap_beat_seconds` 0.32. Dive is the one clip the pack ships nothing for
## — authored on its 12-bone rig (wings slerped Glide→Idle 0.65, legs
## trailing from Fly) inside the committed glb itself.
const _CLIP_SOURCES := {
	"pigeon_glide": ["Glide", 1.0],
	"pigeon_dive": ["Dive", 1.0],
	"pigeon_waddle": ["Walk", 1.0],
	"pigeon_stand": ["Idle", 1.0],
	"pigeon_flap": ["Fly", 1.6],
	"pigeon_peck": ["Peck", 6.0],
}

@export_group("Waddle")
@export var grounded_squat: float = 0.82 ## Root Y scale while grounded — readable "I'm walking now" pose.
@export var waddle_bob_rate: float = 10.0 ## Bob cycles per second while waddling.
@export var waddle_bob_height: float = 0.013 ## Vertical bob amplitude (m). (T-254: ×0.44 with the bird — the 0.80 m sculpt's proportion.)
@export var waddle_sway: float = 0.1 ## Cosmetic roll amplitude of the waddle bob (rad).
@export var head_thrust: float = 0.022 ## Forward head-thrust amplitude while waddling (m) — the pigeon head-bob. (T-254: ×0.44.)

@export_group("Wing poses")
@export var glide_lift: float = 0.14 ## Wing dihedral (rad above horizontal) in the glide pose.
@export var dive_lift: float = 0.05 ## Wing lift while diving — near the body plane.
@export var folded_lift: float = -0.08 ## Wing lift when folded on the ground (tucked along the flanks).
@export var glide_sweep: float = 0.0 ## Wing sweep-back (rad) in the glide pose.
@export var dive_sweep: float = 1.0 ## Wing sweep-back while diving — wings pinned, dive pose.
@export var folded_sweep: float = 1.3 ## Wing sweep-back when folded on the ground.
@export var folded_chord_scale: float = 0.35 ## Wing pivots' Z scale while grounded (T-048) — thins the 0.24 m chord so the fold reads as tucked wings, not a biplane.
@export var pose_lerp_rate: float = 9.0 ## 1/s the wing joints ease toward the pose targets.

@export_group("Flap beat")
@export var flap_beat_seconds: float = 0.32 ## Length of one wing beat — mirrors the flap pacing feel.
@export var flap_lift_amplitude: float = 0.95 ## Wing lift swing (rad) at the middle of a beat.

@export_group("Peck")
@export var peck_seconds: float = 0.4 ## Length of the whole peck (down and back up).
@export var peck_angle: float = 1.9 ## How far the head dives down (rad) at the peck's bottom.
@export var peck_body_pitch: float = 0.22 ## Forward body lean (rad) at the peck's bottom.
@export var peck_head_lunge: float = 0.026 ## Forward head lunge (m) at the peck's bottom. (T-254: ×0.44.)

@export_group("Idle")
@export var idle_head_bob: float = 0.005 ## Standing head-bob amplitude (m) — a pigeon never sits still. (T-254: ×0.44.)
@export var idle_head_rate: float = 2.2 ## Standing head-bob cycles per second.

## The pose currently mirrored from the flight state machine.
var pose: Pose = Pose.GLIDE

## True while a flap beat overlay is playing.
var flap_beating: bool:
	get: return _flap_left > 0.0


## True while a peck overlay is playing.
var pecking: bool:
	get: return _peck_left > 0.0


## Smoothed wing lift angle (rad) — the pose read the sim harness asserts on.
var wing_lift: float:
	get: return _lift


## Smoothed wing sweep-back angle (rad) — the pose read the sim harness asserts on.
var wing_sweep: float:
	get: return _sweep


## Smoothed wing-pivot chord scale (1.0 = full chord) — the fold read the sim
## harness asserts on (T-048).
var wing_chord: float:
	get: return _chord


## Current head pitch (rad; negative = beak toward the ground).
var head_pitch: float:
	get: return _head.rotation.x if _head != null else 0.0

var _lift: float = 0.0
var _sweep: float = 0.0
var _chord: float = 1.0
var _flap_left: float = 0.0
var _peck_left: float = 0.0
var _phase: float = 0.0
var _time: float = 0.0
var _head_base_z: float = -0.24 ## Matches HeadPivot's scene position; re-read in _ready().
var _anim: AnimationPlayer ## Inside the rigged sculpt instance; null-safe everywhere.
var _pose_clip: String = "" ## The state clip currently mirrored; "" until first drive().
var _overlaying: bool = false ## A one-shot flap/peck clip is playing over the state clip.
var _clip_speeds: Dictionary = {} ## Contract name → play speed (from _CLIP_SOURCES).


@onready var _head: Node3D = $HeadPivot
@onready var _wing_l: Node3D = $WingL
@onready var _wing_r: Node3D = $WingR


func _ready() -> void:
	## Primitive-rig cosmetics, applied only when the nodes exist — the rigged
	## realistic sculpt (T-109) has no Beak/Tail/Rump/Tip nodes. Static
	## rigging keeps rotation-free (repo convention): the cone beak points
	## forward, the tail fans up, the wingtips sweep back.
	var beak := get_node_or_null("HeadPivot/Beak") as Node3D
	if beak != null:
		beak.rotation.x = -PI / 2.0
	var tail := get_node_or_null("Tail") as Node3D
	if tail != null:
		tail.rotation.x = -0.16 ## Tail tips up (a +Z-backward mesh pitches down under +X rotation).
	var rump := get_node_or_null("Rump") as Node3D
	if rump != null:
		rump.rotation.x = 0.25 ## Pale rump patch laid tangent on the sloping back (+Z edge dips).
	var tip_l := get_node_or_null("WingL/Tip") as Node3D
	if tip_l != null:
		tip_l.rotation.y = 0.3
	var tip_r := get_node_or_null("WingR/Tip") as Node3D
	if tip_r != null:
		tip_r.rotation.y = -0.3
	_head_base_z = _head.position.z
	## The pack's glb is authored facing +Z (the glTF front convention); the
	## game's yaw treats -Z as forward, and the T-108 sculpt was authored
	## -Z-facing — which is why it needed no flip and this one does. Without
	## the turn the pigeon flies backwards (its face leads the chase camera
	## while it moves away). Rotations live in scripts per the repo convention.
	(get_node("Model") as Node3D).rotation.y = PI
	## The bird's pose clips: hold poses loop (glide/dive are static, stand
	## carries the look-around, waddle the head-thrust); one-shots don't.
	_anim = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim != null:
		## The T-229 aliasing: register each pack clip under its drive()
		## contract name (same Animation resource), then the retiming table.
		var lib := _anim.get_animation_library("")
		if lib == null and _anim.get_animation_library_list().size() > 0:
			lib = _anim.get_animation_library(_anim.get_animation_library_list()[0])
		for contract: String in _CLIP_SOURCES:
			_clip_speeds[contract] = _CLIP_SOURCES[contract][1]
			if lib != null and not _anim.has_animation(contract):
				var src: String = _CLIP_SOURCES[contract][0]
				if lib.has_animation(src):
					lib.add_animation(contract, lib.get_animation(src))
		for clip_name: String in [_STATE_CLIPS[Pose.GLIDE], _STATE_CLIPS[Pose.DIVE],
				_STATE_CLIPS[Pose.STAND], _STATE_CLIPS[Pose.WADDLE]]:
			if _anim.has_animation(clip_name):
				_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		_anim.animation_finished.connect(_on_clip_finished)


## The retimed play speed for a contract clip (1.0 unless the remap retimed it).
func _play_speed(clip: String) -> float:
	return _clip_speeds.get(clip, 1.0)


## Mirror the flight state machine (called by the player every physics frame):
## picks the base pose from the grounded/moving/diving flags, eases the wing
## joints toward its targets and plays the ground cosmetics — the waddle bob,
## sway and squat, the head-thrust bob and the idle head-bob.
func drive(grounded: bool, moving: bool, diving: bool, delta: float) -> void:
	_time += delta
	pose = Pose.WADDLE if grounded and moving else (Pose.STAND if grounded else (Pose.DIVE if diving else Pose.GLIDE))
	var lift_target := 0.0
	var sweep_target := 0.0
	var chord_target := 1.0
	match pose:
		Pose.DIVE:
			lift_target = dive_lift
			sweep_target = dive_sweep
		Pose.WADDLE, Pose.STAND:
			lift_target = folded_lift
			sweep_target = folded_sweep
			chord_target = folded_chord_scale
		_:
			lift_target = glide_lift
			sweep_target = glide_sweep
	var k := 1.0 - exp(-pose_lerp_rate * delta)
	_lift = lerpf(_lift, lift_target, k)
	_sweep = lerpf(_sweep, sweep_target, k)
	_chord = lerpf(_chord, chord_target, k)

	_flap_left = maxf(_flap_left - delta, 0.0)
	_peck_left = maxf(_peck_left - delta, 0.0)
	var flap_add := 0.0
	if _flap_left > 0.0:
		var beat := 1.0 - _flap_left / flap_beat_seconds ## 0 → 1 over the beat.
		flap_add = sin(beat * TAU) * flap_lift_amplitude
	var peck := 0.0
	if _peck_left > 0.0:
		peck = sin(PI * (1.0 - _peck_left / peck_seconds)) ## Smooth down-and-back envelope.

	## Wing joints. Left extends along −X, right along +X — mirrored signs.
	## The chord thinning rides beside the rotations (T-048): grounded the
	## pivots' Z scale eases to `folded_chord_scale`, in the air back to 1.0.
	var lift := _lift + flap_add
	_wing_l.rotation.z = -lift
	_wing_r.rotation.z = lift
	_wing_l.rotation.y = _sweep
	_wing_r.rotation.y = -_sweep
	_wing_l.scale.z = _chord
	_wing_r.scale.z = _chord

	## Root cosmetics (moved verbatim from player.gd's old sphere handling):
	## the grounded squat, the waddle bob + sway, the peck's forward lean.
	scale.y = lerpf(scale.y, grounded_squat if grounded else 1.0, k)
	rotation.x = lerpf(rotation.x, -peck * peck_body_pitch, k)
	if grounded and moving:
		_phase += waddle_bob_rate * delta
		position.y = waddle_bob_height * sin(_phase)
		rotation.z = waddle_sway * sin(_phase)
	else:
		position.y = lerpf(position.y, 0.0, k)
		rotation.z = lerpf(rotation.z, 0.0, k)

	## The head: thrust-bobs while waddling (the pigeon head-bob), idles with a
	## slow bob while standing, lunges down and forward for the peck.
	var head_fwd := 0.0
	if grounded and moving:
		head_fwd = head_thrust * maxf(sin(_phase), 0.0)
	elif grounded:
		head_fwd = idle_head_bob * sin(_time * idle_head_rate)
	_head.position.z = _head_base_z - head_fwd - peck * peck_head_lunge
	_head.rotation.x = lerpf(_head.rotation.x, -peck * peck_angle,
			1.0 - exp(-25.0 * delta))

	_sync_pose_clip()


## Crossfades the sculpt's pose clip to the active base pose (T-109). Skipped
## while a one-shot overlay plays — it resumes whichever clip is current when
## it finishes. Null-safe: the static-mesh fallback is the untouched pivots.
func _sync_pose_clip() -> void:
	if _anim == null:
		return
	var clip: String = _STATE_CLIPS.get(pose, _STATE_CLIPS[Pose.GLIDE])
	if clip == _pose_clip:
		return
	_pose_clip = clip
	if not _overlaying:
		_anim.play(clip, _STATE_BLEND)


## Plays one wing beat — the player fires this on every real flap impulse.
func trigger_flap() -> void:
	_flap_left = flap_beat_seconds
	if _anim != null and _anim.has_animation(_FLAP_CLIP):
		_overlaying = true
		_anim.play(_FLAP_CLIP, _OVERLAY_BLEND, _play_speed(_FLAP_CLIP))


## Plays the peck — Main wires the bread service's crumb_eaten relay to it.
func trigger_peck() -> void:
	_peck_left = peck_seconds
	if _anim != null and _anim.has_animation(_PECK_CLIP):
		_overlaying = true
		_anim.play(_PECK_CLIP, _OVERLAY_BLEND, _play_speed(_PECK_CLIP))


## A one-shot overlay burnt out — back to whichever state clip is current.
func _on_clip_finished(clip_name: StringName) -> void:
	if _overlaying and (clip_name == _FLAP_CLIP or clip_name == _PECK_CLIP):
		_overlaying = false
		if _anim != null and _pose_clip != "":
			_anim.play(_pose_clip, _OVERLAY_BLEND)


## Hard-resets the whole presentation (flight reset, restart flow): base pose,
## overlays, joint angles, root cosmetics and the head rig. The wing pivots'
## chord scale resets to full too (T-048) — the root `scale = Vector3.ONE`
## never reaches them, so a restart mid-fold would otherwise re-open in the
## air with thin wings.
func reset_pose() -> void:
	pose = Pose.GLIDE
	_lift = glide_lift
	_sweep = glide_sweep
	_chord = 1.0
	_flap_left = 0.0
	_peck_left = 0.0
	_phase = 0.0
	_time = 0.0
	scale = Vector3.ONE
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	if _wing_l != null:
		_wing_l.scale.z = 1.0
	if _wing_r != null:
		_wing_r.scale.z = 1.0
	if _head != null:
		_head.rotation = Vector3.ZERO
		_head.position.z = _head_base_z
	if _anim != null and _anim.has_animation(_STATE_CLIPS[Pose.GLIDE]):
		_overlaying = false
		_pose_clip = _STATE_CLIPS[Pose.GLIDE]
		_anim.play(_pose_clip, 0.0)
