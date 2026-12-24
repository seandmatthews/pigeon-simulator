extends RefCounted
## The Hansen Agriculture Student Learning Center (2013): one long silver arena
## shed under a very low gable, turned 34 degrees off the grid, with a lower
## concrete classroom wing and a blue glass entrance on its north-west side.
## Plan from OSM way 845858330. The arena is 250 x 110 ft inside
## (fpm.iastate.edu, building 256); heights and colours are read off photographs.

const NAME := "HansenAg"
const AT := Vector2(-4.6, 1317.5)
const REPLACES: Array[String] = ["way/845858330"]
const HEIGHT := 20.0

const METAL := Color("#CDD2D4")
const ROOF := Color("#E3E6E6")
const VENT := Color("#6F777B")
const CONCRETE := Color("#C4BBA8")
const GLASS := Color("#7FA6CC")
const BRONZE := Color("#7A5B3E")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT, 55.8) ## +x runs north-east along the ridge, -z faces north-west.
	var arena := Vector3(89.8, 16.0, 42.4)
	kit.box(Vector3.ZERO, arena, METAL)
	kit.gable(Vector3(0, 16, 0), Vector3(89.8, 4.0, 42.4), ROOF, METAL, 0.0, 0.9)
	for side: float in [-1.0, 1.0]: ## The louvre band under the eaves, broken into bays.
		for i: int in 9:
			kit.box(Vector3(-40.0 + 10.0 * i, 12.6, side * 21.25), Vector3(7.4, 1.8, 0.3),
					VENT, 0.0, false)
		kit.box(Vector3(side * 44.95, 0.0, 0.0), Vector3(0.3, 6.0, 9.0), VENT, 0.0, false)
	kit.facade(Vector3(3.5, 0, -33.8), Vector3(55.5, 9.0, 25.4), CONCRETE, "ribbon", 2,
			Color("#B9B4A8"), Color("#E4E1D8"))
	kit.facade(Vector3(22.5, 0, -47.5), Vector3(18.0, 9.6, 3.0), GLASS, "curtain", 2,
			Color("#5C6468"), Color("#E4E1D8"))
	kit.box(Vector3(22.5, 4.2, -50.2), Vector3(20.0, 0.5, 4.4), BRONZE)
	for x: float in [13.5, 31.5]:
		kit.box(Vector3(x, 0, -51.8), Vector3(0.4, 4.2, 0.4), BRONZE, 0.0, false)
	kit.crumb(Vector3(0, 20.0, 0))
