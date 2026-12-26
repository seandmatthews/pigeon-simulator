extends RefCounted
## Two fronts off Welch. 2401 Chamberlain (AJ's): tan-cream brick with a band of
## dark squares under the parapet over a red-brown base, and a dark-stained
## timber porch along the street: a long shingle gable with a cross gable at
## its east end carrying a white board, a plank rail and string lights. The
## photograph (ajs_isd_2) puts the porch on the CHAMBERLAIN (south) wall, where
## the game's name sign hangs; the written spec's "north" is wrong. 216 Stanton
## (the old Es Tas room, The Stan Tap now): tan-brown block, a cream board with
## red bars over dark storefronts, string lights and a black rail along a raised
## walk. Plans: OSM ways 246079558 and 273536249, the Stanton front's notches
## squared off (estimate). Colours from those photographs, the Es Tas sign's red
## and cream read off a night photograph; parapets 11 m are the bake's. 2,836
## triangles, counted by building the kit.

const NAME := "CampustownSides"
const AT := Vector2(113.0, 135.0)
const REPLACES: Array[String] = ["way/246079558", "way/273536249"]
const HEIGHT := 11.15

const CREAM_BRICK := Color("#C4B090")
const RED_BRICK := Color("#9A5A44")
const SQUARE := Color("#7A4A3A")
const SHINGLE := Color("#3A3430")
const TIMBER := Color("#4A3020")
const PLANK := Color("#B89A6A")
const BLOCK := Color("#B09870")
const BOARD := Color("#E8DCC0")
const SCRIPT := Color("#B02A26")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_ajs(kit)
	_stantap(kit)


## 2401 Chamberlain: the porch runs along the south wall, its cross gable at
## the east end over the board.
static func _ajs(kit: LandmarkKit) -> void:
	var z := 141.13 ## The street wall's plane, where the game's name sign hangs.
	kit.box(Vector3(113.555, 0.0, 135.255), Vector3(25.83, 11.0, 11.75), CREAM_BRICK)
	WelchParts.coping(kit, Vector3(113.555, 11.0, 135.255), Vector3(25.83, 0.0, 11.75),
			Color("#D8CCB0"))
	WelchParts.band(kit, Vector3(113.555, 0.0, z), 0.0, 25.83, 3.8, RED_BRICK, 0.04)
	for i: int in 16: ## The band of dark squares under the parapet.
		WelchParts.band(kit, Vector3(102.0 + i * 1.55, 9.7, z), 0.0, 0.55, 0.55, SQUARE, 0.04)
	for wz: float in [132.5, 137.5]: ## The side walls.
		for wx: float in [100.64, 126.47]:
			WelchParts.window(kit, Vector3(wx, 6.4, wz), 270.0 if wx < 110.0 else 90.0, 1.4, 1.8,
					Color("#E8E2D2"), WelchParts.GLASS, 1)
	## The deck, its plank rail and top rail, six posts, the two porch gables.
	kit.box(Vector3(113.6, 0.0, 142.85), Vector3(23.2, 1.0, 3.4), PLANK.darkened(0.12))
	kit.box(Vector3(113.6, 1.0, 144.5), Vector3(23.2, 1.0, 0.08), PLANK, 0.0, false)
	kit.beam(Vector3(102.0, 2.0, 144.5), Vector3(125.2, 2.0, 144.5), 0.1, TIMBER)
	for x: float in [102.2, 106.5, 110.8, 115.1, 119.4, 125.0]:
		kit.box(Vector3(x, 1.0, 144.3), Vector3(0.24, 3.0, 0.24), TIMBER, 0.0, false)
	kit.gable(Vector3(113.6, 4.0, 142.9), Vector3(23.0, 1.3, 3.3), SHINGLE, TIMBER, 0.0, 0.3, false)
	kit.gable(Vector3(123.2, 4.0, 142.9), Vector3(3.9, 1.5, 4.2), SHINGLE, TIMBER, 90.0, 0.3, false)
	WelchParts.band(kit, Vector3(123.2, 4.3, 144.85), 0.0, 3.4, 0.9, WelchParts.WHITE, 0.12)
	for i: int in 4:
		WelchParts.band(kit, Vector3(121.9 + i * 0.85, 4.5, 144.85), 0.0, 0.55, 0.45, SCRIPT, 0.14)
	WelchParts.lights(kit, Vector3(102.3, 4.2, 144.2), Vector3(121.0, 4.2, 144.2), 0.35, 12)
	WelchParts.door(kit, Vector3(113.6, 1.0, z), 0.0, 1.6, 2.4, Color("#2A2420"), TIMBER)
	for wx: float in [106.5, 119.8]:
		WelchParts.window(kit, Vector3(wx, 1.0, z), 0.0, 2.6, 2.6, TIMBER, Color("#2A3038"), 2)
	for wx: float in [106.5, 110.8, 115.1, 119.4]:
		WelchParts.window(kit, Vector3(wx, 8.3, z), 0.0, 1.3, 1.1, Color("#E8E2D2"), WelchParts.GLASS, 1)
	kit.crumb(Vector3(113.6, 11.0, 135.3))


## 216 Stanton: the cream board over the storefronts, the lights under it, and
## the raised walk with its rail along the west wall.
static func _stantap(kit: LandmarkKit) -> void:
	var x := 146.7 ## The street wall's plane, where the game's name sign hangs.
	kit.box(Vector3(155.435, 0.0, 212.64), Vector3(17.47, 11.0, 38.48), BLOCK)
	WelchParts.coping(kit, Vector3(155.435, 11.0, 212.64), Vector3(17.47, 0.0, 38.48),
			Color("#C8BCA4"))
	WelchParts.shopfront(kit, x, -1.0, 194.2, 231.1, 1.0, 3.6, WelchParts.IRON, 3.7, WelchParts.IRON)
	WelchParts.band(kit, Vector3(x, 3.6, 212.6), 270.0, 5.2, 0.8, BOARD, 0.14)
	for i: int in 4:
		WelchParts.band(kit, Vector3(x, 3.78, 210.6 + i * 1.2), 270.0, 0.8, 0.4, SCRIPT, 0.16)
	WelchParts.lights(kit, Vector3(x - 0.3, 3.5, 195.0), Vector3(x - 0.3, 3.5, 230.3), 0.3, 18)
	kit.box(Vector3(146.0, 0.0, 212.6), Vector3(1.4, 1.0, 37.2), Color("#C8C2B4")) ## The walk.
	WelchParts.fence(kit, Vector3(145.4, 1.0, 194.2), Vector3(145.4, 1.0, 231.0), 1.0, 1.6)
	for wz: float in [199.0, 206.0, 213.0, 220.0, 227.0]:
		WelchParts.window(kit, Vector3(x, 6.6, wz), 270.0, 1.3, 1.9, WelchParts.WHITE, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(x, 9.0, wz), 270.0, 1.3, 1.5, WelchParts.WHITE, WelchParts.GLASS, 1)
	for wz: float in [199.0, 206.0, 213.0, 220.0, 227.0]:
		WelchParts.window(kit, Vector3(164.17, 6.6, wz), 90.0, 1.3, 1.9, WelchParts.WHITE, WelchParts.GLASS, 1)
		WelchParts.window(kit, Vector3(164.17, 9.0, wz), 90.0, 1.3, 1.5, WelchParts.WHITE, WelchParts.GLASS, 1)
	for wz: float in [193.4, 231.88]:
		for wx: float in [150.5, 154.3, 158.1, 161.9]:
			WelchParts.window(kit, Vector3(wx, 6.6, wz), 0.0 if wz > 220.0 else 180.0, 1.3, 1.9,
					WelchParts.WHITE, WelchParts.GLASS, 1)
			WelchParts.window(kit, Vector3(wx, 9.0, wz), 0.0 if wz > 220.0 else 180.0, 1.3, 1.5,
					WelchParts.WHITE, WelchParts.GLASS, 1)
