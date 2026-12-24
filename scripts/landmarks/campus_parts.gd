class_name CampusParts
extends RefCounted
## Pieces the older campus halls share: a columned portico with its stair, a
## band of round-headed arches, a dormer. Everything is drawn through the
## `LandmarkKit` handed in. `facing` turns the piece: 0 looks south (+z), 90
## east, 180 north, 270 west. `at` is the middle of its foot on the wall face.

const DARK := Color("#2F3A44") ## Glass in the shade of a porch.


## A point `right`, `up` and `out` metres from `at`, for a piece facing `facing`.
static func point(at: Vector3, facing: float, right: float, up: float, out: float) -> Vector3:
	return at + Basis(Vector3.UP, deg_to_rad(facing)) * Vector3(right, up, out)


## A temple front: plinth and stair, round columns, entablature, pediment.
static func portico(kit: LandmarkKit, at: Vector3, facing: float, width: float, depth: float,
		plinth: float, shaft: float, columns: int, radius: float, pediment: float,
		stone: Color, trim: Color) -> void:
	var top := plinth + shaft
	kit.box(at + Vector3.ZERO, Vector3(width, top, 0.6), stone, facing)
	kit.box(point(at, facing, 0, 0, depth * 0.5), Vector3(width, plinth, depth), trim, facing)
	for i: int in 6: ## The stair, in six wide treads.
		var tread := plinth * (6 - i) / 7.0
		kit.box(point(at, facing, 0, 0, depth + 0.5 + i * plinth * 0.28),
				Vector3(width * 0.8, tread, plinth * 0.28), stone, facing)
	for side: float in [-1.0, 1.0]: ## Cheek walls with a lamp on each.
		var run := plinth * 1.4
		kit.box(point(at, facing, side * width * 0.45, 0, depth + run * 0.5),
				Vector3(width * 0.1, plinth * 0.8, run), trim, facing)
		kit.drum(point(at, facing, side * width * 0.45, plinth * 0.8, depth + run * 0.6),
				0.14, 0.1, 2.6, Color("#4A5058"), Color("#4A5058"), 6, false)
		kit.dome(point(at, facing, side * width * 0.45, plinth * 0.8 + 2.6, depth + run * 0.6),
				0.45, 0.8, Color("#FFF3C8"), 8, 3, false)
	## The shaded wall behind: a tall door and windows on every floor.
	kit.box(point(at, facing, 0, plinth, 0.35), Vector3(2.6, 3.6, 0.2), Color("#7A4A2C"), facing, false)
	for level: int in 3:
		for x: float in [-1.0, 0.0, 1.0]:
			if level == 0 and x == 0.0:
				continue
			kit.box(point(at, facing, x * width * 0.29, plinth + 0.9 + level * shaft * 0.31, 0.35),
					Vector3(1.6, shaft * 0.2, 0.15), DARK, facing, false)
	for i: int in columns:
		var x := lerpf(-width * 0.5 + radius * 1.6, width * 0.5 - radius * 1.6,
				float(i) / (columns - 1))
		var foot := point(at, facing, x, plinth, depth - radius * 1.7)
		kit.box(foot, Vector3(radius * 2.7, 0.5, radius * 2.7), trim, facing, false)
		kit.drum(foot + Vector3.UP * 0.5, radius, radius * 0.86, shaft - 1.6, trim, trim, 12)
		kit.drum(foot + Vector3.UP * (shaft - 1.1), radius * 0.9, radius * 1.6, 1.1, trim, trim, 8, false)
	kit.box(point(at, facing, 0, top, depth * 0.5), Vector3(width, 1.9, depth), stone, facing)
	kit.box(point(at, facing, 0, top + 1.9, depth * 0.5 + 0.1),
			Vector3(width + 1.0, 0.4, depth + 0.8), trim, facing, false)
	kit.gable(point(at, facing, 0, top + 2.3, depth * 0.5), Vector3(depth, pediment, width),
			trim, stone, facing + 90.0, 0.5)
	## A sunk panel in the pediment, so the triangle reads from a distance.
	var half := width * 0.36
	var tri := [Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(0, pediment * 0.66, 0)]
	kit.hull(point(at, facing, 0, top + 2.6, depth + 0.52), tri,
			tri.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, 0.06)),
			stone.darkened(0.28), stone.darkened(0.28), facing, false)


## A round-headed opening drawn flat on a wall: `size` is width and full height.
static func arch(kit: LandmarkKit, at: Vector3, facing: float, size: Vector2, color: Color,
		proud: float = 0.08) -> void:
	var ring: Array = [Vector3(-size.x * 0.5, 0, 0), Vector3(size.x * 0.5, 0, 0)]
	for i: int in 9:
		var a := PI * i / 8.0
		ring.append(Vector3(cos(a) * size.x * 0.5, size.y - size.x * 0.5 + sin(a) * size.x * 0.5, 0))
	kit.hull(at, ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, proud)),
			color, color, facing, false)


## A dormer window on a roof slope: a small box with its own gable.
static func dormer(kit: LandmarkKit, at: Vector3, facing: float, size: Vector3, cheek: Color,
		roof: Color, trim: Color) -> void:
	kit.box(at, size, cheek, facing, false)
	kit.box(point(at, facing, 0, size.y * 0.18, size.z * 0.5), Vector3(size.x * 0.78, size.y * 0.7, 0.12),
			trim, facing, false)
	kit.box(point(at, facing, 0, size.y * 0.25, size.z * 0.5 + 0.06),
			Vector3(size.x * 0.62, size.y * 0.56, 0.12), DARK, facing, false)
	kit.gable(at + Vector3.UP * size.y, Vector3(size.z, size.x * 0.42, size.x), roof, cheek,
			facing + 90.0, 0.25, false)


## Joined wings with real windows, one block for each `[x, z, width, depth]`.
static func wings(kit: LandmarkKit, plan: Array, height: float, wall: Color, style: String,
		storeys: int, trim: Color, roof: Color, turn: float = 0.0) -> void:
	for w: Array in plan:
		kit.facade(Vector3(w[0], 0, w[1]), Vector3(w[2], height, w[3]), wall, style, storeys, trim, roof, turn)
