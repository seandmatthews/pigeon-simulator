extends RefCounted
## Wallace and Wilson halls, "the Towers": twin ten-floor precast slabs standing
## alone in the fields south of campus, 80 m apart and stepped 42 m, a stack of
## open balconies up one end of each and a flat commons between. Plans: OSM ways
## 183333371, 183333365 and 183332705. Ten floors at 3.4 m, plus a penthouse.

const NAME := "WallaceWilson"
const AT := Vector2(-26.0, 970.0)
const REPLACES: Array[String] = ["way/183333371", "way/183333365", "way/183332705"]
const HEIGHT := 38.0


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for tower: Vector2 in [Vector2(20.8, 947.6), Vector2(-73.4, 989.5)]:
		PrecastSlab.build(kit, Vector3(tower.x, 0, tower.y), 61.7, 14.5, 10, 34.0, false)
		PrecastSlab.balconies(kit, Vector3(tower.x, 0, tower.y + 31.4), 0.0, 7.0, 10, 34.0)
	kit.facade(Vector3(-25.9, 0, 970.7), Vector3(48.0, 6.4, 48.0), PrecastSlab.TAN, "curtain", 2,
			PrecastSlab.RIB, Color("#CFC8B8"))
	kit.box(Vector3(-25.9, 6.4, 970.7), Vector3(54.0, 1.2, 53.4), PrecastSlab.RIB)
	for x: int in 7:
		for z: float in [-25.8, 25.8]:
			kit.box(Vector3(-51.4 + x * 8.5, 0, 970.7 + z), Vector3(0.9, 6.4, 0.9), PrecastSlab.RIB)
	kit.crumb(Vector3(-25.9, 7.6, 970.7))
