extends RefCounted
## The Campanile (1898), Iowa State's signature: a slim buff-brick tower alone on
## the lawn, one tall open belfry, a steep slate pyramid between four pinnacles (their gold tips are ours).
## Site: OSM way 183041212. Height 110 ft (33.5 m) to the roof deck the bird
## lands on; the levels are proportions read off photographs of the south face
## (dial at 0.57 of the height, belfry 0.64 to 0.80).

const NAME := "Campanile"
const AT := Vector2(340.17, -294.43)
const REPLACES: Array[String] = ["way/183041212"]
const HEIGHT := 33.5

const BRICK := Color("#CDA06B")
const BRICK_DARK := Color("#A97E50")
const STONE := Color("#DDD3BC")
const SLATE := Color("#3E444D")
const LOUVRE := Color("#33302E")
const GOLD := Color("#E8B23C")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.box(Vector3.ZERO, Vector3(6.8, 1.0, 6.8), STONE)
	kit.box(Vector3(0, 1.0, 0), Vector3(6.0, 1.6, 6.0), BRICK_DARK)
	kit.box(Vector3(0, 2.6, 0), Vector3(5.5, 0.3, 5.5), STONE, 0.0, false)
	kit.box(Vector3(0, 2.6, 0), Vector3(4.9, 18.9, 4.9), BRICK)
	for facing: float in [0.0, 90.0, 180.0, 270.0]:
		for side: float in [-1.0, 1.0]: ## Corner strips give the shaft its edges.
			kit.box(CampusParts.point(Vector3.ZERO, facing, side * 2.1, 2.6, 2.5),
					Vector3(0.7, 18.7, 0.18), BRICK.lightened(0.08), facing, false)
		for y: float in [6.0, 10.5, 15.0]: ## The stair's slot windows.
			kit.box(CampusParts.point(Vector3.ZERO, facing, 0, y, 2.46), Vector3(0.45, 1.8, 0.1),
					LOUVRE, facing, false)
		_dial(kit, facing)
		## The belfry: three tall louvred lancets a side.
		for x: float in [-1.35, 0.0, 1.35]:
			CampusParts.arch(kit, CampusParts.point(Vector3.ZERO, facing, x, 22.4, 2.42), facing,
					Vector2(0.95, 4.6), LOUVRE, 0.12)
		for x: float in [-2.1, -0.68, 0.68, 2.1]:
			kit.box(CampusParts.point(Vector3.ZERO, facing, x, 21.9, 2.55), Vector3(0.34, 5.4, 0.3),
					STONE, facing, false)
	kit.box(Vector3(0, 21.5, 0), Vector3(5.7, 0.45, 5.7), STONE)
	kit.box(Vector3(0, 21.9, 0), Vector3(4.9, 5.6, 4.9), BRICK)
	kit.box(Vector3(0, 27.3, 0), Vector3(5.9, 0.6, 5.9), STONE)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(x * 2.5, 27.0, z * 2.5), Vector3(0.75, 2.2, 0.75), STONE, 0.0, false)
			kit.hip(Vector3(x * 2.5, 29.2, z * 2.5), Vector3(0.75, 1.9, 0.75), STONE, 0.0, 0.0,
					0.08, 0.0, false)
			kit.dome(Vector3(x * 2.5, 31.0, z * 2.5), 0.24, 0.4, GOLD, 8, 3, false)
	kit.hip(Vector3(0, 27.9, 0), Vector3(5.0, 5.4, 5.0), SLATE, 1.1, 0.0, 0.15, 1.1)
	kit.box(Vector3(0, 33.2, 0), Vector3(1.4, 0.3, 1.4), GOLD)
	## The entrance porch and the round stair turret beside it, on the west.
	kit.box(Vector3(-3.6, 0, 0.6), Vector3(1.8, 3.6, 2.8), BRICK)
	kit.gable(Vector3(-3.6, 3.6, 0.6), Vector3(1.8, 1.6, 2.8), SLATE, BRICK, 0.0, 0.15, false)
	CampusParts.arch(kit, Vector3(-4.5, 0.2, 0.6), 270.0, Vector2(1.4, 2.8), LOUVRE)
	kit.drum(Vector3(-2.7, 0, -2.4), 1.1, 1.1, 6.0, BRICK, BRICK, 12)
	kit.drum(Vector3(-2.7, 6.0, -2.4), 1.3, 0.0, 2.2, SLATE, SLATE, 12, false)
	kit.crumb(Vector3(0, 33.5, 0))


## A big white dial with a gold rim and hands at ten past ten.
static func _dial(kit: LandmarkKit, facing: float) -> void:
	for face: Array in [[1.25, GOLD.darkened(0.35), 0.05], [1.08, Color("#FBF8EE"), 0.12]]:
		var ring: Array = []
		for i: int in 16:
			var a := TAU * i / 16.0
			ring.append(Vector3(cos(a) * face[0], sin(a) * face[0], 0))
		kit.hull(CampusParts.point(Vector3.ZERO, facing, 0, 19.4, 2.55), ring,
				ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, face[2])),
				face[1], face[1], facing, false)
	var hub := CampusParts.point(Vector3.ZERO, facing, 0, 19.4, 2.72)
	for hand: Vector2 in [Vector2(-0.55, 0.38), Vector2(0.62, 0.55)]:
		kit.beam(hub, CampusParts.point(hub, facing, hand.x, hand.y, 0.0), 0.12, Color("#23262B"))
