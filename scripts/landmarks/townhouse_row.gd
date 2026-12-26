class_name TownhouseRow
extends RefCounted
## One University Village townhouse row (ISU family housing, 1965 and 1968): a
## storey of red-brown brick under a near-vertical wall of grey wood shingles,
## broken at every unit by a narrow slot (a white-framed window over a brick
## pier), a dark fascia at the eave, a low ridge behind, and a fence of
## weathered grey boards across the street front. Read off one Iowa State Daily
## photograph of a row in daylight (unit 151). The back of a row and the roof
## behind the shingle wall are not in it: the back gets the same shingle wall
## with no slots, the roof a low ridge. The wall leans in round the ends too (P). `row` is [middle x, middle z, length,
## depth, yaw, street side]: metres, the row's long axis along the yawed +x,
## and the slots, doors and fence on the +z face for 1 or the -z face for -1.

const BRICK := Color("#8E4E3E")
const SHINGLE := Color("#716E69") ## Weathered wood: a warm grey (P).
const ROOF := Color("#565450")
const FASCIA := Color("#3A3230")
const FRAME := Color("#F0F0EC")
const GLASS := Color("#A8BCCC")
const DOOR := Color("#2E2A28")
const BOARDS: Array[Color] = [Color("#A29C90"), Color("#ADA89C"), Color("#969186")] ## Silvered boards (P).

const EAVE := 3.0 ## The brick storey (P).
const RISE := 3.6 ## The shingle wall (P: a fifth taller than the brick storey).
const RIDGE := 0.5 ## The low ridge behind it (E).
const TOP := EAVE + RISE + RIDGE
const UNIT := 3.9 ## A 3.2 m shingle panel and a 0.7 m slot (P).
const FLARE := 0.45 ## The fascia, and the shingle wall's foot, stand this far out.
const LEAN := 0.75 ## The foot to the head of the shingle wall over RISE: 78 degrees (P).
const SLOT := 0.75 ## The slot column's width; its window is 1.95 m over a brick pier.


static func build(kit: LandmarkKit, row: Array) -> void:
	kit.frame(Vector2(row[0], row[1]), row[4])
	var length: float = row[2]
	var depth: float = row[3]
	var side: float = row[5]
	var half := length * 0.5
	var foot := depth * 0.5 + FLARE
	var head := depth * 0.5 + FLARE - LEAN
	kit.facade(Vector3.ZERO, Vector3(length, EAVE, depth), BRICK, "punched", 1, FASCIA, ROOF)
	## The shingle wall: one hull, leaning in on both faces and round both ends.
	var end := half + FLARE * 0.5
	var end_head := end - LEAN
	kit.hull(Vector3(0, EAVE, 0),
			[Vector3(-end, 0, -foot), Vector3(end, 0, -foot), Vector3(end, 0, foot), Vector3(-end, 0, foot)],
			[Vector3(-end_head, RISE, -head), Vector3(end_head, RISE, -head), Vector3(end_head, RISE, head), Vector3(-end_head, RISE, head)],
			SHINGLE, ROOF)
	kit.gable(Vector3(0, EAVE + RISE, 0), Vector3(end_head * 2.0, RIDGE, head * 2.0), ROOF, SHINGLE, 0.0, 0.0)
	for face: float in [-1.0, 1.0]: ## The dark fascia under each shingle wall.
		kit.box(Vector3(0, EAVE - 0.3, face * (depth * 0.5 + 0.2)), Vector3(end * 2.0 + 0.1, 0.3, 0.7), FASCIA, 0.0, false)
	## The street front: a slot between each pair of units, a door and a fence panel.
	var units := maxi(1, roundi(length / UNIT))
	var pitch := length / units
	for i: int in units:
		var x := -half + i * pitch
		if i > 0:
			_slot(kit, x, side, depth)
		kit.box(Vector3(x + pitch * 0.62, 0, side * (depth * 0.5 + 0.06)), Vector3(1.0, 2.1, 0.12), DOOR, 0.0, false)
		kit.box(Vector3(x + pitch * 0.5, 0, side * (depth * 0.5 + 2.4)), Vector3(pitch - 0.5, 1.8, 0.1),
				BOARDS[i % 3], 0.0, false)
	kit.frame(Vector2.ZERO)


## How far the shingle wall stands from the row's middle line at `y`.
static func _plane(y: float, depth: float) -> float:
	return depth * 0.5 + FLARE - LEAN * (y - EAVE) / RISE


## The slot column on the street face at `x`: a brick pier from the fascia up,
## then the white-framed window, both leaning with the wall.
static func _slot(kit: LandmarkKit, x: float, side: float, depth: float) -> void:
	var lo := EAVE + 1.3
	var hi := EAVE + 1.3 + 1.95
	var f_lo := _plane(lo, depth)
	var f_hi := _plane(hi, depth)
	var out := Vector3(0, LEAN / RISE, side).normalized() * 0.01
	var half := SLOT * 0.5
	kit.hull(Vector3(x, lo, 0),
			[Vector3(-half, 0, side * (f_lo + 0.08)), Vector3(half, 0, side * (f_lo + 0.08)),
			Vector3(half, 0, side * (f_lo - 0.14)), Vector3(-half, 0, side * (f_lo - 0.14))],
			[Vector3(-half, hi - lo, side * (f_hi + 0.08)), Vector3(half, hi - lo, side * (f_hi + 0.08)),
			Vector3(half, hi - lo, side * (f_hi - 0.14)), Vector3(-half, hi - lo, side * (f_hi - 0.14))],
			FRAME, FRAME, 0.0, false)
	var pane := SLOT * 0.5 - 0.12
	kit.quad([Vector3(x - pane, lo + 0.12, side * (_plane(lo + 0.12, depth) + 0.1)),
			Vector3(x + pane, lo + 0.12, side * (_plane(lo + 0.12, depth) + 0.1)),
			Vector3(x + pane, hi - 0.12, side * (_plane(hi - 0.12, depth) + 0.1)),
			Vector3(x - pane, hi - 0.12, side * (_plane(hi - 0.12, depth) + 0.1))], out, GLASS)
	var pier := SLOT * 0.5 - 0.04
	kit.quad([Vector3(x - pier, EAVE + 0.05, side * (_plane(EAVE + 0.05, depth) + 0.02)),
			Vector3(x + pier, EAVE + 0.05, side * (_plane(EAVE + 0.05, depth) + 0.02)),
			Vector3(x + pier, lo - 0.05, side * (_plane(lo - 0.05, depth) + 0.02)),
			Vector3(x - pier, lo - 0.05, side * (_plane(lo - 0.05, depth) + 0.02))], out, BRICK)
