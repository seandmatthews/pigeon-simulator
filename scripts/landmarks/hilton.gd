extends RefCounted
## Hilton Coliseum (1971): a long concrete octagon whose thick rim flares out
## over a ring of leaning piers and dark recesses, white on top, with the glass
## doors and the name on its south front. Plan: OSM way 180651868 and a public
## aerial for the roof, which is an octagon of about 138 x 88 m. Heights are read
## off a photograph of the south front against the mapped 25 m; the pier pitch
## and the weathered grey-tan of the concrete follow the architect's hero
## photograph (both estimates). The rim's corners are lifted 1.4 m, so it reads
## as a crown from the air.

const NAME := "Hilton"
const AT := Vector2(1271.0, 191.0)
const REPLACES: Array[String] = ["way/180651868"]
const HEIGHT := 25.4

const CONCRETE := Color("#B9B3A4") ## Board-formed concrete, weathered grey-tan.
const PIER := Color("#AAA499")
const RIM := Color("#C3BFB3")
const RECESS := Color("#6E6860")
const SLOT := Color("#3E3B36")
const ROOF := Color("#E9E8E3")
const GLASS := Color("#4B8790")
const PLINTH := Color("#A39D90")


## The octagon `grow` metres out from the wall line, at height `y`.
static func _ring(grow: float, y: float, corner_lift: float = 0.0) -> Array:
	var x := 62.0 + grow
	var z := 37.0 + grow
	var cut := 25.0 + grow * 0.41
	var out: Array = []
	for p: Vector2 in [Vector2(-x, -z + cut), Vector2(-x + cut, -z), Vector2(x - cut, -z), Vector2(x, -z + cut),
			Vector2(x, z - cut), Vector2(x - cut, z), Vector2(-x + cut, z), Vector2(-x, z - cut)]:
		out.append(Vector3(p.x, y + corner_lift, p.y))
	return out


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.hull(Vector3.ZERO, _ring(9.0, 0.0), _ring(7.0, 3.0), PLINTH, PLINTH)
	kit.hull(Vector3.ZERO, _ring(-3.0, 3.0), _ring(-3.0, 15.4), RECESS, RECESS)
	var foot := _ring(1.6, 3.0)
	var head := _ring(4.6, 15.6)
	for side: int in 8:
		var a: Vector3 = foot[side]
		var b: Vector3 = foot[(side + 1) % 8]
		var c: Vector3 = head[(side + 1) % 8]
		var d: Vector3 = head[side]
		var bays := maxi(3, roundi(a.distance_to(b) / 6.5))
		var out := (a + b).normalized()
		out = Vector3(out.x, 0, out.z).normalized()
		for i: int in bays + 1:
			if side == 5 and i > 2 and i < bays - 2: ## The wide bay with the name.
				continue
			var t := float(i) / bays
			kit.beam(a.lerp(b, t), d.lerp(c, t), 2.4, PIER, true)
		## A ledge half way up and the dark slot under the rim.
		var wall_a: Vector3 = _ring(-2.7, 0.0)[side]
		var wall_b: Vector3 = _ring(-2.7, 0.0)[(side + 1) % 8]
		var face := (wall_b - wall_a)
		for band: Array in [[3.0, 3.4, GLASS], [8.6, 3.6, CONCRETE], [13.4, 2.0, SLOT]]:
			kit.quad([wall_a + Vector3.UP * band[0], wall_b + Vector3.UP * band[0],
					wall_b + Vector3.UP * (band[0] + band[1]), wall_a + Vector3.UP * (band[0] + band[1])],
					out * 0.12, band[2])
	## The rim: a flared soffit, a tall smooth fascia, then the shallow white roof.
	kit.hull(Vector3.ZERO, _ring(0.5, 14.6), _ring(7.0, 17.2), CONCRETE, CONCRETE)
	kit.hull(Vector3.ZERO, _ring(7.0, 17.2), _ring(6.2, 21.6, 0.0), RIM, RIM)
	kit.hull(Vector3.ZERO, _ring(5.6, 21.6), _ring(-22.0, 24.0), ROOF, ROOF)
	for corner: int in 8: ## The lifted corners.
		var at: Vector3 = _ring(5.4, 21.4)[corner]
		var toward: Vector3 = _ring(5.4, 21.4)[(corner + 1) % 8]
		var back: Vector3 = _ring(5.4, 21.4)[(corner + 7) % 8]
		var tip := at + Vector3.UP * 1.6
		for run: Vector3 in [toward, back]:
			var end := at + (run - at).normalized() * 14.0
			kit.hull(Vector3.ZERO, [at, end, end * Vector3(0.985, 1, 0.985), at * Vector3(0.985, 1, 0.985)],
					[tip, end + Vector3.UP * 0.1, end * Vector3(0.985, 1, 0.985) + Vector3.UP * 0.1,
					tip * Vector3(0.985, 1, 0.985)], RIM, RIM)
	## The H of plant on the roof.
	for z: float in [-7.0, 7.0]:
		kit.box(Vector3(4, 23.8, z), Vector3(46.0, 1.6, 4.6), Color("#B9BAB6"))
	kit.box(Vector3(4, 23.8, 0), Vector3(4.0, 1.6, 12.0), Color("#B9BAB6"))
	## The south front: doors, the great steps, and the name on the wall.
	kit.box(Vector3(-4, 3.0, 39.0), Vector3(48.0, 4.8, 3.0), GLASS)
	kit.box(Vector3(-4, 7.8, 40.0), Vector3(50.0, 0.8, 6.0), PIER)
	for i: int in 6:
		kit.box(Vector3(-4, 0, 47.0 + i * 1.2), Vector3(26.0, 2.8 - i * 0.45, 1.2), PLINTH)
	kit.box(Vector3(-4, 9.4, 37.6), Vector3(27.0, 5.0, 1.2), CONCRETE, 0.0, false)
	BlockLetters.write(kit, "HILTON COLISEUM", Vector3(-4, 11.9, 38.3), Vector3.RIGHT, Vector3.UP, 2.1, Color("#5C564C"), 0.3)
	kit.crumb(Vector3(4, 25.4, 0))
