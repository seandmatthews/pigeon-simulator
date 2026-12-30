class_name AmesRoamPaths
extends RefCounted
## Where the roaming people may walk (T-281): the sidewalks of every street,
## the campus lawn walks and the driving aisles of the big lots. Nothing is
## laid out ahead of time: `pick` draws a point near an anchor and grows one
## stroll from it, so a town of any size costs only the people being placed.
##
## A walkable point stands on the ground: off every road, out of the water,
## clear of buildings, the railway, the highway and the lots' cars and tents.

const WALK_EDGE := 1.6 ## A sidewalk's centre past the asphalt (m), as in the zones.
const STEP := 4.0 ## Spacing of the points tested and walked (m).
const HALF_STROLL := 48.0 ## A stroll reaches this far each way from its pick (m).
const MIN_STROLL := 16.0 ## A shorter one is a person pacing on the spot; dropped (m).
const AISLE_OFF := 6.25 ## Half a stall (5.5) and half an aisle (7) (m).
const ROAD_CLEAR := 0.6 ## Past the asphalt (m): the crossing fence's 0.5 and a little.
const HIGHWAY_CLEAR := 22.0 ## From a US 30 centreline (m): its lanes, verge and slope.
const PROP_CLEAR := 4.5 ## From a tailgate tent, table or coach (m).
const CAR_CLEAR := 0.5 ## From a lot car's box (m).

## Which kind of place a pick tries first, by what is there.
const LAWN_SHARE := 0.6
const LOT_SHARE := 0.5

var _world: AmesWorld
var _graph: AmesTrafficGraph
var _lawns: Array[PackedVector2Array] = []
var _props: Dictionary = {} ## Tailgate prop places by PROP_CLEAR-sized cell.


func _init(world: AmesWorld) -> void:
	_world = world
	_graph = world.traffic_graph
	for path: Dictionary in AmesDataPack.campus_lawn().get("paths", []):
		_lawns.append(_packed(path.get("chain", [])))
	for sites: Array in world.tailgate_prop_sites.values():
		for site: Dictionary in sites:
			var o := (site["base"] as Transform3D).origin
			var cell := Vector2i((Vector2(o.x, o.z) / PROP_CLEAR).floor())
			(_props.get_or_add(cell, []) as Array).append(Vector2(o.x, o.z))


static func _packed(raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in raw:
		out.append(Vector2(float(q[0]), float(q[1])))
	return out


## One stroll with its start `lo`..`hi` metres (flat) from `anchor`
## (world-local): `{path: PackedVector2Array, at: Vector2}`, or empty when the
## draw found nothing walkable. Callers draw again. `accept`, when given, is
## asked about the start before the stroll is grown, which is the costly part.
func pick(anchor: Vector2, lo: float, hi: float, rng: RandomNumberGenerator,
		accept: Callable = Callable()) -> Dictionary:
	var core := PackedVector2Array()
	var off := 0.0
	var lawns := _lawns.filter(func(p: PackedVector2Array) -> bool:
		return p.size() >= 2 and _dist_to(p, anchor) <= hi)
	var lots := _world.parking.lots.filter(func(l: AmesParking.Lot) -> bool:
		return not l.stalls.is_empty() and l.aabb.grow(hi).has_point(anchor)) \
			if _world.parking != null else []
	if not lawns.is_empty() and rng.randf() < LAWN_SHARE:
		core = lawns[rng.randi_range(0, lawns.size() - 1)]
	elif not lots.is_empty() and rng.randf() < LOT_SHARE:
		var lot: AmesParking.Lot = lots[rng.randi_range(0, lots.size() - 1)]
		var stall := lot.stalls[rng.randi_range(0, lot.stalls.size() - 1)]
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var mid := stall * Vector3(0.0, 0.0, AISLE_OFF * side)
		var along := stall.basis.x * (HALF_STROLL + STEP)
		core = PackedVector2Array([Vector2(mid.x - along.x, mid.z - along.z),
				Vector2(mid.x + along.x, mid.z + along.z)])
	else:
		var runs := _graph.runs_near(anchor.x, anchor.y, hi)
		if runs.is_empty():
			return {}
		var id := runs[rng.randi_range(0, runs.size() - 1)]
		core = _graph.run_points(id)
		off = (_graph.run_half_width(id) + WALK_EDGE) * (1.0 if rng.randf() < 0.5 else -1.0)
	return _grow(core, off, anchor, lo, hi, rng, accept)


## Walks `core`, moved `off` metres to its side, both ways from a random point
## of it inside the band, as far as the ground stays walkable.
func _grow(core: PackedVector2Array, off: float, anchor: Vector2, lo: float, hi: float,
		rng: RandomNumberGenerator, accept: Callable) -> Dictionary:
	var total := _length(core)
	if total < MIN_STROLL:
		return {}
	var s0 := rng.randf() * total
	var at := _at(core, s0, off)
	var d := at.distance_to(anchor)
	if d < lo or d > hi or not walkable(at) or (accept.is_valid() and not accept.call(at)):
		return {}
	var path := PackedVector2Array([at])
	for dir: float in [-1.0, 1.0]:
		var s := s0 + STEP * dir
		var last := at
		while s >= 0.0 and s <= total and absf(s - s0) <= HALF_STROLL:
			var p := _at(core, s, off)
			## A sharp bend throws the offset point far from the last one; the
			## leg between them would cut the corner.
			if p.distance_to(last) > STEP * 2.0 or not walkable(p) \
					or not walkable((p + last) * 0.5):
				break
			if dir < 0.0:
				path.insert(0, p)
			else:
				path.append(p)
			last = p
			s += STEP * dir
	if _length(path) < MIN_STROLL:
		return {}
	return {"path": path, "at": at}


## Whether a person may stand at `p` (world-local).
func walkable(p: Vector2) -> bool:
	if _world.is_water_at(p):
		return false
	var there := _world.to_global(Vector3(p.x, 0.0, p.y))
	if _world.ground_height(there) > 0.05:
		return false
	for id: int in _graph.runs_near(p.x, p.y, 16.0):
		if _dist_to(_graph.run_points(id), p) < _graph.run_half_width(id) + ROAD_CLEAR:
			return false
	if _world.highway != null and _world.highway.within(p, HIGHWAY_CLEAR):
		return false
	if _world.parking == null:
		return true
	if _world.parking.near_rail(p.x, p.y):
		return false
	if _world.lot_cars != null and _world.lot_cars.car_at(there + Vector3.UP * 0.5, CAR_CLEAR) >= 0:
		return false
	var cell := Vector2i((p / PROP_CLEAR).floor())
	for dx: int in range(-1, 2):
		for dz: int in range(-1, 2):
			for o: Vector2 in _props.get(cell + Vector2i(dx, dz), []):
				if o.distance_to(p) < PROP_CLEAR:
					return false
	return true


static func _length(pts: PackedVector2Array) -> float:
	var sum := 0.0
	for i: int in pts.size() - 1:
		sum += pts[i].distance_to(pts[i + 1])
	return sum


## The point `s` metres along `pts`, moved `off` to its left.
static func _at(pts: PackedVector2Array, s: float, off: float) -> Vector2:
	var left := s
	for i: int in pts.size() - 1:
		var seg := pts[i + 1] - pts[i]
		var l := seg.length()
		if l > 0.001 and (left <= l or i == pts.size() - 2):
			var dir := seg / l
			return pts[i] + dir * minf(left, l) + Vector2(-dir.y, dir.x) * off
		left -= l
	return pts[pts.size() - 1]


static func _dist_to(pts: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i: int in pts.size() - 1:
		best = minf(best, p.distance_squared_to(
				Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])))
	return sqrt(best)
