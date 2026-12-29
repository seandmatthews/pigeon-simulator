extends RefCounted
## Jack Trice Stadium (1975): two decks of cardinal seats round the field, the
## three-finned press tower over the west side, the glass club and grey
## scoreboard box closing the south end, and at the north end a lawn, a low grey
## club, the black back of the videoboard and the curved concourse (2021).
## Plan: OSM ways 613735866, 183039624, 613735869 and 42501390, corrected on the
## architect's before and after aerials: way 42501390 still carries the name of
## the torn-down Jacobson building but outlines the north club. Heights are read
## off photographs of each side, good to about 2 m. Units are metres from the
## middle of the field.

const NAME := "JackTrice"
const AT := Vector2(1190.0, 977.0)
const REPLACES: Array[String] = ["way/613735866", "way/183039624", "way/613735869", "way/42501390"]
const HEIGHT := 44.0

const CARDINAL := Color("#C8102E")
const CARDINAL_DARK := Color("#A50D26")
const GOLD := Color("#F1BE48")
const CONCRETE := Color("#C9C5B9")
const CONCRETE_DARK := Color("#A9A79E")
const SHADE := Color("#4A4B4D")
const STEEL := Color("#DADCDB")
const AISLE := Color("#D9D5CB")
const LAWN := Color("#79B24C")
const TURF := Color("#4F9A45")
const TURF_LIGHT := Color("#59A64D")
const WHITE := Color("#F7F6F0")
const GLASS := Color("#3D495F")
const BLACK := Color("#1B1D22")
const PAVING := Color("#D8D3C8")
const BRONZE := Color("#5B4630")

const NORTH := -68.0 ## Where both decks stop.


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	_field(kit)
	_bowl(kit)
	_press_tower(kit)
	_south_end(kit)
	_north_end(kit)
	_plaza(kit)
	for rack: Array in [[-88.0, -50.0, 90.0], [-88.0, 62.0, 90.0], [92.0, -50.0, 270.0], [92.0, 62.0, 270.0]]:
		_light_rack(kit, Vector3(rack[0], 22.0, rack[1]), rack[2])
	kit.crumb(Vector3(-92.0, 36.6, 4.0))


## Half of the bowl's plan, as 34 points from the north-west end round the south
## to the north-east. Every ring has its points in the same places, so a deck is
## the strip between two of them.
static func _ring(west: float, east: float, south: float, radius: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: int in 9:
		out.append(Vector2(west, lerpf(NORTH, south - radius, i / 8.0)))
	for i: int in range(1, 6):
		var a := PI * 0.5 * i / 6.0
		out.append(Vector2(west + radius * (1.0 - cos(a)), south - radius * (1.0 - sin(a))))
	for i: int in 6:
		out.append(Vector2(lerpf(west + radius, east - radius, i / 5.0), south))
	for i: int in range(5, 0, -1):
		var a := PI * 0.5 * i / 6.0
		out.append(Vector2(east - radius * (1.0 - cos(a)), south - radius * (1.0 - sin(a))))
	for i: int in 9:
		out.append(Vector2(east, lerpf(south - radius, NORTH, i / 8.0)))
	return out


static func _at(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _bowl(kit: LandmarkKit) -> void:
	var front := _ring(-33.0, 33.0, 68.0, 16.0)
	var back := _ring(-58.0, 60.0, 93.0, 34.0)
	var lip := _ring(-56.0, 58.0, 91.0, 33.0)
	var rim := _ring(-86.0, 90.0, 122.0, 60.0)
	var parapet := _ring(-87.2, 91.2, 123.2, 61.0)
	var toe := _ring(-94.0, 98.0, 130.0, 66.0)
	for i: int in front.size() - 1:
		_deck(kit, [front[i], front[i + 1]], [back[i], back[i + 1]], 2.2, 11.0, 0.0, 5)
		## The club band behind the lower deck, and its long red and white fascia.
		kit.hull(Vector3.ZERO, [_at(back[i], 11.0), _at(back[i + 1], 11.0), _at(rim[i + 1].lerp(back[i + 1], 0.7), 11.0),
				_at(rim[i].lerp(back[i], 0.7), 11.0)], [_at(back[i], 13.4), _at(back[i + 1], 13.4),
				_at(rim[i + 1].lerp(back[i + 1], 0.7), 13.4), _at(rim[i].lerp(back[i], 0.7), 13.4)], SHADE, SHADE)
		## Ground under the stands rises as a grass bank to the concourse.
		kit.hull(Vector3.ZERO, [_at(toe[i], 0.0), _at(toe[i + 1], 0.0), _at(back[i + 1], 0.0), _at(back[i], 0.0)],
				[_at(rim[i], 4.4), _at(rim[i + 1], 4.4), _at(back[i + 1], 4.4), _at(back[i], 4.4)], LAWN, CONCRETE_DARK)
		if i > 13 and i < 19: ## The south middle belongs to the club.
			continue
		_deck(kit, [lip[i], lip[i + 1]], [rim[i], rim[i + 1]], 13.2, 22.4, 12.2, 4)
		## The rim band all round, over open steel.
		kit.hull(Vector3.ZERO, [_at(rim[i], 20.4), _at(rim[i + 1], 20.4), _at(parapet[i + 1], 20.4), _at(parapet[i], 20.4)],
				[_at(rim[i], 24.0), _at(rim[i + 1], 24.0), _at(parapet[i + 1], 24.0), _at(parapet[i], 24.0)],
				CONCRETE_DARK, CONCRETE_DARK, 0.0, true, {2: CONCRETE})
		kit.beam(_at(rim[i], 4.0), _at(rim[i], 21.0), 1.0, STEEL)
		if i % 2 == 0:
			kit.beam(_at(rim[i], 20.4), _at(back[i], 11.6), 0.9, STEEL)
	## Pennants along the rim, half as large again as life.
	for i: int in range(1, rim.size() - 1, 3):
		if i > 12 and i < 20:
			continue
		var foot := _at(rim[i], 24.0)
		kit.beam(foot, foot + Vector3.UP * 4.6, 0.14, STEEL)
		var fly := GOLD if i % 2 == 1 else CARDINAL
		kit.panel(foot + Vector3(0, 4.5, 0), Vector3(0, 0, 2.4), Vector3(0, -1.3, 0), Vector3(0.09, 0, 0), fly)
		kit.panel(foot + Vector3(0, 4.5, 0), Vector3(0, 0, 2.4), Vector3(0, -1.3, 0), Vector3(-0.09, 0, 0), fly)
	## The name on both long sides, and one word in gold seats on the
	## west deck. The real words are the university's marks; ours are the town's name.
	BlockLetters.write(kit, "JACK TRICE STADIUM", Vector3(-87.4, 22.2, -40.0), Vector3(0, 0, 1),
			Vector3.UP, 2.4, CARDINAL, 0.09)
	BlockLetters.write(kit, "JACK TRICE STADIUM", Vector3(91.4, 22.2, 0.0), Vector3(0, 0, -1),
			Vector3.UP, 2.4, CARDINAL, 0.09)
	var climb := Vector3(-30.0, 9.2, 0.0).normalized()
	BlockLetters.write(kit, "AMES", Vector3(-71.0, 17.98, 0.0), Vector3(0, 0, -1), climb, 19.0, GOLD, 0.09)


## One bay of seats between a low edge and a high edge. `under` above 0 leaves
## the deck hanging, as deep as the gap from `under` to its front lip.
static func _deck(kit: LandmarkKit, low: Array, high: Array, y0: float, y1: float, under: float,
		rows: int) -> void:
	var a := _at(low[0], y0)
	var b := _at(low[1], y0)
	var c := _at(high[1], y1)
	var d := _at(high[0], y1)
	var drop := y0 - under
	var foot := [_at(low[0], under), _at(low[1], under), _at(high[1], y1 - drop if under > 0.0 else 0.0),
			_at(high[0], y1 - drop if under > 0.0 else 0.0)]
	kit.hull(Vector3.ZERO, foot, [a, b, c, d], CONCRETE, CARDINAL, 0.0, true, {0: CARDINAL, 2: CONCRETE_DARK})
	kit.slope([a, b], [d, c], 3)
	var up := (b - a).cross(d - a).normalized()
	up = up if up.y > 0.0 else -up
	for r: int in rows: ## Darker rows, so the slope reads as benches.
		var t := (r + 0.55) / rows
		var u := (r + 1.0) / rows
		kit.quad([a.lerp(d, t), b.lerp(c, t), b.lerp(c, u), a.lerp(d, u)], up * 0.05, CARDINAL_DARK)
	var side := (b - a).normalized() * 0.55
	kit.quad([a - side, a + side, d + side, d - side], up * 0.12, AISLE)


static func _field(kit: LandmarkKit) -> void:
	kit.box(Vector3(0, 0, 0), Vector3(66.0, 0.3, 137.0), Color("#5E6266"))
	kit.box(Vector3(0, 0, 0), Vector3(56.0, 0.36, 122.0), TURF)
	for i: int in 10: ## Mown stripes, ten yards each.
		if i % 2 == 0:
			_paint(kit, 0.0, -41.15 + i * 9.144, 48.8, 9.144, 0.40, TURF_LIGHT)
	for end: float in [-1.0, 1.0]:
		_paint(kit, 0.0, end * 50.29, 48.8, 9.144, 0.40, CARDINAL)
		_paint(kit, end * 24.6, 0.0, 0.6, 110.6, 0.44, WHITE)
		_paint(kit, 0.0, end * 55.0, 49.8, 0.6, 0.44, WHITE)
		## The goalpost: a gooseneck, a crossbar, two uprights.
		var foot := Vector3(0, 0.3, end * 57.0)
		kit.beam(foot, foot + Vector3.UP * 3.1, 0.4, GOLD)
		kit.beam(foot + Vector3.UP * 3.0, Vector3(0, 3.35, end * 55.0), 0.35, GOLD)
		kit.beam(Vector3(-2.85, 3.35, end * 55.0), Vector3(2.85, 3.35, end * 55.0), 0.3, GOLD)
		for x: float in [-2.85, 2.85]:
			kit.beam(Vector3(x, 3.3, end * 55.0), Vector3(x, 12.5, end * 55.0), 0.28, GOLD)
		BlockLetters.write(kit, "AMES" if end < 0.0 else "IOWA", Vector3(0, 0.42, end * 50.29), Vector3(-end, 0, 0),
				Vector3(0, 0, end), 6.4, GOLD, 0.05)
	for i: int in 11:
		_paint(kit, 0.0, -45.72 + i * 9.144, 48.8, 0.5, 0.44, WHITE)
	for i: int in range(1, 10): ## Yard numbers down both sides.
		var yards := str(mini(i, 10 - i) * 10)
		for side: float in [-1.0, 1.0]:
			BlockLetters.write(kit, yards, Vector3(side * 17.0, 0.42, -45.72 + i * 9.144), Vector3(0, 0, -side),
					Vector3(-side, 0, 0), 3.4, WHITE, 0.03)


static func _paint(kit: LandmarkKit, x: float, z: float, w: float, d: float, y: float, color: Color) -> void:
	kit.quad([Vector3(x - w * 0.5, y, z - d * 0.5), Vector3(x + w * 0.5, y, z - d * 0.5),
			Vector3(x + w * 0.5, y, z + d * 0.5), Vector3(x - w * 0.5, y, z + d * 0.5)], Vector3.ZERO, color)


## Three concrete fins with blank boxes slung between them outside, and four
## bands of dark glass over the seats inside.
static func _press_tower(kit: LandmarkKit) -> void:
	for fin: Array in [[-11.0, 38.6], [4.0, 37.4], [19.0, 38.6]]:
		kit.box(Vector3(-99.0, 0, fin[0]), Vector3(9.0, fin[1], 3.6), CONCRETE)
	for z: float in [-3.5, 11.5]:
		kit.box(Vector3(-97.6, 16.0, z), Vector3(8.0, 18.0, 11.4), CONCRETE_DARK)
		kit.box(Vector3(-101.7, 18.0, z + 5.2), Vector3(0.3, 14.0, 0.8), BLACK, 0.0, false)
	for z: float in [-16.0, 24.0]:
		kit.box(Vector3(-97.6, 18.0, z), Vector3(8.0, 17.0, 6.4), CONCRETE)
	kit.facade(Vector3(-90.6, 24.0, 4.0), Vector3(11.0, 12.0, 41.0), GLASS, "curtain", 4, STEEL)
	for i: int in 5:
		kit.box(Vector3(-90.4, 23.6 + i * 3.05, 4.0), Vector3(11.8, 0.55, 41.8), STEEL, 0.0, false)
	kit.box(Vector3(-91.0, 36.0, 4.0), Vector3(12.4, 0.6, 42.4), STEEL)
	kit.box(Vector3(-94.0, 36.6, -6.0), Vector3(5.0, 3.0, 7.0), CONCRETE)
	for flag: Array in [[-12.0, Color("#3557A5"), CARDINAL], [20.0, Color("#3557A5"), WHITE]]:
		var foot := Vector3(-88.0, 36.6, flag[0])
		kit.beam(foot, foot + Vector3.UP * 7.3, 0.18, STEEL)
		for way: float in [-1.0, 1.0]:
			kit.panel(foot + Vector3(0, 7.2, 0), Vector3(0, 0, 1.5), Vector3(0, -2.4, 0), Vector3(way * 0.09, 0, 0), flag[1])
			kit.panel(foot + Vector3(0, 7.2, 1.5), Vector3(0, 0, 2.7), Vector3(0, -2.4, 0), Vector3(way * 0.09, 0, 0), flag[2])


static func _south_end(kit: LandmarkKit) -> void:
	kit.box(Vector3(2, 0, 119.0), Vector3(74.0, 4.4, 36.0), Color("#B7A98F"))
	kit.facade(Vector3(2, 4.4, 118.0), Vector3(66.0, 9.4, 30.0), Color("#7F9BB4"), "curtain", 2, STEEL)
	for x: float in [-34.0, 38.0]:
		kit.box(Vector3(x, 0, 122.0), Vector3(8.0, 12.6, 22.0), Color("#C3B498"))
	kit.box(Vector3(2, 13.8, 120.0), Vector3(76.0, 1.0, 40.0), WHITE)
	kit.box(Vector3(2, 14.8, 112.0), Vector3(46.0, 9.6, 9.0), Color("#6A7078"))
	kit.box(Vector3(2, 24.4, 112.0), Vector3(12.0, 1.8, 7.0), Color("#5A6067"))
	BlockLetters.write(kit, "JACK TRICE", Vector3(2, 19.6, 116.5), Vector3(1, 0, 0), Vector3.UP, 4.6, WHITE, 0.09)
	_screen(kit, Vector3(2, 19.8, 107.4), -1.0)
	## The broad steps down to the south gate.
	for i: int in 7:
		kit.box(Vector3(2, 0, 137.6 + i * 1.3), Vector3(34.0, 4.0 - i * 0.56, 1.3), PAVING)


## A lit scoreboard: a play diagram in cardinal and gold, no real footage.
static func _screen(kit: LandmarkKit, at: Vector3, facing: float) -> void:
	kit.panel(at + Vector3(-15, 4, 0), Vector3(30, 0, 0), Vector3(0, -8, 0), Vector3(0, 0, facing * 0.2), BLACK)
	kit.panel(at + Vector3(-9.6, 3.4, 0), Vector3(19.2, 0, 0), Vector3(0, -6.8, 0), Vector3(0, 0, facing * 0.3), Color("#F5E3A8"))
	BlockLetters.write(kit, "COO", at + Vector3(0, 0, facing * 0.3), Vector3(facing, 0, 0), Vector3.UP, 4.6,
			CARDINAL, 0.09)
	for x: float in [-12.3, 12.3]:
		kit.panel(at + Vector3(x - 2.1, 3.4, 0), Vector3(4.2, 0, 0), Vector3(0, -6.8, 0), Vector3(0, 0, facing * 0.3), CARDINAL)


static func _north_end(kit: LandmarkKit) -> void:
	## The low grey club: two broad slopes and a glass prism along the ridge.
	kit.facade(Vector3(-1, 0, -111.0), Vector3(44.0, 6.4, 58.0), Color("#B9AE99"), "ribbon", 1, STEEL)
	kit.hull(Vector3(-1, 6.4, -111.0), [Vector3(-23.5, 0, -30), Vector3(23.5, 0, -30), Vector3(23.5, 0, 30), Vector3(-23.5, 0, 30)],
			[Vector3(-3, 4.2, -30), Vector3(3, 4.2, -30), Vector3(3, 4.2, 30), Vector3(-3, 4.2, 30)],
			Color("#9BA2A7"), Color("#9BA2A7"), 0.0, true, {0: GLASS, 2: GLASS})
	kit.gable(Vector3(-1, 10.4, -111.0), Vector3(56.0, 3.0, 6.0), Color("#A9CBD6"), Color("#CFE4EA"), 90.0, 0.4)
	## The videoboard: black to the plaza, lit to the field, on two lattice legs.
	kit.box(Vector3(0, 13.4, -78.0), Vector3(32.0, 12.0, 2.6), BLACK)
	kit.box(Vector3(0, 25.4, -78.0), Vector3(12.0, 1.8, 2.4), BLACK)
	for x: float in [-17.4, 17.4]:
		for corner: Vector2 in [Vector2(-1.2, -1.2), Vector2(1.2, -1.2), Vector2(-1.2, 1.2), Vector2(1.2, 1.2)]:
			kit.beam(Vector3(x + corner.x, 0, -78.0 + corner.y), Vector3(x + corner.x, 27.0, -78.0 + corner.y), 0.35, Color("#6B7076"))
		for i: int in 6:
			var lean := 1.2 if i % 2 == 0 else -1.2
			for z: float in [-79.2, -76.8]:
				kit.beam(Vector3(x - lean, i * 4.5, z), Vector3(x + lean, i * 4.5 + 4.5, z), 0.22, Color("#6B7076"))
	BlockLetters.write(kit, "JACK TRICE", Vector3(0, 21.6, -79.4), Vector3(-1, 0, 0), Vector3.UP, 3.2, WHITE, 0.09)
	BlockLetters.write(kit, "STADIUM", Vector3(0, 17.0, -79.4), Vector3(-1, 0, 0), Vector3.UP, 3.2, GOLD, 0.09)
	_screen(kit, Vector3(0, 19.4, -76.6), 1.0)
	## Lawn corners inside the curved concourse, and the concourse itself.
	var arc: Array[Vector2] = []
	var inner: Array[Vector2] = []
	var outer: Array[Vector2] = []
	for i: int in 21:
		var a := PI * i / 20.0
		inner.append(Vector2(2.0 - cos(a) * 74.0, -86.0 - sin(a) * 54.0))
		arc.append(Vector2(2.0 - cos(a) * 82.0, -86.0 - sin(a) * 61.0))
		outer.append(Vector2(2.0 - cos(a) * 83.0, -86.0 - sin(a) * 62.0))
	for i: int in 20:
		var club := i > 6 and i < 13
		if not club:
			var near := Vector2(-24.0 if i < 10 else 24.0, clampf(inner[i].y, -140.0, -70.0))
			var next := Vector2(near.x, clampf(inner[i + 1].y, -140.0, -70.0))
			kit.hull(Vector3.ZERO, [_at(inner[i], 0), _at(inner[i + 1], 0), _at(next, 0), _at(near, 0)],
					[_at(inner[i], 6.6), _at(inner[i + 1], 6.6), _at(next, 1.0), _at(near, 1.0)], LAWN, LAWN)
		kit.hull(Vector3.ZERO, [_at(inner[i], 0), _at(inner[i + 1], 0), _at(arc[i + 1], 0), _at(arc[i], 0)],
				[_at(inner[i], 7.2), _at(inner[i + 1], 7.2), _at(arc[i + 1], 7.2), _at(arc[i], 7.2)], CONCRETE, PAVING)
		kit.hull(Vector3.ZERO, [_at(arc[i], 6.4), _at(arc[i + 1], 6.4), _at(outer[i + 1], 6.4), _at(outer[i], 6.4)],
				[_at(arc[i], 8.4), _at(arc[i + 1], 8.4), _at(outer[i + 1], 8.4), _at(outer[i], 8.4)], WHITE, WHITE)
	for side: float in [-1.0, 1.0]: ## Lawn between the stands and the first concourse bay.
		kit.quad([Vector3(side * 34, 0.12, -68), Vector3(side * 78, 0.12, -68), Vector3(side * 74, 0.12, -86),
				Vector3(side * 24, 0.12, -86)], Vector3.ZERO, LAWN)


## Albaugh Family Plaza, and the statue of Jack Trice: a quiet standing figure
## leaning into play, with no attempt at a likeness.
static func _plaza(kit: LandmarkKit) -> void:
	kit.quad([Vector3(-57, 0.10, -224), Vector3(66, 0.10, -224), Vector3(80, 0.10, -150), Vector3(-70, 0.10, -134)],
			Vector3.ZERO, PAVING)
	for bed: Rect2 in [Rect2(-15, -222, 28, 27), Rect2(-15, -190, 28, 22), Rect2(-55, -216, 32, 20), Rect2(-55, -190, 32, 22),
			Rect2(22, -216, 10, 20), Rect2(22, -190, 10, 22)]:
		kit.quad(_corners(bed.grow(1.2), 0.14), Vector3.ZERO, Color("#6E7276"))
		kit.quad(_corners(bed, 0.18), Vector3.ZERO, LAWN)
	for i: int in 3: ## The striped canopies.
		var at := Vector3(38.0 + i * 5.0, 0, -160.0 - i * 13.0)
		for z: float in [-4.6, 4.6]:
			kit.beam(at + Vector3(0, 0, z), at + Vector3(0, 3.0, z), 0.3, STEEL)
		kit.box(at + Vector3(0, 3.0, 0), Vector3(6.4, 0.35, 11.2), CARDINAL, 0.0, false)
		for s: int in 4:
			_paint(kit, at.x, at.z - 3.5 + s * 2.8, 6.4, 1.4, 3.42, GOLD)
	var foot := Vector3(58, 0, -160)
	kit.box(foot, Vector3(8.0, 0.24, 8.0), Color("#B9B4A8"))
	kit.box(foot + Vector3.UP * 0.2, Vector3(2.4, 1.2, 2.4), Color("#7A7872"))
	kit.beam(foot + Vector3(-0.35, 1.4, -0.3), foot + Vector3(-0.2, 2.5, 0.0), 0.36, BRONZE)
	kit.beam(foot + Vector3(0.35, 1.4, 0.4), foot + Vector3(0.2, 2.5, 0.0), 0.36, BRONZE)
	kit.beam(foot + Vector3(0, 2.4, 0), foot + Vector3(0, 3.5, 0.35), 0.72, BRONZE)
	kit.beam(foot + Vector3(-0.45, 3.3, 0.3), foot + Vector3(-0.55, 2.4, 0.75), 0.24, BRONZE)
	kit.beam(foot + Vector3(0.45, 3.3, 0.3), foot + Vector3(0.55, 2.5, 0.8), 0.24, BRONZE)
	kit.dome(foot + Vector3(0, 3.5, 0.45), 0.3, 0.55, BRONZE, 10, 4, false)


static func _corners(r: Rect2, y: float) -> Array:
	return [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y),
			Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]


## Two bent masts carrying a wide bank of lamps, lit side to the field.
static func _light_rack(kit: LandmarkKit, at: Vector3, turn: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(turn))
	for z: float in [-5.0, 5.0]:
		kit.beam(at + out * Vector3(z, 0, -1.0), at + out * Vector3(z, 11.0, 0), 0.5, STEEL)
	for row: int in 2:
		kit.beam(at + out * Vector3(-9.0, 10.6 + row * 2.0, 0), at + out * Vector3(9.0, 10.6 + row * 2.0, 0), 0.4, STEEL)
		for i: int in 10:
			var lamp := at + out * Vector3(-8.1 + i * 1.8, 10.5 + row * 2.0, 0.5)
			kit.panel(lamp + out * Vector3(-0.65, 1.3, 0), out * Vector3(1.3, 0, 0), Vector3(0, -1.3, 0),
					out * Vector3(0, 0, 0.09), Color("#FFF6D6"))
			kit.panel(lamp + out * Vector3(-0.65, 1.3, -0.4), out * Vector3(1.3, 0, 0), Vector3(0, -1.3, 0),
					out * Vector3(0, 0, -0.09), Color("#8A8D8A"))
