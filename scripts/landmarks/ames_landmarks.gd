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
	preload("res://scripts/landmarks/main_street_west.gd"),
	preload("res://scripts/landmarks/main_street_east.gd"),
	preload("res://scripts/landmarks/sheldon_munn.gd"),
	preload("res://scripts/landmarks/city_hall.gd"),
	preload("res://scripts/landmarks/old_municipal.gd"),
	preload("res://scripts/landmarks/methodist_church.gd"),
	preload("res://scripts/landmarks/depot.gd"),
	preload("res://scripts/landmarks/bandshell.gd"),
	preload("res://scripts/landmarks/power_plant.gd"),
]

static var _replaced: Dictionary = {}


## True when a kit-built landmark stands in for this building id.
static func replaces(id: String) -> bool:
	if _replaced.is_empty():
		for landmark: Script in ALL:
			for replaced: String in landmark.get_script_constant_map()["REPLACES"]:
				_replaced[replaced] = true
	return _replaced.has(id)


## The landmarks whose `AT` falls inside the given world rectangle.
static func within(tile: Rect2) -> Array[Script]:
	var out: Array[Script] = []
	for landmark: Script in ALL:
		if tile.has_point(landmark.get_script_constant_map()["AT"]):
			out.append(landmark)
	return out
