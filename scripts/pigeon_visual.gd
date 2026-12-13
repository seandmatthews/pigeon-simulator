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
## Since T-255 the flap one-shot is DERIVED at ready from the pack's `Fly`
## instead of aliasing it whole: the pack's clip is a looping beat that starts
## and ends wings-up (+47°) while the game lays it over the glide pose
## (wings level), so both blends bridged a 24–37° pose gap in three ticks —
## the "wobble" on every flap. The derived beat begins where the wings' span
## elevation sweeps down through the glide pose and ends where it climbs back
## through it, and drops the pack's Body position track (the physics already
## supplies the flap's vertical motion; the track doubled it) and finishes the
## wing rotation's return to the Glide pose inside a short unwind tail, so the
## beat ends AT the pose the hand-back plays. A flap landing while a beat is
## still playing queues onto the NEXT beat instead of dying
## inside `play()`, and the overlay's blend-in follows the wing pose gap it
## bridges (the derived beat's gap from a glide is a couple of degrees, so it
## sits at the `_OVERLAY_BLEND` floor). All tunables are @export for live
## tweaking.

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
## (T-255) The derived beat's unwind tail, in PACK clip seconds: after the
## wings climb back through the glide elevation, the rotation gets this long to
## finish returning to the Glide pose INSIDE the beat, so the hand-back blend
## stays at the floor. Sized so the whole beat (stroke + tail) plays under the
## 0.20 s burst spacing — a climb-cadence burst then completes every beat and
## never needs to chain.
const _FLAP_TAIL_CLIP_SECONDS := 0.06
## (T-255) Meta tag on the derived beat resource, so a later PigeonVisual
## instance (the shared, cached glb library) can tell it from a real shipped
## `pigeon_flap` clip.
const _DERIVED_META := "pigeon_sim_derived_flap_beat"

## The T-229 clip aliasing: every drive()-contract name maps onto the
## MuteAssets pack's own clips (same Animation resources, no re-export). The
## speed column retimes each alias so the pack's clip lengths match the
## feel constants below: Peck (2.4 s of eat) plays at 6x to land on
## `peck_seconds` 0.4; Fly (one 0.5 s wingbeat) at 1.6x — since T-255 the
## flap contract is instead a beat DERIVED from Fly at ready
## (`_derive_flap_beat`: trimmed to the glide-anchored stroke window, Body
## track dropped) at the same 1.6x wing speed, so the whole-clip alias only
## survives as the fallback when the rig cannot be sampled. Dive is the one
## clip the pack ships nothing for — authored on its 12-bone rig (wings
## slerped Glide→Idle 0.65, legs trailing from Fly) inside the committed glb
## itself.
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
@export var flap_beat_seconds: float = 0.32 ## One wing beat's pacing mirror (the pack's Fly at 1.6x; T-229). Since T-255 the derived beat plays its own glide-anchored length (0.16 s at the same wing speed) — this stays the fallback length and the pacing constant.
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
var _clip_speeds: Dictionary = {} ## Contract name → play speed (from _CLIP_SOURCES).
var _flap_beat_seconds: float = 0.0 ## (T-255) The derived beat's play length in seconds; 0.0 keeps the whole-clip fallback.
var _flap_beat_elev: float = 0.0 ## (T-255) The derived beat's first/last wing span elevation (deg) — the glide anchor its blends gap against.
var _skel: Skeleton3D ## The pack rig's skeleton (derivation + live pose-gap reads); null-safe everywhere.
var _wing_bones: Array[int] = [] ## (T-255) [WingL, WingR] skeleton bone ids.
var _wing_axes: Array[int] = [] ## (T-255) Per wing, the basis column that is the span axis.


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
		## (T-255) The flap contract becomes a beat derived from `Fly` —
		## glide-anchored edges, no Body translation — when the rig allows;
		## otherwise the whole-clip alias above stays.
		_skel = find_child("Skeleton3D", true, false) as Skeleton3D
		_derive_flap_beat(lib)
		for clip_name: String in [_STATE_CLIPS[Pose.GLIDE], _STATE_CLIPS[Pose.DIVE],
				_STATE_CLIPS[Pose.STAND], _STATE_CLIPS[Pose.WADDLE]]:
			if _anim.has_animation(clip_name):
				_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		_anim.animation_finished.connect(_on_clip_finished)


## The retimed play speed for a contract clip (1.0 unless the remap retimed it).
func _play_speed(clip: String) -> float:
	return _clip_speeds.get(clip, 1.0)


## (T-255) Derives the glide-anchored flap beat from the pack's `Fly` clip and
## registers it as `pigeon_flap`, replacing the whole-clip alias the retiming
## table first put there. The pack's `Fly` is a looping beat that starts and
## ends wings-up (+47°); laid over the glide pose (wings level, ~+10°) both of
## its blends bridged a 24–37° pose gap in three ticks, and its Body position
## track carried 0.044 model-units of vertical bob the physics already
## supplies. The derived beat instead spans the stroke itself: it begins where
## the wings' span elevation sweeps DOWN through the glide pose and ends where
## it climbs back UP through it — then a short unwind tail carries the wing
## rotation the rest of the way to the Glide pose (the stroke returns at the
## glide ELEVATION still ~35° of twist away; unwinding inside the clip keeps
## the hand-back blend at the floor, where a flap arriving during the hand-back
## cannot whip the wings — the round-1 stretched-blend hand-back could) —
## drops the Body position track, and keeps the 1.6× retiming so the wing
## speed is the pack's own. When the rig cannot be sampled (no skeleton,
## missing clips, no crossing), nothing is replaced and `pigeon_flap` stays
## the whole-clip alias — today's behavior, byte for byte.
## (T-255 r2) The glb's imported scene — and its AnimationLibrary — is CACHED
## and shared by every PigeonVisual instance, so the SECOND instance (a
## restart_run, a second rig in the harness) always finds the derived beat
## already installed. The per-instance state below (bones, axes, anchor, beat
## length) is therefore resolved on EVERY instance from the same deterministic
## scans of the untouched pack clips; only the build+install is gated on the
## plain alias still being in place. A previously derived beat carries
## `_DERIVED_META`, and a real shipped `pigeon_flap` (neither alias nor ours)
## is respected with no state and the fallback behavior.
func _derive_flap_beat(lib: AnimationLibrary) -> void:
	if lib == null or _anim == null or _skel == null:
		return
	if not lib.has_animation("Fly") or not lib.has_animation("Glide"):
		return
	for bone: String in ["WingL", "WingR"]:
		var bi := _skel.find_bone(bone)
		if bi < 0:
			return
		_wing_bones.append(bi)
	var fly: Animation = lib.get_animation("Fly")
	var glide: Animation = lib.get_animation("Glide")
	## The span axis per wing: the basis column whose elevation swings most
	## across the `Fly` scan (the flight probe analyser's rule).
	var fly_cols := _wing_column_scan("Fly", 121)
	if fly_cols.is_empty():
		return
	for w in 2:
		var best := 1
		var best_range := -INF
		for c in 3:
			var lo := INF
			var hi := -INF
			for cols: Array in fly_cols:
				lo = minf(lo, cols[c][w])
				hi = maxf(hi, cols[c][w])
			if hi - lo > best_range:
				best_range = hi - lo
				best = c
		_wing_axes.append(best)
	var fly_elev: Array[float] = []
	for cols: Array in fly_cols:
		fly_elev.append((cols[_wing_axes[0]][0] + cols[_wing_axes[1]][1]) * 0.5)
	## The glide anchor: the MEAN of the Glide clip's own elevation oscillation
	## — the pose the beat hands back to whatever phase the looping glide is at.
	var glide_cols := _wing_column_scan("Glide", 31)
	if glide_cols.is_empty():
		return
	var anchor := 0.0
	for cols: Array in glide_cols:
		anchor += (cols[_wing_axes[0]][0] + cols[_wing_axes[1]][1]) * 0.5
	anchor /= float(glide_cols.size())
	## The window: FIRST crossing of the anchor on the way down, LAST crossing
	## on the way up — the power stroke plus its return, edge to edge.
	var dt := fly.length / float(fly_elev.size() - 1)
	var t0 := -1.0
	var t1 := -1.0
	for i in fly_elev.size() - 1:
		var a := fly_elev[i]
		var b := fly_elev[i + 1]
		var t := dt * float(i)
		if t0 < 0.0 and a > anchor and b <= anchor:
			t0 = t + dt * ((a - anchor) / maxf(a - b, 0.0001))
		if a <= anchor and b > anchor:
			t1 = t + dt * ((anchor - a) / maxf(b - a, 0.0001))
	if t0 < 0.0 or t1 <= t0 or t1 - t0 < 3.0 * maxf(fly.step, 1.0 / 120.0):
		return ## The pack clip never crosses the glide pose (or too narrow): keep the alias.
	## The unwind tail: the wing rotation finishes returning to the Glide pose
	## INSIDE the beat, so the clip's last pose is the hand-back's own target.
	var tail := clampf(_FLAP_TAIL_CLIP_SECONDS, 0.0, fly.length - t1)
	var t2 := t1 + tail
	## Install the derived beat only while `pigeon_flap` is still the plain
	## whole-clip alias; a later instance finds it already installed (shared,
	## cached library) and takes only the state.
	var installed: Animation = lib.get_animation(_FLAP_CLIP) if lib.has_animation(_FLAP_CLIP) else null
	if installed != null and installed != fly and not installed.has_meta(_DERIVED_META):
		return ## A real `pigeon_flap` ships: respect it, derive nothing.
	var beat_length := 0.0
	if installed == fly:
		## Build the derived beat: every track trimmed to the window with edge
		## keys interpolated at its ends — except the Body POSITION track,
		## dropped: the physics owns the flap's vertical motion. The WING
		## rotation tracks run past the crossing into the unwind tail instead of
		## their own pack keys.
		var beat := Animation.new()
		beat.length = t2 - t0
		beat.step = fly.step
		for ti in fly.get_track_count():
			var ttype := fly.track_get_type(ti)
			var tpath := fly.track_get_path(ti)
			if ttype == Animation.TYPE_POSITION_3D and String(tpath).ends_with(":Body"):
				continue
			var is_wing := ttype == Animation.TYPE_ROTATION_3D \
					and (String(tpath).ends_with(":WingL") or String(tpath).ends_with(":WingR"))
			var ni := beat.add_track(ttype)
			beat.track_set_path(ni, tpath)
			beat.track_set_interpolation_type(ni, fly.track_get_interpolation_type(ti))
			beat.track_insert_key(ni, 0.0, _track_value_at(fly, ti, t0))
			## The last ORIGINAL key time that may land in the trimmed track:
			## wings stop at the crossing (the tail replaces their path), every
			## other track runs through the whole tail.
			var keys_until := t2
			if is_wing:
				keys_until = t1
			for k in fly.track_get_key_count(ti):
				var kt := fly.track_get_key_time(ti, k)
				if kt <= t0 + 0.0001 or kt >= keys_until - 0.0001:
					continue
				beat.track_insert_key(ni, kt - t0, fly.track_get_key_value(ti, k),
						fly.track_get_key_transition(ti, k))
			var transition := fly.track_get_key_transition(ti, maxi(fly.track_get_key_count(ti) - 1, 0))
			if is_wing:
				## The unwind: an explicit key at the crossing, half-way to the
				## Glide pose (its own first key — the pose a hand-back plays
				## from) and all the way — the tail REPLACES the pack's
				## upstroke continuation.
				var from: Variant = _track_value_at(fly, ti, t1)
				var target: Variant = from
				for gi in glide.get_track_count():
					if glide.track_get_type(gi) == ttype and glide.track_get_path(gi) == tpath:
						target = _track_value_at(glide, gi, 0.0)
						break
				beat.track_insert_key(ni, t1 - t0, from, transition)
				if target is Quaternion and from is Quaternion and tail > fly.step * 0.5:
					beat.track_insert_key(ni, t1 + tail * 0.5 - t0,
							(from as Quaternion).slerp(target as Quaternion, 0.5), transition)
				beat.track_insert_key(ni, beat.length, target, transition)
			else:
				beat.track_insert_key(ni, beat.length, _track_value_at(fly, ti, t2), transition)
		beat.set_meta(_DERIVED_META, true)
		lib.remove_animation(_FLAP_CLIP)
		lib.add_animation(_FLAP_CLIP, beat)
		beat_length = beat.length
	else:
		beat_length = installed.length
	_flap_beat_elev = anchor
	_flap_beat_seconds = beat_length / _play_speed(_FLAP_CLIP)
	_anim.stop() ## The scans left `Fly` on the player; the next drive() starts the state clip.


## (T-255) The wing span elevations of `clip_name` at `steps` even samples
## across its length, seeked and force-updated so the read needs no frames:
## per sample [column 0: eL, eR], [column 1: …], [column 2: …] in degrees.
## Returns [] when the rig cannot be sampled.
func _wing_column_scan(clip_name: String, steps: int) -> Array:
	var out: Array = []
	if _anim == null or _skel == null or _wing_bones.size() < 2 \
			or not _anim.has_animation(clip_name) or steps < 2:
		return out
	var clip := _anim.get_animation(clip_name)
	_anim.play(clip_name)
	for i in steps:
		_anim.seek(clip.length * float(i) / float(steps - 1), true)
		_skel.force_update_all_bone_transforms()
		var cols: Array = [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]]
		for w in 2:
			var basis := _skel.get_bone_global_pose(_wing_bones[w]).basis.orthonormalized()
			for c in 3:
				var col: Vector3 = basis[c]
				cols[c][w] = rad_to_deg(atan2(col.y, Vector2(col.x, col.z).length()))
		out.append(cols)
	return out


## (T-255) The value `track` of `clip` holds at time `t` — nearest, Vector3
## lerp or quaternion slerp per the track's own interpolation.
func _track_value_at(clip: Animation, track: int, t: float) -> Variant:
	var keys := clip.track_get_key_count(track)
	var k := 0
	while k < keys and clip.track_get_key_time(track, k) <= t:
		k += 1
	var i0 := clampi(k - 1, 0, keys - 1)
	var i1 := clampi(k, 0, keys - 1)
	if i0 == i1:
		return clip.track_get_key_value(track, i0)
	if clip.track_get_interpolation_type(track) == Animation.INTERPOLATION_NEAREST:
		return clip.track_get_key_value(track, i0)
	var t0 := clip.track_get_key_time(track, i0)
	var t1 := clip.track_get_key_time(track, i1)
	var v0: Variant = clip.track_get_key_value(track, i0)
	var v1: Variant = clip.track_get_key_value(track, i1)
	var f := clampf((t - t0) / maxf(t1 - t0, 0.0001), 0.0, 1.0)
	if v0 is Quaternion:
		return (v0 as Quaternion).slerp(v1 as Quaternion, f)
	return (v0 as Vector3).lerp(v1 as Vector3, f)


## (T-255) The derived beat's play length — what `_flap_left` runs on, so
## `flap_beating` mirrors the visible beat. Falls back to the pacing constant
## while the whole-clip alias is in place.
func _flap_beat_length() -> float:
	return _flap_beat_seconds if _flap_beat_seconds > 0.0 else flap_beat_seconds


## (T-255) The live mean wing span elevation (deg) — or the derived anchor when
## no rig is readable, which lands the gap blend on its floor.
func _wing_span_elevation_now() -> float:
	if _skel == null or _wing_bones.size() < 2 or _wing_axes.size() < 2:
		return _flap_beat_elev
	var e := 0.0
	for w in 2:
		var basis := _skel.get_bone_global_pose(_wing_bones[w]).basis.orthonormalized()
		var col: Vector3 = basis[_wing_axes[w]]
		e += rad_to_deg(atan2(col.y, Vector2(col.x, col.z).length()))
	return e * 0.5


## (T-255) The one-shot flap blend follows the wing pose gap it bridges: the
## `_OVERLAY_BLEND` floor, growing toward `_STATE_BLEND` at the state-crossfade
## rate. The derived beat starts at the glide pose, so a flap out of a glide
## gaps a couple of degrees and stays at the floor (a flap out of a dive
## pose — swept wings — earns a longer blend). The whole-clip fallback keeps
## its fixed floor blend (today's behavior unchanged).
## (T-255 r2) There is deliberately NO gap law on the HAND-BACK: its round-1
## stretched blend (~0.14 s) kept pigeon_flap in the fade-out blend list, and
## a flap arriving at the rapid climb/takeoff cadences (0.233-0.283 s) whipped
## the wings (+11.6..+17.1°/tick up, then up to −25.9°/tick down — faster than
## the stroke's own peak). The derived beat now unwinds its twist inside its
## own tail and ends AT the Glide pose, so the floor blend bridges a ~0° gap
## and a mid-hand-back flap overlaps only identical poses.
func _flap_pose_blend() -> float:
	if _flap_beat_seconds <= 0.0:
		return _OVERLAY_BLEND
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
			_anim.play(_FLAP_CLIP, _flap_pose_blend(), _play_speed(_FLAP_CLIP))


## Plays the peck — Main wires the bread service's crumb_eaten relay to it.
func trigger_peck() -> void:
	_peck_left = peck_seconds
	if _anim != null and _anim.has_animation(_PECK_CLIP):
		_overlaying = true
		_anim.play(_PECK_CLIP, _OVERLAY_BLEND, _play_speed(_PECK_CLIP))


## A one-shot overlay burnt out — a queued flap beat plays next (T-255; the
## derived beat ends at the pose the next one starts at, so the chain is
## seamless), else back to whichever state clip is current.
func _on_clip_finished(clip_name: StringName) -> void:
	if not _overlaying:
		return
	if clip_name == _FLAP_CLIP and _flap_queue > 0:
		_flap_queue -= 1
		_flap_left = _flap_beat_length() ## The queued beat carries its own clock.
		_anim.play(_FLAP_CLIP, _flap_pose_blend(), _play_speed(_FLAP_CLIP))
		return
	if clip_name == _FLAP_CLIP or clip_name == _PECK_CLIP:
		_overlaying = false
		_flap_queue = 0
		if _anim != null and _pose_clip != "":
			## (T-255 r2) The floor blend is the gap-following answer for the
			## flap hand-back: the derived beat's unwind tail ends AT the Glide
			## pose, so the gap it bridges is ~0°.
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
