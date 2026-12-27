extends RefCounted
## Hickory Park, the barbecue house on South Duff: a red-brick Old West front with
## a stepped parapet, its date stone, iron cresting and an eagle on top, between
## long cedar wings behind a red-roofed porch on white posts. Plan: OSM way
## 196541966 and a USGS aerial; looks and heights from two photographs.

const NAME := "HickoryPark"
const AT := Vector2(3358.6, 1417.3)
const REPLACES: Array[String] = ["way/196541966"]
const HEIGHT := 13.4

const BRICK := Color("#B0634C")
const BUFF := Color("#E0A66A")
const CEDAR := Color("#C98147")
const RED := Color("#B4513C")
const WHITE := Color("#FBF7EC")
const DARK := Color("#3A2E2A")
const GLASS := Color("#8FA9B4")
const IRON := Color("#2B2D30")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(3358.0, 0, 1414.6), Vector3(64.0, 5.6, 20.0), CEDAR, "few", 1, WHITE, Color("#EDE9DE"))
	kit.facade(Vector3(3391.2, 0, 1417.1), Vector3(6.6, 4.6, 12.6), CEDAR, "few", 1, WHITE, Color("#EDE9DE"))
	kit.facade(Vector3(3324.6, 0, 1417.1), Vector3(4.6, 4.6, 12.6), CEDAR, "few", 1, WHITE, Color("#EDE9DE"))
	for i: int in 10: ## Cedar boards' narrow windows along the porch.
		var x := 3329.0 + i * 6.4
		if absf(x - 3358.0) > 9.0:
			for half: float in [-0.8, 0.8]:
				kit.box(Vector3(x + half, 1.2, 1424.7), Vector3(1.2, 2.0, 0.12), GLASS, 0.0, false)
	## The brick front, stepping up to its middle.
	kit.box(Vector3(3358.0, 0, 1421.6), Vector3(18.0, 8.4, 7.0), BRICK)
	kit.box(Vector3(3358.0, 0, 1421.9), Vector3(6.0, 9.6, 7.2), BRICK)
	kit.box(Vector3(3358.0, 9.6, 1424.4), Vector3(3.2, 1.0, 2.0), BRICK)
	for y: float in [6.9, 7.7]: ## Buff brick bands with their pegs.
		kit.box(Vector3(3358.0, y, 1421.6), Vector3(18.2, 0.28, 7.2), BUFF, 0.0, false)
	for i: int in 23:
		var x := 3349.4 + i * 0.78
		if absf(x - 3358.0) > 3.1:
			kit.box(Vector3(x, 7.2, 1425.15), Vector3(0.28, 0.5, 0.12), BUFF, 0.0, false)
	for y: float in [8.7, 9.45]:
		kit.box(Vector3(3358.0, y, 1421.9), Vector3(6.2, 0.24, 7.4), BUFF, 0.0, false)
	for x: float in [3351.6, 3364.4]: ## The two framed panels.
		kit.box(Vector3(x, 5.7, 1425.1), Vector3(3.6, 0.9, 0.12), BUFF, 0.0, false)
		kit.box(Vector3(x, 5.85, 1425.16), Vector3(3.2, 0.6, 0.12), BRICK, 0.0, false)
	for x: float in [-1.7, 0.0, 1.7]:
		kit.box(Vector3(3358.0 + x, 4.9, 1425.5), Vector3(0.95, 2.0, 0.14), DARK, 0.0, false)
		kit.box(Vector3(3358.0 + x, 5.0, 1425.56), Vector3(0.75, 1.8, 0.14), GLASS, 0.0, false)
	BlockLetters.write(kit, "1970", Vector3(3358.0, 8.2, 1425.6), Vector3.RIGHT, Vector3.UP, 0.62, BUFF, 0.1)
	for side: float in [-1.0, 1.0]: ## Iron cresting.
		kit.box(Vector3(3358.0 + side * 6.0, 9.2, 1424.9), Vector3(5.9, 0.1, 0.1), IRON, 0.0, false)
		for i: int in 9:
			kit.box(Vector3(3358.0 + side * (3.2 + i * 0.7), 8.4, 1424.9), Vector3(0.09, 1.15, 0.09), IRON, 0.0, false)
	## The eagle, wings up.
	var perch := Vector3(3358.0, 10.6, 1424.4)
	kit.drum(perch, 0.34, 0.16, 0.6, IRON, IRON, 8, false)
	kit.dome(perch + Vector3.UP * 0.6, 0.42, 0.95, IRON, 8, 3, false)
	kit.box(perch + Vector3(0, 1.45, 0.15), Vector3(0.34, 0.4, 0.44), Color("#F3EFE4"), 0.0, false)
	for side: float in [-1.0, 1.0]:
		kit.beam(perch + Vector3(side * 0.2, 1.0, 0), perch + Vector3(side * 1.1, 1.7, 0), 0.34, IRON)
		kit.beam(perch + Vector3(side * 1.1, 1.7, 0), perch + Vector3(side * 1.45, 2.65, 0), 0.26, IRON)
	## The porch: a red metal roof on white posts, benches and a brick gate.
	kit.hull(Vector3(3358.0, 3.5, 1427.2), [Vector3(-33.0, 0, -2.4), Vector3(33.0, 0, -2.4), Vector3(33.0, 0, 2.6), Vector3(-33.0, 0, 2.6)],
			[Vector3(-33.0, 1.3, -2.4), Vector3(33.0, 1.3, -2.4), Vector3(33.0, 0.25, 2.6), Vector3(-33.0, 0.25, 2.6)], WHITE, RED)
	for i: int in 15:
		kit.box(Vector3(3325.8 + i * 4.6, 0, 1429.4), Vector3(0.28, 3.5, 0.28), WHITE)
	for x: float in [-1.5, 1.5]:
		kit.box(Vector3(3358.0 + x, 0, 1425.3), Vector3(2.0, 2.9, 0.2), Color("#A6402F"), 0.0, false)
	for x: float in [3353.0, 3363.0]:
		kit.box(Vector3(x, 0, 1431.4), Vector3(1.2, 1.9, 3.6), BRICK)
		kit.box(Vector3(x, 1.9, 1431.4), Vector3(1.4, 0.25, 3.8), BUFF)
	for x: float in [3338.0, 3346.0, 3370.0, 3378.0]:
		kit.box(Vector3(x, 0, 1425.4), Vector3(2.4, 0.5, 0.7), CEDAR, 0.0, false)
	kit.crumb(Vector3(3340.0, 5.6, 1413.0))
