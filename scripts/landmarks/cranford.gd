extends RefCounted
## The Cranford (1922), Lincoln Way at Stanton: four floors of dark brick over
## shops, two steep gables to the street joined by a cross roof, and a clipped
## dormer on the west slope. Alda Wilson's design, on the National Register.
## Plan: OSM way 236800163. Looks: one photograph of the 1960s. Heights are
## read off it against the OSM storeys.

const NAME := "Cranford"
const AT := Vector2(107.2, 22.5)
const REPLACES: Array[String] = ["way/236800163"]
const HEIGHT := 20.2

const BRICK := Color("#8E4A3C")
const CREAM := Color("#F1E8D2")
const SHINGLE := Color("#8FA596")
const EAVE := 13.2
const RISE := 5.8


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(107.2, 0, 22.55), Vector3(34.4, EAVE, 14.7), BRICK, "storefront", 4, CREAM)
	kit.box(Vector3(107.2, EAVE - 0.3, 22.55), Vector3(35.0, 0.3, 15.3), CREAM)
	kit.gable(Vector3(107.2, EAVE, 22.55), Vector3(24.0, RISE - 0.9, 14.0), SHINGLE, BRICK, 0.0, 0.3)
	for x: float in [96.2, 118.2]:
		kit.gable(Vector3(x, EAVE, 22.55), Vector3(14.7, RISE, 12.0), SHINGLE, BRICK, 90.0, 0.3)
		for facing: float in [180.0, 0.0]:
			var foot := Vector3(x, EAVE, 15.2 if facing > 90.0 else 29.9)
			for side: float in [-1.0, 1.0]: ## Cream boards along the gable's edges.
				kit.beam(CampusParts.point(foot, facing, side * 6.4, 0.0, 0.3),
						CampusParts.point(foot, facing, 0, RISE + 0.1, 0.3), 0.4, CREAM)
			kit.box(CampusParts.point(foot, facing, 0, 1.0, 0.32), Vector3(2.0, 2.2, 0.12), CREAM, facing, false)
			kit.box(CampusParts.point(foot, facing, 0, 1.2, 0.4), Vector3(1.5, 1.8, 0.1), CampusParts.DARK, facing, false)
	CampusParts.dormer(kit, Vector3(92.7, EAVE + 1.4, 22.5), 270.0, Vector3(3.4, 1.7, 2.4), BRICK, SHINGLE, CREAM)
	CampusParts.dormer(kit, Vector3(121.7, EAVE + 1.4, 22.5), 90.0, Vector3(3.4, 1.7, 2.4), BRICK, SHINGLE, CREAM)
	for x: float in [104.6, 109.8]:
		CampusParts.dormer(kit, Vector3(x, EAVE + 1.0, 18.0), 180.0, Vector3(2.0, 1.7, 2.6), BRICK, SHINGLE, CREAM)
	kit.box(Vector3(107.2, EAVE + 3.8, 24.4), Vector3(1.8, 3.2, 1.8), BRICK)
	kit.crumb(Vector3(107.2, HEIGHT, 24.4))
