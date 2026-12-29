extends RefCounted
## Ames Public Library, Douglas Avenue from 5th to 6th. The stone building of
## 1904 and 1940 stands at the north end with a tall limestone entrance on 6th.
## The 2014 rebuilding put a glass lobby under a thin dark roof on Douglas and a
## low grey wing down to 5th. Plan: OSM way 774663109. Looks: the architect's
## rendering of the Douglas front and a 1954 photograph of the 6th Street front.
## Heights and the colour of the brick behind are estimates.

const NAME := "PublicLibrary"
const AT := Vector2(3106.0, -404.0)
const REPLACES: Array[String] = ["way/774663109"]
const HEIGHT := 11.2

const STONE := Color("#D3B88C")
const LIMESTONE := Color("#EDE4CF")
const BRICK := Color("#A9784F")
const METAL := Color("#4A5157")
const LIT := Color("#FFE9B8")
const GLASS := Color("#5C7F8E")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.facade(Vector3(3101.9, 0, -423.3), Vector3(36.4, 9.4, 46.6), STONE, "punched", 2, LIMESTONE)
	kit.box(Vector3(3101.9, 0, -423.3), Vector3(36.9, 1.6, 47.1), STONE.darkened(0.18))
	kit.box(Vector3(3101.9, 8.7, -423.3), Vector3(37.3, 0.6, 47.5), LIMESTONE)
	kit.facade(Vector3(3101.9, 0, -380.4), Vector3(36.4, 8.0, 39.4), BRICK, "punched", 2, LIMESTONE)
	_sixth_street(kit)
	_lobby(kit)
	_south_wing(kit)
	## The raised lawn in front of the old wing, behind its stone seat wall.
	kit.box(Vector3(3126.4, 0, -435.0), Vector3(11.6, 0.7, 21.0), LIMESTONE)
	kit.patch(PackedVector2Array([Vector2(3120.9, -445.2), Vector2(3131.9, -445.2),
			Vector2(3131.9, -424.8), Vector2(3120.9, -424.8)]), 0.74, Color("#79B24C"))
	kit.crumb(Vector3(3098.0, 8.0, -378.0))


## The 1940 limestone entrance: five tall windows, the middle one over the door.
static func _sixth_street(kit: LandmarkKit) -> void:
	var foot := Vector3(3102.7, 0, -447.7)
	kit.box(foot + Vector3(0, 0, 2.5), Vector3(18.9, 10.8, 5.0), LIMESTONE)
	kit.box(foot + Vector3(0, 10.8, 2.5), Vector3(19.3, 0.4, 5.4), LIMESTONE.darkened(0.1))
	for x: float in [-7.4, -3.7, 0.0, 3.7, 7.4]:
		var slim := absf(x) > 5.0
		var width := 1.3 if slim else 2.2
		kit.box(CampusParts.point(foot, 180.0, x, 4.0, 0.03), Vector3(width, 4.2, 0.1), GLASS, 180.0, false)
		for bar: float in [-0.25, 0.25]:
			kit.box(CampusParts.point(foot, 180.0, x + bar * width, 4.0, 0.1), Vector3(0.09, 4.2, 0.06), LIMESTONE, 180.0, false)
		if not slim:
			for side: float in [-1.0, 1.0]:
				kit.box(CampusParts.point(foot, 180.0, x + side * 1.35, 1.2, 0.1), Vector3(0.35, 7.6, 0.3),
						LIMESTONE.darkened(0.08), 180.0, false)
	kit.box(CampusParts.point(foot, 180.0, 0, 1.2, 0.05), Vector3(2.2, 2.6, 0.14), Color("#4A3428"), 180.0, false)
	for i: int in 4:
		kit.box(CampusParts.point(foot, 180.0, 0, 0, 0.3 + i * 0.5), Vector3(11.0, 1.2 - i * 0.3, 0.5), LIMESTONE.darkened(0.12), 180.0)


## The glass lobby and the taller glass joint where it meets the stone wing.
static func _lobby(kit: LandmarkKit) -> void:
	kit.box(Vector3(3127.0, 0, -407.2), Vector3(13.4, 6.2, 30.0), LIT)
	kit.box(Vector3(3123.0, 0, -420.5), Vector3(6.0, 8.6, 6.0), LIT)
	kit.box(Vector3(3123.4, 8.6, -420.3), Vector3(7.8, 0.4, 7.6), METAL)
	kit.box(Vector3(3127.6, 6.2, -407.4), Vector3(16.0, 0.5, 32.6), METAL)
	var east := Vector3(3133.7, 0, -407.2)
	var north := Vector3(3129.8, 0, -422.2)
	for run: Array in [[east, 90.0, 30.0, 20], [north, 180.0, 7.6, 5]]:
		var length: float = run[2]
		var panes: int = run[3]
		for i: int in panes + 1:
			var x := lerpf(-length * 0.5, length * 0.5, float(i) / panes)
			kit.box(CampusParts.point(run[0], run[1], x, 0, 0.05), Vector3(0.14, 6.2, 0.16), METAL, run[1], false)
		for y: float in [0.0, 3.1, 6.0]:
			kit.box(CampusParts.point(run[0], run[1], 0, y, 0.05), Vector3(length, 0.18, 0.14), METAL, run[1], false)
	for x: float in [1.5, 3.0]: ## The doors.
		kit.box(CampusParts.point(east, 90.0, x, 0.1, 0.1), Vector3(1.35, 2.9, 0.12), GLASS, 90.0, false)
	kit.box(CampusParts.point(east, 90.0, 0, 3.6, 0.18), Vector3(9.0, 2.0, 0.16), METAL, 90.0, false)
	BlockLetters.write(kit, "LIBRARY", CampusParts.point(east, 90.0, 0, 4.6, 0.26), Vector3(0, 0, -1),
			Vector3.UP, 1.3, LIMESTONE, 0.1)
	for x: float in [-9.0, 6.0, 11.0]:
		kit.box(CampusParts.point(east, 90.0, x, 0, 2.2), Vector3(3.0, 0.5, 0.6), Color("#B07A48"), 90.0)


## The low grey wing: bright panes between slim piers down to 5th Street.
static func _south_wing(kit: LandmarkKit) -> void:
	kit.box(Vector3(3127.0, 0, -376.5), Vector3(13.4, 4.9, 31.4), Color("#8F969A"))
	kit.box(Vector3(3127.0, 4.9, -376.5), Vector3(13.8, 0.35, 31.8), METAL)
	for i: int in 9:
		kit.box(Vector3(3133.75, 0.6, -389.0 + i * 3.1), Vector3(0.12, 2.9, 2.0), LIT, 0.0, false)
	for i: int in 4:
		kit.box(Vector3(3121.9 + i * 3.3, 0.6, -360.75), Vector3(2.1, 2.9, 0.12), LIT, 0.0, false)
