extends RefCounted
## Sigma Phi Epsilon, 228 Gray Ave (1931, Amos Emery, Tudor Revival, National
## Register 2014): a long block of red-orange variegated brick with dark
## window frames under a steep grey shingle roof and gabled dormers, a wing
## turned 45 degrees at the south-west corner, a lower buff-brick wing at the
## north-east, and a red door on Gray Avenue behind a low brick wall with a
## stone coping. Plan: OSM way 241726006; the long face looks WEST on Gray
## Avenue. Looks: one Commons photograph of that face in shade and one chapter
## photograph of the east wall in sun. The brick is red-orange in the sun (the
## spec's dark brown-red is its shade); no half-timbering shows on either face,
## so none is drawn. Heights are estimates.

const NAME := "SigmaPhiEpsilon"
const AT := Vector2(810.6, 251.3)
const REPLACES: Array[String] = ["way/241726006"]
const HEIGHT := 17.0

const BRICK := Color("#9C5E48")
const TAN := Color("#D4BE9A")
const ROOF := Color("#565A5E")
const TRIM := Color("#E4DED0")
const RED := Color("#A0342C")

const EAVE := 12.0
const RISE := 5.0 ## Over 7.0 m of run: the long slopes rise 0.714 m per metre.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The long block on Gray Avenue.
	kit.facade(Vector3(805.6, 0, 247.6), Vector3(13.0, 11.4, 27.2), BRICK, "punched", 3, TRIM, ROOF)
	kit.box(Vector3(805.6, 11.4, 247.6), Vector3(13.4, 0.6, 27.6), TRIM)
	kit.hip(Vector3(805.6, EAVE, 247.6), Vector3(27.2, RISE, 13.0), ROOF, 15.0, 90.0, 0.5)
	for z: float in [241.5, 252.5]: ## Gabled dormers on the avenue slope.
		CampusParts.dormer(kit, Vector3(800.2, 12.3, z), 270.0, Vector3(2.4, 2.4, 2.4), BRICK, ROOF, TRIM)
	CampusParts.dormer(kit, Vector3(811.0, 12.3, 247.6), 90.0, Vector3(2.4, 2.4, 2.4), BRICK, ROOF, TRIM)
	## The east wing under its own hip.
	kit.facade(Vector3(815.65, 0, 250.3), Vector3(7.3, 11.4, 8.6), BRICK, "punched", 3, TRIM, ROOF)
	kit.box(Vector3(815.65, 11.4, 250.3), Vector3(7.7, 0.6, 9.0), TRIM)
	kit.hip(Vector3(815.65, EAVE, 250.3), Vector3(7.3, 2.5, 8.6), ROOF, 0.0, 0.0, 0.4)
	## The buff-brick wing at the north-east, two floors under a low hip.
	kit.facade(Vector3(817.0, 0, 238.7), Vector3(10.0, 7.6, 9.4), TAN, "punched", 2, TRIM, ROOF)
	kit.hip(Vector3(817.0, 7.6, 238.7), Vector3(10.0, 2.6, 9.4), ROOF, 2.0, 0.0, 0.4)
	## The diagonal wing at the south-west corner: three floors in a square turned
	## 45 degrees under a pyramid, tall enough to show past the block from the avenue.
	kit.frame(Vector2(812.8, 261.6), 45.0)
	kit.facade(Vector3.ZERO, Vector3(10.0, 10.0, 10.0), BRICK, "punched", 3, TRIM, ROOF)
	kit.box(Vector3(0, 10.0, 0), Vector3(10.4, 0.6, 10.4), TRIM)
	kit.hip(Vector3(0, 10.6, 0), Vector3(10.0, 3.4, 10.0), ROOF, 0.0, 0.0, 0.5)
	kit.frame(Vector2.ZERO)
	## The entry on the avenue: a red door, a blank panel above it, a Juliet balcony,
	## and a soldier course over the ground floor.
	GreekHouseRecipe.window(kit, Vector3(799.08, 0.0, 257.5), 270.0, 1.5, 2.5, TRIM, RED)
	kit.box(Vector3(799.05, 3.0, 257.5), Vector3(0.12, 1.3, 2.0), TRIM, 0.0, false)
	kit.box(Vector3(798.5, 4.5, 257.5), Vector3(1.3, 0.2, 4.0), TRIM, 0.0, false)
	kit.beam(Vector3(797.9, 5.4, 255.6), Vector3(797.9, 5.4, 259.4), 0.07, GreekHouseRecipe.LAMP)
	for z: float in [255.6, 257.5, 259.4]:
		kit.beam(Vector3(797.9, 4.7, z), Vector3(797.9, 5.4, z), 0.07, GreekHouseRecipe.LAMP)
	kit.box(Vector3(799.05, 3.5, 247.6), Vector3(0.1, 0.4, 27.2), BRICK.darkened(0.25), 0.0, false)
	## The low brick wall along the avenue, with its stone coping.
	kit.box(Vector3(794.5, 0, 256.0), Vector3(0.45, 1.2, 12.0), BRICK)
	kit.box(Vector3(794.5, 1.2, 256.0), Vector3(0.55, 0.15, 12.2), TRIM, 0.0, false)
	kit.crumb(Vector3(805.6, HEIGHT, 247.6))
