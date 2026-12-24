extends RefCounted
## Maple, Willow and Larch halls (1967-71): three eight-floor precast slabs set in
## a U round a low commons, each tan wall pressed into a deep quilted grid. Plans:
## OSM ways 162989420, 162989415, 162989419 and 162990259. Eight floors at 3.5 m
## each; the map's own 37.5 m tag would make the floors 4.7 m.

const NAME := "MapleWillowLarch"
const AT := Vector2(987.0, -96.0)
const REPLACES: Array[String] = ["way/162989420", "way/162989415", "way/162989419", "way/162990259"]
const HEIGHT := 32.0


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	PrecastSlab.build(kit, Vector3(946.1, 0, -96.4), 69.0, 17.0, 8, 28.0, false)
	PrecastSlab.build(kit, Vector3(1029.0, 0, -127.5), 68.6, 17.0, 8, 28.0, false)
	PrecastSlab.build(kit, Vector3(1001.6, 0, -54.3), 68.8, 16.3, 8, 28.0, true)
	CampusParts.wings(kit, [[988.0, -107.4, 35.4, 64.7], [990.6, -144.7, 30.3, 9.9], [968.8, -109.9, 3.1, 59.7],
			[985.3, -151.6, 19.7, 3.9], [1014.1, -131.3, 13.6, 4.4], [960.7, -91.1, 13.0, 4.4]], 8.0,
			PrecastSlab.TAN, "ribbon", 2, PrecastSlab.RIB, Color("#CFC8B8"))
	kit.box(Vector3(988.0, 8.0, -107.4), Vector3(37.0, 0.9, 66.3), PrecastSlab.RIB)
	kit.crumb(Vector3(988.0, 8.9, -100.0))
