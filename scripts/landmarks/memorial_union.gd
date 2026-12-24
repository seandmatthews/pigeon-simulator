extends RefCounted
## The Memorial Union (1928): pale limestone over the lake. From the water it is
## a five-storey pavilion with a slate hip roof and one tall chimney, standing in
## the middle of a long three-storey wall over a terrace of red umbrellas. From
## the lawn it is a row of round arches under a seafoam copper roof with the
## slate Great Hall behind. The octagonal ramp stands to its east.
## Plan: OSM ways 183224150 and 183224148, and a public aerial for the roofs.
## Heights are read off photographs, good to about 2 m; the pavilion's roof and
## chimney are drawn about a tenth taller than that.

const NAME := "MemorialUnion"
const AT := Vector2(362.9, -98.5)
const REPLACES: Array[String] = ["way/183224150", "way/183224148"]
const HEIGHT := 31.6

const STONE := Color("#E3DAC3")
const TRIM := Color("#F2EBD9")
const BASE := Color("#C2B89F")
const SLATE := Color("#5B646E")
const COPPER := Color("#8FD0B8")
const FLAT := Color("#E4E1D8")
const GLASS := Color("#4E7896")
const RED := Color("#D22B35")
const CONCRETE := Color("#CFCDC6")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_terrace(kit)
	_west_front(kit)
	_north_front(kit)
	## The hotel floors behind the arcade: one long slate hip roof with a chimney
	## near each end. Its west end is the pavilion the lake sees.
	kit.facade(Vector3(353.0, 0, -124.5), Vector3(46.0, 20.6, 16.4), STONE, "punched", 5, TRIM)
	kit.box(Vector3(353.0, 20.6, -124.5), Vector3(47.0, 0.7, 17.4), TRIM)
	kit.hip(Vector3(353.0, 21.3, -124.5), Vector3(46.0, 5.2, 16.4), SLATE, 34.0, 0.0, 0.5)
	kit.box(Vector3(371.0, 21.3, -124.5), Vector3(2.2, 7.4, 2.2), STONE)
	kit.box(Vector3(371.0, 28.5, -124.5), Vector3(2.8, 0.9, 2.8), TRIM)
	for x: float in [343.0, 353.0, 363.0]:
		CampusParts.dormer(kit, Vector3(x, 22.0, -130.6), 180.0, Vector3(2.4, 2.0, 3.0), STONE, SLATE, TRIM)
	## The Great Hall, lower, on its south side.
	kit.facade(Vector3(356.0, 0, -108.0), Vector3(52.0, 16.0, 17.0), STONE, "punched", 4, TRIM)
	kit.box(Vector3(356.0, 16.0, -108.0), Vector3(53.0, 0.6, 18.0), TRIM)
	kit.hip(Vector3(356.0, 16.6, -108.0), Vector3(52.0, 3.4, 17.0), SLATE.darkened(0.25), 40.0)
	## The second copper roof, the flat 1970s and 2008 additions, the glass link.
	kit.facade(Vector3(351.5, 0, -91.0), Vector3(37.0, 11.5, 16.0), STONE, "punched", 3, TRIM)
	kit.hip(Vector3(351.5, 11.5, -91.0), Vector3(37.0, 3.4, 16.0), COPPER, 24.0)
	kit.facade(Vector3(364.5, 0, -64.5), Vector3(63.0, 16.0, 37.0), STONE, "punched", 4, TRIM, FLAT)
	kit.box(Vector3(364.5, 0, -64.5), Vector3(63.8, 4.0, 37.8), BASE)
	kit.box(Vector3(364.5, 16.0, -46.3), Vector3(63.0, 0.9, 0.6), TRIM)
	for i: int in 6:
		kit.box(Vector3(341.0 + i * 8.6, 16.0, -64.0), Vector3(5.6, 0.7, 1.7), Color("#A9C4CF"), 0.0, false)
	kit.box(Vector3(352.0, 0, -44.9), Vector3(12.0, 4.6, 2.6), TRIM)
	kit.box(Vector3(352.0, 0.2, -43.6), Vector3(8.0, 3.4, 0.2), GLASS, 0.0, false)
	kit.facade(Vector3(399.5, 0, -83.5), Vector3(35.0, 14.0, 32.0), STONE, "ribbon", 3, TRIM, Color("#A9A79F"))
	kit.facade(Vector3(411.0, 0, -52.0), Vector3(11.0, 12.0, 27.0), GLASS, "curtain", 3, Color("#CFCDC6"), FLAT)
	## The lawn-side half-round drive off Lincoln Way.
	var arc := PackedVector2Array()
	for i: int in 13:
		arc.append(Vector2(352.0 - cos(PI * i / 12.0) * 16.0, -43.0 + sin(PI * i / 12.0) * 14.0))
	kit.patch(arc, 0.05, Color("#CFC8B8"))
	_ramp(kit)
	kit.crumb(Vector3(330.0, 28.4, -124.5))


static func _terrace(kit: LandmarkKit) -> void:
	kit.box(Vector3(314.0, 0, -118.0), Vector3(15.0, 4.6, 67.0), BASE)
	kit.box(Vector3(314.0, 4.6, -118.0), Vector3(14.4, 0.12, 66.4), Color("#8D9BA8"), 0.0, false)
	for i: int in 14: ## Balustrade piers.
		kit.box(Vector3(307.0, 4.6, -150.0 + i * 4.95), Vector3(0.7, 1.3, 0.7), TRIM, 0.0, false)
	kit.box(Vector3(307.0, 5.5, -118.0), Vector3(0.5, 0.3, 66.0), TRIM, 0.0, false)
	for i: int in 13: ## Cardinal umbrellas: the lake front's row of red dots.
		var at := Vector3(311.0 + 2.6 * (i % 2), 4.7, -147.5 + i * 4.9)
		kit.box(at, Vector3(0.12, 2.4, 0.12), TRIM, 0.0, false)
		kit.drum(at + Vector3.UP * 2.1, 1.75, 0.1, 0.95, RED, RED, 8, false)
		kit.drum(at + Vector3.UP * 0.75, 0.6, 0.6, 0.08, TRIM, TRIM, 8, false)


static func _west_front(kit: LandmarkKit) -> void:
	for z: Array in [[-142.0, 18.0], [-100.5, 32.0]]:
		kit.facade(Vector3(326.0, 0, z[0]), Vector3(9.0, 16.0, z[1]), STONE, "punched", 4, TRIM, FLAT)
		kit.box(Vector3(326.0, 15.6, z[0]), Vector3(10.0, 0.6, z[1] + 0.4), TRIM, 0.0, false)
		kit.box(Vector3(321.8, 16.2, z[0]), Vector3(0.5, 1.1, z[1]), TRIM)
	## The pavilion.
	var hub := Vector3(330.0, 0, -124.5)
	kit.facade(hub, Vector3(18.0, 22.0, 17.0), STONE, "punched", 5, TRIM)
	for z: float in [-1.0, 1.0]: ## Quoined corners.
		kit.box(hub + Vector3(-8.9, 0, z * 7.9), Vector3(0.6, 22.0, 1.5), TRIM, 0.0, false)
	kit.box(hub + Vector3(0, 16.0, 0), Vector3(19.0, 0.6, 18.0), TRIM, 0.0, false)
	kit.box(hub + Vector3.UP * 22.0, Vector3(19.4, 0.8, 18.4), TRIM)
	kit.hip(hub + Vector3.UP * 22.8, Vector3(18.0, 5.6, 17.0), SLATE, 0.0, 0.0, 0.6, 5.0)
	kit.box(hub + Vector3(3.4, 22.8, 5.4), Vector3(2.4, 8.0, 2.4), STONE)
	kit.box(hub + Vector3(3.4, 30.6, 5.4), Vector3(3.0, 1.0, 3.0), TRIM)
	## Its west face: the great arched window, the balcony, the curved gable.
	CampusParts.arch(kit, hub + Vector3(-9.05, 4.8, 0), 270.0, Vector2(6.4, 9.0), TRIM, 0.2)
	CampusParts.arch(kit, hub + Vector3(-9.2, 5.2, 0), 270.0, Vector2(5.0, 7.9), GLASS, 0.2)
	kit.box(hub + Vector3(-9.6, 15.6, 0), Vector3(1.6, 1.3, 4.4), TRIM, 0.0, false)
	CampusParts.arch(kit, hub + Vector3(-9.0, 21.4, 0), 270.0, Vector2(7.0, 5.0), TRIM, 0.5)
	kit.dome(hub + Vector3(-9.6, 23.0, 0), 1.0, 1.4, STONE.darkened(0.12), 10, 3, false)


static func _north_front(kit: LandmarkKit) -> void:
	## The arcade under its copper roof, a tall entrance arch in the middle.
	kit.box(Vector3(351.0, 0, -141.0), Vector3(59.0, 9.4, 20.0), STONE)
	kit.box(Vector3(351.0, 9.4, -141.0), Vector3(60.0, 0.6, 21.0), TRIM)
	kit.hip(Vector3(351.0, 10.0, -141.0), Vector3(59.0, 3.6, 20.0), COPPER, 46.0)
	for i: int in 13:
		if absi(i - 6) < 1:
			continue
		var x := 351.0 + (i - 6) * 4.3 + signf(i - 6) * 1.0
		CampusParts.arch(kit, Vector3(x, 0.6, -151.0), 180.0, Vector2(3.5, 6.9), TRIM, 0.15)
		CampusParts.arch(kit, Vector3(x, 0.8, -151.12), 180.0, Vector2(2.8, 6.2), GLASS, 0.15)
	kit.box(Vector3(351.0, 0, -152.6), Vector3(8.4, 10.8, 4.4), STONE)
	kit.gable(Vector3(351.0, 10.8, -152.6), Vector3(4.4, 2.4, 8.4), TRIM, STONE, 90.0, 0.3)
	CampusParts.arch(kit, Vector3(351.0, 0.3, -154.8), 180.0, Vector2(5.2, 8.6), TRIM, 0.15)
	CampusParts.arch(kit, Vector3(351.0, 0.3, -154.95), 180.0, Vector2(4.0, 7.8), Color("#34424E"), 0.15)
	for x: float in [323.5, 379.5]: ## End pavilions with a curved gable each.
		kit.facade(Vector3(x, 0, -143.0), Vector3(8.4, 13.0, 19.0), STONE, "punched", 3, TRIM, FLAT)
		kit.box(Vector3(x, 13.0, -143.0), Vector3(9.2, 0.5, 19.8), TRIM)
		CampusParts.arch(kit, Vector3(x, 12.6, -152.6), 180.0, Vector2(6.4, 4.4), TRIM, 0.5)


## Four open concrete decks beside a hollow octagonal spiral.
static func _ramp(kit: LandmarkKit) -> void:
	kit.box(Vector3(436.0, 0, -70.0), Vector3(35.0, 12.4, 81.0), Color("#5E6266"))
	for i: int in 5:
		kit.box(Vector3(436.0, i * 3.0, -70.0), Vector3(36.0, 1.3, 82.0), CONCRETE)
	for i: int in 13:
		for x: float in [418.1, 453.9]:
			kit.box(Vector3(x, 0, -108.0 + i * 6.3), Vector3(0.7, 12.4, 0.8), CONCRETE, 0.0, false)
	kit.box(Vector3(436.0, 13.3, -70.0), Vector3(1.0, 0.9, 76.0), TRIM, 0.0, false)
	var hub := Vector3(434.0, 0, -124.0)
	kit.drum(hub, 9.6, 9.6, 13.6, Color("#5E6266"), CONCRETE, 8)
	for i: int in 5:
		kit.drum(hub + Vector3.UP * (i * 3.2), 13.0, 13.0, 1.4, CONCRETE, CONCRETE, 8)
	kit.drum(hub + Vector3.UP * 14.2, 6.4, 6.4, 0.06, Color("#33383D"), Color("#33383D"), 8, false)
