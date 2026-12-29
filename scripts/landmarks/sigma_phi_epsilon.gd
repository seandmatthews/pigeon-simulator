extends RefCounted
## Sigma Phi Epsilon, 228 Gray Ave (1931, Amos Emery, Tudor Revival, National
## Register 2014): a long, low block of dark brown-red brick with dark window
## frames under a steep, plainly gabled grey roof, gabled dormers, a wing
## turned 45 degrees at the south-east corner, and a red door on Gray Avenue
## behind a low brick wall with a stone coping. Plan: OSM way 241726006; the
## long face looks WEST on Gray Avenue. Looks: one Commons photograph of that
## face in shade and one chapter photograph of the east wall in sun; the brick
## here sits between the two. No half-timbering shows on either face, so none
## is drawn. Heights are estimates from the first photograph.

const NAME := "SigmaPhiEpsilon"
const AT := Vector2(810.6, 251.3)
const REPLACES: Array[String] = ["way/241726006"]
const HEIGHT := 15.6 ## The chimney.

const BRICK := Color("#80503F")
const ROOF := Color("#61656A")
const FRAME := Color("#5C6468") ## The steel windows and their surrounds.
const TRIM := Color("#E4DED0")
const RED := Color("#B2382E")

const EAVE := 8.4
const RIDGE := 14.2


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The long block on Gray Avenue, gabled at both ends.
	kit.facade(Vector3(805.6, 0, 247.6), Vector3(13.0, EAVE, 27.2), BRICK, "punched", 2, FRAME, ROOF)
	kit.gable(Vector3(805.6, EAVE, 247.6), Vector3(27.2, RIDGE - EAVE, 13.0), ROOF, BRICK, 90.0, 0.35)
	for z: float in [238.6, 245.4, 252.2]: ## Gabled dormers on the avenue slope.
		CampusParts.dormer(kit, Vector3(801.6, 9.2, z), 270.0, Vector3(2.0, 2.0, 3.0), BRICK, ROOF, FRAME)
	CampusParts.dormer(kit, Vector3(809.6, 9.2, 241.0), 90.0, Vector3(2.0, 2.0, 3.0), BRICK, ROOF, FRAME)
	GreekHouseRecipe.chimney(kit, Vector3(804.6, 11.0, 259.0), Vector2(1.2, 1.6), HEIGHT, BRICK, TRIM)
	## The east wing, its gable to the back court.
	kit.facade(Vector3(815.65, 0, 250.3), Vector3(7.3, EAVE, 8.6), BRICK, "punched", 2, FRAME, ROOF)
	kit.gable(Vector3(813.6, EAVE, 250.3), Vector3(11.4, 4.4, 8.6), ROOF, BRICK, 0.0, 0.3)
	## The lower wing at the north-east.
	kit.facade(Vector3(817.0, 0, 238.7), Vector3(10.0, 5.6, 9.4), BRICK, "punched", 1, FRAME, ROOF)
	kit.gable(Vector3(817.0, 5.6, 238.7), Vector3(10.0, 3.8, 9.4), ROOF, BRICK, 0.0, 0.3)
	## The diagonal wing at the south-east: a square turned 45 degrees under a pyramid.
	kit.frame(Vector2(812.8, 261.6), 45.0)
	kit.facade(Vector3.ZERO, Vector3(10.0, EAVE, 10.0), BRICK, "punched", 2, FRAME, ROOF)
	kit.hip(Vector3(0, EAVE, 0), Vector3(10.0, 4.4, 10.0), ROOF, 0.0, 0.0, 0.4)
	kit.frame(Vector2.ZERO)
	## The entry on the avenue: a red door, a blank panel above it and a Juliet balcony.
	kit.facade(Vector3(799.08, 0, 257.3), Vector3(0.1, EAVE - 0.1, 6.4), BRICK, "none", 2, FRAME, ROOF)
	GreekHouseRecipe.window(kit, Vector3(799.0, 0.0, 257.5), 270.0, 1.5, 2.5, TRIM, RED)
	GreekHouseRecipe.window(kit, Vector3(799.0, 4.7, 257.5), 270.0, 1.8, 2.5, FRAME) ## Onto the balcony.
	kit.box(Vector3(799.0, 3.0, 257.5), Vector3(0.12, 1.3, 2.0), TRIM, 0.0, false)
	kit.box(Vector3(798.5, 4.5, 257.5), Vector3(1.3, 0.2, 4.0), TRIM, 0.0, false)
	kit.beam(Vector3(797.9, 5.4, 255.6), Vector3(797.9, 5.4, 259.4), 0.07, GreekHouseRecipe.LAMP)
	for z: float in [255.6, 257.5, 259.4]:
		kit.beam(Vector3(797.9, 4.7, z), Vector3(797.9, 5.4, z), 0.07, GreekHouseRecipe.LAMP)
	## The low brick wall along the avenue, with its stone coping.
	kit.box(Vector3(794.5, 0, 256.0), Vector3(0.45, 1.2, 12.0), BRICK)
	kit.box(Vector3(794.5, 1.2, 256.0), Vector3(0.55, 0.15, 12.2), TRIM, 0.0, false)
	kit.crumb(Vector3(805.6, RIDGE, 247.6))
