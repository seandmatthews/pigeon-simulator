## bird_probe.gd — T-224 bird-hunt evidence probe: render one candidate bird
## at three matched vantages + the current bird as baseline, all normalized
## to the same body length, and save PNGs. Read-only over the repo's bird.
##
## Env vars:
##   BIRD_PATH  res:// path to the .glb (required)
##   OUT_DIR    absolute output dir for PNGs (required)
##   TAG        filename tag (default: the glb's basename)
##
## Run (windowed so it can render; quit is automatic):
##   BIRD_PATH=res://... OUT_DIR=C:/... godot --path . --script tests/tools/bird_probe.gd
extends SceneTree

const TARGET_LEN := 0.36  # m, rock-dove body length — every bird normalized to it


func _init() -> void:
	var bird_path := OS.get_environment("BIRD_PATH")
	var out_dir := OS.get_environment("OUT_DIR")
	var tag := OS.get_environment("TAG")
	if tag == "":
		tag = bird_path.get_file().get_basename()
	if bird_path == "" or out_dir == "":
		push_error("BIRD_PATH and OUT_DIR required")
		quit(1)
		return
	_build_stage()
	var loaded: PackedScene = load(bird_path)
	if loaded == null:
		push_error("could not load " + bird_path)
		quit(1)
		return
	var bird: Node3D = loaded.instantiate()
	root.add_child(bird)
	# Wait one frame: during _init the tree does not yet report nodes as
	# in-tree, so every global_transform silently falls back to local and
	# loses parent scales (the Quaternius armature's baked ×100 vanished).
	await process_frame
	await process_frame

	# Normalize: scale so the BODY's longest horizontal dimension == TARGET_LEN.
	# (The merged bind-pose AABB lies for skinned candidates — see _body_aabb.)
	var body_pre := _body_aabb(bird)
	var long_axis: float = max(body_pre.size.x, body_pre.size.z)
	if long_axis <= 0.0:
		long_axis = max(body_pre.size.y, 0.001)
	var s := TARGET_LEN / long_axis
	if OS.get_environment("BIRD_SCALE") != "":
		s = float(OS.get_environment("BIRD_SCALE"))  # manual override for stubborn rigs
	bird.scale = Vector3(s, s, s)
	# Anchor on the BODY mesh (the largest single mesh), not the merged AABB:
	# several candidates carry stray geometry far outside the body, which
	# contaminated the merged grounding and framed the bird out of the shot.
	var aabb := _body_aabb(bird)
	if OS.get_environment("BIRD_NO_CENTER") == "":
		var c := aabb.get_center()
		bird.position = bird.position - Vector3(c.x, 0, c.z) - Vector3(0, aabb.position.y, 0)
	print("BIRDPROBE debug: merged=", _combined_aabb(bird), " body=", aabb,
			" bird.pos=", bird.position)

	# Optional: play one clip before rendering (BIRD_PLAY=<name>) so authored
	# poses can be judged, not just the rest pose.
	var anim := _find_anim_player(bird)
	if anim != null and OS.get_environment("BIRD_PLAY") != "":
		var clip := OS.get_environment("BIRD_PLAY")
		if anim.has_animation(clip):
			anim.play(clip)
			anim.seek(anim.get_animation(clip).length * 0.5, true)

	# Report what shipped.
	var info := {"tag": tag, "raw_aabb_size": [aabb.size.x, aabb.size.y, aabb.size.z], "scale": s}
	var anims := _find_anim_player(bird)
	if anims != null:
		info["clips"] = anims.get_animation_list()
		var lib := anims.get_animation_library("")
		info["clips"] = lib.get_animation_list() if lib != null else anims.get_animation_list()
	print("BIRDPROBE ", JSON.stringify(info))

	var cam := root.get_node("ProbeCam") as Camera3D
	cam.make_current()
	var center := Vector3(0, TARGET_LEN * 0.45, 0)
	var vantages := {
		"closeup": [Vector3(0.42, 0.34, 0.82), center],
		"chase": [Vector3(0.15, 0.85, 2.3), center],
		"far": [Vector3(5.5, 1.3, 7.5), center],
	}
	for vname: String in vantages:
		var pos: Vector3 = vantages[vname][0]
		cam.position = pos
		# Basis.looking_at needs no tree membership — the SceneTree script's
		# root doesn't report in-tree during _init (the look_at() error above).
		cam.global_transform = Transform3D(
			Basis.looking_at((vantages[vname][1] - pos).normalized(), Vector3.UP), pos)
		for i in 3:
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png(out_dir.path_join("%s_%s.png" % [tag, vname]))
		print("BIRDPROBE saved ", vname)
	quit(0)


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.65, 0.78)  # neutral sky so silhouettes read
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.82)
	e.ambient_light_energy = 0.7
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_energy = 1.3
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.45, 0.44, 0.4)  # asphalt-ish neutral
	ground.material_override = gmat
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.name = "ProbeCam"
	cam.fov = 45
	root.add_child(cam)


func _combined_aabb(node: Node) -> AABB:
	var total := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.push_back(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var xf := mi.global_transform if mi.is_inside_tree() else mi.transform
			var ab := xf * mi.get_aabb()
			if first:
				total = ab
				first = false
			else:
				total = total.merge(ab)
	return total


## The world-space AABB of the single largest real mesh (by horizontal
## extent) — the body anchor for grounding/centering. Measured with GLOBAL
## transforms (which include baked parent scales like the Quaternius
## armature's ×100 — the in-tree wait above is what makes these true);
## degenerate meshes (a flat/empty box) are skipped.
func _body_aabb(node: Node) -> AABB:
	var best := AABB()
	var best_score := -1.0
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.push_back(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var ab := (mi.global_transform if mi.is_inside_tree() else mi.transform) * mi.get_aabb()
			if minf(ab.size.x, minf(ab.size.y, ab.size.z)) < 0.005 or ab.size == Vector3.ZERO:
				continue  # degenerate (empty or flat) — not a body
			var score: float = max(ab.size.x, ab.size.z)
			if score > best_score:
				best_score = score
				best = ab
	return best


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var found := _find_anim_player(c)
		if found != null:
			return found
	return null
