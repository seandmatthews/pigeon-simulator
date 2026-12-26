extends RefCounted
## The Colonials Club (Theta Delta Chi), 217 Ash Ave (1910, Proudfoot & Bird,
## Colonial Revival, National Register 2012): five bays of red-orange brick
## with white shutters under a grey mansard, and a giant two-storey portico of
## four columns whose entablature carries a balustraded balcony. Plan: OSM way
## 246252171; the front looks EAST on Ash Avenue. Looks: one Commons
## photograph in afternoon sun and one chapter photograph at dusk. The roof is
## a steep shingle face to a flat deck (the spec's "low hip, 25 degrees" does
## not match either photograph). Heights are estimates from the photographs.

const NAME := "ColonialsClub"
const AT := Vector2(434.2, 191.2)
const REPLACES: Array[String] = ["way/246252171"]
const HEIGHT := 12.0

const BRICK := Color("#AB5836")
const WHITE := Color("#F0EAD8")
const ROOF := Color("#7A7B74")
const STONE := Color("#D9D2BE")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(432.9, 0, 191.2), Vector3(17.6, 8.5, 16.6), BRICK, "punched", 2, WHITE, ROOF)
	## The mansard: a steep shingle face rising to a flat deck.
	kit.hip(Vector3(432.9, 8.5, 191.2), Vector3(17.6, 3.5, 16.6), ROOF, 13.2, 0.0, 0.5, 12.2)
	for side: float in [-1.0, 1.0]: ## A shed dormer each side of the balcony.
		GreekHouseRecipe.shed_dormer(kit, Vector3(442.4, 8.5, 191.2 + side * 5.4), 90.0, 2.2, 2.2, 2.6,
				3.5 / 2.7, WHITE, ROOF, WHITE)
	## The portico: a brick-faced platform, four columns, the entablature and its balcony.
	GreekHouseRecipe.portico(kit, Vector3(441.7, 0, 191.2), 90.0, 7.7, 2.6, 1.4, 6.4, 4, 0.27, WHITE, WHITE)
	kit.box(Vector3(443.05, 0, 191.2), Vector3(2.7, 1.25, 8.1), BRICK, 0.0, false) ## Brick under the porch floor.
	CampusParts.arch(kit, Vector3(441.72, 1.4, 191.2), 90.0, Vector2(2.2, 3.3), WHITE, 0.07)
	CampusParts.arch(kit, Vector3(441.72, 1.4, 191.2), 90.0, Vector2(1.8, 3.0), GreekHouseRecipe.GLASS, 0.1)
	## White shutters either side of the outer windows, both floors.
	for y: float in [1.3, 5.55]:
		GreekHouseRecipe.shutters(kit, Vector3(441.7, y, 191.2), 90.0, [-6.23, 6.23],
				Vector3(0.55, 2.3, 0.08), 1.28, WHITE)
	## The chapter's brick entrance pier on the avenue, with a blank panel.
	kit.box(Vector3(452.4, 0, 198.6), Vector3(1.6, 1.5, 0.5), BRICK)
	kit.box(Vector3(452.4, 1.5, 198.6), Vector3(1.8, 0.15, 0.7), STONE, 0.0, false)
	kit.box(Vector3(452.4, 0.4, 198.33), Vector3(1.1, 0.7, 0.08), WHITE, 0.0, false)
	kit.crumb(Vector3(432.9, HEIGHT, 191.2))
