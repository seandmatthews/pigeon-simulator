extends Node
## T-255 evidence probe (owner finding 2026-12-06: "he wobbles when he
## flies"). Boots the REAL player.tscn headlessly at a fixed 60 Hz, far above
## the off-world guard line, and flies scripted legs — a mash takeoff, the
## flap beat at four cadences, a long hands-off glide, held turns, steering
## taps, a stall and a landing on a slab — writing one JSON line per physics
## tick: the body's pose and motion, the chase camera, the bird's screen-space
## position, the active clip, and the rig's bone positions and wing axes.
## Also prints the bird's true posed size per clip (CPU-skinned — a skinned
## mesh's bind-pose AABB lies, T-224) and where the feet rest on a floor.
##
## Run as a SCENE (a bare `--script` SceneTree has no autoloads, so
## player.gd fails to compile), with a fixed step so ticks are deterministic:
##   PROBE_OUT=<abs path.jsonl> godot --headless --path . --fixed-fps 60 \
##     res://tests/tools/flight_probe.tscn
## Then summarise it:
##   python -I tests/tools/flight_probe_analyse.py <abs path.jsonl>
##
## Telemetry traps paid for on the way: `await` every coroutine call (a leg
## called without it runs to its first await and returns); add the player
## AFTER the scene's first process frame (the root is busy during `_ready`);
## a skin bind may NAME its bone (`get_bind_bone` then reads -1); legs flown
## below `off_world_y` respawn every ~0.8 s and look like a stall oscillation.

const TICK := 1.0 / 60.0
const ALTITUDE := 3000.0 ## Legs fly from here: ~2,900 m above the guard line.
const BONES := ["Root", "Body", "Head", "Tail", "WingL", "WingR"]
const POSED_CLIPS := ["pigeon_glide", "pigeon_dive", "pigeon_flap", "pigeon_stand",
	"pigeon_waddle"]
const BODY_BONES := ["Head", "Body", "Tail", "Root"] ## The beak-to-tail length a field guide measures.

var _player: CharacterBody3D
var _visual: Node3D
var _cam: Camera3D
var _anim: AnimationPlayer
var _skel: Skeleton3D
var _out: FileAccess
var _leg := "init"
var _t := 0.0
var _tick := 0


func _ready() -> void:
	_run()


func _run() -> void:
	var tree := get_tree()
	await tree.process_frame
	var out_path := OS.get_environment("PROBE_OUT")
	_out = FileAccess.open(out_path, FileAccess.WRITE) if out_path != "" else null
	if _out == null:
		push_error("flight_probe: PROBE_OUT missing or not writable")
		tree.quit(2)
		return
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(_player)
	await tree.physics_frame
	await tree.physics_frame
	if not _player.is_inside_tree():
		push_error("flight_probe: the player never entered the tree")
		tree.quit(3)
		return
	_visual = _player.get_node("Pigeon")
	_cam = _player.get_node("ChaseCamera/SpringArm3D/Camera3D")
	_anim = _visual.find_child("AnimationPlayer", true, false)
	_skel = _visual.find_child("Skeleton3D", true, false)
	print("PROBE viewport=%s fov=%.1f anim=%s skel=%s model_scale=%s collider_r=%.2f" % [
			_cam.get_viewport().get_visible_rect().size, _cam.fov, _anim != null,
			_skel != null, (_visual.get_node("Model") as Node3D).scale.x,
			((_player.get_node("Shape") as CollisionShape3D).shape as SphereShape3D).radius])
	_player.reset_flight(Vector3(0.0, ALTITUDE, 0.0), 0.0)
	_print_posed_sizes()
	await _fly_legs()
	await _print_floor_rest()
	_out.close()
	print("PROBE DONE ticks=%d" % _tick)
	tree.quit(0)


## True posed extents of the bird per contract clip, CPU-skinned, in the
## Pigeon visual's own frame (its -Z is the beak, after the Model's PI turn),
## in metres at game scale. ALL = every vertex; BODY = vertices weighted to
## the head/body/tail bones (no wings, no legs).
func _print_posed_sizes() -> void:
	var mi := _find_mesh(_visual)
	if mi == null or _skel == null or _anim == null:
		print("SIZED: no mesh/skeleton/animation player")
		return
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var bind_bones := _bind_bones(mi.skin)
	for clip: String in POSED_CLIPS:
		if not _anim.has_animation(clip):
			continue
		_anim.play(clip)
		_anim.seek(_anim.get_animation(clip).length * 0.5, true)
		await get_tree().process_frame
		await get_tree().process_frame
		var xfs: Array[Transform3D] = []
		for i in mi.skin.get_bind_count():
			xfs.append(_visual.global_transform.affine_inverse() * _skel.global_transform
					* _skel.get_bone_global_pose(bind_bones[i]) * mi.skin.get_bind_pose(i))
		var all := AABB()
		var body := AABB()
		var first_all := true
		var first_body := true
		for v in verts.size():
			var p := Vector3.ZERO
			var body_w := 0.0
			for k in 4:
				var w := weights[v * 4 + k]
				if w > 0.0:
					p += (xfs[bones[v * 4 + k]] * verts[v]) * w
					if BODY_BONES.has(_skel.get_bone_name(bind_bones[bones[v * 4 + k]])):
						body_w += w
			all = all.expand(p) if not first_all else AABB(p, Vector3.ZERO)
			first_all = false
			if body_w > 0.5:
				body = body.expand(p) if not first_body else AABB(p, Vector3.ZERO)
				first_body = false
		print("SIZED %-13s span(x)=%.3f height(y)=%.3f length(z)=%.3f feet(y.min)=%.3f | body-only: %.3f x %.3f x %.3f" % [
				clip, all.size.x, all.size.y, all.size.z, all.position.y,
				body.size.x, body.size.y, body.size.z])
	_anim.play("pigeon_glide")
	_anim.seek(0.0, true)
	await get_tree().process_frame


## Bind i -> skeleton bone index (a bind may NAME its bone instead of
## indexing it; `get_bind_bone` then reads -1).
func _bind_bones(skin: Skin) -> Array[int]:
	var out: Array[int] = []
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = _skel.find_bone(skin.get_bind_name(i))
		out.append(bone)
	return out


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for c in node.get_children():
		var found := _find_mesh(c)
		if found != null:
			return found
	return null


func _fly_legs() -> void:
	_player.reset_flight(Vector3(0.0, ALTITUDE, 0.0), 0.0)
	_leg = "launch" ## a player-like mash takeoff from rest, then hands-off
	for i in 12:
		await _flap()
		await _hold("", 14)
	await _hold("", 180)
	_leg = "pace60" ## one beat every 0.6 s: the clean reference
	for i in 6:
		await _flap()
		await _hold("", 35)
	await _hold("", 120)
	_leg = "pace35" ## the full-strength interval (`flap_interval`)
	for i in 10:
		await _flap()
		await _hold("", 20)
	await _hold("", 120)
	_leg = "pace20" ## a quick climb rhythm: inside one beat's length
	for i in 15:
		await _flap()
		await _hold("", 11)
	await _hold("", 120)
	_leg = "mash12" ## flat-out mashing at the cooldown floor (0.12 s)
	for i in 15:
		await _flap()
		await _hold("", 6)
	await _hold("", 120)
	_leg = "glide" ## 10 s hands-off from cruise: does anything oscillate?
	await _hold("", 600)
	_leg = "turn" ## a held left turn, then hands-off
	await _hold("turn_left", 60)
	await _hold("", 300)
	_leg = "turn_right"
	await _hold("turn_right", 60)
	await _hold("", 300)
	_leg = "taps" ## five short steering taps, then hands-off
	for i in 5:
		await _hold("turn_left", 6)
		await _hold("", 12)
	await _hold("", 240)
	_leg = "stall" ## hold W without flapping until the speed dies, then hands-off
	await _hold("pitch_up", 110)
	await _hold("", 300)


## A real floor: drop the bird from 25 m onto a slab (top at y = 0) and read
## where its lowest skinned vertex rests against it.
func _print_floor_rest() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1 ## world
	floor_body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	shape.shape = box
	floor_body.add_child(shape)
	get_tree().root.add_child(floor_body)
	floor_body.global_position = Vector3(0.0, -0.5, 0.0)
	await get_tree().physics_frame
	_player.reset_flight(Vector3(0.0, 25.0, 0.0), 0.0)
	_leg = "floor"
	var ticks := 0
	while ticks < 480:
		await _hold("", 30)
		ticks += 30
		if _player.is_grounded and ticks > 150:
			break
	await _hold("", 90)
	var lowest := INF
	var mi := _find_mesh(_visual)
	if mi != null and _skel != null:
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var bind_bones := _bind_bones(mi.skin)
		var xfs: Array[Transform3D] = []
		for i in mi.skin.get_bind_count():
			xfs.append(_skel.global_transform * _skel.get_bone_global_pose(bind_bones[i])
					* mi.skin.get_bind_pose(i))
		for v in verts.size():
			var p := Vector3.ZERO
			for k in 4:
				var w := weights[v * 4 + k]
				if w > 0.0:
					p += (xfs[bones[v * 4 + k]] * verts[v]) * w
			lowest = minf(lowest, p.y)
	print("FLOOR grounded=%s player.y=%.3f lowest-vertex.y=%.3f -> feet hover %.3f m above the slab top" % [
			_player.is_grounded, _player.global_position.y, lowest, lowest])


func _flap() -> void:
	Input.action_press("flap")
	await _hold("", 1)
	Input.action_release("flap")


## Hold `action` ("" = nothing) for `ticks` physics ticks, sampling each one.
func _hold(action: String, ticks: int) -> void:
	if action != "":
		Input.action_press(action)
	for i in ticks:
		await get_tree().physics_frame
		_t += TICK
		_tick += 1
		_sample()
	if action != "":
		Input.action_release(action)


func _sample() -> void:
	var b := _player.global_transform.basis
	var nose := -b.z
	var v: Vector3 = _player.velocity
	var p: Vector3 = _player.global_position
	var cb := _cam.global_transform.basis
	var vp := _cam.get_viewport().get_visible_rect().size
	var sp := _cam.unproject_position(p)
	var d := {
		"leg": _leg, "i": _tick, "t": snappedf(_t, 0.0001),
		"px": p.x, "py": p.y, "pz": p.z,
		"vx": v.x, "vy": v.y, "vz": v.z,
		"spd": v.length(), "fwd": _player.forward_speed,
		"pitch": rad_to_deg(asin(clampf(nose.y, -1.0, 1.0))),
		"roll": rad_to_deg(atan2(b.x.y, b.y.y)),
		"yaw": rad_to_deg(atan2(-nose.x, -nose.z)),
		## Screen-space position as a fraction of the viewport: ndcy +0.1 = a
		## tenth of the screen height above centre.
		"ndcx": sp.x / vp.x - 0.5, "ndcy": 0.5 - sp.y / vp.y,
		"cpitch": rad_to_deg(asin(clampf((-cb.z).y, -1.0, 1.0))),
		"pose": _visual.pose, "flapping": _visual.flap_beating,
		"stalled": _player.stalled, "grounded": _player.is_grounded,
		"anim": _anim.current_animation if _anim != null else "",
		"animpos": _anim.current_animation_position if _anim != null else 0.0,
		"arm": _player.chase_camera.arm_length,
	}
	if _skel != null:
		## Bone frames in the player's own frame, metres at game scale.
		var to_local := _player.global_transform.affine_inverse() * _skel.global_transform
		for bone: String in BONES:
			var bi := _skel.find_bone(bone)
			if bi < 0:
				continue
			var gp := _skel.get_bone_global_pose(bi)
			var local := to_local * gp.origin
			d["b_" + bone] = [snappedf(local.x, 0.0001), snappedf(local.y, 0.0001),
					snappedf(local.z, 0.0001)]
			if bone.begins_with("Wing"):
				## The wing bone's three axes (unit vectors): the span axis and
				## its elevation are read off these by the analyser.
				var bb := (to_local.basis * gp.basis).orthonormalized()
				for axis in 3:
					var col := bb[axis]
					d["%s_a%d" % [bone, axis]] = [snappedf(col.x, 0.001), snappedf(col.y, 0.001),
							snappedf(col.z, 0.001)]
	_out.store_line(JSON.stringify(d))
