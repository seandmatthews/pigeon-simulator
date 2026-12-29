class_name AmesUpdrafts
extends Node
## The thermal columns over Ames (T-262): twelve living updrafts scattered
## across the whole engage rectangle at every boot — each a vertical column
## that lifts a gliding pigeon for free (the air-relative flight model reads
## it through `lift_at`) and shows as a visible rising stream of GPU-animated
## puffs. It leaves the hunger drain alone; its reward is height without
## flapping. Each column lives 60–90 s, fades out over 3 s and is reborn at another site the same tick, so the
## strengths always sum to twelve (the fades are linear and paired).
##
## The lifecycle is ONE tick function — `step(delta, pigeon_pos)` — driven by
## this node's own `_physics_process` in the game and by the harness's
## fast-forward loop in the gates (the world's tick switched off there). The
## floor keeps the sky usable: ≥ 1 column of strength ≥ 0.5 within 250 m of
## the bird and ≥ 3 within 800 m at all times (the owner's 2026-12-21 "spawn
## them near the bird" pick), enforced every 0.5 s by retiring the column
## FARTHEST from the bird and rebirthing inside the short tier's radius.
##
## Placement is "scattered everywhere" (owner 2026-12-20): a pool of
## pack-local sites built once per world build from committed data with zero
## RNG — the bake's big flat roofs, the dressed parking lots, the primary
## streets every 600 m of arc, and a 200 m filler lattice with id-hash jitter
## — guarded off water, tree crowns and the spawn lawn. The pool's density is
## what makes the floor's guarantee keepable (the `updraft_lifecycle` row
## pins it).
##
## The system owns its own seeded RNG (the `BreadSpawner._rng` precedent) —
## never the global stream, never another system's. The live set reads the
## bird (the floor), so it is NOT replayable across platforms (T-216's known
## divergence); the gates pin invariants — the twelve-column sum, the floor
## tiers, lifetimes and fades — never an exact sequence.

## --- tuned shape (§1; the bracketed values are the ticket's starting law) ---

## Full-strength core radius (m) about the axis.
const CORE_RADIUS := 20.0
## Fade-out radius (m): strength falls linearly CORE_RADIUS → EDGE_RADIUS.
const EDGE_RADIUS := 35.0
## Speed (m/s) of the rising air at full strength: the wind the bird feels and
## the pace the puffs climb at.
const RISE_SPEED := 8.0
## Column top (m) above the base. Reach before strength — height is the
## first lever to spend, lift speed the last (the ticket's Why).
const TOP_HEIGHT := 200.0
## Fraction of the top that tapers to zero (the last 40 m), so the bird is
## never cut off by a ceiling.
const TOP_TAPER := 0.2
## Seconds a fade takes — birth 0→1 and death 1→0, both LINEAR: during a
## handover the dying twin and the newborn are complementary, so a slot's
## strength pair always sums to exactly 1.0 and the twelve slots' sum is
## twelve at every tick.
const FADE_SECONDS := 3.0
## (T-345) Seconds before natural despawn over which the column's streamers
## sputter, narrow and dim as a telegraph that the thermal is dying.
const WARN_SECONDS := 10.0

## --- tuned lifecycle (§2) ----------------------------------------------------

## Slots; a slot holds one column and, during a 3 s handover, its dying twin.
const ACTIVE_SLOTS := 12
const LIFETIME_MIN := 60.0
const LIFETIME_MAX := 90.0
## Minimum flat distance (m) between any two live columns' sites.
const MIN_SPACING := 150.0
## The floor's two tiers, both read against the bird (the near tier is the
## owner's 2026-12-21 pick — columns spawn near the bird).
const NEAR_COUNT := 1
const NEAR_RADIUS := 250.0
const FLOOR_COUNT := 3
const FLOOR_RADIUS := 800.0
## A column inside its tier's radius is protected until this age (s), so a
## fresh near column is never churned.
const MIN_AGE := 15.0
## Seconds between floor passes.
const FLOOR_PERIOD := 0.5
## No site within this radius (m) of the spawn — the eight boot crumbs stand
## 21–96 m out, so the first bread a player meets is never in lift.
const SPAWN_CLEAR_RADIUS := 130.0
## A spawn-clear-displaced filler node's new radius (m) — moved, never
## dropped, so the near pin survives the clear disc.
const SPAWN_CLEAR_FILLER_RADIUS := 170.0

## --- tuned sites (§3) --------------------------------------------------------

## One pavement site every this many metres of primary-street centreline arc.
const PAVEMENT_STEP := 600.0
## Filler lattice step (m) over the engage rectangle.
const FILLER_STEP := 200.0
## Filler jitter amplitude (± m), from a fixed per-node id hash — zero RNG.
const FILLER_JITTER := 50.0
## The ground-guard ladder (m) a water- or canopy-blocked site walks before
## it is dropped (the `AmesPedZones.GUARD_LADDER` rhythm, repeated outward).
const GUARD_LADDER: Array[float] = [1.0, 2.0, 3.5, 5.0, 7.0]
## The ladder's outward reach cap (m).
const GUARD_LADDER_MAX := 40.0

## --- the cue (§4) ------------------------------------------------------------

## Desktop stream visibility range (m). The mobile tier follows the bake's
## own flat-range value (`MOBILE_FLAT_RANGE_END`).
const RANGE_END := 1500.0
## The last metres before `RANGE_END` where the shader's own fade runs —
## alpha 1 at RANGE_END − RANGE_FADE_SPAN, 0 at RANGE_END − RANGE_FADE_EARLY,
## so the fade is done before either cull reading pops the node.
const RANGE_FADE_SPAN := 200.0
const RANGE_FADE_EARLY := 20.0
## Strips per column (one shaft, the rest streamers; instances per stream MultiMesh; halved on mobile for fill rate, T-263).
const STREAM_INSTANCES := 16
const MOBILE_STREAM_INSTANCES := 8
## Pool of stream nodes / areas: one per slot plus the handover twin.
const STREAM_POOL := 24

## The column's look (T-329): white streamers winding up around the axis, along
## the path the bird itself rides, inside one soft shaft of light. One draw per
## column: every instance is the same strip, and the shader bends it. Instance 0
## is the shaft, the rest are streamers.
##
## Everything moves on the GPU. A streamer never gets thinner on screen than a
## set angle, so a column still reads as a spiral from across town, and nothing
## here takes fog: a column stands out of the haze as a beacon. `MODEL_MATRIX[3]`
## is the column's base (the node only ever moves), `INV_VIEW_MATRIX[3]` the
## camera. Whatever comes close to the camera fades, so a ride is never blinded.
const STRIP_SEGMENTS := 24
const MOBILE_STRIP_SEGMENTS := 12 ## (T-335) Halve helix ribbon verts/tris on mobile.
const STREAM_SHADER := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, specular_disabled, fog_disabled;

uniform float range_end = 1500.0;
uniform float seed_phase = 0.0;
uniform float column_top = 200.0;
uniform float rise_speed = 8.0;
uniform float life_strength = 1.0;
uniform float despawn_warn = 0.0;
uniform vec3 core_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 rim_tint : source_color = vec3(0.80, 0.90, 1.0);

const float STREAMER_LENGTH = 80.0; // Metres of height one streamer spans.
const float TURN = 0.114; // Radians per metre climbed: one lap in 55 m, as the ride flies it.
const float MIN_ANGLE = 0.014; // Width over distance a streamer never drops below.

varying float v_alpha;
varying float v_shaft;

void vertex() {
	float phase = fract(INSTANCE_CUSTOM.x + seed_phase);
	v_shaft = INSTANCE_CUSTOM.y;
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(cam - origin);
	// (T-335) Collapse whole strips whose per-strip fade is zero so invisible or
	// out-of-range columns and close-in shafts rasterize zero fragments.
	float strip_fade = clamp(life_strength, 0.0, 1.0)
			* (1.0 - smoothstep(range_end - %f, range_end - %f, cam_dist));
	if (v_shaft > 0.5) {
		strip_fade *= smoothstep(20.0, 70.0, length(cam.xz - origin.xz));
	}
	if (strip_fade < 0.004) {
		VERTEX = vec3(0.0);
		v_alpha = 0.0;
	} else {
		float far_off = smoothstep(200.0, 1000.0, cam_dist);
		float warn = clamp(despawn_warn, 0.0, 1.0);
		float warn_pulse = 1.0;
		if (warn > 0.001) {
			// Fixed-frequency harmonics avoid TIME * varying_freq strobe jumps:
			// a ~1.6 Hz pulse plus a per-streamer 3.2 Hz sputter as despawn nears.
			float p1 = 0.5 + 0.5 * sin(TIME * 10.0 + seed_phase * 6.2831853);
			float p2 = 0.5 + 0.5 * sin(TIME * 20.0 + phase * 25.13274);
			float sputter = mix(p1, p1 * p2, warn);
			warn_pulse = mix(1.0, 0.22 + 0.78 * sputter, warn);
		}
		vec3 at;
		vec3 along;
		float width;
		float alpha;
		if (v_shaft > 0.5) {
			at = origin + vec3(0.0, UV.y * column_top, 0.0);
			along = vec3(0.0, 1.0, 0.0);
			width = 52.0 * mix(1.0, 0.65, warn);
			alpha = mix(0.30, 0.50, far_off) * mix(1.0, 0.30, warn);
		} else {
			// The streamer slides up its own helix and starts again below the ground,
			// both ends faded, so a restart is never seen.
			float travel = column_top + STREAMER_LENGTH;
			float middle = fract(phase + TIME * rise_speed / travel) * travel - STREAMER_LENGTH * 0.5;
			float h = middle + (UV.y - 0.5) * STREAMER_LENGTH;
			float angle = phase * 47.1 + h * TURN;
			float radius = mix(11.0, 19.0, fract(phase * 7.3)) * mix(1.0, 1.4, far_off);
			at = origin + vec3(cos(angle) * radius, h, sin(angle) * radius);
			along = normalize(vec3(-sin(angle) * radius * TURN, 1.0, cos(angle) * radius * TURN));
			width = clamp(length(cam - at) * MIN_ANGLE, 3.0, 13.0) * mix(1.0, 0.60, warn);
			alpha = 0.9 * sin(UV.y * 3.14159265) * smoothstep(0.0, 10.0, h);
		}
		vec3 to_cam = cam - at;
		vec3 across = cross(along, to_cam);
		across = dot(across, across) < 0.0001 ? vec3(1.0, 0.0, 0.0) : normalize(across);
		vec3 world_pos = at + across * (UV.x - 0.5) * width;
		VERTEX = world_pos - origin; // The node only ever moves: model space is world space from its origin.
		float h_share = (at.y - origin.y) / column_top;
		v_alpha = alpha * (1.0 - smoothstep(0.75, 1.0, h_share))
				* strip_fade * warn_pulse
				* smoothstep(5.0, 14.0, length(to_cam));
	}
}

void fragment() {
	float off_middle = abs(UV.x - 0.5) * 2.0;
	float soft = 1.0 - smoothstep(mix(0.35, 0.0, v_shaft), 1.0, off_middle);
	vec3 base_col = mix(core_tint, rim_tint, mix(off_middle, 0.55, v_shaft));
	ALBEDO = mix(base_col, vec3(0.62, 0.68, 0.76), clamp(despawn_warn, 0.0, 1.0) * 0.45);
	ALPHA = v_alpha * soft;
}
" % [RANGE_FADE_SPAN, RANGE_FADE_EARLY]


## One living column: its site (pack-local XZ), its base (the walkable
## surface's y there — a roof site starts on that roof), its life envelope
## and the two nodes it borrows from the pools.
class Column:
	extends RefCounted
	var slot: int = -1
	var site := Vector2.ZERO ## Pack-local XZ of the axis.
	var base_y := 0.0 ## Pack-local y of the base (the ground read there).
	var age := 0.0 ## Seconds since birth.
	var lifetime := 0.0 ## Natural death at this age.
	var born_faded := false ## Boot columns open already at full strength.
	var strength := 1.0 ## Life strength 0..1 — drives lift and stream alike.
	var s0 := 1.0 ## Strength at the tick death started (the fade-out's start).
	var die_age := 0.0 ## Seconds since death started (the dying twin's clock).
	var warn := 0.0 ## (T-345) Despawn warning 0..1 over the last WARN_SECONDS (1.0 while dying).
	var written_strength := -1.0 ## Last value written into the stream customs.
	var written_warn := -1.0 ## Last despawn_warn written into the stream material.
	var birth_serial := -1 ## Global birth order — the fade probe's identity.
	var pool_idx := -1 ## The stream/area pool slot this column holds.
	var area: Area3D = null
	var stream: MultiMeshInstance3D = null


var world: AmesWorld
## The pigeon whose position drives the floor — Main sets it at the spawn
## corridor. Null until then (and on any world without a player): the focus
## is `world.spawn_point`.
var player: Player = null
## The death/birth evidence the lifecycle row reads: `{kind: "boot"|"birth"|
## "death"|"cleared", slot, x, z, px, pz, age, reason}` — capped, oldest
## entries dropped. `reason` is "natural" (age reached the lifetime) or
## "floor" (a tier was short); `px/pz` carry the replaced column's site on
## handover births.
var events: Array = []

## The seeded RNG (the `BreadSpawner._rng` precedent) — placements and stream
## phases draw from here; `reseed()` re-seeds it for the crossing row.
var _rng := RandomNumberGenerator.new()
var _slots: Array[Dictionary] = [] ## {col: Column, out: Column}
var _streams: Array[MultiMeshInstance3D] = []
var _areas: Array[Area3D] = []
var _areas_root: Node3D
var _shader: Shader
var _strip: ArrayMesh
var _area_shape: CylinderShape3D
var _stream_instances: int = STREAM_INSTANCES
var _sites: Array[Dictionary] = [] ## {x, z, base, family}
var _site_cells: Dictionary = {} ## Spatial hash of pool indices, 250 m cells.
var _range_end := RANGE_END
var _spawn_local := Vector2.ZERO
var _rect_center := Vector2.ZERO ## Engage rectangle, pack-local.
var _rect_half := Vector2.ZERO
var _focus := Vector3.ZERO ## Last step() focus (the bird or the spawn).
var _floor_clock := 0.0
var _stream_serial := 0 ## Offsets stream phases across rebirths of a slot.
var _birth_serial := 0 ## Global birth order for the fade probe's identity.

const SITE_CELL := 250.0


func _init(owning_world: AmesWorld, areas_root: Node3D) -> void:
	world = owning_world
	_areas_root = areas_root
	var mobile := Game.is_mobile()
	_range_end = AmesWorld.MOBILE_FLAT_RANGE_END if mobile else RANGE_END
	_stream_instances = MOBILE_STREAM_INSTANCES if mobile else STREAM_INSTANCES
	_rng.seed = world.seed_value
	_focus = world.spawn_point
	_build_sites()
	_build_pools()
	_open_boot_set()


func _physics_process(delta: float) -> void:
	## Production clock: the wired pigeon's position, else the spawn. The
	## harness disables this tick and drives `step` itself (the lifecycle row).
	var focus := world.spawn_point
	if player != null and is_instance_valid(player):
		focus = player.global_position
	step(delta, focus)


## The whole clock (§2): ages, fades, natural handovers, the floor pass and
## the visual sync — one call per physics tick.
func step(delta: float, pigeon_pos: Vector3) -> void:
	_focus = pigeon_pos
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		var out: Column = _slots[i]["out"]
		if col != null:
			col.age += delta
			## Natural death: the same tick the replacement is born, so the
			## slot's strength pair never stops summing to one.
			## A column the bird is riding waits for the ride to end.
			if col.age >= col.lifetime and out == null and not _is_ridden(col):
				_handover(i, col)
				col = _slots[i]["col"]
				out = _slots[i]["out"]
		if out != null:
			out.die_age += delta
			if out.die_age >= FADE_SECONDS:
				_clear_column(out)
				_slots[i]["out"] = null
				_log_event("cleared", out, "fade", Vector2.ZERO)
		_update_strengths(i)
	_floor_clock += delta
	if _floor_clock >= FLOOR_PERIOD:
		_floor_clock = 0.0
		_floor_pass()


## The bird's read (§1): 0..1 = radial × vertical × life strength, the max
## over every live column (the spawn-clear and spacing laws keep columns
## apart, so two never meaningfully overlap).
func lift_at(global_pos: Vector3) -> float:
	if world == null:
		return 0.0
	var local := world.to_local(global_pos)
	var best := 0.0
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		if col != null:
			best = maxf(best, _column_lift(col, local))
		var out: Column = _slots[i]["out"]
		if out != null:
			best = maxf(best, _column_lift(out, local))
	return best


## The column whose full-strength core holds this pack-local point's XZ, or
## null: where the autopilot (`UpdraftRider`) may take hold.
func core_at(local: Vector3) -> Column:
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		if col != null and col.strength > 0.0 \
				and Vector2(local.x, local.z).distance_to(col.site) <= CORE_RADIUS:
			return col
	return null


func _is_ridden(col: Column) -> bool:
	return player != null and is_instance_valid(player) \
			and player.updraft_rider.column == col


## TRUE when a live column's axis stands within `radius` (m, world XZ) of the
## point — the Gate 2 pilot's crumb guard (`PILOT_COLUMN_CLEAR`).
func axis_within(x: float, z: float, radius: float) -> bool:
	if world == null:
		return false
	var local := world.to_local(Vector3(x, 0.0, z))
	var p := Vector2(local.x, local.z)
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		if col != null and col.strength > 0.0 and p.distance_to(col.site) <= radius:
			return true
		var out: Column = _slots[i]["out"]
		if out != null and out.strength > 0.0 and p.distance_to(out.site) <= radius:
			return true
	return false


## Puts slot `slot`'s column at world XZ (`x`, `z`) at full strength with a
## fresh maximum lifetime, and returns its globals "x,base_y,z" — the pilot's
## call verb drives it (the ticket's staging read). Anything the slot held
## vanishes; the other slots are untouched.
func stage(slot: int, x: float, z: float) -> String:
	var local := world.to_local(Vector3(x, 0.0, z))
	var base := world.ground_height(Vector3(x, 0.0, z))
	_clear_slot(slot)
	var col := _new_column(slot, Vector2(local.x, local.z), base,
			_rng.randf_range(LIFETIME_MIN, LIFETIME_MAX), true)
	_slots[slot]["col"] = col
	_birth(col)
	var base_global := world.to_global(Vector3(local.x, base, local.z))
	return "%.2f,%.2f,%.2f" % [base_global.x, base_global.y, base_global.z]


## Re-seeds the system's RNG — the crossing row's placements.
func reseed(seed_value: int) -> void:
	_rng.seed = seed_value


## The harness's read: site (pack-local XZ), base (pack-local y), strength,
## age and the stream node of every live column (strength > 0), plus the
## area the leg-e overlap read uses.
func live_columns() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		if col != null and col.strength > 0.0:
			out.append(_column_record(col))
		var dying: Column = _slots[i]["out"]
		if dying != null and dying.strength > 0.0:
			out.append(_column_record(dying))
	return out


func _column_record(col: Column) -> Dictionary:
	return {
		"x": col.site.x, "z": col.site.y, "base": col.base_y,
		"strength": col.strength, "age": col.age,
		"node": col.stream, "area": col.area,
	}


## Cheap per-tick reads for the lifecycle row (no Dictionary allocations):
## the live sites and their aligned strengths.
func live_site_array() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		if col != null and col.strength > 0.0:
			out.append(col.site)
		var dying: Column = _slots[i]["out"]
		if dying != null and dying.strength > 0.0:
			out.append(dying.site)
	return out


func live_strengths() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i: int in _slots.size():
		var col: Column = _slots[i]["col"]
		if col != null and col.strength > 0.0:
			out.append(col.strength)
		var dying: Column = _slots[i]["out"]
		if dying != null and dying.strength > 0.0:
			out.append(dying.strength)
	return out


func strength_sum() -> float:
	var sum := 0.0
	for slot: Dictionary in _slots:
		var col: Column = slot["col"]
		if col != null:
			sum += col.strength
		var out_col: Column = slot["out"]
		if out_col != null:
			sum += out_col.strength
	return sum


func live_count() -> int:
	var n := 0
	for slot: Dictionary in _slots:
		var col: Column = slot["col"]
		if col != null and col.strength > 0.0:
			n += 1
		var out_col: Column = slot["out"]
		if out_col != null and out_col.strength > 0.0:
			n += 1
	return n


## A slot's (main strength, dying twin's seconds-since-death, main birth
## serial) — the fade-law probe the lifecycle row samples; the serial
## lets it tell a re-handover of the same slot from the column it
## scheduled.
func slot_fade_probe(slot: int) -> Vector3:
	var s := _slots[slot]
	var col: Column = s["col"]
	var dying: Column = s["out"]
	return Vector3(col.strength if col != null else -1.0,
			dying.die_age if dying != null else -1.0,
			col.birth_serial if col != null else -1.0)


## The pool (the `updraft_sites` report read): {x, z, base, family} each.
func sites() -> Array[Dictionary]:
	return _sites


func site_count() -> int:
	return _sites.size()


## Per-family pool sizes — the lifecycle row's "each of the four families is
## non-empty" leg.
func family_counts() -> Dictionary:
	var counts := {"roof": 0, "lot": 0, "pave": 0, "fill": 0}
	for site: Dictionary in _sites:
		counts[site["family"]] = int(counts[site["family"]]) + 1
	return counts


## --- the pool (§3) -----------------------------------------------------------


## A pool of pack-local sites, built once per world build from committed data
## with zero RNG (the filler's jitter is an id hash), all inside the engage
## rectangle: every big flat roof box, every dressed lot, the primary streets
## every 600 m of arc, and a 200 m filler lattice. Guards on every site: not
## water, no tree crown over it (blocked sites nudge along the guard ladder
## before dropping), never inside the spawn-clear radius (a data-family site
## there is dropped, a filler node moved radially out — never dropped, so the
## near pin survives the clear disc).
func _build_sites() -> void:
	_sites.clear()
	_site_cells.clear()
	var hc := world.to_local(world.home_center())
	_rect_center = Vector2(hc.x, hc.z)
	var half := world.home_rect_half()
	_rect_half = Vector2(half.x, half.y)
	var spawn := world.to_local(world.spawn_point)
	_spawn_local = Vector2(spawn.x, spawn.z)
	## Roofs — the baker's own flat-roof cut over the ground records
	## (deduped: a box crossing tiles is filed in both tiles' records).
	var seen := {}
	var flats := world.updraft_roof_boxes()
	var i := 0
	while i + 4 < flats.size():
		var x := flats[i]
		var z := flats[i + 1]
		var top := flats[i + 4]
		i += 5
		var key := Vector2(x, z)
		if seen.has(key):
			continue
		seen[key] = true
		_add_site(x, z, top, "roof", false)
	## Lots — every dressed lot's census centre, base the plate.
	if world.parking != null:
		for lot: AmesParking.Lot in world.parking.lots:
			_add_site(lot.center.x, lot.center.y, 0.0, "lot", false)
	## Pavement — the primary streets, one site every PAVEMENT_STEP of arc.
	for street: Dictionary in AmesDataPack.streets():
		if str(street.get("class", "")) != "primary":
			continue
		var pts: Array = street.get("points", [])
		if pts.size() < 2:
			continue
		var walked := 0.0
		var next_mark := 0.0
		for pi: int in range(pts.size() - 1):
			var a := Vector2(float(pts[pi][0]), float(pts[pi][1]))
			var b := Vector2(float(pts[pi + 1][0]), float(pts[pi + 1][1]))
			var seg := a.distance_to(b)
			if seg < 0.001:
				continue
			while next_mark <= walked + seg:
				var q := a.lerp(b, (next_mark - walked) / seg)
				_add_site(q.x, q.y, 0.0, "pave", false)
				next_mark += PAVEMENT_STEP
			walked += seg
	## Filler — the lattice over the engage rectangle with id-hash jitter,
	## clamped inside the rectangle.
	var x0 := _rect_center.x - _rect_half.x
	var x1 := _rect_center.x + _rect_half.x
	var z0 := _rect_center.y - _rect_half.y
	var z1 := _rect_center.y + _rect_half.y
	var ix := 0
	var gx := x0
	while gx <= x1:
		var iz := 0
		var gz := z0
		while gz <= z1:
			var node_id := "%d:%d" % [ix, iz]
			var px := clampf(gx + _filler_jitter(node_id, 17), x0, x1)
			var pz := clampf(gz + _filler_jitter(node_id, 977), z0, z1)
			_add_site(px, pz, 0.0, "fill", true)
			iz += 1
			gz += FILLER_STEP
		ix += 1
		gx += FILLER_STEP
	## The spatial hash the density queries read. Plain Arrays — a packed
	## array read out of a Dictionary Variant copies on write (the water
	## build's round-1 finding), so the hash cells must be reference types.
	for si: int in _sites.size():
		var s: Dictionary = _sites[si]
		var cell := Vector2i(floori(s["x"] / SITE_CELL), floori(s["z"] / SITE_CELL))
		if not _site_cells.has(cell):
			_site_cells[cell] = []
		(_site_cells[cell] as Array).append(si)


## Filler jitter in ±FILLER_JITTER from a fixed per-node id hash (zero RNG,
## stable across runs — the ticket's own law for the filler).
func _filler_jitter(node_id: String, salt: int) -> float:
	var h := absi((node_id + ":" + str(salt)).hash())
	return (float(h % 2001) / 1000.0 - 1.0) * FILLER_JITTER


## Runs one candidate through the guards; nudges along the guard ladder and
## handles the spawn-clear law. `movable` marks a filler node (moved at the
## spawn disc, never dropped); a data-family site inside the disc is dropped.
## The base is the walkable surface at the FINAL spot — a roof site keeps its
## box top only where it was not moved.
func _add_site(x: float, z: float, base: float, family: String, movable: bool) -> void:
	var moved := false
	if x < _rect_center.x - _rect_half.x or x > _rect_center.x + _rect_half.x \
			or z < _rect_center.y - _rect_half.y or z > _rect_center.y + _rect_half.y:
		return ## Outside the engage rectangle — the site pool is the town only.
	var to_spawn := Vector2(x, z) - _spawn_local
	if to_spawn.length() < SPAWN_CLEAR_RADIUS:
		if not movable:
			return
		var dir := to_spawn.normalized() if to_spawn.length_squared() > 0.0001 \
				else Vector2(0.0, 1.0)
		var spot := _spawn_local + dir * SPAWN_CLEAR_FILLER_RADIUS
		x = spot.x
		z = spot.y
		moved = true
	if not _place_clear(x, z):
		var nudged := _nudge_to_clear(Vector2(x, z))
		if nudged == Vector2.INF:
			return
		x = nudged.x
		z = nudged.y
		moved = true
	var base_y := base
	if moved or family != "roof":
		base_y = world.ground_height(world.to_global(Vector3(x, 0.0, z)))
	_sites.append({"x": x, "z": z, "base": base_y, "family": family})


## TRUE when the point is off water and clear of tree crowns (the two
## placement guards every site answers to).
func _place_clear(x: float, z: float) -> bool:
	if world.is_water_surface(world.to_global(Vector3(x, 0.0, z))):
		return false
	return not world.lunch_canopy_over(Vector2(x, z))


## Walks the guard ladder outward (the `AmesPedZones.GUARD_LADDER` rhythm,
## repeated to GUARD_LADDER_MAX at eight bearings) for the first clear spot;
## Vector2.INF when nothing clears — the site is dropped.
func _nudge_to_clear(from: Vector2) -> Vector2:
	var d := 0.0
	var li := 0
	while d < GUARD_LADDER_MAX:
		d += GUARD_LADDER[li]
		li = (li + 1) % GUARD_LADDER.size()
		for k: int in 8:
			var ang := TAU * float(k) / 8.0
			var q := from + Vector2(cos(ang), sin(ang)) * d
			if _place_clear(q.x, q.y):
				return q
	return Vector2.INF


## --- the pools (§4) ----------------------------------------------------------


## (T-299) One shared Shader resource across every updraft column and the boot
## prewarm rig so WebGL2 compiles and links STREAM_SHADER once before flight.
static var _shared_shader: Shader = null


static func stream_shader() -> Shader:
	if _shared_shader == null:
		_shared_shader = Shader.new()
		_shared_shader.code = STREAM_SHADER
	return _shared_shader


func _build_pools() -> void:
	_shader = stream_shader()
	_strip = _make_strip(MOBILE_STRIP_SEGMENTS if Game.is_mobile() else STRIP_SEGMENTS)
	_area_shape = CylinderShape3D.new()
	_area_shape.radius = EDGE_RADIUS
	_area_shape.height = TOP_HEIGHT
	_streams.clear()
	_areas.clear()
	for i: int in STREAM_POOL:
		_streams.append(_make_stream(i))
		_areas.append(_make_area())
	_slots.clear()
	for i: int in ACTIVE_SLOTS:
		_slots.append({"col": null, "out": null})


## A flat strip whose UVs run 0..1 across and up; the shader does the rest.
## Wound clockwise seen from the billboard camera (`across = along × to_cam`,
## so `(P01 - P00) × (P10 - P00) = along × across` opposes `to_cam`, Godot's
## front face — T-335 drops `cull_disabled`).
static func _make_strip(segments: int = STRIP_SEGMENTS) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i: int in segments + 1:
		var up := float(i) / float(segments)
		for side: int in 2:
			verts.append(Vector3(side - 0.5, up, 0.0))
			uvs.append(Vector2(side, up))
		if i > 0:
			var k := i * 2
			indices.append_array(PackedInt32Array([k - 2, k, k - 1, k - 1, k, k + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## One stream node: a translation-only MultiMeshInstance3D whose origin rides
## AT its column's base, so the engine's range measure and the shader's own
## fade both read the column itself (§4's culling law — the chunk-node
## discipline, not the bucketed family's).
func _make_stream(i: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = "Stream_%d" % i
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _strip
	mm.instance_count = _stream_instances
	mm.visible_instance_count = _stream_instances
	## (T-262, the invisible streams' root defect, measured on the box
	## 2026-12-22) The instance transforms are WRITTEN here, identity. A
	## MultiMesh allocated in code does not hand identity transforms to a
	## real renderer: every draw folds whatever the buffer holds into
	## MODEL_MATRIX, the shader's own VERTEX lands off-screen, and the
	## stream draws (draws +1) and paints nothing — under GL Compatibility
	## AND Forward+. Headless reads identity back whatever the buffer holds
	## (`get_instance_transform`), so no headless row can see it; the paint
	## readback does: 0 pixels unwritten, 932 / 59 pixels at 300 / 1,320 m
	## written (GL Compatibility, the Intel GPU). The billboards are placed
	## by the shader, so the transforms stay identity for the node's life.
	for k: int in _stream_instances:
		mm.set_instance_transform(k, Transform3D())
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("range_end", _range_end)
	mat.set_shader_parameter("seed_phase", fposmod(float(i) * 0.618034, 1.0))
	mat.set_shader_parameter("column_top", TOP_HEIGHT)
	mat.set_shader_parameter("rise_speed", RISE_SPEED)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = _range_end
	## The column's own box (radius EDGE_RADIUS + the largest puff, base − 1
	## to base + TOP_HEIGHT + 16): the frustum culls a column behind the
	## camera and the range is measured to this box.
	node.custom_aabb = AABB(
			Vector3(-EDGE_RADIUS - 6.0, -1.0, -EDGE_RADIUS - 6.0),
			Vector3((EDGE_RADIUS + 6.0) * 2.0, TOP_HEIGHT + 17.0, (EDGE_RADIUS + 6.0) * 2.0))
	## The MULTIMESH needs the same box: the shader lifts the billboards up
	## to TOP_HEIGHT above 16 one-metre quads, so the box the engine culls
	## the instances by must be the column's, not the quads' own.
	mm.custom_aabb = node.custom_aabb
	node.visible = false
	add_child(node)
	return node


## One trigger area — the exact shape of T-234's water areas on the ninth
## layer: bit 9 on the layer, only the player's bit on the mask, monitorable
## off, one cylinder of the column's radius and height. Nothing else carries
## bit 9 on a mask, so only the pigeon can ever be seen by one.
func _make_area() -> Area3D:
	var area := Area3D.new()
	area.collision_layer = AmesWorld.UPDRAFT_LAYER
	area.collision_mask = AmesWorld.PLAYER_LAYER
	area.monitorable = false
	area.monitoring = false
	var shape := CollisionShape3D.new()
	shape.shape = _area_shape
	area.add_child(shape)
	_areas_root.add_child(area)
	return area


## --- the lifecycle (§2) ------------------------------------------------------


## Boot: all twelve slots open at once, staggered ages (slot i at life
## fraction i/12 of its own lifetime, already faded in), so they never die
## together and the invariant holds from the first tick. The opening set
## satisfies both floor tiers at the spawn; the rest scatter across the
## rectangle by the seeded shuffle under the spacing rule.
func _open_boot_set() -> void:
	var focus := _spawn_local
	for i: int in ACTIVE_SLOTS:
		var lifetime := _rng.randf_range(LIFETIME_MIN, LIFETIME_MAX)
		var site := Vector2.INF
		if i == 0:
			site = _pick_site(_tier_candidates(focus, NEAR_RADIUS), Vector2.INF)
		elif i < FLOOR_COUNT:
			site = _pick_site(_tier_candidates(focus, FLOOR_RADIUS), Vector2.INF)
		else:
			site = _pick_site(_all_candidates(), Vector2.INF)
		if site == Vector2.INF:
			site = _spawn_local + Vector2(float(i) * 40.0, 200.0)
		var col := _new_column(i, site, world.ground_height(
				world.to_global(Vector3(site.x, 0.0, site.y))), lifetime, true)
		col.age = lifetime * float(i) / float(ACTIVE_SLOTS)
		_slots[i]["col"] = col
		_birth(col)
	_log_event("boot", null, "boot", Vector2.ZERO)


## Natural handover: the dying twin keeps the slot's dying half (its fade-out
## starts from its strength at this tick), the newborn carries the
## complementary half, and the replacement site is drawn by the seeded
## shuffle — inside a short tier's radius when one is short at this tick,
## across the rectangle otherwise. Never the predecessor's site.
func _handover(slot_i: int, old: Column) -> void:
	old.s0 = old.strength
	_slots[slot_i]["out"] = old
	_log_event("death", old, "natural", Vector2.ZERO)
	var site := _replacement_site(old)
	var col := _new_column(slot_i, site, world.ground_height(
			world.to_global(Vector3(site.x, 0.0, site.y))),
			_rng.randf_range(LIFETIME_MIN, LIFETIME_MAX), false)
	_slots[slot_i]["col"] = col
	_birth(col)
	_log_event("birth", col, "natural", old.site)


## The floor pass (§2): every 0.5 s, when a tier is short against the focus,
## retire up to three columns at once and birth their replacements inside
## that tier's radius. The retiring pick is the live column FARTHEST from the
## focus among those outside the tier's radius (any age); a column inside its
## tier's radius is protected until MIN_AGE. A slot mid-handover, or whose
## natural death is due inside a fade window, is never picked — the two-per-
## slot cap and the natural-death-at-its-lifetime law both hold by
## construction.
func _floor_pass() -> void:
	## The tiers read at the bird's PREDICTED position (focus + velocity x
	## 2 s) when it is flying: a 20 m/s bird otherwise outruns every near
	## column and the replacement's own 1.5 s ramp leaves the tier reading
	## short for ~2 s. Planning ahead births the replacement where the bird
	## will be, so the ramp completes before the old coverage lapses.
	var focus := _focus_local()
	if player != null and is_instance_valid(player):
		var vel := player.velocity
		var vflat := Vector2(vel.x, vel.z)
		if vflat.length() > 5.0:
			focus += vflat.normalized() * mini(vflat.length() * 2.0, 200.0)
	## A tier column within a fade window of its natural death counts as
	## gone NOW: the pass pre-births its replacement, the complementary
	## fade bridges the death, and the tier never reads short.
	var near_n := _tier_count_effective(focus, NEAR_RADIUS)
	if near_n < NEAR_COUNT:
		_fix_tier(focus, NEAR_RADIUS, mini(NEAR_COUNT - near_n, 3))
	var floor_n := _tier_count_effective(focus, FLOOR_RADIUS)
	if floor_n < FLOOR_COUNT:
		_fix_tier(focus, FLOOR_RADIUS, mini(FLOOR_COUNT - floor_n, 3))


func _fix_tier(focus: Vector2, radius: float, count: int) -> void:
	for n: int in count:
		var worst: Column = null
		var worst_d := -1.0
		for i: int in _slots.size():
			var s := _slots[i]
			var col: Column = s["col"]
			if col == null or s["out"] != null:
				continue
			## The imminent-natural guard: retiring a slot whose natural
			## death lands inside a fade window would stack a third column.
			if col.age + FADE_SECONDS >= col.lifetime:
				continue
			var d := col.site.distance_to(focus)
			if d <= radius and col.age < MIN_AGE:
				continue ## A fresh column inside its tier's radius is protected.
			if d > worst_d:
				worst_d = d
				worst = col
		if worst == null:
			return
		## A NEAR birth lands where the bird WILL be — the pass already
		## plans at the predicted focus — so the replacement ramps up on
		## the bird's line of flight and the tier never reads short.
		var site := _pick_site_near(_tier_candidates(focus, radius), worst.site,
				focus)
		if site == Vector2.INF:
			## Fewer free sites inside the radius than the tier asks: take the
			## nearest free one and say so — the site-density pin is the guard.
			push_warning("AmesUpdrafts: no free site inside radius %.0f — nearest free taken"
					% radius)
			site = _nearest_free_site(focus, worst.site)
			if site == Vector2.INF:
				return
		worst.s0 = worst.strength
		_slots[worst.slot]["out"] = worst
		_log_event("death", worst, "floor", Vector2.ZERO)
		var col := _new_column(worst.slot, site, world.ground_height(
				world.to_global(Vector3(site.x, 0.0, site.y))),
				_rng.randf_range(LIFETIME_MIN, LIFETIME_MAX), false)
		_slots[worst.slot]["col"] = col
		_birth(col)
		_log_event("birth", col, "floor", worst.site)


## The replacement site for a natural death: inside a short tier's radius
## when one is short at this tick (like any floor replacement), otherwise the
## seeded shuffle across the rectangle — always under the spacing rule and
## never on the predecessor's site.
func _replacement_site(old: Column) -> Vector2:
	var focus := _focus_local()
	var radius := -1.0
	## The dying column still reads its full strength at this tick — count
	## the tiers WITHOUT it, so a tier that loses its only member to this
	## death gets its replacement born inside the radius NOW and the
	## complementary fade bridges the gap (the newborn carries 1 - the
	## dying twin's strength, so a >= 0.5 column stands in the tier at
	## every tick of the handover).
	if _tier_count_excluding(focus, NEAR_RADIUS, old) < NEAR_COUNT:
		radius = NEAR_RADIUS
	elif _tier_count_excluding(focus, FLOOR_RADIUS, old) < FLOOR_COUNT:
		radius = FLOOR_RADIUS
	var site := Vector2.INF
	if radius > 0.0:
		site = _pick_site(_tier_candidates(focus, radius), old.site)
	if site == Vector2.INF:
		site = _pick_site(_all_candidates(), old.site)
	if site == Vector2.INF:
		push_warning("AmesUpdrafts: no free site for a natural replacement — nearest free taken")
		site = _nearest_free_site(focus, old.site)
	if site == Vector2.INF:
		site = old.site + Vector2(MIN_SPACING * 2.0, 0.0)
	return site


## A newborn takes its pools (a free stream + area), places them, re-seeds
## its stream's phases and writes its instance customs once.
func _birth(col: Column) -> void:
	var idx := _pool_index(col.slot)
	col.pool_idx = idx
	col.area = _areas[idx]
	col.stream = _streams[idx]
	col.area.position = Vector3(col.site.x, col.base_y + TOP_HEIGHT * 0.5, col.site.y)
	col.area.monitoring = true
	col.stream.position = Vector3(col.site.x, col.base_y, col.site.y)
	col.stream.visible = true
	## A newborn over a dying twin carries the complement NOW — its field
	## default (1.0) would read through the birth tick and break the
	## twelve-sum for readers between the birth and the next strength pass.
	var dying: Column = _slots[col.slot]["out"]
	if dying != null:
		col.strength = clampf(1.0 - dying.strength, 0.0, 1.0)
	var mat := col.stream.material_override as ShaderMaterial
	mat.set_shader_parameter("seed_phase",
			fposmod(_rng.randf() + float(_stream_serial) * 0.38197, 1.0))
	col.warn = _column_warn(col)
	mat.set_shader_parameter("life_strength", col.strength)
	mat.set_shader_parameter("despawn_warn", col.warn)
	_stream_serial += 1
	var phases := PackedFloat32Array()
	phases.resize(_stream_instances)
	for k: int in _stream_instances:
		phases[k] = (k + _rng.randf()) / _stream_instances ## Spread out, so no column comes up bare.
	col.stream.set_meta("phases", phases)
	_birth_serial += 1
	col.birth_serial = _birth_serial
	_write_stream(col)
	## The phase rides the instance custom data (see the shader).
	for k: int in _stream_instances:
		col.stream.multimesh.set_instance_custom_data(k, Color(
				phases[k], 1.0 if k == 0 else 0.0, 0.0, 1.0))


## (T-345) Despawn warning ramp 0..1 over the column's final WARN_SECONDS.
static func _column_warn(col: Column) -> float:
	if col.lifetime <= 0.0:
		return 0.0
	return clampf((col.age - (col.lifetime - WARN_SECONDS)) / WARN_SECONDS, 0.0, 1.0)


## Writes a column's fade and despawn-warning state — uniform writes per node.
func _write_stream(col: Column) -> void:
	var mat := col.stream.material_override as ShaderMaterial
	mat.set_shader_parameter("life_strength", col.strength)
	mat.set_shader_parameter("despawn_warn", col.warn)
	col.written_strength = col.strength
	col.written_warn = col.warn


## Strength update for one slot: solo columns fade in from birth (boot
## columns open already faded); a handover pair is COMPLEMENTARY — the dying
## twin decays linearly from its strength at death and the newborn carries
## 1 minus it, so the slot sums to exactly one through every tick of every
## fade.
func _update_strengths(slot_i: int) -> void:
	var col: Column = _slots[slot_i]["col"]
	var dying: Column = _slots[slot_i]["out"]
	if col == null:
		return
	if dying != null:
		dying.strength = maxf(dying.s0 * (1.0 - dying.die_age / FADE_SECONDS), 0.0)
		dying.warn = 1.0
		col.strength = 1.0 - dying.strength
	elif col.born_faded:
		col.strength = 1.0
	else:
		col.strength = clampf(col.age / FADE_SECONDS, 0.0, 1.0)
	col.warn = _column_warn(col)
	if col.stream != null and (absf(col.strength - col.written_strength) > 0.002 \
			or absf(col.warn - col.written_warn) > 0.01):
		_write_stream(col)
	if dying != null and dying.stream != null \
			and (absf(dying.strength - dying.written_strength) > 0.002 \
					or absf(dying.warn - dying.written_warn) > 0.01):
		_write_stream(dying)


## A column leaves its pools: the area stops watching, the stream hides.
func _clear_column(col: Column) -> void:
	if col.area != null:
		col.area.monitoring = false
	if col.stream != null:
		col.stream.visible = false


func _clear_slot(slot_i: int) -> void:
	var col: Column = _slots[slot_i]["col"]
	if col != null:
		_clear_column(col)
		_log_event("cleared", col, "stage", Vector2.ZERO)
	var dying: Column = _slots[slot_i]["out"]
	if dying != null:
		_clear_column(dying)
		_log_event("cleared", dying, "stage", Vector2.ZERO)
	_slots[slot_i]["col"] = null
	_slots[slot_i]["out"] = null


func _new_column(slot_i: int, site: Vector2, base_y: float, lifetime: float,
		faded: bool) -> Column:
	var col := Column.new()
	col.slot = slot_i
	col.site = site
	col.base_y = base_y
	col.lifetime = lifetime
	col.born_faded = faded
	return col


## The radial × vertical half of `lift_at` for one column.
func _column_lift(col: Column, local: Vector3) -> float:
	if col.strength <= 0.0:
		return 0.0
	var dx := local.x - col.site.x
	var dz := local.z - col.site.y
	var d := sqrt(dx * dx + dz * dz)
	if d >= EDGE_RADIUS:
		return 0.0
	var radial := 1.0
	if d > CORE_RADIUS:
		radial = 1.0 - (d - CORE_RADIUS) / (EDGE_RADIUS - CORE_RADIUS)
	var h := local.y - col.base_y
	if h <= 0.0 or h >= TOP_HEIGHT:
		return 0.0
	var top_full := TOP_HEIGHT * (1.0 - TOP_TAPER)
	var vertical := 1.0
	if h > top_full:
		vertical = 1.0 - (h - top_full) / (TOP_HEIGHT - top_full)
	return col.strength * radial * vertical


## --- picks and candidates ----------------------------------------------------


func _focus_local() -> Vector2:
	var local := world.to_local(_focus)
	return Vector2(local.x, local.z)


## TRUE when the pool site stands MIN_SPACING clear of every live column and
## is not the excluded site (a replacement never reuses its predecessor's).
func _site_free(i: int, exclude: Vector2) -> bool:
	var s: Dictionary = _sites[i]
	var p := Vector2(s["x"], s["z"])
	if exclude != Vector2.INF and p.distance_squared_to(exclude) < 1.0:
		return false
	var min2 := MIN_SPACING * MIN_SPACING
	## Presence, not strength: a newborn's complementary strength is exactly
	## 0.0 on its birth tick, and the next birth of the same floor pass must
	## still stand MIN_SPACING from it.
	for slot: Dictionary in _slots:
		var col: Column = slot["col"]
		if col != null and p.distance_squared_to(col.site) < min2:
			return false
		var dying: Column = slot["out"]
		if dying != null and p.distance_squared_to(dying.site) < min2:
			return false
	return true


## The free candidate nearest `prefer` — the floor's near-tier births land
## where the flying bird is headed; Vector2.INF when the list is empty.
func _pick_site_near(candidates: Array, exclude: Vector2,
		prefer: Vector2) -> Vector2:
	if candidates.is_empty():
		return Vector2.INF
	var best := Vector2.INF
	var best_d := INF
	for i: int in candidates:
		if not _site_free(i, exclude):
			continue
		var s: Dictionary = _sites[i]
		var p := Vector2(s["x"], s["z"])
		var d := p.distance_squared_to(prefer)
		if d < best_d:
			best_d = d
			best = p
	return best


## The seeded shuffle (Fisher–Yates over a COPY of the candidates) picks the
## first free site; Vector2.INF when the list is empty.
func _pick_site(candidates: Array, exclude: Vector2) -> Vector2:
	if candidates.is_empty():
		return Vector2.INF
	var order := candidates.duplicate()
	for i: int in range(order.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	for i: int in order:
		if _site_free(i, exclude):
			var s: Dictionary = _sites[i]
			return Vector2(s["x"], s["z"])
	return Vector2.INF


## The floor's fallback: the nearest pool site to the focus that is free —
## the push_warning caller above records the shortfall.
func _nearest_free_site(focus: Vector2, exclude: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for i: int in _sites.size():
		if not _site_free(i, exclude):
			continue
		var s: Dictionary = _sites[i]
		var d := Vector2(s["x"], s["z"]).distance_squared_to(focus)
		if d < best_d:
			best_d = d
			best = Vector2(s["x"], s["z"])
	return best


## Pool indices in the hash cells the radius touches.
func _sites_near(focus: Vector2, radius: float) -> Array:
	var cx := floori(focus.x / SITE_CELL)
	var cz := floori(focus.y / SITE_CELL)
	var span := ceili(radius / SITE_CELL)
	var out: Array = []
	for dx: int in range(-span, span + 1):
		for dz: int in range(-span, span + 1):
			var cell: Array = _site_cells.get(Vector2i(cx + dx, cz + dz), [])
			for i: int in cell:
				out.append(i)
	return out


func _tier_candidates(focus: Vector2, radius: float) -> Array:
	var out: Array = []
	var r2 := radius * radius
	for i: int in _sites_near(focus, radius):
		if not _site_free(i, Vector2.INF):
			continue
		var s: Dictionary = _sites[i]
		if Vector2(s["x"], s["z"]).distance_squared_to(focus) <= r2:
			out.append(i)
	return out


func _all_candidates() -> Array:
	var out: Array = []
	for i: int in _sites.size():
		if _site_free(i, Vector2.INF):
			out.append(i)
	return out


## `_tier_count` with one column not counted (a natural death's replacement
## site is chosen while its dying twin still reads full strength).
func _tier_count_excluding(focus: Vector2, radius: float, excluded: Column) -> int:
	var n := 0
	var r2 := radius * radius
	for slot: Dictionary in _slots:
		var col: Column = slot["col"]
		if col != null and col != excluded and col.strength >= 0.5 \
				and col.site.distance_squared_to(focus) <= r2:
			n += 1
		var dying: Column = slot["out"]
		if dying != null and dying != excluded and dying.strength >= 0.5 \
				and dying.site.distance_squared_to(focus) <= r2:
			n += 1
	return n


## `_tier_count` with a column whose natural death lands inside a fade
## window (age + FADE_SECONDS ≥ lifetime, solo in its slot) already
## discounted — the floor pre-births its replacement so the handover's
## complementary fade bridges the death without a short tick.
func _tier_count_effective(focus: Vector2, radius: float) -> int:
	var n := 0
	var r2 := radius * radius
	for slot: Dictionary in _slots:
		var col: Column = slot["col"]
		if col != null and col.strength >= 0.5 \
				and col.site.distance_squared_to(focus) <= r2:
			## About to die naturally within the newborn's own ramp (3 s fade
			## + 1.5 s to half strength) — counted as gone NOW, so the floor
			## pre-births and the death is bridged with margin.
			if slot["out"] == null \
					and col.age + FADE_SECONDS + FADE_SECONDS * 0.5 >= col.lifetime:
				continue
			n += 1
		var dying: Column = slot["out"]
		if dying != null and dying.strength >= 0.5 \
				and dying.site.distance_squared_to(focus) <= r2:
			n += 1
	return n


## Count of live columns of strength ≥ 0.5 within the radius of the focus.
func _tier_count(focus: Vector2, radius: float) -> int:
	var n := 0
	var r2 := radius * radius
	for slot: Dictionary in _slots:
		var col: Column = slot["col"]
		if col != null and col.strength >= 0.5 \
				and col.site.distance_squared_to(focus) <= r2:
			n += 1
		var dying: Column = slot["out"]
		if dying != null and dying.strength >= 0.5 \
				and dying.site.distance_squared_to(focus) <= r2:
			n += 1
	return n


## The stream/area pool slot a newborn borrows: the FREE half of its slot's
## pair {i, i + ACTIVE_SLOTS} — the half its dying twin does not hold. A
## naive out-dominant rule kept handing the newborn the SAME node as the
## dying twin from the slot's second handover on (the solo survivor stays
## on i + ACTIVE_SLOTS while the twin dies holding it), leaving the new
## column with no stream and no trigger for its whole life — measured in
## play: after ~2 min none of the twelve live columns showed a stream.
func _pool_index(slot_i: int) -> int:
	var dying: Column = _slots[slot_i]["out"]
	if dying != null and dying.pool_idx >= 0:
		return slot_i + ACTIVE_SLOTS if dying.pool_idx == slot_i else slot_i
	return slot_i


func _log_event(kind: String, col: Column, reason: String, prev: Vector2) -> void:
	events.append({
		"kind": kind,
		"slot": col.slot if col != null else -1,
		"x": col.site.x if col != null else 0.0,
		"z": col.site.y if col != null else 0.0,
		"px": prev.x,
		"pz": prev.y,
		"age": col.age if col != null else 0.0,
		"serial": col.birth_serial if col != null else -1,
		"reason": reason,
	})
	while events.size() > 256:
		events.pop_front() ## Drop the oldest — consumers drain, never index.
