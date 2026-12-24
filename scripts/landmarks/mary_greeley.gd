extends RefCounted
## Mary Greeley Medical Center and McFarland Clinic: the hospital's bowed brick
## west tower on stone piers, the round glass lobby with its fan canopy, and the
## clinic across 12th Street. Plans: OSM relation 11700175 and way 255604119 and a
## USGS aerial; looks from four photographs. Floors: six in the tower, six in the
## clinic (23 m); the lower wings are estimated.

const NAME := "MaryGreeley"
const AT := Vector2(3150.0, -1115.0)
const REPLACES: Array[String] = ["relation/11700175", "way/255604119"]
const HEIGHT := 30.4

const TAN := Color("#C98F62")
const TAUPE := Color("#A58E7E")
const PALE := Color("#EFE7D8")
const STONE := Color("#CBAA7E")
const GLASS := Color("#7FB0C4")
const DARK := Color("#47525A")
const BLUE := Color("#2C86C9")
const ROOF := Color("#E4E1D8")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The west tower: five straight lengths that follow a gentle bow.
	for i: int in 5:
		var t := (i - 2) * 0.5
		var z := -1092.0 + i * 0.0 + (i - 2) * 19.6
		var x := 3074.0 - (1.0 - t * t) * 5.0
		var turn := -t * 14.0
		kit.facade(Vector3(x, 4.4, z), Vector3(20.6, 22.0, 23.0), TAUPE, "punched", 5, PALE, ROOF, 90.0 + turn)
		kit.box(Vector3(x, 0, z), Vector3(20.0, 4.4, 20.0), DARK, 90.0 + turn)
		kit.box(Vector3(x, 4.2, z), Vector3(20.8, 1.3, 23.6), PALE, 90.0 + turn, false)
		kit.box(Vector3(x, 26.4, z), Vector3(20.8, 0.9, 23.6), PALE, 90.0 + turn)
		for k: int in 3: ## Rough stone piers.
			kit.box(CampusParts.point(Vector3(x, 0, z), 270.0 + turn, (k - 1) * 6.8, 0, 11.0), Vector3(2.0, 4.4, 1.8), STONE, 270.0 + turn)
	kit.box(Vector3(3077.0, 27.3, -1092.0), Vector3(12.0, 3.1, 40.0), ROOF)
	## The older wings.
	CampusParts.wings(kit, [[3119.3, -1083.2, 52.0, 37.5], [3188.2, -1140.0, 87.6, 48.0], [3172.0, -1075.0, 62.0, 40.0]], 15.0, TAN, "ribbon", 4, PALE, ROOF)
	CampusParts.wings(kit, [[3222.0, -1090.0, 28.0, 80.0], [3190.0, -1108.0, 70.0, 22.0], [3166.0, -1051.3, 43.3, 12.0]], 10.5, TAN, "punched", 3, PALE, ROOF)
	kit.facade(Vector3(3196.0, 0, -1144.0), Vector3(30.0, 21.0, 26.0), TAN, "punched", 6, PALE, ROOF)
	kit.box(Vector3(3196.0, 21.0, -1144.0), Vector3(16.0, 2.6, 14.0), ROOF)
	## The round glass lobby at the front door, with stone piers and its brim.
	var lobby := Vector3(3116.0, 0, -1118.0)
	kit.drum(lobby, 17.0, 17.0, 11.6, GLASS, ROOF, 28)
	for y: float in [0.0, 4.6, 5.4, 9.0]:
		kit.drum(lobby + Vector3.UP * y, 17.12, 17.12, 0.35, DARK, DARK, 28, false)
	for i: int in 14:
		var a := TAU * i / 14.0
		kit.box(lobby + Vector3(cos(a) * 17.0, 0, sin(a) * 17.0), Vector3(1.1, 9.4, 1.1) if i % 3 == 0 else Vector3(0.3, 11.6, 0.3), STONE if i % 3 == 0 else DARK, -rad_to_deg(a), false)
	kit.drum(lobby + Vector3.UP * 11.6, 18.8, 19.4, 0.6, PALE, ROOF, 28)
	## The entrance canopy, slatted glass on stone legs, and the plain sign.
	kit.box(Vector3(3138.5, 0, -1128.0), Vector3(12.6, 9.0, 27.0), PALE)
	BlockLetters.write(kit, "MARY GREELEY", Vector3(3138.5, 7.6, -1141.7), Vector3.LEFT, Vector3.UP, 1.1, BLUE, 0.2)
	kit.hull(Vector3(3137.0, 4.6, -1146.6), [Vector3(-8, 0, -4.8), Vector3(8, 0, -4.8), Vector3(8, 0, 4.8), Vector3(-8, 0, 4.8)],
			[Vector3(-8, 1.3, -4.8), Vector3(8, 1.3, -4.8), Vector3(8, 0.4, 4.8), Vector3(-8, 0.4, 4.8)], PALE, Color("#CDE6EA"))
	for x: float in [-6.0, 6.0]:
		kit.box(Vector3(3137.0 + x, 0, -1149.0), Vector3(1.4, 4.6, 1.4), STONE)
	## McFarland Clinic.
	CampusParts.wings(kit, [[3154.0, -1217.0, 48.0, 39.6], [3158.0, -1184.8, 27.8, 26.0]], 22.4, TAUPE, "ribbon", 6, PALE, ROOF)
	CampusParts.wings(kit, [[3123.0, -1210.4, 17.0, 34.0], [3161.3, -1240.8, 34.3, 8.6], [3183.1, -1211.0, 11.0, 18.8], [3127.2, -1191.2, 17.0, 11.8]], 8.4, PALE, "ribbon", 2, PALE, ROOF)
	kit.box(Vector3(3154.0, 22.4, -1217.0), Vector3(18.0, 3.0, 14.0), ROOF)
	kit.crumb(Vector3(3119.0, 15.0, -1074.0))
