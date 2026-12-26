extends RefCounted
## Alpha Gamma Rho, on the Greek Triangle drive: three floors of red-brown
## brick under a dark hip roof with five shed dormers, a central gabled
## pavilion with a two-storey portico of square white columns and a black
## balcony rail, a taller cross-gabled wing at the north end with three white
## arched doors, and white blocks on the lawn. Plan: OSM way 241725994 — a
## block on the map's grid with a wing running diagonally south-west. The
## drive (OSM way 845848082) runs along that wing's south-east face, and the
## chapter photograph is taken from the lawn east of it in low sun, so: the
## dormered block is the diagonal wing, the pavilion sits at the corner
## facing the drive, the wing is the north end. The spec left this open.
## Heights are estimates from the photograph; the lawn letters are blank.

const NAME := "AlphaGammaRho"
const AT := Vector2(645.3, 180.7)
const REPLACES: Array[String] = ["way/241725994"]
const HEIGHT := 17.5

const BRICK := Color("#8E4E3E")
const WHITE := Color("#F2F0EA")
const ROOF := Color("#4A4C50")
const BLACK := Color("#2A2A2A")
const STONE := Color("#D9D2BE")

const EAVE := 11.0
const OVER := 0.5 ## Every roof's overhang; the bargeboards ride its edge.
## The diagonal wing's frame: its long axis runs north-east (49.76 degrees),
## its front face looks south-east on the drive.
const WING := Vector2(642.33, 188.36)
const WING_YAW := 49.76
const WING_RISE := 4.0 ## Over 7.6 m of run: the front slope rises 0.526 m per metre.


static func build(kit: LandmarkKit) -> void:
	_build_wing(kit)
	kit.frame(Vector2.ZERO)
	## The north wing: the tallest gable, three white arched doors, a chimney on its ridge.
	kit.facade(Vector3(649.15, 0, 163.0), Vector3(14.9, EAVE, 10.0), BRICK, "punched", 3, WHITE, ROOF)
	kit.gable(Vector3(649.15, EAVE, 163.0), Vector3(14.9, 6.0, 10.0), ROOF, BRICK, 0.0, OVER)
	GreekHouseRecipe.bargeboards(kit, Vector3(656.6 + OVER, EAVE, 163.0), 90.0, 10.0, 6.0, WHITE)
	kit.box(Vector3(656.65, 13.4, 163.0), Vector3(0.12, 1.2, 0.9), WHITE, 0.0, false)
	for z: float in [160.3, 163.0, 165.7]:
		CampusParts.arch(kit, Vector3(656.62, 0.0, z), 90.0, Vector2(1.8, 2.8), WHITE, 0.1)
	GreekHouseRecipe.chimney(kit, Vector3(645.5, EAVE, 163.0), Vector2(1.0, 1.0), HEIGHT, BRICK, STONE)
	## The recessed bay between them, under a lower gable.
	kit.facade(Vector3(647.6, 0, 171.65), Vector3(11.8, EAVE, 7.3), BRICK, "punched", 3, WHITE, ROOF)
	kit.gable(Vector3(647.6, EAVE, 171.65), Vector3(11.8, 3.5, 7.3), ROOF, BRICK, 0.0, OVER)
	GreekHouseRecipe.bargeboards(kit, Vector3(653.5 + OVER, EAVE, 171.65), 90.0, 7.3, 3.5, WHITE)
	## The pavilion at the corner: its own gable, the portico facing the drive.
	kit.facade(Vector3(650.15, 0, 178.9), Vector3(16.9, EAVE, 7.2), BRICK, "punched", 3, WHITE, ROOF)
	kit.gable(Vector3(650.15, EAVE, 178.9), Vector3(16.9, 4.0, 7.2), ROOF, BRICK, 0.0, OVER)
	GreekHouseRecipe.bargeboards(kit, Vector3(658.6 + OVER, EAVE, 178.9), 90.0, 7.2, 4.0, WHITE)
	GreekHouseRecipe.window(kit, Vector3(658.62, 11.6, 178.9), 90.0, 1.1, 1.6, WHITE)
	GreekHouseRecipe.portico(kit, Vector3(658.6, 0, 178.9), 90.0, 7.2, 2.6, 1.5, 6.5, 4, 0.3, WHITE, BLACK, true)
	CampusParts.arch(kit, Vector3(658.62, 1.5, 178.9), 90.0, Vector2(1.9, 3.0), WHITE, 0.07)
	CampusParts.arch(kit, Vector3(658.62, 1.5, 178.9), 90.0, Vector2(1.5, 2.7), GreekHouseRecipe.GLASS, 0.1)
	## The lawn blocks, in place of the chapter's letters.
	GreekHouseRecipe.lawn_blocks(kit, Vector3(666.0, 0, 184.5), 90.0, [1.0, 1.3, 1.0], 1.2, WHITE)
	kit.crumb(Vector3(652.0, EAVE + 6.0, 163.0))


## The diagonal wing: its long front on the drive carries five shed dormers
## over the middle bays, a white band at the second-floor ceiling and the black
## rail of the terrace under it.
static func _build_wing(kit: LandmarkKit) -> void:
	kit.frame(WING, WING_YAW)
	kit.facade(Vector3.ZERO, Vector3(27.4, EAVE, 14.2), BRICK, "punched", 3, WHITE, ROOF)
	kit.hip(Vector3(0, EAVE, 0), Vector3(27.4, WING_RISE, 14.2), ROOF, 13.2, 0.0, OVER)
	kit.box(Vector3(0, 7.4, 7.25), Vector3(27.4, 0.35, 0.3), WHITE, 0.0, false)
	kit.box(Vector3(0, 7.3, 7.7), Vector3(27.4, 0.15, 1.2), WHITE, 0.0, false)
	kit.beam(Vector3(-13.7, 8.2, 8.3), Vector3(13.7, 8.2, 8.3), 0.08, BLACK)
	for i: int in 9:
		kit.beam(Vector3(-13.7 + i * 27.4 / 8.0, 7.45, 8.3), Vector3(-13.7 + i * 27.4 / 8.0, 8.2, 8.3), 0.08, BLACK)
	for x: float in [7.83, 3.91, 0.0, -3.91, -7.83]:
		GreekHouseRecipe.shed_dormer(kit, Vector3(x, EAVE, 7.9), 0.0, 2.4, 2.0, 5.0, WING_RISE / 7.6,
				WHITE, ROOF, WHITE)
