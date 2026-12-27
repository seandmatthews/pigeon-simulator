extends RefCounted
## Marston Hall (1903), the engineering hall: grey Beaux-Arts limestone, four
## great engaged columns either side of a tall arched window over the door, and
## a carved crest on the parapet, looking east down the walk to the lawn.
## Plan: OSM way 183216666. Heights are read off a photograph of the east front.

const NAME := "MarstonHall"
const AT := Vector2(21.8, -447.3)
const REPLACES: Array[String] = ["way/183216666"]
const HEIGHT := 23.0

const STONE := Color("#CFCDC3")
const TRIM := Color("#E6E3D9")
const BASE := Color("#AAA89F")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var top := 17.8
	kit.facade(Vector3(26.5, 0, -447.3), Vector3(19.4, top, 48.0), STONE, "punched", 4, TRIM, Color("#A9A79F"))
	for z: float in [-472.6, -422.0]: ## End pavilions, a little proud and taller.
		kit.facade(Vector3(26.1, 0, z), Vector3(22.6, top + 0.8, 13.2), STONE, "punched", 4, TRIM, Color("#A9A79F"))
		kit.box(Vector3(26.1, top + 0.8, z), Vector3(23.6, 0.7, 14.2), TRIM)
		kit.box(Vector3(26.1, 0, z), Vector3(23.2, 3.4, 13.8), BASE)
		kit.box(Vector3(26.1, 13.6, z), Vector3(23.6, 0.6, 14.2), TRIM, 0.0, false)
	kit.box(Vector3(26.5, 0, -447.3), Vector3(20.0, 3.4, 48.4), BASE)
	kit.box(Vector3(26.5, 13.6, -447.3), Vector3(20.6, 0.6, 48.8), TRIM, 0.0, false)
	kit.box(Vector3(26.5, top, -447.3), Vector3(20.2, 0.6, 48.4), TRIM)
	kit.drum(Vector3(13.6, 0, -447.3), 8.2, 8.2, top - 0.6, STONE, Color("#A9A79F"), 20)
	## The centre: a flat-topped frontispiece with paired columns.
	var front := Vector3(37.0, 0, -447.3)
	kit.box(front, Vector3(3.6, 17.6, 15.4), STONE)
	kit.box(front, Vector3(4.6, 4.0, 15.8), BASE)
	for z: float in [-6.4, -4.0, 4.0, 6.4]:
		kit.box(front + Vector3(2.0, 4.0, z), Vector3(1.6, 0.5, 1.6), TRIM, 0.0, false)
		kit.drum(front + Vector3(2.0, 4.5, z), 0.62, 0.54, 8.4, TRIM, TRIM, 12)
		kit.drum(front + Vector3(2.0, 12.6, z), 0.55, 0.95, 0.9, TRIM, TRIM, 8, false)
	kit.box(front + Vector3(0.4, 13.5, 0), Vector3(5.0, 1.0, 16.0), TRIM)
	for i: int in 3:
		kit.box(front + Vector3(1.85, 14.9, -3.6 + i * 3.6), Vector3(0.15, 2.0, 1.7), CampusParts.DARK, 0.0, false)
	for z: float in [-5.4, 5.4]:
		kit.box(front + Vector3(1.8, 6.0, z), Vector3(0.1, 5.4, 1.0), BASE, 0.0, false)
	CampusParts.arch(kit, front + Vector3(1.8, 4.6, 0), 90.0, Vector2(5.4, 8.4), TRIM, 0.15)
	CampusParts.arch(kit, front + Vector3(1.95, 4.9, 0), 90.0, Vector2(4.4, 7.6), Color("#5F88A8"), 0.15)
	kit.box(front + Vector3(2.35, 0.3, 0), Vector3(0.3, 3.4, 2.6), Color("#5B4636"), 0.0, false)
	for z: float in [-1.7, 1.7]:
		kit.box(front + Vector3(2.7, 0, z), Vector3(0.8, 4.0, 0.7), TRIM, 0.0, false)
	kit.gable(front + Vector3(2.8, 4.0, 0), Vector3(1.4, 1.1, 4.4), TRIM, TRIM, 0.0, 0.1, false)
	## The crest: a stepped parapet, a shield and two scrolls.
	kit.box(front + Vector3(0, 17.6, 0), Vector3(3.6, 1.7, 15.4), TRIM)
	kit.box(front + Vector3(0, 19.3, 0), Vector3(2.0, 1.0, 7.4), TRIM)
	kit.dome(front + Vector3(0, 20.3, 0), 1.5, 2.7, STONE, 12, 4)
	for z: float in [-2.7, 2.7]:
		kit.dome(front + Vector3(0, 20.3, z), 1.0, 1.3, STONE, 10, 3, false)
	kit.crumb(Vector3(24.0, top + 0.6, -447.3))
