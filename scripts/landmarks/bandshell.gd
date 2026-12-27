extends RefCounted
## The Durham Bandshell (1935), facing north over its lawn: a great half-round
## hood of dark green copper with raised seams, five pale mint shells stepping
## back inside it to a little door, and a brick pavilion with a bronze grille at
## each side. Plan: OSM way 269752151. The National Register nomination gives a
## 26 ft ceiling and a 50 ft stage; the rest is read off two photographs.

const NAME := "Bandshell"
const AT := Vector2(3360.9, -377.7)
const REPLACES: Array[String] = ["downtown_bandshell", "way/269752151"]
const HEIGHT := 12.0

const COPPER := Color("#4F6E68")
const SEAM := Color("#6F968C")
const BRICK := Color("#A9523F")
const STONE := Color("#E3DCCB")
const MINT: Array[Color] = [Color("#F7F8EC"), Color("#CDEFE2"), Color("#A6E0D3"),
	Color("#7CCDC1"), Color("#58B7AE")]


## One half-round band between two radii, drawn as a ring from `front` back by
## `depth`, its lower edge on the stage.
static func _band(kit: LandmarkKit, z: float, depth: float, outer: float, inner: float,
		face: Color, side: Color, solid: bool) -> void:
	var steps := 18
	for i: int in steps:
		var ring: Array = []
		var back: Array = []
		for p: Vector2 in [Vector2(outer, i), Vector2(outer, i + 1), Vector2(inner, i + 1), Vector2(inner, i)]:
			var a := PI * p.y / steps
			ring.append(Vector3(cos(a) * p.x, sin(a) * p.x, 0))
			back.append(ring[-1] + Vector3(0, 0, depth))
		kit.hull(Vector3(3360.9, 1.2, z), ring, back, side, face, 0.0, solid, {0: side, 2: face})


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var front := -385.2
	kit.box(Vector3(3360.9, 0, -380.4), Vector3(20.6, 1.2, 9.6), BRICK)
	kit.box(Vector3(3360.9, 1.0, -380.6), Vector3(20.8, 0.24, 10.0), STONE)
	## The copper hood, tapering back in three steps, with raised seams.
	_band(kit, front, 2.6, 10.7, 8.5, COPPER, COPPER, true)
	_band(kit, front + 2.6, 2.6, 9.7, 7.4, COPPER, COPPER.darkened(0.1), false)
	_band(kit, front + 5.2, 2.6, 8.0, 5.0, COPPER, COPPER.darkened(0.16), false)
	for i: int in 25:
		var a := PI * (i + 0.5) / 25.0
		var dir := Vector3(cos(a), sin(a), 0)
		var foot := Vector3(3360.9, 1.2, front)
		kit.beam(foot + dir * 8.6 + Vector3(0, 0, -0.05), foot + dir * 10.75 + Vector3(0, 0, -0.05), 0.14, SEAM)
		kit.beam(foot + dir * 10.72, foot + dir * 10.72 + Vector3(0, 0, 2.6), 0.14, SEAM)
	## The nested shells, each a step deeper and a shade greener.
	for i: int in 5:
		var outer := 8.6 - i * 1.35
		_band(kit, front + 0.5 + i * 1.1, 1.3, outer, outer - 1.42, MINT[i], MINT[i].lightened(0.25), false)
	kit.box(Vector3(3360.9, 1.2, front + 6.3), Vector3(5.4, 2.6, 0.4), MINT[4])
	kit.box(Vector3(3360.9, 1.2, front + 6.2), Vector3(1.3, 2.3, 0.2), MINT[1], 0.0, false)
	## The brick pavilions, a bronze grille on each.
	for side: float in [-1.0, 1.0]:
		var x := 3360.9 + side * 10.9
		kit.box(Vector3(x, 0, -383.4), Vector3(4.2, 5.6, 4.2), BRICK)
		kit.box(Vector3(x, 5.6, -383.4), Vector3(4.6, 0.35, 4.6), STONE)
		kit.box(Vector3(x, 3.0, -385.55), Vector3(2.0, 1.9, 0.15), Color("#4A4032"), 0.0, false)
		for i: int in 5:
			kit.beam(Vector3(x - 0.8 + i * 0.4, 3.1, -385.7), Vector3(x - 0.7 + i * 0.35, 4.8, -385.7), 0.09, Color("#B08A4A"))
	kit.box(Vector3(3360.9, 0, -372.8), Vector3(11.3, 4.2, 5.5), BRICK)
	kit.box(Vector3(3360.9, 4.2, -372.8), Vector3(11.7, 0.3, 5.9), STONE)
	kit.crumb(Vector3(3360.9 + 10.9, 5.95, -383.4))
