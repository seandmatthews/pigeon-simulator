extends RefCounted
## Martin and Eaton halls (2002-04): dark red brick with pale stone belts, a line
## of blue-green dormers along the roof, and tall glass stair towers that end in a
## steep slate peak. Plans: OSM relation 2507890 and way 231767123, four floors;
## looks and roof heights read off photographs of both.

const NAME := "MartinEaton"
const AT := Vector2(-220.0, -152.0)
const REPLACES: Array[String] = ["relation/2507890", "way/231767123"]
const HEIGHT := 27.0

const BRICK := Color("#A0503F")
const STONE := Color("#EADFC8")
const SLATE := Color("#6E837F")
const COPPER := Color("#8FC4B4")
const GLASS := Color("#6C93B8")


## A gabled wing with dormers down both slopes.
static func _wing(kit: LandmarkKit, x: float, z: float, length: float, depth: float, along_x: bool) -> void:
	var turn := 0.0 if along_x else 90.0
	kit.facade(Vector3(x, 0, z), Vector3(length, 13.6, depth), BRICK, "punched", 4, STONE, Color("#77756F"), turn)
	for y: float in [3.6, 10.2]:
		kit.box(Vector3(x, y, z), Vector3(length + 0.2, 0.35, depth + 0.2), STONE, turn, false)
	kit.gable(Vector3(x, 13.6, z), Vector3(length, 5.4, depth), SLATE, BRICK, turn, 0.4)
	for i: int in int(length / 6.0):
		for side: float in [0.0, 180.0]:
			CampusParts.dormer(kit, CampusParts.point(Vector3(x, 14.2, z), turn + side, (i + 0.5) * 6.0 - int(length / 6.0) * 3.0, 0, depth * 0.33),
					turn + side, Vector3(2.4, 2.0, 2.6), COPPER, COPPER.darkened(0.15), STONE)


## A square brick stair tower, glazed on its faces, under a steep slate peak.
static func _tower(kit: LandmarkKit, x: float, z: float) -> void:
	kit.box(Vector3(x, 0, z), Vector3(8.0, 17.0, 8.0), BRICK)
	kit.hip(Vector3(x, 17.0, z), Vector3(8.0, 10.0, 8.0), SLATE, 0.0, 0.0, 0.3)
	for facing: float in [0.0, 90.0, 180.0, 270.0]:
		var foot := CampusParts.point(Vector3(x, 0, z), facing, 0, 3.4, 4.0)
		kit.box(foot, Vector3(3.8, 14.8, 0.4), STONE, facing, false)
		kit.box(CampusParts.point(foot, facing, 0, 0.4, 0.2), Vector3(3.2, 14.0, 0.2), GLASS, facing, false)
		for bar: float in [-0.55, 0.55]:
			kit.box(CampusParts.point(foot, facing, bar, 0.4, 0.3), Vector3(0.12, 14.0, 0.12), STONE, facing, false)
		for level: int in 6:
			kit.box(CampusParts.point(foot, facing, 0, 0.4 + level * 2.5, 0.3), Vector3(3.2, 0.12, 0.12), STONE, facing, false)
		kit.gable(CampusParts.point(foot, facing, 0, 14.6, -1.0), Vector3(2.4, 4.2, 4.4), SLATE, BRICK, facing + 90.0, 0.1, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## Martin: a long west bar and two arms round a court open to the east.
	_wing(kit, -239.2, -121.4, 67.3, 16.4, false)
	_wing(kit, -216.5, -141.4, 29.0, 12.2, true)
	_wing(kit, -219.9, -100.2, 22.1, 14.5, true)
	_tower(kit, -204.6, -143.0)
	_tower(kit, -239.2, -86.5)
	## The covered walk across the court, brick piers under a green metal roof.
	kit.box(Vector3(-206.6, 3.6, -119.0), Vector3(4.6, 0.6, 30.0), STONE)
	kit.gable(Vector3(-206.6, 4.2, -119.0), Vector3(30.0, 1.6, 4.6), COPPER, BRICK, 90.0, 0.3)
	for i: int in 6:
		for x: float in [-208.6, -204.6]:
			kit.box(Vector3(x, 0, -132.5 + i * 5.4), Vector3(1.0, 3.6, 1.0), BRICK)
	## Eaton: a street wing and two legs, turned a few degrees off the grid.
	_wing(kit, -217.5, -199.6, 55.7, 14.1, true)
	_wing(kit, -239.0, -181.9, 25.7, 16.0, false)
	_wing(kit, -202.4, -175.7, 29.9, 12.9, false)
	_tower(kit, -188.5, -202.0)
	_tower(kit, -245.0, -199.0)
	kit.crumb(Vector3(-206.6, 5.8, -119.0))
