class_name BreadSpawner
extends Node3D
## The bread service (T-005): keeps `target_count` crumbs alive on the city's
## bread-capable surfaces (`City.bread_spots`) and tops up every
## `respawn_interval` seconds, so eaten crumbs come back somewhere else and the
## city never starves you unfairly. The initial spread is seeded from the
## city's seed — the same city always opens with the same crumbs — and every
## city regeneration (restart flow, sim harness) re-seeds the spread.
##
## Since T-112 the spread is weighted per surface class (`City.bread_spot_kinds`):
## the live spread tracks the city's own logic — food under the awnings where
## the people are. `table_share` of the budget lands on cafe tabletops, the
## fixed `roof_share` keeps roofs and anchor caps "rare spice, not a common
## sight" (a ceiling, never a floor), and the ground class takes the remainder.
## Quotas fill in the fixed order TABLE, GROUND, ROOF (the same seeded RNG and
## Fisher–Yates shuffle as ever, now per class), and a class whose free spots
## run out spills its deficit to the next class down — overflow is a safety
## net, never a live path at the shipped values (the table supply is the
## awning count, ≥ 66 at every probed seed vs the 36-table quota).
## (T-176 round 1) Ames broke that promise from below: its 6 café TABLE spots
## can never cover the 36-table quota, and the un-capped spill re-added the
## 30-crumb shortfall to GROUND on every top-up — +30 crumbs per
## respawn_interval forever. The fill is now capped by the FLEET deficit
## (`_fleet_deficit`), so the live total converges to the budget and can never
## grow past it on either world (the cap is a no-op wherever the classes can
## actually reach their quotas — the `ames_bread_spawner` Gate 1b row holds
## the bound across top-up cycles). Since T-176 the spawner also seeds the
## city's `boot_bread_spots` first (Ames: the ground spots nearest the spawn,
## so real bread exists within reach at boot; Windrow: empty, byte-green).
## T-020's hand-placed elder loaves stay outside the class math: they occupy
## no spot, join `_crumbs` as today, and merely shrink the spawned budget they
## always shrank. (T-222) The lunch benches' crumbs join the same family: the
## spawner seeds `crumbs_per_bench` FREE hand-placed crumbs in front of every
## `city.lunch_bench_crumb_spots` bench at populate and refills each eaten
## slot in place after `refill_seconds` — nobody's bread (`favor_delta` 0),
## never a spot, so the spawned budget shrinks one for one and the fleet
## never exceeds `target_count`.

## Relayed from each crumb's eaten signal — Main wires this into Hunger.eat.
signal crumb_eaten(amount: float)

## (T-114) Relayed when an OWNED crumb is eaten — the favor its theft books.
## Fires only for non-zero `favor_delta` crumbs (café TABLE crumbs, tailgate
## crumbs); gutter and roof spice emit nothing. Main wires this into
## Game.add_favor — emit-and-listen, so bare harness rigs without Main stay
## favor-silent.
signal crumb_favor(delta: int, cause: String)

## The class fill/spill order (T-112): tables first, then the ground, roofs
## last. `City.BreadKind` values — TABLE 1, GROUND 0, ROOF 2.
const FILL_ORDER: Array[int] = [City.BreadKind.TABLE, City.BreadKind.GROUND, City.BreadKind.ROOF]
## The terminal class of FILL_ORDER — the roof class absorbs no spill: "rare"
## is a ceiling, not a floor.
const TERMINAL_CLASS := City.BreadKind.ROOF

@export var city_path: NodePath
@export var crumb_scene: PackedScene = preload("res://scenes/bread_crumb.tscn")
## (T-129) Staged boot — see BandSpawner.staged_boot: main.tscn's boot calls
## `populate()` explicitly; bare rigs keep the default false and self-populate.
@export var staged_boot: bool = false
@export var target_count: int = 40 ## Crumbs kept alive across the whole city.
@export var respawn_interval: float = 5.0 ## Seconds between top-up ticks that replace eaten crumbs.
## Share of the spawned budget that lands on cafe tabletops (T-112) — the
## owner's "like 90%": bread lives where people eat.
@export var table_share: float = 0.90
## Share of the spawned budget that lands on roofs and anchor caps (T-112) —
## the owner's "rare spice": a ceiling of ~1 crumb at the shipped target. The
## ground class takes the remainder (7.5% at the defaults).
@export var roof_share: float = 0.025

## (T-222) Free crumbs kept alive per lunch bench (the ticket's standing
## default: 2, back 25 s after eaten). Hand-placed and free — see the header.
@export var crumbs_per_bench: int = 2
## (T-222) Seconds of GAME time an eaten bench crumb stays gone before its
## slot respawns it in place (while a sitter is there — the sitters are the
## static batched crowd, so the timer is the only gate).
@export var refill_seconds: float = 25.0

## The city to seed crumbs onto — Main wires `city_path`; tests assign directly.
var city: City

## How many crumbs have been eaten on this run — the autoplay pilot reports it.
var eaten_count: int = 0

var _crumbs: Array[BreadCrumb] = []
var _occupied: Dictionary = {} ## City.bread_spots index -> the crumb sitting on it.
var _rng := RandomNumberGenerator.new()
var _respawn_timer: float = 0.0

## (T-222) One slot per bench crumb: the hand-placed world position, the
## living crumb (null while it is eaten and its timer runs) and the slot's
## respawn time on the bench clock.
var _bench_slots: Array[Dictionary] = []
## (T-222) The dead-slot count — the bench shares' reserved budget, read by
## `_budget()` on every top-up tick. Maintained at the two transitions (an
## eaten bench crumb books it, the slot's respawn clears it); the populate
## wipe resets it with the slots.
var _bench_slots_dead: int = 0
## (T-222) GAME seconds since the last populate — the bench refill timers run
## on it, so Engine.time_scale slows the wait with the world.
var _bench_clock: float = 0.0

## (T-296) The city's spot indices by bread kind, ascending, and the spot
## count they were partitioned from — see `_index_spots`.
var _spots_of_kind: Array[PackedInt32Array] = [
	PackedInt32Array(), PackedInt32Array(), PackedInt32Array(),
]
var _spots_seen := -1
## (T-296) The top-up's cost, counted where it is spent — the harness's read:
## how many free lists were built, and over how many indices they walked.
var free_list_builds: int = 0
var free_indices_visited: int = 0


func _ready() -> void:
	if city == null and not city_path.is_empty():
		city = get_node(city_path) as City
	if city == null:
		push_warning("BreadSpawner has no City — no crumbs will spawn.")
		return
	if staged_boot: ## (T-129) main.gd's boot stages the first populate itself.
		return
	city.regenerated.connect(_populate)
	_populate()


## (T-129) The boot's explicit staging entry — the BandSpawner.populate() twin:
## idempotent `regenerated` wiring plus the re-seed, safe to call any time.
func populate() -> void:
	if not city.regenerated.is_connected(_populate):
		city.regenerated.connect(_populate)
	_populate()


func _physics_process(delta: float) -> void:
	if city == null:
		return
	_respawn_timer += delta
	if _respawn_timer >= respawn_interval:
		_respawn_timer = 0.0
		_top_up()
	_bench_clock += delta
	_refill_bench_slots()


## Living crumbs — the autoplay pilot homes in on the nearest of these.
func living_crumbs() -> Array[BreadCrumb]:
	_crumbs = _crumbs.filter(func(crumb: BreadCrumb) -> bool: return is_instance_valid(crumb))
	return _crumbs.duplicate()


## The living crumb nearest `pos` by squared distance, `null` when none is
## alive — the HUD bread pointer's target (T-037), called every rendered frame
## (Main._update_bread_pointer). (T-055) Iterates `_crumbs` in place with an
## `is_instance_valid` skip instead of routing through `living_crumbs()`'s
## filter+duplicate — allocation-free, while pruning of `_crumbs` stays
## `living_crumbs()`'s job.
func nearest_crumb(pos: Vector3) -> BreadCrumb:
	var nearest: BreadCrumb = null
	var best := INF
	for crumb in _crumbs:
		if not is_instance_valid(crumb):
			continue
		var d := pos.distance_squared_to(crumb.global_position)
		if d < best:
			best = d
			nearest = crumb
	return nearest


## Wipes and re-seeds the whole spread (first boot, city regeneration): the
## seeded Fisher–Yates shuffle applied PER CLASS in the fixed TABLE, GROUND,
## ROOF order, each quota taken off its shuffled class list — a class whose
## free spots run out spills its deficit to the next class down, ROOF caps at
## its quota. The fills walk the class's FREE indices, so a spot seeded before
## the class loop (the boot ring below) is never double-placed; on a city with
## no boot ring the free list is the whole class list and the seeded shuffle
## consumes the identical stream it always did (Windrow byte-green).
## (T-114) One carve-out: hand-placed crumbs carrying a favor delta (the
## visitor cars' tailgate crumbs) survive the wipe — they are owned by living
## parked cars, whose own populate re-anchored them earlier in the same
## `regenerated` emission (the CarSpawner is wired ahead of this spawner in
## main.tscn), so they must live on and keep holding the spawned budget at
## `target_count − hand_placed`. Unowned hand-placed bread (T-020 elder
## loaves) still dies with the run, exactly as always.
func _populate() -> void:
	var survivors: Array[BreadCrumb] = []
	for crumb in _crumbs:
		if not is_instance_valid(crumb) or crumb.is_queued_for_deletion():
			continue
		if crumb.spot_index < 0 and crumb.favor_delta != 0:
			survivors.append(crumb) ## Car-anchored steal bread — see above.
		else:
			crumb.queue_free()
	_crumbs = survivors
	_occupied.clear()
	_bench_slots.clear() ## (T-222) bench slots rebuild with the wipe below.
	_bench_slots_dead = 0
	_bench_clock = 0.0
	if city == null:
		return
	_rng.seed = city.seed_value
	## The city's boot ring (T-176): guaranteed-at-boot crumbs near the spawn
	## — `City.boot_bread_spots` names spot indices (Ames: the ground spots
	## nearest the spawn; Windrow: empty, so nothing changes). Seeded first,
	## in index order, as ordinary spot crumbs — the class fills below then
	## split the REMAINING budget under the fleet-deficit cap.
	for spot_index: int in city.boot_bread_spots:
		if spot_index >= 0 and spot_index < city.bread_spots.size() \
				and not _occupied.has(spot_index):
			_spawn_at(spot_index)
	_seed_bench_crumbs() ## (T-222) BEFORE the class fills, so the quotas and
	## the fleet deficit read the bench crumbs as the hand-placed stock they
	## are — the spawned budget shrinks one for one and the fills converge to
	## target − bench crumbs (on a bench-less world the seed is a no-op, so
	## the seeded spread stays byte-identical there).
	var quotas := _quotas()
	var spill := 0
	for order_i in FILL_ORDER.size():
		var class_i: int = FILL_ORDER[order_i]
		var picks := _free_class_indices(class_i)
		_shuffle(picks)
		## Every class's list is built and shuffled here whatever its fill
		## comes to — the seeded stream is the spread.
		spill = _fill_class(class_i, quotas[order_i], spill,
				func() -> Array[int]: return picks, false)


## Replaces eaten crumbs — every `respawn_interval`, back to the class quotas:
## per class in the fixed order, deficit = quota − live crumbs of that class,
## filled by uniform `_rng` draws among the class's FREE spots. A class whose
## free spots run out spills its deficit to the next class down; ROOF is
## terminal and caps at its quota — spill never raises roof-class live crumbs
## above it, and a deficit past ROOF is dropped.
## (T-176 round 1) The fill is capped by the FLEET deficit (the budget's
## unfilled total, recomputed per class as the pass proceeds), so a class
## whose quota exceeds its own supply — on Ames: 6 café TABLE spots against
## the 36-table quota — hands its shortfall DOWN ONCE and never re-derives it
## every tick. The un-capped tree re-added the 30-crumb table shortfall to
## GROUND on every top-up (measured live: 40 → 70 → 100 → … exactly
## 40 + 30·n, the ground class filling toward all 8,682 spots in ~24 min),
## a path this file's own header promises is "never a live path at the
## shipped values" — on Windrow the awning supply (≥ 66 at every probed
## seed) hides the path; the cap makes the promise structural. The live
## total now converges to the budget (Ames steady state 6 tables + 34
## ground at the shipped knobs) and `ames_bread_spawner` holds it there
## across top-up cycles.
## (T-296) A full fleet returns before it builds anything: with no fleet
## deficit every class's fill is capped to zero, so the pass would only scan
## the spot list three times to spawn nothing — which it did every five
## seconds of every flight. Past that, a class whose fill comes to nothing
## never builds its free list at all (`_fill_class` asks for it lazily), and
## the list is that class's own pre-partitioned indices.
func _top_up() -> void:
	if city == null:
		return
	if _fleet_deficit() <= 0:
		return
	var quotas := _quotas()
	var spill := 0
	for order_i in FILL_ORDER.size():
		var class_i: int = FILL_ORDER[order_i]
		spill = _fill_class(class_i, quotas[order_i], spill,
				func() -> Array[int]: return _free_class_indices(class_i), true)


## The spawned budget over the CURRENT crumbs: `target_count` minus the live
## hand-placed crumbs (T-020 elder loaves stay outside the class math; T-114
## tailgate crumbs join them) minus the bench slots' RESERVED share (T-222 —
## see `_bench_slots_dead`). The per-class quotas (`_quotas`) and the fleet
## deficit (`_fleet_deficit`) both derive from it. Crumbs already queued for
## deletion (a car released its crumb this frame) are dead for accounting —
## never counted.
func _budget() -> int:
	var hand_placed := 0
	for crumb in _crumbs:
		if is_instance_valid(crumb) and not crumb.is_queued_for_deletion() \
				and crumb.spot_index < 0:
			hand_placed += 1
	return maxi(target_count - hand_placed - _bench_slots_dead, 0)


## (T-222) The bench slots whose crumb is dead while the slot waits out its
## refill timer. Their budget share stays RESERVED: the class fills never
## backfill the hole a returning bench crumb will re-occupy, so the in-place
## refill can never push the fleet past `target_count` — the live fleet dips
## to target − dead slots while an eaten bench crumb waits (its share sits
## empty on purpose) and pops back to target exactly at the respawn. Without
## the reservation a top-up during the wait consumes the share with a spot
## crumb and the respawn overflows the fleet (the first gate run measured 41).
## A MAINTAINED COUNT, not a per-read scan: `_budget()` runs on every class
## fill of every top-up tick, and the entry-hardware margin is 1 fps — the
## count moves at the only two transitions (an eaten crumb books it, the
## slot's respawn clears it; the populate wipe resets it).


## The whole fleet's unfilled total: budget minus live SPOT crumbs (hand-placed
## crumbs belong to no class and no quota). The cap every class fill respects —
## the invariant is the fleet total, never a single class's quota.
func _fleet_deficit() -> int:
	var live := _live_per_class()
	return maxi(_budget() - (live[0] + live[1] + live[2]), 0)


## The per-class spawned quotas over the CURRENT budget: `target_count` minus
## the live hand-placed crumbs (T-020 elder loaves stay outside the class
## math; T-114 tailgate crumbs join them). `table_share` and `roof_share`
## round to integers; the ground class takes the exact remainder, so the
## quotas always sum to the budget. At the shipped target 40 with no elders
## and no visitor cars: 36 tables / 3 ground / 1 roof; in the real main scene
## the 6 tailgate crumbs hold the budget at 34 → 31 / 2 / 1.
func _quotas() -> Array[int]:
	var budget := _budget()
	var table := roundi(table_share * budget)
	var roof := roundi(roof_share * budget)
	return [table, budget - table - roof, roof] ## FILL_ORDER: TABLE, GROUND, ROOF.


## Spawns up to `want` crumbs on the free indices in `picks` and returns the
## unfilled remainder: the spill the next class down absorbs. `draw_random`
## picks HOW a spot is taken: false pops the head of the pre-shuffled list
## (`_populate` — the shuffle already made the choice), true draws uniformly
## through `_rng` (`_top_up`). The terminal ROOF class absorbs no spill (its
## `want` is its own quota's deficit only), so anything past it is dropped.
## (T-176 round 1) `want` — the class's own quota deficit plus whatever spill
## reached it — is capped by the FLEET deficit read at fill time, so a class
## that cannot reach its quota spills its shortfall downward but no fill ever
## pushes the fleet total past the budget. On Windrow the cap is a no-op at
## every probed seed (the awning count covers the table quota, so class wants
## never exceed the fleet deficit except in the fleet-already-short states the
## old tree over-filled); the first populate's spread is byte-identical there
## (same shuffled list contents, same RNG consumption).
## (T-296) `picks` is a callable that builds the class's free list, and it
## runs only when the class has something to fill: a class capped to nothing
## returns without touching the spot list.
func _fill_class(class_i: int, quota: int, spill: int, picks: Callable,
		draw_random: bool) -> int:
	var live := _live_per_class()
	var want := mini(maxi(quota - live[class_i], 0) + maxi(spill, 0),
			_fleet_deficit())
	if want <= 0:
		return 0
	var free: Array[int] = picks.call()
	while want > 0 and not free.is_empty():
		var pick := _rng.randi_range(0, free.size() - 1) if draw_random else 0
		_spawn_at(free[pick])
		free.remove_at(pick)
		want -= 1
	return want


## (T-296) The city's spot indices by bread kind, ascending — the partition
## every class list reads. Built the first time the spots are read and again
## whenever the spot list's length moves (a rebuild appends in the same
## order from the same bake, so an equal length is the same list).
func _index_spots() -> void:
	if _spots_seen == city.bread_spots.size():
		return
	for kind: int in _spots_of_kind.size():
		_spots_of_kind[kind] = PackedInt32Array()
	for i: int in city.bread_spots.size():
		var kind := city.bread_spot_kinds[i]
		if kind >= 0 and kind < _spots_of_kind.size():
			_spots_of_kind[kind].append(i)
	_spots_seen = city.bread_spots.size()


## The indices of every spot of one kind — ascending order, so the seeded
## shuffle that follows is the only randomness.
func _class_indices(kind: int) -> Array[int]:
	_index_spots()
	var picks: Array[int] = []
	picks.assign(_spots_of_kind[kind])
	return picks


## The FREE indices of one kind — the `_top_up` draw pool: that kind's own
## indices minus the occupied ones, ascending.
func _free_class_indices(kind: int) -> Array[int]:
	_index_spots()
	free_list_builds += 1
	free_indices_visited += _spots_of_kind[kind].size()
	var picks: Array[int] = []
	for i: int in _spots_of_kind[kind].size():
		if not _occupied.has(_spots_of_kind[kind][i]):
			picks.append(_spots_of_kind[kind][i])
	return picks


## Live crumbs per kind — hand-placed crumbs (`spot_index` < 0), stale
## indices (a city array shrunk under live crumbs) and crumbs already queued
## for deletion (released by a car this frame) belong to no class.
func _live_per_class() -> Array[int]:
	var counts: Array[int] = [0, 0, 0]
	for crumb in _crumbs:
		if not is_instance_valid(crumb) or crumb.is_queued_for_deletion() \
				or crumb.spot_index < 0 \
				or crumb.spot_index >= city.bread_spot_kinds.size():
			continue
		counts[city.bread_spot_kinds[crumb.spot_index]] += 1
	return counts


## Hand-placed crumb (T-020): spawns one ordinary crumb at `global_pos` — the
## park elders toss their shared bread through this. `spot_index` stays -1
## (the hand-placed case `BreadCrumb` already supports): the crumb occupies no
## bread spot, but it joins `_crumbs` like any other, so it is
## respawn-accounted and its eaten signal flows through the same wiring.
## (T-114) Gains the optional `favor_delta` stamp and returns the crumb, so a
## hand-placer can keep its own reference: elder loaves call it bare (they are
## paid for at share time, favor_delta 0) and the visitor cars' tailgate drops
## pass `Game.favor_steal_visitor`, keeping the returned crumb to re-anchor or
## free when the car moves on.
func drop_crumb(global_pos: Vector3, favor_delta: int = 0) -> BreadCrumb:
	var crumb: BreadCrumb = crumb_scene.instantiate()
	crumb.spot_index = -1
	crumb.favor_delta = favor_delta
	crumb.eaten.connect(_on_crumb_eaten.bind(crumb))
	add_child(crumb)
	crumb.global_position = global_pos
	_crumbs.append(crumb)
	return crumb


## (T-222) Seeds the lunch benches' crumb slots: `crumbs_per_bench` FREE
## hand-placed crumbs per bench at the world's own pack-local crumb spots
## (`spot_index` −1, `favor_delta` 0 — nobody's bread, eating one books no
## favor). They are NOT spot crumbs: no spot is occupied, no class quota
## spends them — they join `_crumbs` as hand-placed stock, so `_budget()`
## shrinks the spawned budget one for one and the fleet never exceeds
## `target_count` (the ticket's displacement decision: fewer useless crumbs
## 2 km away, by construction). Bench-less worlds seed nothing.
func _seed_bench_crumbs() -> void:
	for bench_spots: PackedVector3Array in city.lunch_bench_crumb_spots:
		var take: int = mini(crumbs_per_bench, bench_spots.size())
		for k: int in take:
			var pos: Vector3 = city.to_global(bench_spots[k])
			_bench_slots.append({
				"pos": pos,
				"crumb": drop_crumb(pos),
				"due": 0.0,
				"dead_booked": false,
			})


## (T-222) Respawns every due bench crumb in place — an eaten one comes back
## at its own spot after `refill_seconds` of game time (the slot clock
## accumulates `_physics_process` deltas, so Engine.time_scale slows the wait
## with the world) while a sitter is there; the sitters are the static
## batched crowd — always there — so the timer is the only gate. Nothing
## ticks per frame beyond this scan of the ≤ 2 × bench slots.
func _refill_bench_slots() -> void:
	for slot: Dictionary in _bench_slots:
		if is_instance_valid(slot.crumb) or _bench_clock < float(slot.due):
			continue
		slot.crumb = drop_crumb(slot.pos)
		if bool(slot.get("dead_booked")): ## Only an EATEN slot booked a share
			slot.dead_booked = false ## (a silently freed crumb never did).
			_bench_slots_dead -= 1 ## The reserved share is occupied again.


## (T-114) Forgets a hand-placed crumb its owner is about to free (a car
## releasing its tailgate bread): erases it from `_crumbs` WITHOUT the eaten
## bookkeeping — the crumb is gone, not eaten, so `living_crumbs()` never
## walks a freed node and the hand-placed count stays honest for `_quotas`.
func forget_crumb(crumb: BreadCrumb) -> void:
	_crumbs.erase(crumb)


func _spawn_at(spot_index: int) -> void:
	var crumb: BreadCrumb = crumb_scene.instantiate()
	crumb.spot_index = spot_index
	## (T-114) The ownership stamp: café TABLE crumbs are the civilians' bread
	## — stealing one books `Game.favor_steal_table`; GROUND and ROOF crumbs
	## are gutter and roof spice, nobody's (favor_delta stays 0).
	crumb.favor_delta = Game.favor_steal_table \
			if city.bread_spot_kinds[spot_index] == City.BreadKind.TABLE else 0
	crumb.eaten.connect(_on_crumb_eaten.bind(crumb))
	add_child(crumb)
	## Global, set after parenting (the drop_crumb pattern): to_global is a
	## world value, and assigning it to the local `position` only ever worked
	## because Main sat at the origin — any offset instance (sim harness)
	## double-offset every seeded crumb.
	crumb.global_position = city.to_global(city.bread_spots[spot_index])
	_crumbs.append(crumb)
	_occupied[spot_index] = crumb


func _on_crumb_eaten(amount: float, crumb: BreadCrumb) -> void:
	_crumbs.erase(crumb)
	_occupied.erase(crumb.spot_index)
	## (T-222) A bench crumb's slot schedules its in-place return and books
	## its reserved budget share until the respawn; a spot crumb matches no
	## slot and its index simply frees for the class fills.
	for slot: Dictionary in _bench_slots:
		if slot.crumb == crumb:
			slot.crumb = null
			slot.due = _bench_clock + refill_seconds
			slot.dead_booked = true
			_bench_slots_dead += 1
			break
	eaten_count += 1
	crumb_eaten.emit(amount)
	if crumb.favor_delta != 0: ## (T-114) Owned bread books its theft; bare bread stays silent.
		crumb_favor.emit(crumb.favor_delta, "table crumb" \
				if crumb.favor_delta == Game.favor_steal_table else "tailgate crumb")


## Fisher–Yates, seeded — deterministic initial spread per city seed.
func _shuffle(values: Array[int]) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap := values[i]
		values[i] = values[j]
		values[j] = swap
