class_name TouristSpawner
extends BandSpawner
## The tourist service (T-007): keeps `target_count` tourists (ticket band
## 15–20) alive around the player, seeded in loose groups onto the city's
## sidewalk loops (`City.sidewalk_loop` over `City.block_centers`). The
## band/recycle machinery — the spawn-band exports, the recycle-scan timer and
## the band helpers — lives in the BandSpawner base (T-054); this script keeps
## only the tourist specifics. The scan teleports tourists that drifted beyond
## `recycle_radius` onto fresh loops in the spawn band around the player —
## the same nodes, no allocation. The initial spread is seeded from the city's
## seed and re-seeds on city regeneration, like the bread service (T-005).

## Relayed from each tourist's `splatted` — Main wires it into the Game
## autoload's score table (T-009).
signal tourist_splatted(tourist: Tourist)

@export_group("Population")
@export var tourist_scene: PackedScene = preload("res://scenes/tourist.tscn")
@export var target_count: int = 18 ## Tourists kept alive (ticket band: 15–20).
@export var group_size_max: int = 3 ## Loose groups: 2..group_size_max tourists share one block loop.

@export_group("Classes")
@export var visitor_share: float = 0.35 ## Share of tourists seeded as black-and-gold VISITORS (T-113); civilians take the remainder.
@export var superfan_share: float = 0.06 ## Share of tourists seeded as cardinal-and-gold HOMETOWN SUPERFANS (T-113).
@export var finger_share: float = 0.5 ## Share of VISITORS carrying the foam finger; superfans always carry it (T-113).

@export_group("Roaming")
## (T-281) People beyond the zones' crowds who are always somewhere near the
## bird: sidewalks, campus walks, lot aisles. They are moved only while nobody
## can see them go or arrive.
@export var roam_count: int = 10 ## Each one near the bird costs a skeleton and several draw calls, so no more than the places below need.
@export var roam_busy: int = 8 ## Wanted within `roam_near` on campus, downtown and by the stadium lots.
@export var roam_quiet: int = 5 ## ...and everywhere else.
@export var roam_near: float = 130.0 ## The circle round the bird that is kept peopled (flat, m).
@export var roam_keep: float = 170.0 ## A roamer farther off than this is free to be moved (flat, m).

## Tourist splats this run — the autoplay DONE line reports it.
var splat_count: int = 0

var _tourists: Array[Tourist] = []
var _roamers: Array[Tourist] = [] ## (T-281) The ones that follow the bird; also in `_tourists`.
var _roam_paths: AmesRoamPaths = null
var _free: Array[Tourist] = [] ## Roamers far from the bird, as of the last scan.
var _calls: Array[Dictionary] = [] ## Places short of people, as of the last scan.
var _draw_wait := 0
var _drawn := 0.0 ## How far off a person is still drawn (m).

const ROAM_DRAW_TICKS := 3 ## Physics ticks between two draws for a spot.
const ROAM_TRIES := 8 ## Draws for one place per scan.
const ROAM_AHEAD_SPEED := 8.0 ## Flying faster than this, people are also put on the way ahead (m/s).
const BOOT_IN_VIEW := 4 ## Roamers a new run puts in plain sight of the spawn.

## The class quotas of the populate in flight (T-113): the class COUNTS are
## the share knobs' exact integer rounding at every seed, and the seeded draws
## in `_assign_class` pick WHO wears which uniform — same seed, same multiset.
var _class_slots_left: int = 0
var _visitors_left: int = 0
var _superfans_left: int = 0


## Living tourists — tests and the autoplay pilot read these.
func living_tourists() -> Array[Tourist]:
	_tourists = _tourists.filter(func(tourist: Tourist) -> bool: return is_instance_valid(tourist))
	return _tourists.duplicate()


## (T-297) True while some living tourist stands within `range_m` (flat) of
## `origin` AND the flat `flat_fwd` dotted with the flat origin→tourist offset
## is positive — the coach hint's question, answered by one pass over
## `_tourists` that allocates nothing. The same test `living_tourists()`
## callers ran over a rebuilt list; this does not rebuild one. (A splatted
## tourist is recycled, never freed, so the list holds no dead entries in
## play; the validity guard is the file's usual one.)
func any_living_ahead(origin: Vector3, flat_fwd: Vector3, range_m: float) -> bool:
	for tourist: Variant in _tourists:
		if not is_instance_valid(tourist):
			continue
		var to_tourist: Vector3 = (tourist as Node3D).global_position - origin
		to_tourist.y = 0.0
		if to_tourist.length() <= range_m and flat_fwd.dot(to_tourist) > 0.0:
			return true
	return false


## Wipes and re-seeds the whole population (first boot, city regeneration).
## (T-181) On the Ames world (`city.ped_zones` set by the build) the
## population IS the zone crowd: the visitor zones' caps (the Welch strip the
## densest) seeded along their sidewalk polylines in loose seeded groups —
## the class quota law unchanged, the share draws rolling the same seeded
## stream. The block-loop seeding below is the retired Windrow seam.
func _populate() -> void:
	for tourist in _tourists:
		if is_instance_valid(tourist):
			tourist.queue_free()
	_tourists.clear()
	_roamers.clear()
	_free.clear()
	_calls.clear()
	if city == null or player == null:
		return
	_rng.seed = city.seed_value
	if city.ped_zones != null:
		_populate_zones()
		return
	_begin_class_quota(target_count)
	var anchor := _anchor_flat()
	if city.block_centers.is_empty():
		return
	var index := 0
	while _tourists.size() < target_count:
		var block := _pick_block(anchor)
		var group := mini(target_count - _tourists.size(), _rng.randi_range(2, group_size_max))
		for _g in group:
			_spawn_on_block(block, index)
			index += 1


## The zone seeding (T-181): every visitor zone's cap exactly, walkers
## spread along the zone's sidewalk polylines (round-robin across the paths,
## seeded stagger), open paths bounce. The class quotas open over the zone
## total so the T-113 share law lands exactly at the zone crowd's size.
func _populate_zones() -> void:
	var total := 0
	for zone: AmesPedZones.Zone in city.ped_zones.zones:
		if zone.klass == "tourist":
			total += zone.cap
	if total <= 0:
		return
	_begin_class_quota(total)
	var index := 0
	for zone: AmesPedZones.Zone in city.ped_zones.zones:
		if zone.klass != "tourist":
			continue
		for i in zone.cap:
			_spawn_zone_tourist(zone, i, index)
			index += 1
	_populate_roamers(index)


## (T-281) The roaming group, seeded round the spawn point: the first few in
## plain sight of a bird that has just arrived, the rest anywhere near. The
## loading screen or the restart cut covers it, so nobody is seen appearing.
func _populate_roamers(index: int) -> void:
	var world := city as AmesWorld
	if world == null or world.traffic_graph == null or roam_count <= 0:
		return
	_roam_paths = AmesRoamPaths.new(world)
	_begin_class_quota(roam_count)
	var eye := world.to_local(city.spawn_point)
	for i: int in roam_count:
		var spot := {}
		for _try: int in 80:
			var found := _roam_paths.pick(Vector2(eye.x, eye.z), 25.0,
					90.0 if i < BOOT_IN_VIEW else roam_near, _rng)
			if found.is_empty():
				continue
			spot = found
			if i >= BOOT_IN_VIEW:
				break
			var at: Vector2 = found["at"]
			## Ahead of the spawn heading (north) and inside a narrow screen's view.
			if at.y < eye.z and absf(at.x - eye.x) < (eye.z - at.y) * 0.5 \
					and not _walls_hide(eye, Vector3(at.x, 1.0, at.y)):
				break
		if spot.is_empty():
			continue
		var tourist: Tourist = tourist_scene.instantiate()
		_assign_class(tourist)
		if tourist.citizen_class == CitizenClass.Kind.CIVILIAN:
			tourist.shirt_color = Tourist.SHIRT_PALETTE[(index + i) % Tourist.SHIRT_PALETTE.size()]
		tourist.pace = _rng.randf_range(0.85, 1.2)
		tourist.path_bounce = true
		tourist.player = player
		add_child(tourist)
		_set_down(tourist, spot)
		tourist.splatted.connect(_on_tourist_splatted)
		_tourists.append(tourist)
		_roamers.append(tourist)


func _set_down(tourist: Tourist, spot: Dictionary) -> void:
	var path := PackedVector3Array()
	for p: Vector2 in spot["path"]:
		path.append(city.to_global(Vector3(p.x, 0.0, p.y)))
	var at: Vector2 = spot["at"]
	tourist.arrive_as_newcomer(city.to_global(Vector3(at.x, 0.0, at.y)), path)


## (T-281) Keeps people near the bird: while fewer than the place wants stand
## within `roam_near` (and, in fast flight, round the point about to come into
## view), a roamer nobody can see is set down there, where nobody is looking.
## This scan only counts heads and notes what is missing; `_place_roamer` then
## makes one draw a tick, so finding a spot never holds up a frame.
func _scan_roamers() -> void:
	_calls.clear()
	if _roamers.is_empty():
		return
	var here := _flat_local(player.global_position)
	_drawn = PeopleRig.VISUAL_RANGE_MOBILE if Game.is_mobile() else PeopleRig.VISUAL_RANGE_DESKTOP
	var places: Array[Vector2] = [here]
	var flat := Vector2(player.velocity.x, player.velocity.z)
	if flat.length() > ROAM_AHEAD_SPEED:
		places.append(here + flat.normalized() * (_drawn + roam_near * 0.5))
	_free = _roamers.filter(func(tourist: Tourist) -> bool:
		if not is_instance_valid(tourist) or tourist.mood != Tourist.Mood.WALK:
			return false
		var p := _flat_local(tourist.global_position)
		return places.all(func(o: Vector2) -> bool: return p.distance_to(o) > roam_keep))
	if _free.is_empty():
		return
	for k: int in places.size():
		var near := 0
		var visitors := 0
		for tourist: Tourist in _tourists:
			if is_instance_valid(tourist) \
					and _flat_local(tourist.global_position).distance_to(places[k]) <= roam_near:
				near += 1
				visitors += int(tourist.citizen_class == CitizenClass.Kind.VISITOR)
		var want := _wanted_at(places[k]) if k == 0 else _wanted_at(places[k]) / 2
		if near < want:
			_calls.append({"place": places[k], "ahead": k > 0, "near": near, "visitors": visitors,
					"want": want, "tries": ROAM_TRIES})


## One draw for one of the places the scan found short of people.
func _place_roamer() -> void:
	if _calls.is_empty() or _free.is_empty():
		return
	var call: Dictionary = _calls.pop_front()
	var here := _flat_local(player.global_position)
	var spot := _roam_paths.pick(call["place"], 0.0 if call["ahead"] else spawn_min_dist,
			roam_near * 0.9, _rng, func(at: Vector2) -> bool:
				return at.distance_to(here) >= spawn_min_dist \
						and _unseen(Vector3(at.x, 0.0, at.y), _drawn))
	if not spot.is_empty():
		## The mix near the bird follows the class shares: whoever is short comes.
		var short := float(call["visitors"]) < visitor_share * float(int(call["near"]) + 1)
		var next: Tourist = null
		for tourist: Tourist in _free:
			if not is_instance_valid(tourist) or tourist.mood != Tourist.Mood.WALK \
					or not _unseen(city.to_local(tourist.global_position), _drawn):
				continue
			if next == null or (tourist.citizen_class == CitizenClass.Kind.VISITOR) == short:
				next = tourist
				if (tourist.citizen_class == CitizenClass.Kind.VISITOR) == short:
					break
		if next != null:
			_free.erase(next)
			_set_down(next, spot)
			call["near"] = int(call["near"]) + 1
			call["visitors"] = int(call["visitors"]) + int(next.citizen_class == CitizenClass.Kind.VISITOR)
	call["tries"] = int(call["tries"]) - 1
	if int(call["near"]) < int(call["want"]) and int(call["tries"]) > 0:
		_calls.append(call)


func _physics_process(delta: float) -> void:
	super(delta)
	if city != null and player != null and not _calls.is_empty():
		_draw_wait += 1
		if _draw_wait >= ROAM_DRAW_TICKS:
			_draw_wait = 0
			_place_roamer()


func _flat_local(at: Vector3) -> Vector2:
	var p := city.to_local(at)
	return Vector2(p.x, p.z)


## How many people a place should have about it: crowds on campus, downtown,
## in Campustown and at the stadium's lots, a few on any other street.
func _wanted_at(at: Vector2) -> int:
	var world := city as AmesWorld
	if world.district_at(world.to_global(Vector3(at.x, 0.0, at.y))) in ["campus", "campustown", "downtown"]:
		return roam_busy
	if world.parking != null:
		for lot: AmesParking.Lot in world.parking.lots:
			if lot.in_tailgate and lot.aabb.grow(60.0).has_point(at):
				return roam_busy
	return roam_quiet


## Whether a person at `at` (world-local) can not be on screen: too far to be
## drawn, outside the camera's view, or behind a building.
func _unseen(at: Vector3, drawn: float) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var there := city.to_global(at)
	var eye := camera.global_position
	if eye.distance_to(there) > drawn + 5.0:
		return true
	var side := (there - eye).cross(Vector3.UP).normalized() * 3.0
	var in_view := false
	for p: Vector3 in [there, there + Vector3.UP * 2.0, there + side, there - side]:
		in_view = in_view or camera.is_position_in_frustum(p)
	if not in_view:
		return true
	return _walls_hide(city.to_local(eye), at) and _walls_hide(city.to_local(eye), at + Vector3.UP * 2.2)


## Whether a building stands between two world-local points.
func _walls_hide(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(Vector2(from.x - to.x, from.z - to.z).length() / 3.0)
	for i: int in range(1, steps):
		var p := from.lerp(to, float(i) / float(steps))
		if (city as AmesWorld).ground_height(city.to_global(Vector3(p.x, 0.0, p.z))) > p.y:
			return true
	return false


## One zone tourist (T-181): path = the zone's sidewalk polyline (global,
## densified waypoints), bounce on open paths, crossing flags carried, start
## fraction staggered on the seeded stream, class drawn off the same stream.
func _spawn_zone_tourist(zone: AmesPedZones.Zone, i: int, index: int) -> void:
	var path_i := i % zone.paths.size()
	var pts := zone.paths[path_i]
	var path := PackedVector3Array()
	for p: Vector2 in pts:
		path.append(city.to_global(Vector3(p.x, 0.0, p.y)))
	var closed := zone.closed[path_i] if path_i < zone.closed.size() else false
	var cross_flags: Array[bool] = []
	var crosses: Array = zone.crosses[path_i] if path_i < zone.crosses.size() else []
	for flag: Variant in crosses:
		cross_flags.append(bool(flag))
	var tourist: Tourist = tourist_scene.instantiate()
	_assign_class(tourist)
	if tourist.citizen_class == CitizenClass.Kind.CIVILIAN:
		tourist.shirt_color = Tourist.SHIRT_PALETTE[index % Tourist.SHIRT_PALETTE.size()]
	tourist.pace = _rng.randf_range(0.85, 1.2)
	tourist.path = path
	tourist.path_cross = cross_flags
	tourist.path_bounce = not closed
	tourist.zone_id = zone.id
	tourist.player = player
	var mid := _zone_mid(zone)
	tourist.block_center = city.to_global(Vector3(mid.x, 0.0, mid.y))
	add_child(tourist)
	## Seeded stagger: walker i of the zone's cap spreads around the path.
	var frac := fposmod(float(i) / float(maxi(zone.cap, 1)) + _rng.randf() * 0.5
			/ float(maxi(zone.cap, 1)), 1.0)
	tourist.global_position = _point_on_path(path, frac)
	tourist._retarget_nearest_waypoint()
	tourist.splatted.connect(_on_tourist_splatted)
	_tourists.append(tourist)


## A point at arc fraction `frac` of a global polyline.
func _point_on_path(path: PackedVector3Array, frac: float) -> Vector3:
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var want := clampf(frac, 0.0, 1.0) * total
	var walked := 0.0
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if walked + seg >= want and seg > 0.0001:
			return path[i].lerp(path[i + 1], (want - walked) / seg)
		walked += seg
	return path[path.size() - 1]


## The zone's centroid (global) — the `block_center` grouping key stand-in.
func _zone_mid(zone: AmesPedZones.Zone) -> Vector2:
	var acc := Vector2.ZERO
	var n := 0
	for path: PackedVector2Array in zone.paths:
		for p: Vector2 in path:
			acc += p
			n += 1
	return acc / maxf(float(n), 1.0)


## Puts a tourist that drifted beyond the recycle radius back into the spawn
## band around the player — the same node teleports (the recycle acceptance
## criterion: reuse, no respawn churn). Outside the city there is nowhere
## sensible to put anyone: tourists hold position until the player returns.
func _recycle_far() -> void:
	if city.ped_zones != null:
		_scan_roamers()
		return
	var anchor := _anchor_flat()
	var far: Array[Tourist] = []
	for tourist in _tourists:
		if is_instance_valid(tourist) and _flat_dist(tourist.global_position, anchor) > recycle_radius:
			far.append(tourist)
	if far.is_empty():
		return
	if _blocks_in_band(anchor).is_empty():
		return
	for tourist in far:
		var block := _pick_block(anchor)
		var loop := _loop_for(block)
		tourist.recycle_to(_point_on_loop(loop), loop, city.to_global(block))


func _spawn_on_block(block_local: Vector3, index: int) -> void:
	var tourist: Tourist = tourist_scene.instantiate()
	_assign_class(tourist)
	if tourist.citizen_class == CitizenClass.Kind.CIVILIAN:
		tourist.shirt_color = Tourist.SHIRT_PALETTE[index % Tourist.SHIRT_PALETTE.size()]
	tourist.pace = _rng.randf_range(0.85, 1.2)
	var loop := _loop_for(block_local)
	if _rng.randf() < 0.35:
		loop.reverse() ## Some walkers take the loop the other way — loose groups.
	tourist.path = loop
	tourist.player = player
	tourist.block_center = city.to_global(block_local)
	add_child(tourist)
	tourist.global_position = _point_on_loop(loop)
	tourist._retarget_nearest_waypoint()
	tourist.splatted.connect(_on_tourist_splatted)
	_tourists.append(tourist)


## The seeded citizen-class draw (T-113): the class counts are the share
## knobs' exact integer rounding (opened by `_begin_class_quota`), and one roll
## off the spawner's own `_rng` stream per spawn picks WHO wears which uniform
## — a sequential draw without replacement, so the tallies land exactly on the
## quotas while the assignment stays seeded (same seed, same multiset). A
## second roll picks the visitor's pairing direction (black torso + gold arms
## or the inverse), a third the foam finger. Civilians keep the palette
## round-robin draw. Class is fixed at populate and never re-rolled on
## recycle: the same person keeps their uniform when teleported.
func _assign_class(tourist: Tourist) -> void:
	var roll: float = _rng.randf() * float(_class_slots_left)
	if roll < float(_superfans_left):
		tourist.citizen_class = CitizenClass.Kind.SUPERFAN
		tourist.shirt_color = CitizenClass.SUPERFAN_CARDINAL
		tourist.carries_finger = true
		_superfans_left -= 1
	elif roll < float(_superfans_left + _visitors_left):
		tourist.citizen_class = CitizenClass.Kind.VISITOR
		tourist.shirt_color = CitizenClass.VISITOR_BLACK \
				if _rng.randf() < 0.5 else CitizenClass.TEAM_GOLD
		tourist.carries_finger = _rng.randf() < finger_share
		_visitors_left -= 1
	else:
		tourist.citizen_class = CitizenClass.Kind.CIVILIAN
	_class_slots_left -= 1


## Opens one populate's class quotas (T-113): `slots` draws will land exactly
## roundi(slots · share) superfans and visitors, civilians the remainder.
func _begin_class_quota(slots: int) -> void:
	_class_slots_left = slots
	_superfans_left = roundi(float(slots) * superfan_share)
	_visitors_left = clampi(roundi(float(slots) * visitor_share), 0,
			slots - _superfans_left)


func _on_tourist_splatted(tourist: Tourist) -> void:
	splat_count += 1
	tourist_splatted.emit(tourist)


## --- placement helpers -----------------------------------------------------


## The block's sidewalk loop in global coords.
func _loop_for(block_local: Vector3) -> PackedVector3Array:
	var loop := PackedVector3Array()
	for point in city.sidewalk_loop(block_local):
		loop.append(city.to_global(point))
	return loop


## A random point along the loop — groups spawn staggered, not stacked.
func _point_on_loop(loop: PackedVector3Array) -> Vector3:
	var seg := _rng.randi_range(0, loop.size() - 1)
	return loop[seg].lerp(loop[(seg + 1) % loop.size()], _rng.randf())
