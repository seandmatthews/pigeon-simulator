extends RefCounted
## Catt Hall (1892): the red-brick Queen Anne hall north of the lawn. Two storeys
## of timber veranda hang between two towers over a rough limestone base, with a
## stair up the middle; the west tower stands taller under a pointed slate cap.
## Plan: OSM way 158023214 (33 x 20 m). Heights are read off two photographs of
## the south front, scaled by its width. The brick apron is the Plaza of Heroines.

const NAME := "Catt"
const AT := Vector2(370.8, -568.3)
const REPLACES: Array[String] = ["way/158023214"]
const HEIGHT := 22.8

const BRICK := Color("#C2583A")
const STONE := Color("#EAD3AC")
const SLATE := Color("#6B7684")
const TIMBER := Color("#8E3F33")
const SHADE := Color("#7A3F30")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT) ## The veranda looks south, +z.
	kit.box(Vector3.ZERO, Vector3(33.4, 4.4, 20.4), STONE)
	kit.facade(Vector3(0, 4.4, -1.6), Vector3(17.2, 8.2, 17.0), BRICK, "punched", 2, STONE)
	## West tower.
	kit.facade(Vector3(-12.4, 4.4, 5.6), Vector3(8.4, 12.2, 9.2), BRICK, "punched", 3, STONE)
	for i: int in 6: ## The arcaded frieze under its eave.
		CampusParts.arch(kit, Vector3(-15.6 + i * 1.28, 14.6, 10.2), 0.0, Vector2(0.7, 1.5), SHADE)
	kit.box(Vector3(-12.4, 16.4, 5.6), Vector3(9.2, 0.4, 10.0), STONE, 0.0, false)
	kit.hip(Vector3(-12.4, 16.6, 5.6), Vector3(8.4, 5.2, 9.2), SLATE, 0.0, 0.0, 0.6)
	kit.box(Vector3(-12.4, 21.6, 5.6), Vector3(0.16, 1.2, 0.16), Color("#E8B23C"), 0.0, false)
	kit.facade(Vector3(-12.4, 4.4, -4.6), Vector3(8.4, 8.2, 11.2), BRICK, "punched", 2, STONE)
	## East wing, lower, under a hip of its own.
	kit.facade(Vector3(12.4, 4.4, 0), Vector3(8.4, 8.6, 20.2), BRICK, "punched", 2, STONE)
	kit.hip(Vector3(12.4, 13.0, 0), Vector3(8.4, 4.4, 20.2), SLATE, 0.0, 0.0, 0.5, 9.0)
	## The main roof with three dormers over the veranda.
	kit.hip(Vector3(-2.0, 12.6, 0), Vector3(29.0, 5.8, 20.2), SLATE, 16.0)
	CampusParts.dormer(kit, Vector3(0, 13.7, 6.2), 0.0, Vector3(4.6, 2.2, 4.0), SLATE.darkened(0.3), SLATE, STONE)
	for x: float in [-5.6, 5.6]:
		CampusParts.dormer(kit, Vector3(x, 13.7, 6.4), 0.0, Vector3(2.6, 1.8, 3.6),
				SLATE.darkened(0.3), SLATE, STONE)
	## The veranda: two floors, square posts, white-lit openings behind.
	for level: float in [4.4, 8.4]:
		kit.box(Vector3(0, level - 0.1, 8.6), Vector3(16.6, 0.3, 3.8), TIMBER)
		kit.box(Vector3(0, level + 1.0, 10.3), Vector3(16.4, 0.18, 0.2), TIMBER, 0.0, false)
		for i: int in 27:
			kit.box(Vector3(-8.0 + i * 0.615, level + 0.2, 10.3), Vector3(0.1, 0.8, 0.1), TIMBER, 0.0, false)
		for i: int in 5:
			kit.box(Vector3(-8.0 + i * 4.0, level + 0.2, 10.2), Vector3(0.4, 3.8, 0.4), TIMBER)
		for i: int in 5:
			CampusParts.arch(kit, Vector3(-6.4 + i * 3.2, level + 0.5, 6.95), 0.0, Vector2(1.5, 2.7),
					Color("#9CC3D3"))
	kit.box(Vector3(0, 12.3, 8.7), Vector3(17.4, 0.4, 4.2), SLATE)
	for x: float in [-5.6, 5.6]: ## The two low arches under the veranda.
		CampusParts.arch(kit, Vector3(x, 0.3, 10.2), 0.0, Vector2(4.6, 3.4), Color("#4B3A32"))
	for i: int in 8: ## The stair, up between them.
		kit.box(Vector3(0, 0, 14.6 - i * 0.55), Vector3(4.6, 0.55 * (i + 1), 0.55), STONE)
	for x: float in [-2.6, 2.6]:
		kit.box(Vector3(x, 0, 12.4), Vector3(0.5, 3.6, 4.6), STONE)
	## Plaza of Heroines: a red brick carpet with granite benches.
	kit.patch(PackedVector2Array([Vector2(-15, 10.4), Vector2(15, 10.4), Vector2(12, 27), Vector2(-12, 27)]),
			0.05, Color("#C47A5C"))
	kit.patch(PackedVector2Array([Vector2(-2.2, 14.9), Vector2(2.2, 14.9), Vector2(2.2, 27), Vector2(-2.2, 27)]),
			0.08, Color("#E6C27A"))
	for x: float in [-9.5, 9.5]:
		kit.box(Vector3(x, 0, 19.0), Vector3(0.8, 0.5, 5.0), Color("#C9C5BD"))
	kit.crumb(Vector3(-2.0, 18.4, 0))
