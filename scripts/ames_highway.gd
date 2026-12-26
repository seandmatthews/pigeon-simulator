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
## Pieces this long at most, so the lift is read every few metres.
const STEP_M := 10.0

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
## A ramp's corner this far past a neighbouring way's edge is pulled onto the
## edge, so a merge is one pavement with no overlap and no gap.
const SNAP_M := 5.0
## Two roadways this far apart or closer share a median.
const MEDIAN_MAX_M := 30.0
## The spatial index's cell for nearest-way queries (bigger than every reach).
const CELL_M := 64.0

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

## One tile's triangle soup: position, normal and colour per vertex.
## (A small object rather than a Dictionary on purpose: a packed array read
## back out of a Dictionary is copy-on-write in GDScript, and appending to it
## would silently write into a throwaway copy.)
class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()


## One drawn sub-segment of a way, flattened for the emit pass.
class Piece:
	var p0 := Vector2.ZERO ## Centreline ends.
	var p1 := Vector2.ZERO
	var n := Vector2.UP ## Left normal.
	var y0 := 0.0 ## Surface heights at p0 / p1.
	var y1 := 0.0
	var s0 := 0.0 ## Chainage at p0 / p1 (the dash phase).
	var s1 := 0.0
	var width := 0.0
	var ei := -1 ## Index into `_entries`.
	var corners := PackedVector2Array() ## [l0, r0, l1, r1], after snapping.
	var snapped := PackedByteArray() ## Per corner: 1 where it was pulled onto a neighbour's edge.
	var span: Span = null ## Set when the piece lies on a bridge.

var _entries: Array[Dictionary] = []
var _pts: Array[PackedVector2Array] = []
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
var _seg_ei := PackedInt32Array()
var _seg_a := PackedVector2Array()
var _seg_b := PackedVector2Array()
var _seg_n := PackedVector2Array()
var _grid: Dictionary = {} ## Vector2i cell -> Array of segment slots (an Array: it is appended in place).
var _tiles: Dictionary = {} ## Vector2i tile -> Buf.


## Builds the whole highway under `root` from the pack layer, with its
## colliders on `body` (the caller's world-layer StaticBody3D). A pure
## function of the layer and the streets: no RNG, no time.
func build(layer: Dictionary, streets: Array, root: Node3D, body: StaticBody3D) -> void:
	for entry: Dictionary in layer.get("ways", []):
		_entries.append(entry)
		var pts := PackedVector2Array()
		for p: Array in entry.get("points", []):
			pts.append(Vector2(float(p[0]), float(p[1])))
		_pts.append(pts)
	_read_spans(streets)
	_index_segments()
	for ei: int in _entries.size():
		if not _is_link(_entries[ei]):
			_walk(ei)
	for ei: int in _entries.size():
		if _is_link(_entries[ei]):
			_walk(ei)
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


## --- the spans --------------------------------------------------------------


## Every bridged segment of the layer becomes a Span. A span over a pack
## street is a high deck; any other is a low water crossing.
func _read_spans(streets: Array) -> void:
	for ei: int in _entries.size():
		var entry := _entries[ei]
		if not bool(entry.get("bridge", false)):
			continue
		var pts := _pts[ei]
		for si: int in range(pts.size() - 1):
			var span := Span.new()
			span.a = pts[si]
			span.b = pts[si + 1]
			span.length = span.a.distance_to(span.b)
			if span.length < 0.1:
				continue
			span.dir = (span.b - span.a) / span.length
			span.n = Vector2(span.dir.y, -span.dir.x)
			span.half = float(entry.get("width_m", 13.0)) * 0.5
			span.id = str(entry.get("id", ""))
			span.over_road = _street_crosses(span, streets)
			span.lift = (ROAD_CLEARANCE_M if span.over_road else LOW_CLEARANCE_M) + DECK_SLAB_M
			spans.append(span)


## TRUE when a pack street's centreline crosses the span between its nodes.
static func _street_crosses(span: Span, streets: Array) -> bool:
	for street: Dictionary in streets:
		var pts: Array = street.get("points", [])
		for i: int in range(pts.size() - 1):
			var c := Vector2(float(pts[i][0]), float(pts[i][1]))
			var d := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			if Geometry2D.segment_intersects_segment(span.a, span.b, c, d) != null:
				return true
	return false


## The lift (height over the grade) at a point: the deck's over the span,
## falling to nothing over the approach beyond each end, and fading beside
## the verge so a ramp that runs along an embankment rises with it. The
## tallest span wins where two reach the same point.
func lift_at(p: Vector2) -> float:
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


## --- the spatial index ------------------------------------------------------


func _index_segments() -> void:
	for ei: int in _entries.size():
		var pts := _pts[ei]
		for si: int in range(pts.size() - 1):
			var a := pts[si]
			var b := pts[si + 1]
			if a.distance_squared_to(b) < 1e-6:
				continue
			_seg_ei.append(ei)
			_seg_a.append(a)
			_seg_b.append(b)
			_seg_n.append(Vector2(b.y - a.y, -(b.x - a.x)).normalized())
			for cx: int in range(floori(minf(a.x, b.x) / CELL_M), floori(maxf(a.x, b.x) / CELL_M) + 1):
				for cz: int in range(floori(minf(a.y, b.y) / CELL_M), floori(maxf(a.y, b.y) / CELL_M) + 1):
					var key := Vector2i(cx, cz)
					if not _grid.has(key):
						_grid[key] = []
					(_grid[key] as Array).append(_seg_a.size() - 1)


## The nearest point of any OTHER way to `p`: {ei, k, q, t, dist}, or {}.
## `k` is the segment slot (its left normal is `_seg_n[k]`).
func _nearest(p: Vector2, skip_ei: int) -> Dictionary:
	var best := {}
	var best_d2 := INF
	var cc := Vector2i(floori(p.x / CELL_M), floori(p.y / CELL_M))
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			var key := Vector2i(cc.x + dx, cc.y + dz)
			if not _grid.has(key):
				continue
			for k: int in _grid[key]:
				if _seg_ei[k] == skip_ei:
					continue
				var ab := _seg_b[k] - _seg_a[k]
				var t := clampf((p - _seg_a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var q := _seg_a[k] + ab * t
				var d2 := p.distance_squared_to(q)
				if d2 < best_d2:
					best_d2 = d2
					best = {"ei": _seg_ei[k], "k": k, "q": q, "t": t, "dist": sqrt(d2)}
	return best


## The nearest point of ONE way to `p`, with that segment's left normal:
## {q, n, t}, or {} for a way without a segment.
func _nearest_on(ei: int, p: Vector2) -> Dictionary:
	var best := {}
	var best_d2 := INF
	var pts := _pts[ei]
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


## Which side of way `ei` a ramp piece leaves or joins on: +1 when the piece
## lies to the way's left, -1 to its right — read where the piece sits
## farthest off the way's centreline.
func _side_of(piece: Piece, ei: int) -> float:
	var worst := 0.0
	for probe: Vector2 in [piece.p0, (piece.p0 + piece.p1) * 0.5, piece.p1]:
		var hit := _nearest_on(ei, probe)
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


## The parameters along a→b where the lift's shape turns: every STEP_M, the
## ends of every span and of every approach, and the lines where a span's
## lateral fade begins and ends. Sorted, deduplicated, 0 first and 1 last.
static func _breaks(a: Vector2, b: Vector2, span_list: Array[Span]) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 1.0])
	var steps := maxi(1, ceili(a.distance_to(b) / STEP_M))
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


## One way → its pieces: every original segment mitered at its real bends,
## cut at the lift's turning points, each cut lifted from the field.
func _walk(ei: int) -> void:
	var entry := _entries[ei]
	var pts := _pts[ei]
	var width := float(entry.get("width_m", 13.0))
	var half := width * 0.5
	var snap := _is_link(entry)
	var chain := 0.0
	for i: int in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg_len := a.distance_to(b)
		if seg_len < 0.01:
			continue
		var dir := (b - a) / seg_len
		var n := Vector2(dir.y, -dir.x)
		var ext_a := a - dir * _reach(pts, i, width)
		var ext_b := b + dir * _reach(pts, i + 1, width)
		var ext_len := ext_a.distance_to(ext_b)
		var cuts := _breaks(ext_a, ext_b, spans)
		for k: int in range(cuts.size() - 1):
			var piece := Piece.new()
			piece.p0 = ext_a.lerp(ext_b, cuts[k])
			piece.p1 = ext_a.lerp(ext_b, cuts[k + 1])
			if piece.p0.distance_squared_to(piece.p1) < 1e-6:
				continue
			piece.n = n
			piece.width = width
			piece.ei = ei
			piece.s0 = chain + cuts[k] * ext_len
			piece.s1 = chain + cuts[k + 1] * ext_len
			piece.y0 = SURFACE_Y + lift_at(piece.p0)
			piece.y1 = SURFACE_Y + lift_at(piece.p1)
			piece.corners = PackedVector2Array([
				piece.p0 + n * half, piece.p0 - n * half,
				piece.p1 + n * half, piece.p1 - n * half,
			])
			piece.snapped = PackedByteArray([0, 0, 0, 0])
			if snap:
				_snap(piece)
			piece.span = span_at((piece.p0 + piece.p1) * 0.5)
			pieces.append(piece)
		chain += seg_len


## A ramp's corners that come within SNAP_M of another way's pavement are
## pulled onto that way's edge — its verge's edge where the way is on an
## embankment — so the merge is one pavement: no overlap to fight, no gap.
## Only where the other way continues past the meeting (a ramp whose own line
## ends on the other way always qualifies).
func _snap(piece: Piece) -> void:
	var sides := {} ## other way index -> which side of it this piece lies on
	var mine := _pts[piece.ei]
	for ci: int in 4:
		var c := piece.corners[ci]
		var hit := _nearest(c, piece.ei)
		if hit.is_empty():
			continue
		var ei: int = hit["ei"]
		var q: Vector2 = hit["q"]
		var other := _entries[ei]
		var target := float(other.get("width_m", 13.0)) * 0.5
		if not _is_link(other) and lift_at(c) > LIFT_MIN:
			target += VERGE_M
		if float(hit["dist"]) >= target + SNAP_M:
			continue
		var ends_here := q.distance_to(mine[0]) < 0.6 or q.distance_to(mine[mine.size() - 1]) < 0.6
		if not ends_here and (float(hit["t"]) <= 0.001 or float(hit["t"]) >= 0.999):
			continue ## The other way stops here; this one passes on.
		if not sides.has(ei):
			sides[ei] = _side_of(piece, ei)
		var side: float = sides[ei]
		if side == 0.0:
			continue
		piece.corners[ci] = q + _seg_n[hit["k"]] * side * target
		piece.snapped[ci] = 1
		snapped_corners += 1


## --- the surface -----------------------------------------------------------


## The cross-section as [from, to, kind] fractions of the width, left to right.
static func _strips(width: float, lanes: int) -> Array:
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
	return out


func _emit_piece(piece: Piece) -> void:
	var entry := _entries[piece.ei]
	var lanes := 2 if _is_mainline(entry) else 1
	var pavement := AmesBaker.COLOR_ASPHALT
	for strip: Array in _strips(piece.width, lanes):
		if int(strip[2]) == STRIP_DASH:
			_emit_dashes(piece, float(strip[0]), float(strip[1]))
			continue
		var color := COLOR_LINE if int(strip[2]) == STRIP_LINE else pavement
		_quad([
			_at(piece.corners[0].lerp(piece.corners[1], strip[0]), piece.y0),
			_at(piece.corners[0].lerp(piece.corners[1], strip[1]), piece.y0),
			_at(piece.corners[2].lerp(piece.corners[3], strip[1]), piece.y1),
			_at(piece.corners[2].lerp(piece.corners[3], strip[0]), piece.y1),
		], color, Vector3.UP)
	_emit_embankment(piece)
	if _is_mainline(entry) and bool(entry.get("oneway", false)):
		_emit_median(piece)


## The lane line: 3 m of white every 9 m along the piece's chainage. The
## gaps are drawn too (in the pavement colour), so the centre strip is cut
## into pieces and nothing lies on anything.
func _emit_dashes(piece: Piece, f0: float, f1: float) -> void:
	var span := piece.s1 - piece.s0
	var a0 := _at(piece.corners[0].lerp(piece.corners[1], f0), piece.y0)
	var b0 := _at(piece.corners[0].lerp(piece.corners[1], f1), piece.y0)
	var a1 := _at(piece.corners[2].lerp(piece.corners[3], f0), piece.y1)
	var b1 := _at(piece.corners[2].lerp(piece.corners[3], f1), piece.y1)
	var s := piece.s0
	while s < piece.s1 - 1e-4:
		var next := _next_boundary(s, piece.s1)
		var t0 := (s - piece.s0) / span
		var t1 := (next - piece.s0) / span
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
## mainline roadway's inner edge, emitted by whichever of the pair has the
## smaller id, so each stretch is painted once. Never over a deck.
func _emit_median(piece: Piece) -> void:
	if piece.span != null:
		return
	var h0 := _nearest(piece.corners[0], piece.ei)
	var h1 := _nearest(piece.corners[2], piece.ei)
	if h0.is_empty() or h1.is_empty() or int(h0["ei"]) != int(h1["ei"]):
		return
	var other := _entries[int(h0["ei"])]
	if not _is_mainline(other) or not bool(other.get("oneway", false)):
		return
	if str(_entries[piece.ei].get("id", "")) >= str(other.get("id", "")):
		return ## The partner paints this stretch.
	for h: Dictionary in [h0, h1]:
		var q: Vector2 = h["q"]
		if float(h["dist"]) > MEDIAN_MAX_M or (q - piece.p0).dot(piece.n) <= 0.0:
			return ## Too far apart, or the partner is not on the median side.
		if bool(other.get("bridge", false)) and float(h["t"]) > 0.01 and float(h["t"]) < 0.99:
			return ## The partner is on its deck here: the gap between the decks stays open.
	var phalf := float(other.get("width_m", 13.0)) * 0.5
	var q0: Vector2 = h0["q"] + _seg_n[int(h0["k"])] * phalf
	var q1: Vector2 = h1["q"] + _seg_n[int(h1["k"])] * phalf
	_quad([
		_at(piece.corners[0], piece.y0), _at(piece.corners[2], piece.y1),
		_at(q1, SURFACE_Y + lift_at(q1)), _at(q0, SURFACE_Y + lift_at(q0)),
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
## its own face normal turned that way.
static func _tri(buf: Buf, a: Vector3, b: Vector3, c: Vector3, color: Color,
		out: Vector3) -> void:
	var nrm := (b - a).cross(c - a)
	if nrm.length_squared() < 1e-10:
		return ## A collapsed side: a ramp nose pulled shut.
	if nrm.dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
		nrm = -nrm
	buf.v.append_array(PackedVector3Array([a, b, c]))
	buf.n.append_array(PackedVector3Array([nrm, nrm, nrm]))
	buf.c.append_array(PackedColorArray([color, color, color]))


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
