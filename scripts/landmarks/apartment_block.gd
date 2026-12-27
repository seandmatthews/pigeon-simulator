class_name ApartmentBlock
extends RefCounted
## One Frederiksen Court apartment house: brick below, white siding above, a grey
## hipped roof with a white-edged gable over every projecting bay.

const BRICK := Color("#C27550")
const SIDING := Color("#F6F1E4")
const ROOF := Color("#7C7A78")
const TRIM := Color("#FFFFFF")
const EAVE := 8.7
const TOP := 13.4


## `block` is middle x and z, width, depth and turn in degrees.
static func build(kit: LandmarkKit, block: Array) -> void:
	kit.frame(Vector2(block[0], block[1]), block[4])
	var w: float = block[2]
	var d: float = block[3]
	var along := w >= d
	var length := w if along else d
	var depth := (d if along else w) - 3.0 ## The bays take the rest.
	var turn := 0.0 if along else 90.0
	kit.facade(Vector3.ZERO, Vector3(length, 2.9, depth), BRICK, "punched", 1, TRIM, Color("#77756F"), turn)
	kit.facade(Vector3.UP * 2.9, Vector3(length, EAVE - 2.9, depth), SIDING, "house", 2, TRIM, Color("#77756F"), turn)
	kit.hip(Vector3.UP * EAVE, Vector3(length, TOP - EAVE, depth), ROOF, length - depth * 0.8, turn, 0.6)
	var bays := 2 if length < 52.0 else 3
	for i: int in bays:
		var x := (i - (bays - 1) * 0.5) * length / bays
		for side: float in [0.0, 180.0]:
			var foot := CampusParts.point(Vector3.ZERO, turn + side, x, 0, depth * 0.5 + 0.7)
			kit.box(foot, Vector3(8.6, 2.9, 1.6), BRICK, turn + side, false)
			kit.facade(foot + Vector3.UP * 2.9, Vector3(8.6, EAVE - 2.9, 1.6), SIDING, "house", 2, TRIM, Color("#77756F"), turn + side)
			kit.gable(CampusParts.point(foot, turn + side, 0, EAVE, -2.4), Vector3(6.6, 2.7, 8.6), ROOF, TRIM, turn + side + 90.0, 0.5, false)
