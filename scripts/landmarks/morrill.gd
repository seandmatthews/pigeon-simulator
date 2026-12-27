extends RefCounted
## Morrill Hall (1891): bright red brick on a rough limestone base, a fat round
## tower under a slate witch's hat at the south-east corner, and beside it the
## south gable shingled in pink and grey-green diamonds.
## Plan: OSM way 158023244. Heights are read off two photographs of the south
## end, scaled by its 21 m width; the hat is drawn a little taller than life.

const NAME := "Morrill"
const AT := Vector2(171.9, -494.6)
const REPLACES: Array[String] = ["way/158023244"]
const HEIGHT := 24.0

const BRICK := Color("#CB5736")
const STONE := Color("#EBD3A6")
const SLATE := Color("#59636F")
const PINK := Color("#D98A7C")
const SAGE := Color("#8FA396")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var eave := 12.4
	kit.box(Vector3(175.4, 0, -496.6), Vector3(17.0, 2.0, 37.6), STONE)
	kit.box(Vector3(163.0, 0, -496.0), Vector3(10.4, 2.0, 22.4), STONE)
	kit.facade(Vector3(175.4, 2.0, -496.6), Vector3(16.4, eave - 2.0, 37.0), BRICK, "punched", 3, STONE)
	kit.facade(Vector3(163.0, 2.0, -496.0), Vector3(9.8, eave - 2.0, 21.8), BRICK, "punched", 3, STONE)
	kit.hip(Vector3(175.4, eave, -496.6), Vector3(37.0, 6.6, 16.4), SLATE, 24.0, 90.0, 0.6)
	kit.hip(Vector3(166.0, eave, -496.0), Vector3(16.0, 5.4, 21.8), SLATE, 8.0, 0.0, 0.5)
	## The south gable, its shingles set in diamonds.
	var gable := Vector3(172.6, eave, -477.6)
	kit.box(Vector3(172.6, 0, -477.9), Vector3(10.8, 2.0, 2.0), STONE)
	kit.box(Vector3(172.6, 2.0, -478.0), Vector3(10.4, eave - 2.0, 1.8), BRICK)
	for row: Array in [[3.2, 2.6], [6.9, 1.7], [9.8, 2.3]]:
		kit.box(Vector3(172.6, row[0] - 0.25, -477.05), Vector3(7.8, 0.25, 0.2), STONE, 0.0, false)
		for i: int in 4:
			kit.box(Vector3(169.6 + i * 2.0, row[0], -477.05), Vector3(1.35, row[1], 0.16), STONE, 0.0, false)
			kit.box(Vector3(169.6 + i * 2.0, row[0] + 0.12, -477.0), Vector3(1.05, row[1] - 0.24, 0.2),
					CampusParts.DARK, 0.0, false)
	kit.gable(gable + Vector3(0, 0, -3.6), Vector3(9.0, 5.8, 10.8), SLATE, PINK, 90.0, 0.35)
	_diamonds(kit, gable + Vector3(0, 0.5, 1.27))
	kit.box(gable + Vector3(0, -0.1, 0.95), Vector3(11.4, 0.5, 0.7), STONE, 0.0, false)
	## The round tower.
	var tower := Vector3(181.3, 0, -480.6)
	kit.drum(tower, 5.2, 5.2, 2.0, STONE, STONE, 24)
	kit.drum(tower + Vector3.UP * 2.0, 4.9, 4.9, 10.8, BRICK, BRICK, 24)
	for y: float in [6.4, 11.0]:
		kit.drum(tower + Vector3.UP * y, 5.0, 5.0, 0.25, STONE, STONE, 24, false)
	for row: Array in [[3.0, 3.0], [7.6, 2.8]]:
		for a: float in [-65.0, -35.0, 5.0, 35.0, 65.0, 95.0, 125.0]:
			var turn := deg_to_rad(a)
			kit.box(tower + Vector3(sin(turn) * 4.88, row[0], cos(turn) * 4.88),
					Vector3(1.25, row[1], 0.22), CampusParts.DARK, a, false)
			kit.box(tower + Vector3(sin(turn) * 4.88, row[0] - 0.25, cos(turn) * 4.88),
					Vector3(1.6, 0.25, 0.4), STONE, a, false)
	kit.drum(tower + Vector3.UP * 12.8, 5.3, 5.3, 0.5, BRICK.darkened(0.2), BRICK, 24)
	kit.drum(tower + Vector3.UP * 13.3, 5.9, 0.15, 8.2, SLATE, SLATE, 24)
	kit.box(tower + Vector3.UP * 21.4, Vector3(0.16, 1.8, 0.16), SLATE.darkened(0.3), 0.0, false)
	kit.dome(tower + Vector3.UP * 22.0, 0.3, 0.5, Color("#E8B23C"), 8, 3, false)
	## The pointed ventilator on the ridge.
	kit.box(Vector3(174.0, 17.4, -494.0), Vector3(1.5, 2.6, 1.5), SLATE)
	kit.hip(Vector3(174.0, 20.0, -494.0), Vector3(1.5, 4.0, 1.5), SLATE, 0.0, 0.0, 0.25)
	for z: float in [-506.0, -498.0, -489.5]:
		CampusParts.dormer(kit, Vector3(181.0, eave + 1.0, z), 90.0, Vector3(2.4, 1.9, 3.0),
				BRICK, SLATE, STONE)
	## The arched east door.
	kit.box(Vector3(184.0, 0, -494.0), Vector3(1.6, 6.2, 5.6), STONE)
	CampusParts.arch(kit, Vector3(184.8, 1.0, -494.0), 90.0, Vector2(3.2, 4.4), Color("#4A3329"))
	for i: int in 3:
		kit.box(Vector3(185.2 + i * 0.6, 0, -494.0), Vector3(0.6, 0.9 - i * 0.3, 5.0), STONE)
	kit.crumb(Vector3(175.4, eave + 6.6, -500.0))


## Rows of flat diamonds that fill a triangle 10 m wide and 5 m tall.
static func _diamonds(kit: LandmarkKit, at: Vector3) -> void:
	for row: int in 5:
		var count := 6 - row
		for i: int in count:
			var c := at + Vector3((i - (count - 1) * 0.5) * 1.55, 0.55 + row * 0.85, 0)
			var ring := [Vector3(-0.72, 0, 0), Vector3(0, -0.42, 0), Vector3(0.72, 0, 0), Vector3(0, 0.42, 0)]
			kit.hull(c, ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, 0.08)),
					SAGE, SAGE, 0.0, false)
