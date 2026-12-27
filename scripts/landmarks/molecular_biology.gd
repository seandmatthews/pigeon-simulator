extends RefCounted
## The Molecular Biology Building: twin brick laboratory wings with a glass
## pyramid rising between them, a sloping glass roof across the front and a sand
## coloured base with a woven diamond over the doors. Plan: OSM way 183207520;
## looks and proportions from one photograph of the south front.

const NAME := "MolecularBiology"
const AT := Vector2(39.0, -924.0)
const REPLACES: Array[String] = ["way/183207520"]
const HEIGHT := 25.0

const BRICK := Color("#A9503F")
const SAND := Color("#E0CDA4")
const GLASS := Color("#A9DDD6")
const PALE := Color("#D5F0EC")
const FRAME := Color("#EFF5F3")
const DARK := Color("#4E5B62")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for x: float in [22.0, 57.6]:
		kit.facade(Vector3(x, 0, -930.0), Vector3(26.4, 17.6, 54.0), BRICK, "few", 4, SAND, Color("#D9D6CC"))
		kit.box(Vector3(x, 17.6, -930.0), Vector3(26.8, 0.4, 54.4), SAND)
		for face: float in [0.0, 180.0]: ## A row of square windows high on each end.
			for i: int in 7:
				kit.box(CampusParts.point(Vector3(x, 12.6, -930.0), face, (i - 3) * 3.4, 0, 27.05), Vector3(1.7, 1.7, 0.16), FRAME, face, false)
				kit.box(CampusParts.point(Vector3(x, 12.8, -930.0), face, (i - 3) * 3.4, 0, 27.12), Vector3(1.3, 1.3, 0.16), DARK, face, false)
		for i: int in 3:
			kit.drum(Vector3(x - 6.0 + i * 6.0, 18.0, -938.0), 1.3, 1.3, 3.2, FRAME, FRAME, 12)
	## The glass slot and its pyramid.
	kit.box(Vector3(39.8, 0, -929.0), Vector3(9.4, 18.0, 53.0), GLASS)
	kit.hip(Vector3(39.8, 18.0, -907.5), Vector3(9.6, 7.0, 9.6), GLASS, 0.0, 0.0, 0.0)
	kit.gable(Vector3(39.8, 18.0, -933.0), Vector3(41.0, 3.4, 9.0), GLASS, PALE, 90.0, 0.0)
	for i: int in 5: ## The diamond lattice on the slot's south face.
		var y := 6.5 + i * 2.6
		for side: float in [-1.0, 1.0]:
			kit.beam(Vector3(39.8 - side * 4.6, y, -902.4), Vector3(39.8, y + 2.6, -902.4), 0.16, FRAME)
			kit.beam(Vector3(39.8, y - 0.1, -902.4), Vector3(39.8 + side * 4.6, y + 2.5, -902.4), 0.16, FRAME)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.beam(Vector3(39.8 + corner.x * 4.8, 18.0, -907.5 + corner.y * 4.8), Vector3(39.8, 25.0, -907.5), 0.18, FRAME)
	## The front: base, deep doorway, and the long lean-to of glass above it.
	kit.box(Vector3(39.8, 0, -893.0), Vector3(66.0, 5.4, 20.0), SAND)
	kit.box(Vector3(39.8, 0, -882.9), Vector3(66.2, 1.4, 0.4), BRICK, 0.0, false)
	kit.box(Vector3(39.8, 3.4, -882.9), Vector3(66.2, 0.5, 0.3), BRICK, 0.0, false)
	kit.hull(Vector3(39.8, 5.4, -893.0), [Vector3(-31, 0, -10), Vector3(31, 0, -10), Vector3(31, 0, 8.6), Vector3(-31, 0, 8.6)],
			[Vector3(-31, 4.2, -10), Vector3(31, 4.2, -10), Vector3(31, 0.5, 8.6), Vector3(-31, 0.5, 8.6)], GLASS, PALE)
	for i: int in 16:
		kit.beam(Vector3(8.8 + i * 4.13, 9.7, -903.0), Vector3(8.8 + i * 4.13, 6.0, -884.4), 0.18, FRAME)
	kit.box(Vector3(39.8, 0, -882.6), Vector3(16.0, 4.0, 0.7), Color("#3E3A38"), 0.0, false)
	kit.box(Vector3(39.8, 4.0, -881.8), Vector3(18.0, 0.8, 2.6), SAND, 0.0, false)
	for ring: Array in [[2.1, Color("#B8593E"), 0.0], [1.5, FRAME, 0.05], [1.0, Color("#B8593E"), 0.1], [0.5, FRAME, 0.15]]:
		var r: float = ring[0]
		kit.quad([Vector3(39.8 - r * 1.5, 6.7, -880.3 + ring[2]), Vector3(39.8, 6.7 + r, -880.3 + ring[2]),
				Vector3(39.8 + r * 1.5, 6.7, -880.3 + ring[2]), Vector3(39.8, 6.7 - r, -880.3 + ring[2])], Vector3(0, 0, 0.05), ring[1])
	kit.box(Vector3(39.8, 4.8, -881.0), Vector3(7.2, 4.2, 1.2), SAND, 0.0, false)
	kit.crumb(Vector3(22.0, 18.0, -925.0))
