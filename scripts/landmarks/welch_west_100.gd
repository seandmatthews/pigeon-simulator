extends RefCounted
## Welch Avenue's west side, the 100 block north of Chamberlain (odd numbers 107
## to 121). 121 Welch: two storeys of tan-orange brick under a red-and-yellow
## quarter-barrel awning, a billboard on its south wall over a fenced patio, and
## a diamond band under the parapet. 109 Welch: one storey of red-brown brick
## with three round-arched bays in green trim and a green blade sign topped by a
## white disc. 111 Welch: black-painted brick and one big window. 117 Welch: a
## dark shopfront under a rust standing-seam canopy. 107 Welch: a black and a
## blue awning. Plans: OSM ways 241365820, 231767145, 231767125, 231767126 and
## 231767140. 109's street wall stands 0.6 m proud of OSM's: that is where the
## game's fixup box stood and where its name sign hangs, and the real front is a
## little proud of its neighbours too. Looks and colours are read off Iowa State
## Daily photographs (bar_cys_2025_01/02, isd240710_5, bar_mickeys_2025); the
## parapets (10 m, 5.6, 5.6, 5.5, 4.9 m) are estimates off those photographs.
## Cy's awning is 1.3 times the real 2 m and splits in two around the boulevard
## tree the bake plants 2.5 m off its wall. About 3,000 triangles (estimate).

const NAME := "WelchWest100"
const AT := Vector2(-20.0, 70.0)
const REPLACES: Array[String] = [
	"way/241365820", "way/231767145", "mickeys_irish_pub", "way/231767125",
	"way/231767126", "way/231767140",
]
const HEIGHT := 10.0

const CY_BRICK := Color("#B2865A")
const CY_BAND := Color("#8A6440")
const CY_RED := Color("#D4463C")
const CY_YELLOW := Color("#E6B41E")
const CY_WINE := Color("#7C2F2F")
const CY_SALMON := Color("#D89A8A")
const PUB_BRICK := Color("#85543F")
const PUB_GREEN := Color("#247A52")
const PUB_WOOD := Color("#C8843C")
const CONCRETE := Color("#C2BEB4")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_cys(kit)
	_mickeys(kit)
	_tattoo(kit)
	_ichiban(kit)
	_tea_shop(kit)


## 121 Welch: a 32 m bar running west from Welch. Its east end carries the
## awning, the blade sign's wall and the diamond band; its south wall the billboard.
static func _cys(kit: LandmarkKit) -> void:
	var x := -9.72 ## The street wall's plane, where the game's blade sign hangs.
	## The bar and the pier south of it: solid and flat-roofed, so the bird lands.
	kit.box(Vector3(-33.5, 0.0, 90.425), Vector3(16.9, 9.6, 8.65), CY_BRICK)
	kit.box(Vector3(-17.4, 0.0, 90.425), Vector3(15.28, 9.6, 8.65), CY_BRICK)
	kit.box(Vector3(-17.44, 0.0, 96.575), Vector3(6.5, 9.6, 3.65), CY_BRICK)
	## A soldier course and a metal coping round the whole parapet.
	for run: Array in [
		[Vector2(x - 0.04, 90.425), Vector2(0.36, 8.65)],
		[Vector2(-25.85, 86.14), Vector2(32.2, 0.36)],
		[Vector2(-31.32, 94.71), Vector2(21.26, 0.36)],
		[Vector2(-11.955, 94.71), Vector2(4.47, 0.36)],
		[Vector2(-14.15, 96.575), Vector2(0.36, 3.65)],
		[Vector2(-20.73, 96.575), Vector2(0.36, 3.65)],
		[Vector2(-17.44, 98.36), Vector2(6.5, 0.36)],
		[Vector2(-41.99, 90.425), Vector2(0.36, 8.65)],
	]:
		var at: Vector2 = run[0]
		var size: Vector2 = run[1]
		kit.box(Vector3(at.x, 9.6, at.y), Vector3(size.x, 0.32, size.y), CY_BAND, 0.0, false)
		kit.box(Vector3(at.x, 9.96, at.y), Vector3(size.x + 0.06, 0.08, size.y + 0.06),
				WelchParts.METAL, 0.0, false)
	## The street front under the awning: a dark-red bulkhead, glass, red boards.
	WelchParts.shopfront(kit, x, 1.0, 86.7, 94.6, 0.9, 3.4, CY_WINE, 1.9)
	WelchParts.band(kit, Vector3(x, 3.4, 90.65), 90.0, 7.9, 1.0, CY_WINE.darkened(0.25))
	for z: float in [93.5, 94.4]: ## The door at the south end.
		WelchParts.band(kit, Vector3(x, 0.0, z), 90.0, 0.08, 2.6, CY_WINE, 0.1)
	WelchParts.band(kit, Vector3(x, 2.5, 93.95), 90.0, 0.98, 0.1, CY_WINE, 0.1)
	## The awning: a quarter barrel, red with a yellow skirt, in two leaves round the tree.
	var tints: Array[Color] = [CY_RED, CY_RED, CY_RED, CY_RED, CY_YELLOW, CY_YELLOW]
	for leaf: Array in [[86.7, 88.2], [89.15, 94.55]]:
		var z0: float = leaf[0]
		var z1: float = leaf[1]
		WelchParts.barrel(kit, x, 1.0, z0, z1, 4.35, 2.6, 0.95, tints)
		kit.box(Vector3(x + 2.6, 3.05, (z0 + z1) * 0.5), Vector3(0.05, 0.35, z1 - z0),
				CY_RED, 0.0, false)
	for i: int in 5: ## The name reads as plain red bars on the yellow.
		WelchParts.arc_bar(kit, x, 1.0, 90.3 + i * 0.6, deg_to_rad(63.0), deg_to_rad(73.0),
				0.3 + 0.04 * (i % 2), 2.6, 0.95, 4.35, CY_RED)
	## Two salmon-framed windows upstairs, and the diamond band over them.
	WelchParts.window(kit, Vector3(x, 5.3, 87.4), 90.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(x, 5.3, 92.6), 90.0, 1.9, 1.9, CY_SALMON)
	WelchParts.band(kit, Vector3(x, 8.95, 90.65), 90.0, 7.9, 0.6, CY_BRICK.darkened(0.08), 0.02)
	for z: float in [88.6, 90.65, 92.7]:
		WelchParts.diamond(kit, Vector3(x - 0.06, 9.25, z), 0.22, Vector3(0.1, 0.0, 0.0),
				CY_BAND.darkened(0.2))
	## North wall: a boarded window, a barred one, the pink downspout the photographs show.
	kit.box(Vector3(-12.3, 6.25, 86.08), Vector3(2.16, 2.06, 0.1), WelchParts.IRON, 0.0, false)
	kit.box(Vector3(-12.3, 6.25, 86.03), Vector3(1.96, 1.86, 0.1), CY_SALMON, 0.0, false)
	WelchParts.window(kit, Vector3(-16.5, 5.3, 86.1), 180.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(-21.5, 5.3, 86.1), 180.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(-12.3, 1.2, 86.1), 180.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
	for dx: float in [-0.35, 0.0, 0.35]:
		kit.box(Vector3(-12.3 + dx, 2.1, 85.96), Vector3(0.05, 1.8, 0.05), WelchParts.IRON, 0.0, false)
	kit.box(Vector3(-10.4, 0.0, 86.05), Vector3(0.12, 9.6, 0.12), CY_SALMON, 0.0, false)
	## The west half and the back: the same windows on every face.
	for wx: float in [-27.5, -33.5, -39.5]:
		WelchParts.window(kit, Vector3(wx, 5.3, 86.1), 180.0, 1.9, 1.9, CY_SALMON)
		WelchParts.window(kit, Vector3(wx, 5.3, 94.75), 0.0, 1.9, 1.9, CY_SALMON)
	for wx: float in [-30.5, -36.5]:
		WelchParts.window(kit, Vector3(wx, 1.4, 86.1), 180.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(wx, 1.4, 94.75), 0.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
	kit.box(Vector3(-25.5, 1.2, 94.8), Vector3(1.2, 2.4, 0.1), WelchParts.IRON, 0.0, false) ## A back door.
	for wz: float in [88.3, 92.5]:
		WelchParts.window(kit, Vector3(-41.95, 5.3, wz), 270.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(-41.95, 1.4, 90.4), 270.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
	## The billboard on the south wall of the east end: a collage under a plain crest.
	kit.box(Vector3(-12.0, 5.45, 94.87), Vector3(4.1, 4.3, 0.24), Color("#2A2A2A"), 0.0, false)
	kit.box(Vector3(-12.0, 5.55, 94.995), Vector3(3.9, 4.1, 0.01), Color("#E8E4DC"), 0.0, false)
	var prints: Array[Color] = [Color("#D04038"), Color("#E8B820"), Color("#E87830"),
			Color("#3A9A8C"), Color("#E0709A"), Color("#2E4F9A"), Color("#F4F2EA"),
			Color("#4A9A50"), Color("#8A5AA0")]
	for row: int in 5:
		for col: int in 7:
			var c := Vector3(-12.0 + (col - 3) * 0.54, 5.75 + row * 0.78, 95.0)
			WelchParts.tilted(kit, c, 0.42, 0.5, deg_to_rad(14.0 if (row + col) % 2 == 0 else -11.0),
					Vector3(0.0, 0.0, 0.03), prints[(row * 3 + col) % prints.size()])
	WelchParts.oval(kit, Vector3(-12.0, 7.6, 95.03), 1.0, 0.62, 0.05, CY_YELLOW)
	WelchParts.oval(kit, Vector3(-12.0, 7.6, 95.07), 0.62, 0.38, 0.04, CY_RED)
	## The patio south of the awning: a black awning under the billboard, a curb,
	## an iron fence, two tables; and the fence that runs along the street front.
	WelchParts.sweep_x(kit, 94.75, 1.0, -14.19, -9.82, PackedVector2Array([Vector2(0.0, 4.8),
			Vector2(2.7, 4.5), Vector2(2.7, 4.4), Vector2(0.0, 4.7)]), WelchParts.IRON)
	kit.patch(PackedVector2Array([Vector2(-14.1, 94.8), Vector2(-9.85, 94.8),
			Vector2(-9.85, 98.3), Vector2(-14.1, 98.3)]), 0.05, CONCRETE)
	kit.box(Vector3(-9.9, 0.0, 96.55), Vector3(0.2, 0.25, 3.7), CONCRETE)
	kit.box(Vector3(-12.0, 0.0, 98.3), Vector3(4.4, 0.25, 0.2), CONCRETE)
	WelchParts.fence(kit, Vector3(-9.9, 0.25, 94.8), Vector3(-9.9, 0.25, 98.3), 1.0, 1.2)
	WelchParts.fence(kit, Vector3(-14.1, 0.25, 98.3), Vector3(-9.9, 0.25, 98.3), 1.0, 1.2)
	WelchParts.fence(kit, Vector3(-8.5, 0.0, 86.8), Vector3(-8.5, 0.0, 94.7), 1.0, 1.3)
	for t: Vector2 in [Vector2(-11.2, 96.0), Vector2(-12.9, 97.1)]:
		kit.box(Vector3(t.x, 0.05, t.y), Vector3(0.08, 0.95, 0.08), WelchParts.IRON, 0.0, false)
		kit.drum(Vector3(t.x, 1.0, t.y), 0.42, 0.42, 0.05, WelchParts.IRON, WelchParts.IRON, 10, false)
	kit.box(Vector3(-8.0, 0.42, 93.4), Vector3(0.5, 0.07, 1.8), Color("#8A6A46"), 0.0, false)
	kit.box(Vector3(-7.78, 0.42, 93.4), Vector3(0.07, 0.5, 1.8), Color("#8A6A46"), 0.0, false)
	for dz: float in [-0.7, 0.7]:
		kit.box(Vector3(-8.0, 0.0, 93.4 + dz), Vector3(0.4, 0.42, 0.08), WelchParts.IRON, 0.0, false)
	kit.crumb(Vector3(-17.4, 9.6, 90.4))


## 109 Welch: three green arches and the blade with the white disc. The front
## stands at x -9.27, the fixup box's plane (see the header).
static func _mickeys(kit: LandmarkKit) -> void:
	var x := -9.27
	kit.box(Vector3(-20.285, 0.0, 46.39), Vector3(21.97, 5.45, 7.68), PUB_BRICK)
	kit.box(Vector3(-35.535, 0.0, 48.225), Vector3(8.47, 5.45, 4.01), PUB_BRICK)
	WelchParts.coping(kit, Vector3(-20.285, 5.45, 46.39), Vector3(21.97, 0.0, 7.68))
	WelchParts.coping(kit, Vector3(-35.535, 5.45, 48.225), Vector3(8.47, 0.0, 4.01))
	WelchParts.band(kit, Vector3(x, 4.75, 46.39), 90.0, 7.68, 0.5, PUB_BRICK.darkened(0.2), 0.03)
	for bay: Array in [[44.0, 0], [46.4, 1], [48.8, 0]]:
		var z: float = bay[0]
		var door: bool = bay[1] == 1
		var foot := 0.0 if door else 0.55
		var hood := 3.45 if door else 2.9
		CampusParts.arch(kit, Vector3(x, foot, z), 90.0, Vector2(2.2, hood), PUB_GREEN, 0.08)
		CampusParts.arch(kit, Vector3(x, foot, z), 90.0, Vector2(1.9, hood - 0.2), PUB_WOOD, 0.13)
		CampusParts.arch(kit, Vector3(x, foot, z), 90.0, Vector2(1.6, hood - 0.37), WelchParts.GLASS, 0.17)
		if door:
			kit.box(Vector3(x + 0.25, 0.0, z), Vector3(0.1, 2.4, 1.4), Color("#12201A"), 0.0, false)
			kit.box(Vector3(x + 0.32, 1.0, z + 0.5), Vector3(0.08, 0.5, 0.08), PUB_WOOD, 0.0, false)
		else:
			WelchParts.band(kit, Vector3(x, foot - 0.12, z), 90.0, 2.3, 0.12, PUB_GREEN, 0.22)
	## The blade over the door: a green board on an iron arm, the white disc rising
	## past the parapet as in the photograph. No face is drawn on the disc.
	WelchParts.blade(kit, x, 1.0, 46.4, 3.5, 1.2, 1.5, PUB_GREEN)
	WelchParts.disc(kit, Vector3(x + 0.72, 5.25, 46.4), 0.5, 0.16, WelchParts.IRON)
	WelchParts.disc(kit, Vector3(x + 0.72, 5.25, 46.4), 0.44, 0.2, WelchParts.WHITE)


## 111 Welch: black brick, one big window under grey scrollwork, a door.
static func _tattoo(kit: LandmarkKit) -> void:
	var x := -9.95
	kit.box(Vector3(-22.165, 0.0, 59.87), Vector3(24.41, 5.3, 19.34), Color("#262626"))
	WelchParts.coping(kit, Vector3(-22.165, 5.3, 59.87), Vector3(24.41, 0.0, 19.34))
	WelchParts.window(kit, Vector3(x, 0.8, 53.3), 90.0, 4.0, 2.8, Color("#9A9A96"), Color("#3A3A3A"), 1)
	var grey := Color("#9A9A96")
	for swirl: Vector3 in [Vector3(52.3, 1.6, 0.0), Vector3(53.6, 2.6, 0.0), Vector3(54.5, 1.8, 0.0)]:
		var pts: Array[Vector3] = []
		for i: int in 8:
			var a := i * 1.25
			var r := 0.08 + i * 0.055
			pts.append(Vector3(x + 0.15, swirl.y + r * sin(a), swirl.x + r * cos(a)))
		WelchParts.stroke(kit, pts, 0.07, Vector3(0.02, 0.0, 0.0), grey)
	for leaf: Vector3 in [Vector3(0.0, 0.6, -0.3), Vector3(0.0, -0.5, 0.4), Vector3(0.0, 0.7, 0.5)]:
		kit.panel(Vector3(x + 0.15, 2.1 + leaf.y - 0.08, 53.4 + leaf.z - 0.2),
				Vector3(0.0, 0.16, 0.4), Vector3(0.0, 0.3, -0.25), Vector3(0.02, 0.0, 0.0), grey)
	WelchParts.door(kit, Vector3(x, 0.0, 57.7), 90.0, 1.1, 2.4, Color("#141414"), Color("#8A8A86"))
	WelchParts.window(kit, Vector3(x, 1.0, 62.4), 90.0, 1.6, 1.8, Color("#4A4A48"), Color("#2A2A2A"), 1)
	WelchParts.window(kit, Vector3(x, 1.0, 66.0), 90.0, 1.6, 1.8, Color("#4A4A48"), Color("#2A2A2A"), 1)


## 117 Welch: a dark shopfront under a rust standing-seam canopy.
static func _ichiban(kit: LandmarkKit) -> void:
	var x := -9.81
	kit.box(Vector3(-17.575, 0.0, 80.5), Vector3(15.45, 5.35, 8.2), Color("#3A3230"))
	WelchParts.coping(kit, Vector3(-17.575, 5.35, 80.5), Vector3(15.45, 0.0, 8.2))
	WelchParts.shopfront(kit, x, 1.0, 76.7, 84.3, 0.4, 3.1, WelchParts.IRON, 1.9)
	WelchParts.canopy(kit, x, 1.0, 76.5, 84.5, 3.7, 3.4, 2.2, Color("#6E4A38"), Color("#553526"))


## 107 Welch: a cream shopfront with a black awning and a blue one.
static func _tea_shop(kit: LandmarkKit) -> void:
	var x := -9.8
	kit.box(Vector3(-20.565, 0.0, 34.17), Vector3(21.45, 4.78, 17.04), Color("#D9CFBB"))
	WelchParts.coping(kit, Vector3(-20.565, 4.78, 34.17), Vector3(21.45, 0.0, 17.04))
	WelchParts.shopfront(kit, x, 1.0, 25.85, 42.5, 0.5, 3.1, Color("#3A3A38"), 2.075)
	var slope := PackedVector2Array([Vector2(0.0, 3.55), Vector2(1.4, 3.2), Vector2(1.4, 3.05),
			Vector2(0.0, 3.4)])
	WelchParts.sweep_z(kit, x, 1.0, 38.6, 42.5, slope, Color("#2A2A28"))
	WelchParts.sweep_z(kit, x, 1.0, 31.0, 38.3, slope, Color("#2E4F9A"))
	kit.box(Vector3(x + 1.42, 3.13, 40.0), Vector3(0.03, 0.4, 0.4), Color("#E8862A"), 0.0, false)
	kit.box(Vector3(x + 1.42, 3.13, 34.6), Vector3(0.03, 0.16, 2.6), WelchParts.WHITE, 0.0, false)
