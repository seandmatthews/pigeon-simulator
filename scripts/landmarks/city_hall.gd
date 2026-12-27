extends RefCounted
## Ames City Hall (the old high school): long dark-red brick wings on a limestone
## base, and on Clark Avenue a limestone temple front with the name cut in its
## frieze, a wreathed pediment and three pairs of golden doors. On 5th Street,
## a gabled brick hall with three arched golden doors. Plan: OSM relation
## 2560369. Heights are read off two photographs by the doors' size.

const NAME := "CityHall"
const AT := Vector2(2679.4, -397.8)
const REPLACES: Array[String] = ["relation/2560369"]
const HEIGHT := 17.4

const BRICK := Color("#99473A")
const STONE := Color("#E4DCC8")
const SHADE := Color("#C9C0AB")
const GOLD := Color("#EBB036")
const GLASS := Color("#5F7C8E")
const TAR := Color("#77756F")


## A pair of golden doors: panes above, panels below, a transom over all.
static func _doors(kit: LandmarkKit, at: Vector3, facing: float) -> void:
	kit.box(at, Vector3(2.7, 4.4, 0.2), Color("#3A3F45"), facing, false)
	for side: float in [-1.0, 1.0]:
		kit.box(CampusParts.point(at, facing, side * 0.66, 0.1, 0.12), Vector3(1.2, 3.1, 0.2), GOLD, facing, false)
		kit.box(CampusParts.point(at, facing, side * 0.66, 1.6, 0.22), Vector3(0.7, 1.2, 0.06), GLASS, facing, false)
	kit.box(CampusParts.point(at, facing, 0, 3.3, 0.12), Vector3(2.5, 0.12, 0.2), GOLD, facing, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var top := 11.6
	for wing: Array in [[2662.5, -399.3, 34.4, 71.6, 11.0], [2709.0, -397.9, 21.6, 76.7, top],
			[2689.0, -425.4, 18.8, 21.7, top], [2689.0, -369.9, 18.8, 20.9, top], [2643.0, -404.9, 5.0, 19.2, 9.0]]:
		var size := Vector3(wing[2], wing[4], wing[3])
		kit.facade(Vector3(wing[0], 0, wing[1]), size, BRICK, "punched", 3, STONE, TAR)
		kit.box(Vector3(wing[0], 0, wing[1]), Vector3(wing[2] + 0.3, 1.7, wing[3] + 0.3), SHADE)
		kit.box(Vector3(wing[0], wing[4], wing[1]), Vector3(wing[2] + 0.4, 0.4, wing[3] + 0.4), STONE)
	_portico(kit)
	_hall(kit)
	kit.crumb(Vector3(2709.0, top + 0.4, -375.0))


## The temple front, looking east over Clark Avenue.
static func _portico(kit: LandmarkKit) -> void:
	var foot := Vector3(2719.8, 0, -398.4)
	kit.box(Vector3(2713.6, 0, -398.4), Vector3(13.0, 15.4, 20.0), BRICK)
	kit.box(Vector3(2713.6, 15.4, -398.4), Vector3(13.6, 0.5, 20.6), STONE)
	kit.box(CampusParts.point(foot, 90.0, 0, 0, 0.5), Vector3(18.0, 11.2, 1.2), STONE, 90.0)
	for i: int in 4: ## Flat pilasters on low blocks.
		var x := (i - 1.5) * 5.3
		kit.box(CampusParts.point(foot, 90.0, x, 0, 1.4), Vector3(1.7, 1.0, 0.9), SHADE, 90.0)
		kit.box(CampusParts.point(foot, 90.0, x, 1.0, 1.35), Vector3(1.2, 9.4, 0.7), STONE, 90.0, false)
		kit.box(CampusParts.point(foot, 90.0, x, 10.4, 1.35), Vector3(1.6, 0.6, 0.9), STONE, 90.0, false)
	for i: int in 3:
		var x := (i - 1.0) * 5.3
		_doors(kit, CampusParts.point(foot, 90.0, x, 0.3, 1.2), 90.0)
		## A little stone pediment on each door, the middle one round.
		if i == 1:
			CampusParts.arch(kit, CampusParts.point(foot, 90.0, x, 4.7, 1.1), 90.0, Vector2(3.4, 1.75), SHADE, 0.5)
		else:
			kit.gable(CampusParts.point(foot, 90.0, x, 4.9, 1.3), Vector3(0.5, 1.0, 3.2), SHADE, SHADE, 0.0, 0.1, false)
		kit.box(CampusParts.point(foot, 90.0, x, 6.4, 1.15), Vector3(2.8, 3.7, 0.15), GLASS, 90.0, false)
		for bar: float in [-0.7, 0.0, 0.7]:
			kit.box(CampusParts.point(foot, 90.0, x + bar, 6.4, 1.25), Vector3(0.09, 3.7, 0.08), STONE, 90.0, false)
		for level: float in [7.6, 8.8]:
			kit.box(CampusParts.point(foot, 90.0, x, level, 1.25), Vector3(2.8, 0.09, 0.08), STONE, 90.0, false)
	kit.box(CampusParts.point(foot, 90.0, 0, 11.0, 0.9), Vector3(18.6, 1.9, 2.0), STONE, 90.0)
	BlockLetters.write(kit, "AMES CITY HALL", CampusParts.point(foot, 90.0, 0, 11.95, 1.92),
			Vector3(0, 0, -1), Vector3.UP, 1.1, Color("#6B6152"), 0.09)
	kit.box(CampusParts.point(foot, 90.0, 0, 12.9, 0.9), Vector3(19.4, 0.4, 2.8), STONE, 90.0)
	kit.gable(CampusParts.point(foot, 90.0, 0, 13.3, 0.9), Vector3(2.0, 4.0, 18.6), STONE, SHADE, 0.0, 0.3)
	kit.box(CampusParts.point(foot, 90.0, 0, 13.4, 2.25), Vector3(5.6, 0.9, 0.3), STONE, 90.0, false)
	for i: int in 10: ## The carved wreath.
		var a := TAU * i / 10.0
		kit.box(CampusParts.point(foot, 90.0, cos(a) * 0.75, 14.5 + sin(a) * 0.75, 2.25),
				Vector3(0.4, 0.4, 0.3), STONE, 90.0, false)
	kit.box(CampusParts.point(foot, 90.0, 0, 0, 3.4), Vector3(17.0, 0.3, 4.2), SHADE, 90.0)
	for i: int in 3: ## Red paving diamonds before the doors.
		var c := CampusParts.point(foot, 90.0, (i - 1) * 5.3, 0, 8.0)
		kit.patch(PackedVector2Array([Vector2(c.x - 1.4, c.z), Vector2(c.x, c.z - 2.2),
				Vector2(c.x + 1.4, c.z), Vector2(c.x, c.z + 2.2)]), 0.08, Color("#C96F56"))


## The gabled hall with three arched doors, looking south over 5th Street.
static func _hall(kit: LandmarkKit) -> void:
	var foot := Vector3(2664.0, 0, -358.6)
	kit.box(Vector3(2664.0, 0, -363.0), Vector3(24.0, 9.6, 9.0), BRICK)
	kit.gable(Vector3(2664.0, 9.6, -363.0), Vector3(9.0, 3.6, 24.0), Color("#6E6C67"), BRICK, 90.0, 0.2)
	kit.box(CampusParts.point(foot, 0.0, 0, 8.7, 0.15), Vector3(24.4, 0.5, 0.5), STONE, 0.0, false)
	for x: float in [-11.4, 11.4]:
		kit.box(CampusParts.point(foot, 0.0, x, 0, 0.1), Vector3(1.0, 8.7, 0.3), STONE, 0.0, false)
	for i: int in 3:
		var x := (i - 1) * 4.4
		CampusParts.arch(kit, CampusParts.point(foot, 0.0, x, 1.1, 0), 0.0, Vector2(3.0, 5.0), STONE, 0.2)
		CampusParts.arch(kit, CampusParts.point(foot, 0.0, x, 1.1, 0.2), 0.0, Vector2(2.3, 4.5), GOLD, 0.08)
		CampusParts.arch(kit, CampusParts.point(foot, 0.0, x, 3.4, 0.28), 0.0, Vector2(1.7, 1.8), GLASS, 0.06)
		kit.box(CampusParts.point(foot, 0.0, x, 1.1, 0.28), Vector3(0.1, 2.4, 0.08), Color("#A87A1E"), 0.0, false)
	kit.box(CampusParts.point(foot, 0.0, 0, 7.1, 0.1), Vector3(5.6, 0.9, 0.25), STONE, 0.0, false)
	for step: int in 4:
		kit.box(CampusParts.point(foot, 0.0, 0, 0, 1.0 + step * 0.5), Vector3(15.0, 1.1 - step * 0.27, 0.6 + step * 0.01), SHADE)
