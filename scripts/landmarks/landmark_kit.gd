class_name LandmarkKit
extends RefCounted
## The builder every file in `scripts/landmarks/` draws with. A landmark calls
## the shape functions below in metres and in its OWN frame, and the kit turns
## that into two draw calls, the colliders, the surfaces the bird can stand on
## and the record the gates read.
##
## The frame: `frame(origin, yaw_deg)` puts (0, 0, 0) on the ground at `origin`
## (world x, z) and turns the landmark `yaw_deg` counter-clockwise seen from
## above. With no yaw, +X is east and -Z is north. Every `base` below is the
## middle of the shape's BOTTOM face; `size` is (width along x, height, depth
## along z). `turn` is a further yaw about that point, in degrees.
##
## Colours are ordinary hex values, as authored: the shared materials convert.
## `solid = false` leaves out the collider and the standing surface; use it for
## trim, glass set into a wall and anything thinner than 0.3 m.

const _BOX_FACES: Array[Vector3] = [
	Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD,
]

## What the kit has gathered, in world-local metres.
var walls: Array[Dictionary] = [] ## {xf, color, custom}: boxes drawn with windows.
var verts := PackedVector3Array() ## Everything else, one flat-shaded triangle soup.
var normals := PackedVector3Array()
var colors := PackedColorArray()
var solids: Array[Dictionary] = [] ## {shape, xf}
var tops: Array[Dictionary] = [] ## {ring, top}: standing surfaces.
var extrusions: Array[Dictionary] = [] ## {ring, low, top}: plans no convex shape records.
var parts: Array[Dictionary] = [] ## {name, lo, hi}: bounds of each call, for the gates.
var words: Array[String] = [] ## Every word the block letters drew, in draw order, for the gates.
var perch := Vector3.INF ## Where the roof crumb lies.

var _frame := Transform3D.IDENTITY


func frame(origin: Vector2, yaw_deg: float = 0.0) -> void:
	_frame = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)),
			Vector3(origin.x, 0.0, origin.y))


## A building block with real windows, storeys, trim and a flat roof.
## `style` is one of `AmesMaterials.STYLES`; "none" is a blank wall. `trim` and
## `roof` snap to the nearest of `AmesMaterials.TRIMS` / `ROOFS`.
func facade(base: Vector3, size: Vector3, wall: Color, style: String, storeys: int,
		trim: Color = Color("#E9E2D0"), roof: Color = Color("#A9A79F"),
		turn: float = 0.0, solid: bool = true) -> void:
	var xf := _place(base + Vector3.UP * size.y * 0.5, turn)
	walls.append({
		"xf": Transform3D(xf.basis * Basis.from_scale(size), xf.origin), "color": wall,
		"custom": AmesMaterials.facade_facts(size.y, storeys, style, trim, roof,
				fposmod(xf.origin.x * 0.137 + xf.origin.z * 0.071, 1.0)),
	})
	_finish_box("facade", xf, size, solid)


## A plain box: slabs, steps, signs, chimneys, posts.
func box(base: Vector3, size: Vector3, color: Color, turn: float = 0.0,
		solid: bool = true) -> void:
	var xf := _place(base + Vector3.UP * size.y * 0.5, turn)
	var half := size * 0.5
	for n: Vector3 in _BOX_FACES:
		var u := Vector3.UP if absf(n.y) < 0.5 else Vector3.RIGHT
		var v := n.cross(u)
		var c := n * half
		_quad(xf, c - u * half - v * half, c + u * half - v * half,
				c + u * half + v * half, c - u * half + v * half, n, color)
	_finish_box("box", xf, size, solid)


## A straight bar between two points: truss members, masts, railings, cables.
func beam(from: Vector3, to: Vector3, thickness: float, color: Color,
		solid: bool = false) -> void:
	var along := to - from
	if along.length() < 0.01:
		return
	var side := Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT
	var basis := _frame.basis * Basis.looking_at(along, side)
	var xf := Transform3D(basis, _frame * ((from + to) * 0.5))
	var size := Vector3(thickness, thickness, along.length())
	var half := size * 0.5
	for n: Vector3 in _BOX_FACES:
		var u := Vector3.UP if absf(n.y) < 0.5 else Vector3.RIGHT
		var v := n.cross(u)
		_quad(xf, n * half - u * half - v * half, n * half + u * half - v * half,
				n * half + u * half + v * half, n * half - u * half + v * half, n, color)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		solids.append({"shape": shape, "xf": xf})
	_note("beam", xf, size)


## A gable roof over a `size.x` by `size.z` plan, `size.y` tall, ridge along x.
## Turn it 90 for a ridge along z. `gable` colours the two triangular ends.
func gable(base: Vector3, size: Vector3, slope: Color, gable_end: Color,
		turn: float = 0.0, overhang: float = 0.4, solid: bool = true) -> void:
	var hx := size.x * 0.5 + overhang
	var hz := size.z * 0.5 + overhang
	hull(base, [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)],
			[Vector3(-hx, size.y, 0), Vector3(hx, size.y, 0), Vector3(hx, size.y, 0),
			Vector3(-hx, size.y, 0)], slope, slope, turn, solid, {1: gable_end, 3: gable_end})


## A hip roof: the ridge runs along x and is `ridge` long (0 = a pyramid).
## `top_depth` above 0 flattens the top into a deck, as on a mansard.
func hip(base: Vector3, size: Vector3, slope: Color, ridge: float = 0.0,
		turn: float = 0.0, overhang: float = 0.4, top_depth: float = 0.0,
		solid: bool = true) -> void:
	var hx := size.x * 0.5 + overhang
	var hz := size.z * 0.5 + overhang
	var rx := ridge * 0.5
	var rz := top_depth * 0.5
	hull(base, [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)],
			[Vector3(-rx, size.y, -rz), Vector3(rx, size.y, -rz), Vector3(rx, size.y, rz),
			Vector3(-rx, size.y, rz)], slope, slope, turn, solid)


## A convex solid between two rings of the same length (offsets from `base`,
## in order around the shape). Tapers, wedges, sloped sheds, splayed walls.
## `sides` recolours single walls by index: wall i stands on bottom[i]..[i+1].
func hull(base: Vector3, bottom: Array, top: Array, side: Color, cap: Color,
		turn: float = 0.0, solid: bool = true, sides: Dictionary = {}) -> void:
	var xf := _place(base, turn)
	var n := bottom.size()
	var middle := Vector3.ZERO
	for i: int in n:
		middle += (bottom[i] + top[i]) / (2.0 * n)
	for i: int in n:
		var j := (i + 1) % n
		var color: Color = sides.get(i, side)
		_tri(xf, bottom[i], bottom[j], top[j], middle, color)
		_tri(xf, bottom[i], top[j], top[i], middle, color)
	for i: int in range(1, n - 1):
		_tri(xf, top[0], top[i], top[i + 1], middle, cap)
		_tri(xf, bottom[0], bottom[i], bottom[i + 1], middle, side)
	var points := PackedVector3Array(bottom + top)
	if solid:
		_convex(xf, points)
		_stand(xf, points)
	_note_points("hull", xf, points)


## A round column, drum or cone (`top_radius` 0 = a spire).
func drum(base: Vector3, radius: float, top_radius: float, height: float, side: Color,
		cap: Color, segments: int = 20, solid: bool = true) -> void:
	var bottom: Array = []
	var top: Array = []
	for i: int in segments:
		var a := TAU * (float(i) + 0.5) / segments
		var dir := Vector3(sin(a), 0.0, cos(a))
		bottom.append(dir * radius)
		top.append(dir * top_radius + Vector3.UP * height)
	hull(base, bottom, top, side, cap, 0.0, solid)


## A dome or bulb cap: an ellipsoid's upper part, `height` tall on `radius`.
func dome(base: Vector3, radius: float, height: float, color: Color,
		segments: int = 20, rings: int = 5, solid: bool = true) -> void:
	var xf := _place(base, 0.0)
	var points := PackedVector3Array()
	var middle := Vector3.UP * height * 0.2
	for r: int in rings:
		var e0 := PI * 0.5 * r / rings
		var e1 := PI * 0.5 * (r + 1) / rings
		for i: int in segments:
			var a := TAU * i / segments
			var b := TAU * (i + 1) / segments
			var p00 := Vector3(sin(a) * cos(e0) * radius, sin(e0) * height, cos(a) * cos(e0) * radius)
			var p10 := Vector3(sin(b) * cos(e0) * radius, sin(e0) * height, cos(b) * cos(e0) * radius)
			var p01 := Vector3(sin(a) * cos(e1) * radius, sin(e1) * height, cos(a) * cos(e1) * radius)
			var p11 := Vector3(sin(b) * cos(e1) * radius, sin(e1) * height, cos(b) * cos(e1) * radius)
			_tri(xf, p00, p10, p11, middle, color)
			_tri(xf, p00, p11, p01, middle, color)
			points.append(p00)
	points.append(Vector3.UP * height)
	if solid:
		_convex(xf, points)
		_stand(xf, points)
	_note_points("dome", xf, points)


## A half-barrel vault, arch running along x: quonsets, bandshells, glasshouses.
## `thickness` above 0 leaves it hollow and open at both ends.
func vault(base: Vector3, size: Vector3, color: Color, end_color: Color,
		turn: float = 0.0, thickness: float = 0.0, segments: int = 14,
		solid: bool = true) -> void:
	var step := PI / segments
	for i: int in segments:
		var a := step * i
		var b := step * (i + 1)
		var outer := [Vector2(-cos(a) * size.z * 0.5, sin(a) * size.y),
				Vector2(-cos(b) * size.z * 0.5, sin(b) * size.y)]
		var inner := [Vector2.ZERO, Vector2.ZERO]
		if thickness > 0.0:
			inner = [Vector2(-cos(a) * (size.z * 0.5 - thickness), sin(a) * (size.y - thickness)),
					Vector2(-cos(b) * (size.z * 0.5 - thickness), sin(b) * (size.y - thickness))]
		var near_ring: Array = []
		var far_ring: Array = []
		for p: Vector2 in [outer[0], outer[1], inner[1], inner[0]]:
			near_ring.append(Vector3(-size.x * 0.5, p.y, p.x))
			far_ring.append(Vector3(size.x * 0.5, p.y, p.x))
		hull(base, near_ring, far_ring, end_color, end_color, turn, solid, {0: color, 2: color})


## An upright prism over any simple ring (offsets from `base`, x and z), for an
## outline no box fits. Walls are plain; use `facade` boxes where windows matter.
func extrude(base: Vector3, ring: PackedVector2Array, height: float, wall: Color,
		roof: Color, turn: float = 0.0, solid: bool = true) -> void:
	var xf := _place(base, turn)
	var up := Vector3.UP * height
	var points := PackedVector3Array()
	var first := verts.size()
	for i: int in ring.size():
		var a := Vector3(ring[i].x, 0.0, ring[i].y)
		var b := Vector3(ring[(i + 1) % ring.size()].x, 0.0, ring[(i + 1) % ring.size()].y)
		var out := (b - a).cross(Vector3.UP).normalized()
		var probe := (a + b) * 0.5 + out * 0.02
		if Geometry2D.is_point_in_polygon(Vector2(probe.x, probe.z), ring):
			out = -out
		_quad(xf, a, b, b + up, a + up, out, wall)
		points.append(a)
		points.append(a + up)
	var tris := Geometry2D.triangulate_polygon(ring)
	for i: int in range(0, tris.size(), 3):
		var a := ring[tris[i]]
		var b := ring[tris[i + 1]]
		var c := ring[tris[i + 2]]
		_face(xf, Vector3(a.x, height, a.y), Vector3(b.x, height, b.y),
				Vector3(c.x, height, c.y), Vector3.UP, roof)
	if solid:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(verts.slice(first))
		solids.append({"shape": shape, "xf": Transform3D.IDENTITY})
		var world_ring := PackedVector2Array()
		for p: Vector2 in ring:
			var w := xf * Vector3(p.x, height, p.y)
			world_ring.append(Vector2(w.x, w.z))
		tops.append({"ring": world_ring, "top": base.y + height})
		extrusions.append({"ring": world_ring, "low": base.y, "top": base.y + height})
	_note_points("extrude", xf, points)


## A flat patch lying on the ground: plazas, beds, ponds, sports floors.
## Raise `y` a centimetre or two per layer; the shared ground shader keeps
## stacked layers apart.
func patch(ring: PackedVector2Array, y: float, color: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(ring)
	for i: int in range(0, tris.size(), 3):
		_face(_frame, Vector3(ring[tris[i]].x, y, ring[tris[i]].y),
				Vector3(ring[tris[i + 1]].x, y, ring[tris[i + 1]].y),
				Vector3(ring[tris[i + 2]].x, y, ring[tris[i + 2]].y), Vector3.UP, color)


## A flat coloured panel standing `off` a surface, with its four edges: letters,
## stripes, screens. Its corner is `at` and it spans the vectors `u` and `v`.
func panel(at: Vector3, u: Vector3, v: Vector3, off: Vector3, color: Color) -> void:
	var a := at + off
	_quad(_frame, a, a + u, a + u + v, a + v, off, color)
	if off.length() > 0.1:
		for edge: Array in [[at, u, -v], [at + v, u, v], [at, v, -u], [at + u, v, u]]:
			var foot: Vector3 = edge[0]
			var along: Vector3 = edge[1]
			_quad(_frame, foot, foot + along, foot + along + off, foot + off, edge[2], color)


## One flat coloured four-sided face, lifted `off` the surface under it. Its lit
## side is the side `off` points to, or up when it is zero.
func quad(corners: Array, off: Vector3, color: Color) -> void:
	var out := off if off.length() > 0.001 else Vector3.UP
	_quad(_frame, corners[0] + off, corners[1] + off, corners[2] + off, corners[3] + off, out, color)


## A sloping surface the bird can stand on, filed as `steps` level strips. `low`
## and `high` are its lower and upper edges, each two points.
func slope(low: Array, high: Array, steps: int) -> void:
	for i: int in steps:
		var ring := PackedVector2Array()
		for corner: Array in [[0, i], [1, i], [1, i + 1], [0, i + 1]]:
			var p: Vector3 = _frame * (low[corner[0]] as Vector3).lerp(high[corner[0]],
					float(corner[1]) / steps)
			ring.append(Vector2(p.x, p.z))
		tops.append({"ring": ring, "top": lerpf(low[0].y, high[0].y, (i + 0.5) / steps)})


## Where the roof bread lies: a point the bird can stand on.
func crumb(at: Vector3) -> void:
	perch = _frame * at


## The bounds of everything built so far, world-local.
func bounds() -> AABB:
	var out := AABB()
	for i: int in parts.size():
		var part := AABB(parts[i]["lo"], parts[i]["hi"] - parts[i]["lo"])
		out = part if i == 0 else out.merge(part)
	return out


## The plan of every solid part a tree would grow through, as world-local rings:
## anything at least 1 m tall that starts below the crowns. Steps, plazas and
## bridge decks overhead are left out.
func trunk_blockers() -> Array[PackedVector2Array]:
	const LOWEST_TOP := 1.0
	const CROWN_LEVEL := 8.0
	var rings: Array[PackedVector2Array] = []
	for solid: Dictionary in solids:
		var points := PackedVector3Array()
		if solid["shape"] is BoxShape3D:
			var half: Vector3 = (solid["shape"] as BoxShape3D).size * 0.5
			for i: int in 8:
				points.append(half * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0))
		elif solid["shape"] is ConvexPolygonShape3D:
			points = (solid["shape"] as ConvexPolygonShape3D).points
		else:
			continue ## An extruded outline: its roof ring below is its plan.
		var plan := PackedVector2Array()
		var low := INF
		var high := -INF
		for p: Vector3 in points:
			var w: Vector3 = (solid["xf"] as Transform3D) * p
			plan.append(Vector2(w.x, w.z))
			low = minf(low, w.y)
			high = maxf(high, w.y)
		if high >= LOWEST_TOP and low < CROWN_LEVEL:
			rings.append(Geometry2D.convex_hull(plan))
	for part: Dictionary in extrusions:
		if part["top"] >= LOWEST_TOP and part["low"] < CROWN_LEVEL:
			rings.append(part["ring"])
	return rings


func _place(at: Vector3, turn: float) -> Transform3D:
	return _frame * Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)


## One triangle, wound on the face that looks along `out` (Godot's front face
## is clockwise seen from outside), whatever order the caller had.
func _face(xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, out: Vector3,
		color: Color) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return ## A collapsed side, such as a pyramid's ridge.
	if normal.dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
	else:
		normal = -normal
	normal = (xf.basis * normal).normalized()
	for p: Vector3 in [a, b, c]:
		verts.append(xf * p)
		normals.append(normal)
		colors.append(color)


func _tri(xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, middle: Vector3,
		color: Color) -> void:
	_face(xf, a, b, c, (a + b + c) / 3.0 - middle, color)


func _quad(xf: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		out: Vector3, color: Color) -> void:
	_face(xf, a, b, c, out, color)
	_face(xf, a, c, d, out, color)


func _finish_box(kind: String, xf: Transform3D, size: Vector3, solid: bool) -> void:
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		solids.append({"shape": shape, "xf": xf})
		var h := size * 0.5
		_stand(xf, PackedVector3Array([Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z),
				Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]))
	_note(kind, xf, size)


func _convex(xf: Transform3D, points: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	solids.append({"shape": shape, "xf": xf})


## Files the shape's highest level as a place to stand. A ridge or a point has
## no area there, so it files a 1 m wide strip instead.
func _stand(xf: Transform3D, points: PackedVector3Array) -> void:
	var top := -INF
	for p: Vector3 in points:
		top = maxf(top, p.y)
	var flat := PackedVector2Array()
	for p: Vector3 in points:
		if p.y > top - 0.02:
			var w := xf * p
			flat.append(Vector2(w.x, w.z))
	var ring := Geometry2D.convex_hull(flat)
	if ring.size() > 1 and ring[0].is_equal_approx(ring[ring.size() - 1]):
		ring.remove_at(ring.size() - 1)
	if ring.size() < 3:
		var a := flat[0]
		var b := flat[0]
		for p: Vector2 in flat:
			b = p if p.distance_to(a) > b.distance_to(a) else b
		var along := (b - a).normalized() if a.distance_to(b) > 0.1 else Vector2.RIGHT
		var side := along.orthogonal() * 0.5
		a -= along * 0.5
		b += along * 0.5
		ring = PackedVector2Array([a - side, b - side, b + side, a + side])
	tops.append({"ring": ring, "top": (xf * Vector3(0.0, top, 0.0)).y})


func _note(kind: String, xf: Transform3D, size: Vector3) -> void:
	var points := PackedVector3Array()
	for i: int in 8:
		points.append(Vector3(size.x * (0.5 if i & 1 else -0.5), size.y * (0.5 if i & 2 else -0.5),
				size.z * (0.5 if i & 4 else -0.5)))
	_note_points(kind, xf, points)


func _note_points(kind: String, xf: Transform3D, points: PackedVector3Array) -> void:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for p: Vector3 in points:
		lo = lo.min(xf * p)
		hi = hi.max(xf * p)
	parts.append({"name": kind, "lo": lo, "hi": hi})


## Mounts everything under `chunk_root`, whose origin is `center`. The world
## calls this; a landmark never does.
func commit(hero_name: String, chunk_root: Node3D, center: Vector3, body: StaticBody3D,
		facade_mesh: Mesh) -> void:
	var root := Node3D.new()
	root.name = "Hero%s" % hero_name
	chunk_root.add_child(root)
	if not verts.is_empty():
		var local := PackedVector3Array()
		local.resize(verts.size())
		for i: int in verts.size():
			local[i] = verts[i] - center
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = local
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, AmesMaterials.landmark())
		var node := MeshInstance3D.new()
		node.name = "Form"
		node.mesh = mesh
		root.add_child(node)
	if not walls.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = facade_mesh
		mm.instance_count = walls.size()
		var piece := facade_mesh.get_aabb()
		var box := AABB()
		for i: int in walls.size():
			var xf: Transform3D = walls[i]["xf"]
			var at := Transform3D(xf.basis, xf.origin - center)
			mm.set_instance_transform(i, at)
			box = at * piece if i == 0 else box.merge(at * piece)
			mm.set_instance_color(i, walls[i]["color"])
			mm.set_instance_custom_data(i, walls[i]["custom"])
		mm.custom_aabb = box
		var node := MultiMeshInstance3D.new()
		node.name = "Walls"
		node.multimesh = mm
		root.add_child(node)
	## (T-323) Attach landmark shapes directly via shape owners (no
	## CollisionShape3D node each; `body` keeps every Shape3D ref alive).
	for s: Dictionary in solids:
		var xf: Transform3D = s["xf"]
		var oid := body.create_shape_owner(body)
		body.shape_owner_set_transform(oid, Transform3D(xf.basis, xf.origin - center))
		body.shape_owner_add_shape(oid, s["shape"])
