extends RefCounted
## Parks Library, in the three ages the aerial shows from north to south: the
## 1925 limestone block with seven tall reading-room windows under a dark roof,
## the white-roofed additions, and the 1983 concrete front, bands of glass
## between square piers ending in one giant open frame.
## Plan: OSM way 33725897 and a public aerial, good to about 3 m. The south
## front is from a photograph. The seven windows are from the library's own
## description; no photograph of the 1925 front was found, and every height is
## an estimate from five floors.

const NAME := "ParksLibrary"
const AT := Vector2(109.3, -593.9)
const REPLACES: Array[String] = ["way/33725897"]
const HEIGHT := 21.4

const LIMESTONE := Color("#DDD2B8")
const TRIM := Color("#EFE8D6")
const CONCRETE := Color("#C9C7BB")
const PANEL := Color("#F1F1EC")
const GLASS := Color("#3F5F70")
const WHITE_ROOF := Color("#E4E1D8")
const DARK_ROOF := Color("#77756F")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## 1925.
	kit.facade(Vector3(104.5, 0, -636.5), Vector3(51.0, 18.0, 35.0), LIMESTONE, "punched", 4, TRIM, DARK_ROOF)
	kit.box(Vector3(104.5, 17.4, -636.5), Vector3(52.2, 0.8, 36.2), TRIM)
	kit.box(Vector3(104.5, 18.2, -636.5), Vector3(50.0, 0.1, 34.0), DARK_ROOF, 0.0, false)
	for i: int in 7:
		var at := Vector3(130.05, 6.0, -650.0 + i * 4.3)
		CampusParts.arch(kit, at, 90.0, Vector2(3.2, 9.4), TRIM, 0.2)
		CampusParts.arch(kit, at + Vector3(0.2, 0.4, 0), 90.0, Vector2(2.4, 8.4), GLASS, 0.2)
	## 1961 and 1969.
	kit.facade(Vector3(108.5, 0, -596.5), Vector3(59.0, 20.0, 45.0), CONCRETE, "ribbon", 5, PANEL, WHITE_ROOF)
	kit.facade(Vector3(143.5, 0, -598.5), Vector3(27.0, 18.0, 51.0), CONCRETE, "ribbon", 4, PANEL, WHITE_ROOF)
	kit.hip(Vector3(118.0, 20.0, -606.0), Vector3(7.0, 1.4, 7.0), Color("#A9C4CF"), 0.0, 0.0, 0.0)
	for x: float in [96.0, 108.0]:
		kit.box(Vector3(x, 20.0, -586.0), Vector3(3.0, 0.8, 8.0), Color("#A9C4CF"), 0.0, false)
	## 1983: the south front.
	var south := -533.6
	kit.facade(Vector3(93.5, 0, -556.0), Vector3(63.0, 16.0, 36.0), CONCRETE, "none", 4, PANEL, WHITE_ROOF)
	kit.box(Vector3(82.0, 11.6, south + 1.6), Vector3(40.0, 5.6, 3.4), CONCRETE)
	for level: Array in [[0.4, 3.0], [4.6, 2.4], [8.6, 2.4]]:
		kit.box(Vector3(82.0, level[0], south - 2.0), Vector3(39.0, level[1], 0.6), GLASS, 0.0, false)
		kit.box(Vector3(82.0, level[0] + level[1], south - 1.9), Vector3(39.0, 1.0, 0.8), PANEL, 0.0, false)
	for i: int in 7:
		kit.box(Vector3(62.8 + i * 6.4, 0, south + 1.4), Vector3(1.5, 12.0, 3.0), CONCRETE)
	## The frame: 24 m wide, open right through, a tenth larger than life.
	var frame := Vector3(114.5, 0, south + 1.6)
	for x: float in [-10.6, 10.6]:
		kit.box(frame + Vector3(x, 0, 0), Vector3(3.4, 17.6, 5.0), CONCRETE)
	kit.box(frame + Vector3(0, 13.0, 0), Vector3(24.6, 4.6, 5.0), CONCRETE)
	kit.box(Vector3(114.5, 0.4, -537.6), Vector3(17.6, 11.6, 0.6), GLASS, 0.0, false)
	for y: float in [4.2, 8.4]:
		kit.box(Vector3(114.5, y, -537.3), Vector3(17.8, 0.9, 0.8), PANEL, 0.0, false)
	kit.box(Vector3(114.5, 0.0, -530.4), Vector3(17.0, 0.3, 5.0), TRIM)
	kit.patch(PackedVector2Array([Vector2(60, -534), Vector2(128, -534), Vector2(128, -524), Vector2(60, -524)]),
			0.04, Color("#D8D0BE"))
	kit.crumb(Vector3(104.5, 18.3, -636.5))
