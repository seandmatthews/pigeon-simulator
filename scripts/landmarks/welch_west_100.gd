extends RefCounted
## Welch Avenue's west side, the 100 block north of Chamberlain (odd numbers
## 105 to 127). 121 Welch: two storeys of tan-orange brick under a red-and-yellow
## quarter-barrel awning, a billboard on its south wall over a fenced patio, and
## a diamond band under the parapet. 109 Welch: one storey of red-brown brick
## with three round-arched bays in green trim and a green blade sign topped by a
## white disc. 111 Welch: black-painted brick and one big window. 117 Welch: a
## dark shopfront under a rust standing-seam canopy. 107 Welch: a black and a
## blue awning. 123-127 Welch: a barber's glass front under a pale board, then
## red-orange brick with mustard frames over a green bulkhead and an angled
## corner door under a white blade. 105 Welch, the Lincoln Way corner: cream
## brick under a long blue fascia that wraps the chamfered corner. Plans: OSM
## ways 241365820, 231767145, 231767125, 231767126, 231767140, 241365815,
## 241365812 and 231767143. 109's street wall stands 0.6 m proud of OSM's: that
## is where the game's fixup box stood and where its name sign hangs, and the
## real front is a little proud of its neighbours too. Looks and colours are
## read off Iowa State Daily photographs (bar_cys_2025_01/02, isd240710_5,
## bar_mickeys_2025, bar_grandmas_2025, copyworks_isd_2013); the parapets (10,
## 5.6, 5.6, 5.5, 4.9, 5.15, 7.75 and 8.15 m) are estimates off those
## photographs, and the fascia of 105 is read off a night photograph. Cy's
## awning is 1.3 times the real 2 m and splits in two around the boulevard tree
## the bake plants 2.5 m off its wall. 4,408 triangles, counted by building the kit.

const NAME := "WelchWest100"
const AT := Vector2(-20.0, 70.0)
const REPLACES: Array[String] = [
	"way/241365820", "way/231767145", "mickeys_irish_pub", "way/231767125",
	"way/231767126", "way/231767140", "way/241365815", "way/241365812",
	"blue_fish_poke", "way/231767143",
]
const HEIGHT := 10.0

const CY_BRICK := Color("#B2865A")
const CY_BAND := Color("#8A6440")
const CY_RED := Color("#D4463C")
const CY_YELLOW := Color("#E6B41E")
const CY_WINE := Color("#7C2F2F")
const CY_SALMON := Color("#D89A8A")
const PUB_BRICK := Color("#8E5843")
const PUB_HEADER := Color("#4A2E22")
const PUB_GREEN := Color("#247A52")
const PUB_WOOD := Color("#C8843C")
const CONCRETE := Color("#C2BEB4")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_cys(kit)
	_barber(kit)
	_mickeys(kit)
	_tattoo(kit)
	_ichiban(kit)
	_tea_shop(kit)
	_copyshop(kit)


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
		kit.box(Vector3(at.x, 9.92, at.y), Vector3(size.x + 0.06, 0.08, size.y + 0.06),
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
		WelchParts.barrel(kit, x, 1.0, z0, z1, 4.35, 2.6, 1.05, tints)
		kit.box(Vector3(x + 2.6, 2.95, (z0 + z1) * 0.5), Vector3(0.05, 0.35, z1 - z0),
				CY_RED, 0.0, false)
	for i: int in 5: ## The name reads as plain red bars on the yellow.
		WelchParts.arc_bar(kit, x, 1.0, 90.3 + i * 0.6, deg_to_rad(63.0), deg_to_rad(73.0),
				0.3 + 0.04 * (i % 2), 2.6, 1.05, 4.35, CY_RED)
	## Two salmon-framed windows upstairs, and the diamond band over them.
	WelchParts.window(kit, Vector3(x, 5.3, 87.4), 90.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(x, 5.3, 92.6), 90.0, 1.9, 1.9, CY_SALMON)
	WelchParts.band(kit, Vector3(x, 8.95, 90.65), 90.0, 7.9, 0.6, CY_BRICK.darkened(0.08), 0.02)
	for z: float in [88.6, 90.65, 92.7]:
		WelchParts.diamond(kit, Vector3(x - 0.06, 9.25, z), 0.22, Vector3(0.1, 0.0, 0.0),
				CY_BAND.darkened(0.2))
	## North wall: a boarded window, a barred one, the pink downspout the photographs show.
	kit.box(Vector3(-12.3, 5.2, 86.08), Vector3(2.16, 2.06, 0.1), WelchParts.IRON, 0.0, false)
	kit.box(Vector3(-12.3, 5.3, 86.03), Vector3(1.96, 1.86, 0.1), CY_SALMON, 0.0, false)
	WelchParts.window(kit, Vector3(-16.5, 5.3, 86.1), 180.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(-21.5, 5.3, 86.1), 180.0, 1.9, 1.9, CY_SALMON)
	WelchParts.window(kit, Vector3(-12.3, 1.2, 86.1), 180.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
	for dx: float in [-0.35, 0.0, 0.35]:
		kit.box(Vector3(-12.3 + dx, 1.2, 85.96), Vector3(0.05, 1.8, 0.05), WelchParts.IRON, 0.0, false)
	kit.box(Vector3(-10.4, 0.0, 86.05), Vector3(0.12, 9.6, 0.12), CY_SALMON, 0.0, false)
	## The west half and the back: the same windows on every face.
	for wx: float in [-27.5, -33.5, -39.5]:
		WelchParts.window(kit, Vector3(wx, 5.3, 86.1), 180.0, 1.9, 1.9, CY_SALMON)
		WelchParts.window(kit, Vector3(wx, 5.3, 94.75), 0.0, 1.9, 1.9, CY_SALMON)
	for wx: float in [-30.5, -36.5]:
		WelchParts.window(kit, Vector3(wx, 1.4, 86.1), 180.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(wx, 1.4, 94.75), 0.0, 1.4, 1.8, CY_SALMON, WelchParts.GLASS, 1)
	kit.box(Vector3(-25.5, 0.0, 94.8), Vector3(1.2, 2.4, 0.1), WelchParts.IRON, 0.0, false) ## A back door.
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
		CampusParts.arch(kit, Vector3(x, foot, z), 90.0, Vector2(2.6, hood + 0.2), PUB_HEADER, 0.04)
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
	kit.box(Vector3(x + 1.42, 3.07, 40.0), Vector3(0.03, 0.12, 0.4), Color("#E8862A"), 0.0, false)
	kit.box(Vector3(x + 1.42, 3.07, 34.6), Vector3(0.03, 0.12, 2.6), WelchParts.WHITE, 0.0, false)


## 123-127 Welch. The one-storey front carries a barber's glass shop in the
## north, then a big window over a green bulkhead and an angled door in a notch
## between them; the two-storey house behind it is its own block.
static func _barber(kit: LandmarkKit) -> void:
	var x := -9.88
	var red := Color("#A8503C")
	var mustard := Color("#D8B040")
	kit.box(Vector3(-17.185, 0.0, 104.5), Vector3(14.53, 5.0, 8.8), red) ## z 100.1..108.9.
	kit.box(Vector3(-17.185, 0.0, 113.47), Vector3(14.53, 5.0, 6.34), red) ## z 110.3..116.64.
	kit.box(Vector3(-17.875, 0.0, 109.6), Vector3(13.15, 5.0, 1.4), red) ## The notch's back.
	kit.box(Vector3(-10.61, 0.0, 109.6), Vector3(1.97, 5.0, 0.2), red, 45.4) ## The angled wall.
	kit.box(Vector3(-33.2, 0.0, 107.8), Vector3(17.6, 7.6, 11.6), Color("#9A5A44"))
	WelchParts.coping(kit, Vector3(-17.185, 5.0, 104.5), Vector3(14.53, 0.0, 8.8))
	WelchParts.coping(kit, Vector3(-17.185, 5.0, 113.47), Vector3(14.53, 0.0, 6.34))
	WelchParts.coping(kit, Vector3(-17.875, 5.0, 109.6), Vector3(13.15, 0.0, 1.4))
	WelchParts.coping(kit, Vector3(-33.2, 7.6, 107.8), Vector3(17.6, 0.0, 11.6))
	## A corbelled brick cornice along both fronts, as the photograph shows.
	WelchParts.band(kit, Vector3(x, 4.5, 104.5), 90.0, 8.8, 0.3, red.darkened(0.18), 0.12)
	WelchParts.band(kit, Vector3(x, 4.5, 113.47), 90.0, 6.34, 0.3, red.darkened(0.18), 0.12)
	## The barber's: glass to a dark bulkhead under a pale board with a pole's
	## red and blue in plain bars.
	WelchParts.shopfront(kit, x, 1.0, 100.4, 108.7, 0.5, 3.2, Color("#3A3A38"), 1.65)
	WelchParts.band(kit, Vector3(x, 3.35, 104.5), 90.0, 8.2, 0.8, WelchParts.WHITE, 0.1)
	for i: int in 4:
		WelchParts.band(kit, Vector3(x, 3.6, 101.7 + i * 1.6), 90.0, 1.0, 0.3,
				Color("#C8281E") if i % 2 == 0 else Color("#2E4F9A"), 0.12)
	## The angled door in its mustard frame, the address plate over it.
	var n := Vector3(0.712, 0.0, 0.702)
	kit.box(Vector3(-10.61, 0.0, 109.6) + n * 0.13, Vector3(1.5, 2.55, 0.08), mustard, 45.4, false)
	kit.box(Vector3(-10.61, 0.0, 109.6) + n * 0.16, Vector3(1.2, 2.35, 0.08), Color("#2A2A2A"), 45.4, false)
	kit.box(Vector3(-10.61, 2.75, 109.6) + n * 0.13, Vector3(0.9, 0.3, 0.06), Color("#1A1A1A"), 45.4, false)
	## 125: the big window, mustard frames, green bulkhead.
	WelchParts.band(kit, Vector3(x, 0.0, 113.1), 90.0, 5.4, 0.9, Color("#6A8A5A"))
	WelchParts.pane(kit, Vector3(x, 0.9, 113.1), 90.0, 5.4, 2.3, Color("#2A3038"))
	for z: float in [110.4, 112.3, 114.0, 115.8]:
		WelchParts.band(kit, Vector3(x, 0.9, z), 90.0, 0.12, 2.3, mustard, 0.08)
	WelchParts.band(kit, Vector3(x, 3.1, 113.1), 90.0, 5.5, 0.12, mustard, 0.08)
	## The white blade with its purple face over the barber's north end.
	WelchParts.blade(kit, x, 1.0, 108.3, 3.3, 1.3, 1.6, WelchParts.WHITE, 0.16)
	for way: float in [-0.1, 0.1]:
		kit.panel(Vector3(x + 0.2, 3.5, 108.3 + way), Vector3(0.9, 0.0, 0.0), Vector3(0.0, 1.2, 0.0),
				Vector3(0.0, 0.0, way), Color("#6A2A8A"))
	## The house behind: sash windows on its south wall and over the shop's roof.
	for wx: float in [-39.0, -35.5, -32.0, -28.5]:
		WelchParts.window(kit, Vector3(wx, 5.3, 113.6), 0.0, 1.3, 1.7, Color("#E8E2D2"), WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(wx, 1.4, 113.6), 0.0, 1.3, 1.7, Color("#E8E2D2"), WelchParts.GLASS, 1)
	for wz: float in [104.5, 107.8, 111.1]:
		WelchParts.window(kit, Vector3(-24.4, 5.3, wz), 90.0, 1.3, 1.7, Color("#E8E2D2"), WelchParts.GLASS, 1)


## 105 Welch, the Lincoln Way corner: cream brick in OSM's outline with its
## chamfered corner, a long blue fascia wrapping both street faces, white bars
## for its script, glass below and sash windows above.
static func _copyshop(kit: LandmarkKit) -> void:
	var ring := PackedVector2Array([Vector2(-9.8, 25.67), Vector2(-18.28, 25.65),
			Vector2(-18.28, 15.01), Vector2(-10.64, 14.96), Vector2(-9.78, 15.77)])
	kit.extrude(Vector3.ZERO, ring, 8.0, Color("#D8CFBE"), Color("#77756F"))
	var cream := Color("#F4F2EA")
	var blue := Color("#1F4FA8")
	var cap := Color("#4A8AD8")
	## The fascia on the Welch face, the Lincoln Way face and the chamfer between.
	WelchParts.band(kit, Vector3(-9.78, 3.6, 20.75), 90.0, 9.9, 0.8, blue, 0.16)
	WelchParts.band(kit, Vector3(-9.78, 4.4, 20.75), 90.0, 10.0, 0.14, cap, 0.2)
	WelchParts.band(kit, Vector3(-14.46, 3.6, 14.96), 0.0, 7.6, 0.8, blue, 0.16)
	WelchParts.band(kit, Vector3(-14.46, 4.4, 14.96), 0.0, 7.7, 0.14, cap, 0.2)
	var n := Vector3(0.686, 0.0, -0.728)
	var at := Vector3(-10.21, 0.0, 15.365)
	kit.box(at + n * 0.1 + Vector3.UP * 3.6, Vector3(1.7, 0.8, 0.2), blue, -43.3, false)
	kit.box(at + n * 0.12 + Vector3.UP * 4.4, Vector3(1.8, 0.14, 0.24), cap, -43.3, false)
	## White bars for the script, a red one for its flourish.
	for i: int in 4:
		WelchParts.band(kit, Vector3(-9.78, 3.75, 17.2 + i * 1.9), 90.0, 1.3, 0.42, cream, 0.18)
		WelchParts.band(kit, Vector3(-17.2 + i * 1.7, 3.75, 14.96), 0.0, 1.1, 0.42, cream, 0.18)
	WelchParts.band(kit, Vector3(-9.78, 3.7, 24.6), 90.0, 0.5, 0.5, Color("#D0282A"), 0.18)
	## Glass below in white frames, a lit canopy over the chamfer.
	WelchParts.shopfront(kit, -9.78, 1.0, 15.9, 25.5, 0.4, 3.4, cream, 1.6, cream)
	WelchParts.pane(kit, Vector3(-14.46, 0.4, 14.96), 180.0, 7.4, 3.0, WelchParts.GLASS)
	WelchParts.band(kit, Vector3(-14.46, 0.0, 14.96), 180.0, 7.4, 0.4, cream)
	for i: int in 5:
		WelchParts.band(kit, Vector3(-10.9 - i * 1.75, 0.4, 14.96), 180.0, 0.1, 3.0, cream, 0.08)
	kit.box(at + n * 0.7 + Vector3.UP * 3.35, Vector3(2.2, 0.16, 1.4), cream, -43.3, false)
	## Sash windows upstairs and the coping.
	for z: float in [18.2, 21.6]:
		WelchParts.window(kit, Vector3(-9.78, 5.5, z), 90.0, 1.3, 1.7, cream, WelchParts.GLASS, 1)
	for wx: float in [-16.4, -12.6]:
		WelchParts.window(kit, Vector3(wx, 5.5, 14.96), 180.0, 1.3, 1.7, cream, WelchParts.GLASS, 1)
	kit.extrude(Vector3(0.0, 8.0, 0.0), ring, 0.15, Color("#8A8A86"), Color("#8A8A86"), 0.0, false)
