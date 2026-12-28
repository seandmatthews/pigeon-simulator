class_name AmesDataPack
## Static loader for the committed Ames city database (T-171).
##
## The pack lives at `data/ames/ames_core.json`, distilled offline from the
## ring-0 survey's OSM dataset by `tools/ames_distill.py` (byte-identical on
## every re-run; see the script header). (T-295) Boot reads the pack's binary
## cache, `data/ames/ames_core.bin`, which `tools/bake_pack_cache.gd` writes
## from that JSON — parsing the 4.45 MB of text cost 107 ms and an 18 MB
## text buffer on the gate box at every boot, more under WASM. The JSON
## stays the source of truth: wherever it ships beside the cache it is
## checked against the cache's stamp and read instead when they disagree.
## This class loads the pack once and hands out typed slices — the city code
## consumes it directly; NO autoload (none is warranted until a ticket needs
## a global).
##
## Coordinate convention (master plan §2, mirrored from the distiller):
## local meters, origin at Lincoln Way × Welch, +X east, −Z north, Y up,
## equirectangular scale at lat 42.02. Re-centering is a pack-version bump,
## never a refactor — everything reads origin/scale from `meta()` except this
## class's pinned constants, which `ames_data_integrity` keeps in lockstep
## with the pack.
##
## Pack v5 (T-303): every building may carry `yaw` and `parts` (its walls —
## `building_parts()` / `building_yaw()` read them, and answer the bounding
## box when a building has neither, which is most of the town), `height_src`,
## and the facts fields `wall`, `trim`, `roof`, `windows`. They ride the
## whole pack Dictionary like every other field, so the binary cache carries
## them with no encoding change — its stamp (the JSON's SHA-256) is what
## retires a cache baked before them.
##
## (T-309) The `highway` layer joins the same way the river, the planted
## trees and the street trees did (T-236 / T-240 / T-304): one key, no
## version bump, carried whole by the cache. It is US 30 as SCENERY —
## `highway()` hands out `{source, ways, trees}`; nothing of it is a street.
## Its ways are clipped over the core box grown 50 m (the road hugs the
## south edge; see the distiller's HIGHWAY_EDGE_MARGIN_M).
##
## (T-312) The `landcover` layer joins the same way (one key, no version
## bump, carried whole by the cache): the mapped woods, scrub, grassland,
## wetland and farmland polygons as `landcover()` — their ground cut per tile,
## the woods' clump centres, Brookside's infields. `scripts/ames_landcover.gd`
## builds it at boot.
##
## Facing convention: compass degrees, 0 = north (−Z), 90 = east (+X);
## `facing_to_yaw()` converts to a Godot `rotation.y`.

const PACK_PATH := "res://data/ames/ames_core.json"
## (T-295) The pack's binary runtime cache: the magic, the source JSON's
## SHA-256 (32 raw bytes), then the parsed pack as one Variant — the body
## `var_to_bytes` writes, with no length prefix.
const PACK_CACHE_PATH := "res://data/ames/ames_core.bin"
const PACK_CACHE_MAGIC := "AMESPKC1"
## (T-325) The slim web runtime pack: omits baker/test-only layers (`trails`,
## `trees`, `trees_planted`, `trees_street`, `landcover.polygons`/`infields`,
## and all but the ~4 buildings read at runtime). Web exports ship this file
## alone; desktop, bakes, and tests keep the full pack.
const PACK_RUNTIME_PATH := "res://data/ames/ames_runtime.bin"
const PACK_RUNTIME_MAGIC := "AMESPKR1"
## The Central Campus lawn layer (T-187) — the campus walk chains (the two
## crossing sight axes among them), the path ribbons' data widths and the
## Four Seasons fountain's data position, distilled from the survey OSM
## extract (each entry names its ways; see the file's own meta for the
## provenance and the census §7.3 default-width rule the ribbon widths ride).
const CAMPUS_LAWN_PATH := "res://data/ames/campus_lawn.json"

## The ODbL attribution obligation (ODBL-NOTE.md). Surfaces in the README
## today; the in-game credits screen lands with T-197 (R4·text-capability).
const ATTRIBUTION := "Map data © OpenStreetMap contributors"

## Coordinate constants — MUST stay equal to the pack's meta (pinned together
## by the `ames_data_integrity` sim scenario, which recomputes them from the
## closed form).
const ORIGIN_LON := -93.65015 ## Lincoln Way × Welch (survey verification §1)
const ORIGIN_LAT := 42.02278 ## Lincoln Way mean lat, Campustown window
const SCALE_LAT := 42.02 ## equirectangular scale latitude
const M_PER_DEG_LAT := 111074.0 ## survey standard at 42.02 N
const M_PER_DEG_LON := 82700.8758 ## 111320 · cos(42.02°)

static var _pack: Dictionary = {}
static var _campus_lawn: Dictionary = {}
static var _streets: Array[Dictionary] = []
static var _buildings: Array[Dictionary] = []
static var _pois: Array[Dictionary] = []
static var _water: Array[Dictionary] = []
static var _parks: Array[Dictionary] = []
static var _trails: Array[Dictionary] = []
static var _parking: Array[Dictionary] = []
static var _trees: PackedVector2Array = PackedVector2Array()
static var _trees_planted: PackedVector2Array = PackedVector2Array() ## (T-240) the overlay
static var _trees_street: PackedVector2Array = PackedVector2Array() ## (T-304) the residential rows
static var _rail: Dictionary = {}
static var _highway: Dictionary = {} ## (T-309) US 30 as scenery
static var _landcover: Dictionary = {} ## (T-312) woods, prairie and farm fields
## (T-295, T-325) Where the pack was read from — "cache", "json", or
## "runtime_cache"; `force_runtime_pack` is the Gate 1b test seam.
static var loaded_from: String = ""
static var is_runtime_pack: bool = false
static var force_runtime_pack: bool = false


## (T-325) Clears all cached pack slices so a test can switch between full and
## runtime packs cleanly.
static func reset_cache() -> void:
	_pack = {}
	_core_rect = Rect2()
	_streets.clear()
	_buildings.clear()
	_pois.clear()
	_water.clear()
	_parks.clear()
	_trails.clear()
	_parking.clear()
	_trees = PackedVector2Array()
	_trees_planted = PackedVector2Array()
	_trees_street = PackedVector2Array()
	_rail = {}
	_highway = {}
	_landcover = {}
	loaded_from = ""
	is_runtime_pack = false


## (T-325) Releases heavy boot-only layers once the world is built, keeping
## `_pois` and `_core_rect` warm for `PigeonMap` (the only post-boot readers).
static func release_boot_layers() -> void:
	core_rect()
	pois()
	_pack = {}
	_streets.clear()
	_buildings.clear()
	_water.clear()
	_parks.clear()
	_trails.clear()
	_parking.clear()
	_trees = PackedVector2Array()
	_trees_planted = PackedVector2Array()
	_trees_street = PackedVector2Array()
	_rail = {}
	_highway = {}
	_landcover = {}


## (T-325) Produces the slim web runtime pack from a full parsed pack: strips
## baker/test-only layers and keeps only the ~4 buildings the running game
## queries (North Grand Mall, CyRide depot, and Main Street bar-blade seeds).
static func build_runtime_pack(full: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in full:
		var k := str(key)
		if k in ["trails", "trees", "trees_planted", "trees_street"]:
			continue
		if k == "buildings":
			var kept: Array = []
			for b: Dictionary in full.get("buildings", []):
				if _is_runtime_building(b):
					kept.append(b)
			out["buildings"] = kept
		elif k == "landcover":
			var lc: Dictionary = full.get("landcover", {})
			var slim_lc := {}
			if lc.has("ground"):
				slim_lc["ground"] = lc["ground"]
			if lc.has("clumps"):
				slim_lc["clumps"] = lc["clumps"]
			out["landcover"] = slim_lc
		else:
			out[k] = full[key]
	out["_runtime_pack"] = true
	return out


## (T-325) Leaf copies of the three runtime building-filter predicates so
## `AmesDataPack` never creates a cyclic import with `AmesWorld` /
## `AmesParking` / `AmesPaving` (pinned in lockstep by `runtime_data_pack`).
const RUNTIME_MALL_BUILDING_ID := "way/237254809"
const RUNTIME_DEPOT_NAME_KEYS: Array[String] = ["cyride", "bus depot", "bus garage"]
const RUNTIME_FABRIC_BAR_TOKENS: Array[String] = ["whiskey river", "mary jane"]
const RUNTIME_FABRIC_ROW_X := Vector2(2752.0, 3292.0)
const RUNTIME_FABRIC_ROW_Z := Vector2(-300.0, -220.0)


static func _is_runtime_building(b: Dictionary) -> bool:
	if str(b.get("id", "")) == RUNTIME_MALL_BUILDING_ID:
		return true
	var nm := str(b.get("name", "")).to_lower()
	if nm.is_empty():
		return false
	for key: String in RUNTIME_DEPOT_NAME_KEYS:
		if nm.contains(key):
			return true
	for tok: String in RUNTIME_FABRIC_BAR_TOKENS:
		if nm.contains(tok):
			var c: Variant = b.get("centroid")
			if c is Array and (c as Array).size() >= 2:
				var bx := float((c as Array)[0])
				var bz := float((c as Array)[1])
				if bx >= RUNTIME_FABRIC_ROW_X.x and bx <= RUNTIME_FABRIC_ROW_X.y \
						and bz >= RUNTIME_FABRIC_ROW_Z.x and bz <= RUNTIME_FABRIC_ROW_Z.y:
					return true
	return false


## Loads the committed pack (once) into typed static caches: the binary
## cache when it stands and matches the JSON beside it, else the JSON, else
## the web runtime cache (`ames_runtime.bin`).
static func load_pack() -> Dictionary:
	if not _pack.is_empty():
		return _pack
	var pack: Dictionary = {}
	if force_runtime_pack:
		pack = _read_cache_file(PACK_RUNTIME_PATH, PACK_RUNTIME_MAGIC, "runtime_cache")
	else:
		pack = _read_cache_file(PACK_CACHE_PATH, PACK_CACHE_MAGIC, "cache")
		if pack.is_empty() and FileAccess.file_exists(PACK_PATH):
			pack = _read_json()
		if pack.is_empty():
			pack = _read_cache_file(PACK_RUNTIME_PATH, PACK_RUNTIME_MAGIC, "runtime_cache")
	if pack.is_empty():
		return {}
	_pack = pack
	is_runtime_pack = bool(_pack.get("_runtime_pack", false))
	_streets.clear()
	for e: Dictionary in _pack.get("streets", []):
		_streets.append(e)
	_buildings.clear()
	for e: Dictionary in _pack.get("buildings", []):
		_buildings.append(e)
	_pois.clear()
	for e: Dictionary in _pack.get("pois", []):
		_pois.append(e)
	_water.clear()
	for e: Dictionary in _pack.get("water", []):
		_water.append(e)
	_parks.clear()
	for e: Dictionary in _pack.get("parks", []):
		_parks.append(e)
	_trails.clear()
	for e: Dictionary in _pack.get("trails", []):
		_trails.append(e)
	_parking.clear()
	for e: Dictionary in _pack.get("parking", []):
		_parking.append(e)
	_rail = _pack.get("rail", {})
	_highway = _pack.get("highway", {})
	_landcover = _pack.get("landcover", {})
	_trees = PackedVector2Array()
	for p: Array in _pack.get("trees", []):
		_trees.append(Vector2(p[0], p[1]))
	_trees_planted = PackedVector2Array()
	for p: Array in (_pack.get("trees_planted", {}) as Dictionary).get("points", []):
		_trees_planted.append(Vector2(p[0], p[1]))
	_trees_street = PackedVector2Array()
	for p: Array in (_pack.get("trees_street", {}) as Dictionary).get("points", []):
		_trees_street.append(Vector2(p[0], p[1]))
	return _pack


## (T-295, T-325) Reads one stamped binary pack cache, or `{}` when absent or
## stale against the committed JSON beside it.
static func _read_cache_file(path: String, expected_magic: String,
		source_tag: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var magic := expected_magic.to_utf8_buffer()
	if file.get_buffer(magic.size()) != magic:
		push_error("AmesDataPack: %s is not a pack cache (bad magic)" % path)
		return {}
	var stamp := file.get_buffer(32).hex_encode()
	if FileAccess.file_exists(PACK_PATH) and FileAccess.get_sha256(PACK_PATH) != stamp:
		push_error("AmesDataPack: %s was baked from another %s (stale) — run tools/bake_pack_cache.gd" % [
				path, PACK_PATH])
		return {}
	var cached: Variant = bytes_to_var(file.get_buffer(file.get_length() - 40))
	file.close()
	if not (cached is Dictionary) or (cached as Dictionary).is_empty():
		push_error("AmesDataPack: %s carries no pack" % path)
		return {}
	loaded_from = source_tag
	return cached


## The source JSON, parsed (the fallback, and the only path on a checkout
## that has not baked its cache yet).
static func _read_json() -> Dictionary:
	var text := FileAccess.get_file_as_string(PACK_PATH)
	if text.is_empty():
		push_error("AmesDataPack: cannot read %s" % PACK_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or (parsed as Dictionary).is_empty():
		push_error("AmesDataPack: %s is not a JSON object" % PACK_PATH)
		return {}
	loaded_from = "json"
	return parsed


static func meta() -> Dictionary:
	return load_pack().get("meta", {})


## The Central Campus lawn layer (`data/ames/campus_lawn.json`, T-187), parsed
## once: `{meta, paths: [{id, way, width_m, chain}], fountain: {way, ring,
## plaza_way, plaza_ring}}` — `{}` on failure (the lawn dress builds empty and
## the gate fails loudly on the missing layer). Chains are pack-local XZ,
## the world node IS the pack frame.
static func campus_lawn() -> Dictionary:
	if not _campus_lawn.is_empty():
		return _campus_lawn
	var text := FileAccess.get_file_as_string(CAMPUS_LAWN_PATH)
	if text.is_empty():
		push_error("AmesDataPack: cannot read %s" % CAMPUS_LAWN_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or (parsed as Dictionary).is_empty():
		push_error("AmesDataPack: %s is not a JSON object" % CAMPUS_LAWN_PATH)
		return {}
	_campus_lawn = parsed
	return _campus_lawn


## WGS84 lon/lat -> local meters. THE transform (the GDScript twin of the
## distiller's `to_local`; constants pinned above).
static func wgs84_to_local(lon: float, lat: float) -> Vector3:
	return Vector3((lon - ORIGIN_LON) * M_PER_DEG_LON, 0.0,
			-(lat - ORIGIN_LAT) * M_PER_DEG_LAT)


## Local meters -> WGS84 lon/lat (inverse; y ignored).
static func local_to_wgs84(pos: Vector3) -> Vector2:
	return Vector2(ORIGIN_LON + pos.x / M_PER_DEG_LON,
			ORIGIN_LAT - pos.z / M_PER_DEG_LAT)


## (T-249) The core box in pack-local metres — the bake's own footprint, read
## off the pack's `core_bbox_wsen` through the one transform above. Nothing
## outside it was ever painted, so a lot polygon or a stall that runs past an
## edge stands on the bare plate. `Rect2()` when the pack is missing (callers
## skip the clip).
static var _core_rect := Rect2()


static func core_rect() -> Rect2:
	if _core_rect.size == Vector2.ZERO:
		var bb: Array = meta().get("core_bbox_wsen", [])
		if bb.size() < 4:
			return Rect2()
		var nw := wgs84_to_local(float(bb[0]), float(bb[3])) ## W, N
		var se := wgs84_to_local(float(bb[2]), float(bb[1])) ## E, S
		_core_rect = Rect2(nw.x, nw.z, se.x - nw.x, se.z - nw.z)
	return _core_rect


## Compass facing (0 = north, 90 = east) -> Godot yaw radians.
static func facing_to_yaw(facing_deg: float) -> float:
	return -deg_to_rad(facing_deg)


static func streets() -> Array[Dictionary]:
	load_pack()
	return _streets


static func buildings() -> Array[Dictionary]:
	load_pack()
	return _buildings


static func pois() -> Array[Dictionary]:
	if _pois.is_empty():
		load_pack()
	return _pois


## POIs of one tier. Venues carry tier 1–3; landmarks carry their "Top 15
## from the air" rank (1–15), so `kind` disambiguates ("venue" default —
## the tier concept belongs to the venue inventory).
static func pois_of(tier: int, kind: String = "venue") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in pois():
		if int(p.get("tier", -1)) == tier and str(p.get("kind", "")) == kind:
			out.append(p)
	return out


static func venues() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in pois():
		if str(p.get("kind", "")) == "venue":
			out.append(p)
	return out


static func landmarks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in pois():
		if str(p.get("kind", "")) == "landmark":
			out.append(p)
	return out


static func water() -> Array[Dictionary]:
	load_pack()
	return _water


static func rail() -> Dictionary:
	load_pack()
	return _rail


static func parks() -> Array[Dictionary]:
	load_pack()
	return _parks


## The trail parks' runs (T-205; T-240 added the ISU Arboretum's 14) — the pack
## `trails` layer: footway/
## path/cycleway runs whose midpoints sit inside the Ada Hayden / Inis Grove
## / Moore Memorial park rings, `{park, kind, km, points}` each (points in
## pack-local meters). The bake paints them as the trail_quads family.
static func trails() -> Array[Dictionary]:
	load_pack()
	if is_runtime_pack:
		push_error("AmesDataPack: 'trails' is omitted from the runtime pack (baker/test only)")
		return []
	return _trails


## The amenity=parking stock (T-182) — the census §3 layer, distilled verbatim
## (480 areas / 73.6 ha; 19 tailgate-zone lots; the `kind` field carries the
## OSM `parking` subtype — `street_side` / `lane` are the curb bay stock).
static func parking() -> Array[Dictionary]:
	load_pack()
	return _parking


## Tree scatter seeds (x, z local meters) — the mapped `natural=tree` nodes
## (6,753 at the v4 box; census §5). Returns the pack's OWN array: Godot passes
## packed arrays BY REFERENCE, so never append onto it — the bake's list is
## `trees() + trees_planted() + trees_street()` (the `+` builds a new array).
static func trees() -> PackedVector2Array:
	load_pack()
	if is_runtime_pack:
		push_error("AmesDataPack: 'trees' is omitted from the runtime pack (baker/test only)")
		return PackedVector2Array()
	return _trees


## (T-240) The planted-tree overlay — hand-placed groves the distiller
## expands deterministically (the pack's `trees_planted` {source, points};
## OSM maps no tree in the ISU Arboretum). Baked through the SAME law as
## the mapped list; the mapped count and its census claim never move.
static func trees_planted() -> PackedVector2Array:
	load_pack()
	if is_runtime_pack:
		push_error("AmesDataPack: 'trees_planted' is omitted from the runtime pack (baker/test only)")
		return PackedVector2Array()
	return _trees_planted


## (T-304) The residential street rows, generated by the distiller (the pack's
## `trees_street` {source, points}): a stand-in for the canopy OSM does not map.
static func trees_street() -> PackedVector2Array:
	load_pack()
	if is_runtime_pack:
		push_error("AmesDataPack: 'trees_street' is omitted from the runtime pack (baker/test only)")
		return PackedVector2Array()
	return _trees_street


## (T-309) The highway layer — US 30 and its ramps as SCENERY, never a
## street: `{source, ways, trees}`. `ways` holds one entry per OSM way run
## over the core box grown 50 m — `{id, class, ref, oneway, lanes, bridge,
## layer, width_m, width_source, km, points}` with the centreline in pack-local metres and
## the width an ESTIMATE the pack names as one; `trees` is
## `{source, points}` — the interchange's canopy, in the same `[x, z]` form
## as `trees_planted`. `{}` on a pack that predates the layer (the world
## then builds no highway). Nothing here joins `streets()` or the graph.
static func highway() -> Dictionary:
	load_pack()
	return _highway


## (T-309) The highway's canopy as xz points — empty when the layer is absent.
static func highway_trees() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in (highway().get("trees", {}) as Dictionary).get("points", []):
		out.append(Vector2(p[0], p[1]))
	return out


## (T-312) The landcover layer — woods, prairie and farm fields where OSM maps
## them: `{polygons, ground, clumps, infields}`. `polygons` is the record of
## what the layer claims (every mapped patch clipped to the core box: `id`,
## `kind`, `ring`, `holes`, `area_m2`); `ground.tiles` the ground per 256 m
## tile (`parts` of kind `k`, swatch `c` and quads `v`); `clumps.v` the woods'
## clump centres. The `v` / `ring` / `holes` values are base64 blobs — the
## ground's of int32, the rest of float32 (`f32_blob`, `i32_blob`,
## `landcover_clumps` and `landcover_ring` decode them).
## `infields` is Brookside's four diamonds. `{}` on a pack that predates the
## layer (the world then builds no landcover).
static func landcover() -> Dictionary:
	load_pack()
	return _landcover


## (T-312) One of the layer's float32 blobs (the distiller's `_lc_f32`) as
## floats, or an int32 blob (`_lc_i32`) as ints: the engine decodes either in
## one call.
static func f32_blob(text: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(text).to_float32_array()


static func i32_blob(text: String) -> PackedInt32Array:
	return Marshalls.base64_to_raw(text).to_int32_array()


## (T-312) The woods' clump centres as the builder reads them: [x, z, edge
## factor, kind] per clump, four floats each. Empty on a pack without the layer.
static func landcover_clumps() -> PackedFloat32Array:
	return f32_blob(str((landcover().get("clumps", {}) as Dictionary).get("v", "")))


## (T-312) A landcover polygon's ring — or its `hole`-th hole — in pack metres.
## Empty on a malformed record.
static func landcover_ring(record: Dictionary, hole: int = -1) -> PackedVector2Array:
	if is_runtime_pack and not record.has("ring"):
		push_error("AmesDataPack: 'landcover.polygons' is omitted from the runtime pack (baker/test only)")
		return PackedVector2Array()
	var text := str(record.get("ring", ""))
	if hole >= 0:
		var holes: Array = record.get("holes", [])
		text = str(holes[hole]) if hole < holes.size() else ""
	var f := f32_blob(text)
	var out := PackedVector2Array()
	if f.size() % 2 != 0:
		return out
	out.resize(f.size() / 2)
	for i: int in out.size():
		out[i] = Vector2(f[2 * i], f[2 * i + 1])
	return out


static func building_by_id(id: String) -> Dictionary:
	for b: Dictionary in buildings():
		if str(b.get("id", "")) == id:
			return b
	if is_runtime_pack:
		push_error("AmesDataPack: building_by_id('%s') is unavailable in the runtime pack" % id)
	return {}


## (T-303) A building's walls as `[x, z, w, d]` rectangles in world meters,
## largest first: the pack's `parts` when it carries them, else its
## bounding box once (a building that IS its box stores no `parts`). Each
## is `building_yaw(b)` about +Y; read both through these two.
static func building_parts(b: Dictionary) -> Array:
	var parts: Variant = b.get("parts")
	if parts != null:
		return parts
	var c: Array = b.get("centroid", [0.0, 0.0])
	var s: Array = b.get("bbox_m", [0.0, 0.0])
	return [[float(c[0]), float(c[1]), float(s[0]), float(s[1])]]


## (T-303) A building's yaw in radians — Godot's rotation about +Y of the
## frame its parts are measured in; 0 when the pack stores none.
static func building_yaw(b: Dictionary) -> float:
	return float(b.get("yaw", 0.0))


## Nearest street centerline to a world position (y ignored). Returns
## `{}`-adjacent Dictionary `{name, class, width_m, km, distance_m, point}`
## where `point` is the closest point ON the centerline — or an empty
## Dictionary when the pack has no streets.
static func nearest_street(pos: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d2 := INF
	for s: Dictionary in streets():
		var pts: Array = s.get("points", [])
		for i: int in range(pts.size() - 1):
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var ax: float = a[0]
			var az: float = a[1]
			var dx: float = b[0] - ax
			var dz: float = b[1] - az
			var l2 := dx * dx + dz * dz
			var t := 0.0
			if l2 > 1e-12:
				t = clampf(((pos.x - ax) * dx + (pos.z - az) * dz) / l2, 0.0, 1.0)
			var px := ax + t * dx
			var pz := az + t * dz
			var d2 := (pos.x - px) * (pos.x - px) + (pos.z - pz) * (pos.z - pz)
			if d2 < best_d2:
				best_d2 = d2
				best = {
					"name": s.get("name", ""),
					"class": s.get("class", ""),
					"width_m": s.get("width_m", 0.0),
					"km": s.get("km", 0.0),
					"distance_m": sqrt(d2),
					"point": Vector3(px, 0.0, pz),
				}
	return best
