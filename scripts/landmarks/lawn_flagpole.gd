extends RefCounted
## The flagpole on Central Campus, in front of Beardshear and just south of the
## walk to Curtiss: the national flag over the state flag. Position from two
## photographs, good to about 15 m; the 30 m height is an estimate.

const NAME := "LawnFlagpole"
const AT := Vector2(235.0, -368.0)
const REPLACES: Array[String] = []
const HEIGHT := 30.6

const RED := Color("#D0353C")
const WHITE := Color("#FAF8F2")
const BLUE := Color("#2D4B8E")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT, 25.0) ## The flags stream along +x.
	kit.drum(Vector3.ZERO, 1.6, 1.5, 0.5, Color("#CFC8B8"), Color("#CFC8B8"), 12)
	kit.drum(Vector3(0, 0.5, 0), 0.2, 0.09, 29.5, Color("#DDE1E3"), Color("#DDE1E3"), 8)
	kit.dome(Vector3(0, 30.0, 0), 0.3, 0.6, Color("#E8B23C"), 8, 3, false)
	for i: int in 7:
		kit.box(Vector3(2.4, 25.8 + i * 0.4, 0), Vector3(4.4, 0.4, 0.06), RED if i % 2 == 0 else WHITE, 0.0, false)
	kit.box(Vector3(1.1, 27.0, 0), Vector3(1.8, 1.6, 0.1), BLUE, 0.0, false)
	for i: int in 3: ## Iowa's blue, white and red.
		kit.box(Vector3(0.75 + i * 1.1, 23.0, 0), Vector3(1.1, 2.0, 0.06), [BLUE, WHITE, RED][i], 0.0, false)
	kit.crumb(Vector3(0, 0.5, 1.1))
