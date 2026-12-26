extends RefCounted
## Kappa Kappa Gamma, 120 Lynn Ave: three floors of red-orange brick under a
## grey hip roof, with a flat-roofed portico of four SQUARE white columns
## (not round ones: the photograph shows boards, not shafts) reached by a
## wide stair between white cheek walls, and a low brick wall on the lawn whose
## stone name panel stays blank. Plan: OSM way 1212918380; the front
## looks WEST on Lynn Avenue (the even side). Looks: one chapter photograph
## close up of the portico. The roof and heights are estimates.

const NAME := "KappaKappaGamma"
const AT := Vector2(338.4, 92.5)
const REPLACES: Array[String] = ["way/1212918380"]
const HEIGHT := 15.0

const BRICK := Color("#8E4838")
const WHITE := Color("#F2EFE6")
const ROOF := Color("#55524D")
const STONE := Color("#D2C6AE")

const FACE := 321.6 ## The west face, on the avenue.
const EAVE := 11.0
const RISE := 4.0 ## Over 10.45 m of run: the long slopes rise 0.383 m per metre.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(338.4, 0, 92.55), Vector3(33.6, EAVE, 19.9), BRICK, "punched", 3, WHITE, ROOF)
	kit.hip(Vector3(338.4, EAVE, 92.55), Vector3(33.6, RISE, 19.9), ROOF, 14.0, 0.0, 0.5)
	## A pair of shed dormers in each long slope.
	for x: float in [333.5, 343.5]:
		GreekHouseRecipe.shed_dormer(kit, Vector3(x, EAVE, 103.3), 0.0, 2.4, 2.4, 7.0,
				RISE / 10.45, WHITE, ROOF, WHITE)
		GreekHouseRecipe.shed_dormer(kit, Vector3(x, EAVE, 81.75), 180.0, 2.4, 2.4, 7.0,
				RISE / 10.45, WHITE, ROOF, WHITE)
	## The portico: square white columns, a deep entablature, a balustrade on top.
	GreekHouseRecipe.portico(kit, Vector3(FACE, 0, 92.55), 270.0, 10.5, 2.8, 1.0, 7.5, 4, 0.5, WHITE, WHITE, true)
	CampusParts.arch(kit, Vector3(FACE - 0.02, 1.0, 92.55), 270.0, Vector2(1.9, 3.1), WHITE, 0.07)
	CampusParts.arch(kit, Vector3(FACE - 0.02, 1.0, 92.55), 270.0, Vector2(1.6, 2.9), GreekHouseRecipe.GLASS, 0.1)
	## The wide stair's cheek walls, stepped down with the treads.
	var foot := Vector3(FACE, 0, 92.55)
	for side: float in [-1.0, 1.0]:
		kit.box(CampusParts.point(foot, 270.0, side * 3.0, 0, 3.2), Vector3(0.5, 1.3, 1.4), WHITE, 270.0)
		kit.box(CampusParts.point(foot, 270.0, side * 3.0, 0, 4.4), Vector3(0.5, 0.9, 1.0), WHITE, 270.0)
	## White shutters beside every window the portico leaves open.
	for y: float in [0.83, 4.5, 8.17]:
		GreekHouseRecipe.shutters(kit, Vector3(FACE, y, 92.55), 270.0, [-7.96, 7.96],
				Vector3(0.55, 2.3, 0.08), 1.28, WHITE)
	## The low wall on the lawn: brick, a blank stone panel, a stone coping.
	kit.box(Vector3(FACE - 7.4, 0, 92.55), Vector3(0.7, 1.3, 7.0), BRICK)
	kit.box(Vector3(FACE - 7.78, 0.35, 92.55), Vector3(0.08, 0.7, 5.4), STONE, 0.0, false)
	kit.box(Vector3(FACE - 7.4, 1.3, 92.55), Vector3(1.0, 0.25, 7.4), STONE)
	kit.crumb(Vector3(338.4, HEIGHT, 92.55))
