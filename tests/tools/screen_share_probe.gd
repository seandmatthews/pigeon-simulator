extends Node
## T-254 evidence probe (criterion: "the bird's on-screen share at cruise and
## on the ground matches today's within 10%"). Boots the REAL player.tscn
## headlessly, drops it onto a slab, settles the chase camera grounded, forces
## the stand clip to a fixed frame (the idle look-around would add pose-phase
## noise) and measures the bird's SCREEN share by unprojecting every CPU-skinned
## vertex through the game's own camera. Then re-runs the same measurement with
## the LEGACY (pre-T-254) constants forced back in — model 2.23x, ground pivot
## 0.6, ground arm 3.5 — so the new and the old share come out of the SAME code
## path, same pose, same frame. The law under test: on-screen share is
## size/distance, so scaling the bird AND the rig metres by one factor keeps it.
##
## Run as a SCENE (a bare --script SceneTree has no autoloads):
##   godot --headless --path . --fixed-fps 60 res://tests/tools/screen_share_probe.tscn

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
	(_visual.get_node("Model") as Node3D).scale = Vector3.ONE * 2.23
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
	print("SHARE ratio new/legacy=%.3f (criterion: within 0.10 of 1.0)" % [
			new_share / legacy_share])
	print("SHARE DONE")
	tree.quit(0)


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
