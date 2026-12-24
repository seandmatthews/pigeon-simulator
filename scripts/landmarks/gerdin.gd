extends RefCounted
## The Gerdin Business Building: rose-cream precast piers with floor-high glass
## between them, a tall glazed corner where the wings meet, and a lawn held up by
## a rough stone wall. Plan: OSM way 158023223; 14 m from the facts table; looks
## from one photograph.

const NAME := "Gerdin"
const AT := Vector2(485.0, -281.2)
const REPLACES: Array[String] = ["way/158023223"]
const HEIGHT := 17.0

const STONE := Color("#E9D3C0")
const GLASS := Color("#7E9CAE")
const ROCK := Color("#CDA88C")
const PALE := Color("#E4E1D8")


static func _front(kit: LandmarkKit, x: float, z: float, facing: float, width: float) -> void:
	var foot := Vector3(x, 0, z)
	var bays := int(width / 5.0)
	for level: int in 3:
		kit.box(CampusParts.point(foot, facing, 0, 0.8 + level * 4.3, 0.02), Vector3(width - 1.0, 3.3, 0.1), GLASS, facing, false)
	for i: int in bays + 1:
		kit.box(CampusParts.point(foot, facing, (i / float(bays) - 0.5) * (width - 1.0), 0, 0.3), Vector3(1.0, 13.4, 0.8), STONE, facing, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for w: Array in [[489.7, -302.1, 64.0, 39.8], [468.0, -262.0, 33.0, 41.0], [492.7, -271.8, 18.0, 21.5]]:
		kit.box(Vector3(w[0], 0, w[1]), Vector3(w[2], 14.0, w[3]), STONE)
		kit.box(Vector3(w[0], 14.0, w[1]), Vector3(w[2] - 1.4, 0.2, w[3] - 1.4), PALE)
	_front(kit, 489.7, -322.0, 180.0, 64.0)
	_front(kit, 457.7, -302.1, 270.0, 39.8)
	_front(kit, 451.5, -262.0, 270.0, 41.0)
	_front(kit, 468.0, -241.5, 0.0, 33.0)
	_front(kit, 484.5, -251.2, 90.0, 19.4)
	_front(kit, 521.7, -302.1, 90.0, 39.8)
	_front(kit, 511.6, -282.2, 0.0, 19.6)
	## The glazed corner and the plant rooms on the roof.
	kit.facade(Vector3(503.4, 0, -277.0), Vector3(12.0, 13.4, 12.0), GLASS, "curtain", 3, STONE, PALE)
	kit.box(Vector3(498.0, 14.0, -304.0), Vector3(24.0, 3.0, 14.0), PALE)
	kit.box(Vector3(466.0, 14.0, -266.0), Vector3(12.0, 2.4, 12.0), PALE)
	## The raised lawn.
	kit.box(Vector3(495.0, 0, -257.0), Vector3(20.0, 1.3, 13.0), ROCK)
	kit.box(Vector3(495.0, 1.3, -257.0), Vector3(18.6, 0.12, 11.6), Color("#7DB24E"))
	kit.beam(Vector3(496.0, 1.4, -255.0), Vector3(499.0, 6.0, -257.0), 0.6, Color("#F2F2EC"))
	kit.beam(Vector3(501.0, 1.4, -258.0), Vector3(497.0, 5.0, -256.0), 0.5, Color("#F2F2EC"))
	kit.crumb(Vector3(480.0, 14.2, -300.0))
