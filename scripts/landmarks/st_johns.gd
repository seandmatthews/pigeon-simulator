extends RefCounted
## St. John's by the Campus, the stone church on Lincoln Way at Stanton (1929):
## a steep slate nave with a tall traceried window to the street, buttresses
## along its sides, a pointed doorway, and a gabled parish hall across a court.
## Plan: OSM way 247519152 and the USGS aerial. Looks: a 2022 photograph of the
## street window, a 1960s street view and a 1929 building-site photograph.
## Heights are estimates.

const NAME := "StJohns"
const AT := Vector2(162.6, 41.0)
const REPLACES: Array[String] = ["way/247519152"]
const HEIGHT := 16.6

const STONE := Color("#D9BE88")
const PALE := Color("#EFE3C4")
const SLATE := Color("#5F6B78")
const GLASS := Color("#6A5A92")
const OAK := Color("#6B4430")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The nave, ridge running away from the street.
	kit.box(Vector3(152.3, 0, 40.8), Vector3(11.6, 6.0, 42.8), STONE)
	kit.gable(Vector3(152.3, 6.0, 40.8), Vector3(42.8, 8.6, 11.6), SLATE, STONE, 90.0, 0.0)
	var street := Vector3(152.3, 0, 19.4)
	for side: float in [-1.0, 1.0]:
		kit.beam(CampusParts.point(street, 180.0, side * 6.0, 5.8, 0.1),
				CampusParts.point(street, 180.0, 0, 14.8, 0.1), 0.5, PALE)
		kit.box(CampusParts.point(street, 180.0, side * 5.6, 0, 0.3), Vector3(1.1, 5.4, 1.4), STONE.darkened(0.08), 180.0)
	_pointed(kit, CampusParts.point(street, 180.0, 0, 3.0, 0.02), 180.0, Vector2(5.4, 8.0), PALE, 0.14)
	_pointed(kit, CampusParts.point(street, 180.0, 0, 3.3, 0.16), 180.0, Vector2(4.6, 7.2), GLASS, 0.06)
	for x: float in [-1.15, 0.0, 1.15]:
		kit.box(CampusParts.point(street, 180.0, x, 3.3, 0.25), Vector3(0.18, 4.6 if x != 0.0 else 7.0, 0.1), PALE, 180.0, false)
	kit.box(CampusParts.point(street, 180.0, 0, 5.4, 0.25), Vector3(4.5, 0.18, 0.1), PALE, 180.0, false)
	kit.box(CampusParts.point(street, 180.0, 0, 14.5, -0.3), Vector3(0.22, 2.1, 0.22), PALE, 180.0, false)
	kit.box(CampusParts.point(street, 180.0, 0, 15.6, -0.3), Vector3(1.1, 0.22, 0.22), PALE, 180.0, false)
	for facing: float in [270.0, 90.0]:
		var foot := Vector3(152.3 + (5.8 if facing < 180.0 else -5.8), 0, 40.8)
		for i: int in 8:
			var along := -17.5 + i * 5.0
			if facing < 180.0 and along > 11.0:
				continue ## The porch stands here.
			kit.box(CampusParts.point(foot, facing, along, 0, 0.4), Vector3(0.9, 4.8, 1.1), STONE.darkened(0.08), facing)
			if i < 7:
				_pointed(kit, CampusParts.point(foot, facing, along + 2.5, 1.9, 0.02), facing, Vector2(1.7, 3.4), GLASS, 0.1)
	## The entrance porch beside the window.
	kit.box(Vector3(161.2, 0, 23.6), Vector3(6.2, 4.6, 8.0), STONE)
	kit.gable(Vector3(161.2, 4.6, 23.6), Vector3(8.0, 3.6, 6.2), SLATE, STONE, 90.0, 0.0)
	var door := Vector3(161.2, 0, 19.6)
	_pointed(kit, CampusParts.point(door, 180.0, 0, 0.3, 0.02), 180.0, Vector2(3.2, 4.4), PALE, 0.14)
	_pointed(kit, CampusParts.point(door, 180.0, 0, 0.3, 0.16), 180.0, Vector2(2.4, 3.7), OAK, 0.06)
	kit.box(CampusParts.point(door, 180.0, 0, 0, 0.7), Vector3(4.2, 0.3, 1.4), PALE, 180.0)
	## The parish hall and the flat link that closes the court.
	kit.facade(Vector3(173.0, 0, 42.4), Vector3(11.8, 6.4, 39.8), STONE, "punched", 2, PALE)
	kit.gable(Vector3(173.0, 6.4, 42.4), Vector3(39.8, 6.0, 11.8), SLATE, STONE, 90.0, 0.3)
	_pointed(kit, Vector3(173.0, 6.2, 22.3), 180.0, Vector2(2.6, 3.8), GLASS, 0.12)
	kit.facade(Vector3(162.6, 0, 53.0), Vector3(9.4, 5.2, 18.6), STONE, "punched", 1, PALE)
	kit.crumb(Vector3(162.6, 5.2, 53.0))


## A pointed window or doorway drawn flat on a wall: `size` is width and height.
static func _pointed(kit: LandmarkKit, at: Vector3, facing: float, size: Vector2, color: Color,
		proud: float) -> void:
	var half := size.x * 0.5
	var spring := size.y - size.x * 0.85
	var ring: Array = [Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, spring, 0),
			Vector3(half * 0.66, spring + size.x * 0.48, 0), Vector3(0, size.y, 0),
			Vector3(-half * 0.66, spring + size.x * 0.48, 0), Vector3(-half, spring, 0)]
	kit.hull(at, ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, proud)),
			color, color, facing, false)
