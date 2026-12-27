extends RefCounted
## The Lied Recreation Center: a vast stepped hall of grey ribbed metal, its
## tall inner drum ringed by a grid of glass block under the roof edge, and its
## door in an open two-storey grid of concrete, glass block and red steel over
## a chequered tile band, with the tall grey steel figure in front. Plan: OSM
## way 33726001 and a USGS aerial; 16 m from the facts table; the entry, the
## band, the tile band and the colours follow two photographs of the entrance
## (campus-west-north/lied.jpg, facts/liedrec.jpg). The band's grid pitch, the
## tile squares and the metal grey are estimates read off them. The mapped lot
## runs up to the door step, so only the paved strip between them is drawn.

const NAME := "LiedCenter"
const AT := Vector2(1069.9, -423.6)
const REPLACES: Array[String] = ["way/33726001"]
const HEIGHT := 17.0

const WHITE := Color("#EDEEE9")
const RIBBED := Color("#B7BFC4")
const CONCRETE := Color("#DAD3C5")
const BLOCK := Color("#A9D6CE")
const GLASS := Color("#6B8894")
const RED := Color("#C8352C")
const STEEL := Color("#A7ADB0")
const TILE := Color("#D4C3A0")
const CREAM := Color("#EDE6D8")
const BLUE_TILE := Color("#A9C4D4")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for w: Array in [[1070.0, -435.7, 146.0, 78.0, 9.0], [1070.0, -380.0, 97.0, 16.0, 9.0], [1069.2, -435.7, 109.2, 96.5, 13.0], [1069.2, -438.0, 94.0, 74.0, 16.6]]:
		kit.box(Vector3(w[0], 0, w[1]), Vector3(w[2], w[4], w[3]), WHITE if w[4] > 12.0 else RIBBED)
		kit.box(Vector3(w[0], w[4], w[1]), Vector3(w[2] + 0.6, 0.4, w[3] + 0.6), WHITE)
	for x: float in [997.0, 1143.0]: ## The bowed east and west ends, banded with tile at the foot.
		kit.drum(Vector3(x, 0, -436.0), 24.0, 24.0, 8.4, RIBBED, WHITE, 24)
		kit.drum(Vector3(x, 0, -436.0), 24.12, 24.12, 2.4, TILE, TILE, 24, false)
	## The glass-block band under the inner drum's roof: a fine grid on every face.
	_band(kit, Vector3(1069.2, 9.4, -387.4), Vector3(109.2, 3.0, 0.14), 0.0)
	_band(kit, Vector3(1069.2, 9.4, -484.0), Vector3(109.2, 3.0, 0.14), 180.0)
	_band(kit, Vector3(1123.8, 9.4, -435.7), Vector3(96.5, 3.0, 0.14), 90.0)
	_band(kit, Vector3(1014.6, 9.4, -435.7), Vector3(96.5, 3.0, 0.14), 270.0)
	## The entrance: a concrete grid, glass block above, red steel in the open bays.
	var front := Vector3(1066.0, 0, -372.0)
	kit.box(front, Vector3(38.0, 10.4, 14.0), GLASS)
	kit.box(front + Vector3.UP * 10.4, Vector3(41.0, 0.8, 17.0), CONCRETE)
	kit.box(front + Vector3.UP * 11.2, Vector3(39.4, 3.4, 15.4), BLOCK)
	_band(kit, front + Vector3(0, 11.2, 7.72), Vector3(39.4, 3.4, 0.14), 0.0)
	_band(kit, front + Vector3(0, 11.2, -7.72), Vector3(39.4, 3.4, 0.14), 180.0)
	kit.box(front + Vector3.UP * 14.6, Vector3(41.0, 1.0, 17.0), CONCRETE)
	for i: int in 6:
		for z: float in [-7.6, 7.6]:
			kit.box(front + Vector3(-19.6 + i * 7.84, 0, z), Vector3(1.2, 14.8, 1.2), CONCRETE)
	kit.box(front + Vector3(0, 7.0, 7.3), Vector3(39.4, 0.8, 0.7), RED, 0.0, false)
	kit.box(front + Vector3(0, 3.8, 7.3), Vector3(39.4, 0.7, 0.7), RED, 0.0, false)
	for i: int in 5: ## A red post in each bay, with the doors between.
		var x := -15.7 + i * 7.84
		kit.box(front + Vector3(x - 1.6, 0, 7.3), Vector3(0.5, 7.4, 0.5), RED, 0.0, false)
		kit.box(front + Vector3(x + 1.2, 0, 7.3), Vector3(0.5, 3.4, 0.5), RED, 0.0, false)
		kit.box(front + Vector3(x - 0.2, 0, 7.32), Vector3(2.6, 2.6, 0.12), Color("#F2EFE8"), 0.0, false)
	## The chequered tile band along the foot of the metal walls either side.
	for span: Array in [[1021.5, 1046.0], [1086.0, 1118.5]]:
		var mid: float = (span[0] + span[1]) * 0.5
		var run: float = span[1] - span[0]
		kit.box(Vector3(mid, 0, -372.05), Vector3(run, 2.4, 0.14), TILE, 0.0, false)
		for i: int in int(run / 2.2):
			var color := CREAM if i % 2 == 0 else BLUE_TILE
			kit.box(Vector3(span[0] + 1.1 + i * 2.2, 0.3, -371.97), Vector3(1.0, 1.0, 0.08), color, 0.0, false)
			kit.box(Vector3(span[0] + 2.2 + i * 2.2, 1.4, -371.97), Vector3(1.0, 0.9, 0.08), color, 0.0, false)
	## The paved strip between the doors and the lot, its pink squares on a grid.
	kit.patch(PackedVector2Array([Vector2(1022.0, -364.8), Vector2(1130.0, -364.8),
			Vector2(1130.0, -357.5), Vector2(1022.0, -357.5)]), 0.03, Color("#CFC9BE"))
	for i: int in 22:
		kit.patch(PackedVector2Array([Vector2(1023.5 + i * 5.0, -364.3), Vector2(1025.5 + i * 5.0, -364.3),
				Vector2(1025.5 + i * 5.0, -362.3), Vector2(1023.5 + i * 5.0, -362.3)]), 0.05, Color("#D8A69C"))
	## The steel figure.
	for x: float in [-0.9, 0.9]:
		kit.box(Vector3(1046.0 + x, 0, -354.0), Vector3(0.8, 6.0, 0.8), STEEL)
	kit.box(Vector3(1046.0, 4.6, -354.0), Vector3(5.6, 0.9, 0.9), STEEL)
	kit.beam(Vector3(1045.2, 6.0, -354.0), Vector3(1047.6, 9.2, -354.0), 0.8, STEEL, true)
	kit.beam(Vector3(1044.0, 8.2, -354.0), Vector3(1049.0, 8.8, -354.0), 0.6, STEEL)
	kit.crumb(Vector3(1066.0, 15.6, -372.0))


## A band of glass block with its concrete grid: a mullion every 2 m, a rail
## at mid-height and a sill, standing `at` (the middle of its foot) and facing
## `facing` degrees (0 south, 90 east).
static func _band(kit: LandmarkKit, at: Vector3, size: Vector3, facing: float) -> void:
	kit.box(at, size, BLOCK, facing, false)
	for i: int in int(size.x / 2.0) + 1:
		var x := -size.x * 0.5 + i * 2.0
		kit.box(CampusParts.point(at, facing, x, 0, 0.0), Vector3(0.3, size.y, size.z + 0.08), WHITE, facing, false)
	kit.box(CampusParts.point(at, facing, 0, size.y * 0.5, 0.0), Vector3(size.x, 0.25, size.z + 0.08), WHITE, facing, false)
	kit.box(CampusParts.point(at, facing, 0, -0.1, 0.0), Vector3(size.x, 0.3, size.z + 0.16), WHITE, facing, false)
