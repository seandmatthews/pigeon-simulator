class_name TrussBridge
extends RefCounted
## A steel through-truss footbridge for the park trails, drawn through the kit:
## a deck on an abutment at each end, and along each side a truss of weathering
## steel with its posts, X braces and top chord. `from` and `to` are the deck's
## ends, in metres, their `y` the deck's top. Nothing here stands in for a
## building, so the files that use it say what they replace.

const STEEL := Color("#8A3F2C") ## Weathering steel: rust red brown.
const TIMBER := Color("#A07A52") ## A timber deck.
const PLANK_GREY := Color("#B9B5A8") ## A pale concrete deck.
const CONCRETE := Color("#BDB8AA")
const STONE := Color("#9A958A") ## Limestone abutments, weathered grey.


## `width` is the deck's width across; `panels` the truss's bays; `height` the
## truss's height above the deck; `abutment` an abutment's height and depth.
static func build(kit: LandmarkKit, from: Vector3, to: Vector3, width: float, panels: int,
		height: float, steel: Color, deck: Color, stone: Color, abutment: Vector2) -> void:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	var along := flat / length
	var across := Vector3(-along.z, 0.0, along.x)
	var turn := rad_to_deg(atan2(along.x, along.z))
	var middle := (from + to) * 0.5
	kit.box(Vector3(middle.x, from.y - 0.3, middle.z), Vector3(width, 0.3, length), deck, turn)
	for side: float in [-1.0, 1.0]:
		var offset := across * side * (width * 0.5 - 0.12)
		kit.beam(from + offset + Vector3.UP * 0.08, to + offset + Vector3.UP * 0.08, 0.2, steel)
		kit.beam(from + offset + Vector3.UP * height, to + offset + Vector3.UP * height, 0.24, steel)
		for i: int in panels + 1:
			var p := from.lerp(to, i / float(panels)) + offset
			kit.beam(p, p + Vector3.UP * height, 0.16, steel)
			if i < panels:
				var q := from.lerp(to, (i + 1) / float(panels)) + offset
				kit.beam(p + Vector3.UP * 0.08, q + Vector3.UP * height, 0.12, steel)
				kit.beam(p + Vector3.UP * height, q + Vector3.UP * 0.08, 0.12, steel)
	for end: Array in [[from, -1.0], [to, 1.0]]:
		var foot: Vector3 = end[0] + along * end[1] * (abutment.y * 0.5 - 0.3)
		kit.box(Vector3(foot.x, from.y - 0.25 - abutment.x, foot.z),
				Vector3(width + 1.4, abutment.x, abutment.y), stone, turn)
