extends RefCounted
## Beta Theta Pi, 2120 Lincoln Way (1925, Kimball, Bailie & Cowgill): two tall
## floors of dark red-brown variegated brick with a white two-storey portico
## of four columns over an arched door with a fanlight, stone lintels upstairs
## and round-headed windows downstairs, under a grey hip roof. Plan: OSM way
## 238398080; the front looks NORTH on Lincoln Way (its two-storey portico
## platform is the outline's north bump). Looks: one chapter photograph (the
## flag and the letters on it are not drawn). The roof is not in it: its shape
## follows the National Register nomination's Georgian Revival description
## and the heights are estimates.

const NAME := "BetaThetaPi"
const AT := Vector2(761.3, 53.4)
const REPLACES: Array[String] = ["way/238398080"]
const HEIGHT := 15.8

const BRICK := Color("#74443A")
const WHITE := Color("#F0ECE2")
const STONE := Color("#D8D0BC")
const ROOF := Color("#55524D")

const FACE := 36.9 ## The north face, on Lincoln Way.
const EAVE := 10.0
const RISE := 4.5 ## The north hip end rises it over 13.5 m: 0.333 m per metre.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(761.2, 0, 54.5), Vector3(26.0, EAVE, 35.2), BRICK, "punched", 2, STONE, ROOF)
	kit.hip(Vector3(761.2, EAVE, 54.5), Vector3(35.2, RISE, 26.0), ROOF, 9.2, 90.0, 0.5)
	## Three shed dormers down the roof's north end, seen from the avenue.
	GreekHouseRecipe.shed_dormer(kit, Vector3(761.2, EAVE, 36.1), 180.0, 2.6, 2.3, 8.0, RISE / 13.5,
			WHITE, ROOF, WHITE)
	for side: float in [-1.0, 1.0]:
		GreekHouseRecipe.shed_dormer(kit, Vector3(761.2 + side * 6.5, EAVE, 36.1), 180.0, 2.2, 2.0, 7.0,
				RISE / 13.5, WHITE, ROOF, WHITE)
	## The portico and its arched door with a keystone and a fanlight bar.
	GreekHouseRecipe.portico(kit, Vector3(761.2, 0, FACE), 180.0, 9.5, 2.4, 1.4, 7.2, 4, 0.26, WHITE, WHITE)
	CampusParts.arch(kit, Vector3(761.2, 1.4, FACE - 0.02), 180.0, Vector2(2.3, 4.4), STONE, 0.07)
	CampusParts.arch(kit, Vector3(761.2, 1.4, FACE - 0.02), 180.0, Vector2(1.9, 4.0), GreekHouseRecipe.GLASS, 0.1)
	kit.box(Vector3(761.2, 3.9, FACE - 0.02), Vector3(1.9, 0.1, 0.24), WHITE, 0.0, false)
	kit.box(Vector3(761.2, 5.1, FACE - 0.02), Vector3(0.4, 0.7, 0.24), STONE, 0.0, false)
	## The side windows: stone lintels upstairs, round-headed surrounds below.
	for x: float in [753.77, 768.63, 750.06, 772.34]:
		kit.box(Vector3(x, 8.95, FACE - 0.05), Vector3(2.2, 0.3, 0.12), STONE, 0.0, false)
		CampusParts.arch(kit, Vector3(x, 0.5, FACE - 0.06), 180.0, Vector2(2.2, 3.6), STONE, 0.06)
		GreekHouseRecipe.window(kit, Vector3(x, 1.0, FACE - 0.12), 180.0, 1.6, 2.3, STONE)
	## A chimney at each end of the ridge.
	for z: float in [41.0, 68.0]:
		GreekHouseRecipe.chimney(kit, Vector3(761.2, EAVE, z), Vector2(1.3, 1.0), HEIGHT, BRICK, STONE)
	kit.crumb(Vector3(761.2, EAVE + RISE, 54.5))
