extends RefCounted
## Welch Avenue's east side, the 100 block north of Chamberlain (even numbers
## 118 to 126). 124-126 Welch: three storeys of dark brown salt-and-pepper brick
## with a long cream sign box and green letter bars over a clear-glass corner
## window, a white box sign on a yellow oval at the corner, a blue banner and
## string lights; the room north of it carries a silver standing-seam canopy.
## 122 Welch: dark brown brick with pink window surrounds and a pink door, a
## green box sign. 118 Welch: a glass wall under a maroon box awning, grey lap
## siding above, a roof deck with a rail. Plans: OSM ways 231767146, 231767141,
## 231767129 and 241365813. 124's street wall stands on the game's fixup-box
## plane (0.15 m proud of OSM's) because its three name signs hang there. Looks
## and colours are read off Iowa State Daily photographs (bar_paddys_sips_2025,
## isd240710_2, bar_portobello_2025, bar_mingle_2025_1/2): the photograph shows
## weathered grey lap siding upstairs at 118, not the pale panels of the written
## spec, and a silver canopy, not a green awning, at 122. Parapets (11.5, 11,
## 7.6 m + a 1 m rail) are estimates off those photographs. 3,980 triangles, counted by
## building the kit.

const NAME := "WelchEast100"
const AT := Vector2(20.0, 100.0)
const REPLACES: Array[String] = [
	"way/231767146", "way/231767141", "paddys_irish_pub", "sips", "way/231767129",
	"way/241365813",
]
const HEIGHT := 11.5

const BRICK := Color("#5A4A44")
const FLECK := Color("#8A7A6E")
const GREEN := Color("#2F6B4F")
const YELLOW := Color("#E0C030")
const BLUE := Color("#3A5FA8")
const PINK := Color("#E8709A")
const MAROON := Color("#6E3A5A")
const SIDING := Color("#A29E96")
const BLOCK := Color("#B8B4AC")
const PIER := Color("#7A5A48")
const SILVER := Color("#B8BCBE")
const SEAM := Color("#84888A")
const ROOF := Color("#77756F")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_paddys(kit)
	_portobello(kit)
	_mingles(kit)


## 124-126 Welch and the room north of it: one L of brick, 42 m along Chamberlain.
## Only the west end faces Welch; the long south wall and the east end carry
## sash windows drawn by hand, so the block adds no MultiMesh to its tile.
static func _paddys(kit: LandmarkKit) -> void:
	var x := 12.7 ## The street wall's plane: the fixup box's, where the name signs hang.
	var pale := Color("#C8C4BA")
	for block: Array in [[18.4, 112.4, 11.4, 15.6], [35.35, 112.4, 22.5, 15.6],
			[50.66, 117.52, 8.12, 5.36], [50.095, 108.74, 6.99, 8.28]]:
		kit.box(Vector3(block[0], 0.0, block[1]), Vector3(block[2], 11.35, block[3]), BRICK)
		WelchParts.coping(kit, Vector3(block[0], 11.35, block[1]), Vector3(block[2], 0.0, block[3]), pale)
	## The room north of the corner: a dark shopfront under a silver canopy,
	## a rail along its raised walk, sash windows above.
	WelchParts.shopfront(kit, x, -1.0, 105.0, 112.2, 0.5, 3.2, WelchParts.IRON, 1.8)
	WelchParts.canopy(kit, x, -1.0, 105.0, 111.8, 3.7, 3.4, 1.5, SILVER, SEAM)
	WelchParts.fence(kit, Vector3(11.9, 0.0, 105.5), Vector3(11.9, 0.0, 112.0), 1.0, 1.3)
	## The corner window: clear glass to a brick bulkhead, a glass door in it,
	## the stair door south of a brick pier.
	WelchParts.band(kit, Vector3(x, 0.0, 115.3), 270.0, 4.8, 0.9, BRICK.darkened(0.12), 0.04)
	WelchParts.pane(kit, Vector3(x, 0.9, 115.3), 270.0, 4.8, 2.8, Color("#3A4048"))
	for z: float in [112.9, 114.4, 115.4, 117.7]: ## Cream frame: jambs and the door.
		WelchParts.band(kit, Vector3(x, 0.9, z), 270.0, 0.1, 2.8, WelchParts.CREAM, 0.08)
	WelchParts.band(kit, Vector3(x, 3.6, 115.3), 270.0, 4.9, 0.1, WelchParts.CREAM, 0.08)
	WelchParts.band(kit, Vector3(x, 1.4, 114.9), 270.0, 1.0, 0.5, WelchParts.CREAM, 0.09)
	WelchParts.door(kit, Vector3(x, 0.0, 118.75), 270.0, 1.2, 2.3, Color("#1A1A1C"))
	kit.beam(Vector3(x - 0.5, 1.0, 118.1), Vector3(x - 0.5, 0.1, 119.3), 0.04, WelchParts.IRON)
	## The long cream sign box on a dark-green edge, green bars for its letters.
	kit.box(Vector3(x - 0.14, 3.8, 116.35), Vector3(0.3, 1.3, 7.3), GREEN.darkened(0.3), 0.0, false)
	kit.box(Vector3(x - 0.16, 3.85, 116.35), Vector3(0.3, 1.2, 7.2), WelchParts.CREAM, 0.0, false)
	var z := 113.3
	for w: float in [0.5, 0.7, 0.4, 0.8, 0.6, 0.9]:
		WelchParts.band(kit, Vector3(x - 0.32, 4.25, z + w * 0.5), 270.0, w, 0.5, GREEN, 0.02)
		z += w + 0.25
	## The white box sign on its yellow oval, projecting at the corner over the box.
	kit.box(Vector3(11.8, 5.0, 112.82), Vector3(1.8, 1.2, 0.4), WelchParts.WHITE, 0.0, false)
	WelchParts.oval(kit, Vector3(11.8, 5.6, 112.6), 0.7, 0.4, 0.04, YELLOW)
	WelchParts.oval(kit, Vector3(11.8, 5.6, 113.0), 0.7, 0.4, 0.04, YELLOW)
	for oz: float in [112.575, 113.025]:
		kit.panel(Vector3(11.3, 5.45, oz), Vector3(0.6, 0.12, 0.0), Vector3(0.1, 0.18, 0.0),
				Vector3(0.0, 0.0, -0.02 if oz < 113.0 else 0.02), Color("#202020"))
	## A blue banner over the bulkhead and a string of lights along the front.
	WelchParts.band(kit, Vector3(x, 0.25, 113.6), 270.0, 1.2, 1.35, BLUE, 0.07)
	WelchParts.band(kit, Vector3(x, 0.85, 113.6), 270.0, 0.9, 0.12, WelchParts.WHITE, 0.09)
	WelchParts.lights(kit, Vector3(x - 0.45, 3.75, 112.8), Vector3(x - 0.45, 3.75, 120.0), 0.25, 8)
	## Sash windows upstairs, and tan flecks for the salt-and-pepper brick.
	for wz: float in [106.5, 109.0, 111.5, 115.65, 118.8]:
		WelchParts.window(kit, Vector3(x, 6.7, wz), 270.0, 1.3, 2.0, WelchParts.WHITE, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(x, 9.0, wz), 270.0, 1.3, 1.6, WelchParts.WHITE, WelchParts.GLASS, 1)
	for i: int in 26:
		var fz := 112.8 + fmod(i * 0.618034 * 7.4, 7.2)
		var fy := 5.2 + fmod(i * 0.381966 * 5.6, 1.3) + (3.6 if i % 2 == 0 else 0.0)
		kit.panel(Vector3(x, fy, fz), Vector3(0.0, 0.0, 0.22), Vector3(0.0, 0.07, 0.0),
				Vector3(-0.02, 0.0, 0.0), FLECK)
	## The south wall over the fire station's yard, the north wall over the yard
	## behind, and the east end: the same sash, two to a bay.
	for wz: float in [15.5, 18.5, 21.5, 27.0, 30.5, 34.0, 37.5, 41.0, 44.5, 48.5, 52.5]:
		for wy: float in [6.7, 9.0]:
			WelchParts.window(kit, Vector3(wz, wy, 120.2), 0.0, 1.3, 2.0 if wy < 8.0 else 1.6,
					WelchParts.WHITE, WelchParts.GLASS, 1)
	for wx: float in [27.0, 30.5, 34.0, 37.5, 41.0, 44.5, 48.5, 52.5]:
		for wy: float in [6.7, 9.0]:
			WelchParts.window(kit, Vector3(wx, wy, 104.6), 180.0, 1.3, 2.0 if wy < 8.0 else 1.6,
					WelchParts.WHITE, WelchParts.GLASS, 1)
	for wz: float in [116.5, 119.0]:
		for wy: float in [6.7, 9.0]:
			WelchParts.window(kit, Vector3(54.72, wy, wz), 90.0, 1.3, 2.0 if wy < 8.0 else 1.6,
					WelchParts.WHITE, WelchParts.GLASS, 1)
	for wz: float in [106.5, 110.5]:
		for wy: float in [6.7, 9.0]:
			WelchParts.window(kit, Vector3(53.59, wy, wz), 90.0, 1.3, 2.0 if wy < 8.0 else 1.6,
					WelchParts.WHITE, WelchParts.GLASS, 1)
	WelchParts.door(kit, Vector3(18.5, 0.0, 120.2), 0.0, 1.2, 2.3, Color("#1A1A1C"))
	for wx: float in [15.5, 21.5, 27.0, 34.0, 41.0]:
		WelchParts.window(kit, Vector3(wx, 1.0, 120.2), 0.0, 1.6, 1.8, WelchParts.WHITE, WelchParts.GLASS, 1)
	kit.crumb(Vector3(35.35, 11.35, 112.4))


## 122 Welch: pink surrounds upstairs, a pink door, a green box sign, a silver
## canopy over the south end.
static func _portobello(kit: LandmarkKit) -> void:
	var x := 12.93
	kit.box(Vector3(25.065, 0.0, 101.32), Vector3(24.27, 11.0, 6.66), BRICK)
	WelchParts.coping(kit, Vector3(25.065, 11.0, 101.32), Vector3(24.27, 0.0, 6.66), WelchParts.WHITE)
	WelchParts.band(kit, Vector3(x, 0.0, 101.32), 270.0, 6.66, 0.9, Color("#3A3A38"))
	for wz: float in [98.9, 100.9]: ## The pink window surrounds.
		WelchParts.window(kit, Vector3(x, 5.5, wz), 270.0, 1.6, 1.6, PINK, WelchParts.GLASS, 1)
	for wz: float in [99.4, 101.6, 103.6]: ## Pale wood frames a floor higher.
		WelchParts.window(kit, Vector3(x, 8.6, wz), 270.0, 1.3, 1.6, Color("#D8CFC0"), WelchParts.GLASS, 1)
	WelchParts.box_sign(kit, x, -1.0, 102.75, 5.3, 1.5, 2.0, 0.3, Color("#2E8B57"))
	WelchParts.band(kit, Vector3(x - 0.3, 6.3, 102.75), 270.0, 1.0, 0.25, WelchParts.WHITE, 0.02)
	WelchParts.band(kit, Vector3(x - 0.3, 5.75, 102.75), 270.0, 0.7, 0.14, WelchParts.WHITE, 0.02)
	WelchParts.window(kit, Vector3(x, 0.9, 99.2), 270.0, 1.8, 1.6, WelchParts.WHITE, Color("#2A3038"), 1)
	WelchParts.band(kit, Vector3(x, 1.1, 99.2), 270.0, 1.2, 1.2, WelchParts.WHITE, 0.16)
	for i: int in 4: ## The menu poster's lines.
		WelchParts.band(kit, Vector3(x, 1.25 + i * 0.25, 99.2), 270.0, 0.9, 0.07,
				[Color("#D04038"), Color("#2E6B9A"), Color("#E8B820"), Color("#2E8B57")][i], 0.18)
	WelchParts.window(kit, Vector3(x, 0.9, 101.0), 270.0, 1.2, 1.6, WelchParts.WHITE, WelchParts.GLASS, 1)
	kit.box(Vector3(x - 0.3, 1.2, 101.0), Vector3(0.5, 0.5, 0.8), Color("#B0B4B6"), 0.0, false)
	WelchParts.band(kit, Vector3(x, 0.0, 102.6), 270.0, 1.3, 2.7, PINK, 0.08)
	WelchParts.band(kit, Vector3(x, 0.0, 102.6), 270.0, 1.0, 2.4, Color("#8A8A88"), 0.1)
	WelchParts.door(kit, Vector3(x, 0.0, 103.9), 270.0, 0.9, 2.2, Color("#2A2A2A"), WelchParts.WHITE)
	WelchParts.canopy(kit, x, -1.0, 101.9, 104.6, 3.6, 3.3, 1.4, SILVER, SEAM)
	for wx: float in [15.5, 18.5]: ## The north and east walls, over the yard.
		WelchParts.window(kit, Vector3(wx, 5.5, 97.99), 180.0, 1.3, 1.6, WelchParts.WHITE, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(wx, 8.6, 97.99), 180.0, 1.3, 1.6, WelchParts.WHITE, WelchParts.GLASS, 1)
	WelchParts.door(kit, Vector3(16.5, 0.0, 97.99), 180.0, 1.1, 2.2, Color("#2A2A2A"), WelchParts.WHITE)
	for wz: float in [100.5, 102.8]:
		WelchParts.window(kit, Vector3(37.2, 5.5, wz), 90.0, 1.3, 1.6, WelchParts.WHITE, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(37.2, 8.6, wz), 90.0, 1.3, 1.6, WelchParts.WHITE, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(37.2, 1.0, wz), 90.0, 1.6, 1.8, WelchParts.WHITE, WelchParts.GLASS, 1)


## 118 Welch: a glass wall under a maroon box awning that wraps the corner, a
## brown brick pier, grey lap siding upstairs, a roof deck behind a wood rail.
static func _mingles(kit: LandmarkKit) -> void:
	var x := 11.1
	kit.box(Vector3(20.07, 0.0, 89.685), Vector3(17.94, 4.4, 6.23), BLOCK)
	kit.box(Vector3(18.95, 0.0, 93.525), Vector3(15.8, 4.4, 1.45), BLOCK)
	kit.box(Vector3(20.07, 4.4, 89.685), Vector3(17.94, 3.2, 6.23), SIDING)
	kit.box(Vector3(18.95, 4.4, 93.525), Vector3(15.8, 3.2, 1.45), SIDING)
	kit.patch(PackedVector2Array([Vector2(11.15, 86.62), Vector2(29.0, 86.62), Vector2(29.0, 92.8),
			Vector2(26.9, 92.8), Vector2(26.9, 94.2), Vector2(11.15, 94.2)]), 7.61, ROOF)
	kit.box(Vector3(x - 0.075, 0.0, 93.5), Vector3(0.15, 4.4, 1.5), PIER, 0.0, false) ## The brick pier.
	kit.box(Vector3(11.85, 0.0, 94.325), Vector3(1.5, 4.4, 0.15), PIER, 0.0, false)
	WelchParts.band(kit, Vector3(x, 0.0, 89.85), 270.0, 5.9, 0.3, Color("#2A3038"))
	WelchParts.pane(kit, Vector3(x, 0.3, 89.85), 270.0, 5.9, 3.0, Color("#3A4A5A"))
	for z: float in [86.9, 88.375, 89.85, 91.325, 92.8]:
		WelchParts.band(kit, Vector3(x, 0.3, z), 270.0, 0.1, 3.0, WelchParts.IRON, 0.08)
	WelchParts.box_awning(kit, x, -1.0, 86.9, 93.9, 3.3, 1.8, 0.55, 0.7, MAROON, MAROON)
	WelchParts.sweep_x(kit, 94.25, 1.0, 11.1, 12.9, PackedVector2Array([Vector2(0.0, 3.3),
			Vector2(1.8, 3.3), Vector2(1.8, 3.85), Vector2(0.0, 4.55)]), MAROON)
	for wz: Array in [[87.6, 0.9], [88.9, 0.5], [89.7, 1.1], [91.2, 0.6], [92.1, 1.0]]:
		WelchParts.band(kit, Vector3(9.3, 3.45, wz[0]), 270.0, wz[1], 0.2, WelchParts.WHITE, 0.02)
	for i: int in 8: ## Lap siding: a shadow line every third of a metre.
		WelchParts.band(kit, Vector3(x, 4.7 + i * 0.36, 90.4), 270.0, 7.6, 0.03, SIDING.darkened(0.3), 0.03)
	WelchParts.fence(kit, Vector3(11.4, 7.6, 86.9), Vector3(11.4, 7.6, 93.9), 1.0, 1.6, Color("#5A4636"))
	WelchParts.fence(kit, Vector3(11.4, 7.6, 93.9), Vector3(26.6, 7.6, 93.9), 1.0, 1.8, Color("#5A4636"))
	WelchParts.disc(kit, Vector3(11.0, 6.9, 94.32), 0.3, 0.2, WelchParts.WHITE)
	WelchParts.window(kit, Vector3(14.2, 1.4, 94.25), 0.0, 1.5, 1.4, Color("#4A4A48"), WelchParts.GLASS, 1)
	for wz: float in [88.5, 91.0]: ## The east wall, over the yard.
		WelchParts.window(kit, Vector3(29.04, 1.2, wz), 90.0, 1.6, 1.8, Color("#4A4A48"), WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(29.04, 5.2, wz), 90.0, 1.6, 1.8, Color("#6A665E"), WelchParts.GLASS, 1)
