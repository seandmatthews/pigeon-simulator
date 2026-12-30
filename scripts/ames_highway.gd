class_name AmesHighway
extends RefCounted
## (T-309) US 30 and the Duff interchange — SCENERY, built once at boot off the
## pack's `highway` layer (`AmesDataPack.highway()`).
##
## What it draws, every line on the OSM centreline the distiller kept:
## - the two roadways and every ramp as pale concrete with white edge lines
##   and dashed white lane lines, at grade except over a bridge;
## - the grass median between the two roadways: one quad from each roadway's
##   inner edge to its partner's, so it never bridges the gap between the two
##   decks over Duff;
## - an embankment under every raised stretch (a grass verge, then a slope to
##   the plate at 1.5:1), so the highway never floats;
## - the bridges: a deck slab, two concrete parapets, an abutment and two wing
##   walls at each end, piers under the low water crossings;
## - the interchange's canopy, handed to the world to plant through the bake's
##   own tree law.
##
## What it does NOT do: carry traffic, join the graph, touch a street, a
## chunk or the bake. The decks are solid on the world layer (the bird lands
## on them) and nothing it builds stands in a roadway under a bridge.
##
## How it is built — the cheapest pattern the town already has:
## - ways that connect end to start are walked as ONE chain (the baker's own
##   creek law), so every joint is mitered and the lane line runs unbroken
##   across the OSM way boundaries;
## - the surface is ONE vertex-coloured ArrayMesh per 256 m tile on the shared
##   ground material (the T-186 lot-flat pattern), bucketed so the frustum
##   culls it tile by tile;
## - the bridge structures are one LandmarkKit mesh on the shared landmark
##   material: every face clockwise seen from outside, the kit's own law;
## - the colliders ride the kit's solids: box shapes on the world body the
##   caller passes, plus one convex hull per raised piece of embankment.
## Colours are ordinary sRGB hex values, handed to the shared materials as
## authored — the materials convert them.

## Tile edge for the surface meshes (AmesBaker.CHUNK_SIZE, restated so the
## builder reads alone).
const TILE_M := 256.0

# --- heights, widths, grades: ESTIMATES -------------------------------------
# OSM carries none of these. Each is read off the USGS aerial or off standard
# practice and marked here so nothing downstream mistakes it for a survey.

## The at-grade surface: 1 cm over the bake's street-ribbon tops (0.09) and
## under its lane-dash tops (0.11). Where a ramp's mouth overlaps a street
## ribbon the highway wins the depth test by the ground shader's own stack
## bias (it is higher), never by a z-fight; the street's own dashes stay.
const SURFACE_Y := 0.10
## A bridge over a street: the soffit this far over the roadway (estimate —
## arterial bridges clear 5 to 6 m; the Duff decks read about 6 m).
const ROAD_CLEARANCE_M := 6.0
## A bridge over a creek or the river: the soffit this far over the bed
## (estimate — a low water crossing).
const LOW_CLEARANCE_M := 1.2
## Deck slab thickness (estimate: a slab on prestressed girders).
const DECK_SLAB_M := 0.6
## The slab's drawn top sits this far under the surface strips, which are the
## road: the slab's top face is not drawn at all, so nothing is coplanar.
const DECK_SEAT_M := 0.02
## The embankment: the road holds deck height over the bridge, then falls to
## grade over this approach length (estimate: about 8 % on the Duff decks).
const APPROACH_M := 80.0
## A flat grass verge this wide past the pavement before the slope (estimate).
const VERGE_M := 2.5
## Slope: horizontal metres per vertical metre (estimate, 1.5:1).
const EMB_SLOPE := 1.5
## A ramp that runs beside an embankment rises with it: the lift fades to
## nothing over this far beyond the verge (estimate).
const FADE_M := 20.0
## Below this lift a piece is at grade: no verge, no slope, no hull.
const LIFT_MIN := 0.05
## The toe of every slope: just over the plate's visual top.
const TOE_Y := 0.02
## Ramp pieces are this long at most, so an edge eases into a merge smoothly.
const STEP_M := 10.0
## A roadway bends only at its own points and lifts only at the cuts
## `_breaks` makes, so its pieces can be longer.
const STEP_MAIN_M := 40.0

## Cross-section from the LEFT pavement edge (the median side): inside
## shoulder, edge line, lanes, edge line, outside shoulder (the remainder).
## Lane 3.6 m and the shoulders (estimate). The line is 0.4 m: real paint is
## 0.15 m, widened to the town's own lane-dash hint (AmesBaker.MARK_WIDTH) so
## it survives the air read; the dash is the town's 3 m in 9 (the US 10 ft in
## 30 ft lane line).
const LANE_W := 3.6
const LINE_W := 0.4
const SHOULDER_IN_M := 1.7
const STRIP_PAVE := 0
const STRIP_LINE := 1
const STRIP_DASH := 2

## Parapet height and thickness (estimate — a concrete traffic rail).
const PARAPET_H := 1.1
const PARAPET_T := 0.5
## Abutment and pier walls (estimate).
const ABUTMENT_M := 2.5
const PIER_T := 1.2
## A ramp's corner this far past a neighbouring road's edge is pulled onto the
## edge, so a merge is one pavement with no overlap and no gap.
const SNAP_M := 5.0
## Two roadways this far apart or closer share a median.
const MEDIAN_MAX_M := 30.0
## A ramp's paint stops this far inside a street's edge: its mouth is the
## street's pavement, and the street's own lines rule there.
const MOUTH_CLEAR_M := 1.0
## The spatial index's cell for nearest-line queries (bigger than every reach).
const CELL_M := 64.0
## The nine cells a query reads, the centre first then the near ones: an
## early best hit lets the rest be skipped by a box test.
const CELL_ORDER: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
]

const MAINLINE: Array[String] = ["motorway", "trunk"]
const LINK: Array[String] = ["motorway_link", "trunk_link"]

## Colours as authored (sRGB).
const COLOR_LINE := Color("#EDEBE4") ## Worn white paint.
const COLOR_MEDIAN := Color("#6E8B3E") ## Mown median grass (aerial estimate).
const COLOR_DECK := Color("#8E8B86") ## Deck slab sides and soffit (estimate).
const COLOR_PARAPET := Color("#B9B6B0") ## Concrete parapet (aerial estimate).
const COLOR_ABUTMENT := Color("#A8A499") ## Weathered abutment and pier walls (estimate).

## One bridge span: a straight segment of an OSM way tagged bridge.
class Span:
	var a := Vector2.ZERO ## First node.
	var b := Vector2.ZERO ## Second node.
	var dir := Vector2.RIGHT ## Unit a → b (the travel direction).
	var n := Vector2.UP ## Left normal of `dir` (the median side of a oneway roadway).
	var length := 0.0
	var half := 0.0 ## Half the pavement width.
	var lift := 0.0 ## Surface height over SURFACE_Y.
	var over_road := false ## A street passes under it.
	var id := ""

## OSM ways that connect end to start, walked as one road.
class Chain:
	var pts := PackedVector2Array()
	var entry_of := PackedInt32Array() ## Per segment: the way it belongs to.
	var link := false

## One drawn sub-segment of a chain, flattened for the emit pass.
class Piece:
	var p0 := Vector2.ZERO ## Centreline ends.
	var p1 := Vector2.ZERO
	var n := Vector2.UP ## Left normal.
	var y0 := 0.0 ## Surface heights at p0 / p1.
	var y1 := 0.0
	var s0 := 0.0 ## Chainage at p0 / p1 (the dash phase).
	var s1 := 0.0
	var width := 0.0
	var ei := -1 ## The way (index into `_entries`).
	var ci := -1 ## The chain.
	var corners := PackedVector2Array() ## [l0, r0, l1, r1], after snapping.
	var snapped := PackedByteArray() ## Per corner: 1 where it was pulled onto a neighbour's edge.
	var plain := false ## Pavement only, no paint (inside a street's mouth).
	var span: Span = null ## Set when the piece lies on a bridge.

## One tile's triangle soup: position, normal and colour per vertex.
## (A small object rather than a Dictionary on purpose: a packed array read
## back out of a Dictionary is copy-on-write in GDScript, and appending to it
## would silently write into a throwaway copy.)
class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

var _entries: Array[Dictionary] = []
var _chains: Array[Chain] = []
var spans: Array[Span] = []
var pieces: Array[Piece] = []
var tops: Array[Dictionary] = [] ## Standing surfaces: {ring, lo, hi, top}.
var tree_records: Array[Dictionary] = [] ## The canopy, in the bake's tree format.
var surface_quads := 0
var median_quads := 0 ## The median strips painted (one per piece of the emitting roadway).
var snapped_corners := 0 ## Ramp corners pulled onto a neighbour's edge (the merges).
var tile_count := 0
var hull_count := 0

var _hulls: Array[PackedVector3Array] = [] ## One convex hull per raised piece.
var _seg_c := PackedInt32Array()
var _seg_a := PackedVector2Array()
var _seg_b := PackedVector2Array()
var _seg_n := PackedVector2Array()
var _grid: Dictionary = {} ## Vector2i cell -> Array of segment slots (an Array: it is appended in place).
var _street_grid: Dictionary = {} ## Vector2i cell -> Array of [a, b, half].
var _tiles: Dictionary = {} ## Vector2i tile -> Buf.
var _strip_tables: Dictionary = {} ## (width, lanes) -> that road's cross-section.


## Builds the whole highway under `root` from the pack layer, with its
## colliders on `body` (the caller's world-layer StaticBody3D). A pure
## function of the layer and the streets: no RNG, no time.
func build(layer: Dictionary, streets: Array, root: Node3D, body: StaticBody3D) -> void:
	for entry: Dictionary in layer.get("ways", []):
		_entries.append(entry)
	_read_chains()
	_index_streets(streets)
	_read_spans()
	_index_segments()
	for ci: int in _chains.size():
		if not _chains[ci].link:
			_walk(ci)
	for ci: int in _chains.size():
		if _chains[ci].link:
			_walk(ci)
	for piece: Piece in pieces:
		_emit_piece(piece)
	_emit_spans(root, body)
	_make_tiles(root)
	var points := PackedVector2Array()
	for p: Array in (layer.get("trees", {}) as Dictionary).get("points", []):
		points.append(Vector2(float(p[0]), float(p[1])))
	tree_records = _tree_records(points)


static func _is_link(entry: Dictionary) -> bool:
	return str(entry.get("class", "")) in LINK


static func _is_mainline(entry: Dictionary) -> bool:
	return str(entry.get("class", "")) in MAINLINE


## --- the chains -------------------------------------------------------------


## Ways whose end sits on another's start (same class and width) become one
## chain, walked forward; a way that connects at its start is hung on the
## front. Everything else is a chain of its own. The order is the pack's.
func _read_chains() -> void:
	var pts_of: Array[PackedVector2Array] = []
	for entry: Dictionary in _entries:
		var pts := PackedVector2Array()
		for p: Array in entry.get("points", []):
			pts.append(Vector2(float(p[0]), float(p[1])))
		pts_of.append(pts)
	var used: Array[bool] = []
	for _e: Dictionary in _entries:
		used.append(false)
	for start: int in _entries.size():
		if used[start]:
			continue
		var chain := Chain.new()
		used[start] = true
		chain.pts = pts_of[start].duplicate()
		chain.entry_of.resize(pts_of[start].size() - 1)
		chain.entry_of.fill(start)
		chain.link = _is_link(_entries[start])
		var joined := true
		while joined:
			joined = false
			for ej: int in _entries.size():
				if used[ej] or not _alike(start, ej):
					continue
				var tail := chain.pts[chain.pts.size() - 1]
				if pts_of[ej][0].distance_to(tail) < 0.01:
					for k: int in range(1, pts_of[ej].size()):
						chain.pts.append(pts_of[ej][k])
						chain.entry_of.append(ej)
				elif pts_of[ej][pts_of[ej].size() - 1].distance_to(chain.pts[0]) < 0.01:
					for k: int in range(pts_of[ej].size() - 2, -1, -1):
						chain.pts.insert(0, pts_of[ej][k])
						chain.entry_of.insert(0, ej)
				else:
					continue
				used[ej] = true
				joined = true
		_chains.append(chain)


func _alike(a: int, b: int) -> bool:
	var ea := _entries[a]
	var eb := _entries[b]
	return str(ea.get("class", "")) == str(eb.get("class", "")) \
			and is_equal_approx(float(ea.get("width_m", 0.0)), float(eb.get("width_m", 0.0)))


## --- the spans --------------------------------------------------------------


## Every bridged segment of the layer becomes a Span. A span over a pack
## street is a high deck; any other is a low water crossing.
func _read_spans() -> void:
	for chain: Chain in _chains:
		for si: int in range(chain.pts.size() - 1):
			var entry := _entries[chain.entry_of[si]]
			if not bool(entry.get("bridge", false)):
				continue
			var span := Span.new()
			span.a = chain.pts[si]
			span.b = chain.pts[si + 1]
			span.length = span.a.distance_to(span.b)
			if span.length < 0.1:
				continue
			span.dir = (span.b - span.a) / span.length
			span.n = Vector2(span.dir.y, -span.dir.x)
			span.half = float(entry.get("width_m", 13.0)) * 0.5
			span.id = str(entry.get("id", ""))
			span.over_road = _street_crosses(span)
			span.lift = (ROAD_CLEARANCE_M if span.over_road else LOW_CLEARANCE_M) + DECK_SLAB_M
			spans.append(span)


## TRUE when a pack street's centreline crosses the span between its nodes.
func _street_crosses(span: Span) -> bool:
	for key: Vector2i in _cells_between(span.a, span.b):
		for seg: Array in _street_grid.get(key, []):
			if Geometry2D.segment_intersects_segment(span.a, span.b, seg[0], seg[1]) != null:
				return true
	return false


## --- the spatial indexes ----------------------------------------------------


## Every cell a segment's bounding box touches.
static func _cells_between(a: Vector2, b: Vector2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cx: int in range(floori(minf(a.x, b.x) / CELL_M), floori(maxf(a.x, b.x) / CELL_M) + 1):
		for cz: int in range(floori(minf(a.y, b.y) / CELL_M), floori(maxf(a.y, b.y) / CELL_M) + 1):
			out.append(Vector2i(cx, cz))
	return out


func _index_segments() -> void:
	for ci: int in _chains.size():
		var pts := _chains[ci].pts
		for si: int in range(pts.size() - 1):
			var a := pts[si]
			var b := pts[si + 1]
			if a.distance_squared_to(b) < 1e-6:
				continue
			var k := _seg_a.size()
			_seg_c.append(ci)
			_seg_a.append(a)
			_seg_b.append(b)
			_seg_n.append(Vector2(b.y - a.y, -(b.x - a.x)).normalized())
			for key: Vector2i in _cells_between(a, b):
				if not _grid.has(key):
					_grid[key] = []
				(_grid[key] as Array).append(k)


func _index_streets(streets: Array) -> void:
	## (T-320) Cull pack streets to the highway corridor bbox + 2*CELL_M
	## margin: `_street_crosses` queries chain spans and `_in_street` reads a
	## 3x3 CELL_M neighbourhood around chain points/corners, so no query can
	## reach a segment outside this padded corridor.
	var lo_x := INF
	var hi_x := -INF
	var lo_z := INF
	var hi_z := -INF
	for chain: Chain in _chains:
		for p: Vector2 in chain.pts:
			lo_x = minf(lo_x, p.x)
			hi_x = maxf(hi_x, p.x)
			lo_z = minf(lo_z, p.y)
			hi_z = maxf(hi_z, p.y)
	if lo_x > hi_x:
		return
	var pad := CELL_M * 2.0
	lo_x -= pad
	hi_x += pad
	lo_z -= pad
	hi_z += pad
	for street: Dictionary in streets:
		var pts: Array = street.get("points", [])
		var half := float(street.get("width_m", 11.0)) * 0.5
		for i: int in range(pts.size() - 1):
			var ax := float(pts[i][0])
			var az := float(pts[i][1])
			var bx := float(pts[i + 1][0])
			var bz := float(pts[i + 1][1])
			if maxf(ax, bx) < lo_x or minf(ax, bx) > hi_x \
					or maxf(az, bz) < lo_z or minf(az, bz) > hi_z:
				continue
			var a := Vector2(ax, az)
			var b := Vector2(bx, bz)
			if a.distance_squared_to(b) < 1e-6:
				continue
			for key: Vector2i in _cells_between(a, b):
				if not _street_grid.has(key):
					_street_grid[key] = []
				(_street_grid[key] as Array).append([a, b, half])


## The nearest point of any OTHER chain to `p` (the roadways only when
## `roadways_only`): {c, k, q, t, dist}, or {}. `k` is the segment slot (its
## left normal is `_seg_n[k]`). The 3x3 cells round `p` cover every reach;
## the centre cell is read first and a cell whose box lies farther than the
## best hit so far is skipped, so most queries touch a handful of segments.
func _nearest(p: Vector2, skip_c: int, roadways_only: bool = false) -> Dictionary:
	var best := {}
	var best_d2 := INF
	var cc := Vector2i(floori(p.x / CELL_M), floori(p.y / CELL_M))
	for off: Vector2i in CELL_ORDER:
		var key := cc + off
		if not _grid.has(key) or _box_d2(p, key) >= best_d2:
			continue
		for k: int in _grid[key]:
			if _seg_c[k] == skip_c or (roadways_only and _chains[_seg_c[k]].link):
				continue
			var ab := _seg_b[k] - _seg_a[k]
			var t := clampf((p - _seg_a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var q := _seg_a[k] + ab * t
			var d2 := p.distance_squared_to(q)
			if d2 < best_d2:
				best_d2 = d2
				best = {"c": _seg_c[k], "k": k, "q": q, "t": t, "dist": sqrt(d2)}
	return best


## (T-281) Whether `p` lies within `reach` metres (at most a cell) of any
## highway or ramp centreline — nobody walks there.
func within(p: Vector2, reach: float) -> bool:
	var near := _nearest(p, -1)
	return not near.is_empty() and float(near["dist"]) < reach


## The squared distance from `p` to a cell's box (0 inside it).
static func _box_d2(p: Vector2, key: Vector2i) -> float:
	var dx := maxf(0.0, maxf(float(key.x) * CELL_M - p.x, p.x - (float(key.x) + 1.0) * CELL_M))
	var dz := maxf(0.0, maxf(float(key.y) * CELL_M - p.y, p.y - (float(key.y) + 1.0) * CELL_M))
	return dx * dx + dz * dz


## The nearest point of ONE chain to `p`, with that segment's left normal:
## {q, n, t}, or {} for a chain without a segment.
func _nearest_on(ci: int, p: Vector2) -> Dictionary:
	var best := {}
	var best_d2 := INF
	var pts := _chains[ci].pts
	for si: int in range(pts.size() - 1):
		var ab := pts[si + 1] - pts[si]
		if ab.length_squared() < 1e-6:
			continue
		var t := clampf((p - pts[si]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := pts[si] + ab * t
		var d2 := p.distance_squared_to(q)
		if d2 < best_d2:
			best_d2 = d2
			best = {"q": q, "n": Vector2(ab.y, -ab.x).normalized(), "t": t}
	return best


## TRUE when `p` lies within a street's pavement (plus the mouth clearance):
## a ramp there is inside the street's mouth. A cell whose box is farther
## than the widest street's reach holds nothing that can answer.
func _in_street(p: Vector2) -> bool:
	var cc := Vector2i(floori(p.x / CELL_M), floori(p.y / CELL_M))
	var reach := 10.0 + MOUTH_CLEAR_M ## Half the widest street in the pack.
	for off: Vector2i in CELL_ORDER:
		var key := cc + off
		if not _street_grid.has(key) or _box_d2(p, key) > reach * reach:
			continue
		for seg: Array in _street_grid[key]:
			var a: Vector2 = seg[0]
			var ab: Vector2 = seg[1] - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if p.distance_to(a + ab * t) < float(seg[2]) + MOUTH_CLEAR_M:
				return true
	return false


## Which side of chain `ci` a ramp piece leaves or joins on: +1 when the piece
## lies to the chain's left, -1 to its right — read where the piece sits
## farthest off the chain's centreline.
func _side_of(piece: Piece, ci: int) -> float:
	var worst := 0.0
	for probe: Vector2 in [piece.p0, (piece.p0 + piece.p1) * 0.5, piece.p1]:
		var hit := _nearest_on(ci, probe)
		if hit.is_empty():
			continue
		var off := (probe - (hit["q"] as Vector2)).dot(hit["n"])
		if absf(off) > absf(worst):
			worst = off
	return signf(worst)


## --- the walk ---------------------------------------------------------------


## How far the two segments meeting at `pts[j]` run past the joint so their
## rectangles' outer corners meet (AmesBaker's miter law, restated): half the
## width times the half-angle tangent, held to half the shorter arm.
static func _reach(pts: PackedVector2Array, j: int, width: float) -> float:
	if j <= 0 or j >= pts.size() - 1:
		return 0.0
	var d_in := pts[j] - pts[j - 1]
	var d_out := pts[j + 1] - pts[j]
	if d_in.length_squared() < 1e-10 or d_out.length_squared() < 1e-10:
		return 0.0
	var turn := absf(d_in.normalized().angle_to(d_out.normalized()))
	if turn < deg_to_rad(1.0):
		return 0.0
	return minf(width * 0.5 * tan(turn * 0.5), minf(d_in.length(), d_out.length()) * 0.5)


## The parameters along a→b where the lift's shape turns: every `step`, the
## ends of every span and of every approach, and the lines where a span's
## lateral fade begins and ends. Sorted, deduplicated, 0 first and 1 last.
static func _breaks(a: Vector2, b: Vector2, span_list: Array[Span], step: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 1.0])
	var steps := maxi(1, ceili(a.distance_to(b) / step))
	for k: int in range(1, steps):
		out.append(float(k) / float(steps))
	var ab := b - a
	for span: Span in span_list:
		var d := a - span.a
		var a0 := d.dot(span.dir)
		var a1 := ab.dot(span.dir)
		if absf(a1) > 1e-9:
			for target: float in [0.0, span.length, -APPROACH_M, span.length + APPROACH_M]:
				var t := (target - a0) / a1
				if t > 1e-5 and t < 1.0 - 1e-5:
					out.append(t)
		var c0 := d.cross(span.dir)
		var c1 := ab.cross(span.dir)
		if absf(c1) > 1e-9:
			var top_half := span.half + VERGE_M
			for target: float in [top_half, -top_half, top_half + FADE_M, -(top_half + FADE_M)]:
				var t := (target - c0) / c1
				if t > 1e-5 and t < 1.0 - 1e-5:
					out.append(t)
	out.sort()
	var kept := PackedFloat32Array()
	for t: float in out:
		if kept.is_empty() or t - kept[kept.size() - 1] > 1e-4:
			kept.append(t)
	if kept[kept.size() - 1] < 1.0 - 1e-9:
		kept[kept.size() - 1] = 1.0 ## A cut within 1e-4 of the end is the end.
	return kept


## One chain → its pieces: every original segment mitered at its bends, cut
## at the lift's turning points, each cut lifted from the field.
func _walk(ci: int) -> void:
	var chain := _chains[ci]
	var pts := chain.pts
	var chain_len := 0.0
	for si: int in range(pts.size() - 1):
		var a := pts[si]
		var b := pts[si + 1]
		var seg_len := a.distance_to(b)
		if seg_len < 0.01:
			continue
		var entry := _entries[chain.entry_of[si]]
		var width := float(entry.get("width_m", 13.0))
		var half := width * 0.5
		var dir := (b - a) / seg_len
		var n := Vector2(dir.y, -dir.x)
		var ext_a := a - dir * _reach(pts, si, width)
		var ext_b := b + dir * _reach(pts, si + 1, width)
		var ext_len := ext_a.distance_to(ext_b)
		var cuts := _breaks(ext_a, ext_b, spans, STEP_M if chain.link else STEP_MAIN_M)
		for k: int in range(cuts.size() - 1):
			var piece := Piece.new()
			piece.p0 = ext_a.lerp(ext_b, cuts[k])
			piece.p1 = ext_a.lerp(ext_b, cuts[k + 1])
			if piece.p0.distance_squared_to(piece.p1) < 1e-6:
				continue
			piece.n = n
			piece.width = width
			piece.ei = chain.entry_of[si]
			piece.ci = ci
			piece.s0 = chain_len + cuts[k] * ext_len
			piece.s1 = chain_len + cuts[k + 1] * ext_len
			piece.y0 = SURFACE_Y + deck_lift(piece.p0)
			piece.y1 = SURFACE_Y + deck_lift(piece.p1)
			piece.corners = PackedVector2Array([
				piece.p0 + n * half, piece.p0 - n * half,
				piece.p1 + n * half, piece.p1 - n * half,
			])
			piece.snapped = PackedByteArray([0, 0, 0, 0])
			if chain.link:
				_snap(piece)
				piece.plain = _in_street(piece.p0) or _in_street(piece.p1)
			piece.span = span_at((piece.p0 + piece.p1) * 0.5)
			pieces.append(piece)
		chain_len += seg_len


## A ramp's corners that come within SNAP_M of another road's pavement are
## pulled onto that road's edge — its verge's edge where it is on an
## embankment — so the merge is one pavement: no overlap to fight, no gap.
## Only where the other road CONTINUES past the meeting: a ramp that ends on
## a through road always qualifies, but two pieces of one ramp never pull on
## each other (their chains are one road already).
func _snap(piece: Piece) -> void:
	var sides := {} ## other chain index -> which side of it this piece lies on
	for ci: int in 4:
		var c := piece.corners[ci]
		var hit := _nearest(c, piece.ci)
		if hit.is_empty():
			continue
		var other := _chains[int(hit["c"])]
		var target := float(_entries[other.entry_of[0]].get("width_m", 13.0)) * 0.5
		if not other.link and deck_lift(c) > LIFT_MIN:
			target += VERGE_M
		var q: Vector2 = hit["q"]
		var dist := float(hit["dist"])
		if dist >= target + SNAP_M:
			continue
		if float(hit["t"]) <= 0.001 or float(hit["t"]) >= 0.999:
			continue ## The other road stops here; nothing to merge into.
		var oc: int = hit["c"]
		if not sides.has(oc):
			sides[oc] = _side_of(piece, oc)
		var side: float = sides[oc]
		if side == 0.0:
			continue
		## The pull is continuous: full from the edge inward, easing to
		## nothing at SNAP_M past it, so a ramp's edge runs smooth into a
		## merge instead of stepping between one piece and the next.
		var pull := clampf((target + SNAP_M - dist) / SNAP_M, 0.0, 1.0)
		pull = pull * pull * (3.0 - 2.0 * pull)
		var goal: Vector2 = (hit["q"] as Vector2) + _seg_n[int(hit["k"])] * side * target
		piece.corners[ci] = c.lerp(goal, pull)
		if pull >= 0.999:
			piece.snapped[ci] = 1
			snapped_corners += 1


## The lift (height over the grade) at a point: the deck's over the span,
## falling to nothing over the approach beyond each end, and fading beside
## the verge so a ramp that runs along an embankment rises with it. The
## tallest span wins where two reach the same point.
func deck_lift(p: Vector2) -> float:
	var best := 0.0
	for span: Span in spans:
		var d := p - span.a
		var along := d.dot(span.dir)
		var beyond := maxf(0.0, maxf(-along, along - span.length))
		if beyond >= APPROACH_M:
			continue
		var top_half := span.half + VERGE_M
		var across := absf(d.cross(span.dir))
		if across >= top_half + FADE_M:
			continue
		var h := span.lift * (1.0 - beyond / APPROACH_M) \
				* (1.0 - clampf((across - top_half) / FADE_M, 0.0, 1.0))
		best = maxf(best, h)
	return best


## The span a point lies on (within the pavement and its verge), or null.
func span_at(p: Vector2) -> Span:
	for span: Span in spans:
		var d := p - span.a
		var along := d.dot(span.dir)
		if along < -0.01 or along > span.length + 0.01:
			continue
		if absf(d.cross(span.dir)) <= span.half + VERGE_M:
			return span
	return null


## --- the surface -----------------------------------------------------------


## The cross-section as [from, to, kind] fractions of the width, left to right.
func _strips(width: float, lanes: int) -> Array:
	var key := Vector2(width, lanes)
	if _strip_tables.has(key):
		return _strip_tables[key]
	var out := [[0.0, SHOULDER_IN_M / width, STRIP_PAVE]]
	var x := SHOULDER_IN_M
	out.append([x / width, (x + LINE_W) / width, STRIP_LINE])
	x += LINE_W
	for i: int in maxi(1, lanes):
		out.append([x / width, (x + LANE_W) / width, STRIP_PAVE])
		x += LANE_W
		if i < lanes - 1:
			out.append([x / width, (x + LINE_W) / width, STRIP_DASH])
			x += LINE_W
	out.append([x / width, (x + LINE_W) / width, STRIP_LINE])
	x += LINE_W
	if x < width:
		out.append([x / width, 1.0, STRIP_PAVE])
	_strip_tables[key] = out
	return out


func _emit_piece(piece: Piece) -> void:
	var entry := _entries[piece.ei]
	var lanes := 2 if _is_mainline(entry) else 1
	var pavement := AmesBaker.COLOR_ASPHALT
	for strip: Array in _strips(piece.width, lanes):
		var kind := int(strip[2])
		if piece.plain:
			kind = STRIP_PAVE
		if kind == STRIP_DASH:
			_emit_dashes(piece, float(strip[0]), float(strip[1]))
			continue
		var color := COLOR_LINE if kind == STRIP_LINE else pavement
		_quad([
			_at(piece.corners[0].lerp(piece.corners[1], strip[0]), piece.y0),
			_at(piece.corners[0].lerp(piece.corners[1], strip[1]), piece.y0),
			_at(piece.corners[2].lerp(piece.corners[3], strip[1]), piece.y1),
			_at(piece.corners[2].lerp(piece.corners[3], strip[0]), piece.y1),
		], color, Vector3.UP)
	_emit_embankment(piece)
	if _is_mainline(entry) and bool(entry.get("oneway", false)):
		_emit_median(piece)


## The lane line: 3 m of white every 9 m along the chainage. The gaps are
## drawn too (in the pavement colour), so the centre strip is cut into
## pieces and nothing lies on anything.
func _emit_dashes(piece: Piece, f0: float, f1: float) -> void:
	var run := piece.s1 - piece.s0
	var a0 := _at(piece.corners[0].lerp(piece.corners[1], f0), piece.y0)
	var b0 := _at(piece.corners[0].lerp(piece.corners[1], f1), piece.y0)
	var a1 := _at(piece.corners[2].lerp(piece.corners[3], f0), piece.y1)
	var b1 := _at(piece.corners[2].lerp(piece.corners[3], f1), piece.y1)
	var s := piece.s0
	while s < piece.s1 - 1e-4:
		var next := _next_boundary(s, piece.s1)
		var t0 := (s - piece.s0) / run
		var t1 := (next - piece.s0) / run
		var white := fposmod((s + next) * 0.5, AmesBaker.MARK_PERIOD) < AmesBaker.MARK_DASH
		_quad([
			a0.lerp(a1, t0), b0.lerp(b1, t0), b0.lerp(b1, t1), a0.lerp(a1, t1),
		], COLOR_LINE if white else AmesBaker.COLOR_ASPHALT, Vector3.UP)
		s = next


## The next dash or gap edge after `s`, never past `end`.
static func _next_boundary(s: float, end: float) -> float:
	var period := AmesBaker.MARK_PERIOD
	var dash := AmesBaker.MARK_DASH
	var m := fposmod(s, period)
	var to_period := period - m if m > 1e-6 else period
	var to_dash := dash - m if m < dash - 1e-6 else period + dash - m
	return minf(end, s + minf(to_period, to_dash))


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Every raised piece on an embankment wears a verge and a slope each side,
## measured from its (possibly snapped) corners. Where a ramp's corner was
## pulled onto a neighbour's verge edge, its verge lies over that verge and
## its slope inside that embankment: the same grass in the same place.
func _emit_embankment(piece: Piece) -> void:
	var lift0 := piece.y0 - SURFACE_Y
	var lift1 := piece.y1 - SURFACE_Y
	if piece.span != null or maxf(lift0, lift1) <= LIFT_MIN:
		return
	var grass := AmesBaker.DISTRICT_GROUND["residential"] as Color
	var hull := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var i0 := 1 if side < 0.0 else 0
		var i1 := 3 if side < 0.0 else 2
		var off := piece.n * side
		var c0 := piece.corners[i0]
		var c1 := piece.corners[i1]
		var v0 := c0 + off * VERGE_M
		var v1 := c1 + off * VERGE_M
		var t0 := v0 + off * (lift0 * EMB_SLOPE)
		var t1 := v1 + off * (lift1 * EMB_SLOPE)
		_quad([
			_at(c0, piece.y0), _at(c1, piece.y1), _at(v1, piece.y1), _at(v0, piece.y0),
		], grass, Vector3.UP)
		_quad([
			_at(v0, piece.y0), _at(v1, piece.y1), _at(t1, TOE_Y), _at(t0, TOE_Y),
		], grass, Vector3(off.x, 1.0, off.y))
		hull.append_array(PackedVector3Array([
			_at(v0, piece.y0), _at(v1, piece.y1), _at(t0, TOE_Y), _at(t1, TOE_Y),
		]))
	_hulls.append(hull)
	hull_count += 1


## The median: from this roadway's inner edge across to the nearest other
## mainline roadway's inner edge, emitted by whichever of the pair is the
## earlier chain, so each stretch is painted once. Never over a deck.
func _emit_median(piece: Piece) -> void:
	if piece.span != null:
		return
	var h0 := _nearest(piece.corners[0], piece.ci, true)
	var h1 := _nearest(piece.corners[2], piece.ci, true)
	if h0.is_empty() or h1.is_empty() or int(h0["c"]) != int(h1["c"]):
		return
	var oc: int = h0["c"]
	var other := _chains[oc]
	var other_entry := _entries[other.entry_of[0]]
	if other.link or not _is_mainline(other_entry) or not bool(other_entry.get("oneway", false)):
		return
	if piece.ci > oc:
		return ## The partner paints this stretch.
	for h: Dictionary in [h0, h1]:
		var q: Vector2 = h["q"]
		if float(h["dist"]) > MEDIAN_MAX_M or (q - piece.p0).dot(piece.n) <= 0.0:
			return ## Too far apart, or the partner is not on the median side.
		if span_at(q) != null:
			return ## The partner is on its deck here: the gap between the decks stays open.
	var phalf := float(other_entry.get("width_m", 13.0)) * 0.5
	var q0: Vector2 = h0["q"] + _seg_n[int(h0["k"])] * phalf
	var q1: Vector2 = h1["q"] + _seg_n[int(h1["k"])] * phalf
	_quad([
		_at(piece.corners[0], piece.y0), _at(piece.corners[2], piece.y1),
		_at(q1, SURFACE_Y + deck_lift(q1)), _at(q0, SURFACE_Y + deck_lift(q0)),
	], COLOR_MEDIAN, Vector3.UP)
	median_quads += 1


func _quad(c: Array, color: Color, out: Vector3) -> void:
	var mid: Vector3 = (c[0] + c[1] + c[2] + c[3]) * 0.25
	var tile := Vector2i(floori(mid.x / TILE_M), floori(mid.z / TILE_M))
	if not _tiles.has(tile):
		_tiles[tile] = Buf.new()
	var buf: Buf = _tiles[tile]
	_tri(buf, c[0], c[1], c[2], color, out)
	_tri(buf, c[0], c[2], c[3], color, out)


## One triangle, wound clockwise seen from `out` (Godot's front face), with
## its own unit face normal turned that way — the LandmarkKit law: a winding
## whose cross product points at `out` is turned round, one that already
## points away from it is the front and keeps its order.
static func _tri(buf: Buf, a: Vector3, b: Vector3, c: Vector3, color: Color,
		out: Vector3) -> void:
	var nrm := (b - a).cross(c - a)
	if nrm.length_squared() < 1e-10:
		return ## A collapsed side: a ramp nose pulled shut.
	if nrm.dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
	else:
		nrm = -nrm
	nrm = nrm.normalized()
	buf.v.push_back(a)
	buf.v.push_back(b)
	buf.v.push_back(c)
	for _i: int in 3:
		buf.n.push_back(nrm)
		buf.c.push_back(color)


## One vertex-coloured ArrayMesh per tile, at the tile's centre, on the shared
## ground material; flat layers cast no shadow.
func _make_tiles(root: Node3D) -> void:
	var tiles := Node3D.new()
	tiles.name = "Tiles"
	root.add_child(tiles)
	var keys: Array = _tiles.keys()
	keys.sort_custom(func(u: Vector2i, v: Vector2i) -> bool:
		return u.x < v.x or (u.x == v.x and u.y < v.y))
	for tile: Vector2i in keys:
		var buf: Buf = _tiles[tile]
		var verts := buf.v
		if verts.is_empty():
			continue ## Every quad in it collapsed (a ramp nose pulled shut).
		var centre := Vector3((float(tile.x) + 0.5) * TILE_M, 0.0, (float(tile.y) + 0.5) * TILE_M)
		surface_quads += verts.size() / 6
		var local := PackedVector3Array()
		local.resize(verts.size())
		for i: int in verts.size():
			local[i] = verts[i] - centre
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = local
		arrays[Mesh.ARRAY_NORMAL] = buf.n
		arrays[Mesh.ARRAY_COLOR] = buf.c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, AmesMaterials.ground())
		var node := MeshInstance3D.new()
		node.name = "Tile_%d_%d" % [tile.x, tile.y]
		node.mesh = mesh
		node.position = centre
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = AmesWorld.MOBILE_FLAT_RANGE_END if Game.is_mobile() else AmesWorld.FLAT_RANGE_END
		tiles.add_child(node)
		tile_count += 1


## --- the structures ---------------------------------------------------------


## The spans' structures on one LandmarkKit mesh, plus every embankment hull:
## the kit commits the lot — colliders onto `body`, standing surfaces into
## `tops` for the caller to file.
func _emit_spans(root: Node3D, body: StaticBody3D) -> void:
	var kit := LandmarkKit.new()
	kit.frame(Vector2.ZERO)
	for hull: PackedVector3Array in _hulls:
		_convex(kit, hull)
	for span: Span in spans:
		_emit_span(kit, span)
	kit.commit("Highway", root, Vector3.ZERO, body, null)
	var mobile := Game.is_mobile()
	var flat_end := AmesWorld.MOBILE_FLAT_RANGE_END if mobile else AmesWorld.FLAT_RANGE_END
	var hero_hw := root.get_node_or_null("HeroHighway")
	if hero_hw != null:
		for ch: Node in hero_hw.get_children():
			if ch is GeometryInstance3D:
				var gi := ch as GeometryInstance3D
				gi.visibility_range_end = flat_end + gi.get_aabb().size.length() * 0.5
				if mobile:
					gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for surface: Dictionary in kit.tops:
		var ring: PackedVector2Array = surface["ring"]
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for p: Vector2 in ring:
			lo = lo.min(p)
			hi = hi.max(p)
		tops.append({"ring": ring, "lo": lo, "hi": hi, "top": float(surface["top"])})


func _emit_span(kit: LandmarkKit, span: Span) -> void:
	var h := SURFACE_Y + span.lift ## The road over the deck.
	var slab_top := h - DECK_SEAT_M
	var soffit := slab_top - DECK_SLAB_M
	var yaw := rad_to_deg(atan2(-span.dir.y, span.dir.x))
	var deck_half := span.half + PARAPET_T
	var centre := (span.a + span.b) * 0.5
	var left := span.n * deck_half
	var right := -span.n * deck_half
	var n3 := Vector3(span.n.x, 0.0, span.n.y)
	var d3 := Vector3(span.dir.x, 0.0, span.dir.y)
	## The slab: both sides, the soffit and both ends. No top face — the
	## surface strips are the top, and two coplanar tops would fight.
	kit.quad([_at(span.a + left, soffit), _at(span.b + left, soffit),
			_at(span.b + left, slab_top), _at(span.a + left, slab_top)], n3 * 0.01, COLOR_DECK)
	kit.quad([_at(span.a + right, soffit), _at(span.b + right, soffit),
			_at(span.b + right, slab_top), _at(span.a + right, slab_top)], -n3 * 0.01, COLOR_DECK)
	kit.quad([_at(span.a + left, soffit), _at(span.a + right, soffit),
			_at(span.b + right, soffit), _at(span.b + left, soffit)], Vector3.DOWN * 0.01, COLOR_DECK)
	kit.quad([_at(span.a + left, soffit), _at(span.a + right, soffit),
			_at(span.a + right, slab_top), _at(span.a + left, slab_top)], -d3 * 0.01, COLOR_DECK)
	kit.quad([_at(span.b + left, soffit), _at(span.b + right, soffit),
			_at(span.b + right, slab_top), _at(span.b + left, slab_top)], d3 * 0.01, COLOR_DECK)
	## The deck is solid up to the road surface, and the bird stands there.
	_solid(kit, Vector3(centre.x, soffit, centre.y),
			Vector3(span.length, h - soffit, deck_half * 2.0), yaw)
	kit.tops.append({"ring": PackedVector2Array([span.a + left, span.b + left,
			span.b + right, span.a + right]), "top": h})
	## The parapets stand on the slab's edge: solid, and landable on top.
	for side: Vector2 in [span.n, -span.n]:
		var c := centre + side * (span.half + PARAPET_T * 0.5)
		kit.box(Vector3(c.x, slab_top, c.y), Vector3(span.length, PARAPET_H, PARAPET_T),
				COLOR_PARAPET, yaw, true)
	## An abutment under each end and a wing wall each side closing the
	## embankment behind it.
	for end: int in 2:
		var e := span.a if end == 0 else span.b
		var inward := span.dir if end == 0 else -span.dir
		var ac := e + inward * (ABUTMENT_M * 0.5)
		_solid_box(kit, Vector3(ac.x, 0.0, ac.y), Vector3(ABUTMENT_M, soffit, deck_half * 2.0),
				COLOR_ABUTMENT, yaw)
		var out := Vector3(-inward.x, 0.0, -inward.y)
		for side: Vector2 in [span.n, -span.n]:
			var top_in := e + side * deck_half
			var top_out := e + side * (span.half + VERGE_M)
			var toe := top_out + side * (span.lift * EMB_SLOPE)
			kit.quad([_at(top_in, slab_top), _at(top_out, h), _at(toe, TOE_Y), _at(top_in, TOE_Y)],
					out * 0.01, COLOR_ABUTMENT)
	## Piers under a low crossing only: the span over a street has none, so
	## nothing stands in the roadway beneath it.
	if not span.over_road:
		for f: float in [1.0 / 3.0, 2.0 / 3.0]:
			var c := span.a + span.dir * span.length * f
			_solid_box(kit, Vector3(c.x, 0.0, c.y), Vector3(PIER_T, soffit, span.half),
					COLOR_ABUTMENT, yaw)


## A drawn box with a collider but no standing surface (an abutment, a pier).
static func _solid_box(kit: LandmarkKit, base: Vector3, size: Vector3, color: Color,
		yaw: float) -> void:
	kit.box(base, size, color, yaw, false)
	_solid(kit, base, size, yaw)


## A box collider alone: the deck under the surface strips.
static func _solid(kit: LandmarkKit, base: Vector3, size: Vector3, yaw: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	kit.solids.append({"shape": shape, "xf": Transform3D(
			Basis(Vector3.UP, deg_to_rad(yaw)), base + Vector3.UP * size.y * 0.5)})


## One convex collider for a raised piece's embankment.
static func _convex(kit: LandmarkKit, points: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	kit.solids.append({"shape": shape, "xf": Transform3D.IDENTITY})


## --- the canopy -------------------------------------------------------------


## The pack's canopy points as tree records in the bake's own format, so the
## world plants them through the chunk canopy's law: oaks in the grove tint
## (a wood), the baker's own scale, yaw and tint bands off their own hash.
static func _tree_records(points: PackedVector2Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in points.size():
		var roll := hash("highway-tree/%d" % i)
		var tint := AmesBaker._tree_tint(true, roll)
		out.append({
			"t": AmesBaker.TREE_OAK,
			"p": [points[i].x, 0.0, points[i].y],
			"s": [AmesBaker._tree_scale(roll, 0), AmesBaker._tree_scale(roll, 1),
					AmesBaker._tree_scale(roll, 2)],
			"a": AmesBaker._frac01(roll, 3) * TAU,
			"c": [tint.r, tint.g, tint.b],
		})
	return out
