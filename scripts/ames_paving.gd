class_name AmesPaving
extends RefCounted
## (T-310) The commercial lots' pavement — SCENERY, built once at boot off the
## pack's `parking` layer (`AmesDataPack.parking()`).
##
## What it paints: every mapped lot of MIN_LOT_AREA_M2 (0.15 ha) or more that
## is not one of the dressed lots (`AmesParking.lots` — the world has paved
## those since T-249, and only they hold cars) and that stands on commercial
## ground. A lot does when either holds:
## - the street rule: a Lincoln Way, Duff Avenue or Main Street centreline
##   point lies within the district's reach (the baker's own 90 m, 160 m in
##   Campustown's band) of the lot's outline, and the nearest point of the
##   outline to it lies in the `lincolnway`, `downtown` or `campustown`
##   district (`AmesBaker._district_of`, the rule that colored the ground
##   under it). A lot on South Duff reaches the strip with its frontage while
##   its centre stands 150 m out, so the outline is read, not the centre; or
## - the mall clause: an edge of its outline passes within MALL_LOT_REACH_M of
##   the walls of the pack's North Grand Mall building (MALL_BUILDING_ID), the
##   one big commercial property the street rule does not reach.
## Each lot is asphalt with stall lines, at the dressed lots' own two heights.
## Nothing else moves: no car, stall, bus, tent or gap joins the dressed set,
## nothing joins the traffic graph, no crumb is placed on it and the bird finds
## no new surface. Paint only.
##
## What it never paints over: a street (each street line the bake draws,
## held round its bends, square where the ribbon stops at a way's last node),
## US 30's pavement with its verge, the rail lines, a building's walls (the
## world's own ground records: every drawn box, landmark footprints and venue
## fixup boxes included), water (the lakes' and the river's rings, the creeks'
## ribbons), a park lawn, a dressed lot and the ground past the core box.
## Every overlap is clipped out; a remnant under MIN_PIECE_M2 is dropped.
##
## How it is built — a pure function of the committed data (no RNG, no time),
## at a cost the boot can pay (the `commercial_lots_paved` scenario holds the
## budget):
## - each lot is cleared of the blockers that touch it ONE AT A TIME
##   (`Geometry2D.clip_polygons` takes one polygon from one, so nothing
##   cancels anything). A blocker wholly inside a piece would leave a hole,
##   which the engine hands back as a ring wound the other way; no hole reaches
##   the mesh — the piece is cut into triangles and each is redone;
## - the stall lines are the T-182 module's separators (the 5.5 m stall, the
##   2.6 m pitch and the 7 m aisle the dressed lots park on), drawn whole: a
##   line lies on a piece when its centre does and no edge of that piece
##   crosses it. Each row band takes the piece's cross-section along the
##   band's midline, cuts out the reach of every edge inside the band, and
##   reads its stalls off the rest;
## - the surface is ONE vertex-coloured ArrayMesh per 256 m tile on the shared
##   ground material (the US 30 law), bucketed by each triangle's centre, so
##   the frustum culls it tile by tile.
## Colours are ordinary sRGB hex values, handed to the shared material as
## authored — the material converts them.

## The smallest lot that paves (m²): the ticket's 0.15 ha.
const MIN_LOT_AREA_M2 := 1500.0
## A remnant under this (m²), once the clip is done, is not a lot.
const MIN_PIECE_M2 := 4.0
## The districts that pave, by the baker's names.
const COMMERCIAL: Array[String] = ["lincolnway", "downtown", "campustown"]
## (T-310) The mall clause: the pack building, and how close (m) a lot's
## outline passes to its walls. The mall's ring of lots stands 2.5 to 19 m
## off them; the next mapped lot is 50 m out.
const MALL_BUILDING_ID := "way/237254809"
const MALL_LOT_REACH_M := 40.0
## How far the pavement stops short of what it must not paint over (m). A
## street clears the world's own corridor pad (`AmesWorld.DRY_CORRIDOR_PAD`)
## by a hair, a wall a trim's depth; water, lawns and dressed lots need none.
const STREET_MARGIN_M := 0.5
const BUILDING_MARGIN_M := 0.3
## The lookup cells (m): 128 for everything near a lot; the street clouds of
## the district rule need 160, the rule's widest reach.
const CELL_M := 128.0
const DISTRICT_CELL_M := 160.0
## The surface tile (AmesBaker.CHUNK_SIZE, restated so the builder reads alone).
const TILE_M := 256.0
## A hole is split out at most this deep; no real lot has needed two.
const MAX_SPLIT := 8
## Colours as authored (sRGB): mid-grey asphalt (the USGS aerial reads the
## town's lots a tone darker than its pale concrete streets and far from the
## tan strip dirt); the stall lines ride the dressed lots' marking white
## (`AmesWorld.LOT_MARKING`).
const ASPHALT := Color("#6E7074")
const LINE_WIDTH_M := 0.12


## One paved piece of a lot, pack-local metres.
class Piece:
	extends RefCounted
	var lot_id := ""
	var ring := PackedVector2Array()


## One tile's geometry, as the fill pass reads it: every asphalt triangle's
## three corners (x, z each), then every stall line's box (x0, x1, z0, z1).
## Plain packed members — a packed array read back out of a Dictionary copies
## on write, and appending to it would silently write into a throwaway.
class Buf:
	var tris := PackedFloat32Array()
	var lines := PackedFloat32Array()


var pieces: Array[Piece] = [] ## Every paved piece, in lot order.
var candidate_ids: Array[String] = [] ## The lots the rule takes, in pack order.
var lot_ids: Array[String] = [] ## The lots that paved, in pack order.
var tile_count := 0
var triangle_count := 0
var line_count := 0
var paved_m2 := 0 ## The pavement's area, rounded.
var clipped_lots := 0 ## Lots the clip cut (a blocker took some of the lot).
var dropped_lots := 0 ## Lots the clip took whole.

var _world: AmesWorld
var _ctx: Dictionary = {}
var _clouds: Array = [] ## The district rule's street clouds: [index, reach].
var _cells: Dictionary = {} ## cell key -> the US 30, rail, water, lawn and dressed-lot blockers under it.
var _tiles: Dictionary = {} ## tile key -> Buf.

## The mall's walls, and the box each part's reach covers, read once: the
## pack loads once per process.
static var _mall: Array[PackedVector2Array] = []
static var _mall_reach: Array[Rect2] = []
static var _mall_box := Rect2()


## Builds the pavement under `world` and returns its root (`CommercialLots`),
## or null when the pack holds nothing to pave. `dressed` is the parking
## system whose lots are already paved and must stay apart; its traffic graph
## names the streets.
func build(dressed: AmesParking, world: AmesWorld) -> Node3D:
	_world = world
	_ctx = world.district_context()
	_index_districts()
	var dressed_ids := {}
	var dressed_rings: Array[PackedVector2Array] = []
	for lot: AmesParking.Lot in dressed.lots:
		dressed_ids[lot.id] = true
		if lot.polygon.size() >= 3:
			dressed_rings.append(lot.polygon)
	var candidates: Array[Dictionary] = []
	for lot: Dictionary in AmesDataPack.parking():
		var poly: Array = lot.get("polygon", [])
		if poly.size() < 3 or dressed_ids.has(str(lot.get("id", ""))) \
				or float(lot.get("area_m2", 0.0)) < MIN_LOT_AREA_M2:
			continue
		if _is_commercial(poly, _raw_bounds(poly)):
			var id := str(lot.get("id", ""))
			candidate_ids.append(id)
			candidates.append({"id": id,
					"ring": AmesBaker._dedup_consecutive(AmesBaker._pack_points(poly))})
	if candidates.is_empty():
		return null ## Nothing to pave: no root, no draws.
	var around := _bounds(candidates[0]["ring"] as PackedVector2Array)
	for candidate: Dictionary in candidates:
		around = around.merge(_bounds(candidate["ring"] as PackedVector2Array))
	var fixed := _fixed_blockers(dressed_rings, around.grow(60.0))
	_index_blockers(candidates, fixed)
	for candidate: Dictionary in candidates:
		_pave(candidate["id"], candidate["ring"], dressed)
	for key: int in _tiles:
		line_count += (_tiles[key] as Buf).lines.size() / 4
	var root := Node3D.new()
	root.name = "CommercialLots"
	world.add_child(root)
	_make_tiles(root)
	return root


## --- the rule: which lots pave -----------------------------------------------


## Files the district rule's three street clouds.
func _index_districts() -> void:
	_clouds = [
		[_file_cloud(_ctx.get("duff_pts", PackedVector2Array())), AmesBaker.DISTRICT_DIST_SPINE],
		[_file_cloud(_ctx.get("main_pts", PackedVector2Array())), AmesBaker.DISTRICT_DIST_SPINE],
		[_file_cloud(_ctx.get("lw_pts", PackedVector2Array())), AmesBaker.DISTRICT_DIST_LW],
	]


func _file_cloud(points: PackedVector2Array) -> Dictionary:
	var index := {}
	for p: Vector2 in points:
		var key := floori(p.x / DISTRICT_CELL_M) * 65536 + floori(p.y / DISTRICT_CELL_M)
		var cell: Array = index.get(key, [])
		cell.append(p)
		index[key] = cell
	return index


## The mall building's parts as rings, read once.
static func _mall_walls() -> Array[PackedVector2Array]:
	if _mall.is_empty():
		var all := PackedVector2Array()
		for building: Dictionary in AmesDataPack.buildings():
			if building.get("id", "") != MALL_BUILDING_ID:
				continue
			var yaw := AmesDataPack.building_yaw(building)
			for part: Array in AmesDataPack.building_parts(building):
				var ring := _part_ring(part, yaw, 0.0)
				_mall.append(ring)
				_mall_reach.append(_bounds(ring).grow(MALL_LOT_REACH_M))
				all.append_array(ring)
		_mall_box = _bounds(all)
	return _mall


## TRUE when the lot whose outline is the pack polygon `poly` (`[[x, z], …]`,
## with its box) stands on commercial ground.
func _is_commercial(poly: Array, box: Rect2) -> bool:
	var walls := _mall_walls()
	if walls.size() >= 3 and box.grow(MALL_LOT_REACH_M).intersects(_mall_box) \
			and _touches_mall(poly, box, walls):
		return true
	## Only a point within reach of one of the clouds can lie in a commercial
	## district; a lot with no street point near its box never qualifies. In
	## Campustown's band Lincoln Way reaches twice as far.
	var near: Array = []
	for cloud: Array in _clouds:
		var reach := float(cloud[1])
		if cloud[0] == _clouds[2][0] and AmesBaker.DISTRICT_DIST_LW_BAND > reach \
				and box.grow(AmesBaker.DISTRICT_DIST_LW_BAND).intersects(_campustown_box()):
			reach = AmesBaker.DISTRICT_DIST_LW_BAND
		near.append_array(_near_points(cloud[0], box, reach))
	if near.is_empty():
		return false
	var n := poly.size()
	var edges := PackedFloat32Array()
	edges.resize(n * 4) ## Per edge: its start and its end, x and z.
	for i: int in n:
		edges[i * 4] = float(poly[i][0])
		edges[i * 4 + 1] = float(poly[i][1])
		edges[i * 4 + 2] = float(poly[(i + 1) % n][0])
		edges[i * 4 + 3] = float(poly[(i + 1) % n][1])
	## The street point nearest to the lot decides most lots: try it first.
	var first := 0
	for i: int in near.size():
		if float(near[i][2]) < float(near[first][2]):
			first = i
	if _street_point_paves(n, edges, near[first]):
		return true
	for i: int in near.size():
		if i != first and _street_point_paves(n, edges, near[i]):
			return true
	return false


## The box the baker's campustown rule reads (`AmesBaker.CAMPUSTOWN_*_BAND`).
static func _campustown_box() -> Rect2:
	return Rect2(AmesBaker.CAMPUSTOWN_X_BAND.x, AmesBaker.CAMPUSTOWN_Z_BAND.x,
			AmesBaker.CAMPUSTOWN_X_BAND.y - AmesBaker.CAMPUSTOWN_X_BAND.x,
			AmesBaker.CAMPUSTOWN_Z_BAND.y - AmesBaker.CAMPUSTOWN_Z_BAND.x)


## TRUE when an edge of the lot's outline passes within MALL_LOT_REACH_M of
## one of the mall's parts.
static func _touches_mall(poly: Array, box: Rect2, walls: Array[PackedVector2Array]) -> bool:
	var n := poly.size()
	for p: int in walls.size():
		if not (_mall_reach[p] as Rect2).intersects(box):
			continue
		var part := walls[p]
		for i: int in n:
			var a := Vector2(float(poly[i][0]), float(poly[i][1]))
			var b := Vector2(float(poly[(i + 1) % n][0]), float(poly[(i + 1) % n][1]))
			for k: int in 4:
				if not _apart(a, b, part[k], part[(k + 1) % 4], MALL_LOT_REACH_M):
					return true
	return false


## TRUE when a street point (`entry`: [point, reach, distance to the lot's
## box]) lies within reach of the lot's outline and the baker's rule reads
## commercial at the nearest point of the outline to it. One district read
## per street point: the nearest point is found by arithmetic alone.
func _street_point_paves(n: int, edges: PackedFloat32Array, entry: Array) -> bool:
	var q: Vector2 = entry[0]
	var reach := float(entry[1])
	var best := INF
	var at := Vector2.ZERO
	for i: int in n:
		var ax := edges[i * 4]
		var az := edges[i * 4 + 1]
		var dx := edges[i * 4 + 2] - ax
		var dz := edges[i * 4 + 3] - az
		var t := 0.0
		var l2 := dx * dx + dz * dz
		if l2 > 1e-12:
			t = clampf(((q.x - ax) * dx + (q.y - az) * dz) / l2, 0.0, 1.0)
		var ex := ax + dx * t - q.x
		var ez := az + dz * t - q.y
		var d2 := ex * ex + ez * ez
		if d2 < best:
			best = d2
			at = Vector2(ax + dx * t, az + dz * t)
	return best < reach * reach and AmesBaker._district_of(at.x, at.y, _ctx) in COMMERCIAL


## Every point of a cloud within `reach` of the rectangle, as [point, reach,
## distance to the rectangle].
static func _near_points(index: Dictionary, box: Rect2, reach: float) -> Array:
	var out: Array = []
	var grown := box.grow(reach)
	for cx: int in range(floori(grown.position.x / DISTRICT_CELL_M),
			floori(grown.end.x / DISTRICT_CELL_M) + 1):
		for cz: int in range(floori(grown.position.y / DISTRICT_CELL_M),
				floori(grown.end.y / DISTRICT_CELL_M) + 1):
			for q: Vector2 in (index.get(cx * 65536 + cz, []) as Array):
				var dx := maxf(maxf(box.position.x - q.x, q.x - box.end.x), 0.0)
				var dz := maxf(maxf(box.position.y - q.y, q.y - box.end.y), 0.0)
				var d2 := dx * dx + dz * dz
				if d2 < reach * reach:
					out.append([q, reach, d2])
	return out


## The bounds of a pack polygon (`[[x, z], …]`), read without packing it.
static func _raw_bounds(poly: Array) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := -Vector2.INF
	for p: Array in poly:
		lo = lo.min(Vector2(float(p[0]), float(p[1])))
		hi = hi.max(Vector2(float(p[0]), float(p[1])))
	return Rect2(lo, hi - lo)


## Squared distance from `p` to the segment `ab`.
static func _seg_dist2(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0 if l2 < 1e-12 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return (a + ab * t).distance_squared_to(p)


## TRUE when the segments `ab` and `cd` stay `reach` apart or more.
static func _apart(a: Vector2, b: Vector2, c: Vector2, d: Vector2, reach: float) -> bool:
	if maxf(a.x, b.x) + reach < minf(c.x, d.x) or maxf(c.x, d.x) + reach < minf(a.x, b.x) \
			or maxf(a.y, b.y) + reach < minf(c.y, d.y) or maxf(c.y, d.y) + reach < minf(a.y, b.y):
		return true ## Boxes clear: no point of one is within reach of the other.
	if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
		return false
	var r2 := reach * reach
	return minf(minf(_seg_dist2(c, a, b), _seg_dist2(d, a, b)),
			minf(_seg_dist2(a, c, d), _seg_dist2(b, c, d))) >= r2


## --- what the pavement keeps clear of ----------------------------------------


## Water, park lawns and the dressed lots that can reach `around` (the
## candidate lots' box, grown): whole polygons, with their bounds. The rings
## go to the clip as the pack stores them — a ring that touches itself fills
## even-odd there, which is what the bake paints too.
static func _fixed_blockers(dressed_rings: Array[PackedVector2Array], around: Rect2) -> Array:
	var out: Array = []
	for water: Dictionary in AmesDataPack.water():
		var kind := str(water.get("kind", ""))
		if kind == "creek":
			var width := float(water.get("width_m", 6.0))
			for seg: Array in AmesBaker._mitered_segments(water.get("centerlines", []), width):
				out.append(_blocker(_bar(seg[2] as Vector2, seg[3] as Vector2, width * 0.5)))
		elif water.has("polygon"):
			_maybe_ring(water["polygon"], around, out)
	for park: Dictionary in AmesDataPack.parks():
		if park.has("polygon"):
			_maybe_ring(park["polygon"], around, out)
	for ring: PackedVector2Array in dressed_rings:
		out.append(_blocker(ring))
	return out


## A pack polygon (`[[x, z], …]`) as a blocker when its box meets `around`;
## nothing when it lies elsewhere (most of the town's lawns do).
static func _maybe_ring(polygon: Array, around: Rect2, out: Array) -> void:
	var box := _raw_bounds(polygon)
	if box.end.x >= around.position.x and box.position.x <= around.end.x \
			and box.end.y >= around.position.y and box.position.y <= around.end.y:
		out.append(_blocker(AmesBaker._pack_points(polygon)))


## `[lo, hi, ring, id]`: a blocker with its bounds and a running number (the
## number is what dedupes a blocker read out of two cells).
static var _next_id := 0


static func _blocker(ring: PackedVector2Array) -> Array:
	var box := _bounds(ring)
	_next_id += 1
	return [box.position, box.end, ring, _next_id]


## Files, under the cells round the candidate lots, every fixed blocker that
## touches one, and US 30's and the rail's lines as their own offsets (one
## ring each: round or mitered joins, square ends).
func _index_blockers(candidates: Array[Dictionary], fixed: Array) -> void:
	var wanted := {}
	for candidate: Dictionary in candidates:
		var box := _bounds((candidate["ring"] as PackedVector2Array)).grow(1.0)
		for cx: int in range(floori(box.position.x / CELL_M), floori(box.end.x / CELL_M) + 1):
			for cz: int in range(floori(box.position.y / CELL_M), floori(box.end.y / CELL_M) + 1):
				wanted[_key(cx, cz)] = true
	for blocker: Array in fixed:
		_file_blocker(blocker, wanted)
	## US 30 miters its bends and keeps a verge: the pavement clears both.
	for way: Dictionary in (AmesDataPack.highway().get("ways", []) as Array):
		_file_polyline(AmesBaker._pack_points(way.get("points", [])),
				float(way.get("width_m", 13.0)) * 0.5 + AmesHighway.VERGE_M + STREET_MARGIN_M,
				Geometry2D.JOIN_MITER, wanted)
	var rail: Dictionary = AmesDataPack.rail()
	for runs: Array in [rail.get("centerlines", []), rail.get("branch_centerlines", [])]:
		for run: Variant in runs:
			_file_polyline(AmesBaker._pack_points(run),
					AmesWorld.RAIL_HALF_WIDTH + STREET_MARGIN_M, Geometry2D.JOIN_ROUND, wanted)


## One centreline as ONE ring: its offset `reach` wide either side, filed
## under every wanted cell it touches. A line that touches none is never
## offset; one the engine cannot offset falls back to its segment bars.
func _file_polyline(pts: PackedVector2Array, reach: float, join: Geometry2D.PolyJoinType,
		wanted: Dictionary) -> void:
	if pts.size() < 2:
		return
	var box := _bounds(pts).grow(reach)
	var touches := false
	for cx: int in range(floori(box.position.x / CELL_M), floori(box.end.x / CELL_M) + 1):
		for cz: int in range(floori(box.position.y / CELL_M), floori(box.end.y / CELL_M) + 1):
			if wanted.has(_key(cx, cz)):
				touches = true
	if not touches:
		return
	var rings := Geometry2D.offset_polyline(pts, reach, join, Geometry2D.END_BUTT)
	if rings.is_empty():
		for i: int in pts.size() - 1:
			_file_blocker(_blocker(_bar(pts[i], pts[i + 1], reach)), wanted)
		return
	for ring: PackedVector2Array in rings:
		if ring.size() >= 3:
			_file_blocker(_blocker(ring), wanted)


## A blocker under every wanted cell its box touches.
func _file_blocker(blocker: Array, wanted: Dictionary) -> void:
	var lo: Vector2 = blocker[0]
	var hi: Vector2 = blocker[1]
	for cx: int in range(floori(lo.x / CELL_M), floori(hi.x / CELL_M) + 1):
		for cz: int in range(floori(lo.y / CELL_M), floori(hi.y / CELL_M) + 1):
			var key := _key(cx, cz)
			if not wanted.has(key):
				continue
			var cell: Array = _cells.get(key, [])
			cell.append(blocker)
			_cells[key] = cell


## Every blocker that touches the lot's box, streets first, then what the
## cells hold, then what stands on the ground there.
func _blockers_for(box: Rect2, dressed: AmesParking) -> Array:
	var out: Array = []
	var grown := box.grow(1.0)
	for ring: PackedVector2Array in dressed.street_blockers_near(grown, STREET_MARGIN_M):
		out.append(_blocker(ring))
	var seen := {}
	for cx: int in range(floori(grown.position.x / CELL_M), floori(grown.end.x / CELL_M) + 1):
		for cz: int in range(floori(grown.position.y / CELL_M), floori(grown.end.y / CELL_M) + 1):
			for blocker: Array in (_cells.get(_key(cx, cz), []) as Array):
				if seen.has(blocker[3]):
					continue
				seen[blocker[3]] = true
				var lo: Vector2 = blocker[0]
				var hi: Vector2 = blocker[1]
				if lo.x <= grown.end.x and hi.x >= grown.position.x \
						and lo.y <= grown.end.y and hi.y >= grown.position.y:
					out.append(blocker)
	var ground: Dictionary = _world.ground_blockers(grown)
	for part: Array in ground["parts"]:
		out.append(_blocker(_part_ring(part, float(part[4]), BUILDING_MARGIN_M)))
	for ring: PackedVector2Array in ground["rings"]:
		out.append(_blocker(ring))
	return out


## --- the clip -----------------------------------------------------------------


## Paves one lot: inside the core box, then cleared of every blocker, then
## its stall lines.
func _pave(lot_id: String, ring: PackedVector2Array, dressed: AmesParking) -> void:
	var inside: Array[PackedVector2Array] = []
	var core := AmesDataPack.core_rect()
	if core.has_area() and not core.encloses(_bounds(ring)):
		var box := PackedVector2Array([core.position, Vector2(core.end.x, core.position.y),
				core.end, Vector2(core.position.x, core.end.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(ring, box):
			if piece.size() >= 3:
				inside.append(piece)
	else:
		inside.append(ring)
	var out: Array[PackedVector2Array] = []
	if not inside.is_empty():
		var blockers := _blockers_for(_bounds(ring), dressed)
		for piece: PackedVector2Array in inside:
			out.append_array(_clear_of(piece, blockers, 0))
	var kept: Array[PackedVector2Array] = []
	var area := 0.0
	for piece: PackedVector2Array in out:
		var a := absf(_signed_area(piece))
		if a >= MIN_PIECE_M2:
			kept.append(piece)
			area += a
	if kept.is_empty():
		dropped_lots += 1
		return
	if area < absf(_signed_area(ring)) - 0.5:
		clipped_lots += 1
	lot_ids.append(lot_id)
	paved_m2 += roundi(area)
	for piece: PackedVector2Array in kept:
		var carved := Piece.new()
		carved.lot_id = lot_id
		carved.ring = piece
		pieces.append(carved)
	_queue_lines(_bounds(ring), kept)


## `subject` with every blocker that touches it taken out. One polygon minus
## ONE blocker is exact, so the blockers go one at a time.
static func _clear_of(subject: PackedVector2Array, blockers: Array, depth: int) -> Array[PackedVector2Array]:
	var current: Array[PackedVector2Array] = [subject]
	var box := _bounds(subject)
	for blocker: Array in blockers:
		if current.is_empty():
			break
		var lo: Vector2 = blocker[0]
		var hi: Vector2 = blocker[1]
		if lo.x > box.end.x or hi.x < box.position.x or lo.y > box.end.y or hi.y < box.position.y:
			continue ## Nowhere near this piece.
		var next: Array[PackedVector2Array] = []
		for piece: PackedVector2Array in current:
			next.append_array(_minus(piece, blocker[2] as PackedVector2Array, depth))
		current = next
	return current


## One piece minus one blocker. A blocker wholly inside the piece would leave
## a hole, which `clip_polygons` hands back as a ring wound the other way; no
## hole reaches the mesh — the piece is cut into triangles and each is redone
## against the same blocker, until none holds it whole.
static func _minus(piece: PackedVector2Array, ring: PackedVector2Array,
		depth: int) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for result: PackedVector2Array in Geometry2D.clip_polygons(piece, ring):
		out.append(result)
	if out.size() < 2:
		return out
	var winding := signf(_signed_area(out[0]))
	for result: PackedVector2Array in out:
		if signf(_signed_area(result)) != winding:
			var kept: Array[PackedVector2Array] = []
			## A hole. Past the depth cap the solid rings are kept alone;
			## else the piece is cut up and each triangle redone.
			if depth >= MAX_SPLIT:
				for r: PackedVector2Array in out:
					if signf(_signed_area(r)) == winding:
						kept.append(r)
			else:
				for triangle: PackedVector2Array in _triangles(piece):
					kept.append_array(_minus(triangle, ring, depth + 1))
			return kept
	return out ## Split into separate pieces: every ring is pavement.


## A rectangle as a ring: `a` and `b` are the ends of its axis, `half` its
## half-width either side — the bake's own street ribbon.
static func _bar(a: Vector2, b: Vector2, half: float) -> PackedVector2Array:
	var n := (b - a).orthogonal().normalized() * half
	return PackedVector2Array([a + n, a - n, b - n, b + n])


## A building part (`[cx, cz, w, d]`, yawed by `yaw` as the baker draws it)
## as a ring, grown by `margin` on every side.
static func _part_ring(part: Array, yaw: float, margin: float) -> PackedVector2Array:
	var middle := Vector2(float(part[0]), float(part[1]))
	var u := Vector2(cos(yaw), -sin(yaw)) * (float(part[2]) * 0.5 + margin)
	var v := Vector2(sin(yaw), cos(yaw)) * (float(part[3]) * 0.5 + margin)
	return PackedVector2Array([middle - u - v, middle + u - v, middle + u + v, middle - u + v])


## A simple ring as triangles: the engine's ear clip, the baker's own when the
## engine declines the ring.
static func _triangles(ring: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var indices := Geometry2D.triangulate_polygon(ring)
	if indices.is_empty():
		for loop: PackedVector2Array in AmesBaker._split_rings(ring):
			for triangle: Vector3i in AmesBaker._triangulate(loop):
				out.append(PackedVector2Array([loop[triangle.x], loop[triangle.y], loop[triangle.z]]))
		return out
	for k: int in range(0, indices.size(), 3):
		out.append(PackedVector2Array([ring[indices[k]], ring[indices[k + 1]], ring[indices[k + 2]]]))
	return out


static func _signed_area(ring: PackedVector2Array) -> float:
	var sum := 0.0
	var n := ring.size()
	for i: int in n:
		sum += ring[i].cross(ring[(i + 1) % n])
	return sum * 0.5


static func _bounds(ring: PackedVector2Array) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := -Vector2.INF
	for p: Vector2 in ring:
		lo = lo.min(p)
		hi = hi.max(p)
	return Rect2(lo, hi - lo)


static func _key(cx: int, cz: int) -> int:
	return cx * 65536 + cz


## The buffer of the 256 m tile holding `x`, `z` (pack-local).
func _tile_at(x: float, z: float) -> Buf:
	var key := _key(floori(x / TILE_M), floori(z / TILE_M))
	if not _tiles.has(key):
		_tiles[key] = Buf.new()
	return _tiles[key]


## --- the stall lines ----------------------------------------------------------


## The stall lines over a lot's pieces: the separators of the module the
## dressed lots park their cars on (T-182 — `AmesParking`'s stall depth, pitch
## and aisle), drawn wherever the pavement holds a whole stall. In `_line`
## coordinates a line stands at `along` and runs the stall depth across,
## inside a row band one module deep; `kept` are the lot's pieces in the same
## coordinates.
##
## A line is drawn whole or not at all: it lies on a piece when its centre
## does and no edge of that piece crosses it. So each row band takes the
## piece's cross-section along the band's midline as intervals, cuts out the
## `along` extent of every edge that reaches into the band (a line there would
## run off the piece or bridge a notch), and reads the stalls straight off
## what is left.
func _queue_lines(box: Rect2, kept: Array[PackedVector2Array]) -> void:
	var along_x := box.size.x >= box.size.y
	var a_lo := box.position.x if along_x else box.position.y
	var a_hi := box.end.x if along_x else box.end.y
	var b_lo := box.position.y if along_x else box.position.x
	var b_hi := box.end.y if along_x else box.end.x
	var rings: Array[PackedVector2Array] = []
	if along_x:
		rings = kept
	else:
		for piece: PackedVector2Array in kept:
			var swapped := PackedVector2Array()
			for p: Vector2 in piece:
				swapped.append(Vector2(p.y, p.x))
			rings.append(swapped)
	## A lot inside one tile files every line there without another look.
	var one: Buf = null
	if floori(box.end.x / TILE_M) == floori(box.position.x / TILE_M) \
			and floori(box.end.y / TILE_M) == floori(box.position.y / TILE_M):
		one = _tile_at(box.position.x + 1.0, box.position.y + 1.0)
	var depth := AmesParking.LOT_STALL_DEPTH
	var module := depth + AmesParking.LOT_AISLE
	var bands := int((b_hi - b_lo - depth) / module) + 1
	var crossings := PackedFloat32Array()
	var cut_lo := PackedFloat32Array()
	var cut_hi := PackedFloat32Array()
	var none := PackedInt32Array()
	for ring: PackedVector2Array in rings:
		var n := ring.size()
		var slabs := _edge_slabs(ring, b_lo, module, depth)
		for band: int in bands:
			var z0 := b_lo + module * float(band)
			var z1 := z0 + depth
			var across := z0 + depth * 0.5
			crossings.clear()
			cut_lo.clear()
			cut_hi.clear()
			var filed: PackedInt32Array = slabs.get(band, none)
			for k: int in filed.size():
				var i := filed[k]
				var a := ring[i]
				var j := i + 1
				if j == n:
					j = 0
				var b := ring[j]
				if (a.y < z0 and b.y < z0) or (a.y > z1 and b.y > z1):
					continue ## Filed with this band but never reaching it.
				var x_lo: float
				var x_hi: float
				if a.y == b.y:
					x_lo = minf(a.x, b.x)
					x_hi = maxf(a.x, b.x)
				else:
					## Where the edge lies inside the band, by `along`.
					var t0 := clampf((z0 - a.y) / (b.y - a.y), 0.0, 1.0)
					var t1 := clampf((z1 - a.y) / (b.y - a.y), 0.0, 1.0)
					var xa := a.x + (b.x - a.x) * t0
					var xb := a.x + (b.x - a.x) * t1
					x_lo = minf(xa, xb)
					x_hi = maxf(xa, xb)
				cut_lo.append(x_lo)
				cut_hi.append(x_hi)
				if (a.y > across) != (b.y > across):
					crossings.append(a.x + (across - a.y) * (b.x - a.x) / (b.y - a.y))
			crossings.sort()
			for k: int in range(1, crossings.size(), 2):
				_stalls(crossings[k - 1], crossings[k], cut_lo, cut_hi, a_lo, a_hi, across, along_x, one)


## The edges that can reach each row band, by band index: an edge is filed
## under every band whose height range its own overlaps (a superset the band
## then tests exactly), so a band reads a few edges, not the whole ring.
static func _edge_slabs(ring: PackedVector2Array, b_lo: float, row: float,
		depth: float) -> Dictionary:
	var slabs := {}
	var n := ring.size()
	for i: int in n:
		var a := ring[i]
		var b := ring[(i + 1) % n]
		for band: int in range(floori((minf(a.y, b.y) - b_lo - depth) / row),
				floori((maxf(a.y, b.y) - b_lo) / row) + 1):
			var edges: PackedInt32Array = slabs.get(band, PackedInt32Array())
			edges.append(i)
			slabs[band] = edges
	return slabs


## The stalls on one cross-section of the band's midline, `lo..hi`, with
## every cut (`cut_lo..cut_hi` pairs) taken out, filed as line boxes.
func _stalls(lo: float, hi: float, cut_lo: PackedFloat32Array, cut_hi: PackedFloat32Array,
		a_lo: float, a_hi: float, across: float, along_x: bool, one: Buf) -> void:
	var cursor := lo
	while cursor < hi:
		## How far this run reaches before a cut starts, and how far a cut
		## already under the cursor pushes it on.
		var limit := hi
		var moved := true
		while moved:
			moved = false
			for c: int in cut_lo.size():
				if cut_hi[c] <= cursor or cut_lo[c] >= limit:
					continue ## Clear of the stretch still to settle.
				if cut_lo[c] <= cursor:
					cursor = cut_hi[c]
					if cursor >= hi:
						return
					moved = true
				else:
					limit = cut_lo[c]
		if limit > cursor:
			_stall_run(cursor, limit, a_lo, a_hi, across, along_x, one)
		cursor = limit


## Every stall separator strictly inside `lo..hi` (and inside the lot's
## box), one 4-float line box each: the module's pitch from the lot's corner.
func _stall_run(lo: float, hi: float, a_lo: float, a_hi: float, across: float,
		along_x: bool, one: Buf) -> void:
	var pitch := AmesParking.LOT_STALL_PITCH
	var half := LINE_WIDTH_M * 0.5
	var depth := AmesParking.LOT_STALL_DEPTH
	var k0 := maxi(floori((lo - a_lo) / pitch) + 1, 1)
	var k1 := mini(ceili((hi - a_lo) / pitch) - 1, ceili((a_hi - a_lo) / pitch) - 1)
	if k1 < k0:
		return
	var z0 := across - depth * 0.5
	var z1 := across + depth * 0.5
	for k: int in range(k0, k1 + 1):
		var along := a_lo + pitch * float(k)
		var buf: Buf = one if one != null else _tile_at(
				along if along_x else across, across if along_x else along)
		if along_x:
			buf.lines.append(along - half)
			buf.lines.append(along + half)
			buf.lines.append(z0)
			buf.lines.append(z1)
		else:
			buf.lines.append(z0)
			buf.lines.append(z1)
			buf.lines.append(along - half)
			buf.lines.append(along + half)


## --- the surface --------------------------------------------------------------


## The asphalt, bucketed by each triangle's centre into its tile, every
## triangle clockwise seen from above (Godot's front face). The engine's ear
## clip hands back indices straight into the ring; a ring it declines goes
## through the baker's own clip.
func _bucket_asphalt() -> void:
	for piece: Piece in pieces:
		var ring := piece.ring
		var indices := Geometry2D.triangulate_polygon(ring)
		if indices.is_empty():
			for triangle: PackedVector2Array in _triangles(ring):
				triangle_count += 1
				_bucket_triangle(triangle[0], triangle[1], triangle[2])
			continue
		for k: int in range(0, indices.size(), 3):
			triangle_count += 1
			_bucket_triangle(ring[indices[k]], ring[indices[k + 1]], ring[indices[k + 2]])


func _bucket_triangle(a: Vector2, b: Vector2, c: Vector2) -> void:
	if (b - a).cross(c - a) < 0.0:
		var swap := b
		b = c
		c = swap
	var buf := _tile_at((a.x + b.x + c.x) / 3.0, (a.y + b.y + c.y) / 3.0)
	buf.tris.append(a.x)
	buf.tris.append(a.y)
	buf.tris.append(b.x)
	buf.tris.append(b.y)
	buf.tris.append(c.x)
	buf.tris.append(c.y)


## One vertex-coloured ArrayMesh per tile, on the shared ground material;
## flat layers cast no shadow. Asphalt first at the T-249 flat's height, then
## the stall lines at the T-191 mark's, as indexed quads.
func _make_tiles(root: Node3D) -> void:
	_bucket_asphalt()
	var tiles := Node3D.new()
	tiles.name = "Tiles"
	root.add_child(tiles)
	var keys: Array = _tiles.keys()
	keys.sort()
	var flat := AmesWorld.LOT_FLAT_Y
	var mark := AmesWorld.LOT_MARK_Y
	var top := Vector3.UP
	for key: int in keys:
		var buf: Buf = _tiles[key]
		var tris := buf.tris.size() / 6
		var lines := buf.lines.size() / 4
		var verts := PackedVector3Array()
		verts.resize(tris * 3 + lines * 4)
		var index := PackedInt32Array()
		index.resize(tris * 3 + lines * 6)
		for t: int in tris:
			for c: int in 3:
				verts[t * 3 + c] = Vector3(buf.tris[t * 6 + c * 2], flat, buf.tris[t * 6 + c * 2 + 1])
				index[t * 3 + c] = t * 3 + c
		var base := tris * 3
		for l: int in lines:
			var x0 := buf.lines[l * 4]
			var x1 := buf.lines[l * 4 + 1]
			var z0 := buf.lines[l * 4 + 2]
			var z1 := buf.lines[l * 4 + 3]
			var v := base + l * 4
			verts[v] = Vector3(x0, mark, z0)
			verts[v + 1] = Vector3(x1, mark, z0)
			verts[v + 2] = Vector3(x1, mark, z1)
			verts[v + 3] = Vector3(x0, mark, z1)
			var m := base + l * 6
			index[m] = v
			index[m + 1] = v + 1
			index[m + 2] = v + 2
			index[m + 3] = v
			index[m + 4] = v + 2
			index[m + 5] = v + 3
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		normals.fill(top)
		var colors := PackedColorArray()
		colors.resize(base)
		colors.fill(ASPHALT)
		var white := PackedColorArray()
		white.resize(lines * 4)
		white.fill(AmesWorld.LOT_MARKING)
		colors.append_array(white)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, AmesMaterials.ground())
		var node := MeshInstance3D.new()
		var cx := int(floor(key / 65536.0))
		node.name = "Tile_%d_%d" % [cx, key - cx * 65536]
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = AmesWorld.MOBILE_FLAT_RANGE_END if Game.is_mobile() else AmesWorld.FLAT_RANGE_END
		tiles.add_child(node)
		tile_count += 1
