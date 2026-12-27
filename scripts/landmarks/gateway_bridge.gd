extends RefCounted
## The East Gateway footbridge (2022): from the stadium's east stands, over
## University Boulevard between two tall grey walls slotted with red glass, each
## fronted by the red steel stair tower whose roof rises from the truss to the
## walls, its red V braces below, and on to the eastern lots. The towers stand
## on OSM ways 1085684765 and 1085684766; the deck's run east is read off the
## architect's drawing, the stair towers off the architect's dusk photograph,
## and all heights are estimated from them. The real lettering and badges are
## trademarks; ours says AMES.

const NAME := "GatewayBridge"
const AT := Vector2(1480.0, 973.0)
const REPLACES: Array[String] = ["way/1085684765", "way/1085684766"]
const HEIGHT := 15.0
const SPANS_ROAD := true ## All of it.

const GREY := Color("#7C828C")
const RED := Color("#E23B34")
const DEEP := Color("#B3262B")
const STEEL := Color("#4C5560")
const DECK := Color("#CFCAC0")
const MESH := Color("#8E99A3")
const DECK_Y := 6.4


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for side: float in [-1.0, 1.0]: ## A tower: two grey walls with red slots, and the red steel stair tower
		var x := 1480.5 + side * 18.6 ## that leans over the road between the truss and the walls.
		for z: float in [966.9, 979.1]:
			kit.box(Vector3(x, 0, z), Vector3(8.2, 15.0, 0.9), GREY)
			for slit: float in [-1.6, 0.0, 1.6]: ## Red slots the full height of the wall.
				kit.box(Vector3(x + slit, 1.0, z), Vector3(0.45, 13.0, 1.0), RED, 0.0, false)
		kit.box(Vector3(x + side * 3.7, 0, 973.0), Vector3(0.8, 6.0, 11.4), GREY)
		kit.box(Vector3(x, 0, 973.0), Vector3(3.0, 5.8, 9.0), DEEP)
		## The red stair tower: a wedge of red glass and steel whose roof rises from the truss to the walls.
		var wall_x := x - side * 4.1
		var road_x := x - side * 9.0
		kit.hull(Vector3(0, DECK_Y + 3.0, 0),
				[Vector3(wall_x, 0, 966.8), Vector3(road_x, 0, 966.8), Vector3(road_x, 0, 979.2), Vector3(wall_x, 0, 979.2)],
				[Vector3(wall_x, 5.6, 966.8), Vector3(road_x, 0.4, 966.8), Vector3(road_x, 0.4, 979.2), Vector3(wall_x, 5.6, 979.2)],
				RED, DEEP, 0.0, false)
		for i: int in 5: ## Its steel: ribs on the sloping roof line and a column against the walls.
			var z := 968.2 + i * 2.4
			kit.beam(Vector3(wall_x, DECK_Y + 8.6, z), Vector3(road_x, DECK_Y + 3.4, z), 0.35, DEEP)
			kit.beam(Vector3(wall_x, DECK_Y, z), Vector3(wall_x, DECK_Y + 8.6, z), 0.35, DEEP)
		for z: float in [969.0, 973.0, 977.0]: ## The red V braces under the truss end.
			kit.beam(Vector3(x - side * 1.0, 0.3, z), Vector3(road_x, DECK_Y - 0.4, z), 0.5, RED)
			kit.beam(Vector3(x - side * 9.6, 0.3, z), Vector3(x - side * 1.6, DECK_Y - 0.4, z), 0.5, RED)
		kit.box(Vector3(x, 14.5, 973.0), Vector3(8.0, 0.3, 11.4), RED)
	## The truss over the road.
	var west := 1462.0
	var east := 1499.0
	kit.box(Vector3(1480.5, DECK_Y - 0.6, 973.0), Vector3(east - west, 0.6, 6.0), DECK)
	for z: float in [970.0, 976.0]:
		for y: float in [DECK_Y, DECK_Y + 3.0]:
			kit.beam(Vector3(west, y, z), Vector3(east, y, z), 0.4, STEEL, true)
		for i: int in 11:
			var x := 1465.5 + i * 3.0
			kit.beam(Vector3(x, DECK_Y, z), Vector3(x, DECK_Y + 3.0, z), 0.24, STEEL)
			if i < 10:
				kit.beam(Vector3(x, DECK_Y, z), Vector3(x + 3.0, DECK_Y + 3.0, z), 0.18, STEEL)
	for face: Array in [[970.0, -1.0], [976.0, 1.0]]:
		var z: float = face[0] + face[1] * 0.3
		kit.box(Vector3(1480.5, DECK_Y + 0.3, z), Vector3(20.0, 2.3, 0.16), STEEL.darkened(0.3), 0.0, false)
		BlockLetters.write(kit, "AMES", Vector3(1480.5, DECK_Y + 1.45, z + face[1] * 0.12),
				Vector3(face[1], 0, 0), Vector3.UP, 1.6, Color("#FFF6E0"), 0.12)
	## The long approaches on slim posts, railed both sides, and their ramps down.
	for run: Array in [[1318.0, west - 4.5], [east + 4.5, 1690.0]]:
		var length: float = run[1] - run[0]
		var mid: float = (run[0] + run[1]) * 0.5
		kit.box(Vector3(mid, DECK_Y - 0.6, 973.0), Vector3(length, 0.6, 4.4), DECK)
		for z: float in [970.9, 975.1]:
			kit.box(Vector3(mid, DECK_Y, z), Vector3(length, 1.15, 0.12), MESH)
			kit.box(Vector3(mid, DECK_Y + 1.15, z), Vector3(length, 0.14, 0.24), RED, 0.0, false)
		for i: int in int(length / 14.0) + 1:
			var x: float = run[0] + 2.0 + i * 14.0
			kit.box(Vector3(x, 0, 973.0), Vector3(0.9, DECK_Y - 1.0, 2.6), GREY)
			kit.box(Vector3(x, DECK_Y - 1.0, 973.0), Vector3(1.1, 0.4, 4.4), GREY, 0.0, false)
	for ramp: Array in [[Vector3(1316.0, 0, 975.2), Vector3(1316.0, 0, 911.0)], [Vector3(1690.0, 0, 973.0), Vector3(1752.0, 0, 973.0)]]:
		var from: Vector3 = ramp[0]
		var to: Vector3 = ramp[1]
		var way := (to - from).normalized()
		var across := way.cross(Vector3.UP) * 2.2
		var count := 8
		for i: int in count: ## Eight long steps, low enough to waddle up.
			var a := from.lerp(to, i / float(count))
			var b := from.lerp(to, (i + 1) / float(count))
			var high := DECK_Y * (1.0 - i / float(count))
			kit.box((a + b) * 0.5, Vector3(a.distance_to(b), high, 4.4) if absf(way.x) > 0.5 else Vector3(4.4, high, a.distance_to(b)), DECK)
			for side: float in [-1.0, 1.0]:
				kit.beam(a + across * side + Vector3.UP * (high + 0.9), b + across * side + Vector3.UP * (high + 0.9), 0.16, RED)
	kit.crumb(Vector3(1480.5, DECK_Y, 973.0))
