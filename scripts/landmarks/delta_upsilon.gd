extends RefCounted
## Delta Upsilon, 117 Ash Ave (1930, French Renaissance, National Register
## 2010): buff brick under a steep red tile roof, with orange-red half-timbering
## on cream panels over the drive and the entry, an open third-floor loggia, and
## tall chimneys. Plan: OSM way 246252165; its long face looks EAST on Ash
## Avenue (odd numbers are the west side). Looks: one Commons photograph of the
## east face in low sun (left in it is south). Colours are read off it in that
## warm light and guessed for daylight; every height is an estimate from its
## proportions.

const NAME := "DeltaUpsilon"
const AT := Vector2(436.8, 83.4)
const REPLACES: Array[String] = ["way/246252165"]
const HEIGHT := 15.8

const BUFF := Color("#BEA88A")
const CREAM := Color("#F2E6C4")
const TIMBER := Color("#C4622F")
const TILE := Color("#A64F38")
const STONE := Color("#CFC6B0")

const FACE := 443.1 ## The east face, on the avenue.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The main block: three floors of buff brick with red-framed windows.
	kit.facade(Vector3(436.85, 0, 81.85), Vector3(12.5, 9.5, 21.5), BUFF, "punched", 3, Color("#7C4A38"), TILE)
	kit.box(Vector3(436.85, 8.9, 81.85), Vector3(12.7, 0.6, 21.7), CREAM) ## The cream cornice.
	kit.hip(Vector3(436.85, 9.5, 81.85), Vector3(21.5, 4.5, 12.5), TILE, 10.5, 90.0, 0.5)
	## The north wing's steep gable to the street, with an attic window.
	kit.gable(Vector3(439.6, 9.5, 78.0), Vector3(7.0, 5.5, 7.0), TILE, BUFF, 0.0, 0.5)
	GreekHouseRecipe.window(kit, Vector3(FACE + 0.02, 10.3, 78.0), 90.0, 1.0, 1.6, TIMBER)
	## The entry bay: a stone door porch, half-timbered windows above it under a
	## tile pent roof, and a timber-cheeked dormer in the roof.
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(FACE + 0.4, 0, 88.8 + side * 1.7), Vector3(0.45, 3.4, 0.45), STONE)
	kit.box(Vector3(FACE + 0.4, 3.4, 88.8), Vector3(1.6, 0.3, 4.4), STONE)
	kit.box(Vector3(FACE + 0.02, 0.2, 88.8), Vector3(0.12, 2.9, 1.6), GreekHouseRecipe.GLASS, 0.0, false)
	for i: int in 2:
		kit.box(Vector3(FACE + 0.3 + i * 0.3, 0, 88.8), Vector3(0.6, 0.2 - i * 0.1, 2.6 - i * 0.4), STONE)
	kit.box(Vector3(FACE + 0.15, 3.9, 88.8), Vector3(0.3, 2.7, 7.0), CREAM, 0.0, false)
	for z: float in [85.3, 86.7, 88.1, 89.5, 90.9, 92.3]:
		kit.box(Vector3(FACE + 0.3, 3.9, z), Vector3(0.22, 2.7, 0.2), TIMBER, 0.0, false)
	for y: float in [3.9, 6.4]:
		kit.box(Vector3(FACE + 0.3, y, 88.8), Vector3(0.22, 0.25, 7.0), TIMBER, 0.0, false)
	for z: float in [86.0, 88.8, 91.6]:
		GreekHouseRecipe.window(kit, Vector3(FACE + 0.3, 4.25, z), 90.0, 1.1, 2.0, TIMBER)
	kit.hull(Vector3(FACE, 6.65, 88.8),
			[Vector3(-3.6, 0, 0), Vector3(3.6, 0, 0), Vector3(3.6, 0, 0.8), Vector3(-3.6, 0, 0.8)],
			[Vector3(-3.6, 1.0, 0), Vector3(3.6, 1.0, 0), Vector3(3.6, 0.15, 0.8), Vector3(-3.6, 0.15, 0.8)],
			TILE, TILE, 90.0, false)
	## The second floor above the pent roof: one tall window, then the dormer.
	kit.box(Vector3(FACE + 0.05, 6.9, 88.8), Vector3(0.1, 2.4, 7.6), BUFF, 0.0, false)
	GreekHouseRecipe.window(kit, Vector3(FACE + 0.1, 7.3, 88.8), 90.0, 1.1, 1.6, TIMBER)
	CampusParts.dormer(kit, Vector3(442.0, 9.3, 88.8), 90.0, Vector3(2.6, 2.4, 2.4), TIMBER, TILE, TIMBER)
	## The south bay: timber posts over the drive under a half-timbered floor and an open loggia
	## of three arched openings, under its own hipped tile roof.
	for x: float in [432.4, 442.5]:
		for z: float in [93.3, 98.1]:
			kit.box(Vector3(x, 0, z), Vector3(0.8, 3.4, 0.8), TIMBER)
	kit.box(Vector3(437.45, 3.4, 95.7), Vector3(11.3, 0.4, 6.2), TIMBER)
	kit.box(Vector3(FACE + 0.05, 3.8, 95.7), Vector3(0.2, 3.0, 6.2), CREAM, 0.0, false)
	for z: float in [92.7, 94.75, 96.65, 98.7]:
		kit.box(Vector3(FACE + 0.2, 3.8, z), Vector3(0.22, 3.0, 0.22), TIMBER, 0.0, false)
	for y: float in [3.8, 6.55]:
		kit.box(Vector3(FACE + 0.2, y, 95.7), Vector3(0.22, 0.25, 6.2), TIMBER, 0.0, false)
	for z: float in [93.7, 97.7]:
		GreekHouseRecipe.window(kit, Vector3(FACE + 0.2, 4.1, z), 90.0, 1.4, 2.2, TIMBER)
	kit.box(Vector3(FACE + 0.1, 6.8, 95.7), Vector3(0.25, 2.7, 6.2), CREAM, 0.0, false)
	kit.box(Vector3(FACE + 0.2, 9.25, 95.7), Vector3(0.22, 0.25, 6.2), TIMBER, 0.0, false)
	for z: float in [92.7, 94.72, 96.68, 98.7]:
		kit.box(Vector3(FACE + 0.2, 6.8, z), Vector3(0.22, 2.6, 0.22), TIMBER, 0.0, false)
	for z: float in [93.75, 95.7, 97.65]:
		CampusParts.arch(kit, Vector3(FACE + 0.23, 7.0, z), 90.0, Vector2(1.35, 2.1), GreekHouseRecipe.GLASS, 0.06)
	kit.box(Vector3(437.45, 9.5, 95.7), Vector3(11.3, 0.6, 6.4), CREAM)
	kit.hip(Vector3(437.45, 10.1, 95.7), Vector3(11.3, 3.4, 6.2), TILE, 4.0, 0.0, 0.5)
	kit.box(Vector3(437.45, 3.8, 98.95), Vector3(10.7, 3.0, 0.2), CREAM, 0.0, false) ## The south gable's panels.
	for x: float in [433.0, 437.45, 441.9]:
		kit.box(Vector3(x, 3.8, 99.0), Vector3(0.22, 3.0, 0.22), TIMBER, 0.0, false)
	## The north porch: a two-floor half-timbered room under its own tile hip.
	kit.box(Vector3(439.2, 0, 69.5), Vector3(5.0, 0.5, 3.2), STONE)
	for x: float in [437.0, 441.4]:
		for z: float in [68.2, 70.8]:
			kit.box(Vector3(x, 0.5, z), Vector3(0.3, 6.5, 0.3), TIMBER)
	kit.box(Vector3(441.45, 3.6, 69.5), Vector3(0.2, 2.6, 3.0), CREAM, 0.0, false)
	kit.box(Vector3(441.45, 3.6, 69.5), Vector3(0.24, 2.6, 0.2), TIMBER, 0.0, false)
	kit.hip(Vector3(439.2, 7.0, 69.5), Vector3(5.4, 2.4, 3.6), TILE, 1.8, 0.0, 0.4)
	## Two tall buff chimneys with stone caps.
	GreekHouseRecipe.chimney(kit, Vector3(437.3, 9.0, 88.3), Vector2(1.2, 1.0), HEIGHT, BUFF, STONE)
	GreekHouseRecipe.chimney(kit, Vector3(438.5, 9.0, 77.5), Vector2(1.2, 1.0), HEIGHT, BUFF, STONE)
	kit.crumb(Vector3(436.85, 14.0, 85.3))
