extends RefCounted
## Welch Avenue's 200 block and the south end of its 100 block on the west.
## 131-135 Welch: one storey of dark brown variegated brick, its frontage
## stepping back a metre and a half twice toward the south, a black fascia with
## a thin red stripe over glass. 207 Welch: a maroon shingle canopy with
## downlights over a wood-plank wall, a rustic plank sign and glass in tan-orange
## frames. 206 Welch, across the street: the widest one-storey glass front on
## Welch under a tall red sloped fascia, and a raised timber deck with ramps and
## string lights in front of it. Plans: OSM ways 231767152, 241365809 and
## 241365816. Looks and colours are read off Iowa State Daily photographs
## (bnc_2026_1..3, isd240710_6, bar_fieldhouse_2025); the fascia red is read off
## a night photograph and lightened for daylight (estimate), and the parapets
## (5.35, 9, 5.4 m) are estimates. 207's game fixup box is replaced with its
## building. 2,502 triangles, counted by building the kit.

const NAME := "Welch200"
const AT := Vector2(-20.0, 130.0)
const REPLACES: Array[String] = [
	"way/231767152", "way/241365809", "welch_ave_station", "way/241365816",
]
const HEIGHT := 9.0

const BAR_BRICK := Color("#57463F")
const BLACK := Color("#1E1E1E")
const STRIPE := Color("#C8281E")
const STATION_BRICK := Color("#B98A5E")
const SHINGLE := Color("#7A3A38")
const SHINGLE_DARK := Color("#5E2A28")
const PLANK := Color("#B07A4A")
const PLANK_SIGN := Color("#C07840")
const FRAME_TAN := Color("#C8865A")
const FIELD_BRICK := Color("#8E4E3E")
const FIELD_RED := Color("#D0262C")
const DECK := Color("#8A6A46")
const RAIL := Color("#4A3A2C")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_fronts_131(kit)
	_station(kit)
	_fieldhouse(kit)


## 131-135 Welch: three fronts in step, each a black fascia over glass.
static func _fronts_131(kit: LandmarkKit) -> void:
	var parts: Array = [[-9.75, 118.3, 124.43], [-11.41, 124.43, 130.31], [-12.74, 130.31, 136.6]]
	for i: int in parts.size():
		var p: Array = parts[i]
		var x: float = p[0]
		var z0: float = p[1]
		var z1: float = p[2]
		var west := -34.96 - 0.12 * i
		kit.box(Vector3((west + x - 0.04) * 0.5, 0.0, (z0 + z1) * 0.5),
				Vector3(x - 0.04 - west, 5.2, z1 - z0), BAR_BRICK)
		WelchParts.coping(kit, Vector3((west + x - 0.04) * 0.5, 5.2, (z0 + z1) * 0.5),
				Vector3(x - 0.04 - west, 0.0, z1 - z0))
		WelchParts.shopfront(kit, x, 1.0, z0 + 0.2, z1 - 0.15, 0.3, 3.2, BLACK, 1.8)
		WelchParts.band(kit, Vector3(x, 3.3, (z0 + z1) * 0.5), 90.0, z1 - z0 - 0.3, 1.1, BLACK, 0.14)
		WelchParts.band(kit, Vector3(x, 3.3, (z0 + z1) * 0.5), 90.0, z1 - z0 - 0.3, 0.12, STRIPE, 0.16)
		var z := z0 + 0.9
		var w: float = 0.5
		while z + w < z1 - 0.8: ## White bars for the block letters.
			WelchParts.band(kit, Vector3(x, 3.65, z + w * 0.5), 90.0, w, 0.45, WelchParts.WHITE, 0.17)
			z += w + 0.22
			w = 0.3 + fmod(w * 7.3, 0.4)
		WelchParts.box_sign(kit, x, 1.0, (z0 + z1) * 0.5 + 0.6, 1.9, 0.9, 0.5, 0.2, Color("#E8408A"))
	## The returns where the frontage steps back.
	for ret: Array in [[-10.58, 124.43], [-12.075, 130.31]]:
		kit.box(Vector3(ret[0], 3.3, ret[1] + 0.07), Vector3(1.66, 1.1, 0.14), BLACK, 0.0, false)
		kit.box(Vector3(ret[0], 3.3, ret[1] + 0.09), Vector3(1.66, 0.12, 0.14), STRIPE, 0.0, false)


## 207 Welch: the shingle canopy over a plank wall and glass in tan frames.
static func _station(kit: LandmarkKit) -> void:
	var x := -8.9 ## The bake's street-wall plane, where the game's name band hangs.
	kit.box(Vector3(-28.46, 0.0, 189.29), Vector3(39.04, 8.8, 8.78), STATION_BRICK)
	WelchParts.coping(kit, Vector3(-28.46, 8.8, 189.29), Vector3(39.04, 0.0, 8.78))
	WelchParts.shopfront(kit, x, 1.0, 185.1, 193.5, 0.4, 3.0, PLANK_SIGN, 1.4, FRAME_TAN)
	WelchParts.band(kit, Vector3(x, 3.0, 189.3), 90.0, 8.4, 1.4, PLANK, 0.04)
	for i: int in 14: ## Plank joints.
		WelchParts.band(kit, Vector3(x, 3.0, 185.35 + i * 0.6), 90.0, 0.03, 1.4, PLANK.darkened(0.25), 0.06)
	WelchParts.band(kit, Vector3(x, 3.35, 189.3), 90.0, 6.0, 0.6, PLANK_SIGN, 0.12)
	for i: int in 9: ## The routed letters read as dark bars.
		WelchParts.band(kit, Vector3(x, 3.52, 186.6 + i * 0.62), 90.0, 0.4 + 0.12 * (i % 3), 0.16,
				PLANK_SIGN.darkened(0.45), 0.14)
	## The canopy: maroon shingles on a 20-degree slope, course lines down it,
	## downlights under its outer edge, tie rods back to the wall.
	WelchParts.sweep_z(kit, x, 1.0, 184.95, 193.65, PackedVector2Array([Vector2(0.0, 4.39),
			Vector2(2.5, 3.48), Vector2(2.5, 3.4), Vector2(0.0, 4.31)]), SHINGLE)
	for i: int in 5:
		var t := (i + 0.5) / 5.0
		kit.beam(Vector3(x + 2.5 * t, 4.39 - 0.91 * t + 0.02, 184.95),
				Vector3(x + 2.5 * t, 4.39 - 0.91 * t + 0.02, 193.65), 0.035, SHINGLE_DARK)
	for i: int in 6:
		var z := 185.6 + i * 1.5
		kit.box(Vector3(x + 2.1, 3.32, z), Vector3(0.16, 0.1, 0.16), WelchParts.BULB, 0.0, false)
		if i % 2 == 0:
			kit.beam(Vector3(x + 2.2, 3.5, z), Vector3(x, 4.9, z), 0.03, WelchParts.METAL)
	## The corner pier of roughcast, and sash windows upstairs over the name band.
	kit.box(Vector3(x - 0.05, 0.0, 185.35), Vector3(0.12, 8.8, 0.7), Color("#C89A6A"), 0.0, false)
	for z: float in [186.4, 188.4, 190.4, 192.4]:
		WelchParts.window(kit, Vector3(x, 6.6, z), 90.0, 1.2, 1.8, FRAME_TAN, WelchParts.GLASS, 1)
	for wx: float in [-14.0, -20.0, -26.0, -32.0, -38.0, -44.0]:
		WelchParts.window(kit, Vector3(wx, 6.6, 184.88), 180.0, 1.3, 1.8, FRAME_TAN, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(wx, 6.6, 193.68), 0.0, 1.3, 1.8, FRAME_TAN, WelchParts.GLASS, 1)
	for wz: float in [187.5, 191.0]:
		WelchParts.window(kit, Vector3(-47.98, 6.6, wz), 270.0, 1.3, 1.8, FRAME_TAN, WelchParts.GLASS, 1)
	kit.crumb(Vector3(-28.46, 8.8, 189.3))


## 206 Welch: a glass front between brick piers under a tall red slope, and the
## raised timber deck with its ramps, board rail and strings of lights.
static func _fieldhouse(kit: LandmarkKit) -> void:
	var x := 24.3
	kit.box(Vector3(40.2, 0.0, 177.64), Vector3(31.8, 5.25, 10.52), FIELD_BRICK)
	kit.box(Vector3(42.965, 0.0, 170.73), Vector3(26.27, 5.25, 3.3), FIELD_BRICK)
	WelchParts.coping(kit, Vector3(40.2, 5.25, 177.64), Vector3(31.8, 0.0, 10.52))
	WelchParts.coping(kit, Vector3(42.965, 5.25, 170.73), Vector3(26.27, 0.0, 3.3))
	## Three glass bays between brick piers.
	for bay: Array in [[172.9, 176.0], [176.6, 179.6], [180.2, 182.4]]:
		WelchParts.pane(kit, Vector3(x, 0.4, (bay[0] + bay[1]) * 0.5), 270.0, bay[1] - bay[0], 3.0,
				Color("#32404A"))
		WelchParts.band(kit, Vector3(x, 0.0, (bay[0] + bay[1]) * 0.5), 270.0, bay[1] - bay[0], 0.4,
				Color("#2A2A28"))
		for z: float in bay:
			WelchParts.band(kit, Vector3(x, 0.4, z), 270.0, 0.12, 3.0, WelchParts.IRON, 0.08)
	## The red slope over the whole front, white bars for its letters, a white
	## badge at each end.
	WelchParts.sweep_z(kit, x, -1.0, 172.5, 182.8, PackedVector2Array([Vector2(0.0, 5.15),
			Vector2(1.5, 3.55), Vector2(1.5, 3.45), Vector2(0.0, 5.05)]), FIELD_RED)
	for i: int in 7:
		_slope_bar(kit, Vector3(x - 0.75, 4.35, 174.6 + i * 0.75), 0.5, 0.42, WelchParts.WHITE)
	for z: float in [173.1, 182.2]:
		_slope_bar(kit, Vector3(x - 0.75, 4.35, z), 0.45, 0.45, WelchParts.WHITE)
	WelchParts.band(kit, Vector3(x, 3.4, 177.65), 270.0, 10.3, 0.1, WelchParts.WHITE, 0.04)
	## The deck, a metre up and 2.4 m deep, its ramps north and south, a board
	## rail with a top rail, four posts and two strings of lights.
	kit.box(Vector3(23.1, 0.0, 177.65), Vector3(2.4, 1.0, 10.5), DECK)
	_ramp(kit, 172.4, 164.65)
	_ramp(kit, 182.9, 190.65)
	kit.box(Vector3(21.95, 1.0, 177.65), Vector3(0.08, 0.95, 10.5), DECK.darkened(0.08), 0.0, false)
	kit.beam(Vector3(21.95, 1.95, 172.4), Vector3(21.95, 1.95, 182.9), 0.1, RAIL)
	for z: float in [172.4, 182.9]:
		kit.box(Vector3(23.1, 1.0, z), Vector3(2.4, 0.95, 0.08), DECK.darkened(0.08), 0.0, false)
		kit.beam(Vector3(21.95, 1.95, z), Vector3(24.3, 1.95, z), 0.1, RAIL)
	kit.beam(Vector3(21.95, 1.95, 172.4), Vector3(21.95, 0.95, 165.0), 0.06, RAIL)
	kit.beam(Vector3(21.95, 1.95, 182.9), Vector3(21.95, 0.95, 190.3), 0.06, RAIL)
	for z: float in [172.6, 176.0, 179.3, 182.7]:
		kit.beam(Vector3(22.0, 1.0, z), Vector3(22.0, 5.6, z), 0.12, RAIL)
	WelchParts.lights(kit, Vector3(22.0, 5.4, 172.6), Vector3(22.0, 5.4, 182.7), 0.7, 14)
	WelchParts.lights(kit, Vector3(22.0, 5.0, 176.0), Vector3(22.0, 5.0, 179.3), 0.25, 5)


## A ramp as wide as the deck off its west edge: a metre high at z_hi, ground at
## z_lo, on either side of it.
static func _ramp(kit: LandmarkKit, z_hi: float, z_lo: float) -> void:
	var high: Array = [Vector3(21.9, 0.0, z_hi), Vector3(24.3, 0.0, z_hi), Vector3(24.3, 1.0, z_hi),
			Vector3(21.9, 1.0, z_hi)]
	var low: Array = [Vector3(21.9, 0.0, z_lo), Vector3(24.3, 0.0, z_lo), Vector3(24.3, 0.02, z_lo),
			Vector3(21.9, 0.02, z_lo)]
	kit.hull(Vector3.ZERO, high, low, DECK.darkened(0.1), DECK)


## A flat bar lying on the field house's red slope: `center` is its middle, `w`
## runs along the street and `h` up the slope.
static func _slope_bar(kit: LandmarkKit, center: Vector3, w: float, h: float, color: Color) -> void:
	var up := Vector3(1.5, 1.6, 0.0).normalized() * h
	var along := Vector3(0.0, 0.0, w)
	var out := Vector3(-1.6, 1.5, 0.0).normalized() * 0.02
	kit.panel(center - (up + along) * 0.5 + out, along, up, out, color)
