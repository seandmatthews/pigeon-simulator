extends RefCounted
## Curtiss Hall (1909), the agriculture hall closing the lawn's east side: pale
## limestone, four rows of paired windows, a four-column portico and broad steps
## looking west to Beardshear. Plan: OSM way 122268115. Heights are read off a
## photograph of the west front; the portico's 12.7 m width is the scale.

const NAME := "Curtiss"
const AT := Vector2(447.5, -377.2)
const REPLACES: Array[String] = ["way/122268115"]
const HEIGHT := 23.0

const STONE := Color("#E6D3B4")
const TRIM := Color("#F1E6CF")
const BASE := Color("#C4B192")
const ROOF := Color("#A9A79F")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO) ## World coordinates; the portico looks west.
	var top := 18.6
	kit.facade(Vector3(439.0, 0, -377.2), Vector3(22.4, top, 71.9), STONE, "punched", 4, TRIM, ROOF)
	kit.box(Vector3(439.0, 0, -377.2), Vector3(23.2, 3.4, 72.7), BASE)
	kit.box(Vector3(439.0, top - 3.4, -377.2), Vector3(23.8, 0.6, 73.3), TRIM, 0.0, false)
	kit.box(Vector3(439.0, top - 0.7, -377.2), Vector3(23.6, 0.7, 73.1), TRIM)
	for x: float in [428.1, 449.9]:
		kit.box(Vector3(x, top, -377.2), Vector3(0.5, 0.9, 71.9), TRIM)
	for z: float in [-412.9, -341.5]:
		kit.box(Vector3(439.0, top, z), Vector3(22.0, 0.9, 0.5), TRIM)
	kit.facade(Vector3(457.0, 0, -377.6), Vector3(16.4, top, 24.0), STONE, "punched", 4, TRIM, ROOF)
	kit.drum(Vector3(465.0, 0, -377.6), 11.8, 11.8, top - 0.4, STONE, ROOF, 20)
	CampusParts.portico(kit, Vector3(427.6, 0, -377.8), 270.0, 12.7, 5.4, 4.0, 12.6, 4, 0.62, 3.2,
			STONE, TRIM)
	kit.box(Vector3(425.5, 21.3, -377.8), Vector3(0.6, 1.6, 0.6), Color("#8A6A3E"), 45.0, false)
	## The glass-and-metal penthouse seen over the parapet from the lawn.
	kit.facade(Vector3(442.0, top, -398.0), Vector3(12.0, 4.4, 15.0), Color("#8FA3B0"), "ribbon", 1,
			Color("#5C6468"), Color("#A9A79F"))
	for z: float in [-360.0, -354.0]: ## Rooftop fan domes.
		kit.dome(Vector3(438.0, top, z), 0.9, 1.1, Color("#D5D9DA"), 8, 3, false)
	kit.crumb(Vector3(442.0, top + 4.4, -398.0))
