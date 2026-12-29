class_name AmesLandmarks
extends RefCounted
## The list of kit-built landmarks, one script each in this folder. To add one:
## write `scripts/landmarks/<name>.gd` in the shape of `hansen_ag.gd` and add it
## to `ALL`. The world mounts it with the map tile its `AT` falls in, and hides
## the plain blocks, roofs and trim of every building id it `REPLACES`.
##
## A landmark script declares:
## - `NAME`: PascalCase, unique; its node is `Hero<NAME>`.
## - `AT`: Vector2, world x and z; the place that decides which tile carries it.
## - `REPLACES`: Array[String], the pack building or placeholder ids it stands in for.
## - `HEIGHT`: metres from the ground to its highest point, as sourced or
##   estimated. The gate holds the build to it.
## - `SPANS_ROAD` (optional): true when a part of it crosses over a street.
## - `static func build(kit: LandmarkKit) -> void`

const ALL: Array[Script] = [
	preload("res://scripts/landmarks/hansen_ag.gd"),
	preload("res://scripts/landmarks/campanile.gd"),
	preload("res://scripts/landmarks/beardshear.gd"),
	preload("res://scripts/landmarks/curtiss.gd"),
	preload("res://scripts/landmarks/mackay.gd"),
	preload("res://scripts/landmarks/catt.gd"),
	preload("res://scripts/landmarks/marston.gd"),
	preload("res://scripts/landmarks/morrill.gd"),
	preload("res://scripts/landmarks/farm_house.gd"),
	preload("res://scripts/landmarks/four_seasons.gd"),
	preload("res://scripts/landmarks/lawn_flagpole.gd"),
	preload("res://scripts/landmarks/memorial_union.gd"),
	preload("res://scripts/landmarks/parks_library.gd"),
	preload("res://scripts/landmarks/jack_trice.gd"),
	preload("res://scripts/landmarks/bergstrom_stark.gd"),
	preload("res://scripts/landmarks/hilton.gd"),
	preload("res://scripts/landmarks/stephens.gd"),
	preload("res://scripts/landmarks/scheman.gd"),
	preload("res://scripts/landmarks/fisher.gd"),
	preload("res://scripts/landmarks/campustown_corner.gd"),
	preload("res://scripts/landmarks/campustown_towers.gd"),
	preload("res://scripts/landmarks/campustown_lofts.gd"),
	preload("res://scripts/landmarks/welch_west_100.gd"),
	preload("res://scripts/landmarks/welch_east_100.gd"),
	preload("res://scripts/landmarks/welch_200.gd"),
	preload("res://scripts/landmarks/campustown_sides.gd"),
	preload("res://scripts/landmarks/main_street_west.gd"),
	preload("res://scripts/landmarks/main_street_east.gd"),
	preload("res://scripts/landmarks/sheldon_munn.gd"),
	preload("res://scripts/landmarks/city_hall.gd"),
	preload("res://scripts/landmarks/old_municipal.gd"),
	preload("res://scripts/landmarks/methodist_church.gd"),
	preload("res://scripts/landmarks/depot.gd"),
	preload("res://scripts/landmarks/bandshell.gd"),
	preload("res://scripts/landmarks/power_plant.gd"),
	preload("res://scripts/landmarks/reiman_gardens.gd"),
	preload("res://scripts/landmarks/vet_med.gd"),
	preload("res://scripts/landmarks/kildee.gd"),
	preload("res://scripts/landmarks/maple_willow_larch.gd"),
	preload("res://scripts/landmarks/wallace_wilson.gd"),
	preload("res://scripts/landmarks/frederiksen_west.gd"),
	preload("res://scripts/landmarks/frederiksen_east.gd"),
	preload("res://scripts/landmarks/martin_eaton.gd"),
	preload("res://scripts/landmarks/buchanan.gd"),
	preload("res://scripts/landmarks/campus_power_plant.gd"),
	preload("res://scripts/landmarks/friley_helser.gd"),
	preload("res://scripts/landmarks/molecular_biology.gd"),
	preload("res://scripts/landmarks/state_gym_beyer.gd"),
	preload("res://scripts/landmarks/college_design.gd"),
	preload("res://scripts/landmarks/agronomy.gd"),
	preload("res://scripts/landmarks/agronomy_greenhouses.gd"),
	preload("res://scripts/landmarks/engineering_row.gd"),
	preload("res://scripts/landmarks/gerdin.gd"),
	preload("res://scripts/landmarks/gilman_hach.gd"),
	preload("res://scripts/landmarks/armory.gd"),
	preload("res://scripts/landmarks/lied.gd"),
	preload("res://scripts/landmarks/gateway_bridge.gd"),
	preload("res://scripts/landmarks/hickory_park.gd"),
	preload("res://scripts/landmarks/mary_greeley.gd"),
	preload("res://scripts/landmarks/ames_high.gd"),
	preload("res://scripts/landmarks/public_library.gd"),
	preload("res://scripts/landmarks/cranford.gd"),
	preload("res://scripts/landmarks/st_johns.gd"),
	preload("res://scripts/landmarks/north_grand_mall.gd"),
	preload("res://scripts/landmarks/university_towers.gd"),
	preload("res://scripts/landmarks/the_foundry.gd"),
	preload("res://scripts/landmarks/ames_tribune.gd"),
	preload("res://scripts/landmarks/delta_upsilon.gd"),
	preload("res://scripts/landmarks/colonials_club.gd"),
	preload("res://scripts/landmarks/phi_gamma_delta.gd"),
	preload("res://scripts/landmarks/kappa_kappa_gamma.gd"),
	preload("res://scripts/landmarks/alpha_gamma_rho.gd"),
	preload("res://scripts/landmarks/sigma_phi_epsilon.gd"),
	preload("res://scripts/landmarks/beta_theta_pi.gd"),
	preload("res://scripts/landmarks/iowa_house.gd"),
	preload("res://scripts/landmarks/duff_stores.gd"),
	preload("res://scripts/landmarks/university_village_north_west.gd"),
	preload("res://scripts/landmarks/university_village_north_east.gd"),
	preload("res://scripts/landmarks/university_village_south_west.gd"),
	preload("res://scripts/landmarks/university_village_south_central.gd"),
	preload("res://scripts/landmarks/university_village_south_east.gd"),
	preload("res://scripts/landmarks/ada_hayden_bridge.gd"),
	preload("res://scripts/landmarks/ada_hayden_pier.gd"),
	preload("res://scripts/landmarks/brookside_bridges.gd"),
]

static var _replaced: Dictionary = {}
static var _tile_buckets: Dictionary = {} ## Vector2i -> Array[{idx, script, at}]
const _BUCKET_SIZE := 256.0


## True when a kit-built landmark stands in for this building id.
static func replaces(id: String) -> bool:
	if _replaced.is_empty():
		for landmark: Script in ALL:
			for replaced: String in landmark.get_script_constant_map()["REPLACES"]:
				_replaced[replaced] = true
	return _replaced.has(id)


## The landmarks whose `AT` falls inside the given world rectangle.
static func within(tile: Rect2) -> Array[Script]:
	if _tile_buckets.is_empty():
		for idx: int in ALL.size():
			var landmark: Script = ALL[idx]
			var at: Vector2 = landmark.get_script_constant_map()["AT"]
			var cell := Vector2i(floori(at.x / _BUCKET_SIZE), floori(at.y / _BUCKET_SIZE))
			if not _tile_buckets.has(cell):
				_tile_buckets[cell] = []
			(_tile_buckets[cell] as Array).append({"idx": idx, "script": landmark, "at": at})
	var cx0 := floori(tile.position.x / _BUCKET_SIZE)
	var cx1 := floori((tile.end.x - 1e-5) / _BUCKET_SIZE)
	var cz0 := floori(tile.position.y / _BUCKET_SIZE)
	var cz1 := floori((tile.end.y - 1e-5) / _BUCKET_SIZE)
	if cx0 == cx1 and cz0 == cz1:
		var out: Array[Script] = []
		var bucket: Variant = _tile_buckets.get(Vector2i(cx0, cz0))
		if bucket != null:
			for item: Dictionary in bucket as Array:
				if tile.has_point(item["at"]):
					out.append(item["script"])
		return out
	var hits: Array[Dictionary] = []
	for cx: int in range(cx0, cx1 + 1):
		for cz: int in range(cz0, cz1 + 1):
			var bucket: Variant = _tile_buckets.get(Vector2i(cx, cz))
			if bucket == null:
				continue
			for item: Dictionary in bucket as Array:
				if tile.has_point(item["at"]):
					hits.append(item)
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["idx"]) < int(b["idx"]))
	var out: Array[Script] = []
	for item: Dictionary in hits:
		out.append(item["script"])
	return out
