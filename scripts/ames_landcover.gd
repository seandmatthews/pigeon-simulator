class_name AmesLandcover
extends RefCounted
## (T-312) Woods, prairie and farm fields where OSM maps them, built once at
## boot off the pack's `landcover` layer (`AmesDataPack.landcover()`).
##
## What it draws:
## - the GROUND: one vertex-coloured ArrayMesh per 256 m tile on the shared
##   ground material — the fields' patchwork, the prairie, the wetlands, the
##   woodland floor and Brookside's tan infields; every quad is the
##   distiller's (it cut the mapped polygons per tile, with their holes, clear
##   of the water, the lots and the pitches);
## - the WOODS, near: each mapped area as crown CLUMPS — three to five faceted
##   crowns with their trunks in one low-poly mesh, four variants (three wood,
##   one scrub), one MultiMesh per tile and variant on the foliage material.
##   A tile's wood clumps share a pair of the three wood variants (the tile's
##   own hash picks the pair), so a wood never draws more than three clump
##   MultiMeshes a tile; each clump's variant, scale, turn and tint come off
##   its own hash, and the pack gives its centre and its edge factor (clumps
##   shrink toward a wood's edge and scatter past it, so no wood ends on a
##   ruler line);
## - the WOODS, far: past the tree canopy's own fade band one MultiMesh of
##   low-poly canopy domes a tile takes over, to the fog's horizon — from a
##   few hundred metres up a wood is still a bumpy canopy, not a flat patch;
## - the canopy's COLLISION: per clump one crown cylinder — its top is the
##   landable canopy, its bottom the visual crown bottom, so the space under
##   the trees stays open; the trunks are visual — on the flora layer, the
##   T-217 law: the bird alone finds it solid, every citizen passes. The
##   cheapest shape that satisfies the ticket: each crown is one shape owner
##   (a CollisionShape3D node costs 3.5 µs to enter the tree on the gate box,
##   a shape owner 0.75 µs), drawn from a few hundred shared cylinders — every
##   shape the engine meets for the first time costs a convex hull, so a
##   clump's cylinder is quantized to 25 cm.
##
## What it does NOT do: touch a chunk, the bake or the traffic. The ground
## sits at GROUND_Y, above the park lawns it covers and below every creek,
## trail, shore and road the bake stacks higher, so nothing z-fights.
## Colours are ordinary sRGB hex values, handed to the shared materials as
## authored — the materials convert them. A pure function of the layer: no RNG,
## no time.
##
## It stands OUTSIDE the bake's render metric (`render_metrics()` counts the
## chunk families and the highway's grove); this family is counted in its own
## report keys, like the landmarks' and the highway's surface meshes.
##
## The hot loops are written flat on purpose: on the gate box a GDScript call
## or a Dictionary lookup costs about half a microsecond, and a wood has
## thousands of clumps. A tile's clumps become ONE float buffer (a transform
## and a colour each); every MultiMesh of the tile is a slice of it.

## Tile edge of the ground meshes and the clump MultiMeshes (AmesBaker.CHUNK_SIZE).
const TILE_M := 256.0
## The ground's nominal height: above the park lawn flats (0.04) it covers,
## under the quarry shore (top 0.05), the river bank (0.055), the creek tops
## (0.06), the trail tops (0.07) and every road. (T-342) Each landcover kind
## takes its own 1 mm step in `KIND_Y` within [0.043, 0.049] so overlapping
## polygons (including infield_grass inside infield) never sit coplanar.
const GROUND_Y := 0.045
## The kinds as the pack indexes them (the distiller's LANDCOVER_KINDS).
const KINDS: Array[String] = ["farmland", "prairie", "scrub", "wood", "wetland", "infield",
	"infield_grass"]
const KIND_Y: Array[float] = [0.043, 0.044, 0.045, 0.046, 0.047, 0.048, 0.049]
## Swatches per kind: the palettes' sizes, which the distiller's rolls must
## agree with (the T-312 sim scenario reads one against the other).
const SWATCHES: Dictionary = {"farmland": 9, "prairie": 3, "scrub": 2, "wood": 3, "wetland": 2,
	"infield": 1, "infield_grass": 1}
## The palettes as authored (sRGB).
const PALETTE: Dictionary = {
	## Iowa mid-season: four greens, three straw tans, two furrow browns.
	"farmland": ["#9AA34A", "#7FA045", "#6E9A48", "#A9B058", "#D2C48A", "#C4B478", "#B3A868",
		"#8A7358", "#A68E68"],
	## The olive-tan prairie: three neighbours, so a park reads as one field
	## with lighter and darker patches rather than a checkerboard.
	"prairie": ["#9AA05E", "#A1A562", "#939A57"],
	## A rougher, browner green under the scrub.
	"scrub": ["#7C9450", "#86994E"],
	## The woodland floor: a deeper green than any lawn.
	"wood": ["#3F6B2A", "#446F2E", "#3A6528"],
	## Wet ground: a duller green than the lawns, darker than the prairie.
	"wetland": ["#667F45", "#6E864A"],
	## Brookside's diamonds: the dirt circle, the grass diamond inside it.
	"infield": ["#D2BE8A"],
	"infield_grass": ["#7FAB55"],
}
## The clump kinds the pack carries.
const CLUMP_WOOD := 0
const CLUMP_SCRUB := 1
## The scale band a clump's own hash rolls (edge factor aside): one number
## for x and z, one for y.
const CLUMP_SCALE_LO := 0.88
const CLUMP_SCALE_SPAN := 0.30
const CLUMP_HEIGHT_LO := 0.90
const CLUMP_HEIGHT_SPAN := 0.25
## The grove tint band the park oaks wear (AmesBaker.TREE_GROVE_LO / HI): a
## wood reads a shade darker than an open-grown tree.
const CLUMP_TINT_LO := 0.8
const CLUMP_TINT_SPAN := 0.12
const CLUMP_HUE := 0.06
## Scrub stands lower and thinner than wood.
const SCRUB_SCALE := 0.8
## The farthest any trunk stands from a clump's centre at full spread: the
## distiller keeps every centre 10 m from pavement, walls, shores and lots
## (its CLUMP_CLEAR_M), so no trunk reaches one. The T-312 gate reads this.
const CLUMP_TRUNK_ZONE_M := 7.8
## A tile's wood clumps share one pair of the three wood variants.
const WOOD_PAIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 0)]
## Collision cylinders snap to this (m): a few hundred shared shapes.
const SHAPE_STEP_M := 0.25
## Crown tessellation (the tree canopy's own): radial segments × rings over
## the ellipsoid, a five-sided trunk.
const CROWN_SEGMENTS := 7
const CROWN_RINGS := 3
const TRUNK_SIDES := 5
const TREE_TRUNK_COLOR := Color(0.43, 0.38, 0.314) ## AmesBaker.TREE_TRUNK_COLOR.
## The near clumps wear the tree canopy's own fade band; the domes fade in
## under it and out toward the fog (AmesWorld.TREE_RANGE_END / _FADE).
const RANGE_END := 950.0
const RANGE_FADE := 150.0
const MOBILE_RANGE_END := 450.0
const MOBILE_RANGE_FADE := 60.0
const FAR_RANGE_END := 2400.0
const FAR_RANGE_FADE := 250.0
## The far canopy dome (m): a mound as wide as a clump and as tall as its
## crowns, seven-sided, with the base at the plate.
const DOME_RADIUS := 13.0
const DOME_HEIGHT := 14.5
const DOME_COLOR := "#4F7F3C"
const CLUMP_HEIGHT := 20.0 ## The tile boxes' height (the tallest clump is 18 m).
## One MultiMesh instance: twelve floats of transform, four of colour.
const INSTANCE_FLOATS := 16

## One clump variant. `crowns` are [offset_x, offset_z, radius, centre_y,
## half_height]; `crown` its colour; `cyl` the crown cylinder a bird lands on
## (radius, bottom, top — the top just under the tallest crown's, the bottom
## at the lowest crown's).
const VARIANTS: Array[Dictionary] = [
	{ ## An oak cluster: broad, mid-height.
		"crown": "#557F3E",
		"crowns": [[0.0, 0.0, 5.6, 11.0, 3.6], [7.2, 2.4, 4.6, 9.6, 3.0],
			[-6.2, 4.4, 4.8, 10.2, 3.1], [-2.2, -6.8, 4.4, 9.0, 2.9], [4.8, -5.4, 4.0, 10.4, 2.8]],
		"cyl": [8.6, 6.0, 14.0],
	},
	{ ## A hackberry cluster: taller, narrower, a cooler green.
		"crown": "#47733A",
		"crowns": [[0.0, 0.0, 5.0, 12.6, 3.6], [6.6, -3.0, 4.4, 11.0, 3.0],
			[-6.2, -2.6, 4.4, 11.6, 3.1], [1.8, 6.8, 4.6, 10.6, 2.9]],
		"cyl": [8.2, 7.5, 15.5],
	},
	{ ## A maple cluster: low and wide, a yellow-green.
		"crown": "#638C45",
		"crowns": [[0.0, 0.0, 5.8, 9.6, 3.2], [7.4, 1.6, 4.8, 8.6, 2.8],
			[-6.6, 3.6, 4.6, 9.0, 2.8], [-3.2, -6.8, 4.6, 8.4, 2.8], [5.0, -5.6, 4.4, 9.2, 2.9]],
		"cyl": [9.0, 5.4, 12.3],
	},
	{ ## A scrub thicket: three low crowns, solid from near the ground.
		"crown": "#66854A",
		"crowns": [[0.0, 0.0, 3.8, 3.4, 2.0], [3.4, 1.8, 3.0, 2.8, 1.7], [-3.0, -1.6, 3.0, 3.0, 1.8]],
		"cyl": [4.8, 0.6, 5.0],
	},
]

## Number of 256 m pack ground tiles merged along each axis per ground mesh (T-322).
const GROUND_BUCKET_TILES := 4
## Number of 256 m tiles merged along each axis per clump/dome MultiMesh bucket (T-332).
const CLUMP_BUCKET_TILES := 3
## A phone draws the woods half as far, so its buckets must be smaller too: from
## any corner of one, the middle has to be nearer than MOBILE_RANGE_END.
const MOBILE_CLUMP_BUCKET_TILES := 2

var ground_tiles := 0
var ground_quads := 0
var clump_count := 0
var clump_mm := 0
var dome_count := 0
var shape_count := 0
var flora_bodies := 0

var _points := PackedFloat32Array()
var _rolls := PackedInt32Array() ## Each clump's own hash, rolled once.
var _variant := PackedInt32Array()
var _wide := PackedFloat32Array()
var _tall := PackedFloat32Array()
var _crown_key := PackedInt32Array() ## Its shared cylinder: variant, radius and height in quarter metres.
var _crown_mid := PackedFloat32Array() ## The cylinder's centre height.
var _meshes: Array[ArrayMesh] = []
var _dome: ArrayMesh = null
var _tile_clumps: Dictionary = {} ## Cached `_by_tile()` table (T-322).
var _bucket_aabb := AABB() ## One clump bucket, about its centre.

## Shared across builds: the quad index pattern (grown to the largest tile
## ever built and sliced to size), the palettes as colours, the cylinders and
## the variant meshes (a restart rebuilds the world, not the meshes).
static var _quad_index := PackedInt32Array()
static var _swatches: Dictionary = {}
static var _cyl_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}


## Builds the whole layer under `root`: the ground tiles, then the clumps, the
## far canopy and the flora bodies. A pack without the layer builds nothing.
## The stages run in the order that keeps each one's work to one pass over
## the clumps: the rolls first, then the meshes, the MultiMeshes, the colliders.
func build(layer: Dictionary, root: Node3D) -> void:
	_points = AmesDataPack.landcover_clumps()
	_build_ground(layer.get("ground", {}) as Dictionary, root)
	if _points.size() < 4:
		return
	_prepare()
	_variant_meshes()
	_build_clumps(root)
	_build_all_colliders(root)


## The palette colour of one ground part (the kind's swatch; a swatch the
## palette does not hold reads the first, a kind it does not hold magenta —
## the gate names both).
static func ground_color(kind: int, swatch: int) -> Color:
	var list: Array = _swatch_colors().get(KINDS[kind] if kind >= 0 and kind < KINDS.size() else "")
	if list.is_empty():
		return Color.MAGENTA
	return list[swatch] if swatch >= 0 and swatch < list.size() else list[0]


static func _swatch_colors() -> Dictionary:
	if _swatches.is_empty():
		for kind: String in PALETTE:
			var list: Array[Color] = []
			for hex: String in PALETTE[kind]:
				list.append(Color(hex))
			_swatches[kind] = list
	return _swatches


## --- the ground -------------------------------------------------------------


## One ArrayMesh per GROUND_BUCKET_TILES x GROUND_BUCKET_TILES super-tile
## (T-322), at the bucket's centre, on the shared ground material; flat ground
## casts no shadow and carries no visibility range (horizon look unchanged).
## Each part is the distiller's quad list as one int32 blob (x, z per corner
## in decimetres from the tile's corner, set at GROUND_Y), its four corners
## per quad shared through the index array.
func _build_ground(ground: Dictionary, root: Node3D) -> void:
	var tiles: Array = ground.get("tiles", [])
	if tiles.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "Ground"
	root.add_child(holder)
	var swatches := _swatch_colors()
	var buckets: Dictionary = {} ## Vector2i bucket -> Array[Dictionary] of tile records
	for record: Dictionary in tiles:
		var tile: Array = record.get("tile", [0, 0])
		var bkey := Vector2i(floori(float(int(tile[0])) / float(GROUND_BUCKET_TILES)),
				floori(float(int(tile[1])) / float(GROUND_BUCKET_TILES)))
		if not buckets.has(bkey):
			buckets[bkey] = []
		(buckets[bkey] as Array).append(record)
	var bkeys: Array = buckets.keys()
	bkeys.sort_custom(func(u: Vector2i, v: Vector2i) -> bool:
		return u.x < v.x or (u.x == v.x and u.y < v.y))
	var bucket_m := TILE_M * float(GROUND_BUCKET_TILES)
	for bkey: Vector2i in bkeys:
		var centre := Vector3((float(bkey.x) + 0.5) * bucket_m, 0.0,
				(float(bkey.y) + 0.5) * bucket_m)
		var verts := PackedVector3Array()
		var cols := PackedColorArray()
		var quads := 0
		for record: Dictionary in buckets[bkey] as Array:
			var tile: Array = record.get("tile", [0, 0])
			var ox := float(int(tile[0])) * TILE_M - centre.x
			var oz := float(int(tile[1])) * TILE_M - centre.z
			for part: Dictionary in record.get("parts", []):
				var u := AmesDataPack.i32_blob(str(part.get("v", "")))
				if u.size() < 8 or u.size() % 8 != 0:
					continue
				var k := int(part.get("k", -1))
				var py := KIND_Y[k] if k >= 0 and k < KIND_Y.size() else GROUND_Y
				var n := u.size() / 2
				var piece := PackedVector3Array()
				piece.resize(n)
				for j: int in n:
					piece[j] = Vector3(ox + u[2 * j] * 0.1, py, oz + u[2 * j + 1] * 0.1)
				verts.append_array(piece)
				var list: Array = swatches.get(KINDS[k] if k >= 0 and k < KINDS.size() else "", [])
				var c := int(part.get("c", 0))
				var part_cols := PackedColorArray()
				part_cols.resize(n)
				part_cols.fill(list[c] if not list.is_empty() and c < list.size() else Color.MAGENTA)
				cols.append_array(part_cols)
				quads += n / 4
		if verts.is_empty():
			continue
		var norms := PackedVector3Array()
		norms.resize(verts.size())
		norms.fill(Vector3.UP)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = _quad_indices(quads)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, AmesMaterials.ground())
		var node := MeshInstance3D.new()
		node.name = "Tile_%d_%d" % [bkey.x, bkey.y]
		node.mesh = mesh
		node.position = centre
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		## (T-333) Cull super-tiles past the T-330 haze; pad by 0.75 * bucket_m
		## (> half-diagonal 0.707) so the near corner stays visible until fully
		## behind the haze wall.
		var flat_end := AmesWorld.MOBILE_FLAT_RANGE_END if Game.is_mobile() else AmesWorld.FLAT_RANGE_END
		node.visibility_range_end = flat_end + bucket_m * 0.75
		holder.add_child(node)
		ground_tiles += 1
		ground_quads += quads


## Four shared corners, two clockwise triangles each.
static func _quad_indices(quads: int) -> PackedInt32Array:
	var need := quads * 6
	while _quad_index.size() < need:
		var v := _quad_index.size() / 6 * 4
		_quad_index.append_array(PackedInt32Array([v, v + 1, v + 2, v, v + 2, v + 3]))
	return _quad_index.slice(0, need)


## --- the clumps -------------------------------------------------------------


## Every clump's hash, variant, scale and crown cylinder, rolled once (the
## MultiMeshes, the colliders and the gates all read them). A tile's wood
## clumps take one pair of the three wood variants, the tile's own hash
## picking the pair and the clump's hash its half; scrub always takes the
## thicket.
func _prepare() -> void:
	if not _rolls.is_empty() or _points.is_empty():
		return
	var n := _points.size() / 4
	_rolls.resize(n)
	_variant.resize(n)
	_wide.resize(n)
	_tall.resize(n)
	_crown_key.resize(n)
	_crown_mid.resize(n)
	var at := Vector2i(1 << 20, 1 << 20)
	var pair := WOOD_PAIRS[0]
	for i: int in n:
		var tile := Vector2i(floori(_points[4 * i] / TILE_M), floori(_points[4 * i + 1] / TILE_M))
		if tile != at:
			at = tile
			pair = WOOD_PAIRS[hash("clump-tile/%d_%d" % [tile.x, tile.y]) % WOOD_PAIRS.size()]
		var roll := hash("clump/%d" % i)
		_rolls[i] = roll
		var scrub := int(_points[4 * i + 3]) == CLUMP_SCRUB
		var v := VARIANTS.size() - 1 if scrub else pair[(roll >> 1) & 1]
		_variant[i] = v
		var k := _points[4 * i + 2] * (SCRUB_SCALE if scrub else 1.0)
		_wide[i] = (CLUMP_SCALE_LO + CLUMP_SCALE_SPAN * float((roll >> 2) & 255) / 255.0) * k
		_tall[i] = (CLUMP_HEIGHT_LO + CLUMP_HEIGHT_SPAN * float((roll >> 10) & 255) / 255.0) * k
		var cyl: Array = VARIANTS[v]["cyl"]
		_crown_key[i] = crown_key(float(cyl[0]) * _wide[i], (float(cyl[2]) - float(cyl[1])) * _tall[i], v)
		_crown_mid[i] = float(cyl[1]) * _tall[i] + (_crown_key[i] % 1000) * SHAPE_STEP_M * 0.5


## The key of a shared crown cylinder: the variant, then its radius and its
## height in quarter metres (SHAPE_STEP_M), each a whole step at least.
static func crown_key(radius: float, height: float, variant: int) -> int:
	return variant * 1000000 + maxi(1, roundi(radius / SHAPE_STEP_M)) * 1000 \
			+ maxi(1, roundi(height / SHAPE_STEP_M))


## A shared CylinderShape3D: the engine builds a convex hull the first time it
## meets a shape, so the woods share a few hundred instead of one each.
static func _crown_shape(key: int) -> CylinderShape3D:
	var cached: CylinderShape3D = _cyl_cache.get(key)
	if cached != null:
		return cached
	var cyl := CylinderShape3D.new()
	cyl.radius = ((key % 1000000) / 1000) * SHAPE_STEP_M
	cyl.height = (key % 1000) * SHAPE_STEP_M
	_cyl_cache[key] = cyl
	return cyl


## The variant meshes and the dome, built once per tier (desktop or mobile).
func _variant_meshes() -> void:
	var tier := "m" if Game.is_mobile() else "d"
	var cached: Array = _mesh_cache.get(tier, [])
	if cached.is_empty():
		for v: int in VARIANTS.size():
			cached.append(_variant_mesh(v))
		cached.append(_dome_mesh())
		_mesh_cache[tier] = cached
	_meshes.assign(cached.slice(0, VARIANTS.size()))
	_dome = cached[VARIANTS.size()]


## The clumps by tile, in ONE float buffer per tile — the clumps ordered by
## variant, so each variant's MultiMesh is a slice of it, and the far canopy
## takes the whole: a transform (turned about up by the hash's top bits,
## spread by `_wide`, raised by `_tall`) and a tint (the grove band's
## luminance with a red and a blue jitter) per clump. The near clumps wear the
## tree canopy's fade band; the domes fade in where the crowns fade out and
## out toward the fog.
func _build_clumps(root: Node3D) -> void:
	## (T-332) Merge 256 m tiles into square buckets of bucket_tiles a side so woodland MultiMesh draw calls drop by ~70% while
	## keeping per-clump variants, hashes and colliders byte-identical.
	var by_tile := _by_tile()
	var mobile := Game.is_mobile()
	var bucket_tiles := MOBILE_CLUMP_BUCKET_TILES if mobile else CLUMP_BUCKET_TILES
	var by_bucket: Dictionary = {} ## Vector2i bucket -> Array[int] clump indices
	for tile: Vector2i in by_tile:
		var bkey := Vector2i(floori(float(tile.x) / float(bucket_tiles)),
				floori(float(tile.y) / float(bucket_tiles)))
		if not by_bucket.has(bkey):
			by_bucket[bkey] = []
		(by_bucket[bkey] as Array).append_array(by_tile[tile] as Array)
	var keys: Array = by_bucket.keys()
	keys.sort_custom(func(u: Vector2i, v: Vector2i) -> bool:
		return u.x < v.x or (u.x == v.x and u.y < v.y))
	var bucket_m := TILE_M * float(bucket_tiles)
	_bucket_aabb = AABB(Vector3(-0.5 * bucket_m, 0.0, -0.5 * bucket_m), Vector3(bucket_m, CLUMP_HEIGHT, bucket_m))
	for bkey: Vector2i in keys:
		var indices: Array = by_bucket[bkey]
		var order: Array[int] = []
		for v: int in VARIANTS.size():
			for i: int in indices:
				if _variant[i] == v:
					order.append(i)
		var n := order.size()
		var buf := PackedFloat32Array()
		buf.resize(INSTANCE_FLOATS * n)
		var cx := (float(bkey.x) + 0.5) * bucket_m
		var cz := (float(bkey.y) + 0.5) * bucket_m
		for k: int in n:
			var i := order[k]
			var roll := int(_rolls[i])
			var yaw := TAU * float((roll >> 26) & 63) / 64.0
			var sn := sin(yaw)
			var cs := cos(yaw)
			var w := _wide[i]
			var lum := CLUMP_TINT_LO + CLUMP_TINT_SPAN * float((roll >> 18) & 15) / 15.0
			var o := INSTANCE_FLOATS * k
			buf[o] = cs * w
			buf[o + 2] = sn * w
			buf[o + 3] = _points[4 * i] - cx
			buf[o + 5] = _tall[i]
			buf[o + 8] = -sn * w
			buf[o + 10] = cs * w
			buf[o + 11] = _points[4 * i + 1] - cz
			buf[o + 12] = lum * (1.0 + CLUMP_HUE * (float((roll >> 22) & 3) - 1.5))
			buf[o + 13] = lum
			buf[o + 14] = lum * (1.0 + CLUMP_HUE * (float((roll >> 24) & 3) - 1.5))
			buf[o + 15] = 1.0
		var centre := Vector3(cx, 0.0, cz)
		var first := 0
		while first < n:
			var v := int(_variant[order[first]])
			var last := first
			while last < n and _variant[order[last]] == v:
				last += 1
			_mm_node(root, "Tile_%d_%d_Clumps%d" % [bkey.x, bkey.y, v], _meshes[v], centre,
					buf.slice(INSTANCE_FLOATS * first, INSTANCE_FLOATS * last), mobile, false)
			clump_mm += 1
			first = last
		## (T-322) On mobile the near clumps already cover the entire band up to
		## MOBILE_RANGE_END, so far canopy domes are completely redundant.
		if not mobile:
			_mm_node(root, "Tile_%d_%d_Canopy" % [bkey.x, bkey.y], _dome, centre, buf, mobile, true)
			dome_count += n
		clump_count += n


## One MultiMesh node over a slice of a tile's buffer, at the tile's centre,
## cullable by the tile box. `far` picks the dome's band.
func _mm_node(root: Node3D, node_name: String, mesh: Mesh, centre: Vector3,
		buf: PackedFloat32Array, mobile: bool, far: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = buf.size() / INSTANCE_FLOATS ## First: a buffer set on an empty MultiMesh is dropped silently.
	mm.buffer = buf
	mm.custom_aabb = _bucket_aabb
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = mm
	node.position = centre
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if far:
		node.visibility_range_begin = MOBILE_RANGE_END - MOBILE_RANGE_FADE if mobile else RANGE_END - RANGE_FADE
		node.visibility_range_end = MOBILE_RANGE_END if mobile else FAR_RANGE_END
		node.visibility_range_end_margin = MOBILE_RANGE_FADE if mobile else FAR_RANGE_FADE
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		node.visibility_range_end = MOBILE_RANGE_END if mobile else RANGE_END
		node.visibility_range_end_margin = MOBILE_RANGE_FADE if mobile else RANGE_FADE
		if mobile:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


## The flora body of every tile: one crown cylinder per clump on its own shape
## owner, over a shared quantized cylinder. A clump's trunks are visual — only
## its canopy is solid. The bodies hang under `Bodies`, in pack metres: nothing
## of the canopy's collision is a chunk.
func _build_all_colliders(root: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "Bodies"
	root.add_child(holder)
	var basis := Basis.IDENTITY
	var by_tile := _by_tile()
	for tile: Vector2i in by_tile:
		var body := StaticBody3D.new()
		body.name = "Tile_%d_%d" % [tile.x, tile.y]
		body.collision_layer = AmesWorld.FLORA_LAYER
		body.collision_mask = 0
		holder.add_child(body)
		flora_bodies += 1
		for i: int in by_tile[tile]:
			var owner_id := body.create_shape_owner(body)
			body.shape_owner_set_transform(owner_id, Transform3D(basis, Vector3(_points[4 * i],
					_crown_mid[i], _points[4 * i + 1])))
			body.shape_owner_add_shape(owner_id, _crown_shape(int(_crown_key[i])))
			shape_count += 1


func _by_tile() -> Dictionary:
	if not _tile_clumps.is_empty():
		return _tile_clumps
	for i: int in _points.size() / 4:
		var tile := Vector2i(floori(_points[4 * i] / TILE_M), floori(_points[4 * i + 1] / TILE_M))
		if not _tile_clumps.has(tile):
			_tile_clumps[tile] = []
		(_tile_clumps[tile] as Array).append(i)
	return _tile_clumps


## The clump's centre in pack metres.
func clump_xz(i: int) -> Vector2:
	return Vector2(_points[4 * i], _points[4 * i + 1])


## The clump's variant (the scrub kind always takes the thicket).
func variant_of(i: int) -> int:
	_prepare()
	return int(_variant[i])


## The clump's scale as the MultiMesh draws it: x and z alike, then y.
func clump_scale(i: int) -> Vector2:
	_prepare()
	return Vector2(_wide[i], _tall[i])


## The crown cylinder of clump `i` as the bird meets it, in pack metres: its
## axis, its radius, its bottom and its top (the landable canopy) — the very
## numbers `_build_all_colliders` files, so a gate reads the canopy by what it
## stands on. The bottom is the variant's lowest crown bottom under the
## clump's height band; the top sits just under its tallest crown.
func crown_cylinder(i: int) -> Dictionary:
	_prepare()
	var height := float(_crown_key[i] % 1000) * SHAPE_STEP_M
	return {"axis": Vector3(_points[4 * i], 0.0, _points[4 * i + 1]),
		"radius": ((_crown_key[i] % 1000000) / 1000) * SHAPE_STEP_M,
		"bottom": _crown_mid[i] - height * 0.5, "top": _crown_mid[i] + height * 0.5}


## The clump's instance transform in pack metres, less `centre` — what the
## tile buffer holds for it.
func transform_of(i: int, centre: Vector3) -> Transform3D:
	_prepare()
	var rot := Basis(Vector3.UP, TAU * float((int(_rolls[i]) >> 26) & 63) / 64.0)
	return Transform3D(Basis(rot.x * _wide[i], rot.y * _tall[i], rot.z * _wide[i]),
			Vector3(_points[4 * i], 0.0, _points[4 * i + 1]) - centre)


## One variant's mesh: every crown an ellipsoid on a CROWN_SEGMENTS ×
## CROWN_RINGS grid with the tree canopy's lobe jitter, a trunk prism under
## each. Vertex colours are the crown colour with the sway weight in alpha
## (AmesWorld._make_tree_mesh's law), the bark rigid.
func _variant_mesh(v: int) -> ArrayMesh:
	var spec: Dictionary = VARIANTS[v]
	var mobile := Game.is_mobile()
	var segs: int = 6 if mobile else CROWN_SEGMENTS
	var rings: int = 2 if mobile else CROWN_RINGS
	var crown: Color = Color(str(spec["crown"]))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for c: Array in spec["crowns"]:
		var ox := float(c[0])
		var oz := float(c[1])
		var cy := float(c[3])
		var rxz := float(c[2])
		var ry := float(c[4])
		var row_base: Array[int] = []
		for r: int in rings + 1:
			row_base.append(verts.size())
			if r == 0 or r == rings:
				var pole_n := Vector3(0.0, -1.0 if r == rings else 1.0, 0.0)
				verts.append(Vector3(ox, cy + pole_n.y * ry, oz))
				norms.append(pole_n)
				cols.append(Color(crown.r, crown.g, crown.b, 1.0 if r == 0 else 0.0))
			else:
				var phi := PI * float(r) / float(rings)
				for s: int in segs:
					var u := TAU * float(s) / float(segs)
					var n := Vector3(cos(u) * sin(phi), cos(phi), sin(u) * sin(phi))
					var lobe := 1.0 + (float((r * 7 + s * 13) % 97) / 97.0 - 0.5) * AmesBaker.TREE_CROWN_LOBES
					verts.append(Vector3(ox + n.x * rxz * lobe, cy + n.y * ry * lobe, oz + n.z * rxz * lobe))
					norms.append(n)
					cols.append(Color(crown.r, crown.g, crown.b, clampf(0.5 + n.y * 0.5, 0.0, 1.0)))
		for r: int in rings:
			for s: int in segs:
				var s1 := (s + 1) % segs
				var a := row_base[r] + (0 if r == 0 else s)
				var b := row_base[r] + (0 if r == 0 else s1)
				var cc := row_base[r + 1] + (0 if r + 1 == rings else s)
				var d := row_base[r + 1] + (0 if r + 1 == rings else s1)
				if r > 0:
					idx.append_array([a, d, b])
				if r < rings - 1:
					idx.append_array([a, cc, d])
		## The trunk: from the plate up into the crown.
		var th := cy - ry + 0.5
		var tr := 0.42 if v < VARIANTS.size() - 1 else 0.2
		for s: int in TRUNK_SIDES:
			var u0 := TAU * float(s) / float(TRUNK_SIDES)
			var u1 := TAU * float(s + 1) / float(TRUNK_SIDES)
			var n := Vector3(cos((u0 + u1) * 0.5), 0.0, sin((u0 + u1) * 0.5))
			var base := verts.size()
			verts.append_array([Vector3(ox + cos(u0) * tr, 0.0, oz + sin(u0) * tr),
					Vector3(ox + cos(u1) * tr, 0.0, oz + sin(u1) * tr),
					Vector3(ox + cos(u1) * tr, th, oz + sin(u1) * tr),
					Vector3(ox + cos(u0) * tr, th, oz + sin(u0) * tr)])
			for _k: int in 4:
				norms.append(n)
				cols.append(Color(TREE_TRUNK_COLOR.r, TREE_TRUNK_COLOR.g, TREE_TRUNK_COLOR.b, 0.0))
			idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, AmesMaterials.foliage(not mobile))
	return mesh


## The far canopy's dome: a seven-sided mound DOME_RADIUS wide and
## DOME_HEIGHT tall on the plate, its colour in the vertices with a sway
## weight that rises to the top, on the foliage material.
static func _dome_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var color := Color(DOME_COLOR)
	var segs := 7
	## Latitude rows: the crown, the shoulder, the foot on the plate.
	var rows: Array[float] = [0.0, 0.42, 0.82, 1.0]
	var row_base: Array[int] = []
	for r: int in rows.size():
		row_base.append(verts.size())
		if r == 0:
			verts.append(Vector3(0.0, DOME_HEIGHT, 0.0))
			norms.append(Vector3.UP)
			cols.append(Color(color.r, color.g, color.b, 1.0))
			continue
		var phi := rows[r] * PI * 0.5
		var lobe := 1.0 + (0.08 if r % 2 == 1 else -0.06)
		for s: int in segs:
			var u := TAU * float(s) / float(segs)
			var n := Vector3(cos(u) * sin(phi), cos(phi) * 0.6 + 0.4, sin(u) * sin(phi)).normalized()
			verts.append(Vector3(cos(u) * DOME_RADIUS * lobe * sin(phi), DOME_HEIGHT * (1.0 - rows[r] * rows[r]),
					sin(u) * DOME_RADIUS * lobe * sin(phi)))
			norms.append(n)
			cols.append(Color(color.r, color.g, color.b, clampf(1.0 - rows[r], 0.0, 1.0)))
	for s: int in segs:
		idx.append_array([row_base[0], row_base[1] + (s + 1) % segs, row_base[1] + s])
	for r: int in range(1, rows.size() - 1):
		for s: int in segs:
			var s1 := (s + 1) % segs
			var a := row_base[r] + s
			var b := row_base[r] + s1
			var cc := row_base[r + 1] + s
			var d := row_base[r + 1] + s1
			idx.append_array([a, cc, d, a, d, b])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, AmesMaterials.foliage(not Game.is_mobile()))
	return mesh
