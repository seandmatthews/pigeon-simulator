extends RefCounted
## The Scheman Building (1975): long, low and pale, two tall bands of dark glass
## between square concrete piers, under a white roof with two rooftop squares.
## Its covered walk runs south and east to Stephens and Hilton. Plan: OSM way
## 180649660, walks 180652304 and 1085136118. Height estimated from two storeys
## in a photograph of the entrance.

const NAME := "Scheman"
const AT := Vector2(1111.0, 142.7)
const REPLACES: Array[String] = ["way/180649660"]
const HEIGHT := 15.6

const CONCRETE := Color("#DAD8CF")
const GLASS := Color("#4A5B70")
const ROOF := Color("#F1F0EA")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.box(Vector3.ZERO, Vector3(120.0, 12.4, 44.0), GLASS)
	for band: Array in [[0.0, 1.0], [5.2, 2.4], [11.6, 1.6]]:
		kit.box(Vector3(0, band[0], 0), Vector3(125.0, band[1], 49.0), CONCRETE)
	for i: int in 18:
		for z: float in [-24.6, 24.6]:
			kit.box(Vector3(-61.2 + i * 7.2, 0, z), Vector3(1.4, 13.2, 1.8), CONCRETE)
	for i: int in range(1, 7):
		for x: float in [-62.6, 62.6]:
			kit.box(Vector3(x, 0, -24.6 + i * 7.0), Vector3(1.8, 13.2, 1.4), CONCRETE)
	kit.box(Vector3(0, 13.0, 0), Vector3(124.0, 0.5, 48.0), ROOF)
	for x: float in [-22.0, 20.0]:
		kit.box(Vector3(x, 13.5, 0), Vector3(14.0, 1.7, 14.0), Color("#C9CCC9"))
		kit.box(Vector3(x, 15.2, 0), Vector3(9.0, 0.4, 9.0), GLASS)
	BlockLetters.write(kit, "SCHEMAN", Vector3(-30, 12.4, 25.4), Vector3.RIGHT, Vector3.UP, 1.3, Color("#6F7378"), 0.2)
	_walk(kit, Vector2(-61, 28), Vector2(54, 28))
	_walk(kit, Vector2(54, 28), Vector2(54, 52))
	_walk(kit, Vector2(54, 52), Vector2(92, 52))
	_walk(kit, Vector2(-61, 28), Vector2(-61, 86))
	_walk(kit, Vector2(-61, 86), Vector2(-75, 86))
	kit.crumb(Vector3(-22, 15.6, 0))


## A covered walk between two points: deck on columns, flat roof, rail.
static func _walk(kit: LandmarkKit, a: Vector2, b: Vector2) -> void:
	var along := b - a
	var turn := -rad_to_deg(along.angle())
	var mid := (a + b) * 0.5
	var run := along.length() + 6.0
	kit.box(Vector3(mid.x, 4.2, mid.y), Vector3(run, 0.7, 6.0), CONCRETE, turn)
	kit.box(Vector3(mid.x, 8.0, mid.y), Vector3(run + 0.6, 0.6, 6.6), ROOF, turn)
	var side := along.normalized().orthogonal() * 2.7
	var steps := maxi(1, roundi(along.length() / 9.0))
	for i: int in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for s: float in [-1.0, 1.0]:
			kit.box(Vector3(p.x + side.x * s, 0, p.y + side.y * s), Vector3(0.6, 8.0, 0.6), CONCRETE, turn, false)
	for s: float in [-1.0, 1.0]:
		kit.box(Vector3(mid.x + side.x * s, 4.9, mid.y + side.y * s), Vector3(run - 6.0, 1.0, 0.25), CONCRETE, turn, false)
