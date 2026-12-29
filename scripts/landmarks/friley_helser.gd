extends RefCounted
## Friley Hall (1927-54), a village of steep-roofed brick wings with stone trim,
## dormers and chimneys, and flat-roofed Helser Hall beside it, three brick wings
## round two courts. Plans: OSM ways 158023222 and 183323404 and a USGS aerial;
## five and four floors; roofs read off three photographs.

const NAME := "FrileyHelser"
const AT := Vector2(-88.0, -129.0)
const REPLACES: Array[String] = ["way/158023222", "way/183323404"]
const HEIGHT := 23.0

const BRICK := Color("#B8674E")
const STONE := Color("#EADFC6")
const SLATE := Color("#7E7D78")
const HELSER := Color("#A45F4A")
const GLASS := Color("#6C8794")


## One steep-roofed wing: middle x and z, length, depth, eave, turn, and whether
## its ends show as gables.
static func _wing(kit: LandmarkKit, x: float, z: float, length: float, depth: float, eave: float, turn: float) -> void:
	var foot := Vector3(x, 0, z)
	kit.facade(foot, Vector3(length, eave, depth), BRICK, "punched", 5 if eave > 14.0 else 4, STONE, SLATE, turn)
	kit.box(foot, Vector3(length + 0.3, 1.1, depth + 0.3), STONE, turn)
	kit.box(foot + Vector3.UP * (eave - 0.35), Vector3(length + 0.4, 0.35, depth + 0.4), STONE, turn, false)
	kit.gable(foot + Vector3.UP * eave, Vector3(length, 6.0, depth), SLATE, BRICK, turn, 0.3)
	var count := maxi(1, int(length / 7.5))
	for i: int in count:
		var along := (i - (count - 1) * 0.5) * 7.5
		for side: float in [-1.0, 1.0]:
			CampusParts.dormer(kit, CampusParts.point(foot, turn, along * 1.0, eave + 0.7, side * depth * 0.32),
					turn + (0.0 if side > 0.0 else 180.0), Vector3(1.9, 1.9, 2.4), SLATE, SLATE.darkened(0.12), STONE)
	for end: float in [-0.36, 0.36]:
		kit.box(CampusParts.point(foot, turn, length * end, eave + 3.0, 0.8), Vector3(1.8, 5.0, 1.1), BRICK, turn, false)
		kit.box(CampusParts.point(foot, turn, length * end, eave + 8.0, 0.8), Vector3(2.1, 0.35, 1.4), STONE, turn, false)


## A gabled pavilion that breaks the long front: stone-edged gable and bay window.
static func _pavilion(kit: LandmarkKit, x: float, z: float, facing: float, width: float, eave: float) -> void:
	var foot := Vector3(x, 0, z)
	kit.facade(foot, Vector3(width, eave + 0.6, 7.0), BRICK, "punched", 5, STONE, SLATE, facing)
	kit.gable(foot + Vector3.UP * (eave + 0.6), Vector3(7.0, 6.2, width), SLATE, BRICK, facing + 90.0, 0.15)
	kit.box(CampusParts.point(foot, facing, 0, 4.0, 3.5), Vector3(3.4, eave - 5.0, 1.2), STONE, facing, false)
	for level: int in 3:
		kit.box(CampusParts.point(foot, facing, 0, 4.7 + level * 2.9, 4.1), Vector3(2.7, 1.9, 0.14), GLASS, facing, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## Friley's front along Lincoln Way, the bent wing, and the two courts north of it.
	_wing(kit, -153.0, -47.2, 63.0, 12.4, 14.6, 0.0)
	_wing(kit, -92.5, -47.2, 58.0, 12.0, 13.0, 0.0)
	_wing(kit, -52.5, -70.0, 50.0, 12.0, 14.6, 64.4)
	_wing(kit, -38.0, -138.0, 134.0, 12.4, 14.6, 90.0)
	_wing(kit, -11.5, -140.0, 126.0, 12.0, 14.6, 90.0)
	for z: float in [-77.0, -138.0, -199.0]:
		_wing(kit, -24.8, z, 15.0, 11.0, 13.0, 0.0)
	_pavilion(kit, -181.0, -41.4, 0.0, 12.0, 14.6)
	_pavilion(kit, -124.0, -41.0, 0.0, 9.0, 14.6)
	_pavilion(kit, -69.0, -41.4, 0.0, 10.0, 13.6)
	for z: float in [-92.0, -122.0, -154.0, -186.0]:
		_pavilion(kit, -4.8, z, 90.0, 9.0, 14.6)
	## The limestone porch where the wings meet.
	kit.box(Vector3(-107.0, 0, -39.6), Vector3(6.4, 5.4, 3.6), STONE)
	CampusParts.arch(kit, Vector3(-107.0, 0, -37.8), 0.0, Vector2(3.0, 4.4), Color("#4A4038"), 0.12)
	## Helser.
	var helser: Array = [[-138.6, -145.8, 11.4, 112.3], [-116.0, -195.8, 34.5, 12.4],
			[-160.8, -161.5, 33.5, 12.0], [-116.0, -127.7, 34.5, 11.5], [-161.1, -95.4, 34.1, 11.5]]
	CampusParts.wings(kit, helser, 12.6, HELSER, "punched", 4, STONE, Color("#A9A49C"))
	for w: Array in helser:
		kit.box(Vector3(w[0], 12.3, w[1]), Vector3(w[2] + 0.4, 0.6, w[3] + 0.4), STONE, 0.0, false)
	kit.gable(Vector3(-101.0, 12.6, -127.7), Vector3(11.5, 3.2, 7.0), SLATE, HELSER, 90.0, 0.2)
	kit.crumb(Vector3(-138.6, 12.9, -146.0))
