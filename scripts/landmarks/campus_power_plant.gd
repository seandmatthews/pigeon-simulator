extends RefCounted
## The university power plant: a dark steel boiler house, all ducts and slanting
## conveyors, in a skirt of red brick halls, with two rust-red stacks over it and
## a white absorber tower beside it. Plan: OSM way 183191045 and a USGS aerial.
## The stacks' heights and places are estimated from two photographs.

const NAME := "CampusPowerPlant"
const AT := Vector2(882.0, -557.0)
const REPLACES: Array[String] = ["way/183191045", "way/939667042", "way/939667043", "way/264917617"]
const HEIGHT := 64.0

const BRICK := Color("#B0604C")
const DARK := Color("#55504E")
const PANEL := Color("#756C64")
const STEEL := Color("#93989A")
const RUST := Color("#A85A48")
const WHITE := Color("#F2EFE6")
const GLASS := Color("#7F98A2")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The brick halls.
	kit.facade(Vector3(850.0, 0, -579.0), Vector3(34.0, 14.0, 38.0), BRICK, "few", 3)
	kit.facade(Vector3(855.0, 0, -532.0), Vector3(52.0, 12.0, 47.0), BRICK, "few", 2)
	kit.facade(Vector3(878.0, 0, -546.0), Vector3(47.0, 17.0, 24.0), BRICK, "few", 3, WHITE, Color("#E8E4DA"))
	kit.facade(Vector3(919.0, 0, -534.0), Vector3(35.0, 10.0, 38.0), BRICK, "few", 2, WHITE, Color("#E8E4DA"))
	kit.box(Vector3(868.0, 0, -507.6), Vector3(5.0, 4.4, 0.6), DARK, 0.0, false)
	kit.drum(Vector3(862.0, 0, -507.6), 0.6, 0.6, 12.5, STEEL, STEEL, 10, false)
	for i: int in 3: ## Cooling fans on the low roof.
		kit.drum(Vector3(909.0 + i * 10.0, 10.0, -540.0), 3.6, 3.2, 2.2, WHITE, DARK, 14)
	## The boiler house, stepped, with its sloping hoppers and roof gallery.
	kit.box(Vector3(884.0, 0, -580.0), Vector3(32.0, 24.0, 34.0), DARK)
	kit.box(Vector3(879.0, 24.0, -584.0), Vector3(20.0, 7.0, 22.0), DARK)
	kit.box(Vector3(893.0, 24.0, -573.0), Vector3(12.0, 3.4, 16.0), PANEL)
	for y: float in [6.0, 12.0, 18.0]:
		kit.box(Vector3(884.0, y, -580.0), Vector3(32.5, 0.7, 34.5), PANEL, 0.0, false)
	for i: int in 3:
		var z := -592.0 + i * 11.0
		kit.hull(Vector3(903.5, 7.0, z), [Vector3(-3, 0, -1.6), Vector3(0, 0, -1.6), Vector3(0, 0, 1.6), Vector3(-3, 0, 1.6)],
				[Vector3(-3, 9, -4.4), Vector3(5, 9, -4.4), Vector3(5, 9, 4.4), Vector3(-3, 9, 4.4)], PANEL, DARK)
		kit.box(Vector3(904.5, 16.0, z), Vector3(8.0, 5.0, 8.8), DARK)
		for x: float in [901.4, 907.6]:
			kit.box(Vector3(x, 0, z), Vector3(0.6, 16.0, 0.6), STEEL)
	kit.beam(Vector3(871.0, 33.0, -592.0), Vector3(909.0, 24.0, -592.0), 3.0, PANEL, true)
	## The stacks: rust red, each with a dark platform ring near the top.
	for stack: Array in [[880.0, -584.0, 2.1, 63.4, 57.0], [899.0, -566.0, 1.9, 52.0, 46.0]]:
		var foot := Vector3(stack[0], 0, stack[1])
		kit.drum(foot, stack[2] + 0.5, stack[2], stack[3], RUST, DARK, 16)
		kit.drum(foot + Vector3.UP * stack[4], stack[2] + 1.5, stack[2] + 1.5, 0.5, DARK, DARK, 16)
		kit.drum(foot + Vector3.UP * (stack[4] + 0.5), stack[2] + 1.6, stack[2] + 1.6, 1.0, STEEL, STEEL, 16, false)
		kit.drum(foot + Vector3.UP * (stack[3] - 0.6), stack[2] + 0.35, stack[2] + 0.35, 1.2, RUST.darkened(0.25), DARK, 16, false)
	## The white absorber tower and the conveyor that climbs to the boilers.
	kit.drum(Vector3(930.0, 0, -588.0), 3.6, 3.6, 25.0, WHITE, WHITE, 18)
	kit.dome(Vector3(930.0, 25.0, -588.0), 3.6, 2.0, WHITE, 18, 4)
	kit.drum(Vector3(930.0, 0, -588.0), 4.6, 4.6, 8.0, STEEL, STEEL, 18)
	kit.beam(Vector3(926.0, 19.0, -588.0), Vector3(900.0, 23.0, -588.0), 1.6, STEEL, true)
	kit.beam(Vector3(962.0, 1.0, -571.0), Vector3(900.0, 22.0, -578.0), 2.6, PANEL, true)
	for t: float in [0.3, 0.6]:
		var at := Vector3(962.0, 0, -571.0).lerp(Vector3(900.0, 0, -578.0), t)
		for side: float in [-1.4, 1.4]:
			kit.beam(at + Vector3(0, 0, side * 1.6), at + Vector3(0, lerpf(1.0, 22.0, t), side), 0.5, STEEL, true)
	## Two storage tanks, and the bank of cooling cells to the east.
	for z: float in [-548.1, -536.1]:
		kit.drum(Vector3(1039.2, 0, z), 4.9, 4.9, 10.0, WHITE, WHITE, 20)
		kit.dome(Vector3(1039.2, 10.0, z), 4.9, 1.2, WHITE, 20, 3)
	kit.facade(Vector3(1132.6, 0, -551.3), Vector3(78.8, 9.0, 19.5), Color("#CFC6B4"), "few", 2)
	for i: int in 6:
		kit.drum(Vector3(1100.0 + i * 13.0, 9.0, -551.3), 4.6, 4.0, 3.0, WHITE, DARK, 16)
	kit.crumb(Vector3(878.0, 17.0, -546.0))
