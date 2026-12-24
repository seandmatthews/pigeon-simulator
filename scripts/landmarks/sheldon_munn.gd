extends RefCounted
## The Sheldon-Munn Hotel (1916, wing 1927), downtown's only four-storey block, on
## the corner of Main and Kellogg: red-brown brick with a cream surround to every
## upper window, cream corner quoins, a stone shop floor under a green marquee and
## iron fire escapes zig-zagging down both streets. Plan: OSM way 241720035.
## Heights are the audit's reading of a National Register photograph.

const NAME := "SheldonMunn"
const AT := Vector2(2979.8, -284.9)
const REPLACES: Array[String] = ["way/241720035"]
const HEIGHT := 22.6

const BRICK := Color("#AD5E48")
const WEST_BRICK := Color("#A0543F")
const CREAM := Color("#EBDCBB")
const GLASS := Color("#46606C")
const IRON := Color("#7A3E2C")
const GREEN := Color("#1F7A56")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var tar := Color("#77756F")
	kit.facade(Vector3(2987.8, 4.4, -284.9), Vector3(32.0, 10.4, 31.6), BRICK, "punched", 3, CREAM, tar)
	kit.facade(Vector3(2963.9, 4.4, -284.9), Vector3(15.9, 10.2, 31.2), WEST_BRICK, "punched", 3, CREAM, tar)
	kit.box(Vector3(2979.8, 0, -284.9), Vector3(47.5, 4.4, 31.2), GLASS)
	kit.box(Vector3(2979.8, 3.7, -284.9), Vector3(48.1, 0.8, 31.8), CREAM)
	for i: int in 10: ## Stone piers between the shop windows.
		kit.box(Vector3(2956.4 + i * 5.2, 0, -269.0), Vector3(1.0, 3.7, 0.5), CREAM, 0.0, false)
	for i: int in 7:
		kit.box(Vector3(3003.7, 0, -300.0 + i * 5.1), Vector3(0.5, 3.7, 1.0), CREAM, 0.0, false)
	for corner: Vector2 in [Vector2(3003.6, -269.3), Vector2(3003.6, -300.5), Vector2(2972.0, -269.3)]:
		for i: int in 8: ## Quoins, long and short.
			var long := 1.5 if i % 2 == 0 else 1.0
			kit.box(Vector3(corner.x, 4.6 + i * 1.22, corner.y), Vector3(long, 0.8, long), CREAM, 0.0, false)
	kit.box(Vector3(2979.8, 14.0, -284.9), Vector3(48.9, 0.35, 32.6), CREAM)
	kit.box(Vector3(2979.8, 14.7, -284.9), Vector3(48.3, 0.5, 32.0), CREAM)
	kit.box(Vector3(2991.0, 3.1, -267.6), Vector3(7.0, 1.0, 3.0), GREEN)
	_escape(kit, Vector3(2997.0, 0, -269.1), 0.0)
	_escape(kit, Vector3(3003.8, 0, -280.0), 90.0)
	## The roof: a stair house and an oversized pennant.
	kit.box(Vector3(2986.0, 15.2, -288.0), Vector3(5.0, 2.4, 5.0), BRICK)
	kit.box(Vector3(3000.0, 15.2, -273.0), Vector3(0.18, 7.4, 0.18), CREAM)
	kit.hull(Vector3(3000.0, 19.6, -273.0), [Vector3(-0.1, 0, 0), Vector3(-0.1, 2.6, 0), Vector3(-6.4, 1.3, 0)],
			[Vector3(-0.1, 0, 0.08), Vector3(-0.1, 2.6, 0.08), Vector3(-6.4, 1.3, 0.08)],
			Color("#2E5BA8"), Color("#2E5BA8"), 0.0, false)
	kit.crumb(Vector3(2976.0, 15.2, -285.0))


## A fire escape: a railed landing on each upper floor and the stairs between.
static func _escape(kit: LandmarkKit, foot: Vector3, facing: float) -> void:
	for floor_no: int in 3:
		var y := 5.0 + floor_no * 3.45
		kit.box(CampusParts.point(foot, facing, 0, y, 0.8), Vector3(5.6, 0.14, 1.5), IRON, facing)
		kit.beam(CampusParts.point(foot, facing, -2.8, y + 1.0, 1.5), CampusParts.point(foot, facing, 2.8, y + 1.0, 1.5), 0.09, IRON)
		for x: float in [-2.8, -1.4, 0.0, 1.4, 2.8]:
			kit.beam(CampusParts.point(foot, facing, x, y, 1.5), CampusParts.point(foot, facing, x, y + 1.0, 1.5), 0.07, IRON)
		if floor_no < 2:
			var way := 1.0 if floor_no % 2 == 0 else -1.0
			for out: float in [0.7, 1.3]:
				kit.beam(CampusParts.point(foot, facing, -2.4 * way, y, out), CampusParts.point(foot, facing, 2.2 * way, y + 3.45, out), 0.13, IRON)
	kit.beam(CampusParts.point(foot, facing, 2.4, 2.2, 1.0), CampusParts.point(foot, facing, -1.6, 5.0, 1.0), 0.13, IRON)
