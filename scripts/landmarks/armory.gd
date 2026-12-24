extends RefCounted
## The Armory: a drill hall in tan brick whose great orange-red roof, split by a
## dark skylit ridge, is the one bright roof on the north side of campus. Plan:
## OSM way 162986350; the roof's colours and layout from a USGS aerial; heights
## and wall colour estimated, for no photograph from the ground was found.

const NAME := "Armory"
const AT := Vector2(-64.9, -761.9)
const REPLACES: Array[String] = ["way/162986350"]
const HEIGHT := 18.4

const TAN := Color("#CBA982")
const STONE := Color("#EADFC8")
const ORANGE := Color("#DE6A3E")
const DARK := Color("#59616B")
const GLASS := Color("#CFE4EA")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.facade(Vector3.ZERO, Vector3(62.8, 8.6, 71.6), TAN, "punched", 2, STONE, Color("#D9D6CC"))
	kit.box(Vector3(0, 8.6, 0), Vector3(63.2, 0.5, 72.0), STONE)
	kit.gable(Vector3(0, 9.1, 0), Vector3(62.0, 7.9, 52.0), ORANGE, TAN, 90.0, 0.4)
	kit.box(Vector3(0, 14.6, 0), Vector3(13.0, 3.4, 60.0), DARK)
	kit.box(Vector3(0, 18.0, 0), Vector3(13.6, 0.4, 60.6), DARK.lightened(0.1))
	for i: int in 8: ## White skylights along the ridge.
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(side * 6.6, 15.4, -25.9 + i * 7.4), Vector3(0.2, 1.8, 4.6), GLASS, 0.0, false)
	for facing: float in [0.0, 180.0]: ## Each end: a stone-edged gable with one great arched window.
		var foot := CampusParts.point(Vector3.ZERO, facing, 0, 0, 35.8)
		for side: float in [-1.0, 1.0]:
			kit.box(CampusParts.point(foot, facing, side * 13.0, 0, 0.3), Vector3(4.0, 11.0, 1.6), TAN, facing)
			kit.box(CampusParts.point(foot, facing, side * 13.0, 11.0, 0.3), Vector3(4.6, 0.6, 2.2), STONE, facing)
		CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, 0.1), facing, Vector2(9.0, 8.2), STONE, 0.2)
		CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, 0.25), facing, Vector2(7.6, 7.4), DARK, 0.15)
	kit.crumb(Vector3(29.0, 9.1, 0.0))
