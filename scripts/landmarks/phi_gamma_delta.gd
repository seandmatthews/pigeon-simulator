extends RefCounted
## Phi Gamma Delta, 325 Ash Ave: a symmetric Colonial Revival house of red
## brick with white shutters, four gabled dormers in white cheeks, and a
## two-storey portico of four columns under a frieze, with a balustraded
## balcony across its front. Plan: OSM way 246252169; the front looks EAST on
## Ash Avenue. Looks: one chapter photograph in daylight (the name on the
## frieze is left blank here). Heights are estimates from its proportions.

const NAME := "PhiGammaDelta"
const AT := Vector2(436.4, 375.0)
const REPLACES: Array[String] = ["way/246252169"]
const HEIGHT := 14.5

const BRICK := Color("#94503F")
const WHITE := Color("#EFECE4")
const ROOF := Color("#6B6158")
const STONE := Color("#D8D2C4")

const FACE := 447.6 ## The east face, on the avenue.
const EAVE := 9.0
const RISE := 5.5 ## Over 11.1 m of run: the east slope rises 0.495 m per metre.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(437.0, 0, 376.45), Vector3(21.2, EAVE, 17.7), BRICK, "punched", 2, WHITE, ROOF)
	kit.hip(Vector3(437.0, EAVE, 376.45), Vector3(17.7, RISE, 21.2), ROOF, 7.0, 90.0, 0.5)
	## Four gabled dormers in white cheeks along the street slope.
	for z: float in [370.0, 374.3, 378.6, 382.9]:
		CampusParts.dormer(kit, Vector3(446.6, 9.2, z), 90.0, Vector3(2.4, 2.8, 2.6), WHITE, ROOF, WHITE)
	## The portico: two storeys of columns, a frieze, and the balcony rail under the eave.
	GreekHouseRecipe.portico(kit, Vector3(FACE, 0, 376.45), 90.0, 8.0, 2.6, 1.2, 5.6, 4, 0.24, WHITE, WHITE)
	kit.box(Vector3(450.48, 7.0, 376.45), Vector3(0.06, 0.45, 6.8), Color("#D2CEC2"), 0.0, false) ## The blank frieze.
	CampusParts.arch(kit, Vector3(FACE + 0.02, 1.2, 376.45), 90.0, Vector2(2.0, 3.5), WHITE, 0.07)
	CampusParts.arch(kit, Vector3(FACE + 0.02, 1.2, 376.45), 90.0, Vector2(1.7, 3.3), GreekHouseRecipe.GLASS, 0.1)
	kit.box(Vector3(FACE + 0.02, 3.5, 376.45), Vector3(0.24, 0.1, 1.7), WHITE, 0.0, false) ## The transom over the door.
	for y: float in [1.28, 5.78]:
		GreekHouseRecipe.shutters(kit, Vector3(FACE, y, 376.45), 90.0, [-6.04, 6.04],
				Vector3(0.55, 2.3, 0.08), 1.28, WHITE)
	## The rear wing to the north, under its own gable.
	kit.facade(Vector3(438.6, 0, 365.55), Vector3(6.0, 7.5, 4.1), BRICK, "punched", 2, WHITE, ROOF)
	kit.gable(Vector3(438.6, 7.5, 365.55), Vector3(4.1, 1.8, 6.0), ROOF, BRICK, 90.0, 0.4)
	## The south porch: a stone deck, white posts and a flat white roof.
	kit.box(Vector3(431.3, 0, 385.1), Vector3(9.2, 0.5, 2.8), STONE)
	for x: float in [427.2, 430.0, 432.6, 435.4]:
		kit.box(Vector3(x, 0.5, 386.2), Vector3(0.25, 3.1, 0.25), WHITE, 0.0, false)
	kit.box(Vector3(431.3, 3.6, 385.1), Vector3(9.4, 0.3, 3.0), WHITE)
	kit.crumb(Vector3(437.0, HEIGHT, 376.45))
