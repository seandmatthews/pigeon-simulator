extends RefCounted
## Agronomy Hall: long red-brick bars with one dark window ribbon a floor, a tall
## plain brick end block with deep open corners, and a glasshouse at its foot.
## Plan: OSM way 183187995; 17 m from the facts table; looks from one photograph.

const NAME := "Agronomy"
const AT := Vector2(621.0, -617.0)
const REPLACES: Array[String] = ["way/183187995"]
const HEIGHT := 22.0

const BRICK := Color("#B4664C")
const STONE := Color("#D9C4A4")
const DARK := Color("#46545C")
const GLASS := Color("#BFE3E4")
const FRAME := Color("#F4F6F2")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	CampusParts.wings(kit, [[647.5, -606.5, 49.2, 39.2], [598.6, -649.0, 90.2, 16.0], [635.6, -633.5, 38.8, 16.0],
			[651.6, -580.6, 35.6, 12.6], [563.6, -618.7, 14.3, 46.0]], 16.4, BRICK, "ribbon", 4, STONE, Color("#D9D6CC"))
	kit.facade(Vector3(619.6, 0, -609.2), Vector3(8.0, 12.0, 34.0), BRICK, "ribbon", 3, STONE)
	for bar: Array in [[647.5, -586.85, 40.0, 0.0], [598.6, -657.05, 88.0, 180.0]]: ## Small square windows under the parapet.
		for i: int in int(bar[2] / 4.0):
			kit.box(CampusParts.point(Vector3(bar[0], 14.9, bar[1]), bar[3], (i + 0.5) * 4.0 - bar[2] * 0.5, 0, 0.05), Vector3(1.8, 0.8, 0.14), DARK, bar[3], false)
	## The tall end blocks.
	for block: Array in [[678.0, -604.0, 22.0, 22.0], [562.0, -590.0, 20.0, 16.0]]:
		var foot := Vector3(block[0], 0, block[1])
		kit.box(foot, Vector3(block[2], 21.6, block[3]), BRICK)
		kit.box(foot + Vector3.UP * 21.6, Vector3(block[2] + 0.4, 0.4, block[3] + 0.4), STONE)
		kit.box(foot + Vector3.UP * 14.0, Vector3(block[2] + 0.1, 0.3, block[3] + 0.1), BRICK.darkened(0.25), 0.0, false)
		for level: int in 3: ## The open corner balconies.
			kit.box(foot + Vector3(-block[2] * 0.28, 2.4 + level * 4.2, block[3] * 0.5), Vector3(7.0, 2.6, 0.2), DARK, 0.0, false)
			kit.box(foot + Vector3(-block[2] * 0.28, 1.8 + level * 4.2, block[3] * 0.5 + 0.3), Vector3(7.6, 0.9, 0.8), BRICK, 0.0, false)
	## The glasshouse along the south side.
	for i: int in 2:
		var x := 584.0 + i * 24.0
		kit.box(Vector3(x, 0, -583.0), Vector3(22.0, 3.0, 10.0), GLASS)
		kit.gable(Vector3(x, 3.0, -583.0), Vector3(22.0, 3.0, 10.0), GLASS, GLASS, 0.0, 0.1)
		for n: int in 6:
			for side: float in [-1.0, 1.0]:
				kit.beam(Vector3(x - 11.0 + n * 4.4, 3.0, -583.0 + side * 5.05), Vector3(x - 11.0 + n * 4.4, 6.05, -583.0), 0.14, FRAME)
				kit.beam(Vector3(x - 11.0 + n * 4.4, 0, -583.0 + side * 5.05), Vector3(x - 11.0 + n * 4.4, 3.0, -583.0 + side * 5.05), 0.14, FRAME)
	kit.crumb(Vector3(647.0, 16.4, -606.0))
