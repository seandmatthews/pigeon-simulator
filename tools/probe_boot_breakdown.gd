extends Node3D
## (T-292, T-293, T-294) Boot finish-slice breakdown. Builds the resident
## Ames world headless, slice by slice the way `main.gd`'s stepped boot does,
## times every finish slice, and then re-runs the internals of the three slow
## ones (water, survival, parking) through the world's own functions — the
## before/after measurement the three tickets record. Read-only: nothing is
## saved. A SCENE run (the world chain needs the autoloads — the `--script`
## mode has none):
##   python tests/tools/box.py godot -- --headless --path . \
##       res://tools/probe_boot_breakdown.tscn
## One `BREAKDOWN name=<step> ms=<n> ...` line per step. The slice lines are
## the shipped build; the dotted lines are the internals re-run afterwards.

const AMES_WORLD_SCENE: PackedScene = preload("res://scenes/ames_world.tscn")
## How many accepted ground spots the per-call cost sample re-queries.
const SAMPLE_POINTS := 3000
## _add_ground_rings's two dense anchor streets (kept in step with it).
const ANCHOR_NAMES: Array[String] = ["Main Street", "Welch Avenue"]

var _world: AmesWorld


func _ready() -> void:
	_world = AMES_WORLD_SCENE.instantiate() as AmesWorld
	_world.hold_generate = true ## This probe drives the build itself.
	add_child(_world)
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	## First, before anything reads the city: the data pack's one-time parse,
	## so no slice's timing carries it (where it lands uninvited is T-295's
	## finding — `generate_step_finish_slice(0)` paid it on a cold boot).
	_timed("pack_load", AmesDataPack.load_pack)
	_timed("ground", _world.generate_step_ground)
	_timed("blocks", _world.generate_step_blocks)
	for i: int in _world.finish_slice_count():
		match i:
			0:
				_water()
			1:
				_survival()
			4:
				_parking()
			_:
				_timed("slice_%d" % i, _world.generate_step_finish_slice.bind(i))
	print("BREAKDOWN nodes=%d" % Performance.get_monitor(Performance.OBJECT_COUNT))
	get_tree().quit(0)


## --- water (slice 0) ---------------------------------------------------------


func _water() -> void:
	_timed("slice_0_water", _world.generate_step_finish_slice.bind(0))
	var ear_ms := 0.0
	var earcut_ms := 0.0
	var faces_ms := 0.0
	var vert_total := 0
	var area_gap_max := 0.0
	var sizes := PackedInt32Array()
	for entry: Dictionary in AmesDataPack.water():
		var kind := str(entry.get("kind", ""))
		if kind not in ["lake", "river"] or not entry.has("polygon"):
			continue
		var rings: Array[PackedVector2Array] = AmesBaker._split_rings(
				AmesBaker._pack_points(entry.get("polygon", [])))
		for ring: PackedVector2Array in rings:
			sizes.append(ring.size())
			vert_total += ring.size()
			var t0 := Time.get_ticks_usec()
			var tris: Array[Vector3i] = AmesBaker._triangulate(ring)
			ear_ms += _since(t0)
			t0 = Time.get_ticks_usec()
			var idx: PackedInt32Array = Geometry2D.triangulate_polygon(ring)
			earcut_ms += _since(t0)
			var a_ear := 0.0
			for tri: Vector3i in tris:
				a_ear += absf((ring[tri.y] - ring[tri.x]).cross(ring[tri.z] - ring[tri.x])) * 0.5
			var a_cut := 0.0
			for k: int in range(0, idx.size(), 3):
				a_cut += absf((ring[idx[k + 1]] - ring[idx[k]]).cross(ring[idx[k + 2]] - ring[idx[k]])) * 0.5
			area_gap_max = maxf(area_gap_max, absf(a_ear - a_cut))
			t0 = Time.get_ticks_usec()
			var faces := PackedVector3Array()
			_world._queue_prism_faces(faces, ring)
			faces_ms += _since(t0)
	print("BREAKDOWN name=water.ring_vertices n=%d total=%d sizes=%s" % [
			sizes.size(), vert_total, sizes])
	print("BREAKDOWN name=water.earclip_gdscript ms=%.1f" % ear_ms)
	print("BREAKDOWN name=water.earcut_cpp ms=%.1f" % earcut_ms)
	print("BREAKDOWN name=water.area_gap_max_m2 m2=%.6f" % area_gap_max)
	print("BREAKDOWN name=water.prism_faces ms=%.1f" % faces_ms)
	_timed("water.dry_corridors", _world._build_dry_corridors)
	var ribbon_ms := 0.0
	var miter_ms := 0.0
	var segs := 0
	for entry: Dictionary in AmesDataPack.water():
		if str(entry.get("kind", "")) != "creek":
			continue
		var width := float(entry.get("width_m", 6.0))
		var t0 := Time.get_ticks_usec()
		var mitered: Array = AmesBaker._mitered_segments(entry.get("centerlines", []), width)
		miter_ms += _since(t0)
		t0 = Time.get_ticks_usec()
		var faces := PackedVector3Array()
		for seg: Array in mitered:
			_world._queue_ribbon_faces(faces, seg[2], seg[3], width)
			segs += 1
		ribbon_ms += _since(t0)
	print("BREAKDOWN name=water.creek_miter ms=%.1f segs=%d" % [miter_ms, segs])
	print("BREAKDOWN name=water.creek_ribbon_faces ms=%.1f" % ribbon_ms)
	## Where the rest of the slice goes: each body's shape upload (the BVH the
	## physics server builds from the faces) and its nodes entering the tree.
	var shape_ms := 0.0
	var tree_ms := 0.0
	var tris_total := 0
	var shapes_root := Node3D.new()
	shapes_root.name = "ProbeWaterShapes"
	_world.add_child(shapes_root)
	for entry: Dictionary in AmesDataPack.water():
		var kind := str(entry.get("kind", ""))
		var faces := PackedVector3Array()
		if kind in ["lake", "river"] and entry.has("polygon"):
			for ring: PackedVector2Array in AmesBaker._split_rings(
					AmesBaker._pack_points(entry.get("polygon", []))):
				_world._queue_prism_faces(faces, ring)
		elif kind == "creek":
			for seg: Array in AmesBaker._mitered_segments(
					entry.get("centerlines", []), float(entry.get("width_m", 6.0))):
				_world._queue_ribbon_faces(faces, seg[2], seg[3], float(entry.get("width_m", 6.0)))
		tris_total += faces.size() / 3
		var t0 := Time.get_ticks_usec()
		var concave := ConcavePolygonShape3D.new()
		concave.backface_collision = true
		concave.data = faces
		shape_ms += _since(t0)
		t0 = Time.get_ticks_usec()
		var area := Area3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = concave
		area.add_child(shape)
		shapes_root.add_child(area)
		tree_ms += _since(t0)
	print("BREAKDOWN name=water.shape_upload ms=%.1f tris=%d" % [shape_ms, tris_total])
	print("BREAKDOWN name=water.nodes_enter_tree ms=%.1f" % tree_ms)
	shapes_root.queue_free()
	## The slice run again warm, then a stage-by-stage mirror of `_build_water`
	## (its own order, its own calls) — where a warm slice's time goes.
	_timed("slice_0_water_rerun", _world.generate_step_finish_slice.bind(0))
	_water_stages()


## `_build_water`'s steps with one timer per stage. Re-registers the same
## bodies over the same hash state, so the world reads as it did.
func _water_stages() -> void:
	var stages := {"pack_split": 0.0, "faces": 0.0, "register": 0.0,
			"edges": 0.0, "nodes": 0.0}
	_world._water_bodies = []
	_world._water_ring_cells = {}
	_world._water_seg_cells = {}
	var root := Node3D.new()
	root.name = "ProbeWaterStages"
	_world.add_child(root)
	for entry: Dictionary in AmesDataPack.water():
		var kind := str(entry.get("kind", ""))
		var body: Dictionary = {
			"name": str(entry.get("name", "")), "kind": kind,
			"rings": [], "ring_slabs": [], "edges": PackedVector2Array(), "segs": [],
		}
		var edges := PackedVector2Array()
		var faces := PackedVector3Array()
		if kind in ["lake", "river"] and entry.has("polygon"):
			var t0 := Time.get_ticks_usec()
			var rings: Array[PackedVector2Array] = AmesBaker._split_rings(
					AmesBaker._pack_points(entry.get("polygon", [])))
			stages["pack_split"] += _since(t0)
			(body["rings"] as Array).append_array(rings)
			for ri: int in rings.size():
				var ring: PackedVector2Array = rings[ri]
				(body["ring_slabs"] as Array).append(AmesWorld._slab_edges(ring))
				t0 = Time.get_ticks_usec()
				_world._queue_prism_faces(faces, ring)
				stages["faces"] += _since(t0)
				t0 = Time.get_ticks_usec()
				_world._register_ring(_world._water_bodies.size(), ri, ring)
				stages["register"] += _since(t0)
				t0 = Time.get_ticks_usec()
				for i: int in ring.size():
					edges.append(ring[i])
					edges.append(ring[(i + 1) % ring.size()])
				stages["edges"] += _since(t0)
		elif kind == "creek":
			var width := float(entry.get("width_m", 6.0))
			body["half_width"] = width * 0.5
			var t0 := Time.get_ticks_usec()
			var mitered: Array = AmesBaker._mitered_segments(entry.get("centerlines", []), width)
			stages["pack_split"] += _since(t0)
			for seg: Array in mitered:
				var a: Vector2 = seg[2]
				var b: Vector2 = seg[3]
				t0 = Time.get_ticks_usec()
				_world._queue_ribbon_faces(faces, a, b, width)
				stages["faces"] += _since(t0)
				t0 = Time.get_ticks_usec()
				_world._register_seg(_world._water_bodies.size(), a, b, width * 0.5)
				stages["register"] += _since(t0)
				t0 = Time.get_ticks_usec()
				(body["segs"] as Array).append([a.x, a.y, b.x, b.y])
				var n := Vector2(-(b.y - a.y), b.x - a.x) \
						/ maxf(a.distance_to(b), 0.001) * (width * 0.5)
				edges.append_array(PackedVector2Array([a + n, b + n, a - n, b - n]))
				stages["edges"] += _since(t0)
		body["edges"] = edges
		if faces.is_empty():
			continue
		var t1 := Time.get_ticks_usec()
		var area := Area3D.new()
		area.collision_layer = AmesWorld.WATER_LAYER
		area.collision_mask = AmesWorld.PLAYER_LAYER
		area.monitorable = false
		var shape := CollisionShape3D.new()
		var concave := ConcavePolygonShape3D.new()
		concave.backface_collision = true
		concave.data = faces
		shape.shape = concave
		area.add_child(shape)
		root.add_child(area)
		stages["nodes"] += _since(t1)
		_world._water_bodies.append(body)
	for stage: String in stages:
		print("BREAKDOWN name=water.stage_%s ms=%.1f" % [stage, stages[stage]])
	root.queue_free()
	## The mirror is a copy that can drift from `_build_water`; hand the
	## world's water state back to the real builder before anything reads it.
	_world._build_water()


## --- survival (slice 1) ------------------------------------------------------


func _survival() -> void:
	_timed("slice_1_survival", _world.generate_step_finish_slice.bind(1))
	## The internals in `_build_survival`'s own order, each layer's spot yield.
	_world.bread_spots.clear()
	_world.bread_spot_kinds.clear()
	_world.cafe_spots.clear()
	_world.boot_bread_spots.clear()
	_rings_anchor()
	_rings_streets()
	_rings_creeks()
	_rings_parks()
	_rings_shore()
	_timed("survival.roof_spots", _world._append_roof_spots)
	_timed("survival.field_lattice", _world._add_field_lattice)
	_timed("survival.cafe_tables", _world._add_cafe_tables)
	var candidates := _count_candidates()
	print("BREAKDOWN name=survival.candidates n=%d kept=%d" % [
			candidates, _world.bread_spots.size()])
	_boot_order()
	_sample_ground_costs()


func _rings_anchor() -> void:
	var n0 := _world.bread_spots.size()
	var lake: PackedVector2Array = _world._lake_ring()
	var lb := AmesWorld._ring_bounds(lake)
	_timed("survival.rings_anchor_streets", func() -> void:
		for street: Dictionary in AmesDataPack.streets():
			if ANCHOR_NAMES.has(str(street.get("name", ""))):
				_world._add_line_ring(street.get("points", []),
						AmesWorld.ANCHOR_RING_STEP, AmesWorld.ANCHOR_RING_OFFSET, lake, lb["lo"], lb["hi"]))
	print("BREAKDOWN name=survival.rings_anchor_streets.yield n=%d" % [
			_world.bread_spots.size() - n0])


func _rings_streets() -> void:
	var n0 := _world.bread_spots.size()
	var lake: PackedVector2Array = _world._lake_ring()
	var lb := AmesWorld._ring_bounds(lake)
	_timed("survival.rings_other_streets", func() -> void:
		for street: Dictionary in AmesDataPack.streets():
			var street_name := str(street.get("name", ""))
			if street_name.is_empty() or ANCHOR_NAMES.has(street_name):
				continue
			_world._add_line_ring(street.get("points", []),
					AmesWorld.STREET_RING_STEP, AmesWorld.ANCHOR_RING_OFFSET, lake, lb["lo"], lb["hi"]))
	print("BREAKDOWN name=survival.rings_other_streets.yield n=%d" % [
			_world.bread_spots.size() - n0])


func _rings_creeks() -> void:
	var n0 := _world.bread_spots.size()
	var lake: PackedVector2Array = _world._lake_ring()
	var lb := AmesWorld._ring_bounds(lake)
	_timed("survival.rings_creeks", func() -> void:
		for water: Dictionary in AmesDataPack.water():
			if str(water.get("kind", "")) != "creek":
				continue
			for centerline: Variant in water.get("centerlines", []):
				var pts: Array = (centerline as Dictionary).get("points", []) \
						if centerline is Dictionary else centerline
				_world._add_line_ring(pts, AmesWorld.CREEK_RING_STEP,
						AmesWorld.CREEK_RING_OFFSET, lake, lb["lo"], lb["hi"]))
	print("BREAKDOWN name=survival.rings_creeks.yield n=%d" % [
			_world.bread_spots.size() - n0])


func _rings_parks() -> void:
	var n0 := _world.bread_spots.size()
	_timed("survival.rings_parks", func() -> void:
		for park: Dictionary in AmesDataPack.parks():
			if AmesWorld.PINNED_PARKS.has(str(park.get("name", ""))):
				_world._add_polygon_grid(park.get("polygon", []), AmesWorld.PARK_GRID_STEP))
	print("BREAKDOWN name=survival.rings_parks.yield n=%d" % [
			_world.bread_spots.size() - n0])


func _rings_shore() -> void:
	var n0 := _world.bread_spots.size()
	_timed("survival.rings_shore", func() -> void:
		for water: Dictionary in AmesDataPack.water():
			if str(water.get("kind", "")) not in ["lake", "river"] \
					or not water.has("polygon"):
				continue
			_world._add_water_shore_rings(AmesBaker._split_rings(
					AmesBaker._pack_points(water.get("polygon", [])))))
	print("BREAKDOWN name=survival.rings_shore.yield n=%d" % [
			_world.bread_spots.size() - n0])


## The candidate count every ground layer offers `_add_ground_spot` (kept and
## rejected alike) — the same walks the layers run, counted only.
func _count_candidates() -> int:
	var lake: PackedVector2Array = _world._lake_ring()
	var n := 0
	for street: Dictionary in AmesDataPack.streets():
		var street_name := str(street.get("name", ""))
		if street_name.is_empty():
			continue
		var pts: Array = street.get("points", [])
		var step: float = AmesWorld.ANCHOR_RING_STEP \
				if ANCHOR_NAMES.has(street_name) else AmesWorld.STREET_RING_STEP
		for i: int in range(pts.size() - 1):
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var seg := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1]))
			var length := seg.length()
			if length < 0.001:
				continue
			var normal := Vector2(-seg.y, seg.x) / length
			var count := maxi(int(round(length / step)), 1)
			for k: int in count + 1:
				var t := float(k) / float(count)
				var side := 1.0 if k % 2 == 0 else -1.0
				if not _world._in_polygon(float(a[0]) + seg.x * t + normal.x * side * AmesWorld.ANCHOR_RING_OFFSET,
						float(a[1]) + seg.y * t + normal.y * side * AmesWorld.ANCHOR_RING_OFFSET, lake):
					n += 1
	for water: Dictionary in AmesDataPack.water():
		if str(water.get("kind", "")) != "creek":
			continue
		for centerline: Variant in water.get("centerlines", []):
			var pts: Array = (centerline as Dictionary).get("points", []) \
					if centerline is Dictionary else centerline
			for i: int in range(pts.size() - 1):
				var a: Array = pts[i]
				var b: Array = pts[i + 1]
				var seg := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1]))
				var length := seg.length()
				if length < 0.001:
					continue
				var normal := Vector2(-seg.y, seg.x) / length
				var count := maxi(int(round(length / AmesWorld.CREEK_RING_STEP)), 1)
				for k: int in count + 1:
					var t := float(k) / float(count)
					var side := 1.0 if k % 2 == 0 else -1.0
					if not _world._in_polygon(float(a[0]) + seg.x * t + normal.x * side * AmesWorld.CREEK_RING_OFFSET,
							float(a[1]) + seg.y * t + normal.y * side * AmesWorld.CREEK_RING_OFFSET, lake):
						n += 1
	for park: Dictionary in AmesDataPack.parks():
		if not AmesWorld.PINNED_PARKS.has(str(park.get("name", ""))):
			continue
		var poly: Array = park.get("polygon", [])
		if poly.size() < 3:
			continue
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Variant in poly:
			lo = lo.min(Vector2(float((q as Array)[0]), float((q as Array)[1])))
			hi = hi.max(Vector2(float((q as Array)[0]), float((q as Array)[1])))
		var step := AmesWorld.PARK_GRID_STEP
		var x := ceilf(lo.x / step) * step
		while x <= hi.x:
			var z := ceilf(lo.y / step) * step
			while z <= hi.y:
				if _world._in_polygon(x, z, poly):
					n += 1
				z += step
			x += step
	for water: Dictionary in AmesDataPack.water():
		if str(water.get("kind", "")) not in ["lake", "river"] or not water.has("polygon"):
			continue
		for ring: PackedVector2Array in AmesBaker._split_rings(
				AmesBaker._pack_points(water.get("polygon", []))):
			n += ring.size()
	var bbox: Array = AmesDataPack.meta().get("core_bbox_wsen", [])
	if bbox.size() >= 4:
		var west := AmesDataPack.wgs84_to_local(float(bbox[0]), float(bbox[3])).x
		var east := AmesDataPack.wgs84_to_local(float(bbox[2]), float(bbox[3])).x
		var north := AmesDataPack.wgs84_to_local(float(bbox[2]), float(bbox[3])).z
		var south := AmesDataPack.wgs84_to_local(float(bbox[2]), float(bbox[1])).z
		var x := (ceilf(west / AmesWorld.FIELD_LATTICE_STEP) - 1.0) * AmesWorld.FIELD_LATTICE_STEP
		while x <= east + AmesWorld.FIELD_LATTICE_STEP:
			var z := (ceilf(north / AmesWorld.FIELD_LATTICE_STEP) - 1.0) * AmesWorld.FIELD_LATTICE_STEP
			while z <= south + AmesWorld.FIELD_LATTICE_STEP:
				if not _world._in_polygon(x, z, lake):
					n += 1
				z += AmesWorld.FIELD_LATTICE_STEP
			x += AmesWorld.FIELD_LATTICE_STEP
	return n


## The boot ring's selection over the ground spots: the shipped way (a full
## `sort_custom`), then the same answer by a bounded top-K pass.
func _boot_order() -> void:
	var spawn_local := Vector3(0.0, _world.spawn_drop_height, 0.0)
	for poi: Dictionary in AmesDataPack.landmarks():
		if str(poi.get("id", "")) == AmesWorld.CAMPANILE_POI_ID:
			var pos: Array = poi.get("position", [0.0, 0.0])
			spawn_local = Vector3(float(pos[0]) + AmesWorld.SPAWN_CAMPANILE_OFFSET_X, 0.0, float(pos[1]))
			break
	var ground_order: Array[int] = []
	for i: int in _world.bread_spots.size():
		if _world.bread_spot_kinds[i] == City.BreadKind.GROUND:
			ground_order.append(i)
	var sorted: Array[int] = []
	var t0 := Time.get_ticks_usec()
	sorted = ground_order.duplicate()
	sorted.sort_custom(func(a: int, b: int) -> bool:
		var da := (_world.bread_spots[a].x - spawn_local.x) * (_world.bread_spots[a].x - spawn_local.x) \
				+ (_world.bread_spots[a].z - spawn_local.z) * (_world.bread_spots[a].z - spawn_local.z)
		var db := (_world.bread_spots[b].x - spawn_local.x) * (_world.bread_spots[b].x - spawn_local.x) \
				+ (_world.bread_spots[b].z - spawn_local.z) * (_world.bread_spots[b].z - spawn_local.z)
		if da != db:
			return da < db
		return a < b)
	var sort_ms := _since(t0)
	var live: Array[int] = []
	for i: int in _world.boot_bread_spots:
		live.append(i)
	print("BREAKDOWN name=survival.boot_sort ms=%.1f ground=%d same_as_build=%s" % [
			sort_ms, sorted.size(), str(sorted.slice(0, live.size()) == live)])


## The per-call cost of `_add_ground_spot`'s three queries over a spread of
## the spots it kept — which query the ground guard's time goes to.
func _sample_ground_costs() -> void:
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var stride := maxi(_world.bread_spots.size() / SAMPLE_POINTS, 1)
	for i: int in range(0, _world.bread_spots.size(), stride):
		xs.append(_world.bread_spots[i].x)
		zs.append(_world.bread_spots[i].z)
	var t0 := Time.get_ticks_usec()
	for i: int in xs.size():
		_world.ground_height(_world.to_global(Vector3(xs[i], 0.0, zs[i])))
	var ground_us := _since(t0) * 1000.0 / xs.size()
	t0 = Time.get_ticks_usec()
	for i: int in xs.size():
		_world.water_body_at(Vector2(xs[i], zs[i]))
	var water_us := _since(t0) * 1000.0 / xs.size()
	t0 = Time.get_ticks_usec()
	for i: int in xs.size():
		_world.is_dry_corridor(Vector2(xs[i], zs[i]))
	var dry_us := _since(t0) * 1000.0 / xs.size()
	t0 = Time.get_ticks_usec()
	for i: int in xs.size():
		_world.to_global(Vector3(xs[i], 0.0, zs[i]))
	var xf_us := _since(t0) * 1000.0 / xs.size()
	print("BREAKDOWN name=survival.per_call_us ground=%.2f water=%.2f dry=%.2f to_global=%.2f n=%d" % [
			ground_us, water_us, dry_us, xf_us, xs.size()])
	## `ground_height` step by step over the same points — where its time goes.
	var gs := PackedVector3Array()
	for i: int in xs.size():
		gs.append(_world.to_global(Vector3(xs[i], 0.0, zs[i])))
	t0 = Time.get_ticks_usec()
	for g: Vector3 in gs:
		_world.to_local(g)
	var a_us := _since(t0) * 1000.0 / gs.size()
	t0 = Time.get_ticks_usec()
	for g: Vector3 in gs:
		_world._tile_of_local(_world.to_local(g))
	var b_us := _since(t0) * 1000.0 / gs.size()
	t0 = Time.get_ticks_usec()
	for g: Vector3 in gs:
		_world._chunks.get(_world._tile_of_local(_world.to_local(g)))
	var c_us := _since(t0) * 1000.0 / gs.size()
	var rec: Variant = _world._chunks.get(_world._tile_of_local(_world.to_local(gs[0])))
	var d_us := -1.0
	if rec is Dictionary:
		t0 = Time.get_ticks_usec()
		for g: Vector3 in gs:
			var loc := _world.to_local(g)
			_world._ground_cell(rec, Vector2i(floori(loc.x / AmesWorld.GROUND_GRID_CELL), floori(loc.z / AmesWorld.GROUND_GRID_CELL)))
		d_us = _since(t0) * 1000.0 / gs.size()
	print("BREAKDOWN name=survival.ground_steps_us to_local=%.2f +tile=%.2f +chunk_get=%.2f cell_lookup(other_record)=%.2f" % [
			a_us, b_us, c_us, d_us])
	## The largest half-extent among all filed ground boxes — the cell index
	## files a box under every 32 m cell its extent touches, so this bounds
	## one box's cell count.
	var max_half := 0.0
	var boxes_total := 0
	var records_total := 0
	for record: Variant in _world._chunks.values():
		if not (record is Dictionary):
			continue
		var rec_boxes: PackedFloat32Array = (record as Dictionary).get("ground", PackedFloat32Array())
		records_total += 1
		for i: int in range(0, rec_boxes.size(), AmesWorld.GROUND_STRIDE):
			boxes_total += 1
			max_half = maxf(max_half, maxf(rec_boxes[i + 2], rec_boxes[i + 3]))
	print("BREAKDOWN name=survival.ground_boxes records=%d boxes=%d max_half_extent_m=%.1f max_cells_per_box=%d" % [
			records_total, boxes_total, max_half,
			(ceili(2.0 * max_half / AmesWorld.GROUND_GRID_CELL) + 1)
					* (ceili(2.0 * max_half / AmesWorld.GROUND_GRID_CELL) + 1)])


## --- parking (slice 4) -------------------------------------------------------


func _parking() -> void:
	_timed("slice_4_parking", _world.generate_step_finish_slice.bind(4))
	var parking: AmesParking = _world.parking
	if parking == null:
		print("BREAKDOWN name=parking.missing")
		return
	var graph: AmesTrafficGraph = _world.traffic_graph
	var runs := graph.run_count()
	var t0 := Time.get_ticks_usec()
	for r: int in runs:
		parking._run_aabb(graph, r)
	print("BREAKDOWN name=parking.run_aabb_all_runs ms=%.1f runs=%d" % [_since(t0), runs])
	t0 = Time.get_ticks_usec()
	var cands := 0
	for lot: AmesParking.Lot in parking.lots:
		cands += (parking._street_candidates(lot) as Array).size()
	print("BREAKDOWN name=parking.street_candidates_all_lots ms=%.1f lots=%d candidates=%d" % [
			_since(t0), parking.lots.size(), cands])
	t0 = Time.get_ticks_usec()
	var stalls := 0
	var raw_total := 0
	for lot: AmesParking.Lot in parking.lots:
		raw_total += lot.stalls_raw
		var near: Array = parking._street_candidates(lot)
		for xf: Transform3D in lot.stalls + lot.gaps:
			parking._guarded_stall(xf.origin.x, xf.origin.z, near)
			stalls += 1
	print("BREAKDOWN name=parking.guard_kept_stalls ms=%.1f stalls=%d raw_candidates=%d segments=%d" % [
			_since(t0), stalls, raw_total, cands])
	_world._district_ctx = {}
	_timed("parking.district_context_build", func() -> void: AmesBaker._build_context())
	t0 = Time.get_ticks_usec()
	for lot: AmesParking.Lot in parking.lots:
		_world.district_at(_world.to_global(Vector3(lot.center.x, 0.0, lot.center.y)))
	print("BREAKDOWN name=parking.district_per_lot ms=%.1f" % _since(t0))
	t0 = Time.get_ticks_usec()
	AmesParking.new(_world, graph)
	print("BREAKDOWN name=parking.derivation_rerun ms=%.1f" % _since(t0))
	_parking_stages(AmesParking.new(_world, graph))
	## The world's half: the queues, the two bucketed families, the colliders.
	t0 = Time.get_ticks_usec()
	var bodies: Array[Transform3D] = []
	var cabins: Array[Transform3D] = []
	for lot: AmesParking.Lot in parking.lots:
		for xf: Transform3D in lot.stalls:
			bodies.append(xf * Transform3D(
					Basis.from_scale(AmesParking.DRESS_BODY_SIZE),
					Vector3(0.0, AmesParking.DRESS_BODY_CY, 0.0)))
			cabins.append(xf * Transform3D(
					Basis.from_scale(AmesParking.DRESS_CABIN_SIZE),
					Vector3(0.0, AmesParking.DRESS_CABIN_CY, 0.0)))
	print("BREAKDOWN name=parking.queues ms=%.1f cars=%d" % [_since(t0), bodies.size()])
	var root := Node3D.new()
	root.name = "ProbeParking"
	_world.add_child(root)
	t0 = Time.get_ticks_usec()
	_world._spawn_bucketed_family(root, "LotBodies", bodies, Color.WHITE,
			AmesWorld.PARKING_CELL, AmesWorld.PARKING_RANGE, Car.BODY_PALETTE)
	_world._spawn_bucketed_family(root, "LotCabins", cabins, Color.WHITE,
			AmesWorld.PARKING_CELL, AmesWorld.PARKING_RANGE, Car.BODY_PALETTE)
	print("BREAKDOWN name=parking.families ms=%.1f nodes=%d" % [_since(t0), root.get_child_count()])
	var before := Performance.get_monitor(Performance.OBJECT_COUNT)
	t0 = Time.get_ticks_usec()
	_world._build_lot_car_colliders(root)
	## (T-294) The shapes read off the physics server; no CollisionShape3D
	## node stands under a lot body any more.
	var shapes := 0
	var shape_nodes := 0
	for lot_body: Node in root.get_children():
		if not (lot_body is StaticBody3D):
			continue
		shapes += PhysicsServer3D.body_get_shape_count((lot_body as StaticBody3D).get_rid())
		shape_nodes += lot_body.get_child_count()
	print("BREAKDOWN name=parking.colliders ms=%.1f server_shapes=%d shape_nodes=%d nodes_added=%d" % [
			_since(t0), shapes, shape_nodes,
			Performance.get_monitor(Performance.OBJECT_COUNT) - before])
	root.queue_free()


## --- helpers -----------------------------------------------------------------


## `_dress_lots`' cost per stage, each re-run on a throwaway parking object
## with its inputs reset first, so the re-run builds what the real one did.
func _parking_stages(p: AmesParking) -> void:
	var walk_ms := 0.0
	var lattice := 0
	var in_poly := 0
	var t0 := Time.get_ticks_usec()
	for lot: AmesParking.Lot in p.lots:
		lattice += int((lot.aabb.size.x if lot.aabb.size.x < lot.aabb.size.y else lot.aabb.size.y) / 12.5 + 1.0) \
				* int((lot.aabb.size.y if lot.aabb.size.x < lot.aabb.size.y else lot.aabb.size.x) / 2.6 + 1.0)
		in_poly += lot.stalls_raw
		p._stalls_for(lot)
	walk_ms = _since(t0)
	print("BREAKDOWN name=parking.stage_stalls_for_all_lots ms=%.1f in_polygon=%d lattice~=%d" % [
			walk_ms, in_poly, lattice])
	var lake := p._lake
	p._lake = PackedVector2Array()
	t0 = Time.get_ticks_usec()
	p._build_lake()
	var lake_ms := _since(t0)
	p._lake = lake
	var rail := p._rail_segs
	var buckets := p._rail_buckets
	p._rail_segs = PackedVector2Array()
	p._rail_buckets = {}
	t0 = Time.get_ticks_usec()
	p._build_rail_segs()
	var rail_ms := _since(t0)
	p._rail_segs = rail
	p._rail_buckets = buckets
	var boxes := p._run_boxes
	var streets := p._street_buckets
	p._run_boxes = []
	p._street_buckets = {}
	t0 = Time.get_ticks_usec()
	p._run_aabb(p._graph, 0)
	var runs_ms := _since(t0)
	p._run_boxes = boxes
	p._street_buckets = streets
	var curb := p._curb_runs
	p._curb_runs = {}
	t0 = Time.get_ticks_usec()
	p._mark_curb_runs()
	var curb_ms := _since(t0)
	p._curb_runs = curb
	t0 = Time.get_ticks_usec()
	p._depot_rects()
	var depot_ms := _since(t0)
	print("BREAKDOWN name=parking.stage_build ms lake=%.1f rail=%.1f run_boxes=%.1f curb_mark=%.1f depot_rects=%.1f" % [
			lake_ms, rail_ms, runs_ms, curb_ms, depot_ms])


func _since(t0_usec: int) -> float:
	return (Time.get_ticks_usec() - t0_usec) / 1000.0


## Runs `fn`, prints its wall time under `label`, returns what it returned.
func _timed(label: String, fn: Callable) -> Variant:
	var t0 := Time.get_ticks_usec()
	var out: Variant = fn.call()
	print("BREAKDOWN name=%s ms=%.1f" % [label, _since(t0)])
	return out
