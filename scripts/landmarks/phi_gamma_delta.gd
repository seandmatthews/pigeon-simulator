extends RefCounted
## Phi Gamma Delta, 325 Ash Ave: a symmetric Colonial Revival house, two
## floors of dark red brick with white shutters under a long side-gabled brown
## roof, four tall gabled dormers in white boards, and a ONE-storey white porch
## on slim columns with a railed balcony on top. Plan: OSM way 246252169; the
## front looks EAST on Ash Avenue. Looks: one chapter photograph in daylight
## (the name on the frieze is left blank here). Heights are estimates from its
## proportions; the back of the house is not in the photograph.

const NAME := "PhiGammaDelta"
const AT := Vector2(436.4, 375.0)
const REPLACES: Array[String] = ["way/246252169"]
const HEIGHT := 13.3 ## The chimney.

const BRICK := Color("#8A4A3A")
const WHITE := Color("#F2EFE8")
const ROOF := Color("#7A665A")
const STONE := Color("#D8D2C4")

const FACE := 447.6 ## The east face, on the avenue.
const MID := 376.45 ## The middle of that face.
const EAVE := 7.6
const RIDGE := 12.4


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The front block, its ridge parallel to the avenue, and the plainer back.
	kit.facade(Vector3(441.6, 0, MID), Vector3(12.0, EAVE, 17.7), BRICK, "punched", 2, WHITE, ROOF)
	kit.gable(Vector3(441.6, EAVE, MID), Vector3(17.7, RIDGE - EAVE, 12.0), ROOF, BRICK, 90.0, 0.5)
	kit.facade(Vector3(431.0, 0, MID), Vector3(9.2, EAVE - 0.6, 17.7), BRICK, "punched", 2, WHITE, ROOF)
	kit.hip(Vector3(431.0, EAVE - 0.6, MID), Vector3(17.7, 2.6, 9.2), ROOF, 9.0, 90.0, 0.4)
	kit.box(Vector3(FACE + 0.2, EAVE - 0.45, MID), Vector3(0.6, 0.45, 18.7), WHITE, 0.0, false) ## The bracketed cornice.
	## The street front is laid out by hand: two shuttered windows each side of
	## the porch on both floors, and a triple window over the balcony.
	kit.facade(Vector3(FACE + 0.02, 0, MID), Vector3(0.1, EAVE - 0.1, 17.7), BRICK, "none", 2, WHITE, ROOF)
	for y: float in [1.75, 4.95]:
		for dz: float in [-7.2, -4.5, 4.5, 7.2]:
			GreekHouseRecipe.window(kit, Vector3(FACE + 0.1, y, MID + dz), 90.0, 1.2, 2.0, WHITE)
		GreekHouseRecipe.shutters(kit, Vector3(FACE + 0.08, y, MID), 90.0, [-7.2, -4.5, 4.5, 7.2],
				Vector3(0.55, 2.0, 0.08), 0.92, WHITE)
	for dz: float in [-1.0, 0.0, 1.0]:
		GreekHouseRecipe.window(kit, Vector3(FACE + 0.1, 5.1, MID + dz), 90.0, 1.0, 1.85, WHITE)
	GreekHouseRecipe.shutters(kit, Vector3(FACE + 0.08, 5.1, MID), 90.0, [0.0],
			Vector3(0.55, 1.85, 0.08), 1.82, WHITE)
	## Four gabled dormers in white boards, their peaks near the ridge.
	for dz: float in [-5.85, -1.95, 1.95, 5.85]:
		CampusParts.dormer(kit, Vector3(445.0, 8.5, MID + dz), 90.0, Vector3(1.9, 2.5, 3.0), WHITE, ROOF, WHITE)
	## The porch: a pair of columns in front, a pair by the wall, a frieze and the balcony rail.
	GreekHouseRecipe.portico(kit, Vector3(FACE, 0, MID), 90.0, 6.6, 2.6, 1.0, 3.0, 2, 0.24, WHITE, WHITE)
	for side: float in [-1.0, 1.0]:
		kit.drum(Vector3(FACE + 0.5, 1.0, MID + side * 2.92), 0.22, 0.2, 3.0, WHITE, WHITE, 10, false)
	kit.box(Vector3(450.48, 4.2, MID), Vector3(0.06, 0.45, 5.4), Color("#DEDACE"), 0.0, false) ## The blank frieze.
	CampusParts.arch(kit, Vector3(FACE + 0.08, 1.0, MID), 90.0, Vector2(2.9, 2.75), WHITE, 0.07)
	CampusParts.arch(kit, Vector3(FACE + 0.08, 1.0, MID), 90.0, Vector2(2.6, 2.6), GreekHouseRecipe.GLASS, 0.1)
	kit.box(Vector3(FACE + 0.16, 1.0, MID), Vector3(0.1, 2.1, 1.2), WHITE, 0.0, false) ## The door under its fanlight.
	GreekHouseRecipe.chimney(kit, Vector3(439.6, 9.0, MID + 7.0), Vector2(0.9, 1.2), HEIGHT, BRICK, STONE)
	## The rear wing to the north, under its own gable.
	kit.facade(Vector3(438.6, 0, 365.55), Vector3(6.0, 6.2, 4.1), BRICK, "punched", 2, WHITE, ROOF)
	kit.gable(Vector3(438.6, 6.2, 365.55), Vector3(4.1, 1.8, 6.0), ROOF, BRICK, 90.0, 0.4)
	## The south porch: a stone deck, white posts and a flat white roof.
	kit.box(Vector3(431.3, 0, 385.1), Vector3(9.2, 0.5, 2.8), STONE)
	for x: float in [427.2, 430.0, 432.6, 435.4]:
		kit.box(Vector3(x, 0.5, 386.2), Vector3(0.25, 3.1, 0.25), WHITE, 0.0, false)
	kit.box(Vector3(431.3, 3.6, 385.1), Vector3(9.4, 0.3, 3.0), WHITE)
	kit.crumb(Vector3(441.6, RIDGE, MID))
