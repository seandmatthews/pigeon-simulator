class_name GreekHouseRecipe
extends RefCounted
## Pieces the eight chapter houses south and east of campus share, each drawn
## through the `LandmarkKit` handed in. `at` is the middle of a piece's foot on
## the wall face and `facing` turns it, with CampusParts' convention: 0 looks
## south (+z), 90 east, 180 north, 270 west. Nothing here writes a letter,
## a crest or a flag: name panels stay blank.

const GLASS := Color("#26303A")
const LAMP := Color("#34363A")


## A columned portico under a flat entablature with a balustraded balcony: a
## stone platform, a stair, `columns` shafts (round, or square when `square`),
## the entablature with its cornice, and a rail along the balcony's front.
## `shaft` runs from the platform top to the entablature.
static func portico(kit: LandmarkKit, at: Vector3, facing: float, width: float,
		depth: float, plinth: float, shaft: float, columns: int, radius: float,
		stone: Color, rail: Color, square: bool = false) -> void:
	var top := plinth + shaft
	kit.box(CampusParts.point(at, facing, 0, 0, depth * 0.5), Vector3(width + 0.6, plinth, depth),
			stone, facing)
	for i: int in 4: ## The stair, in four treads.
		var tread := plinth * (4 - i) / 5.0
		kit.box(CampusParts.point(at, facing, 0, 0, depth + 0.32 + i * 0.36),
				Vector3(width * 0.5, tread, 0.36), stone, facing)
	for i: int in columns:
		var x := lerpf(-width * 0.5 + radius * 1.6, width * 0.5 - radius * 1.6,
				float(i) / (columns - 1))
		var foot := CampusParts.point(at, facing, x, plinth, depth - radius * 1.6)
		if square:
			kit.box(foot + Vector3.UP * 0.15, Vector3(radius * 2.5, 0.3, radius * 2.5), stone, facing, false)
			kit.box(foot + Vector3.UP * (shaft * 0.5 + 0.15), Vector3(radius * 2.0, shaft - 0.3, radius * 2.0),
					stone, facing, false)
			kit.box(foot + Vector3.UP * (shaft - 0.15), Vector3(radius * 2.6, 0.3, radius * 2.6), stone, facing, false)
		else:
			kit.box(foot + Vector3.UP * 0.15, Vector3(radius * 2.6, 0.3, radius * 2.6), stone, facing, false)
			kit.drum(foot + Vector3.UP * 0.3, radius, radius * 0.88, shaft - 0.9, stone, stone, 12, false)
			kit.drum(foot + Vector3.UP * (shaft - 0.6), radius * 0.9, radius * 1.6, 0.6, stone, stone, 8, false)
	kit.box(CampusParts.point(at, facing, 0, top + 0.45, depth * 0.5 + 0.1),
			Vector3(width + 0.5, 0.9, depth + 0.3), stone, facing)
	kit.box(CampusParts.point(at, facing, 0, top + 1.0, depth * 0.5 + 0.15),
			Vector3(width + 1.0, 0.2, depth + 0.6), stone, facing, false)
	balustrade(kit, CampusParts.point(at, facing, 0, top + 1.1, depth + 0.3), facing,
			width + 0.8, 0.95, rail)
	for side: float in [-1.0, 1.0]: ## Two lamps flank the stair.
		var post := CampusParts.point(at, facing, side * (width * 0.5 + 1.4), 0, depth + 2.2)
		kit.drum(post, 0.09, 0.07, 3.0, LAMP, LAMP, 6)
		kit.box(post + Vector3.UP * 3.1, Vector3(0.4, 0.5, 0.4), Color("#F4E6B8"), 0.0, false)


## A rail of balusters along a horizontal run, `height` tall.
static func balustrade(kit: LandmarkKit, at: Vector3, facing: float, length: float,
		height: float, color: Color) -> void:
	kit.box(at + Vector3.UP * (height - 0.08), Vector3(length, 0.16, 0.24), color, facing, false)
	kit.box(at + Vector3.UP * 0.06, Vector3(length, 0.12, 0.2), color, facing, false)
	var n := maxi(2, int(length / 0.6))
	for i: int in n + 1:
		var x := -length * 0.5 + length * i / n
		kit.box(CampusParts.point(at, facing, x, 0.12, 0), Vector3(0.11, height - 0.28, 0.11),
				color, facing, false)


## A window drawn flat on a wall: a trim board with a dark pane inside it.
## `at` is the middle of its sill on the wall face.
static func window(kit: LandmarkKit, at: Vector3, facing: float, width: float, height: float,
		trim: Color, pane: Color = GLASS) -> void:
	kit.box(at + Vector3.UP * (height * 0.5), Vector3(width, height, 0.12), trim, facing, false)
	kit.box(at + Vector3.UP * (height * 0.5), Vector3(maxf(width - 0.3, 0.2), maxf(height - 0.3, 0.2), 0.16),
			pane, facing, false)


## A shed dormer on a roof slope that rises `gradient` metres per metre back
## from its eave: an upright face `width` by `height` whose single roof plane
## runs back `depth` and dies into the slope. `at` is the middle of the face's
## foot, on the slope's eave line.
static func shed_dormer(kit: LandmarkKit, at: Vector3, facing: float, width: float,
		height: float, depth: float, gradient: float, cheek: Color, roof: Color, trim: Color) -> void:
	var half := width * 0.5
	var back := gradient * depth
	var foot := [Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, back, -depth), Vector3(-half, back, -depth)]
	var head := [Vector3(-half, height, 0), Vector3(half, height, 0), Vector3(half, back, -depth), Vector3(-half, back, -depth)]
	kit.hull(at, foot, head, cheek, roof, facing, false)
	window(kit, CampusParts.point(at, facing, 0, height * 0.18, 0), facing,
			width * 0.5, height * 0.6, trim)


## Shutters either side of the windows whose centres sit at `offsets` along a
## face. `at` is the face's middle at the shutters' foot line.
static func shutters(kit: LandmarkKit, at: Vector3, facing: float, offsets: Array,
		size: Vector3, gap: float, color: Color) -> void:
	for dx: float in offsets:
		for side: float in [-1.0, 1.0]:
			kit.box(CampusParts.point(at, facing, dx + side * gap, 0, 0.04), size, color, facing, false)


## A flat disc on a wall, `radius` wide, its centre `at`: a round window.
static func disc(kit: LandmarkKit, at: Vector3, facing: float, radius: float, color: Color) -> void:
	var ring: Array = []
	for i: int in 12:
		var a := TAU * i / 12.0
		ring.append(Vector3(cos(a) * radius, sin(a) * radius, 0.0))
	kit.hull(at, ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, 0.08)),
			color, color, facing, false)


## A chimney `size` square rising from `at` (its foot) to `top`, with a cap.
static func chimney(kit: LandmarkKit, at: Vector3, size: Vector2, top: float, brick: Color,
		cap: Color) -> void:
	kit.box(at, Vector3(size.x, top - 0.25 - at.y, size.y), brick)
	kit.box(Vector3(at.x, top - 0.25, at.z), Vector3(size.x + 0.3, 0.25, size.y + 0.3), cap)


## Cream boards along a gable's two raking edges. `at` is the middle of the
## gable's foot on the wall face; the gable is `width` wide and `rise` tall.
static func bargeboards(kit: LandmarkKit, at: Vector3, facing: float, width: float,
		rise: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		kit.beam(CampusParts.point(at, facing, side * (width * 0.5 + 0.3), 0.0, 0.12),
				CampusParts.point(at, facing, 0, rise + 0.35, 0.12), 0.32, color)


## Blank white blocks on a lawn, standing in for a chapter's lawn letters.
static func lawn_blocks(kit: LandmarkKit, at: Vector3, facing: float, widths: Array,
		height: float, color: Color) -> void:
	var x := 0.0
	for w: float in widths:
		kit.box(CampusParts.point(at, facing, x + w * 0.5, 0, 0), Vector3(w, height, 0.45), color, facing)
		x += w + 0.45


## The centres of the window bays the facade shader draws on a face `width`
## wide, as offsets from the face's middle (the shader centres its bays).
static func bay_offsets(width: float) -> Array:
	var bays := maxi(1, floori((width - 0.6) / 3.6))
	var out: Array = []
	var pitch := width / bays
	for c: int in bays:
		out.append(((c + 0.5) - bays * 0.5) * pitch)
	return out
