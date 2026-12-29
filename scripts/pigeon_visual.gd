class_name PigeonVisual
extends Node3D
## The pigeon presentation, driven by the player's flight state machine
## through `drive()` every physics frame. The visible bird is the project's own
## model (`assets/models/pigeon/pigeon.glb`), built from nothing
## by `tools/build_pigeon.py`: 24 bones, wings of separate feathers that fold,
## real size (standing 0.35 m), facing -Z, feet on the origin — so the scene
## needs no scale and no turn, and the player's collider is seated on that same
## feet line (T-254). The glb ships the six `drive()` clips under their contract
## names: pigeon_glide/dive/waddle/stand + the one-shots pigeon_flap/pigeon_peck.
## The flap clip starts and ends AT the glide pose and carries no Body motion
## (T-255: the physics owns the flap's lift), so its blends bridge no pose gap.
## A flap landing while a beat is still playing queues onto the NEXT beat
## instead of dying inside `play()`. The wing and head pivots keep mirroring the
## physics state for the sim harness, and the ROOT cosmetics (grounded squat,
## waddle bob + sway, peck body lean) play on top of the clips. All tunables are
## @export for live tweaking.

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
## (T-255) Blend seconds per degree of wing pose gap, for the one-shot blends
## that follow the pose they bridge (`_OVERLAY_BLEND` floors them): the state
## crossfade's 0.18 s spans the fold↔glide gap of roughly 70°.
const _POSE_GAP_BLEND_PER_DEG := 0.0026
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
@export var flap_beat_seconds: float = 0.32 ## One wing beat's pacing mirror on the pivots; the visible beat plays the clip's own length.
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
var _flap_queue: int = 0 ## (T-255) Flaps that arrived mid-beat, queued onto the next one.
var _phase: float = 0.0
var _time: float = 0.0
var _head_base_z: float = -0.24 ## Matches HeadPivot's scene position; re-read in _ready().
var _anim: AnimationPlayer ## Inside the rigged sculpt instance; null-safe everywhere.
var _pose_clip: String = "" ## The state clip currently mirrored; "" until first drive().
var _overlaying: bool = false ## A one-shot flap/peck clip is playing over the state clip.
var _flap_beat_elev: float = 0.0 ## (T-255) Wing span elevation (deg) at the flap clip's first frame — what its blend-in gaps against.
var _skel: Skeleton3D ## The rig's skeleton (live pose-gap reads); null-safe everywhere.
var _wing_bones: Array[int] = [] ## (T-255) [WingL, WingR] skeleton bone ids.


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
	## The bird's pose clips: hold poses loop (glide/dive are static, stand
	## carries the look-around, waddle the head-thrust); one-shots don't.
	_anim = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim != null:
		for clip_name: String in [_STATE_CLIPS[Pose.GLIDE], _STATE_CLIPS[Pose.DIVE],
				_STATE_CLIPS[Pose.STAND], _STATE_CLIPS[Pose.WADDLE]]:
			if _anim.has_animation(clip_name):
				_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		_anim.animation_finished.connect(_on_clip_finished)
		_read_flap_anchor()


## (T-255) Reads the wing elevation the flap clip starts from, seeked and
## force-updated so it needs no frames.
func _read_flap_anchor() -> void:
	_skel = find_child("Skeleton3D", true, false) as Skeleton3D
	if _skel == null or not _anim.has_animation(_FLAP_CLIP):
		return
	for bone: String in ["WingL", "WingR"]:
		var bi := _skel.find_bone(bone)
		if bi >= 0:
			_wing_bones.append(bi)
	_anim.play(_FLAP_CLIP)
	_anim.seek(0.0, true)
	_skel.force_update_all_bone_transforms()
	_flap_beat_elev = _wing_span_elevation_now()
	_anim.stop() ## The next drive() starts the state clip.


## (T-255) The beat's play length — what `_flap_left` runs on, so `flap_beating`
## mirrors the visible beat.
func _flap_beat_length() -> float:
	if _anim != null and _anim.has_animation(_FLAP_CLIP):
		return _anim.get_animation(_FLAP_CLIP).length
	return flap_beat_seconds


## (T-255) The live mean wing span elevation (deg). A wing bone's Y axis runs
## along its span. Without a readable rig: the anchor, a zero gap.
func _wing_span_elevation_now() -> float:
	if _skel == null or _wing_bones.size() < 2:
		return _flap_beat_elev
	var e := 0.0
	for bi in _wing_bones:
		var span := _skel.get_bone_global_pose(bi).basis.y.normalized()
		e += rad_to_deg(asin(clampf(span.y, -1.0, 1.0)))
	return e / _wing_bones.size()


## (T-255) The flap blend-in follows the wing pose gap it bridges: the
## `_OVERLAY_BLEND` floor out of a glide, longer out of a dive or a fold. The
## hand-back has no such law on purpose: a stretched one whips the wings when the
## next flap lands inside it, and the beat already ends at the glide pose.
func _flap_pose_blend() -> float:
	var gap := absf(_wing_span_elevation_now() - _flap_beat_elev)
	return clampf(_OVERLAY_BLEND + gap * _POSE_GAP_BLEND_PER_DEG, _OVERLAY_BLEND, _STATE_BLEND)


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
## (T-255) A flap landing while a beat is still playing no longer dies inside
## `play()` (which does not restart the current clip): it queues onto the NEXT
## beat, so a burst shows a beat per impulse and — beats starting and ending
## at the glide pose — the wings never slam between chained beats. At most one
## flap queues, so the wings stop within one beat of the last press.
func trigger_flap() -> void:
	_flap_left = _flap_beat_length()
	if _anim != null and _anim.has_animation(_FLAP_CLIP):
		if _overlaying and _anim.current_animation == _FLAP_CLIP:
			_flap_queue = 1
		else:
			_overlaying = true
			_anim.play(_FLAP_CLIP, _flap_pose_blend())


## Plays the peck — Main wires the bread service's crumb_eaten relay to it.
func trigger_peck() -> void:
	_peck_left = peck_seconds
	if _anim != null and _anim.has_animation(_PECK_CLIP):
		_overlaying = true
		_anim.play(_PECK_CLIP, _OVERLAY_BLEND)


## A one-shot overlay burnt out — a queued flap beat plays next (T-255; the
## beat ends at the pose the next one starts at, so the chain is
## seamless), else back to whichever state clip is current.
func _on_clip_finished(clip_name: StringName) -> void:
	if not _overlaying:
		return
	if clip_name == _FLAP_CLIP and _flap_queue > 0:
		_flap_queue -= 1
		_flap_left = _flap_beat_length() ## The queued beat carries its own clock.
		_anim.play(_FLAP_CLIP, _flap_pose_blend())
		return
	if clip_name == _FLAP_CLIP or clip_name == _PECK_CLIP:
		_overlaying = false
		_flap_queue = 0
		if _anim != null and _pose_clip != "":
			## (T-255 r2) The floor blend is the gap-following answer for the
			## flap hand-back: the beat ends AT the glide pose, so the gap it
			## bridges is ~0°.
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
	_flap_queue = 0 ## (T-255) A restart mid-burst leaves no queued beat behind.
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
