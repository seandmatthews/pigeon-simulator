extends RefCounted
## Fisher Theater (1974): warm concrete, two dark-glazed towers either side of a
## glass lobby under a thin white swoop, the blank stage tower behind with the
## name along its top. Plan: OSM way 180654035. Heights read off a photograph of
## the south entrance.

const NAME := "Fisher"
const AT := Vector2(1001.8, 136.9)
const REPLACES: Array[String] = ["way/180654035"]
const HEIGHT := 15.8

const CONCRETE := Color("#E2D3BD")
const GLASS := Color("#2C3642")
const WHITE := Color("#F4F3EE")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.hull(Vector3(2, 0, -9), [Vector3(-12, 0, -13), Vector3(-6, 0, -15), Vector3(8, 0, -15), Vector3(12.5, 0, -11), Vector3(12.5, 0, 13), Vector3(-12, 0, 13)],
			[Vector3(-12, 15, -13), Vector3(-6, 15.8, -15), Vector3(8, 15.8, -15), Vector3(12.5, 15, -11), Vector3(12.5, 15, 13), Vector3(-12, 15, 13)], CONCRETE, Color("#A9A79F"))
	kit.box(Vector3(0, 0, 10), Vector3(27.0, 9.0, 16.0), CONCRETE)
	kit.box(Vector3(-1, 0.6, 18.2), Vector3(14.0, 7.2, 1.0), GLASS)
	for x: float in [-3.4, 1.4]:
		kit.box(Vector3(x, 0.6, 18.8), Vector3(0.4, 7.2, 0.3), CONCRETE, 0.0, false)
	kit.box(Vector3(-1, 3.8, 18.8), Vector3(14.0, 0.5, 0.3), CONCRETE, 0.0, false)
	for x: float in [-11.4, 9.4]:
		kit.box(Vector3(x, 0, 17.5), Vector3(6.6, 11.0, 8.0), CONCRETE)
		kit.box(Vector3(x, 0.6, 21.6), Vector3(2.4, 9.6, 0.2), GLASS, 0.0, false)
	## The white swoop: over the lobby, then up the east wall.
	kit.hull(Vector3(-1, 8.2, 18.4), [Vector3(-7.4, 0, -2), Vector3(7.4, 0, -2), Vector3(7.4, 0, 2.6), Vector3(-7.4, 0, 2.6)],
			[Vector3(-7.4, 1.4, -2), Vector3(7.4, 1.4, -2), Vector3(7.4, 0.8, 2.6), Vector3(-7.4, 0.8, 2.6)], WHITE, WHITE)
	kit.hull(Vector3(13.6, 6.0, 0), [Vector3(-2, 0, -12), Vector3(3, 0, -12), Vector3(3, 0, 14), Vector3(-2, 0, 14)],
			[Vector3(-2, 5.4, -12), Vector3(3, 1.0, -12), Vector3(3, 0.6, 14), Vector3(-2, 2.6, 14)], WHITE, WHITE)
	kit.box(Vector3(15.2, 0, 1), Vector3(2.4, 6.0, 26.0), CONCRETE)
	BlockLetters.write(kit, "FISHER THEATER", Vector3(1, 13.4, 4.0), Vector3.RIGHT, Vector3.UP, 1.5, Color("#8C7D68"), 0.2)
	kit.box(Vector3(0, 0, 25.0), Vector3(30.0, 1.0, 8.0), Color("#CFC6B4"))
	for i: int in 3:
		kit.box(Vector3(8, 0, 29.4 + i * 0.9), Vector3(7.0, 0.8 - i * 0.25, 0.9), Color("#CFC6B4"))
	kit.crumb(Vector3(3, 15.8, -23.8))
