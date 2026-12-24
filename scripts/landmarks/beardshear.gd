extends RefCounted
## Beardshear Hall (1906): a long limestone block, a four-column temple front on
## its east side facing the lawn, and the green copper dome above it.
## Plan: OSM way 33725619. Heights are proportions read off photographs of the
## east front (13.6 m portico as the scale); the dome is drawn about a tenth
## larger and greener than life.

const NAME := "Beardshear"
const AT := Vector2(142.2, -378.6)
const REPLACES: Array[String] = ["way/33725619"]
const HEIGHT := 40.4

const STONE := Color("#D6C9AE")
const TRIM := Color("#E9E0CB")
const BASE := Color("#B3A68D")
const COPPER := Color("#4FA58C")
const COPPER_DARK := Color("#36806D")
const ROOF := Color("#A9A79F")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT) ## The portico looks east, +x.
	var top := 19.6
	for z: float in [-21.6, 21.6]: ## The two wings.
		kit.facade(Vector3(-2.2, 0, z), Vector3(27.6, top, 22.6), STONE, "punched", 5, TRIM, ROOF)
	kit.facade(Vector3(-2.2, 0, 0), Vector3(36.8, top, 20.8), STONE, "punched", 5, TRIM, ROOF)
	for z: float in [-27.4, 27.4]: ## End pavilions, each with its own small pediment.
		kit.facade(Vector3(12.0, 0, z), Vector3(2.4, top, 11.3), STONE, "punched", 5, TRIM, ROOF)
		kit.gable(Vector3(11.0, top + 0.5, z), Vector3(4.6, 2.3, 9.0), TRIM, STONE, 0.0, 0.3)
		_oculus(kit, Vector3(13.35, top + 0.9, z))
	## Base course, cornice and balustrade tie the block together.
	for z: float in [-21.6, 21.6]:
		kit.box(Vector3(-2.2, 0, z), Vector3(28.4, 3.6, 23.4), BASE)
		kit.box(Vector3(-2.2, top - 3.6, z), Vector3(28.6, 0.5, 23.6), TRIM, 0.0, false)
		kit.box(Vector3(11.5, top, z), Vector3(0.5, 1.0, 22.6), TRIM)
		kit.box(Vector3(-15.9, top, z), Vector3(0.5, 1.0, 22.6), TRIM)
		kit.box(Vector3(-2.2, top, z + signf(z) * 11.2), Vector3(27.6, 1.0, 0.5), TRIM)
	CampusParts.portico(kit, Vector3(17.0, 0, 0), 90.0, 13.8, 5.2, 4.4, 14.6, 4, 0.72, 3.4, STONE, TRIM)
	## The attic behind the pediment, stepping up to the drum.
	kit.box(Vector3(9.0, top, 0), Vector3(17.0, 4.6, 16.0), STONE)
	kit.box(Vector3(9.0, top + 4.6, 0), Vector3(17.8, 0.6, 16.8), TRIM)
	var hub := Vector3(8.6, top + 5.2, 0)
	kit.drum(hub, 7.6, 7.6, 1.0, TRIM, TRIM, 24)
	kit.drum(hub + Vector3.UP, 6.9, 6.9, 4.0, STONE, STONE, 24)
	for i: int in 16: ## The drum's ring of windows.
		var a := TAU * i / 16.0
		kit.box(hub + Vector3(sin(a) * 6.88, 1.9, cos(a) * 6.88), Vector3(1.1, 2.2, 0.2),
				CampusParts.DARK, rad_to_deg(a), false)
	kit.drum(hub + Vector3.UP * 5.0, 7.7, 7.7, 0.6, TRIM, TRIM, 24)
	kit.drum(hub + Vector3.UP * 5.6, 7.3, 7.1, 0.7, COPPER_DARK, COPPER_DARK, 24)
	var spring := hub + Vector3.UP * 6.2
	kit.dome(spring, 7.0, 6.2, COPPER, 24, 7)
	for i: int in 12: ## Standing ribs.
		var a := TAU * i / 12.0
		var from := spring + Vector3(sin(a) * 7.05, 0, cos(a) * 7.05)
		for k: int in range(1, 6):
			var e := PI * 0.5 * k / 5.6
			var to := spring + Vector3(sin(a) * cos(e) * 7.06, sin(e) * 6.28, cos(a) * cos(e) * 7.06)
			kit.beam(from, to, 0.22, COPPER_DARK)
			from = to
	kit.drum(spring + Vector3.UP * 6.0, 1.7, 1.7, 1.5, TRIM, TRIM, 12)
	kit.dome(spring + Vector3.UP * 7.5, 1.9, 1.1, COPPER_DARK, 12, 3)
	kit.box(spring + Vector3.UP * 8.5, Vector3(0.2, 0.9, 0.2), Color("#E8B23C"), 0.0, false)
	kit.crumb(spring + Vector3.UP * 8.6)


static func _oculus(kit: LandmarkKit, at: Vector3) -> void:
	kit.drum(at, 0.7, 0.7, 0.01, TRIM, TRIM, 12, false)
	kit.box(at, Vector3(0.12, 1.0, 1.0), CampusParts.DARK, 0.0, false)
