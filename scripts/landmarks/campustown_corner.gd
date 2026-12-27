extends RefCounted
## Campustown's heart, Welch at Chamberlain: the brick clock tower with its cream
## diamond lattice in the middle of the street, Fire Station 2 with its three
## brown bays and flag, the petrol canopy across the way, and Welch Avenue's
## black lampposts and red banners. Plan: OSM ways 853592605, 231767150 and
## 231767132. The tower's height is read off a photograph as six widths of its
## shaft; ours is a fifth larger so it carries down the street.

const NAME := "CampustownCorner"
const AT := Vector2(1.0, 159.7)
const REPLACES: Array[String] = ["way/853592605", "way/231767150", "way/231767132"]
const HEIGHT := 16.4

const BRICK := Color("#A9563C")
const CREAM := Color("#F1E8D2")
const LIME := Color("#CFC6B2")
const IRON := Color("#26282C")
const TAN := Color("#C08A62")
const BROWN := Color("#5A3E32")
const RED := Color("#C8202F")
const PALE := Color("#F4F2EA")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_clock_tower(kit)
	_fire_station(kit)
	_canopy(kit)
	for i: int in 8: ## Lampposts in pairs, a banner on every one.
		for side: float in [-1.0, 1.0]:
			_lamp(kit, Vector3(side * 7.6, 0, 26.0 + i * 15.0 + (7.0 if i > 5 else 0.0)), side)


static func _clock_tower(kit: LandmarkKit) -> void:
	var foot := Vector3(-0.1, 0, 159.7)
	kit.box(foot, Vector3(2.8, 0.9, 2.8), LIME)
	kit.box(foot + Vector3.UP * 0.9, Vector3(2.5, 8.6, 2.5), BRICK)
	for facing: float in [0.0, 90.0, 180.0, 270.0]:
		for row: int in 5: ## The lattice: crossed cream bars, one diamond a row.
			var y := 1.2 + row * 1.66
			for side: float in [-1.0, 1.0]:
				for half: float in [0.0, 0.83]:
					var way := side if half == 0.0 else -side
					var from := CampusParts.point(foot, facing, 0.0 if half == 0.0 else side * 1.15, y + half, 1.27)
					var to := CampusParts.point(foot, facing, way * 1.15 if half == 0.0 else 0.0, y + half + 0.83, 1.27)
					kit.beam(from, to, 0.15, CREAM)
		kit.box(CampusParts.point(foot, facing, 0, 4.4, 1.3), Vector3(2.2, 0.8, 0.16), IRON, facing, false)
		var dial := CampusParts.point(foot, facing, 0, 11.7, 1.46)
		for face: Array in [[0.98, IRON, 0.06], [0.84, Color("#FFFDF4"), 0.12]]:
			var ring: Array = []
			for i: int in 14:
				ring.append(Vector3(cos(TAU * i / 14.0) * face[0], sin(TAU * i / 14.0) * face[0], 0))
			kit.hull(dial, ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, face[2])),
					face[1], face[1], facing, false)
		var hub := CampusParts.point(dial, facing, 0, 0, 0.16)
		for hand: Vector2 in [Vector2(-0.42, 0.28), Vector2(0.46, 0.42)]:
			kit.beam(hub, CampusParts.point(hub, facing, hand.x, hand.y, 0), 0.1, IRON)
		CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 13.0, 1.4), facing, Vector2(2.2, 0.55), IRON, 0.25)
	kit.box(foot + Vector3.UP * 9.5, Vector3(2.9, 0.35, 2.9), LIME)
	kit.box(foot + Vector3.UP * 9.85, Vector3(2.8, 3.4, 2.8), CREAM)
	kit.box(foot + Vector3.UP * 13.25, Vector3(3.3, 0.3, 3.3), IRON)
	kit.hip(foot + Vector3.UP * 13.55, Vector3(3.0, 1.7, 3.0), IRON, 0.8, 0.0, 0.1, 0.8)
	kit.box(foot + Vector3.UP * 15.2, Vector3(0.12, 1.2, 0.12), IRON, 0.0, false)
	kit.crumb(foot + Vector3(0.0, 15.25, 0.0))


static func _fire_station(kit: LandmarkKit) -> void:
	kit.box(Vector3(36.2, 0, 128.2), Vector3(24.2, 6.2, 16.2), TAN)
	kit.box(Vector3(52.6, 0, 134.2), Vector3(8.6, 4.6, 10.4), TAN)
	kit.box(Vector3(37.7, 0, 137.8), Vector3(21.2, 4.0, 3.2), BROWN)
	kit.box(Vector3(36.2, 6.2, 128.2), Vector3(23.6, 0.1, 15.6), Color("#8A8A86"), 0.0, false)
	for i: int in 3:
		var z := 123.0 + i * 5.2
		kit.box(Vector3(23.9, 0, z), Vector3(0.5, 4.4, 4.4), Color("#4B352B"), 0.0, false)
		for y: float in [1.1, 2.1, 3.1]:
			kit.box(Vector3(23.6, y, z), Vector3(0.1, 0.12, 4.4), BROWN, 0.0, false)
		kit.box(Vector3(23.6, 1.5, z), Vector3(0.14, 0.5, 3.6), Color("#5E7680"), 0.0, false)
		kit.box(Vector3(23.4, 4.4, z), Vector3(1.6, 1.9, 5.0), BROWN)
	## The engine in the open middle bay: a red nose, a white cab roof.
	kit.box(Vector3(23.2, 0.5, 128.2), Vector3(3.0, 2.4, 2.6), RED)
	kit.box(Vector3(23.2, 2.9, 128.2), Vector3(3.0, 0.5, 2.6), PALE, 0.0, false)
	kit.box(Vector3(21.68, 1.7, 128.2), Vector3(0.1, 1.0, 2.2), Color("#2F3A44"), 0.0, false)
	for z: float in [127.1, 129.3]:
		kit.box(Vector3(22.6, 0.0, z), Vector3(1.1, 1.0, 0.4), IRON, 0.0, false)
	kit.patch(PackedVector2Array([Vector2(9.2, 119.6), Vector2(23.6, 119.6), Vector2(23.6, 136.4), Vector2(9.2, 136.4)]),
			0.05, Color("#D3CEC2"))
	BlockLetters.write(kit, "FIRE STATION 2", Vector3(27.0, 3.0, 139.5), Vector3.RIGHT, Vector3.UP, 0.5, CREAM, 0.05)
	## Flag, ring sculpture, bench and the tall name post on the corner.
	var pole := Vector3(20.6, 0, 138.4)
	kit.beam(pole, pole + Vector3.UP * 10.0, 0.16, PALE)
	for way: float in [-0.05, 0.05]:
		for stripe: int in 7:
			kit.panel(pole + Vector3(0, 9.8 - stripe * 0.25, 0), Vector3(3.2, 0, 0), Vector3(0, -0.25, 0),
					Vector3(0, 0, way), RED if stripe % 2 == 0 else PALE)
		kit.panel(pole + Vector3(0, 9.8, 0), Vector3(1.3, 0, 0), Vector3(0, -1.0, 0), Vector3(0, 0, way * 1.6), Color("#2B4A8B"))
	kit.box(Vector3(16.0, 0, 138.2), Vector3(2.4, 0.5, 0.7), Color("#C98B4B"))
	kit.box(Vector3(57.4, 0, 139.4), Vector3(1.2, 7.0, 1.2), BRICK)


static func _canopy(kit: LandmarkKit) -> void:
	kit.box(Vector3(-11.7, 4.6, 167.3), Vector3(8.4, 1.1, 18.4), RED)
	kit.box(Vector3(-11.7, 4.5, 167.3), Vector3(8.2, 0.1, 18.2), PALE, 0.0, false)
	for y: Array in [[4.72, Color("#2E8B4A")], [4.98, Color("#F2C12E")]]:
		kit.box(Vector3(-11.7, y[0], 167.3), Vector3(8.5, 0.22, 18.5), y[1], 0.0, false)
	for z: float in [161.8, 172.8]:
		kit.box(Vector3(-11.7, 0, z), Vector3(0.6, 4.6, 0.6), PALE)
		kit.box(Vector3(-11.7, 0, z + 1.6), Vector3(0.9, 1.7, 1.4), RED)
	kit.box(Vector3(-8.6, 0, 154.6), Vector3(0.3, 7.0, 0.3), IRON)
	kit.box(Vector3(-8.6, 5.4, 154.6), Vector3(0.4, 1.9, 3.4), RED, 0.0, false)


static func _lamp(kit: LandmarkKit, at: Vector3, side: float) -> void:
	kit.beam(at, at + Vector3.UP * 5.6, 0.18, IRON)
	kit.beam(at + Vector3.UP * 5.5, at + Vector3(-side * 1.1, 5.9, 0), 0.12, IRON)
	kit.drum(at + Vector3(-side * 1.1, 4.9, 0), 0.12, 0.34, 0.8, Color("#FFF3C8"), IRON, 6, false)
	for way: float in [-0.05, 0.05]:
		kit.panel(at + Vector3(side * 0.12, 4.9, 0), Vector3(side * 0.85, 0, 0), Vector3(0, -1.7, 0), Vector3(0, 0, way), RED)
