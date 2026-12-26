extends RefCounted
## Maple, Willow and Larch halls (1967-71): three eight-floor precast slabs set in
## a U round a low commons, each wall pressed into the deep quilted grid the
## halls are known by: a raised ridge at every bay and every floor, one tall
## dark window to a bay on every face, the ends included. Plans: OSM ways
## 162989420, 162989415, 162989419 and 162990259; the grid from housing.iastate.edu's
## photographs of Maple, Willow and Larch (one window to each cell there, two
## cells to a bay). Eight floors at 3.5 m each; the map's own 37.5 m tag would
## make the floors 4.7 m. The bay pitch, the ridge depth and the tan shades are
## estimates read off the photographs.

const NAME := "MapleWillowLarch"
const AT := Vector2(987.0, -96.0)
const REPLACES: Array[String] = ["way/162989420", "way/162989415", "way/162989419", "way/162990259"]
const HEIGHT := 32.0

const TAN := Color("#C9B08E")
const RIDGE := Color("#DECBA9")
const PENT := Color("#BFA98A")
const GRAVEL := Color("#A9A79F")
const PANE := Color("#3E4A52")
const BAY := 3.6


## One slab, its long side along x when `along_x`, else along z: plain tan walls
## under the quilt, windows and ridges on all four faces, a penthouse on the roof.
static func _slab(kit: LandmarkKit, middle: Vector3, length: float, depth: float,
		floors: int, height: float, along_x: bool) -> void:
	var size := Vector3(length, height, depth) if along_x else Vector3(depth, height, length)
	kit.facade(middle, size, TAN, "none", floors, RIDGE, GRAVEL)
	for face: Array in [[0.0 if along_x else 90.0, length, depth], [90.0 if along_x else 0.0, depth, length]]:
		var facing: float = face[0]
		var run: float = face[1]
		var stand: float = face[2]
		var bays := maxi(1, floori((run - 0.6) / BAY))
		for side: float in [-1.0, 1.0]:
			for i: int in bays: ## One tall dark window to a bay.
				var right := (float(i) / bays - 0.5) * run + run / bays * 0.5
				kit.box(CampusParts.point(middle, facing, right, 0.9, side * (stand * 0.5 + 0.04)),
						Vector3(1.05, height - 1.6, 0.1), PANE, facing, false)
			for i: int in bays + 1: ## The ridges between the bays.
				kit.box(CampusParts.point(middle, facing, (float(i) / bays - 0.5) * run, 0, side * (stand * 0.5 + 0.22)),
						Vector3(0.55, height, 0.5), RIDGE, facing, false)
			for level: int in floors + 1: ## The band at every floor.
				kit.box(CampusParts.point(middle, facing, 0, clampf(level * height / floors - 0.3, 0.0, height),
						side * (stand * 0.5 + 0.25)), Vector3(run, 0.6, 0.55), RIDGE, facing, false)
	kit.box(middle + Vector3.UP * height, size * Vector3(1, 0, 1) + Vector3(0.6, 0.6, 0.6), RIDGE)
	var facing := 0.0 if along_x else 90.0
	kit.box(CampusParts.point(middle, facing, -length * 0.12, height + 0.6, 0), Vector3(length * 0.3, 3.4, depth * 0.55),
			PENT, facing)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_slab(kit, Vector3(946.1, 0, -96.4), 69.0, 17.0, 8, 28.0, false)
	_slab(kit, Vector3(1029.0, 0, -127.5), 68.6, 17.0, 8, 28.0, false)
	_slab(kit, Vector3(1001.6, 0, -54.3), 68.8, 16.3, 8, 28.0, true)
	CampusParts.wings(kit, [[988.0, -107.4, 35.4, 64.7], [990.6, -144.7, 30.3, 9.9], [968.8, -109.9, 3.1, 59.7],
			[985.3, -151.6, 19.7, 3.9], [1014.1, -131.3, 13.6, 4.4], [960.7, -91.1, 13.0, 4.4]], 8.0,
			TAN, "ribbon", 2, RIDGE, Color("#CFC8B8"))
	kit.box(Vector3(988.0, 8.0, -107.4), Vector3(37.0, 0.9, 66.3), GRAVEL)
	kit.crumb(Vector3(988.0, 8.9, -100.0))
