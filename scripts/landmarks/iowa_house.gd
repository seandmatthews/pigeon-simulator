extends RefCounted
## Iowa House (the old Sigma Sigma-Delta Chi house, 1924, Craftsman-Tudor,
## National Register 2008), on the corner of Hayward Avenue and Knapp Street:
## dark brown brick under a sweeping grey roof, a hipped peak at the corner
## between TWO broad gables, one to each street, with deep cream bargeboards
## and a row of four windows in each. A porch wraps the corner between two
## small brick entries whose stepped gables carry cream copings. Plan: OSM way
## 919933057; Hayward is EAST and Knapp NORTH, as in the one Commons
## photograph, taken from that corner. The other two sides are not in it.
## Heights are estimates from its proportions.

const NAME := "IowaHouse"
const AT := Vector2(-161.7, 441.2)
const REPLACES: Array[String] = ["way/919933057"]
const HEIGHT := 15.3

const BRICK := Color("#75493C")
const CREAM := Color("#F2EEE2")
const ROOF := Color("#85847C")
const STONE := Color("#D9D2C0")

const EAVE := 6.8
const RISE := 6.6 ## Of the two broad gables.
const WIDE := 9.4 ## Across each of them.
const OVER := 0.5 ## Every roof's overhang; the gable faces sit at its edge.
const EAST := -153.2 ## The face on Hayward.
const NORTH := 435.3 ## The face on Knapp.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(-162.6, 0, 442.1), Vector3(18.8, EAVE, 13.6), BRICK, "punched", 2, CREAM, ROOF)
	kit.hip(Vector3(-162.6, EAVE, 442.1), Vector3(18.8, 7.2, 13.6), ROOF, 6.5, 0.0, OVER)
	## The broad gable to each street, clear of the corner between them.
	kit.gable(Vector3(-158.2, EAVE, 444.1), Vector3(10.0, RISE, WIDE), ROOF, BRICK, 0.0, OVER)
	_gable_front(kit, Vector3(EAST + OVER, EAVE, 444.1), 90.0)
	kit.gable(Vector3(-163.2, EAVE, 439.9), Vector3(9.2, RISE, WIDE), ROOF, BRICK, 90.0, OVER)
	_gable_front(kit, Vector3(-163.2, EAVE, NORTH - OVER), 180.0)
	GreekHouseRecipe.chimney(kit, Vector3(-160.4, EAVE + 3.0, 446.6), Vector2(1.3, 1.1), HEIGHT, BRICK, STONE)
	## The one-floor sunroom at the south-west.
	kit.facade(Vector3(-163.5, 0, 450.05), Vector3(6.8, 3.4, 2.3), BRICK, "few", 1, CREAM, ROOF)
	kit.hip(Vector3(-163.5, 3.4, 450.05), Vector3(6.8, 1.2, 2.3), ROOF, 3.0, 0.0, 0.3)
	## The porch round the corner: a low brick wall, a pier, and one hipped roof
	## that dies into both faces.
	kit.box(Vector3(-154.2, 0, 436.4), Vector3(6.8, 0.4, 7.0), STONE)
	kit.box(Vector3(-151.0, 0.4, 436.0), Vector3(0.4, 0.8, 6.0), BRICK, 0.0, false)
	kit.box(Vector3(-154.0, 0.4, 433.1), Vector3(6.0, 0.8, 0.4), BRICK, 0.0, false)
	kit.box(Vector3(-151.0, 0, 433.1), Vector3(0.7, 3.2, 0.7), BRICK)
	kit.hip(Vector3(-154.2, 3.2, 436.4), Vector3(6.8, 2.6, 7.0), ROOF.darkened(0.12), 0.0, 0.0, 0.3)
	## The two entries, one to each street.
	_entry(kit, Vector3(EAST + 3.1, 0, 440.9), 90.0, 1.5)
	GreekHouseRecipe.disc(kit, Vector3(EAST + 3.12, 4.7, 440.9), 90.0, 0.32, CREAM)
	_entry(kit, Vector3(-158.4, 0, NORTH - 4.0), 180.0, 2.1)
	kit.crumb(Vector3(-158.2, EAVE + RISE, 444.1)) ## The east gable's ridge.


## What a broad gable shows the street: bargeboards, a row of four windows and
## a small one in the peak. `at` is the middle of the gable's foot on its face.
static func _gable_front(kit: LandmarkKit, at: Vector3, facing: float) -> void:
	GreekHouseRecipe.bargeboards(kit, at, facing, WIDE + OVER, RISE, CREAM)
	kit.box(CampusParts.point(at, facing, 0, 0.4, 0.03), Vector3(5.0, 1.8, 0.1), CREAM, facing, false)
	for dx: float in [-1.8, -0.6, 0.6, 1.8]:
		GreekHouseRecipe.window(kit, CampusParts.point(at, facing, dx, 0.45, 0.06), facing, 1.15, 1.7, CREAM)
	GreekHouseRecipe.window(kit, CampusParts.point(at, facing, 0, 3.4, 0.04), facing, 1.1, 1.4, CREAM)


## A small brick entry on a street front: an arch `span` wide under a gable
## whose cream coping steps up at the peak. `at` is the middle of its front's foot.
static func _entry(kit: LandmarkKit, at: Vector3, facing: float, span: float) -> void:
	kit.box(CampusParts.point(at, facing, 0, 0, -1.7), Vector3(3.6, 3.4, 3.4), BRICK, facing)
	kit.gable(CampusParts.point(at, facing, 0, 3.4, -1.7), Vector3(3.4, 2.5, 3.6), ROOF.darkened(0.12), BRICK,
			facing + 90.0, 0.0)
	for side: float in [-1.0, 1.0]:
		kit.beam(CampusParts.point(at, facing, side * 1.9, 3.4, -0.1),
				CampusParts.point(at, facing, side * 0.25, 5.9, -0.1), 0.36, CREAM)
		kit.box(CampusParts.point(at, facing, side * 1.85, 1.3, 0.05), Vector3(0.6, 0.7, 0.5), CREAM, facing, false)
	kit.box(CampusParts.point(at, facing, 0, 5.8, -0.1), Vector3(0.8, 0.45, 0.4), CREAM, facing, false)
	CampusParts.arch(kit, CampusParts.point(at, facing, 0, 0.2, 0.02), facing, Vector2(span, 2.9),
			GreekHouseRecipe.GLASS, 0.06)
	kit.box(CampusParts.point(at, facing, 0, 3.05, 0.05), Vector3(0.35, 0.5, 0.14), CREAM, facing, false)
