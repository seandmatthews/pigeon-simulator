extends RefCounted
## The Lied Recreation Center: a vast stepped white hall with ribbed metal walls,
## its door in an open grid of concrete, glass block and red steel, and the tall
## grey steel figure that stands in front. Plan: OSM way 33726001 and a USGS
## aerial; 16 m from the facts table; looks from one photograph of the entrance.

const NAME := "LiedCenter"
const AT := Vector2(1069.9, -423.6)
const REPLACES: Array[String] = ["way/33726001"]
const HEIGHT := 17.0

const WHITE := Color("#EDEEE9")
const RIBBED := Color("#C9CED0")
const CONCRETE := Color("#DAD3C5")
const BLOCK := Color("#BFE0DA")
const GLASS := Color("#7E9CA8")
const RED := Color("#C8352C")
const STEEL := Color("#A7ADB0")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for w: Array in [[1070.0, -435.7, 146.0, 78.0, 9.0], [1070.0, -380.0, 97.0, 16.0, 9.0], [1069.2, -435.7, 109.2, 96.5, 13.0], [1069.2, -438.0, 94.0, 74.0, 16.6]]:
		kit.box(Vector3(w[0], 0, w[1]), Vector3(w[2], w[4], w[3]), WHITE if w[4] > 12.0 else RIBBED)
		kit.box(Vector3(w[0], w[4], w[1]), Vector3(w[2] + 0.6, 0.4, w[3] + 0.6), WHITE)
	for x: float in [997.0, 1143.0]: ## The bowed east and west ends.
		kit.drum(Vector3(x, 0, -436.0), 24.0, 24.0, 8.4, RIBBED, WHITE, 24)
	for facing: float in [0.0, 180.0]: ## A glass-block band under the upper roof.
		kit.box(CampusParts.point(Vector3(1069.2, 9.8, -435.7), facing, 0, 0, 48.3), Vector3(102.0, 2.2, 0.14), BLOCK, facing, false)
		for i: int in 18:
			kit.box(CampusParts.point(Vector3(1069.2, 9.6, -435.7), facing, (i - 8.5) * 6.0, 0, 48.35), Vector3(0.5, 2.6, 0.2), WHITE, facing, false)
	## The entrance: a concrete grid, glass block above, red steel in the open bays.
	var front := Vector3(1066.0, 0, -372.0)
	kit.box(front, Vector3(38.0, 10.4, 14.0), GLASS)
	kit.box(front + Vector3.UP * 10.4, Vector3(41.0, 0.8, 17.0), CONCRETE)
	kit.box(front + Vector3.UP * 11.2, Vector3(39.4, 3.4, 15.4), BLOCK)
	kit.box(front + Vector3.UP * 14.6, Vector3(41.0, 1.0, 17.0), CONCRETE)
	for i: int in 6:
		for z: float in [-7.6, 7.6]:
			kit.box(front + Vector3(-19.6 + i * 7.84, 0, z), Vector3(1.2, 14.8, 1.2), CONCRETE)
	for i: int in 5:
		var x := -15.7 + i * 7.84
		kit.box(front + Vector3(x, 7.0, 7.3), Vector3(6.6, 0.6, 0.6), RED, 0.0, false)
		kit.box(front + Vector3(x, 3.6, 7.3), Vector3(6.6, 0.6, 0.6), RED if i % 2 == 0 else CONCRETE, 0.0, false)
		kit.box(front + Vector3(x - 1.6, 0, 7.3), Vector3(0.4, 7.0, 0.4), RED, 0.0, false)
	kit.box(front + Vector3(-28.0, 0, 6.0), Vector3(15.0, 3.0, 2.0), Color("#E7D3BE")) ## The tiled low walls.
	kit.box(front + Vector3(28.0, 0, 6.0), Vector3(15.0, 3.0, 2.0), Color("#E7D3BE"))
	## The steel figure.
	for x: float in [-0.9, 0.9]:
		kit.box(Vector3(1046.0 + x, 0, -354.0), Vector3(0.8, 6.0, 0.8), STEEL)
	kit.box(Vector3(1046.0, 4.6, -354.0), Vector3(5.6, 0.9, 0.9), STEEL)
	kit.beam(Vector3(1045.2, 6.0, -354.0), Vector3(1047.6, 9.2, -354.0), 0.8, STEEL, true)
	kit.beam(Vector3(1044.0, 8.2, -354.0), Vector3(1049.0, 8.8, -354.0), 0.6, STEEL)
	kit.crumb(Vector3(1066.0, 15.6, -372.0))
