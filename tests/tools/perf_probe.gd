extends Node3D
## T-214 data-gathering probe: the resident Ames world's RENDERED cost per
## pose and per family, measured on real hardware (the T-209 audit counts
## structure; this one counts what the GPU actually draws). Run from the repo
## root on any machine with a display:
##   godot --rendering-driver opengl3 --path . res://tests/tools/perf_probe.tscn
## Prints CSV-ish `PERF pose=... fps= draws= prims= vmem_mb= objects= nodes=`
## lines (60-frame average per pose, sampled mid-run), then a family sweep at
## the recorded hotspot pose — for each family root: `PERF hide=<family>
## draws= delta=` while hidden (then restored). The deltas rank the perf
## avenues; every number is from Performance.get_monitor at settled frames.

const AMES_WORLD_SCENE: PackedScene = preload("res://scenes/ames_world.tscn")

## The recorded ledger poses (vantage name → camera transform origin + yaw deg).
const POSES: Array = [
	["spawn_ground", Vector3(380.17, 1.5, -294.45), 0.0],
	["campus_hover", Vector3(362.8, 70.0, -378.6), 90.0],
	["campustown_strip", Vector3(220.0, 45.0, -180.0), 180.0],
	["stadium", Vector3(1192.0, 60.0, 997.0), 315.0],
	["downtown", Vector3(2870.0, 40.0, -252.0), 270.0],
	["laverne", Vector3(260.0, 50.0, -520.0), 0.0],
	["overview_high", Vector3(0.0, 400.0, 0.0), 0.0],
]
const HOTSPOT := "campustown_strip"
const SETTLE_FRAMES := 40

var _cam: Camera3D
var _world: AmesWorld
var _sun: DirectionalLight3D


func _ready() -> void:
	_world = AMES_WORLD_SCENE.instantiate() as AmesWorld
	add_child(_world)
	_cam = Camera3D.new()
	_cam.current = true
	add_child(_cam)
	await get_tree().physics_frame
	await get_tree().process_frame
	if OS.get_environment("PERF_PROBE_PAINT_ONLY") == "1":
		await _paint_readback()
		get_tree().quit()
		return
	for pose: Array in POSES:
		await _measure_pose(String(pose[0]), pose[1], float(pose[2]))
	await _ground_bisect()
	await _family_sweep()
	await _paint_readback()
	get_tree().quit()


## The spawn_ground fps=1 bisect: shadow toggle, pitch variants, altitude
## ladder — isolating shadow-pass vs overdraw vs family cost at ground level.
func _ground_bisect() -> void:
	_sun = null
	for light: Node in _world.find_children("*", "DirectionalLight3D", true, false):
		_sun = light
	var was_shadow := _sun != null and _sun.shadow_enabled
	_place("bisect_spawn", Vector3(380.17, 1.5, -294.45), 0.0)
	if _sun != null:
		_sun.shadow_enabled = false
		await _sample("bisect_spawn_no_shadow")
		_sun.shadow_enabled = true
	_place("bisect_spawn", Vector3(380.17, 1.5, -294.45), 0.0)
	_cam.rotation = Vector3(deg_to_rad(-35.0), 0.0, 0.0)
	await _sample("bisect_spawn_pitch_down35")
	_cam.rotation = Vector3(0.0, deg_to_rad(180.0), 0.0)
	await _sample("bisect_spawn_yaw_south")
	for alt: float in [10.0, 25.0, 60.0]:
		_place("bisect_alt_" + String.num(alt, 0), Vector3(380.17, alt, -294.45), 0.0)
		_cam.rotation = Vector3(deg_to_rad(-20.0), 0.0, 0.0)
		await _sample("bisect_alt_%d" % int(alt))
	if _sun != null:
		_sun.shadow_enabled = was_shadow


func _place(name: String, origin: Vector3, yaw_deg: float) -> void:
	_cam.global_position = origin
	_cam.rotation = Vector3(0.0, deg_to_rad(yaw_deg), 0.0)
	_cam.name = "ProbeCam"


func _sample(name: String) -> void:
	# 40 settled frames, then the average of the LAST 10 samples (avoids the
	# teleport spike).
	var draws: Array[float] = []
	var prims: Array[float] = []
	var fps: Array[float] = []
	for i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if i >= SETTLE_FRAMES - 10:
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			fps.append(Performance.get_monitor(Performance.TIME_FPS))
	var objects := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var vmem := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	var nodes := Performance.get_monitor(Performance.OBJECT_COUNT)
	var avg := func(arr: Array[float]) -> int:
		var s := 0.0
		for v: float in arr:
			s += v
		return int(round(s / arr.size()))
	print("PERF pose=%s fps=%d draws=%d prims=%d vmem_mb=%d objects=%d nodes=%d" % [
			name, avg.call(fps), avg.call(draws), avg.call(prims),
			int(vmem / 1048576.0), objects, nodes])


func _measure_pose(name: String, origin: Vector3, yaw_deg: float) -> void:
	_place(name, origin, yaw_deg)
	await _sample(name)


func _family_sweep() -> void:
	var buckets: Dictionary = {}
	_bucket(_world, buckets)
	_place("bisect_spawn", Vector3(380.17, 1.5, -294.45), 0.0)
	var keys: Array = buckets.keys()
	keys.sort()
	for key: String in keys:
		var b: Dictionary = buckets[key]
		if b.roots.is_empty() or key == "ProbeCam":
			continue
		for root: Node in b.roots:
			if "visible" in root: ## A plain Node (the updrafts) has nothing to hide.
				root.visible = false
		# 3 warm frames then sample, so the visibility change is reflected.
		for i: int in 3:
			await get_tree().process_frame
		var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var fps := Performance.get_monitor(Performance.TIME_FPS)
		print("PERF hide=%s draws=%d prims=%d fps=%d" % [key, draws, prims, int(fps)])
		for root: Node in b.roots:
			if "visible" in root:
				root.visible = true


## The T-209 audit's family bucketing: a direct child of the world root or of
## a chunk node buckets under the nearest family root (trailing digits merged).
func _bucket(root: Node, buckets: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("[0-9]+$")
	for child: Node in root.get_children():
		var key: String = re.sub(child.name, "", true)
		if not buckets.has(key):
			buckets[key] = {"roots": [], "nodes": 0}
		buckets[key].roots.append(child)
		var stack: Array[Node] = [child]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			buckets[key].nodes += 1
			for sub: Node in n.get_children():
				stack.append(sub)
		if child.name.begins_with("Chunk"):
			_bucket(child, buckets)

## --- (T-262) the paint row's readback ---------------------------------------


## The far-streams paint leg: with one column staged at downtown (pack-local
## 2700, -256) and one at Ada Hayden's lake centre (pack-local 1939, -4700)
## — both kilometres from the world origin — the probe parks due west of the
## column, 100 m above its base, facing east along the horizontal line
## through its axis, and at four distances takes the frame twice: the stream
## node shown then HIDDEN (every other stream hidden throughout, so the
## counted region's background is identical and only the measured column can
## differ), counting the pixels of the column's top half (base + 100 m to
## + 200 m, nothing but sky behind it) that differ in any channel, and
## reading the mean draws= of its settled frames in each state. One line per
## distance per column: `PERF paint=<column> dist=<m> draws=<delta>
## pixels=<n>`. The first two readings fail a stream faded to nothing far
## from the origin; the third fails a stream with no fade at all.
const PAINT_COLUMNS: Array = [
	["downtown", Vector2(2700.0, -256.0)],
	["ada_hayden", Vector2(1939.0, -4700.0)],
]
const PAINT_DISTANCES: Array = [300.0, 1320.0, 1490.0, 1600.0]
const PAINT_REGION_MARGIN := 30.0


func _paint_readback() -> void:
	if _world.updrafts == null:
		print("PERF paint=SKIP reason=no_updrafts")
		return
	_world.updrafts.set_physics_process(false) ## Freeze the floor: the staged set is the set.
	var staged: Array = []
	for ci: int in PAINT_COLUMNS.size():
		var col: Array = PAINT_COLUMNS[ci]
		var result: String = _world.updrafts.stage(ci, col[1].x, col[1].y)
		var parts: PackedStringArray = result.split(",")
		var base_y := float(parts[1])
		staged.append({"name": String(col[0]), "site": col[1],
				"base": base_y, "axis": Vector3(col[1].x, base_y, col[1].y)})
	var streams := _world.updrafts.get_children()
	for paint: Dictionary in staged:
		var target: MultiMeshInstance3D = null
		for node: Node in streams:
			var mm := node as MultiMeshInstance3D
			if mm != null and Vector2(mm.position.x, mm.position.z).distance_to(paint["site"]) < 1.0:
				target = mm
			elif mm != null:
				mm.visible = false ## Every other stream hidden in BOTH states.
		if target == null:
			print("PERF paint=%s dist=0 draws=0 pixels=-1" % paint["name"])
			continue
		var axis: Vector3 = paint["axis"]
		for dist: float in PAINT_DISTANCES:
			_cam.global_position = Vector3(axis.x - dist, axis.y + 100.0, axis.z)
			_cam.rotation = Vector3(0.0, deg_to_rad(-90.0), 0.0) ## Face east (+x).
			target.visible = true
			var draws_shown := await _settle_draws()
			var img_shown := await _grab()
			var pixels := 0
			if img_shown != null:
				if dist == 300.0 or dist == 1320.0:
					var dir := ProjectSettings.globalize_path("res://.captures")
					DirAccess.make_dir_recursive_absolute(dir)
					img_shown.save_png("%s/probe_paint_%s_%d.png" % [dir,
							paint["name"], int(dist)])
				target.visible = false
				await RenderingServer.frame_post_draw
				var img_hidden := get_viewport().get_texture().get_image()
				pixels = _diff_top_half(img_shown, img_hidden, axis)
			var draws_hidden := await _settle_draws_hidden(target)
			target.visible = true
			print("PERF paint=%s dist=%d draws=%d pixels=%d" % [
					paint["name"], int(dist), draws_shown - draws_hidden, pixels])


## Mean draws over settled frames with the stream HIDDEN (the shown mean was
## taken by _settle_draws before the toggle).
func _settle_draws_hidden(target: MultiMeshInstance3D) -> int:
	target.visible = false
	return await _settle_draws()


## Settle 40 frames, return the mean of the last 10 draw counts.
func _settle_draws() -> int:
	var draws: Array[float] = []
	for i: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if i >= SETTLE_FRAMES - 10:
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var total := 0.0
	for v: float in draws:
		total += v
	return int(round(total / maxf(draws.size(), 1)))


## One settled frame: warm the render, wait for the post-draw signal, grab.
func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## The pixels of the column's top half (base + 100 m to + 200 m, the axis
## projected to a screen bbox plus a drift/AA margin) that differ in any
## channel between the shown and hidden grabs.
func _diff_top_half(shown: Image, hidden: Image, axis: Vector3) -> int:
	if shown == null or hidden == null:
		return -1
	var w := mini(shown.get_width(), hidden.get_width())
	var h := mini(shown.get_height(), hidden.get_height())
	var lo := _cam.unproject_position(axis + Vector3(0.0, 100.0, 0.0))
	var hi := _cam.unproject_position(axis + Vector3(0.0, 200.0, 0.0))
	var x0 := clampi(int(minf(lo.x, hi.x)) - int(PAINT_REGION_MARGIN), 0, w - 1)
	var x1 := clampi(int(maxf(lo.x, hi.x)) + int(PAINT_REGION_MARGIN), 0, w - 1)
	var y0 := clampi(int(minf(lo.y, hi.y)) - int(PAINT_REGION_MARGIN), 0, h - 1)
	var y1 := clampi(int(maxf(lo.y, hi.y)) + int(PAINT_REGION_MARGIN), 0, h - 1)
	var count := 0
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var a := shown.get_pixel(x, y)
			var b := hidden.get_pixel(x, y)
			if absf(a.r - b.r) > 0.002 or absf(a.g - b.g) > 0.002 or absf(a.b - b.b) > 0.002:
				count += 1
	return count
