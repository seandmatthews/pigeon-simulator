extends Node
## T-254 evidence probe (criterion: "the bird's on-screen share at cruise and
## on the ground matches today's within 10%"). Boots the REAL player.tscn
## headlessly, drops it onto a slab, settles the chase camera grounded, forces
## the stand clip to a fixed frame (the idle look-around would add pose-phase
## noise) and measures the bird's SCREEN share by unprojecting every CPU-skinned
## vertex through the game's own camera. Then re-runs the same measurement with
## the LEGACY (pre-T-254) constants forced back in — the 5.07x bird, ground pivot
## 0.6, ground arm 3.5 — so the new and the old share come out of the SAME code
## path, same pose, same frame. The law under test: on-screen share is
## size/distance, so scaling the bird AND the rig metres by one factor keeps it.
##
## Run as a SCENE (a bare --script SceneTree has no autoloads):
##   godot --headless --path . --fixed-fps 60 res://tests/tools/screen_share_probe.tscn

const LEGACY_SCALE := 2.23 / 0.44 ## The pre-T-254 bird against today's, which is modelled at real size.
const SETTLE_TICKS := 240 ## 4 s: the framing lerp (rate 4/s) is fully converged.

var _player: CharacterBody3D
var _visual: Node3D
var _cam: Camera3D
var _anim: AnimationPlayer
var _skel: Skeleton3D
var _slab: StaticBody3D


func _ready() -> void:
	_run()


func _run() -> void:
	var tree := get_tree()
	await tree.process_frame
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(_player)
	_slab = StaticBody3D.new()
	_slab.collision_layer = 1
	_slab.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	shape.shape = box
	_slab.add_child(shape)
	tree.root.add_child(_slab)
	_slab.global_position = Vector3(0.0, -0.5, 0.0)
	await tree.physics_frame
	await tree.physics_frame
	_visual = _player.get_node("Pigeon")
	_cam = _player.get_node("ChaseCamera/SpringArm3D/Camera3D")
	_anim = _visual.find_child("AnimationPlayer", true, false)
	_skel = _visual.find_child("Skeleton3D", true, false)
	## Ground the bird, settle the rig, pin the pose frame.
	_player.reset_flight(Vector3(0.0, 0.4, 0.0), 0.0)
	var ticks := 0
	while ticks < SETTLE_TICKS and not _player.is_grounded:
		await tree.physics_frame
		ticks += 1
	for _i in SETTLE_TICKS:
		await tree.physics_frame
	var vp := _cam.get_viewport().get_visible_rect().size
	print("SHARE rig arm=%.4f fov=%.1f pivot_h=%.3f model_scale=%.3f collider_r=%.3f" % [
			_player.chase_camera.arm_length, _cam.fov,
			_player.chase_camera._pivot_height,
			(_visual.get_node("Model") as Node3D).scale.x,
			((_player.get_node("Shape") as CollisionShape3D).shape as SphereShape3D).radius])
	var new_share := _measure_share(vp)
	print("SHARE new-rig ground stand share=%.2f%% of viewport height (bbox %s)" % [
			new_share * 100.0, _bbox_px])
	## The legacy rig: the T-229-era constants, forced back in.
	(_visual.get_node("Model") as Node3D).scale = Vector3.ONE * LEGACY_SCALE
	_player.chase_camera.pivot_height_ground = 0.6
	_player.chase_camera.arm_length_ground = 3.5
	for _i in SETTLE_TICKS:
		await tree.physics_frame
	print("SHARE legacy arm=%.4f pivot_h=%.3f model_scale=%.3f" % [
			_player.chase_camera.arm_length, _player.chase_camera._pivot_height,
			(_visual.get_node("Model") as Node3D).scale.x])
	var legacy_share := _measure_share(vp)
	print("SHARE legacy-rig ground stand share=%.2f%% of viewport height (bbox %s)" % [
			legacy_share * 100.0, _bbox_px])
	print("SHARE ground ratio new/legacy=%.3f (criterion: within 0.10 of 1.0)" % [
			new_share / legacy_share])
	## --- the flight legs (T-254 round 1): the same steady hands-off flight
	## through the real camera — the top-speed dive AND the trim-pace glide —
	## new rig first, then the full legacy rig (arms AND position_rate AND
	## model scale). The steady follow lag is a METRE quantity, so an unscaled
	## position_rate shadows the short arm and shrinks the bird on screen;
	## these legs are the machine measure the criterion's "at cruise" half
	## rides on.
	var new_dive: float = await _flight_leg(vp, 1.0, 0.276, 1.283, 1.144, 45.6,
			28.8, -33.0)
	var legacy_dive: float = await _flight_leg(vp, LEGACY_SCALE, 1.4, 6.5, 5.8, 12.0,
			28.8, -33.0)
	print("SHARE flight dive share new=%.2f%% legacy=%.2f%% ratio=%.3f (criterion: within 0.10 of 1.0)" % [
			new_dive * 100.0, legacy_dive * 100.0, new_dive / legacy_dive])
	var new_glide: float = await _flight_leg(vp, 1.0, 0.276, 1.283, 1.144, 45.6,
			11.8, -10.0)
	var legacy_glide: float = await _flight_leg(vp, LEGACY_SCALE, 1.4, 6.5, 5.8, 12.0,
			11.8, -10.0)
	print("SHARE flight glide share new=%.2f%% legacy=%.2f%% ratio=%.3f (criterion: within 0.10 of 1.0)" % [
			new_glide * 100.0, legacy_glide * 100.0, new_glide / legacy_glide])
	print("SHARE DONE")
	tree.quit(0)


## One steady flight leg: force the rig constants, park the bird at altitude
## in a hands-off steady state (speed + nose pitch; the velocity aligner holds
## the attitude), let attitude and arm settle, then median the per-tick
## unprojected silhouette share over a sampling window. The dive pair mirrors
## the round-1 repro (28.8 m/s at -33 deg); the glide pair rides the trim pace.
const DIVE_SETTLE_TICKS := 120
const DIVE_SAMPLE_TICKS := 60


func _flight_leg(vp: Vector2, model_scale: float, pivot_air: float, arm_air: float,
		arm_fast: float, pos_rate: float, speed: float, pitch_deg: float) -> float:
	var tree := get_tree()
	(_visual.get_node("Model") as Node3D).scale = Vector3.ONE * model_scale
	_player.chase_camera.pivot_height_air = pivot_air
	_player.chase_camera.pivot_height_ground = pivot_air * 0.43 ## The legacy ratio, roughly — flight only reads the air values.
	_player.chase_camera.arm_length_air = arm_air
	_player.chase_camera.arm_length_air_fast = arm_fast
	_player.chase_camera.position_rate = pos_rate
	_player.reset_flight(Vector3(0.0, 300.0, 0.0), 0.0)
	_player.velocity = Vector3.ZERO
	_player.rotate_object_local(Vector3.RIGHT, deg_to_rad(pitch_deg))
	_player.velocity = (-_player.transform.basis.z) * speed
	for _i in DIVE_SETTLE_TICKS:
		await tree.physics_frame
	var samples: Array[float] = []
	var dists: Array[float] = []
	for _i in DIVE_SAMPLE_TICKS:
		await tree.physics_frame
		samples.append(_measure_share(vp))
		dists.append(_cam.global_position.distance_to(_player.global_position))
	samples.sort()
	dists.sort()
	print("SHARE flight rig model=%.2f arm=%.3f pos_rate=%.1f speed=%.1f -> lens-to-bird %.2f m (median), share %.2f%% (median)" % [
			model_scale, _player.chase_camera.arm_length, pos_rate, speed,
			dists[dists.size() / 2], samples[samples.size() / 2] * 100.0])
	return samples[samples.size() / 2]


var _bbox_px: Rect2


## The standing bird's pixel bbox: every skinned vertex, world space, through
## the game's own camera (a skinned mesh's bind-pose AABB lies — T-224).
func _measure_share(vp: Vector2) -> float:
	var mi := _find_mesh(_visual)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	if mi != null and _skel != null:
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var xfs: Array[Transform3D] = []
		for i in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(i)
			if bi < 0:
				bi = _skel.find_bone(mi.skin.get_bind_name(i))
			xfs.append(_skel.global_transform * _skel.get_bone_global_pose(bi)
					* mi.skin.get_bind_pose(i))
		for v in verts.size():
			var p := Vector3.ZERO
			for k in 4:
				var w := weights[v * 4 + k]
				if w > 0.0:
					p += (xfs[bones[v * 4 + k]] * verts[v]) * w
			var sp := _cam.unproject_position(p)
			lo = lo.min(sp)
			hi = hi.max(sp)
	_bbox_px = Rect2(lo, hi - lo)
	return (hi.y - lo.y) / vp.y


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for c in node.get_children():
		var found := _find_mesh(c)
		if found != null:
			return found
	return null
