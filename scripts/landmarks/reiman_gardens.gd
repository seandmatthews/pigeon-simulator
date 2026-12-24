extends RefCounted
## Reiman Gardens: the glass butterfly house, whose two roof panes lift like wings
## from a low spine under a slanting steel truss; the stepped blue-glass
## conservatory; the cedar visitor centre with its stone chimney and pergola; the
## open green bell frame of the Penkhus Campanile (50 ft); and Lake Helen's lily
## pads among beds of colour. Plans: OSM ways 180765068, 479976960, 180765069,
## 840743159 and 183932295. Only the campanile's height is sourced; the rest are
## read off photographs.

const NAME := "ReimanGardens"
const AT := Vector2(985.0, 1262.0)
const REPLACES: Array[String] = ["way/180765068", "way/479976960", "way/180765069",
	"way/840743159", "way/863576044", "way/479976959"]
const HEIGHT := 19.7

const GLASS := Color("#BFE6E2")
const PANE := Color("#D9F3F0")
const BLUE := Color("#8DB9E2")
const FRAME := Color("#E9F0F0")
const STEEL := Color("#8C9CA0")
const CEDAR := Color("#C07A45")
const SHINGLE := Color("#7A6C5E")
const LIME := Color("#D9CCAC")
const GREEN := Color("#5F9C86")
const WATER := Color("#4FA9BE")


static func build(kit: LandmarkKit) -> void:
	_butterfly_house(kit)
	_conservatory(kit)
	_visitor_centre(kit)
	_campanile(kit)
	_lake(kit)
	_beds(kit)


static func _butterfly_house(kit: LandmarkKit) -> void:
	kit.frame(Vector2(988.4, 1223.3), 17.0)
	var deep := 11.0
	for side: float in [-1.0, 1.0]:
		## A glass wing: low at the spine, high at the outer wall.
		var spine := 5.0
		var tip := 14.0
		var foot: Array = [Vector3(0, 0, -deep), Vector3(side * 13.0, 0, -deep),
				Vector3(side * 13.0, 0, deep), Vector3(0, 0, deep)]
		var high: Array = [Vector3(0, spine, -deep), Vector3(side * 13.0, tip, -deep),
				Vector3(side * 13.0, tip, deep), Vector3(0, spine, deep)]
		kit.hull(Vector3.ZERO, foot, high, GLASS, PANE)
		for i: int in 5: ## Rafters running on past the wall, as real ones do.
			var z := -deep + i * deep * 0.5
			kit.beam(Vector3(0, spine + 0.1, z), Vector3(side * 14.6, tip + 1.25, z), 0.22, FRAME)
			kit.beam(Vector3(side * 13.05, 0, z), Vector3(side * 13.05, tip, z), 0.2, FRAME)
		for face: float in [-deep - 0.04, deep + 0.04]:
			for i: int in 4:
				var x := side * 3.25 * (i + 1)
				kit.beam(Vector3(x, 0, face), Vector3(x, lerpf(spine, tip, (i + 1) / 4.0), face), 0.18, FRAME)
			for level: float in [2.6, 5.2, 7.8, 10.4]:
				var start := maxf(0.0, (level - spine) / (tip - spine) * 13.0)
				kit.beam(Vector3(side * start, level, face), Vector3(side * 13.0, level, face), 0.13, FRAME)
		for level: float in [2.6, 5.2, 7.8, 10.4]:
			kit.beam(Vector3(side * 13.05, level, -deep), Vector3(side * 13.05, level, deep), 0.13, FRAME)
	## The backbone: a slanting lattice truss that rises out of the spine.
	var low := Vector3(0, 3.4, deep + 3.0)
	var top := Vector3(0, 18.4, -deep - 1.0)
	for x: float in [-1.1, 1.1]:
		for lift: float in [0.0, 1.8]:
			kit.beam(low + Vector3(x, lift * 0.4, 0), top + Vector3(x, lift - 0.6, 0), 0.32, STEEL)
	for i: int in 9:
		var t := (i + 0.5) / 9.0
		var at := low.lerp(top, t)
		var next := low.lerp(top, minf(t + 0.11, 1.0))
		kit.beam(at + Vector3(-1.1, 0.6, 0), next + Vector3(1.1, 0.9, 0), 0.16, STEEL)
		kit.beam(at + Vector3(-1.1, 0, 0), at + Vector3(-1.1, 1.3, 0), 0.16, STEEL)
		kit.beam(at + Vector3(1.1, 0, 0), at + Vector3(1.1, 1.3, 0), 0.16, STEEL)
	kit.hull(Vector3(0, 0, deep + 2.8), [Vector3(-1.6, 0, -1.2), Vector3(1.6, 0, -1.2), Vector3(1.6, 0, 1.2), Vector3(-1.6, 0, 1.2)],
			[Vector3(-0.8, 3.8, -0.6), Vector3(0.8, 3.8, -0.6), Vector3(0.8, 3.8, 0.6), Vector3(-0.8, 3.8, 0.6)], LIME, LIME)
	## The big painted swallowtail by the door.
	var bug := Vector3(17.5, 0, 6.0)
	kit.box(bug, Vector3(0.35, 3.4, 0.35), Color("#26282C"))
	for side: float in [-1.0, 1.0]:
		for wing: Array in [[1.9, Vector2(2.6, 1.9)], [0.7, Vector2(1.7, 1.4)]]:
			var span: Vector2 = wing[1]
			var ring: Array = [Vector3(0, 0, 0), Vector3(side * span.x, span.y * 0.75, 0), Vector3(side * span.x * 0.85, -0.2, 0)]
			kit.hull(bug + Vector3(0, wing[0], 0.1), ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, 0.12)),
					Color("#FFCC2E"), Color("#FFCC2E"), 0.0, false)


## Three stepped sheds of blue glass, and the four growing houses north of them.
static func _conservatory(kit: LandmarkKit) -> void:
	kit.frame(Vector2(944.4, 1251.5), -10.3)
	for i: int in 3:
		var x := -9.4 + i * 9.4
		var top := 14.0 - i * 1.5
		kit.hull(Vector3(x, 0, 0), [Vector3(-4.7, 0, -20.0), Vector3(4.7, 0, -20.0), Vector3(4.7, 0, 20.0), Vector3(-4.7, 0, 20.0)],
				[Vector3(-4.7, top, -9.0), Vector3(4.7, top, -9.0), Vector3(4.7, 4.6, 20.0), Vector3(-4.7, 4.6, 20.0)], GLASS, BLUE)
		for n: int in 4: ## Glazing bars down the long slope, and purlins across it.
			var bar := x - 4.7 + n * 3.1
			kit.beam(Vector3(bar, top + 0.08, -9.0), Vector3(bar, 4.68, 20.0), 0.16, FRAME)
		for n: int in 5:
			var t := n / 4.0
			kit.beam(Vector3(x - 4.7, lerpf(top, 4.6, t) + 0.08, lerpf(-9.0, 20.0, t)),
					Vector3(x + 4.7, lerpf(top, 4.6, t) + 0.08, lerpf(-9.0, 20.0, t)), 0.16, FRAME)
		for n: int in 4:
			kit.beam(Vector3(x - 4.7 + n * 3.1, 0, 20.05), Vector3(x - 4.7 + n * 3.1, 4.6, 20.05), 0.16, FRAME)
	kit.frame(Vector2(932.4, 1205.0), -10.3)
	for i: int in 4:
		var z := -14.0 + i * 9.4
		kit.box(Vector3(0, 0, z), Vector3(15.3, 3.6, 9.0), GLASS)
		kit.gable(Vector3(0, 3.6, z), Vector3(15.3, 3.0, 9.0), PANE, GLASS, 0.0, 0.2)
		for x: float in [-7.6, -3.8, 0.0, 3.8, 7.6]:
			for side: float in [-1.0, 1.0]:
				kit.beam(Vector3(x, 3.6, z + side * 4.7), Vector3(x, 6.65, z), 0.12, FRAME)
	kit.frame(Vector2(967.0, 1222.0), -10.3) ## The low link between them.
	kit.facade(Vector3.ZERO, Vector3(9.0, 4.4, 50.0), CEDAR, "ribbon", 1, SHINGLE)


## The cedar visitor centre, its stone chimney, and the pergola walk to the kiosk.
static func _visitor_centre(kit: LandmarkKit) -> void:
	kit.frame(Vector2(985.0, 1263.1), -22.2)
	kit.facade(Vector3.ZERO, Vector3(36.0, 4.2, 13.0), CEDAR, "ribbon", 1, Color("#7C4A38"))
	kit.hip(Vector3(0, 4.2, 0), Vector3(36.0, 4.6, 13.0), SHINGLE, 23.0, 0.0, 2.2)
	kit.gable(Vector3(2.0, 4.2, -6.0), Vector3(8.0, 3.0, 12.0), SHINGLE, CEDAR, 90.0, 0.8)
	kit.box(Vector3(-6.0, 4.0, -1.0), Vector3(3.4, 6.2, 2.2), LIME)
	kit.box(Vector3(-6.0, 10.2, -1.0), Vector3(3.8, 0.4, 2.6), LIME.lightened(0.2))
	kit.crumb(Vector3(-6.0, 10.6, -1.0))
	for x: int in 7: ## Porch posts.
		kit.box(Vector3(-16.5 + x * 5.5, 0, 8.0), Vector3(0.4, 4.2, 0.4), CEDAR, 0.0, false)
	kit.frame(Vector2.ZERO)
	var from := Vector3(1004.0, 0, 1254.0)
	var to := Vector3(1034.0, 0, 1242.0)
	var way := (to - from).normalized()
	var across := way.cross(Vector3.UP) * 1.9
	for i: int in 9:
		var at := from.lerp(to, i / 8.0)
		for side: float in [-1.0, 1.0]:
			kit.box(at + across * side, Vector3(0.4, 3.4, 0.4), CEDAR)
		kit.beam(at + across * 1.5 + Vector3.UP * 3.75, at - across * 1.5 + Vector3.UP * 3.75, 0.24, CEDAR)
		if i < 8:
			var mid := at + way * 2.0 + Vector3.UP * 3.75
			kit.beam(mid + across * 1.5, mid - across * 1.5, 0.2, CEDAR)
	for side: float in [-1.0, 1.0]:
		kit.beam(from + across * side + Vector3.UP * 3.5, to + across * side + Vector3.UP * 3.5, 0.3, CEDAR, true)
	kit.box(Vector3(1035.5, 0, 1241.2), Vector3(3.6, 2.9, 3.6), CEDAR)
	kit.hip(Vector3(1035.5, 2.9, 1241.2), Vector3(3.6, 1.8, 3.6), SHINGLE, 0.0, 0.0, 0.9)
	## The rough limestone standing stone at the drive.
	kit.hull(Vector3(1046.0, 0, 1194.0), [Vector3(-1.1, 0, -0.6), Vector3(1.0, 0, -0.5), Vector3(1.1, 0, 0.6), Vector3(-1.0, 0, 0.5)],
			[Vector3(-0.7, 5.0, -0.4), Vector3(0.6, 5.6, -0.4), Vector3(0.7, 5.3, 0.4), Vector3(-0.6, 5.1, 0.4)], LIME, LIME)
	## The corn crib: eight slatted sides under a cone.
	kit.drum(Vector3(938.0, 0, 1300.6), 4.0, 4.4, 4.6, CEDAR, CEDAR, 8)
	kit.drum(Vector3(938.0, 4.6, 1300.6), 5.2, 0.8, 3.0, SHINGLE, SHINGLE, 8)
	kit.box(Vector3(938.0, 7.4, 1300.6), Vector3(1.7, 1.4, 1.7), CEDAR)
	kit.hip(Vector3(938.0, 8.8, 1300.6), Vector3(1.7, 1.0, 1.7), SHINGLE, 0.0, 0.0, 0.4)


## An open green steel frame with rings of bells and a wire pyramid on top.
static func _campanile(kit: LandmarkKit) -> void:
	kit.frame(Vector2(1118.5, 1323.0), 24.0)
	for x: float in [-1.25, 1.25]:
		for z: float in [-1.25, 1.25]:
			kit.box(Vector3(x, 0, z), Vector3(0.95, 1.6, 0.95), LIME)
			kit.box(Vector3(x, 1.6, z), Vector3(0.36, 11.0, 0.36), GREEN)
			kit.beam(Vector3(x, 12.6, z), Vector3(0, 15.2, 0), 0.24, GREEN)
	for y: float in [3.6, 7.0, 9.4, 12.4]:
		for side: float in [-1.25, 1.25]:
			kit.beam(Vector3(-1.4, y, side), Vector3(1.4, y, side), 0.3, GREEN)
			kit.beam(Vector3(side, y, -1.4), Vector3(side, y, 1.4), 0.3, GREEN)
	kit.box(Vector3(0, 12.4, 0), Vector3(2.5, 0.2, 2.5), GREEN)
	for bell: Vector3 in [Vector3(-0.5, 10.8, 0), Vector3(0.5, 10.4, 0.3), Vector3(0, 9.7, -0.4)]:
		kit.drum(bell, 0.5, 0.2, 0.75, Color("#C99A3A"), Color("#C99A3A"), 10, false)
	for ring: Array in [[9.0, Color("#F2C53D")], [7.4, Color("#C8414A")], [5.8, Color("#F4EFE2")]]:
		kit.drum(Vector3.ZERO, ring[0], ring[0] - 0.3, 0.32 + (9.0 - ring[0]) * 0.03, ring[1], ring[1], 20, false)
	kit.drum(Vector3.ZERO, 4.0, 4.0, 0.42, LIME, LIME, 20, false)


static func _lake(kit: LandmarkKit) -> void:
	kit.frame(Vector2(975.0, 1378.0))
	var shore := PackedVector2Array()
	var water := PackedVector2Array()
	for i: int in 24:
		var a := TAU * i / 24.0
		var wobble := 1.0 + 0.09 * sin(a * 3.0 + 0.7)
		shore.append(Vector2(cos(a) * 27.5, sin(a) * 21.5) * wobble)
		water.append(Vector2(cos(a) * 25.6, sin(a) * 19.6) * wobble)
	kit.patch(shore, 0.1, LIME)
	kit.patch(water, 0.12, WATER)
	for i: int in 22: ## Boulders round the rim.
		var a := TAU * (i + 0.4) / 22.0
		var out := 26.5 * (1.0 + 0.09 * sin(a * 3.0 + 0.7))
		kit.drum(Vector3(cos(a) * out, 0, sin(a) * out * 0.78), 0.9 + 0.35 * (i % 3), 0.5, 0.6 + 0.2 * (i % 2), LIME, LIME, 5, false)
	for i: int in 16: ## Giant lily platters, red rims up.
		var a := i * 2.4
		var r := 4.0 + i * 0.75
		var at := Vector3(cos(a) * r - 5.0, 0.13, sin(a) * r * 0.6 + 6.0)
		kit.drum(at, 1.25, 1.35, 0.16, Color("#C2485A"), Color("#8FB650"), 9, false)
	kit.drum(Vector3(8.0, 0.1, -4.0), 0.5, 0.18, 4.6, Color("#F2FBFF"), Color("#F2FBFF"), 8, false)
	for i: int in 8:
		var a := TAU * i / 8.0
		kit.beam(Vector3(8.0, 4.5, -4.0), Vector3(8.0 + cos(a) * 2.4, 0.3, -4.0 + sin(a) * 2.4), 0.16, Color("#E2F5FB"))


## Beds of colour: rows of bloom in every garden OSM names.
static func _beds(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var bloom: Array[Color] = [Color("#F2C53D"), Color("#D8415F"), Color("#8E5BB0"), Color("#F08A34"),
		Color("#F4EFE2"), Color("#E873A6")]
	for bed: Array in [[1027.0, 1281.0, 14.0, 14.0], [1055.0, 1288.0, 22.0, 15.0], [1050.0, 1307.0, 24.0, 14.0],
			[1051.0, 1342.0, 38.0, 34.0], [939.0, 1330.0, 28.0, 34.0], [930.0, 1368.0, 34.0, 36.0], [1012.0, 1222.0, 10.0, 22.0]]:
		var rows := int(bed[3] / 5.0)
		for r: int in rows:
			var z: float = bed[1] + (r - (rows - 1) * 0.5) * 5.0
			for half: float in [-0.26, 0.26]:
				var color := bloom[(r * 2 + int(bed[0]) + (1 if half > 0.0 else 0)) % bloom.size()]
				var w: float = bed[2] * 0.44
				kit.hull(Vector3(bed[0] + half * bed[2], 0, z), [Vector3(-w * 0.5, 0, -1.4), Vector3(w * 0.5, 0, -1.4), Vector3(w * 0.5, 0, 1.4), Vector3(-w * 0.5, 0, 1.4)],
						[Vector3(-w * 0.46, 0.7, -0.9), Vector3(w * 0.46, 0.7, -0.9), Vector3(w * 0.46, 0.7, 0.9), Vector3(-w * 0.46, 0.7, 0.9)],
						Color("#5E8F3E"), color, 0.0, false)
