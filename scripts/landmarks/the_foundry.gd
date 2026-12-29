extends RefCounted
## The Foundry (2015), 2300 Lincoln Way at Lynn Avenue: red-orange brick is the
## main colour, four storeys of it on the corner block under one storey of
## white metal panel, with narrow dark window stacks a window and a panel per
## storey, single windows in the brick between, and a storey of retail glass
## below. The six-storey corner block stands on Lynn Avenue, a seven-metre
## entry court is cut back from Lincoln Way beside it, and a wing runs west
## from the court to the back-door porch. Three green patio umbrellas stand at
## the corner.
##
## Plan: OSM way 377558124, 45.9 m along Lincoln Way by 32.3 m deep plus the
## porch bump on the west face. The court at 22.6-29.6 m from the west edge is
## the notch in the roof on the aerial (checked against the pack's outline:
## the roof fills the outline's width and north edge).
## Height: 21.5 m to the coping on the corner block, the audit's estimate and
## the pack's 22 m: a 4.2 m shop storey and five of 3.2 m, with the white
## panel rising a metre past the top windows as a parapet. Behind the corner
## block the Lynn Avenue range has three brick storeys under two white ones,
## so its white band starts a storey lower; the wing has four under one.
## Looks: the manager's daylight photograph and the Iowa State Daily's two of
## June 2015. Its white panels between the brick-floor windows were Tyvek
## wrap, not cladding: on the finished building the stacks are dark panel.
## Colours: brick and panel are read off the warm-evening photograph and
## pushed toward neutral daylight. Stacks and single windows are boxes: about
## 5,500 triangles.

const NAME := "TheFoundry"
const AT := Vector2(273.6, 31.2)
const REPLACES: Array[String] = ["way/377558124"]
const HEIGHT := 22.3 ## The coping at 21.5 on the corner block, the rooftop units at 22.3.

const BRICK := Color("#B8683F")
const WHITE := Color("#E9E5DD")
const STACK := Color("#3E4448")
const METAL := Color("#5C6468")
const SHOP := Color("#2E3236")
const GLASS := Color("#3A5A70")
const FASCIA := Color("#3A3A3C")
const LETTER := Color("#EDEBE4")
const CANOPY := Color("#26282A")
const UNIT := Color("#9A9A96")
const UMBRELLA := Color("#2E8B57")
const PAVING := Color("#C9C6BE")

const W := 45.9 ## Lincoln Way frontage, west to east.
const D := 32.3 ## Depth, Lincoln Way to the south face.
const COURT_W := 29.6 ## The corner block's west edge: the court is 7 m wide, west of it.
const COURT_D := 15.0 ## The court's depth from Lincoln Way.
const CORNER_D := 22.0 ## The corner block's length along Lynn Avenue.
const SHOP_H := 4.2
const FLOOR := 3.2
const BRICK_TOP := 17.0 ## Four brick storeys over the shops.
const BRICK_TOP_LOW := 13.8 ## Three: the range behind the corner block.
const TOP := 20.2 ## The top of the white storeys.
const STACK_W := 1.5
const STACK_CLEAR := 0.3 ## A stack stops this far under the top of the white storey.


## A thin plate on a wall: `at` is its bottom centre on the wall plane and
## `out` the way the wall faces.
static func _plate(kit: LandmarkKit, at: Vector3, out: Vector3, wide: float, tall: float,
		color: Color, thick: float = 0.08, proud: float = 0.06) -> void:
	var size := Vector3(wide, tall, thick) if out.z != 0.0 else Vector3(thick, tall, wide)
	kit.box(at + out * (proud - thick * 0.5), size, color, 0.0, false)


## A wall zone: one blank facade box, solid so the bird can stand on its top.
static func _zone(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float, y0: float,
		y1: float, wall: Color, storeys: int, style: String = "none") -> void:
	kit.facade(Vector3((x0 + x1) * 0.5, y0, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0),
			wall, style, storeys, METAL, Color("#8F8F8B"))


## The stacked zones of a part: shops, brick, white panel, the parapet rise
## and a dark coping. `brick_top` says how many brick storeys it carries.
static func _part(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float, brick_top: float,
		white_top: float) -> void:
	_zone(kit, x0, x1, z0, z1, 0.0, SHOP_H, SHOP, 1, "curtain")
	_zone(kit, x0, x1, z0, z1, SHOP_H, brick_top, BRICK, roundi((brick_top - SHOP_H) / FLOOR))
	_zone(kit, x0, x1, z0, z1, brick_top, TOP, WHITE, roundi((TOP - brick_top) / FLOOR))
	_zone(kit, x0, x1, z0, z1, TOP, white_top, WHITE, 1)
	kit.box(Vector3((x0 + x1) * 0.5, white_top, (z0 + z1) * 0.5),
			Vector3(x1 - x0, 0.3, z1 - z0), METAL)


## One dark window stack from the shops to the top white storey, centred `at`
## on a wall that faces `out`: a panel with one window a storey, so the brick
## stays the main colour. (Boxes, not facade: the shared facade draws no glass
## on a face narrower than 1.8 m.)
static func _stack(kit: LandmarkKit, at: Vector3, out: Vector3) -> void:
	var h := TOP - STACK_CLEAR - SHOP_H
	var along_x := out.z != 0.0
	kit.box(at + Vector3.UP * SHOP_H, Vector3(STACK_W, h, 0.1) if along_x
			else Vector3(0.1, h, STACK_W), STACK, 0.0, false)
	for floor: int in roundi(h / FLOOR):
		var pane := at + Vector3.UP * (SHOP_H + floor * FLOOR + 0.55) + out * 0.07
		kit.box(pane, Vector3(1.3, 2.1, 0.06) if along_x else Vector3(0.06, 2.1, 1.3), GLASS, 0.0, false)


## A single plain window in the brick between two stacks, one per brick storey.
static func _singles(kit: LandmarkKit, at: Vector3, out: Vector3, storeys: int) -> void:
	for floor: int in storeys:
		var foot := at + Vector3.UP * (SHOP_H + floor * FLOOR + 0.65)
		_plate(kit, foot, out, 1.2, 1.9, STACK, 0.06, 0.03)
		_plate(kit, foot + Vector3.UP * 0.1, out, 1.0, 1.7, GLASS, 0.06, 0.07)


## Single windows along a wall that faces `out`, at `line` across it, one
## between each pair of neighbouring `stacks`.
static func _between(kit: LandmarkKit, out: Vector3, line: float, stacks: Array, storeys: int) -> void:
	for i: int in stacks.size() - 1:
		var across: float = (stacks[i] + stacks[i + 1]) * 0.5
		var at := Vector3(line, 0.0, across) if out.x != 0.0 else Vector3(across, 0.0, line)
		_singles(kit, at, out, storeys)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2(251.8, 15.0)) ## The origin is the north-west corner: +x east along Lincoln Way, +z south.
	## The corner block on Lynn Avenue, the lower range behind it, the rear
	## range behind the court, and the wing west of the court.
	_part(kit, COURT_W, W, 0.0, CORNER_D, BRICK_TOP, 21.2)
	_part(kit, COURT_W, W, CORNER_D, D, BRICK_TOP_LOW, 20.6)
	_part(kit, COURT_W - 7.0, COURT_W, COURT_D, D, BRICK_TOP, 21.2)
	_part(kit, 0.0, COURT_W - 7.0, 0.0, D, BRICK_TOP, 20.4)
	## Stacks: Lincoln Way and Lynn Avenue carry the most.
	var corner_north: Array = [31.9, 36.0, 40.1, 44.2]
	var corner_east: Array = [2.2, 6.7, 11.2, 15.7, 20.2]
	var wing_north: Array = [3.5, 8.3, 13.1, 17.9]
	var wing_west: Array = [3.0, 8.4, 13.8, 19.2, 24.6, 30.0]
	for x: float in corner_north:
		_stack(kit, Vector3(x, 0.0, 0.0), Vector3.FORWARD)
	for z: float in corner_east:
		_stack(kit, Vector3(W, 0.0, z), Vector3.RIGHT)
	for z: float in [24.6, 29.3]:
		_stack(kit, Vector3(W, 0.0, z), Vector3.RIGHT)
	for x: float in [32.0, 37.75, 43.5]:
		_stack(kit, Vector3(x, 0.0, D), Vector3.BACK)
	for z: float in [3.0, 7.5, 12.0]: ## The corner block's west face, on the court.
		_stack(kit, Vector3(COURT_W, 0.0, z), Vector3.LEFT)
	for x: float in wing_north:
		_stack(kit, Vector3(x, 0.0, 0.0), Vector3.FORWARD)
	_stack(kit, Vector3(20.25, 0.0, 0.0), Vector3.FORWARD)
	for z: float in [3.5, 9.0]: ## The wing's east face, on the court.
		_stack(kit, Vector3(COURT_W - 7.0, 0.0, z), Vector3.RIGHT)
	for x: float in [3.5, 8.3, 13.1, 17.9, 21.4]: ## The wing, south.
		_stack(kit, Vector3(x, 0.0, D), Vector3.BACK)
	for z: float in wing_west:
		_stack(kit, Vector3(0.0, 0.0, z), Vector3.LEFT)
	for x: float in [24.4, 27.8]: ## The rear range, south.
		_stack(kit, Vector3(x, 0.0, D), Vector3.BACK)
	## Single windows in the brick between them.
	_between(kit, Vector3.FORWARD, 0.0, corner_north, 4)
	_between(kit, Vector3.RIGHT, W, corner_east, 4)
	_between(kit, Vector3.RIGHT, W, [24.6, 29.3], 3)
	_between(kit, Vector3.BACK, D, [32.0, 37.75, 43.5], 3)
	_between(kit, Vector3.LEFT, COURT_W, [3.0, 7.5, 12.0], 4)
	_between(kit, Vector3.FORWARD, 0.0, wing_north + [20.25], 4)
	_between(kit, Vector3.RIGHT, COURT_W - 7.0, [3.5, 9.0], 4)
	_between(kit, Vector3.BACK, D, [3.5, 8.3, 13.1, 17.9, 21.4], 4)
	_between(kit, Vector3.LEFT, 0.0, wing_west, 4)
	_between(kit, Vector3.BACK, D, [24.4, 27.8], 4)
	## The glazed lobby tower on the court's back wall, the court's paving and
	## a canopy cantilevered from the lobby, which the bird can stand on.
	kit.facade(Vector3(COURT_W - 3.5, 0.0, COURT_D - 0.1), Vector3(5.6, TOP, 0.2), SHOP, "curtain",
			roundi(TOP / FLOOR), METAL, Color("#8F8F8B"), 0.0, false)
	kit.patch(PackedVector2Array([Vector2(COURT_W - 7.0, 0.0), Vector2(COURT_W, 0.0),
			Vector2(COURT_W, COURT_D), Vector2(COURT_W - 7.0, COURT_D)]), 0.03, PAVING)
	kit.box(Vector3(COURT_W - 3.5, 4.2, COURT_D - 2.6), Vector3(6.0, 0.35, 4.8), CANOPY)
	## The shop fascia wraps the corner in white block letters: plain bars, no wordmark.
	kit.box(Vector3(W + 0.04, 3.3, 4.1), Vector3(0.08, 0.7, 7.6), FASCIA, 0.0, false)
	kit.box(Vector3(41.7, 3.3, -0.04), Vector3(8.0, 0.7, 0.08), FASCIA, 0.0, false)
	var width := 0.0
	for bar: float in [0.5, 0.36, 0.5, 0.42, 0.5, 0.36, 0.5, 0.46]:
		kit.panel(Vector3(W + 0.06, 3.45, 0.9 + width), Vector3(0.0, 0.0, bar), Vector3(0.0, 0.4, 0.0),
				Vector3(0.04, 0.0, 0.0), LETTER)
		width += bar + 0.16
	width = 0.0
	for bar: float in [0.46, 0.5, 0.42, 0.5, 0.5]:
		kit.panel(Vector3(38.4 + width, 3.45, -0.06), Vector3(bar, 0.0, 0.0), Vector3(0.0, 0.4, 0.0),
				Vector3(0.0, 0.0, -0.04), LETTER)
		width += bar + 0.16
	## Three green patio umbrellas on the Lynn Avenue walk at the corner, a little oversized.
	for z: float in [3.0, 7.0, 11.0]:
		kit.beam(Vector3(W + 2.3, 0.0, z), Vector3(W + 2.3, 3.2, z), 0.1, METAL)
		kit.drum(Vector3(W + 2.3, 2.3, z), 2.2, 0.0, 0.9, UMBRELLA, UMBRELLA, 8, false)
	## The back-door porch on the west face, with its canopy (4 cm below porch top to avoid Z-fighting, T-343).
	kit.box(Vector3(-1.1, 0.0, 16.15), Vector3(2.5, 4.5, 3.9), BRICK)
	kit.box(Vector3(-2.9, 4.16, 16.15), Vector3(2.0, 0.3, 4.4), CANOPY, 0.0, false)
	## Rooftop units.
	for unit: Array in [[33.5, 21.5, 5.0, 3.0, 0.8, 2.4], [41.0, 21.5, 16.0, 2.4, 0.6, 2.4],
			[8.0, 20.7, 24.0, 3.2, 0.7, 2.2]]:
		kit.box(Vector3(unit[0], unit[1], unit[2]), Vector3(unit[3], unit[4], unit[5]), UNIT)
	kit.crumb(Vector3(37.75, 21.5, 11.0))
