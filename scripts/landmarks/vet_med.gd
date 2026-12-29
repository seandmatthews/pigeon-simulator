extends RefCounted
## The College of Veterinary Medicine (1976) and the Lloyd centre beside it: long
## tan precast wings on a 45-degree grid, each under a colonnade of thin upright
## fins, with a slab stair tower; then the white-panelled hospital with dark blue
## glass, a wave-shaped white canopy and white paddock rails. Plans: OSM ways
## 183761415, 183761416 and 183759318. Looks and heights come from two
## photographs of the hospital, one of which shows the older wings behind it.

const NAME := "VetMed"
const AT := Vector2(1500.0, 1800.0)
const REPLACES: Array[String] = ["way/183761415", "way/183761416", "way/183759318"]
const HEIGHT := 31.0

const TAN := Color("#E2D2AC")
const FIN := Color("#F0E4C6")
const WHITE := Color("#F2F4F2")
const NAVY := Color("#3C6794")
const DARK := Color("#33383E")
const TURN := 40.9 ## Every wall runs north-east or north-west.
const GRAVEL := Color("#CFC8B8")

const OLD_WINGS: Array = [[1440.2, 1750.7, 83.3, 73.9], [1396.8, 1815.8, 67.4, 32.4], [1482.1, 1784.2, 63.8, 31.8],
	[1374.5, 1724.9, 34.1, 51.1], [1486.5, 1867.2, 25.9, 57.0], [1564.2, 1833.9, 25.4, 39.5], [1524.1, 1857.4, 31.3, 22.4],
	[1462.7, 1871.0, 15.0, 40.3]]
const LLOYD_WINGS: Array = [[1545.2, 1881.2, 31.1, 41.2], [1576.3, 1941.2, 35.4, 23.1], [1486.2, 1975.3, 34.0, 23.6],
	[1557.8, 1972.7, 12.2, 46.3], [1540.8, 1987.4, 12.1, 46.3], [1595.4, 1963.2, 35.4, 11.4]]


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	CampusParts.wings(kit, OLD_WINGS, 10.0, TAN, "ribbon", 2, FIN, GRAVEL, TURN)
	for wing: Array in [[1538.9, 1792.9, 138.2, 55.7, 26], [1481.8, 1682.9, 68.4, 26.1, 13]]:
		_finned(kit, wing)
	## The stair tower: two bare slabs with a slot between them.
	for side: float in [-1.0, 1.0]:
		kit.box(_at(1581.7, 1802.6, side * 4.4, 0.0), Vector3(5.0, 22.0, 13.0), TAN, TURN)
	kit.box(_at(1581.7, 1802.6, 0.0, 0.0), Vector3(4.2, 19.0, 11.0), NAVY, TURN)
	_lloyd(kit)
	## The college's own power house and its stack.
	kit.facade(Vector3(1521.9, 0, 1714.0), Vector3(36.7, 12.0, 23.1), TAN, "few", 2, FIN, GRAVEL, 40.1)
	kit.drum(Vector3(1514.0, 0, 1722.0), 1.7, 1.2, 31.0, FIN, DARK, 12)
	kit.crumb(Vector3(1538.9, 15.0, 1792.9))


## A point `along` and `out` metres from a wing's middle, on the turned grid.
static func _at(x: float, z: float, along: float, out: float) -> Vector3:
	return CampusParts.point(Vector3(x, 0, z), TURN, along, 0, out)


## A three-floor precast wing: dark glass set back behind upright fins.
static func _finned(kit: LandmarkKit, wing: Array) -> void:
	var size := Vector3(wing[2], 5.0, wing[3])
	var middle := Vector3(wing[0], 0, wing[1])
	kit.facade(middle, size, TAN, "ribbon", 1, FIN, GRAVEL, TURN)
	kit.box(middle + Vector3.UP * 5.0, Vector3(size.x - 1.6, 8.6, size.z - 1.6), NAVY, TURN)
	kit.box(middle + Vector3.UP * 13.4, Vector3(size.x + 0.6, 1.6, size.z + 0.6), TAN, TURN)
	kit.box(middle + Vector3.UP * 5.0, Vector3(size.x + 0.6, 0.6, size.z + 0.6), FIN, TURN)
	for i: int in int(wing[4]) + 1:
		for side: float in [-1.0, 1.0]:
			var x := lerpf(-size.x * 0.5 + 0.4, size.x * 0.5 - 0.4, float(i) / wing[4])
			kit.box(CampusParts.point(middle, TURN, x, 5.6, side * (size.z * 0.5 - 0.3)), Vector3(1.1, 7.8, 1.1), FIN, TURN, false)
	for i: int in int(wing[3] / 6.0) + 1:
		for side: float in [-1.0, 1.0]:
			var z := lerpf(-size.z * 0.5 + 0.4, size.z * 0.5 - 0.4, float(i) / int(wing[3] / 6.0))
			kit.box(CampusParts.point(middle, TURN, side * (size.x * 0.5 - 0.3), 5.6, z), Vector3(1.1, 7.8, 1.1), FIN, TURN, false)


static func _lloyd(kit: LandmarkKit) -> void:
	CampusParts.wings(kit, LLOYD_WINGS, 7.6, WHITE, "ribbon", 2, Color("#5C6468"), Color("#E4E1D8"), TURN)
	kit.facade(Vector3(1540.4, 0, 1931.9), Vector3(104.8, 9.6, 29.0), WHITE, "ribbon", 2, Color("#5C6468"), Color("#E4E1D8"), TURN)
	kit.box(Vector3(1546.0, 9.6, 1927.0), Vector3(40.0, 4.4, 16.0), DARK, TURN) ## The dark plant room.
	## The glass block at the east corner, in a white frame.
	var block := Vector3(1595.5, 0, 1905.0)
	kit.facade(block, Vector3(20.0, 14.6, 20.0), NAVY.lightened(0.12), "curtain", 4, WHITE, Color("#E4E1D8"), TURN)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.box(CampusParts.point(block, TURN, corner.x * 10.0, 0, corner.y * 10.0), Vector3(1.6, 15.4, 1.6), WHITE, TURN)
	kit.box(block + Vector3.UP * 14.6, Vector3(21.6, 0.9, 21.6), WHITE, TURN)
	## The wave canopy over the drop-off, on white posts.
	var porch := Vector3(1612.0, 0, 1955.0)
	for i: int in 8:
		var a := -10.5 + i * 3.0
		var h0 := 5.2 + 1.5 * sin(i * 0.8)
		var h1 := 5.2 + 1.5 * sin((i + 1) * 0.8)
		kit.hull(CampusParts.point(porch, TURN, a, 0, 0), [Vector3(-1.5, h0, -6), Vector3(1.5, h1, -6), Vector3(1.5, h1, 6), Vector3(-1.5, h0, 6)],
				[Vector3(-1.5, h0 + 0.4, -6), Vector3(1.5, h1 + 0.4, -6), Vector3(1.5, h1 + 0.4, 6), Vector3(-1.5, h0 + 0.4, 6)], WHITE, WHITE, TURN)
		if i % 2 == 0:
			for out: float in [-5.0, 5.0]:
				kit.box(CampusParts.point(porch, TURN, a - 1.0, 0, out), Vector3(0.45, h0, 0.45), WHITE, TURN)
	## White paddock rails on the lawn before the door.
	var paddock := Vector3(1642.0, 0, 1925.0)
	for side: Array in [[-24.0, -16.0, 24.0, -16.0], [24.0, -16.0, 24.0, 16.0], [24.0, 16.0, -24.0, 16.0], [-24.0, 16.0, -24.0, -16.0]]:
		var a := CampusParts.point(paddock, TURN, side[0], 0, side[1])
		var b := CampusParts.point(paddock, TURN, side[2], 0, side[3])
		for y: float in [0.45, 0.85, 1.25]:
			kit.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.14, WHITE)
		for i: int in 8:
			kit.box(a.lerp(b, i / 8.0), Vector3(0.22, 1.5, 0.22), WHITE, TURN, false)
