extends RefCounted
## The football buildings north-west of the stadium, one connected block: the
## Bergstrom indoor field, a long silver barrel hung from a white arched truss;
## the low white-roofed football complex; and the Stark Performance Center
## (2021), a black glass box floating on a pale base. Plan: OSM ways 1052515109,
## 1052515108 and 840743112. The truss, roofs and glass are from the architect's
## drone photograph; heights are estimates from it, good to about 3 m.

const NAME := "BergstromStark"
const AT := Vector2(1040.0, 815.0)
const REPLACES: Array[String] = ["way/1052515109", "way/1052515108", "way/840743112"]
const HEIGHT := 32.0

const BASE := Color("#D9CCB4")
const SILVER := Color("#C3CACE")
const WHITE := Color("#F6F6F2")
const GLASS := Color("#29313C")
const TRUSS := Color("#FBFBF8")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The indoor field: two great roof slopes, the ridge bowed along its length.
	var x0 := 951.0
	var x1 := 1040.0
	var ridge := 991.0
	kit.box(Vector3((x0 + x1) * 0.5, 0, 816.0), Vector3(x1 - x0, 10.0, 130.0), BASE)
	for i: int in 10:
		var z0 := 751.0 + i * 13.0
		var z1 := z0 + 13.0
		var h0 := 18.0 + 9.0 * sin(PI * i / 10.0)
		var h1 := 18.0 + 9.0 * sin(PI * (i + 1) / 10.0)
		for half: Array in [[x0, ridge], [ridge, x1]]:
			var left := 10.0 if half[0] == x0 else 0.0
			var l0 := 10.4 if left > 0.0 else h0
			var l1 := 10.4 if left > 0.0 else h1
			var r0 := h0 if left > 0.0 else 10.4
			var r1 := h1 if left > 0.0 else 10.4
			kit.hull(Vector3.ZERO, [Vector3(half[0], 9.8, z0), Vector3(half[1], 9.8, z0), Vector3(half[1], 9.8, z1), Vector3(half[0], 9.8, z1)],
					[Vector3(half[0], l0, z0), Vector3(half[1], r0, z0), Vector3(half[1], r1, z1), Vector3(half[0], l1, z1)],
					BASE, SILVER if i % 2 else SILVER.lightened(0.12))
		## The white truss riding over the ridge.
		for s: float in [-2.0, 2.0]:
			kit.beam(Vector3(ridge + s, h0 + 0.6, z0), Vector3(ridge + s, h1 + 0.6, z1), 0.5, TRUSS)
			kit.beam(Vector3(ridge + s, h0 + 0.6, z0), Vector3(ridge, h0 + 4.6, z0), 0.4, TRUSS)
			kit.beam(Vector3(ridge, h0 + 4.6, z0), Vector3(ridge + s, h1 + 0.6, z1), 0.4, TRUSS)
		kit.beam(Vector3(ridge, h0 + 4.6, z0), Vector3(ridge, h1 + 4.6, z1), 0.7, TRUSS)
	## The complex along its east side.
	kit.facade(Vector3(1058.0, 0, 800.0), Vector3(36.0, 9.0, 96.0), BASE, "ribbon", 2, WHITE, Color("#E4E1D8"))
	kit.box(Vector3(1058.0, 9.0, 800.0), Vector3(36.6, 0.5, 96.6), WHITE)
	kit.hull(Vector3.ZERO, [Vector3(1040, 0, 848), Vector3(1076, 0, 848), Vector3(1056, 0, 878), Vector3(1040, 0, 878)],
			[Vector3(1040, 9.4, 848), Vector3(1076, 9.4, 848), Vector3(1056, 9.4, 878), Vector3(1040, 9.4, 878)], BASE, WHITE)
	## Stark: base, black box projecting all round, white slabs above and below.
	kit.facade(Vector3(1098.0, 0, 802.0), Vector3(44.0, 8.0, 58.0), BASE, "punched", 1, WHITE)
	kit.box(Vector3(1101.0, 8.0, 802.0), Vector3(54.0, 0.9, 67.0), WHITE)
	kit.facade(Vector3(1101.0, 8.9, 802.0), Vector3(51.0, 9.0, 64.0), GLASS, "curtain", 2, Color("#5C6468"), Color("#E4E1D8"))
	kit.box(Vector3(1101.0, 17.9, 802.0), Vector3(56.0, 1.2, 69.0), WHITE)
	kit.box(Vector3(1096.0, 19.1, 806.0), Vector3(16.0, 1.8, 30.0), WHITE)
	kit.box(Vector3(1120.6, 0, 802.0), Vector3(1.4, 5.0, 14.0), GLASS)
	kit.crumb(Vector3(1096.0, 20.9, 806.0))
