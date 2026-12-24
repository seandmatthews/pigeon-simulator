extends RefCounted
## State Gym (1913) in brick and limestone under a long skylit gable, the 2012
## wing beside it with its glass running track carried out on white posts, and
## tan Beyer Hall across Union Drive at the far end of the white footbridge.
## Plans: OSM ways 183224403 and 158023212 and a USGS aerial; looks from the
## architect's photographs of the gym. No photograph of Beyer was found.

const NAME := "StateGymBeyer"
const AT := Vector2(-257.0, -205.0)
const REPLACES: Array[String] = ["way/183224403", "way/158023212"]
const HEIGHT := 19.6
const SPANS_ROAD := true ## The footbridge.

const BRICK := Color("#A9523D")
const STONE := Color("#EDE1C6")
const SLATE := Color("#8C989D")
const GLASS := Color("#8FBFCB")
const WHITE := Color("#F6F4EC")
const TAN := Color("#CDB18A")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The 1913 gym: a long hall between two square end blocks.
	kit.facade(Vector3(-230.6, 0, -252.7), Vector3(62.8, 12.0, 26.7), BRICK, "none", 2, STONE)
	kit.gable(Vector3(-230.6, 12.0, -252.7), Vector3(62.8, 6.4, 26.7), SLATE, BRICK, 0.0, 0.5)
	kit.box(Vector3(-230.6, 17.6, -252.7), Vector3(50.0, 1.7, 4.4), GLASS) ## The ridge skylight.
	kit.box(Vector3(-230.6, 19.3, -252.7), Vector3(50.6, 0.3, 5.0), WHITE)
	for x: float in [-268.6, -192.4]:
		kit.facade(Vector3(x, 0, -252.8), Vector3(13.4, 13.6, 23.4), BRICK, "punched", 3, STONE)
		kit.box(Vector3(x, 13.6, -252.8), Vector3(14.0, 0.7, 24.0), STONE)
	for facing: float in [0.0, 180.0]:
		var foot := CampusParts.point(Vector3(-230.6, 0, -252.7), facing, 0, 0, 13.35)
		kit.box(foot, Vector3(62.8, 1.6, 0.5), STONE, facing, false)
		kit.box(CampusParts.point(foot, facing, 0, 11.3, 0), Vector3(62.8, 0.7, 0.7), STONE, facing, false)
		for i: int in 11:
			var bay := CampusParts.point(foot, facing, (i - 5) * 5.6, 2.6, 0)
			CampusParts.arch(kit, bay, facing, Vector2(3.4, 8.0), STONE, 0.18)
			CampusParts.arch(kit, CampusParts.point(bay, facing, 0, 0.3, 0.1), facing, Vector2(2.8, 7.4), GLASS, 0.18)
			kit.box(CampusParts.point(bay, facing, 0, 3.4, 0.2), Vector3(3.0, 1.0, 0.2), BRICK, facing, false)
	## The 2012 wing: brick, a white roof, and the running track in its glass sleeve.
	kit.facade(Vector3(-303.9, 0, -219.7), Vector3(47.0, 11.6, 78.4), BRICK, "few", 2, WHITE, Color("#E8E4DA"))
	kit.facade(Vector3(-310.8, 0, -162.5), Vector3(31.1, 11.6, 36.0), BRICK, "few", 2, WHITE, Color("#E8E4DA"))
	kit.facade(Vector3(-278.6, 0, -205.0), Vector3(5.0, 11.6, 100.0), GLASS, "curtain", 2, WHITE, Color("#E8E4DA"))
	kit.box(Vector3(-273.6, 5.4, -203.0), Vector3(6.4, 0.9, 72.0), WHITE)
	kit.box(Vector3(-273.6, 6.3, -203.0), Vector3(6.0, 3.6, 71.6), GLASS)
	kit.box(Vector3(-273.6, 9.9, -203.0), Vector3(6.8, 1.0, 72.4), WHITE)
	for i: int in 10:
		var z := -237.0 + i * 7.6
		kit.box(Vector3(-270.8, 0, z), Vector3(0.6, 10.0, 0.6), WHITE)
	kit.facade(Vector3(-286.0, 0, -158.0), Vector3(17.0, 14.0, 14.0), GLASS, "curtain", 3, WHITE, Color("#E8E4DA")) ## The tall glass lobby.
	kit.box(Vector3(-286.0, 14.0, -158.0), Vector3(18.6, 0.6, 15.6), Color("#6E7478"))
	## The footbridge over Union Drive.
	var from := Vector3(-279.0, 0, -262.0)
	var to := Vector3(-265.0, 0, -314.0)
	var turn := rad_to_deg(atan2(to.x - from.x, to.z - from.z)) + 90.0
	var mid := (from + to) * 0.5
	kit.box(mid + Vector3.UP * 5.4, Vector3(from.distance_to(to), 0.5, 4.0), WHITE, turn)
	kit.box(mid + Vector3.UP * 5.9, Vector3(from.distance_to(to), 2.4, 3.6), GLASS, turn)
	kit.box(mid + Vector3.UP * 8.3, Vector3(from.distance_to(to), 0.4, 4.2), WHITE, turn)
	for t: float in [0.12, 0.38, 0.62, 0.88]:
		kit.box(from.lerp(to, t), Vector3(1.0, 5.4, 2.6), WHITE, turn)
	for i: int in 13:
		kit.box(from.lerp(to, i / 12.0) + Vector3.UP * 5.9, Vector3(0.24, 2.4, 3.8), WHITE, turn, false)
	## Beyer: the long bar and the pool behind it, a skylight on its roof.
	kit.facade(Vector3(-230.6, 0, -368.7), Vector3(94.0, 12.0, 26.7), TAN, "ribbon", 3, STONE, Color("#E8E4DA"))
	kit.facade(Vector3(-230.3, 0, -331.4), Vector3(63.1, 9.0, 47.8), TAN, "few", 2, STONE, Color("#E8E4DA"))
	kit.facade(Vector3(-265.2, 0, -313.9), Vector3(8.0, 9.0, 12.9), TAN, "few", 2, STONE)
	kit.box(Vector3(-230.3, 9.0, -331.0), Vector3(40.0, 1.2, 28.0), WHITE)
	kit.gable(Vector3(-230.3, 10.2, -331.0), Vector3(36.0, 2.2, 10.0), GLASS, GLASS, 0.0, 0.0)
	kit.crumb(Vector3(-311.0, 11.6, -162.0))
