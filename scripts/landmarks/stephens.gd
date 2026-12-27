extends RefCounted
## C.Y. Stephens Auditorium (1969), Iowa's "Building of the Century": one thick
## pale roof that starts low over the south-west, climbs and flares like a sail
## over a five-storey wall of dark glass, between folded travertine towers, on a
## raised terrace. Plan: OSM way 180654356, public aerial. Heights are read off
## four photographs against the mapped 35 m; the roof's lip is a tenth higher.

const NAME := "Stephens"
const AT := Vector2(1005.0, 283.0)
const REPLACES: Array[String] = ["way/180654356"]
const HEIGHT := 36.6

const TRAVERTINE := Color("#E9DFC9")
const SHELL := Color("#F6F0E2")
const BAND := Color("#D9CEB6")
const GLASS := Color("#34404F")
const DARK_ROOF := Color("#6B6C6C")
const DECK := Color("#CFC6B4")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	## The hall under the roof: banks of glass between pale floors, both long sides.
	kit.box(Vector3(-2, 0, 4), Vector3(50.0, 17.0, 62.0), GLASS)
	for i: int in 4:
		kit.box(Vector3(-2, 5.0 + i * 4.0, 4), Vector3(51.6, 1.7, 63.0), TRAVERTINE)
	kit.hull(Vector3(-2, 17.0, 4), [Vector3(-25, 0, -31), Vector3(25, 0, -31), Vector3(25, 0, 31), Vector3(-25, 0, 31)],
			[Vector3(-25, 11.0, -31), Vector3(25, 13.0, -31), Vector3(25, 2.0, 31), Vector3(-25, 1.0, 31)], GLASS, SHELL)
	## The stage house at the south-west end, blank and square.
	kit.box(Vector3(-4, 0, 41.0), Vector3(58.0, 14.0, 20.0), TRAVERTINE)
	kit.box(Vector3(-4, 14.0, 41.0), Vector3(56.0, 0.3, 18.0), DARK_ROOF)
	## The great north-east glass wall, five storeys, split by mullions.
	kit.facade(Vector3(2, 5.0, -29.5), Vector3(30.0, 23.0, 5.0), GLASS, "curtain", 6, Color("#B9B2A4"))
	kit.facade(Vector3(24.5, 5.0, -8.0), Vector3(6.0, 21.0, 30.0), GLASS, "curtain", 6, Color("#B9B2A4"))
	## Folded towers either side of it, each a splayed prism with a slit window.
	for tower: Array in [[-21.0, -28.0, 15.0], [25.0, -29.0, -20.0], [26.0, 16.0, 0.0], [-28.0, 0.0, 0.0]]:
		var at := Vector3(tower[0], 0, tower[1])
		kit.hull(at, [Vector3(-5, 0, -6), Vector3(4, 0, -7.5), Vector3(6, 0, 5), Vector3(-5, 0, 6)],
				[Vector3(-5, 23.0, -6), Vector3(4, 23.0, -7.5), Vector3(6, 23.0, 5), Vector3(-5, 23.0, 6)],
				TRAVERTINE, TRAVERTINE, tower[2])
		kit.box(at + Basis(Vector3.UP, deg_to_rad(tower[2])) * Vector3(0, 5.5, -6.9), Vector3(1.4, 16.0, 0.8), GLASS, tower[2], false)
	_roof(kit)
	_terrace(kit)
	kit.crumb(Vector3(0.0, 36.6, -39.7))


## The sail: seven stations from the low south end to the high north lip. Each
## has a flat back and two edges that turn up more the nearer they are the lip.
static func _roof(kit: LandmarkKit) -> void:
	var stations: Array = [[42.0, 16.4, 27.0, 0.6], [28.0, 18.4, 30.0, 1.0], [14.0, 20.8, 32.0, 1.6], [0.0, 23.8, 34.5, 2.2],
			[-14.0, 27.4, 37.0, 2.9], [-26.0, 30.6, 39.0, 3.5], [-38.0, 33.0, 41.0, 3.6]]
	for i: int in stations.size() - 1:
		var a: Array = stations[i]
		var b: Array = stations[i + 1]
		for strip: Array in [[-1.0, -0.62], [-0.62, 0.62], [0.62, 1.0]]:
			var ring: Array = []
			var lid: Array = []
			for corner: Array in [[a, strip[0]], [a, strip[1]], [b, strip[1]], [b, strip[0]]]:
				var s: Array = corner[0]
				var edge := maxf(0.0, (absf(corner[1]) - 0.62) / 0.38)
				var x: float = corner[1] * s[2]
				var y: float = s[1] + edge * s[3]
				ring.append(Vector3(x, y - lerpf(2.6, 1.4, edge), s[0]))
				lid.append(Vector3(x, y, s[0]))
			kit.hull(Vector3.ZERO, ring, lid, SHELL, SHELL)
	## The turned-up north lip.
	kit.hull(Vector3.ZERO, [Vector3(-41, 34.2, -38), Vector3(41, 34.2, -38), Vector3(42, 34.8, -41.5), Vector3(-42, 34.8, -41.5)],
			[Vector3(-41, 36.6, -38), Vector3(41, 36.6, -38), Vector3(42, 36.6, -41.5), Vector3(-42, 36.6, -41.5)], SHELL, SHELL)
	kit.hull(Vector3.ZERO, [Vector3(-25.4, 30.4, -38), Vector3(25.4, 30.4, -38), Vector3(42, 34.8, -41.5), Vector3(-42, 34.8, -41.5)],
			[Vector3(-25.4, 33.0, -38), Vector3(25.4, 33.0, -38), Vector3(42, 35.4, -41.5), Vector3(-42, 35.4, -41.5)], SHELL, SHELL)


static func _terrace(kit: LandmarkKit) -> void:
	kit.box(Vector3(6, 4.0, -41.0), Vector3(74.0, 1.0, 22.0), DECK)
	kit.box(Vector3(38.0, 4.0, -6.0), Vector3(16.0, 1.0, 60.0), DECK)
	kit.box(Vector3(6, 0, -33.0), Vector3(60.0, 4.0, 4.0), GLASS)
	for x: int in 8:
		kit.box(Vector3(-28 + x * 10.0, 0, -50.5), Vector3(1.1, 4.0, 1.1), TRAVERTINE)
	for z: int in 6:
		kit.box(Vector3(44.6, 0, -34.0 + z * 11.0), Vector3(1.1, 4.0, 1.1), TRAVERTINE)
	kit.box(Vector3(6, 5.0, -51.8), Vector3(74.0, 1.0, 0.4), TRAVERTINE)
	kit.box(Vector3(45.8, 5.0, -6.0), Vector3(0.4, 1.0, 60.0), TRAVERTINE)
	for i: int in 9: ## Broad stairs down to the lawn, north and east.
		kit.box(Vector3(24.0, 0, -52.6 - i * 0.9), Vector3(12.0, 4.6 - i * 0.5, 0.9), DECK)
		kit.box(Vector3(46.6 + i * 0.9, 0, 10.0), Vector3(0.9, 4.6 - i * 0.5, 12.0), DECK)
