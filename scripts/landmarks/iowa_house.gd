extends RefCounted
## Iowa House (the old Sigma Sigma-Delta Chi house, 1924, Craftsman-Tudor,
## National Register 2008): dark red-brown variegated brick under grey
## shingles, three steep gables to the street with cream bargeboards, a broad
## hipped porch on brick piers with two small front gables, and a
## porte-cochere on the north side. Plan: OSM way 919933057; the gabled front
## looks EAST on Hayward Avenue (odd numbers are the west side), with Knapp
## Street to the north, as the Commons photograph shows (the street at its
## right). Colours are read off that photograph; heights are estimates.

const NAME := "IowaHouse"
const AT := Vector2(-161.7, 441.2)
const REPLACES: Array[String] = ["way/919933057"]
const HEIGHT := 15.3

const BRICK := Color("#7A4A3C")
const CREAM := Color("#EEE8D8")
const ROOF := Color("#7E7E78")
const STONE := Color("#D9D2C0")

const EAVE := 8.5
const OVER := 0.5 ## Every roof's overhang; the gable faces and bargeboards sit at its edge.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(-162.6, 0, 442.05), Vector3(18.8, EAVE, 13.7), BRICK, "punched", 2, CREAM, ROOF)
	kit.hip(Vector3(-162.6, EAVE, 442.05), Vector3(18.8, 5.0, 13.7), ROOF, 8.0, 0.0, OVER)
	## The north gable: its wing projects a little past the face, a window in its attic.
	kit.facade(Vector3(-152.3, 0, 437.6), Vector3(1.8, EAVE, 4.8), BRICK, "punched", 2, CREAM, ROOF)
	_gable(kit, Vector3(-155.7, EAVE, 437.6), Vector3(9.0, 5.0, 4.8), -151.4, 9.6)
	## The south gable, flush with the face.
	_gable(kit, Vector3(-157.8, EAVE, 446.75), Vector3(9.2, 5.0, 4.3), -153.2, 9.6)
	## The taller centre gable, set back over the porch.
	_gable(kit, Vector3(-160.6, EAVE, 442.4), Vector3(10.0, 6.5, 4.0), -155.6, 10.4)
	## The north side: a gabled bay beside the porte-cochere on two brick piers.
	kit.facade(Vector3(-158.0, 0, 433.25), Vector3(4.8, EAVE, 4.1), BRICK, "punched", 2, CREAM, ROOF)
	kit.gable(Vector3(-158.0, EAVE, 433.25), Vector3(4.1, 2.5, 4.8), ROOF, BRICK, 90.0, 0.4)
	GreekHouseRecipe.bargeboards(kit, Vector3(-158.0, EAVE, 430.8), 180.0, 4.8, 2.5, CREAM)
	for x: float in [-166.5, -160.8]:
		kit.box(Vector3(x, 0, 431.6), Vector3(0.8, 3.2, 0.8), BRICK)
	kit.gable(Vector3(-163.65, 3.2, 433.2), Vector3(4.0, 2.0, 6.5), ROOF, BRICK, 90.0, 0.4)
	GreekHouseRecipe.bargeboards(kit, Vector3(-163.65, 3.2, 430.8), 180.0, 6.5, 2.0, CREAM)
	## The one-floor sunroom at the south-west.
	kit.facade(Vector3(-163.3, 0, 450.05), Vector3(7.2, 3.6, 2.3), BRICK, "few", 1, CREAM, ROOF)
	kit.hip(Vector3(-163.3, 3.6, 450.05), Vector3(7.2, 1.2, 2.3), ROOF, 3.0, 0.0, 0.3)
	## The porch: a stone deck on brick piers under a hipped roof, with two small
	## front gables, one over the arched entry with its round window.
	kit.box(Vector3(-152.0, 0, 443.0), Vector3(3.4, 0.4, 9.0), STONE)
	for z: float in [439.3, 443.0, 446.7]:
		kit.box(Vector3(-150.9, 0.4, z), Vector3(0.6, 3.2, 0.6), BRICK)
	kit.hip(Vector3(-153.0, 3.6, 443.0), Vector3(3.2, 1.8, 9.0), ROOF, 1.2, 0.0, 0.4)
	for z: float in [440.8, 444.8]:
		kit.gable(Vector3(-152.6, 3.6, z), Vector3(3.4, 3.2, 2.4), ROOF, BRICK, 0.0, 0.3)
		GreekHouseRecipe.bargeboards(kit, Vector3(-150.6, 3.6, z), 90.0, 2.4, 3.2, CREAM)
	GreekHouseRecipe.disc(kit, Vector3(-150.58, 5.6, 444.8), 90.0, 0.3, CREAM)
	CampusParts.arch(kit, Vector3(-153.18, 0.4, 444.8), 90.0, Vector2(1.6, 2.8), CREAM, 0.07)
	CampusParts.arch(kit, Vector3(-153.18, 0.4, 444.8), 90.0, Vector2(1.3, 2.5), GreekHouseRecipe.GLASS, 0.1)
	GreekHouseRecipe.chimney(kit, Vector3(-159.5, EAVE, 437.6), Vector2(1.2, 1.0), HEIGHT, BRICK, STONE)
	kit.crumb(Vector3(-158.5, EAVE + 5.0, 446.75)) ## The south gable's ridge, clear of the taller centre gable.


## One street-facing gable with its cream bargeboards and an attic window.
## `face` is the x of the wall it stands over; the gable face sits `OVER` past it.
static func _gable(kit: LandmarkKit, base: Vector3, size: Vector3, face: float, sill: float) -> void:
	kit.gable(base, size, ROOF, BRICK, 0.0, OVER)
	GreekHouseRecipe.bargeboards(kit, Vector3(face + OVER, base.y, base.z), 90.0, size.z, size.y, CREAM)
	GreekHouseRecipe.window(kit, Vector3(face + OVER + 0.02, sill, base.z), 90.0, 1.0, 1.5, CREAM)
