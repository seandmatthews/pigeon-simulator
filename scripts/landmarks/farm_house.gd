extends RefCounted
## The Farm House (1860), the oldest building on campus: a plain two-storey house
## in pale grey stucco with white trim, a low dark roof, end chimneys and a white
## porch across its south front. Plan: OSM way 158023219. Colours and the porch
## are from a photograph; heights are estimates for a two-storey house.

const NAME := "FarmHouse"
const AT := Vector2(511.9, -487.0)
const REPLACES: Array[String] = ["way/158023219"]
const HEIGHT := 12.4

const STUCCO := Color("#D5CFBF")
const WHITE := Color("#F8F5EC")
const ROOF := Color("#565B60")
const BRICK := Color("#C08066")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.box(Vector3(512.7, 0, -488.3), Vector3(12.0, 0.9, 18.6), Color("#A8A294"))
	kit.facade(Vector3(512.7, 0.9, -483.6), Vector3(11.6, 6.6, 9.0), STUCCO, "house", 2, WHITE)
	kit.gable(Vector3(512.7, 7.5, -483.6), Vector3(11.6, 3.2, 9.0), ROOF, STUCCO, 0.0, 0.5)
	kit.facade(Vector3(512.7, 0.9, -492.8), Vector3(8.6, 6.0, 9.4), STUCCO, "house", 2, WHITE)
	kit.gable(Vector3(512.7, 6.9, -492.4), Vector3(10.2, 2.6, 8.6), ROOF, STUCCO, 90.0, 0.4)
	for x: float in [507.8, 517.6]:
		kit.box(Vector3(x, 8.4, -483.6), Vector3(0.9, 4.0, 1.2), STUCCO)
		kit.box(Vector3(x, 12.2, -483.6), Vector3(1.1, 0.2, 1.4), Color("#8D8778"), 0.0, false)
	kit.facade(Vector3(504.8, 0, -484.2), Vector3(4.4, 3.6, 10.0), STUCCO, "house", 1, WHITE)
	kit.box(Vector3(504.8, 3.6, -484.2), Vector3(5.0, 0.3, 10.6), WHITE)
	## The south porch: white posts, a flat roof with a railing.
	kit.box(Vector3(513.0, 0, -477.6), Vector3(11.0, 0.8, 3.0), WHITE)
	for i: int in 5:
		kit.box(Vector3(508.0 + i * 2.5, 0.8, -476.4), Vector3(0.28, 3.1, 0.28), WHITE)
	kit.box(Vector3(513.0, 3.9, -477.6), Vector3(11.6, 0.35, 3.4), WHITE)
	kit.box(Vector3(513.0, 5.0, -476.2), Vector3(11.2, 0.12, 0.12), WHITE, 0.0, false)
	for i: int in 15:
		kit.box(Vector3(507.6 + i * 0.77, 4.25, -476.2), Vector3(0.09, 0.8, 0.09), WHITE, 0.0, false)
	kit.box(Vector3(513.0, 0.9, -479.0), Vector3(1.2, 2.3, 0.15), Color("#3D5A4C"), 0.0, false)
	for i: int in 3:
		kit.box(Vector3(513.0, 0, -475.9 + i * 0.4), Vector3(2.4, 0.6 - i * 0.2, 0.4), WHITE)
	kit.patch(PackedVector2Array([Vector2(512.2, -474.8), Vector2(513.8, -474.8), Vector2(513.8, -462),
			Vector2(512.2, -462)]), 0.05, BRICK)
	kit.crumb(Vector3(512.7, 10.7, -483.6))
