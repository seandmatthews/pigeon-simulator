extends RefCounted
## The engineering quarter: Howe Hall's round brick end and glass footbridge,
## Hoover Hall's long window ribbons, Black Engineering's stacked brick cubes, and
## the Student Innovation Center, three trays of pleated glass on a dark base.
## Plans: OSM ways 183218202, 158023224, 183217314 and 499168444. Heights: 14, 14
## and 17 m from the facts table; Black's cubes and all looks from photographs.

const NAME := "EngineeringRow"
const AT := Vector2(-120.0, -440.0)
const REPLACES: Array[String] = ["way/183218202", "way/158023224", "way/183217314", "way/499168444"]
const HEIGHT := 20.0
const SPANS_ROAD := true ## The footbridge.

const BRICK := Color("#B4543F")
const GLASS := Color("#7FB4CC")
const WHITE := Color("#F2F2EC")
const METAL := Color("#AEB4B8")
const DARK := Color("#3C444A")
const ROOF := Color("#D9D6CC")
const PLEATS: Array[Color] = [Color("#9FCBD8"), Color("#6E98A8"), Color("#C9E4E8"), Color("#83AEBB")]


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_howe(kit)
	_hoover(kit)
	_black(kit)
	_innovation(kit)
	kit.crumb(Vector3(-79.2, 14.0, -432.1))


static func _howe(kit: LandmarkKit) -> void:
	CampusParts.wings(kit, [[-270.0, -471.6, 64.3, 20.2], [-213.1, -458.0, 52.2, 47.0], [-174.4, -471.0, 22.1, 13.0]],
			13.0, BRICK, "ribbon", 3, WHITE, ROOF)
	## The round west end, banded with glass.
	var bow := Vector3(-306.0, 0, -470.4)
	kit.drum(bow, 11.4, 11.4, 13.0, BRICK, ROOF, 28)
	for y: float in [1.6, 7.4]:
		kit.drum(bow + Vector3.UP * y, 11.5, 11.5, 1.7, GLASS, GLASS, 28, false)
	kit.facade(Vector3(-227.0, 0, -428.0), Vector3(29.0, 14.0, 14.0), GLASS, "curtain", 3, WHITE, METAL)
	kit.box(Vector3(-213.0, 13.0, -455.0), Vector3(48.0, 3.4, 38.0), METAL)
	kit.box(Vector3(-213.0, 16.4, -455.0), Vector3(52.0, 0.4, 42.0), DARK)
	for i: int in 6:
		kit.box(Vector3(-232.0 + i * 7.6, 16.8, -460.0), Vector3(0.35, 3.2, 0.35), METAL, 0.0, false)
	## The footbridge to Hoover, white-framed glass on tall white posts.
	var from := Vector3(-188.0, 0, -436.0)
	var to := Vector3(-124.0, 0, -436.0)
	var mid := (from + to) * 0.5
	kit.box(mid + Vector3.UP * 5.6, Vector3(64.0, 0.6, 5.0), WHITE)
	kit.box(mid + Vector3.UP * 6.2, Vector3(64.0, 4.0, 4.6), GLASS)
	kit.box(mid + Vector3.UP * 10.2, Vector3(65.0, 0.6, 5.6), WHITE)
	for i: int in 9:
		var x := -188.0 + i * 8.0
		kit.box(Vector3(x, 5.6, -436.0), Vector3(0.4, 5.0, 5.2), WHITE, 0.0, false)
	for x: float in [-180.0, -170.0, -138.0, -128.0]:
		for z: float in [-439.4, -432.6]:
			kit.box(Vector3(x, 0, z), Vector3(0.9, 11.4, 0.9), WHITE)


static func _hoover(kit: LandmarkKit) -> void:
	kit.facade(Vector3(-79.2, 0, -432.1), Vector3(98.1, 14.0, 22.0), BRICK, "ribbon", 4, GLASS, ROOF)
	for y: float in [2.0, 5.5, 9.0]:
		for z: float in [-443.2, -421.0]:
			kit.box(Vector3(-79.2, y, z), Vector3(94.0, 1.5, 0.16), GLASS, 0.0, false)
	kit.facade(Vector3(-92.0, 0, -419.0), Vector3(72.4, 5.0, 5.0), GLASS, "curtain", 1, WHITE, ROOF)
	kit.facade(Vector3(-26.0, 0, -431.0), Vector3(12.0, 9.0, 18.0), GLASS, "curtain", 2, WHITE, METAL)
	kit.box(Vector3(-26.0, 9.0, -431.0), Vector3(15.0, 0.5, 21.0), WHITE)
	for z: float in [-438.0, -431.0, -424.0]: ## The leaning entrance struts.
		kit.beam(Vector3(-19.4, 0, z), Vector3(-17.0, 9.0, z), 0.5, WHITE, true)
	kit.facade(Vector3(-59.3, 0, -446.1), Vector3(33.1, 9.0, 8.0), BRICK, "ribbon", 2, WHITE, ROOF)


static func _black(kit: LandmarkKit) -> void:
	CampusParts.wings(kit, [[-101.6, -360.8, 42.0, 67.6], [-52.2, -388.6, 56.9, 13.8], [-69.9, -364.9, 24.0, 22.0], [-85.3, -324.1, 9.4, 5.8]],
			8.4, BRICK, "ribbon", 2, BRICK.darkened(0.3), ROOF)
	for cube: Array in [[-69.0, -366.0, 19.0, 19.0, 20.0], [-110.0, -381.0, 15.0, 15.0, 17.6], [-109.0, -341.0, 15.0, 15.0, 15.4], [-36.0, -386.0, 17.0, 14.0, 12.4]]:
		var foot := Vector3(cube[0], 0, cube[1])
		kit.box(foot, Vector3(cube[2], cube[4], cube[3]), BRICK)
		for i: int in int(cube[4] / 2.0): ## The dark courses that stripe the brick.
			kit.box(foot + Vector3.UP * (1.2 + i * 2.0), Vector3(cube[2] + 0.06, 0.14, cube[3] + 0.06), BRICK.darkened(0.3), 0.0, false)
		for i: int in 4:
			kit.box(foot + Vector3(-cube[2] * 0.3 + i * 2.1, cube[4] - 4.0, cube[3] * 0.5), Vector3(1.3, 2.4, 0.16), DARK, 0.0, false)


static func _innovation(kit: LandmarkKit) -> void:
	kit.box(Vector3(-96.5, 0, -494.5), Vector3(57.0, 4.2, 58.0), DARK)
	for facing: float in [0.0, 180.0]: ## Warm lit shopfronts in the dark base.
		for x: float in [-19.0, -7.0, 7.0, 19.0]:
			kit.box(CampusParts.point(Vector3(-96.5, 0.5, -494.5), facing, x, 0, 29.0), Vector3(6.0, 3.0, 0.2), Color("#F4D58A"), facing, false)
	for tray: Array in [[4.2, 4.8, 62.8, 64.3], [9.4, 3.6, 52.0, 54.0], [13.4, 3.6, 53.0, 55.0]]:
		var middle := Vector3(-96.5, tray[0], -494.5)
		kit.box(middle, Vector3(tray[2] - 1.0, tray[1], tray[3] - 1.0), PLEATS[1], 0.0)
		kit.box(middle + Vector3.UP * tray[1], Vector3(tray[2], 0.4, tray[3]), DARK)
		for facing: float in [0.0, 90.0, 180.0, 270.0]:
			var across: float = tray[2] if int(facing) % 180 == 0 else tray[3]
			var out: float = (tray[3] if int(facing) % 180 == 0 else tray[2]) * 0.5 - 0.5
			var count := int(across / 2.8)
			var step := (across - 1.0) / count
			for i: int in count: ## Each pleat is one glass face swung out from the wall.
				var a := CampusParts.point(middle, facing, -across * 0.5 + 0.5 + i * step, 0, out + 0.02)
				var b := CampusParts.point(middle, facing, -across * 0.5 + 0.5 + (i + 1) * step, 0, out + 0.6)
				var up := Vector3.UP * (tray[1] as float)
				kit.quad([a, b, b + up, a + up], CampusParts.point(Vector3.ZERO, facing, -0.004, 0, 0.02), PLEATS[(i * 3 + int(tray[0])) % 4])
