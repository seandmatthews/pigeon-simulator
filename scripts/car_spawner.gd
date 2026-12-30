class_name CarSpawner
extends BandSpawner
## The car service (T-008): keeps `target_moving` traffic cars driving ROUTES
## through the city's road grid (T-134 — a seeded random walk of intersection
## nodes dealt by `City.route_from` off this spawner's own `_rng` stream, so a
## car's block assignment changes as it DRIVES) and `target_parked` cars
## sitting in the curb spaces (`City.parking_spots`) around the player. At
## every intersection the four-way-stop protocol applies through the shared
## `TrafficControl` ledger each traffic car carries (`Car.traffic`; the
## `stop_protocol_enabled` hatch is the test escape back to bare pathing).
## When a route runs out the spawner deals a fresh one FROM the car's end node
## — continuous driving, no teleport; teleporting stays the recycle scan's job.
## The band/recycle machinery — the shared recycle exports, the recycle-scan
## timer and the band helpers — lives in the BandSpawner base (T-054). Since
## T-089 recycled traffic prefers blocks holding fewer than
## `ring_traffic_soft_cap` cars and rejoins at a probed follow-gap-clear point
## on the fresh route's first leg, so a standing player stops watching the
## band clot into one parked wall. Since T-128 BOTH placement paths (the
## populate loop and the recycle rejoin) pass the sightline gate: a candidate
## point within `spawn_sightline_max` of the player AND inside the chase
## camera's horizontal cone is rejected, so cars only ever enter view by
## driving — `sightline_gate_enabled` is the test escape hatch back to the old
## staging. Seeded from the city's seed and re-seeded on city regeneration,
## like the tourist (T-007) and bread (T-005) services. Every car splat relays
## as `car_splatted` — Main wires it into the Game autoload's score table
## (T-009).

## Relayed from each car's `splatted` — Main wires it into the Game autoload's
## score table (T-009).
signal car_splatted(car: Car)

@export_group("Population")
@export var car_scene: PackedScene = preload("res://scenes/car.tscn")
@export var target_moving: int = 26 ## Traffic cars kept driving routes (T-308: enough that downtown and Old Town streets are not empty).
@export var target_parked: int = 12 ## Cars kept parked at curbs (T-128: 16 → 12 — the owner's "less frequently").

@export_group("Classes")
@export var visitor_share: float = 0.40 ## Share of cars seeded in full visitor team paint with the flag up (T-113); civilians take the remainder.
@export var superfan_share: float = 0.05 ## Share of cars seeded as cardinal SUPERFAN vehicles (T-113).

@export_group("Sightline")
## (T-128) The off-screen placement gate: when ON, both placement paths (the
## populate loop and the recycle rejoin) reject candidate points inside the
## player's sightline — within `spawn_sightline_max` AND inside the chase
## camera's horizontal `spawn_avoid_cone_deg` half-angle cone — so cars only
## ever enter view by driving. OFF stages spawns the old way: the escape hatch
## for scenarios (and the least-bad fill) whose subject is not placement.
@export var sightline_gate_enabled: bool = true
@export var spawn_sightline_max: float = 80.0 ## Cone-test radius (flat, m) around the player — points at or beyond it always pass.
@export var spawn_avoid_cone_deg: float = 55.0 ## Avoided cone half-angle (deg) around the chase camera's live flat view direction.

## (T-134) The four-way-stop protocol hatch: when ON every traffic car gets
## the shared `TrafficControl` ledger and stops at every intersection; OFF
## hands the cars a null `traffic` — the whole protocol skips (the red-before
## probe and the bare-pathing escape hatch).
@export_group("Stops")
@export var stop_protocol_enabled: bool = true

@export_group("Recycle")
@export var recycle_probe_count: int = 5 ## Evenly spaced route-leg fractions probed for a follow-gap-clear traffic rejoin point before the random draw (T-089).
@export var ring_traffic_soft_cap: int = 3 ## Recycled traffic skips blocks already holding this many traffic cars while any band block is lighter (T-089).

@export_group("Wiring")
@export var bread_spawner_path: NodePath ## (T-114) The bread service tailgate crumbs drop through — Main wires the path.
@export var tourist_spawner_path: NodePath ## (T-134) The tourist fleet the crosswalk yield senses — Main wires the path.

## Car honks this run — the autoplay DONE line reports it. Splat-relay ONLY:
## patience honks ride `Car.honk_count` and never touch this counter (T-134).
var honk_count: int = 0

## (T-252) Cars this run lost through `Car.fell_out` — the autoplay DONE line
## reports it (informational first per the ticket; a ceiling waits for the
## ring to soak). The off-world net is the LAST line of defense: the ground
## guard chain below every placement path is the prevention. Lifetime of the
## process, like `honk_count` — the restart's fresh run reads what it caught.
var fell_out_count: int = 0

## (T-114) The bread service the tailgate crumbs drop through — resolved from
## `bread_spawner_path` in _ready; the sim harness assigns directly. Null
## (bare rigs) means the fleet grows coolers but no crumbs.
var bread_spawner: BreadSpawner

## (T-134) The shared four-way-stop ledger every traffic car carries, built
## here in _ready when `stop_protocol_enabled` is on. The crosswalk yield's
## watched bodies (the pigeon plus the tourist fleet) refresh on every
## populate.
var traffic_ctrl: TrafficControl = null

## (T-134) The tourist service the crosswalk yield senses through
## `traffic_ctrl.watched` — resolved from `tourist_spawner_path`; the harness
## assigns directly. Null means only the pigeon is watched.
var tourist_spawner: TouristSpawner

var _cars: Array[Car] = []

## (T-183 round 1) Fell-out cars awaiting their like-for-like swap — the
## `Car.fell_out` handler queues them here and the 0.5 s recycle scan retries
## the strict-gate placement until it lands (the T-147 place-then-free rule:
## the fleet count never dips while the swap is pending).
var _fell_out: Array[Car] = []

## (T-252 round 2) Far cars whose full re-band walk FAILED, keyed by instance
## id, counting scans of silence. A failed walk costs a deal + placement walk
## over EVERY band edge; re-running it for the same keep-driving car every
## 0.5 s scan measured a ~300 ms spike per 100-frame window on the gate box
## (`density_cpu_budget` 996.3 vs the 750 budget — window 1 sat in the
## historical band, the spike rode the scans once far cars accumulated). The
## cooldown keeps the keep-driving state that closed the churn and re-probes
## the band every `REBAND_COOLDOWN_SCANS` scans, so a moved anchor still
## re-bands.
var _reband_cooldowns: Dictionary = {}

## The silence length (scans) after a failed re-band walk — 8 scans ≈ 4 s.
const REBAND_COOLDOWN_SCANS := 8

## (T-252 round 2) The scan's probe budget: band edges tried per car-scan,
## density order (the T-089 light-first preference's weighted analogue) —
## the corridor band is wide and the gate box priced the unbounded walk.
const REBAND_PROBE_EDGES := 8

## (T-308) How far ahead of a flying pigeon the re-park looks (seconds of
## flight, and the most metres): cars left behind come back on the way, not
## on the street the pigeon just left.
const REPARK_LEAD_S := 4.0
const REPARK_LEAD_MAX := 60.0
## (T-308) Nearest runs whose curbs a re-park reads.
const REPARK_RUNS := 16

## (T-128) The chase camera rig the sightline cone reads — resolved once off
## the player's typed children (the rig is a direct `top_level` child in
## player.tscn, so its basis is world-frame); null falls the view direction
## back to the player's own facing.
var _camera_rig: Node3D

## The class quotas of the populate loop in flight (T-113): the class COUNTS
## are the share knobs' exact integer rounding at every seed, and the seeded
## draws in `_assign_class` pick WHICH car wears which uniform — same seed,
## same multiset. Opened per loop (traffic, parked) by `_begin_class_quota`.
var _class_slots_left: int = 0
var _visitors_left: int = 0
var _superfans_left: int = 0

## The city's block centers in global coords — handed to each dealt car so it
## can refresh its block assignment by driving (T-134).
var _block_centers_cache := PackedVector3Array()


func _ready() -> void:
	# (T-114) Resolve the tailgate bread service BEFORE super()'s populate —
	# the parked-visitor cars it seeds anchor their crumbs during _populate.
	if bread_spawner == null and not bread_spawner_path.is_empty():
		bread_spawner = get_node(bread_spawner_path) as BreadSpawner
	# (T-134) The tourist service and the shared stop ledger, likewise before
	# the populate hands cars out.
	if tourist_spawner == null and not tourist_spawner_path.is_empty():
		tourist_spawner = get_node(tourist_spawner_path) as TouristSpawner
	if stop_protocol_enabled:
		traffic_ctrl = TrafficControl.new()
	super()


func _init() -> void:
	# Beyond this flat distance (m) a car recycles to the player's area. Must
	# clear the spawn band's own reach (a car staged at spawn_max_dist must not
	# recycle on its first scan) and stay wide enough that a leg's drive-away
	# doesn't yank mid-route constantly. (A GDScript subclass cannot redeclare
	# the inherited export, so the tourist-default 80.0 becomes an `_init`
	# override — T-054; T-178 round 1 raises it for the Ames street reality:
	# the band below reaches 140 m, and the old 100 m radius would thrash it.)
	recycle_radius = 160.0
	# (T-178 round 1) The spawn band over REAL streets: the shipped [30, 70] m
	# was tuned for the Windrow block grid (a block every 32 m) — the resident
	# Ames corridor has NO street within 70 m of the spawn (nearest run:
	# Union Drive at 94.8 m, the band-probe measurement), so the weighted band
	# draw never engaged near the pigeon and every placement rode the
	# nearest-runs fallback. [60, 140] catches the corridor's Union Drive /
	# Morrill Road / Wallace Road fabric while staying inside the raised
	# recycle radius; far-from-traffic anchors still fall back to nearest runs.
	spawn_min_dist = 60.0
	spawn_max_dist = 140.0


## Living cars — tests and the autoplay pilot read these.
func living_cars() -> Array[Car]:
	_cars = _cars.filter(func(car: Car) -> bool: return is_instance_valid(car))
	return _cars.duplicate()


## (T-168) The dev freeze gates the spawn cadence: no recycle scan — and no
## `_replace_car` replacement spawns — into a staged scene. The scan timer
## holds too (the early return skips the accumulation), so `on:false` resumes
## the old rhythm rather than firing an immediate catch-up scan.
func _physics_process(delta: float) -> void:
	if Car.traffic_frozen:
		return
	super(delta)


## (T-168) The `spawn_car` dev verb's entry point — the implementer's read of
## the spawn paths, recorded in the ticket: ONE car NEAR the player through
## the populate loop's own parked path (`_spawn_parked` — the seeded class
## draw under a fresh 1-slot quota, the tailgate wiring, `park_at`, the splat
## relay and the `_cars` registration), so cleanup, crosswalk yield and the
## recycle machinery see it exactly like a populate-seeded car — no orphan
## nodes. (Round 1 review) Placement walks the NEAREST block centers with the
## spawn band ignored and takes the nearest FREE ON-WORLD curb spot overall
## (the T-252 ground guard skips in-massing spots — physics, not a view gate)
## — the old `_blocks_in_band` pool put the dev car 22-24 m out while fleet
## cars sat nearer, so the documented blink-the-spawned-car flow forced a
## stranger. The sightline gate is likewise not consulted — it exists to keep
## gameplay pop-in off-screen, and a dev spawn is meant to be seen. The 1-slot
## class quota makes the draw a deterministic civilian. Returns the new car,
## or null when city/player are missing or none of the nearest blocks has a
## free curb spot (the verb logs the refusal).
func dev_spawn_car() -> Car:
	if city == null or player == null:
		return null
	if city.traffic_graph != null:
		return _dev_spawn_car_graph()
	var anchor := _anchor_flat()
	var ordered := _nearest_blocks(anchor, 8)
	for block in ordered:
		var spots := city.parking_spots(block).duplicate()
		spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return _flat_dist(city.to_global(a.pos), anchor) \
					< _flat_dist(city.to_global(b.pos), anchor))
		for spot in spots:
			var global_spot: Vector3 = city.to_global(spot.pos)
			if _spot_taken(global_spot) or not _stage_ok(global_spot):
				continue ## (T-252) Nearest free ON-WORLD curb spot — physics, not a view gate.
			_begin_class_quota(1)
			return _spawn_parked(block, global_spot, spot.yaw, living_cars().size())
	return null


## Wipes and re-seeds the whole fleet (first boot, city regeneration).
func _populate() -> void:
	for car in _cars:
		if is_instance_valid(car):
			car.release_tailgate() ## (T-114) The anchored bread dies with its car — erased, not orphaned.
			car.queue_free()
	_cars.clear()
	## (T-251) The pending fell-out swaps die with the fleet they belonged to.
	## A stale entry that outlived the restart met the typed retry loop's
	## first line and errored — a coin toss on whether a swap was pending
	## when the restart wiped the fleet (T-230's Gate 2 found it).
	_fell_out.clear()
	## (T-252 round 2) The re-band cooldowns die with the fleet too — the new
	## fleet re-probes the band from scan one.
	_reband_cooldowns.clear()
	if city == null or player == null:
		return
	_rng.seed = city.seed_value
	if city.traffic_graph != null:
		_populate_graph() ## (T-178) The Ames branch — routes over the real streets.
		return
	var anchor := _anchor_flat()
	if city.block_centers.is_empty():
		return
	_block_centers_cache = PackedVector3Array()
	for center in city.block_centers:
		_block_centers_cache.append(city.to_global(center))
	_refresh_watched()
	var made_moving := 0
	_begin_class_quota(target_moving)
	while made_moving < target_moving:
		var block := _pick_block(anchor)
		_spawn_traffic(block, made_moving)
		made_moving += 1
	var made_parked := 0
	var attempts := 0
	_begin_class_quota(target_parked)
	while made_parked < target_parked and attempts < target_parked * 8:
		attempts += 1
		if _try_place_parked(anchor, made_parked, sightline_gate_enabled):
			made_parked += 1
	## (T-128) The least-bad fill: a band whose every curb spot sits inside the
	## avoided cone must not starve the fleet COUNT contract — stage whatever
	## is missing the old way, gate off.
	while made_parked < target_parked and attempts < target_parked * 16:
		attempts += 1
		if _try_place_parked(anchor, made_parked, false):
			made_parked += 1
	## (T-114) The deferred tailgate dressing pass: one idle frame after the
	## populate. BreadSpawner's own populate may run later in the SAME
	## `regenerated` emission and queue-free every crumb it re-seeds around;
	## cars whose anchored crumb died in that wipe re-anchor here, and the
	## alive-check keeps this pass from ever double-dropping over `park_at`'s
	## own drops.
	_dress_tailgates.call_deferred()


## (T-134) The crosswalk yield's senses: the pigeon plus the whole living
## tourist fleet. Re-read on every populate — a re-seeded fleet is new nodes.
## (T-181) Public so Main can re-read it after the zone tourists populate
## (the cars populate first by design — the tailgate-crumb handover — so the
## first refresh ran against an empty tourist list).
func refresh_watched() -> void:
	_refresh_watched()


func _refresh_watched() -> void:
	if traffic_ctrl == null:
		return
	traffic_ctrl.watched.clear()
	if player != null:
		traffic_ctrl.watched.append(player)
	if tourist_spawner != null:
		for tourist in tourist_spawner.living_tourists():
			if is_instance_valid(tourist):
				traffic_ctrl.watched.append(tourist)


## (T-183 round 1) The staging seam's ground guard: a candidate stage point
## must stand ON the world — its xz may not sit inside a massing footprint
## (the world's own `GROUND_COVER_MAX` law, the same read the pedestrian
## zones, the bread spots and the parking dressing already enforce). The
## round-1 review's defect: the churn replacement's curb spots carried NO
## building guard, so a spot inside a building's box depenetrated the car
## DOWNWARD through the 1.0 m ground plate (no floor beneath it) and the
## like-for-like replacement free-fell out of the world — the favor farm's
## restock starved. The sightline gate cannot catch this (it is a view-cone
## test, not an occlusion read); this guard is the structural fix, and
## `Car.fell_out` is the net behind it.
func _stage_ok(global_pos: Vector3) -> bool:
	if city == null or not city.has_method("ground_height"):
		return true ## No ground query (the retired block-grid seam) — no guard.
	return (city as AmesWorld).ground_height(global_pos) \
			<= AmesWorld.GROUND_COVER_MAX


## (T-183 round 1) The `Car.fell_out` answer: swap the lost car like a spent
## one — like-for-like, the fleet count constant. A placement the strict
## gates refuse parks the request in `_fell_out` for the next 0.5 s scan.
func _on_car_fell_out(car: Car) -> void:
	if city == null or not is_instance_valid(car):
		return
	fell_out_count += 1 ## (T-252) The net's count, visible in the autoplay DONE line.
	if not _fell_out.has(car):
		_fell_out.append(car)
	_swap_fell_out()


## The pending fell-out swaps, retried scan-side (the strict-gate placement
## may need a few 0.5 s rounds to find a spot that passes every gate).
func _swap_fell_out() -> void:
	var pending := _fell_out.duplicate()
	_fell_out.clear()
	## (T-251) Untyped on purpose: a TYPED loop header assigns each entry
	## before the validity check below can run, so a car freed while it sat
	## on the list (the restart's wipe, a churn swap) errored right here and
	## dropped every car behind it off the retry list.
	for car in pending:
		if not is_instance_valid(car):
			continue
		if not _replace_car(car):
			_fell_out.append(car)


## Puts a car that drifted beyond the recycle radius back into the spawn band
## — the same node teleports onto a fresh dealt route (the recycle acceptance
## contract, as for tourists T-007). Since T-089 the block draw prefers light
## blocks and traffic rejoins at a probed follow-gap-clear point on the fresh
## route's first leg, so recycled cars stop stuffing full blocks into braking
## queues. Since T-128 every rejoin point also passes the sightline gate (a
## gated draw walks its own first leg, then the band — light blocks first; the
## free drawn point stands as the documented least-bad fallback), so recycled
## cars drive into view instead of popping. (T-147) The far list partitions:
## a car carrying `splatted_once` is despawn-eligible — it churns out of the
## fleet through `_replace_car` instead of teleporting back to a curb to be
## farmed again — while every never-splatted far car takes the teleport arms
## below byte-identical. (T-183 round 1) The scan also services the fell-out
## swaps' strict-gate retries.
func _recycle_far() -> void:
	_swap_fell_out()
	var anchor := _anchor_flat()
	var far: Array[Car] = []
	for car in _cars:
		if is_instance_valid(car) and _flat_dist(car.global_position, anchor) > recycle_radius:
			far.append(car)
	if far.is_empty():
		return
	if city.traffic_graph != null:
		_recycle_far_graph(far) ## (T-178) The Ames branch — the band over real streets.
		return
	var blocks := _blocks_in_band(anchor)
	if blocks.is_empty():
		return
	## (T-147) The duplicate iterates safely while `_replace_car` lands its
	## `_cars` swaps mid-loop; a spent car whose replacement has no
	## gate-passing placement this scan stays put — the next 0.5 s scan retries.
	var pending: Array[Car] = far.duplicate()
	for car in pending:
		if car.splatted_once:
			_replace_car(car)
			continue
		var block: Vector3 = _pick_recycle_block(blocks)
		if car.mode == Car.Mode.PARKED:
			if not _recycle_parked_to(car, block, blocks):
				continue
		else:
			var placement := _route_rejoin(block, car, false)
			if not _sightline_ok(placement.pos) or not _stage_ok(placement.pos):
				var scan := _offscreen_route_rejoin(blocks, car)
				if not scan.is_empty() and _stage_ok(scan.placement.pos):
					block = scan.block
					placement = scan.placement
				elif not _stage_ok(placement.pos):
					continue ## (T-252) No on-world rejoin — the car stays far and retries.
			## else: least-bad — the drawn rejoin stands (in view, on-world).
			car.start_route(placement.pos, placement.points, placement.entries,
					city.to_global(block), _block_centers_cache,
					_encode_grid_node(placement.end))


## (T-147) Swaps one despawn-eligible far car for a FRESH splat-fresh node —
## the churn that keeps the favor economy renewable: the spent car is already
## beyond `recycle_radius` (out of reach) and a fresh like-for-like car takes
## its fleet slot, entering off-screen. The replacement's identity is
## like-for-like, zero RNG: `citizen_class`, `body_color` (civilians keep
## their palette paint, visitors keep their black↔gold paint direction —
## `Car._ready` re-reads the stored color, no new roll) and `pace` carry over,
## `_assign_tailgate` re-hands the cooler + bread service by class — every
## mid-run count stays stable (the 14 + 12 fleet, the class multiset, the
## roundi(target_parked × visitor_share) parked-visitor tailgate crumbs)
## without touching the populate-scoped `_begin_class_quota` machinery.
## Placement is strict-gate, NO least-bad fallback — an in-view stage for a
## REPLACEMENT is a pop: parked entries use the strict finders only
## (`_offscreen_spot` on the drawn block, else `_offscreen_band_spot`) and
## traffic entries re-check the gate after `_route_rejoin` before falling to
## the `_offscreen_route_rejoin` band scan. Place-then-free, never starve:
## only a RESOLVED placement adds the fresh node, stages it, lands the
## `_cars` swap and tears the spent car down (`release_tailgate()` first —
## the `_populate` free-loop precedent, so a parked visitor's crumb never
## orphans — then `queue_free()`; its stop-ledger state releases in its own
## `_exit_tree`). With no gate-passing placement this scan the staged node
## (if any) frees, the spent car stays (the fleet count never dipped), and
## the next 0.5 s scan retries. True when the swap landed.
func _replace_car(spent: Car) -> bool:
	if city.traffic_graph != null:
		return _replace_car_graph(spent)
	var blocks := _blocks_in_band(_anchor_flat())
	if blocks.is_empty():
		return false
	var fresh: Car = car_scene.instantiate()
	fresh.citizen_class = spent.citizen_class
	fresh.body_color = spent.body_color
	fresh.pace = spent.pace
	_assign_tailgate(fresh)
	fresh.traffic = traffic_ctrl ## (T-134) Null when the protocol hatch is off.
	fresh.player = player ## (T-166) The patience-honk gate, before _ready.
	var block: Vector3 = _pick_recycle_block(blocks)
	var placed := false
	if spent.mode == Car.Mode.PARKED:
		var spot: Dictionary = _offscreen_spot(city.parking_spots(block))
		if spot.is_empty():
			var band := _offscreen_band_spot(blocks)
			if not band.is_empty():
				block = band["block"]
				spot = band["spot"]
		if not spot.is_empty():
			add_child(fresh) ## Before park_at — the crumb drop needs the tree.
			fresh.park_at(city.to_global(spot.pos), spot.yaw, city.to_global(block))
			placed = true
	else:
		var placement := _route_rejoin(block, fresh, true)
		if not _sightline_ok(placement.pos) or not _stage_ok(placement.pos):
			var scan := _offscreen_route_rejoin(blocks, fresh)
			if not scan.is_empty() and _stage_ok(scan.placement.pos):
				block = scan.block
				placement = scan.placement
			else:
				## (T-252) No gate-passing on-world rejoin anywhere — keep the
				## spent car (the strict-gate contract, the graph arm's shape).
				placement = {}
		if not placement.is_empty():
			add_child(fresh)
			fresh.start_route(placement.pos, placement.points, placement.entries,
					city.to_global(block), _block_centers_cache,
					_encode_grid_node(placement.end))
			placed = true
	if not placed:
		fresh.free()
		return false
	## The fresh node stands — wire the relays and land the swap.
	fresh.route_exhausted.connect(_on_route_exhausted)
	fresh.splatted.connect(_on_car_splatted)
	_cars.erase(spent)
	_cars.append(fresh)
	spent.release_tailgate()
	spent.queue_free()
	return true


## `_pick_block`'s fallback pool for a far-from-every-block anchor: the whole
## fleet's worth of nearest centers, band ignored (tourists seed 6 groups'
## worth; the fleet needs the larger draw).
func _fallback_blocks(anchor: Vector2) -> Array[Vector3]:
	return _nearest_blocks(anchor, maxi(target_moving, target_parked))


func _spawn_traffic(block_local: Vector3, index: int) -> void:
	var car: Car = car_scene.instantiate()
	_assign_class(car)
	if car.citizen_class == CitizenClass.Kind.CIVILIAN:
		car.body_color = Car.BODY_PALETTE[index % Car.BODY_PALETTE.size()]
	_assign_tailgate(car) ## (T-114) The cooler rides traffic AND parked visitors.
	car.pace = _rng.randf_range(0.9, 1.15)
	car.traffic = traffic_ctrl ## (T-134) Null when the protocol hatch is off — bare pathing.
	car.player = player ## (T-166) The patience-honk gate, before _ready.
	add_child(car)
	# A deterministic seeded route off the block's corner node, staged at a
	# deterministic spread point on its first leg: two cars sharing one leg
	# never start overlapped. Since T-128 the point passes the sightline gate
	# first — a gated spread fraction walks the leg's probe fractions (the
	# least-bad fallback below keeps the spread fraction when none pass).
	var nodes := _deal_nodes(car, _node_beside_block(block_local), -1)
	## The placement walk honours the follow-gap clearance against the block's
	## live cars too — two cars dealt onto the same corner node must never
	## land on the same probe fraction. When a whole dealt route stays inside
	## the sightline window (a short route hugging the player's cone), up to
	## three fresh deals get the same walk before the least-bad fallback
	## stands — the fleet COUNT contract never starves.
	var placement := _route_placement(nodes, city.to_global(block_local), car,
			sightline_gate_enabled, fmod(index * 0.37, 1.0))
	var deals := 1
	while deals < 4 and sightline_gate_enabled \
			and not _sightline_ok(placement.pos):
		nodes = _deal_nodes(car, _node_beside_block(block_local), -1)
		placement = _route_placement(nodes, city.to_global(block_local), car,
				true, fmod(index * 0.37, 1.0))
		deals += 1
	## (T-183 round 1, T-252) The populate's own ground guard — the grid seam
	## mirrors the graph arm's shape: an in-massing rejoin walks the off-screen
	## scan for an on-world stand-in, else the least-bad placement stands (the
	## fleet COUNT contract fills; the net behind the guard is `Car.fell_out`).
	## The shapes stay separate (the round-1 review's crash): the drawn
	## placement is UNBUILT (`{"pos", "nodes"}` — it still needs
	## `_build_route`), the scan's is BUILT (`{"pos", "points", "entries",
	## "end"}` from `_route_rejoin`) and carries its own block — the stage
	## fields are picked per source, never overwritten across shapes.
	var built := _build_route(placement.nodes)
	var stage_pos: Vector3 = placement.pos
	var stage_points: PackedVector3Array = built.points
	var stage_entries: Array[Dictionary] = built.entries
	var stage_end: Vector2i = built.end
	var stage_block := block_local
	if not _stage_ok(placement.pos):
		var scan := _offscreen_route_rejoin(_fallback_blocks(_anchor_flat()),
				car)
		if not scan.is_empty() and _stage_ok(scan.placement.pos):
			stage_block = scan.block
			stage_pos = scan.placement.pos
			stage_points = scan.placement.points
			stage_entries = scan.placement.entries
			stage_end = scan.placement.end
	car.start_route(stage_pos, stage_points, stage_entries,
			city.to_global(stage_block), _block_centers_cache,
			_encode_grid_node(stage_end))
	car.route_exhausted.connect(_on_route_exhausted)
	car.splatted.connect(_on_car_splatted)
	car.fell_out.connect(_on_car_fell_out)
	_cars.append(car)


func _spawn_parked(block_local: Vector3, pos: Vector3, yaw: float, index: int) -> Car:
	var car: Car = car_scene.instantiate()
	_assign_class(car)
	if car.citizen_class == CitizenClass.Kind.CIVILIAN:
		car.body_color = Car.BODY_PALETTE[index % Car.BODY_PALETTE.size()]
	_assign_tailgate(car) ## (T-114) Cooler + bread service; park_at anchors the crumb.
	car.player = player ## (T-166) The patience-honk gate, before _ready.
	add_child(car)
	car.park_at(pos, yaw, city.to_global(block_local))
	car.splatted.connect(_on_car_splatted)
	car.fell_out.connect(_on_car_fell_out)
	_cars.append(car)
	return car ## (T-168) Handed back so the dev verb can ack the spawned node.


## (T-114) Hands a freshly built car its tailgate state before _ready: visitor
## cars haul the cooler (parked AND traffic) and — when a bread service is
## wired — anchor their stealable crumb while parked. Civilians and superfans
## haul nothing.
func _assign_tailgate(car: Car) -> void:
	car.has_cooler = car.citizen_class == CitizenClass.Kind.VISITOR
	car.bread_spawner = bread_spawner


## (T-114) The deferred tailgate dressing pass: re-anchors every parked
## visitor car whose crumb died since its park_at (the BreadSpawner populate
## wiping-and-reseeding in the same `regenerated` emission is the one case).
## Cars whose crumb is still valid are skipped, so this pass and `park_at`
## can never double-drop.
func _dress_tailgates() -> void:
	for car in _cars:
		if is_instance_valid(car) and car.mode == Car.Mode.PARKED \
				and car.citizen_class == CitizenClass.Kind.VISITOR \
				and not car.tailgate_crumb_alive():
			car._redress_crumb()


## The seeded citizen-class draw (T-113): the class counts are the share
## knobs' exact integer rounding (opened by `_begin_class_quota`), and one
## roll off the spawner's own `_rng` stream per spawn picks WHICH car wears
## which uniform — a sequential draw without replacement, so the tallies land
## exactly on the quotas while the assignment stays seeded (same seed, same
## multiset). A second roll picks the visitor's paint direction (gold body →
## black banner, black body → gold banner, drawn in `Car._ready`). Civilians
## keep the palette round-robin draw. Class is fixed at populate and never
## re-rolled on recycle: the same car keeps its paint when teleported.
func _assign_class(car: Car) -> void:
	var roll: float = _rng.randf() * float(_class_slots_left)
	if roll < float(_superfans_left):
		car.citizen_class = CitizenClass.Kind.SUPERFAN
		car.body_color = CitizenClass.SUPERFAN_CARDINAL
		_superfans_left -= 1
	elif roll < float(_superfans_left + _visitors_left):
		car.citizen_class = CitizenClass.Kind.VISITOR
		car.body_color = CitizenClass.VISITOR_BLACK \
				if _rng.randf() < 0.5 else CitizenClass.TEAM_GOLD
		_visitors_left -= 1
	else:
		car.citizen_class = CitizenClass.Kind.CIVILIAN
	_class_slots_left -= 1


## Opens one populate loop's class quotas (T-113): `slots` draws will land
## exactly roundi(slots · share) superfans and visitors, civilians the
## remainder.
func _begin_class_quota(slots: int) -> void:
	_class_slots_left = slots
	_superfans_left = roundi(float(slots) * superfan_share)
	_visitors_left = clampi(roundi(float(slots) * visitor_share), 0,
			slots - _superfans_left)


func _on_car_splatted(car: Car) -> void:
	honk_count += 1
	car_splatted.emit(car)


## --- placement helpers -----------------------------------------------------


## Flat (XZ) distance between two world positions.
func _flat_dist_pos(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## --- route dealing (T-134) -------------------------------------------------


## The grid node at a block's minimum corner — a dealt route's start. Blocks
## sit between nodes: block index (i, j) has corner node (i, j) on the grid.
func _node_beside_block(block_local: Vector3) -> Vector2i:
	var half := float(city.blocks_per_side - 1) * 0.5
	return Vector2i(roundi(block_local.x / city.block_pitch + half),
			roundi(block_local.z / city.block_pitch + half))


## One seeded route draw off this spawner's own `_rng` stream: the leg count
## from the car's Routes exports, the turn weights from the same group, the
## initial heading random (`initial_dir` < 0) or pinned (extensions — the car's
## live heading, so a dealt route never U-turns). Two-ish draws per deal.
func _deal_nodes(car: Car, start: Vector2i, initial_dir: int) -> Array[Vector2i]:
	var legs := _rng.randi_range(car.route_legs_min, car.route_legs_max)
	var weights := {
		"straight": car.straight_weight,
		"right": car.right_weight,
		"left": car.left_weight,
	}
	return city.route_from(start, legs, _rng, weights, initial_dir)


## The grid-direction index of a node step.
func _dir_index(step: Vector2i) -> int:
	for d in 4:
		if City.ROUTE_DIRS[d] == step:
			return d
	return 0


## One stop entry for the car's `stops` walk — the node, its approach axis,
## the turn made there, the stop-line center (where the NOSE halts), the car
## center point that puts the nose on the line, the turn waypoint, and the
## node's padded crosswalk bands — all in GLOBAL coords (the car never sees
## the City). `exit_dir` is the leg leaving the node (its own `dir` when the
## route ends here).
func _stop_entry(node: Vector2i, dir: int, turn: int, exit_dir: int) -> Dictionary:
	var a := City.ROUTE_DIR_VECS[dir]
	var line_local := city.route_lane_point(node, dir, City.STOP_LINE_OUTSET)
	var corner_local := city.route_corner(node, dir, exit_dir) if turn != 0 \
			else city.road_node_pos(node)
	var bands: Array[Rect2] = []
	for rect in city.crosswalk_band_rects(node):
		var origin := city.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
		bands.append(Rect2(Vector2(origin.x, origin.z), rect.size))
	return {
		"node": node,
		"pos": city.to_global(city.road_node_pos(node)),
		"dir": dir,
		"turn": turn,
		"line": city.to_global(line_local),
		"corner": city.to_global(corner_local),
		"bands": bands,
		"registered": false,
		"committed": false,
		"center": city.to_global(line_local) - a * Car.HALF_LENGTH,
	}


## Builds a dealt route's driving data from its node list: the open waypoint
## path (`points` — turn corners plus the final leg's exit point, a mid-leg
## lead point when the route never turns), the same list WITHOUT the lead for
## extensions (`tail`), the stop `entries` (provisionally straight at the end
## node — the extension deals the real turn), the leg `dirs` and the `end`
## node. The spawner owns the City reference; the car receives globals.
func _build_route(nodes: Array[Vector2i]) -> Dictionary:
	var dirs: Array[int] = []
	for i in range(1, nodes.size()):
		dirs.append(_dir_index(nodes[i] - nodes[i - 1]))
	var entries: Array[Dictionary] = []
	for i in range(1, nodes.size()):
		var turn := 0
		var exit_dir := dirs[i - 1] ## The route ends here: the exit is straight on.
		if i < dirs.size():
			turn = city.route_relative_turn(dirs[i - 1], dirs[i])
			exit_dir = dirs[i]
		entries.append(_stop_entry(nodes[i], dirs[i - 1], turn, exit_dir))
	var points := PackedVector3Array()
	var tail := PackedVector3Array()
	for i in range(1, nodes.size()):
		if entries[i - 1].turn != 0:
			points.append(entries[i - 1].corner)
			tail.append(entries[i - 1].corner)
	var exit_point := city.to_global(city.route_lane_point(nodes[nodes.size() - 1],
			dirs[dirs.size() - 1], -14.0))
	points.append(exit_point)
	tail.append(exit_point)
	if points.size() < 2:
		## An all-straight route has no corners: one mid-leg lead point keeps
		## the path steerable (>= 2 waypoints). It never rides `tail` — an
		## extension appends from the end node onward only.
		points.insert(0, city.to_global(
				city.route_lane_point(nodes[0], dirs[0], -16.0)))
	return {
		"points": points,
		"tail": tail,
		"entries": entries,
		"dirs": dirs,
		"end": nodes[nodes.size() - 1],
	}


## The direction the car's route currently ends on — the last stop entry's
## approach axis (an extension pins the next deal's initial heading to it).
func _last_leg_dir(car: Car) -> int:
	return car.stops[car.stops.size() - 1].dir


## (T-178) The grid node <-> int encoding at the Windrow seam: the car's
## `route_end_node` carries ONE int for both route systems (a graph node id on
## Ames, the encoded Vector2i here — grid indices are ≤ 8, so 4096 per row is
## unambiguous).
const GRID_NODE_ROW := 4096


static func _encode_grid_node(node: Vector2i) -> int:
	return node.y * GRID_NODE_ROW + node.x


static func _decode_grid_node(id: int) -> Vector2i:
	return Vector2i(id % GRID_NODE_ROW, id / GRID_NODE_ROW)


## The route-exhaustion handler: deal a fresh route FROM the car's end node
## (its live heading pinned as the initial direction — never a U-turn) and
## append it through `Car.extend_route`. Continuous driving, no teleport.
func _on_route_exhausted(car: Car) -> void:
	if city == null or not is_instance_valid(car) or car.stops.is_empty():
		return
	if city.traffic_graph != null:
		_on_route_exhausted_graph(car)
		return
	var last_dir := _last_leg_dir(car)
	var nodes := _deal_nodes(car, _decode_grid_node(car.route_end_node), last_dir)
	var built := _build_route(nodes)
	var turn_at_end := 0
	if not built.dirs.is_empty():
		turn_at_end = city.route_relative_turn(last_dir, built.dirs[0])
	car.extend_route(built.tail, built.entries, turn_at_end,
			_encode_grid_node(built.end))


## A point at fraction (0..1) along a segment — the route-leg analogue of the
## old loop fractions (T-089's probed rejoin shape, on legs).
func _segment_point(a: Vector3, b: Vector3, fraction: float) -> Vector3:
	return a.lerp(b, clampf(fraction, 0.0, 1.0))


## A placement point on a dealt route: walks the route's legs in order (leg 1
## first), probing `recycle_probe_count` evenly spaced fractions of each leg's
## mid-lane segment — the first fraction that passes the sightline gate (with
## `gate`) AND the follow-gap clearance (when `clear_block` is a real block
## center) wins, and the route is REBASED to that leg: the dropped lead nodes
## leave behind exactly the entries and waypoints the car starts past, so a
## car staged mid-route is clean. When every probe fails, leg 1's `spread`
## fraction stands — the documented least-bad fallback that keeps the fleet
## COUNT contract from ever starving. Deterministic, RNG-free (the spread
## fraction carries the caller's draw).
func _route_placement(nodes: Array[Vector2i], clear_block: Vector3, mover: Car,
		gate: bool, spread: float) -> Dictionary:
	var dirs: Array[int] = []
	for i in range(1, nodes.size()):
		dirs.append(_dir_index(nodes[i] - nodes[i - 1]))
	var probes := maxi(recycle_probe_count, 1)
	var anchor := _anchor_flat()
	for k in dirs.size():
		var d := dirs[k]
		var seg_a := city.to_global(city.route_lane_point(nodes[k], d, 11.0))
		var seg_b := city.to_global(city.route_lane_point(nodes[k + 1], d, 11.0))
		for p in 2 * probes: ## Denser than the recycle knob: two per probe step.
			var fraction := float(p) / float(2 * probes)
			if k == 0 and p == 0:
				fraction = spread ## The caller's deterministic spread first.
			var candidate := _segment_point(seg_a, seg_b, fraction)
			## A placement beyond the recycle radius of the player would be
			## re-recycled on the next scan — never stage one there.
			if player != null and _flat_dist(candidate, anchor) > recycle_radius:
				continue
			if (not gate or _sightline_ok(candidate)) \
					and (clear_block == Vector3.INF
							or _probe_clear(candidate, clear_block, mover)):
				var subset: Array[Vector2i] = []
				for i in range(k, nodes.size()):
					subset.append(nodes[i])
				return {"pos": candidate, "nodes": subset}
	var d0: int = dirs[0]
	var fallback := _segment_point(
			city.to_global(city.route_lane_point(nodes[0], d0, 11.0)),
			city.to_global(city.route_lane_point(nodes[1], d0, 11.0)), spread)
	return {"pos": fallback, "nodes": nodes.duplicate()}


## A fresh dealt route's rejoin for one traffic car: one seeded deal off the
## block's node plus a gate/clear placement walk over the route's legs (see
## `_route_placement`). The fallback roll (one `_rng` draw) fires only when
## every probed fraction on every leg fails — the T-089 documented least-bad
## fallback.
func _route_rejoin(block_local: Vector3, mover: Car, gate: bool) -> Dictionary:
	var start := _node_beside_block(block_local)
	var nodes := _deal_nodes(mover, start, -1)
	var placement := _route_placement(nodes, city.to_global(block_local), mover,
			gate, _rng.randf())
	var built := _build_route(placement.nodes)
	return {"pos": placement.pos, "points": built.points,
			"entries": built.entries, "end": built.end}


## A recycled traffic car's gate-passing rejoin: scans the band — light blocks
## first (T-089's preference, T-128's scan), natural order inside each group —
## for the first block whose leg walk lands an off-screen placement ON THE
## WORLD (the T-252 ground guard in the walk's own acceptance — a scan that
## stops on an in-massing first hit hands every caller a stage the guards
## then reject wholesale, the same defect the graph scan had). Returns
## {"block": city-local center, "placement": rejoin} — empty when no band
## block offers one (the caller keeps the drawn placement — the documented
## least-bad fallback).
func _offscreen_route_rejoin(blocks: Array[Vector3], mover: Car) -> Dictionary:
	for block in _band_blocks_light_first(blocks):
		var placement := _route_rejoin(block, mover, true)
		if _sightline_ok(placement.pos) and _stage_ok(placement.pos):
			return {"block": block, "placement": placement}
	return {}


## The block a recycled car draws onto (T-089): rings already holding
## `ring_traffic_soft_cap` traffic cars are skipped while any band ring is
## lighter — uniform draws kept stuffing the same full rings until the whole
## band read as one parked wall. Still one `_rng` draw per recycled car from
## the spawner's own stream; when every band ring is at cap, the draw spans
## all band blocks exactly as before.
func _pick_recycle_block(blocks: Array[Vector3]) -> Vector3:
	var pool := blocks
	var light := _light_ring_blocks(blocks)
	if not light.is_empty():
		pool = light
	return pool[_rng.randi_range(0, pool.size() - 1)]


## The band blocks whose rings hold fewer than `ring_traffic_soft_cap` traffic
## cars (T-089) — `_pick_recycle_block`'s preferred pool and the T-128 gate
## scan's preferred order, extracted so the two can never drift apart.
func _light_ring_blocks(blocks: Array[Vector3]) -> Array[Vector3]:
	var traffic_per_ring := {}
	for car in _cars:
		if is_instance_valid(car) and car.mode == Car.Mode.TRAFFIC:
			traffic_per_ring[car.block_center] = int(traffic_per_ring.get(car.block_center, 0)) + 1
	var light: Array[Vector3] = []
	for block in blocks:
		if int(traffic_per_ring.get(city.to_global(block), 0)) < ring_traffic_soft_cap:
			light.append(block)
	return light


## Band blocks ordered light-rings-first (T-089's preference, T-128's scan):
## the light pool in natural order, then the rest. When every ring is at cap
## (or none is), the natural order stands — the scan's deterministic, RNG-free
## walk order.
func _band_blocks_light_first(blocks: Array[Vector3]) -> Array[Vector3]:
	var light := _light_ring_blocks(blocks)
	if light.is_empty() or light.size() == blocks.size():
		return blocks
	var order: Array[Vector3] = []
	order.append_array(light)
	for block in blocks:
		if not light.has(block):
			order.append(block)
	return order


## True when `probe` sits at least `mover.follow_gap` away (flat, center to
## center) from every traffic car assigned to the `block_global` block — the
## car being placed excepted: its old body teleports away with the rejoin.
## True when `probe` sits at least `mover.follow_gap` away (flat, center to
## center) from every OTHER living traffic car — FLEET-WIDE since the T-178
## round-1 review: the old block-key grouping (`car.block_center ==
## block_global`) let two cars dealt onto the same lane through different
## first edges never see each other, and they staged exactly coincident —
## fused bodies that the follow-gap then pins forever (each is the other's
## front-zone blocker). A follow-gap clearance is a LANE fact, not a block
## one; with 26 cars the flat scan is trivial. The grid seam's callers still
## pass their block (the parameter stays for signature stability; the check
## is a strict superset of the old one).
func _probe_clear(probe: Vector3, block_global: Vector3, mover: Car) -> bool:
	for car in _cars:
		if not is_instance_valid(car) or car == mover:
			continue
		if car.mode == Car.Mode.TRAFFIC:
			## Traffic neighbours: the follow-gap clearance (a queue hold).
			if _flat_dist_pos(probe, car.global_position) < mover.follow_gap:
				return false
		elif car.mode == Car.Mode.PARKED:
			## (T-178 round 2) PARKED cars are solid too — a candidate within
			## physical contact of a parked body can never stage (the
			## lane/curb separation is 2.45 m; the contact floor 1.9 + 0.4
			## margin sits just under it, so clean lane spots pass and true
			## overlaps are refused).
			if _flat_dist_pos(probe, car.global_position) < 2.3:
				return false
	return true


## The flat distance from `probe` to the NEAREST other living traffic car
## (INF when alone) — the placement fallback's max-clearance read.
func _min_car_dist(probe: Vector3, mover: Car) -> float:
	var best := INF
	for car in _cars:
		if not is_instance_valid(car) or car == mover:
			continue
		if car.mode != Car.Mode.TRAFFIC:
			continue
		best = minf(best, _flat_dist_pos(probe, car.global_position))
	return best


## True when a living parked car already sits within a car length of `pos` —
## two cars never share one curb space.
func _spot_taken(pos: Vector3) -> bool:
	for car in _cars:
		if is_instance_valid(car) and car.mode == Car.Mode.PARKED \
				and car.global_position.distance_to(pos) < 4.5:
			return true
	return false


## --- the sightline gate (T-128) --------------------------------------------


## The gate's flat view direction: the chase camera's LIVE basis (the damped
## rig yaw) projected on the XZ plane — pitch and roll never bend a horizontal
## cone. The player's own facing stands in when no camera rides the rig.
func _view_dir_flat() -> Vector2:
	if _camera_rig == null and player != null:
		for child in player.get_children():
			if child is ChaseCamera:
				_camera_rig = child
				break
	var fwd := Vector3.ZERO
	if _camera_rig != null:
		fwd = -_camera_rig.global_transform.basis.z
	elif player != null:
		fwd = -player.global_transform.basis.z
	var flat := Vector2(fwd.x, fwd.z)
	if flat.length() > 0.1:
		return flat.normalized()
	return Vector2(0.0, -1.0) ## The spawn corridor's facing — a finite last resort.


## The ONE sightline acceptance both placement paths call: true when `pos` may
## take a car — the gate is off (the `sightline_gate_enabled` escape hatch),
## the point sits at/beyond `spawn_sightline_max` of the player, or it lies
## outside the chase camera's horizontal cone (`spawn_avoid_cone_deg`
## half-angle). Cheap flat dot products, no raycasts.
func _sightline_ok(pos: Vector3) -> bool:
	if not sightline_gate_enabled or player == null:
		return true
	var offset := Vector2(pos.x - player.global_position.x,
			pos.z - player.global_position.z)
	if offset.length() >= spawn_sightline_max:
		return true
	if offset.length() < 0.001:
		return false ## At the player's feet is the worst pop there is.
	return offset.normalized().dot(_view_dir_flat()) <= cos(deg_to_rad(spawn_avoid_cone_deg))


## One parked-placement attempt of the populate loop: the seeded two-draw
## (band block, curb spot), with the drawn spot's taken-skip exactly as
## pre-T-128 and — gate ON — a gated drawn spot walking its own block's spots
## for a free, gate-passing one. False when nothing placeable came out of the
## draw (the caller's attempt is spent; the loop retries). `gate` false stages
## the old way — the escape hatch, and the least-bad fill's mode.
func _try_place_parked(anchor: Vector2, index: int, gate: bool) -> bool:
	var block := _pick_block(anchor)
	var spots := city.parking_spots(block)
	var spot: Dictionary = spots[_rng.randi_range(0, spots.size() - 1)]
	var global_spot: Vector3 = city.to_global(spot.pos)
	if _spot_taken(global_spot):
		return false
	## (T-252) The ground guard on the grid seam's parked draw too — a spot
	## inside a massing is refused and the attempt spent (the caller retries).
	if not _stage_ok(global_spot):
		return false
	if gate and not _sightline_ok(global_spot):
		var offscreen := _offscreen_spot(spots)
		if offscreen.is_empty():
			return false
		spot = offscreen
		global_spot = city.to_global(spot.pos)
	_spawn_parked(block, global_spot, spot.yaw, index)
	return true


## A recycled parked car's re-park: the seeded block draw + spot draw (one
## `_rng` pair, T-054/T-089 shape) when the drawn spot is free and passes the
## gate; a gated drawn spot walks its own block first, then the band scan.
## False only when the drawn spot was taken and nothing gate-passing exists
## anywhere in the band — the caller's `continue` retries next scan, the
## taken-spot precedent.
func _recycle_parked_to(car: Car, block: Vector3, blocks: Array[Vector3]) -> bool:
	var spots := city.parking_spots(block)
	var spot: Dictionary = spots[_rng.randi_range(0, spots.size() - 1)]
	var global_spot: Vector3 = city.to_global(spot.pos)
	if _spot_taken(global_spot):
		return false
	## (T-252) The ground guard rides the grid seam's re-park: a drawn spot
	## inside a massing walks the same chain as a gated one, and when the walk
	## finds nothing on-world the car keeps its spot for the next scan — never
	## staged inside a footprint (the T-183 r1 depenetration, one chain, no
	## arm left out).
	var drawn_bad := not _sightline_ok(global_spot) or not _stage_ok(global_spot)
	if drawn_bad:
		var walked := _offscreen_spot(spots)
		if not walked.is_empty():
			spot = walked
			global_spot = city.to_global(spot.pos)
		else:
			var band := _offscreen_band_spot(blocks)
			if not band.is_empty():
				block = band["block"]
				spot = band["spot"]
				global_spot = city.to_global(spot.pos)
			elif not _stage_ok(global_spot):
				return false ## The drawn spot is inside a massing — retry next scan.
		## else: least-bad — the free drawn spot stands (in view, on-world).
	car.park_at(global_spot, spot.yaw, city.to_global(block))
	return true


## The first curb spot on one block that is free AND passes the sightline
## gate AND stands on the world (the T-252 ground guard — one chain, no arm
## left out) — the walk a gated drawn spot falls back to. Empty when every
## spot on the block is taken, still inside the window, or inside a massing.
## Deterministic, RNG-free.
func _offscreen_spot(spots: Array[Dictionary]) -> Dictionary:
	for spot in spots:
		var global_spot: Vector3 = city.to_global(spot.pos)
		if not _spot_taken(global_spot) and _sightline_ok(global_spot) \
				and _stage_ok(global_spot):
			return spot
	return {}


## The band-wide parked fallback: the first free, gate-passing curb spot
## across the whole band, blocks in `_band_blocks_light_first` order, spots in
## spot order. Returns {"block": city-local center, "spot": spot} — empty when
## no band block offers one. Deterministic, RNG-free.
func _offscreen_band_spot(blocks: Array[Vector3]) -> Dictionary:
	for block in _band_blocks_light_first(blocks):
		var found := _offscreen_spot(city.parking_spots(block))
		if not found.is_empty():
			return {"block": block, "spot": found}
	return {}


## --- the Ames traffic-graph branch (T-178) ---------------------------------
##
## The resident world's fleet machinery: everything above that walked the
## Windrow block grid walks the `AmesTrafficGraph` here — spawn-band edges
## instead of band blocks, dealt directed-lane routes instead of node-grid
## walks, curb spots off the real centerlines instead of `City.parking_spots`.
## The class quotas, the tailgate wiring, the sightline gate, the follow-gap
## probe and the dev-verb contract are the SAME machinery (shared helpers,
## not copies).


## The spawn band's weighted edge draw: one `_rng.randf()` over the directed
## edges whose centerline rides inside [spawn_min_dist, spawn_max_dist] of the
## anchor, weighted by `edge_weight` (street class × district — the density
## law). Band empty → the nearest runs' edges (both directions), the
## far-from-traffic fallback the grid path mirrors with `_fallback_blocks`.
func _draw_band_edge(anchor: Vector2) -> int:
	var graph := city.traffic_graph
	var lxz := _anchor_local_xz(anchor)
	var band := graph.edges_in_band(lxz.x, lxz.y, spawn_min_dist, spawn_max_dist)
	if band.is_empty():
		for near: Dictionary in graph.nearest_runs(lxz.x, lxz.y,
				maxi(target_moving, target_parked)):
			band.append(int(near["run"]) * 2)
			band.append(int(near["run"]) * 2 + 1)
	var total := 0.0
	var totals := PackedFloat64Array()
	for e: int in band:
		total += graph.edge_weight(e)
		totals.append(total)
	var roll := _rng.randf() * total
	var pick: int = band[band.size() - 1]
	for i in band.size():
		if roll <= totals[i]:
			pick = band[i]
			break
	return pick


## The car's Routes exports as the graph deal's weight dictionary — the same
## knob the grid deal reads.
func _graph_weights(car: Car) -> Dictionary:
	return {
		"straight": car.straight_weight,
		"right": car.right_weight,
		"left": car.left_weight,
	}


## The anchor (player flat, global) in world-local XZ — the graph's frame.
func _anchor_local_xz(anchor: Vector2) -> Vector2:
	var l := city.to_local(Vector3(anchor.x, 0.0, anchor.y))
	return Vector2(l.x, l.z)


## The follow-gap grouping key for one directed edge: its run's midpoint
## (global) — the Ames stand-in for the grid path's block center.
func _edge_block_global(edge: int) -> Vector3:
	var mid: Vector2 = city.traffic_graph.run_mid(edge / 2)
	return city.to_global(Vector3(mid.x, 0.0, mid.y))


## A run's midpoint as a world-local Vector3 — `_spawn_parked`'s block local.
func _run_block_local(run_id: int) -> Vector3:
	var mid: Vector2 = city.traffic_graph.run_mid(run_id)
	return Vector3(mid.x, 0.0, mid.y)


## One graph dealt route's driving data (the grid `_build_route`'s shape):
## `points` — the open waypoint path from `leg1_next` (the placement vertex)
## onward: the first leg's remaining lane vertices, then per junction the
## turn corner and the next leg's lane vertices; `tail` — the same list
## WITHOUT the first leg's lead (an extension appends from the end node
## onward, through the corner the dealt route turns at); `entries` — one stop
## entry per JUNCTION node still ahead (splices and corners carry no stop);
## `end` — the route's last node. All positions global.
func _build_route_graph(start_node: int, route: PackedInt32Array,
		leg1_next: int, in_edge: int) -> Dictionary:
	var graph := city.traffic_graph
	var points := PackedVector3Array()
	var lane0 := graph.edge_points(route[0])
	for i in range(leg1_next, lane0.size()):
		points.append(city.to_global(Vector3(lane0[i].x, 0.0, lane0[i].y)))
	## The shared body: legs 2..n's lane vertices (their at-node first point
	## skipped — the corner waypoint or the straight through-point bridges)
	## and every real turn corner. The tail prepends the leading corner for
	## extensions and rides leg 1 from its second vertex.
	var body := PackedVector3Array()
	var entries: Array[Dictionary] = []
	for k in route.size():
		var node: int = graph.edge_to(route[k])
		var out_edge: int = route[k + 1] if k + 1 < route.size() else -1
		if k > 0:
			var lane := graph.edge_points(route[k])
			for i in range(1, lane.size()):
				body.append(city.to_global(Vector3(lane[i].x, 0.0, lane[i].y)))
		if out_edge >= 0 \
				and graph.turn_of(route[k], out_edge) != City.ROUTE_TURN_STRAIGHT:
			body.append(city.to_global(graph.corner_local(node, route[k], out_edge)))
		if graph.node_stops(node):
			entries.append(_stop_entry_graph(node, route[k], out_edge))
	points.append_array(body)
	var tail := PackedVector3Array()
	if in_edge >= 0 \
			and graph.turn_of(in_edge, route[0]) != City.ROUTE_TURN_STRAIGHT:
		tail.append(city.to_global(graph.corner_local(start_node, in_edge, route[0])))
	for i in range(1, lane0.size()):
		tail.append(city.to_global(Vector3(lane0[i].x, 0.0, lane0[i].y)))
	tail.append_array(body)
	if points.size() < 2: ## Degenerate one-point path: one lead keeps it steerable.
		points.insert(0, city.to_global(Vector3(lane0[0].x, 0.0, lane0[0].y)))
	return {
		"points": points,
		"tail": tail,
		"entries": entries,
		"end": graph.edge_to(route[route.size() - 1]),
	}


## One stop entry for the car's `stops` walk over the graph — the grid
## `_stop_entry`'s fields, with the real approach `axis` (the protocol's
## direction read), the leg's speed-class `cruise` and the arriving directed
## `edge` (the extension deal's continuity), the leg's REAL lane geometry
## (`lane_off` / `half_width`, T-179 — the careful-pass corridor gates and
## the asphalt clamp derive their lane-local bounds from it, the `cruise`
## stamp precedent) and the junction's box radius (`box_radius` — the
## force-commit occupancy check's half-diagonal over the node's widest
## arm). (T-180) The stop line rides the ADAPTED outset (`stop_outset_for_
## edge` — lane_off + 7.3, the T-134 law at the measured width, the same
## derivation the world's painted bar runs), so the nose halts ON the paint;
## at a PINNED corner the entry carries the node's REAL oriented crosswalk
## bands (`{center, axis, half_along, half_across}` in global XZ — the yield
## reads them, the paint renders exactly that rect) and, at a SIGNAL corner,
## its `signal_group` (the two-phase cycle `TrafficControl` runs). Unpinned
## corners keep empty bands. All in GLOBAL coords.
func _stop_entry_graph(node: int, in_edge: int, out_edge: int) -> Dictionary:
	var graph := city.traffic_graph
	var axis := graph.edge_axis(in_edge)
	var axis_global: Vector3 = city.global_transform.basis * axis
	var turn := 0
	if out_edge >= 0:
		turn = graph.turn_of(in_edge, out_edge)
	var line_local := graph.stop_line_local(node, in_edge,
			graph.stop_outset_for_edge(in_edge))
	var corner_local := graph.through_local(node, in_edge) if turn == 0 \
			else graph.corner_local(node, in_edge, out_edge)
	var bands: Array = []
	if graph.node_is_pinned(node):
		var geo := graph.approach_geometry(node, in_edge)
		var band: Dictionary = geo["band"]
		var band_center_local := Vector3(band["center"].x, 0.0, band["center"].y)
		var band_center_global := city.to_global(band_center_local)
		var band_axis_local := Vector3(band["axis"].x, 0.0, band["axis"].y)
		var band_axis_global := city.global_transform.basis * band_axis_local
		bands.append({
			"center": Vector2(band_center_global.x, band_center_global.z),
			"axis": Vector2(band_axis_global.x, band_axis_global.z).normalized(),
			"half_along": float(band["half_along"]),
			"half_across": float(band["half_across"]),
		})
	var entry := {
		"node": node,
		"pos": city.to_global(graph.node_pos(node)),
		"axis": axis_global,
		"turn": turn,
		"line": city.to_global(line_local),
		"corner": city.to_global(corner_local),
		"bands": bands,
		"registered": false,
		"committed": false,
		"center": city.to_global(line_local) - axis_global * Car.HALF_LENGTH,
		"cruise": graph.edge_cruise(in_edge),
		"edge": in_edge,
		"lane_off": graph.edge_lane_off(in_edge),
		"half_width": graph.edge_half_width(in_edge),
		"box_radius": graph.node_extent(node) * sqrt(2.0),
	}
	if graph.node_is_pinned(node) and graph.intersection_is_signal(
			graph.node_intersection(node)):
		entry["signal_group"] = graph.approach_signal_group(node, in_edge)
	return entry


## One dealt route's placement walk (the grid `_route_placement` over real
## geometry): per leg in order, the lane polyline's vertices and the midpoints
## before them — the first candidate that passes the sightline gate (with
## `gate`) AND the follow-gap clearance wins, and the route REBASES to that
## leg ({pos, leg, next} — the dropped lead legs leave behind exactly the
## entries and waypoints the car starts past). Every probe failed → the
## spread-nearest vertex of leg 1 stands — the documented least-bad fallback
## that keeps the fleet COUNT contract from ever starving. Deterministic,
## RNG-free (the spread fraction carries the caller's draw).
## (T-252 round 2) `radius_only` runs pass 1 alone and answers {} when it
## yields nothing — no pass 2, no saturation rung, no lane0 fallback: the
## re-band scan's cheap per-edge probe, priced so scanning the whole band
## never costs a deal + far-fallback walk per edge (the gate box's
## `density_cpu_budget` spike). Full walks stay the re-banded car's prize.
func _route_placement_graph(route: PackedInt32Array, block_global: Vector3,
		mover: Car, gate: bool, spread: float,
		radius_only: bool = false) -> Dictionary:
	var graph := city.traffic_graph
	var anchor := _anchor_flat()
	## (T-178 round 1) The placement ladder, built so NO rung can stage two
	## cars on one point. Two passes: pass 1 keeps the recycle-radius guard
	## (a car staged beyond it would be re-recycled on the first scan), pass
	## 2 re-walks WITHOUT it — the guard can COLLAPSE the candidate space (a
	## deal whose every in-radius candidate already holds a car used to fall
	## through to a single-point fallback and stage EXACTLY coincident: the
	## fused-pile review's 5-car pile), and staging beyond the band is the
	## honest overflow the 0.5 s recycle scan re-bands. Every fallback rung
	## requires the follow-gap clearance (`_probe_clear`) — a candidate a car
	## already occupies can never win — except the last-resort saturation
	## rung, which takes the globally largest clearance instead (only
	## reachable when cars cover every candidate; never an exact coincidence
	## in practice, and strictly better than the old unconditioned lane0[0]).
	## Ties break earliest candidate; zero RNG of their own (the caller's
	## spread draw keeps feeding the stream).
	var sat_best := {}
	var sat_best_d := -INF
	## (T-178 round 2) A candidate inside the subset route's FIRST stop-line
	## window (within this distance of the first node along the lane) may
	## never stage a car: the car would land at or past its own stop line,
	## where the four-way-stop brake cap reads 0 and the [−3, +1] m
	## registration window can never fire — the car holds forever,
	## unregistered, and the queue behind it dies (the round-2 review's
	## corridor lock). (T-180) The window rides the leg's ADAPTED stop outset
	## (lane_off + 7.3, the T-134 law at the measured width) + nose 2.2 +
	## 1.0 m margin — 12.5 m on a residential street, 19.5 m on Lincoln Way.
	const STAGE_LINE_MARGIN := Car.HALF_LENGTH + 1.0
	for radius_guarded in ([true] if radius_only else [true, false]):
		var spread_clear := {}
		var spread_clear_d := INF
		var clearest := {}
		var clearest_d := -INF
		for k in route.size():
			var lane := graph.edge_points(route[k])
			## Arc distance from each lane vertex to the leg's end (the first
			## node of this subset) — the stop-line window test below.
			var to_end := PackedFloat64Array()
			to_end.resize(lane.size())
			var acc := 0.0
			for vi in range(lane.size() - 1, -1, -1):
				if vi < lane.size() - 1:
					acc += lane[vi].distance_to(lane[vi + 1])
				to_end[vi] = acc
			for i in range(1, lane.size()):
				for ci in 2: ## The midpoint before vertex i, then vertex i itself.
					var t := 0.5 if ci == 0 else 1.0
					var cand := lane[i - 1].lerp(lane[i], t)
					var next_idx: int = i if ci == 0 else i + 1
					## The candidate's own arc distance to the leg end, against
					## the leg's own stop-line window (the adapted outset).
					var cand_to_end: float = lerpf(to_end[i - 1], to_end[i], t)
					if cand_to_end < graph.stop_outset_for_edge(route[k]) \
							+ STAGE_LINE_MARGIN:
						continue
					var gp := city.to_global(Vector3(cand.x, 0.0, cand.y))
					if radius_guarded and player != null \
							and _flat_dist(gp, anchor) > recycle_radius:
						continue
					var clear := _probe_clear(gp, block_global, mover)
					var clearance := _min_car_dist(gp, mover)
					if clearance > sat_best_d:
						sat_best_d = clearance
						sat_best = {"pos": gp, "leg": k, "next": next_idx}
					if not clear:
						continue
					if (not gate or _sightline_ok(gp)):
						return {"pos": gp, "leg": k, "next": next_idx}
					if k == 0:
						var d := absf(float(i - 1) + t
								- spread * float(lane.size() - 1))
						if d < spread_clear_d:
							spread_clear_d = d
							spread_clear = {"pos": gp, "leg": 0, "next": next_idx}
					if clearance > clearest_d:
						clearest_d = clearance
						clearest = {"pos": gp, "leg": k, "next": next_idx}
		if not spread_clear.is_empty():
			return spread_clear
		if not clearest.is_empty():
			return clearest
	if radius_only:
		return {} ## Pass 1 said no — the scan walks the next edge; the far fallbacks would only stage what the re-band rejects.
	if not sat_best.is_empty():
		return sat_best
	var lane0 := graph.edge_points(route[0])
	return {"pos": city.to_global(Vector3(lane0[0].x, 0.0, lane0[0].y)),
			"leg": 0, "next": 1}


## A fresh dealt route's rejoin for one traffic car over the graph: one
## weighted band-edge draw, `legs` legs dealt off it, then the gate/clear
## placement walk. The fallback roll (one `_rng` draw) fires only when every
## probed vertex fails — the T-089 documented least-bad fallback.
func _route_rejoin_edge(first_edge: int, mover: Car, gate: bool,
		spread: float) -> Dictionary:
	var graph := city.traffic_graph
	var legs := _rng.randi_range(mover.route_legs_min, mover.route_legs_max)
	var route := PackedInt32Array([first_edge])
	if legs > 1:
		route.append_array(graph.deal_route(graph.edge_to(first_edge), first_edge,
				legs - 1, _rng, _graph_weights(mover)))
	var block := _edge_block_global(first_edge)
	var placement := _route_placement_graph(route, block, mover, gate, spread)
	var start_node: int = graph.edge_from(route[int(placement["leg"])])
	var built := _build_route_graph(start_node, route.slice(int(placement["leg"])),
			int(placement["next"]), -1)
	return {"pos": placement["pos"], "points": built["points"],
			"entries": built["entries"], "end": built["end"], "block": block}


## A recycled traffic car's gate-passing rejoin over the graph: the band
## edges in density order (weight descending, id ascending — the T-089
## light-first preference's weighted analogue) for the first whose rejoin
## lands off-screen, on the world AND IN THE RECYCLE RADIUS (the T-252
## ground guard and radius re-band in the walk's own acceptance: a hit that
## fails either law is SKIPPED, not returned — at the campus-block roost the
## first sightline-ok hits sat inside massings, and a highest-weight edge
## whose placement walk fell through to its unguarded pass staged points
## past `recycle_radius` that the far arm would only reject wholesale —
## walking past both is what makes the scan actually find a rejoin there).
## Empty when none does (the caller keeps the drawn rejoin — the documented
## least-bad fallback).
func _offscreen_rejoin_graph(anchor: Vector2, mover: Car) -> Dictionary:
	var graph := city.traffic_graph
	var lxz := _anchor_local_xz(anchor)
	var band := graph.edges_in_band(lxz.x, lxz.y, spawn_min_dist, spawn_max_dist)
	var ordered := Array(band)
	ordered.sort_custom(func(a: int, b: int) -> bool:
		if graph.edge_weight(a) != graph.edge_weight(b):
			return graph.edge_weight(a) > graph.edge_weight(b)
		return a < b)
	band = PackedInt32Array(ordered)
	## (T-252 round 2) The probe budget: the scan tries at most the first
	## REBAND_PROBE_EDGES edges of the density order per car-scan — the cooldown
	## spaces the attempts, so the next attempt walks the same top-weight head
	## and a healthy anchor re-bands off it; the per-edge probes are microseconds
	## each but the corridor band is wide, and the gate box priced the
	## unbounded version at +300 ms per measured window.
	if band.size() > REBAND_PROBE_EDGES:
		band = band.slice(0, REBAND_PROBE_EDGES)
	for edge: int in band:
		## (T-252 round 2) The cheap probe first: ONE radius-only single-leg
		## walk — no deal, no pass 2, no saturation rung — judged in place
		## (sightline + ground + radius on the probe's own position). An edge
		## whose leg 0 holds no in-radius clear candidate costs microseconds to
		## skip, where a full rejoin (deal + the whole multi-leg walk + its far
		## fallbacks) per edge was the gate box's `density_cpu_budget` spike.
		var probe := _route_placement_graph(PackedInt32Array([edge]),
				_edge_block_global(edge), mover, true, 0.0, true)
		if probe.is_empty():
			continue
		var probe_pos: Vector3 = probe["pos"]
		if not _sightline_ok(probe_pos) or not _stage_ok(probe_pos) \
				or _flat_dist(probe_pos, anchor) > recycle_radius:
			continue
		## The probe IS `_route_rejoin_edge`'s pass 1 on the same edge (same
		## candidate order, same spread) — its pos is the placement. The route
		## the re-banded car drives is the FULL multi-leg deal, though — a 1-leg
		## build broke it two ways live (the round-3 review): a 2-point straight
		## run's build collapses to one point and `_build_route_graph`'s pad
		## puts lane0[0] BEHIND the staged car (spawned facing backwards, driven
		## wrong-way to it, then a U-turn), and a splice-node edge end leaves
		## entries empty so `_on_route_exhausted` refuses the extension and the
		## car stalls dead until `stuck` rescues it. So the winning edge — at
		## most once per accepted car — deals its continuation legs exactly like
		## `_route_rejoin_edge`, and the build rides the dealt route from leg 0
		## (the probe's leg), carrying the same entries the other arms stage.
		var legs := _rng.randi_range(mover.route_legs_min, mover.route_legs_max)
		var route := PackedInt32Array([edge])
		if legs > 1:
			route.append_array(graph.deal_route(graph.edge_to(edge), edge,
					legs - 1, _rng, _graph_weights(mover)))
		var built := _build_route_graph(graph.edge_from(edge), route,
				int(probe["next"]), -1)
		return {"pos": probe_pos, "points": built["points"],
				"entries": built["entries"], "end": built["end"],
				"block": _edge_block_global(edge)}
	return {}


## (T-182) The parked-placement candidate order over the graph: the nearest
## runs re-partitioned census-curb-runs-FIRST (stable partition — nearest
## first within each group). The census curb marking (`city.parking`,
## built by the world's finish slice) says where Ames parks at the curb:
## downtown/Campustown by district, the mapped bay stock by adjacency.
## Unmarked runs stay eligible behind them — the fleet-count contract never
## starves away from the marked districts. The dev staging verb is NOT
## re-targeted (its own nearest-FREE-spot contract stands).
func _ordered_parked_runs(lxz: Vector2, count: int) -> Array[Dictionary]:
	var near := city.traffic_graph.nearest_runs(lxz.x, lxz.y, count)
	var parking: AmesParking = city.parking
	if parking == null:
		return near
	var curb: Array[Dictionary] = []
	var plain: Array[Dictionary] = []
	for near_d: Dictionary in near:
		if parking.run_is_curb(int(near_d["run"])):
			curb.append(near_d)
		else:
			plain.append(near_d)
	var out: Array[Dictionary] = []
	out.append_array(curb)
	out.append_array(plain)
	return out


## The Ames populate: the moving fleet dealt off weighted band edges, the
## parked fleet at the real curbs, the same class quotas, sightline gate and
## least-bad fill ladders as the grid loop.
func _populate_graph() -> void:
	_refresh_watched()
	var ames := city as AmesWorld
	if ames != null and ames.lot_cars != null: ## (T-282) The lots' cars report here too.
		ames.lot_cars.player = player
		ames.lot_cars.reset()
		if not ames.lot_cars.car_splatted.is_connected(_on_car_splatted):
			ames.lot_cars.car_splatted.connect(_on_car_splatted)
	var anchor := _anchor_flat()
	var made_moving := 0
	_begin_class_quota(target_moving)
	while made_moving < target_moving:
		_spawn_traffic_graph(made_moving)
		made_moving += 1
	var made_parked := 0
	var attempts := 0
	_begin_class_quota(target_parked)
	while made_parked < target_parked and attempts < target_parked * 8:
		attempts += 1
		if _try_place_parked_graph(anchor, made_parked, sightline_gate_enabled):
			made_parked += 1
	## (T-128) The least-bad fill: a band whose every curb spot sits inside
	## the avoided cone must not starve the fleet COUNT contract.
	while made_parked < target_parked and attempts < target_parked * 16:
		attempts += 1
		if _try_place_parked_graph(anchor, made_parked, false):
			made_parked += 1
	_dress_tailgates.call_deferred()


## One traffic car staged onto a dealt route (the grid `_spawn_traffic`'s
## shape): the class draw, the tailgate cooler, the pace roll, then the
## weighted edge draw + gate walk + rebase, dealt and staged off the
## spawner's own `_rng` stream.
func _spawn_traffic_graph(index: int) -> void:
	var car: Car = car_scene.instantiate()
	_assign_class(car)
	if car.citizen_class == CitizenClass.Kind.CIVILIAN:
		car.body_color = Car.BODY_PALETTE[index % Car.BODY_PALETTE.size()]
	_assign_tailgate(car)
	car.pace = _rng.randf_range(0.9, 1.15)
	car.traffic = traffic_ctrl ## Null when the protocol hatch is off.
	car.player = player ## (T-166) The patience-honk gate, before _ready.
	add_child(car)
	## (T-183 round 1, T-252) The populate's own ground guard — same law as
	## every other staging seam (an in-massing rejoin depenetrates through the
	## plate; the net behind this guard is `Car.fell_out`). The ladder: the
	## drawn band edge first; an in-massing placement re-deals a fresh edge
	## (up to four draws — the T-128 sightline loop's shape) and walks the
	## density-ordered band-edge scan; the least-bad drawn rejoin stands only
	## after all of that fails (the fleet COUNT contract fills — the net is
	## `Car.fell_out`, and the roost leg pins the walks finding on-world spots).
	var placement := {}
	for deals in 4:
		var edge := _draw_band_edge(_anchor_flat())
		placement = _route_rejoin_edge(edge, car, sightline_gate_enabled,
				fmod((index + deals) * 0.37, 1.0))
		if _stage_ok(placement["pos"]):
			break
		var scan := _offscreen_rejoin_graph(_anchor_flat(), car)
		if not scan.is_empty() and _stage_ok(scan["pos"]):
			placement = scan
			break
	car.start_route(placement["pos"], placement["points"], placement["entries"],
			placement["block"], _block_centers_cache, placement["end"])
	car.route_exhausted.connect(_on_route_exhausted)
	car.splatted.connect(_on_car_splatted)
	car.stuck.connect(_on_car_stuck)
	car.fell_out.connect(_on_car_fell_out)
	_cars.append(car)


## One parked placement attempt over the graph: the dressed lots' gap
## stalls first (when the pigeon stands near one — the splat stock sits
## where the parking visibly is, T-182), then the census-curb-ordered
## nearest runs' curb spots (deterministic nearest-first walk), the
## taken-skip and the gate exactly as the grid draw's. False when nothing
## placeable came of the attempt.
func _try_place_parked_graph(anchor: Vector2, index: int, gate: bool) -> bool:
	var graph := city.traffic_graph
	var lxz := _anchor_local_xz(anchor)
	var parking: AmesParking = city.parking
	if parking != null:
		for spot: Dictionary in parking.park_spots_near(lxz,
				AmesParking.LOT_PARK_RADIUS):
			var global_spot := city.to_global(
					Vector3(spot["pos"].x, spot["pos"].y, spot["pos"].z))
			## (T-252) The ground guard rides this arm too — one guard chain,
			## no arm left out: the populate's parked placements stage through
			## the same law the churn replacements already passed (T-183 r1).
			if _spot_taken(global_spot) or not _stage_ok(global_spot):
				continue
			if gate and not _sightline_ok(global_spot):
				continue
			_spawn_parked(spot["block"], global_spot, float(spot["yaw"]),
					index)
			return true
	for near: Dictionary in _ordered_parked_runs(lxz, 12):
		var run_id: int = int(near["run"])
		for spot: Dictionary in graph.run_curb_spots(run_id):
			var global_spot := city.to_global(
					Vector3(spot["pos"].x, 0.0, spot["pos"].y))
			## (T-252) The ground guard on the populate's curb arm — same chain.
			if _spot_taken(global_spot) or not _stage_ok(global_spot):
				continue
			if gate and not _sightline_ok(global_spot):
				continue
			_spawn_parked(_run_block_local(run_id), global_spot,
					float(spot["yaw"]), index)
			return true
	return false


## (T-308) Every parking place inside the spawn band, the dressed lots' gap
## stalls first and then the census curbs, nearest first to a point a little
## ahead of the pigeon: {pos (global), yaw, block (local)}. Taken, visible and
## off-world places are still in the list: `_repark_far` judges each one once.
func _repark_places(anchor: Vector2) -> Array[Dictionary]:
	var lead := Vector2(player.velocity.x, player.velocity.z) * REPARK_LEAD_S
	var aim := _anchor_local_xz(anchor + lead.limit_length(REPARK_LEAD_MAX))
	var places: Array[Dictionary] = []
	var add := func(at: Vector3, yaw: float, block: Vector3) -> void:
		var pos := city.to_global(at)
		var d := _flat_dist(pos, anchor)
		if d >= spawn_min_dist and d <= spawn_max_dist:
			places.append({"pos": pos, "yaw": yaw, "block": block})
	if city.parking != null:
		for spot: Dictionary in (city.parking as AmesParking).park_spots_near(
				aim, spawn_max_dist):
			add.call(spot["pos"], float(spot["yaw"]), spot["block"])
	for near: Dictionary in _ordered_parked_runs(aim, REPARK_RUNS):
		var run_id: int = int(near["run"])
		for spot: Dictionary in city.traffic_graph.run_curb_spots(run_id):
			add.call(Vector3(spot["pos"].x, 0.0, spot["pos"].y),
					float(spot["yaw"]), _run_block_local(run_id))
	return places


## (T-308) Moves far parked cars to free places near the pigeon, out of its
## sight. A car the band has no place for stays parked where it is and asks
## again after the same cooldown a failed re-band takes. Never a driving route:
## the parked count is the fleet's, and a visitor's bread moves with its car.
func _repark_far(cars: Array[Car], anchor: Vector2) -> void:
	var places := _repark_places(anchor)
	var next := 0
	for car in cars:
		var parked := false
		while next < places.size() and not parked:
			var place := places[next]
			next += 1
			var pos: Vector3 = place["pos"]
			if not _sightline_ok(pos) or _spot_taken(pos) or not _stage_ok(pos):
				continue
			car.park_at(pos, float(place["yaw"]), city.to_global(place["block"]))
			parked = true
		if parked:
			_reband_cooldowns.erase(car.get_instance_id())
		else:
			_reband_cooldowns[car.get_instance_id()] = REBAND_COOLDOWN_SCANS


## The graph recycle scan's far-fleet action: spent cars churn through
## `_replace_car`, parked cars re-park (`_repark_far`), driving cars rejoin a fresh weighted band edge (the drawn
## rejoin first, then the density-ordered off-screen scan — the grid
## `_offscreen_route_rejoin`'s shape) — ON-WORLD, in view AND in radius
## (T-252: the reband a saturated band cannot hold leaves the car driving
## its current route instead of staging an overflow it would re-teleport
## away every scan). No teleport for spendables; the same node teleports
## onto the fresh route for the rest.
func _recycle_far_graph(far: Array[Car]) -> void:
	var anchor := _anchor_flat()
	## (T-252 round 2) Dead cooldowns fall off here — a freed car's entry
	## would otherwise linger forever (the dict is bounded by the fleet size,
	## the prune is one pass over it per scan).
	for id: int in _reband_cooldowns.keys():
		var car_by_id: Object = instance_from_id(int(id))
		if car_by_id == null or not (car_by_id is Car) \
				or not is_instance_valid(car_by_id):
			_reband_cooldowns.erase(id)
	var far_parked: Array[Car] = []
	for car in far.duplicate():
		if not is_instance_valid(car):
			continue
		if car.splatted_once:
			_replace_car(car)
			continue
		## (T-252 round 2) A car whose re-band walk just failed keeps driving —
		## silently, while its cooldown counts down; the walk cost (a deal +
		## placement walk per band edge) is exactly what the gate box spiked on.
		var car_id: int = car.get_instance_id()
		var cool: int = int(_reband_cooldowns.get(car_id, 0))
		if cool > 0:
			_reband_cooldowns[car_id] = cool - 1
			continue
		if car.mode == Car.Mode.PARKED:
			far_parked.append(car)
			continue
		var edge := _draw_band_edge(anchor)
		var placement := _route_rejoin_edge(edge, car, false, _rng.randf())
		## (T-252) The radius re-band: a rejoin beyond `recycle_radius` re-enters
		## the far set on the very next scan and re-teleports forever — measured
		## live at the T-252 roost (the pigeon deep inside a campus block), the
		## whole fleet churning 160–490 m out every 0.5 s scan. A far point
		## passes both the sightline and the ground gate, so the arm never even
		## reached the band-edge walk that IS the placement ladder's documented
		## re-band. Now: the drawn rejoin must be on-world, in view AND in
		## radius, else the walk answers, else the car keeps DRIVING its current
		## route on a cooldown — the T-147 place-then-free law's spirit on the
		## teleport arm: a reband the band cannot hold must never stage (the
		## same overflow re-staged every scan is the churn itself), and a far
		## car driving its route is the honest state for an anchor whose bubble
		## cannot reach a street (the cooldown's re-probe catches a moved
		## anchor within ~4 s).
		var gated_bad := not _sightline_ok(placement["pos"]) \
				or not _stage_ok(placement["pos"]) \
				or _flat_dist(placement["pos"], anchor) > recycle_radius
		if gated_bad:
			var scan := _offscreen_rejoin_graph(anchor, car)
			if not scan.is_empty() and _stage_ok(scan["pos"]) \
					and _flat_dist(scan["pos"], anchor) <= recycle_radius:
				placement = scan
			else:
				_reband_cooldowns[car_id] = REBAND_COOLDOWN_SCANS
				continue ## The band holds nothing on-world — the car keeps its route.
		_reband_cooldowns.erase(car_id)
		car.start_route(placement["pos"], placement["points"], placement["entries"],
				placement["block"], _block_centers_cache, placement["end"])
	if not far_parked.is_empty():
		_repark_far(far_parked, anchor)


## The graph branch of the spent-car swap (like-for-like identity, zero RNG —
## the grid `_replace_car`'s contract): strict-gate placement, NO least-bad
## fallback — a replacement that finds no gate-passing curb spot or rejoin
## this scan keeps the spent car (the next 0.5 s scan retries).
func _replace_car_graph(spent: Car) -> bool:
	var anchor := _anchor_flat()
	var fresh: Car = car_scene.instantiate()
	fresh.citizen_class = spent.citizen_class
	fresh.body_color = spent.body_color
	fresh.pace = spent.pace
	_assign_tailgate(fresh)
	fresh.traffic = traffic_ctrl
	fresh.player = player
	var placed := false
	if spent.mode == Car.Mode.PARKED:
		var lxz := _anchor_local_xz(anchor)
		var parking: AmesParking = city.parking
		if parking != null:
			for spot: Dictionary in parking.park_spots_near(lxz,
					AmesParking.LOT_PARK_RADIUS):
				var global_spot := city.to_global(
						Vector3(spot["pos"].x, spot["pos"].y, spot["pos"].z))
				if _spot_taken(global_spot) or not _sightline_ok(global_spot) \
						or not _stage_ok(global_spot):
					continue
				add_child(fresh) ## Before park_at — the crumb drop needs the tree.
				fresh.park_at(global_spot, float(spot["yaw"]),
						spot["block"])
				placed = true
				break
		if not placed:
			for near: Dictionary in _ordered_parked_runs(lxz, 12):
				var run_id: int = int(near["run"])
				for spot: Dictionary in city.traffic_graph.run_curb_spots(run_id):
					var global_spot := city.to_global(
							Vector3(spot["pos"].x, 0.0, spot["pos"].y))
					## (T-183 round 1) The building guard: a curb spot inside a
					## massing footprint depenetrates the car through the plate
					## — the defect this ticket's review measured live.
					if _spot_taken(global_spot) or not _sightline_ok(global_spot) \
							or not _stage_ok(global_spot):
						continue
					add_child(fresh) ## Before park_at — the crumb drop needs the tree.
					fresh.park_at(global_spot, float(spot["yaw"]),
							_run_block_local(run_id))
					placed = true
					break
				if placed:
					break
	else:
		var edge := _draw_band_edge(anchor)
		var placement := _route_rejoin_edge(edge, fresh, true, _rng.randf())
		if not _sightline_ok(placement["pos"]) or not _stage_ok(placement["pos"]):
			placement = _offscreen_rejoin_graph(anchor, fresh) ## {} = keep spent.
		if not placement.is_empty() and not _stage_ok(placement["pos"]):
			placement = {} ## The off-screen scan also came back inside massing — keep spent.
		if not placement.is_empty():
			add_child(fresh)
			fresh.start_route(placement["pos"], placement["points"],
					placement["entries"], placement["block"],
					_block_centers_cache, placement["end"])
			placed = true
	if not placed:
		fresh.free()
		return false
	## The fresh node stands — wire the relays and land the swap.
	fresh.route_exhausted.connect(_on_route_exhausted)
	fresh.splatted.connect(_on_car_splatted)
	fresh.stuck.connect(_on_car_stuck)
	fresh.fell_out.connect(_on_car_fell_out)
	_cars.erase(spent)
	_cars.append(fresh)
	spent.release_tailgate()
	spent.queue_free()
	return true


## (T-178 round 2) The wedged-car escape: after `_stuck_breaks` patience
## cycles against car blockers with no pass possible (cars are SOLID — the
## round-2 review's junction tangles pin cars with no logic escape, and the
## only working recovery was the player-anchored recycle), the car asks for
## this and the spawner gives it the reviewer-proven answer: a fresh route
## from a weighted band edge through the SAME gate/probe machinery as the
## recycle scan — a teleport onto a clear lane point, off-screen when the
## sightline gate can find one. The queue behind the wedge drains as soon
## as the head teleports away.
func _on_car_stuck(car: Car) -> void:
	if city == null or city.traffic_graph == null or not is_instance_valid(car):
		return
	## (T-183 round 1, T-252) The wedge escape's teleport carries the same
	## ground guard — an in-massing rejoin walks fresh deals (up to four) and
	## the density-ordered band-edge scan, and when no on-world rejoin exists
	## the escape stands down: the car keeps its (wedged) route and the next
	## patience break retries, never staged inside a footprint.
	var placement := {}
	for deals in 4:
		var edge := _draw_band_edge(_anchor_flat())
		placement = _route_rejoin_edge(edge, car, sightline_gate_enabled,
				_rng.randf())
		if _stage_ok(placement["pos"]):
			break
		var scan := _offscreen_rejoin_graph(_anchor_flat(), car)
		if not scan.is_empty() and _stage_ok(scan["pos"]):
			placement = scan
			break
	if not _stage_ok(placement["pos"]):
		return
	car.start_route(placement["pos"], placement["points"], placement["entries"],
			placement["block"], _block_centers_cache, placement["end"])


## The graph extension deal: a fresh route dealt FROM the car's end node, its
## live leg pinned as the incoming edge (never a U-turn), appended through
## `Car.extend_route` — continuous driving, no teleport.
func _on_route_exhausted_graph(car: Car) -> void:
	var graph := city.traffic_graph
	var last_edge: int = int(car.stops[car.stops.size() - 1].get("edge", -1))
	var legs := _rng.randi_range(car.route_legs_min, car.route_legs_max)
	var ext := graph.deal_route(car.route_end_node, last_edge, legs, _rng,
			_graph_weights(car))
	if ext.is_empty():
		return
	var built := _build_route_graph(car.route_end_node, ext, 0, last_edge)
	var turn_at_end := graph.turn_of(last_edge, ext[0])
	car.extend_route(built["tail"], built["entries"], turn_at_end, built["end"])


## The `spawn_car` dev verb's Ames branch: the same one-car-near-the-pigeon
## contract through the populate loop's own parked path — the nearest runs'
## curb spots, nearest FREE ON-WORLD spot overall, no sightline gate, no spawn
## band (a dev spawn is meant to be seen; the ground guard is physics, not a
## view gate, and stays — T-252). Returns the new car, or null when none of
## the nearest runs has a free curb spot (the verb logs the refusal).
func _dev_spawn_car_graph() -> Car:
	var anchor := _anchor_flat()
	var lxz := _anchor_local_xz(anchor)
	for near: Dictionary in city.traffic_graph.nearest_runs(lxz.x, lxz.y, 8):
		var run_id: int = int(near["run"])
		var spots: Array = city.traffic_graph.run_curb_spots(run_id).duplicate()
		spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ga := city.to_global(Vector3(a["pos"].x, 0.0, a["pos"].y))
			var gb := city.to_global(Vector3(b["pos"].x, 0.0, b["pos"].y))
			return _flat_dist(ga, anchor) < _flat_dist(gb, anchor))
		for spot: Dictionary in spots:
			var global_spot := city.to_global(
					Vector3(spot["pos"].x, 0.0, spot["pos"].y))
			if _spot_taken(global_spot) or not _stage_ok(global_spot):
				continue
			_begin_class_quota(1)
			return _spawn_parked(_run_block_local(run_id), global_spot,
					float(spot["yaw"]), living_cars().size())
	return null
