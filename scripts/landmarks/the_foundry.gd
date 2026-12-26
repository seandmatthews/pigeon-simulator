extends RefCounted
## The Foundry (2015), 2300 Lincoln Way at Lynn Avenue: four storeys of
## red-orange brick under two of white metal panel, tall dark window stacks
## running unbroken through both, over a storey of retail glass. A six-storey
## corner block stands on Lynn Avenue, a seven-metre entry court is cut back
## from Lincoln Way beside it, and a five-storey wing runs west from the court
## to the back-door porch on the west face. Three green patio umbrellas stand
## at the corner.
##
## Plan: OSM way 377558124, 45.9 m along Lincoln Way by 32.3 m deep plus the
## porch bump on the west face. The court at 22.6-29.6 m from the west edge is
## the notch in the roof on the aerial (checked against the pack's outline:
## the roof fills the outline's width and north edge).
## Height: 22.0 m to the coping, as the pack's facts table says. The 2017
## photograph of University Towers puts this parapet 8 m below that one, and
## both share a 2.9 m floor pitch: so a 4.0 m storey and six of 2.92 m. The
## wing is one storey lower, as both photographs show.
## Looks: the manager's daylight photograph and the Iowa State Daily's two of
## June 2015. Its white panels between the brick-floor windows were Tyvek
## wrap, not cladding: on the finished building the stacks are dark grey
## panel through both zones, so that is what is built.
## Colours: brick and panel are the audit's neutral-daylight values off a
## warm-evening photograph; glass is the shared facade's. The stacks are
## facade instances, so this is about 500 triangles.

const NAME := "TheFoundry"
const AT := Vector2(273.6, 31.2)
const REPLACES: Array[String] = ["way/377558124"]
const HEIGHT := 22.7 ## The coping at 21.5, the rooftop units at 22.7.

const BRICK := Color("#A9654A")
const WHITE := Color("#E4E4E2")
const STACK := Color("#3E4448")
const METAL := Color("#5C6468")
const SHOP := Color("#2E3236")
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
const SHOP_H := 4.0
const FLOOR := 2.92
const BRICK_TOP := 15.68 ## Four brick storeys over the shops.
const TOP := 21.52 ## Six storeys: the corner block and the rear range.
const WING_TOP := 18.6 ## Five storeys: the wing.
const STACK_W := 2.4
const STACK_CLEAR := 0.3 ## A stack stops this far under the coping, so their faces never share a plane.


## A wall zone: one blank facade box, `solid` so the bird can stand on its top.
static func _zone(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float, y0: float,
		y1: float, wall: Color, storeys: int, style: String = "none") -> void:
	kit.facade(Vector3((x0 + x1) * 0.5, y0, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0),
			wall, style, storeys, METAL, Color("#8F8F8B"))


## The three stacked zones of a part: shops, brick and white panel.
static func _part(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float,
		top: float) -> void:
	_zone(kit, x0, x1, z0, z1, 0.0, SHOP_H, SHOP, 1, "curtain")
	_zone(kit, x0, x1, z0, z1, SHOP_H, BRICK_TOP, BRICK, 4)
	_zone(kit, x0, x1, z0, z1, BRICK_TOP, top, WHITE, roundi((top - BRICK_TOP) / FLOOR))


## One dark window stack from the shops to the coping, centred `at` on a wall
## that faces `out`: glazing floor after floor in a dark panel, a little proud.
static func _stack(kit: LandmarkKit, at: Vector3, out: Vector3, top: float,
		width: float = STACK_W) -> void:
	var h := top - STACK_CLEAR - SHOP_H
	var size := Vector3(0.16, h, width) if out.x != 0.0 else Vector3(width, h, 0.16)
	kit.facade(at + Vector3.UP * SHOP_H, size, STACK, "curtain", roundi(h / FLOOR),
			METAL, Color("#8F8F8B"), 0.0, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2(251.8, 15.0)) ## The origin is the north-west corner: +x east along Lincoln Way, +z south.
	## The corner block on Lynn Avenue, the lower range behind it, the rear
	## range behind the court, and the wing west of the court.
	_part(kit, COURT_W, W, 0.0, CORNER_D, TOP)
	_part(kit, COURT_W, W, CORNER_D, D, TOP - 1.0)
	_part(kit, COURT_W - 7.0, COURT_W, COURT_D, D, TOP)
	_part(kit, 0.0, COURT_W - 7.0, 0.0, D, WING_TOP)
	## Stacks: Lincoln Way and Lynn Avenue carry the most.
	for x: float in [31.9, 36.0, 40.1, 44.2]: ## The corner block, north.
		_stack(kit, Vector3(x, 0.0, 0.0), Vector3.FORWARD, TOP)
	for z: float in [2.2, 6.7, 11.2, 15.7, 20.2, 24.6, 29.3]: ## Lynn Avenue, corner block and range.
		_stack(kit, Vector3(W, 0.0, z), Vector3.RIGHT, TOP if z < CORNER_D else TOP - 1.0)
	for x: float in [32.0, 37.75, 43.5]: ## The south face of the Lynn Avenue range.
		_stack(kit, Vector3(x, 0.0, D), Vector3.BACK, TOP - 1.0)
	for z: float in [3.0, 7.5, 12.0]: ## The corner block's west face, on the court.
		_stack(kit, Vector3(COURT_W, 0.0, z), Vector3.LEFT, TOP)
	for x: float in [3.5, 8.3, 13.1, 17.9]: ## The wing, north.
		_stack(kit, Vector3(x, 0.0, 0.0), Vector3.FORWARD, WING_TOP)
	for z: float in [3.5, 9.0]: ## The wing's east face, on the court.
		_stack(kit, Vector3(COURT_W - 7.0, 0.0, z), Vector3.RIGHT, WING_TOP)
	for x: float in [3.5, 8.3, 13.1, 17.9, 21.4]: ## The wing, south.
		_stack(kit, Vector3(x, 0.0, D), Vector3.BACK, WING_TOP)
	for z: float in [3.0, 8.4, 13.8, 19.2, 24.6, 30.0]: ## The west face.
		_stack(kit, Vector3(0.0, 0.0, z), Vector3.LEFT, WING_TOP)
	for x: float in [24.4, 27.8]: ## The rear range, south.
		_stack(kit, Vector3(x, 0.0, D), Vector3.BACK, TOP)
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
	## The back-door porch on the west face, with its canopy.
	kit.box(Vector3(-1.1, 0.0, 16.15), Vector3(2.5, 4.5, 3.9), BRICK)
	kit.box(Vector3(-2.9, 4.2, 16.15), Vector3(2.0, 0.3, 4.4), CANOPY, 0.0, false)
	## Rooftop units.
	for unit: Array in [[33.5, TOP, 5.0, 3.0, 1.2, 2.4], [41.0, TOP, 16.0, 2.4, 1.0, 2.4],
			[8.0, WING_TOP, 24.0, 3.2, 1.1, 2.2]]:
		kit.box(Vector3(unit[0], unit[1], unit[2]), Vector3(unit[3], unit[4], unit[5]), UNIT)
	kit.crumb(Vector3(37.75, TOP, 11.0))
