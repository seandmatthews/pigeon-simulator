extends RefCounted
## Ames High School (2022): ribbed pale concrete and dark glass under thin white
## roofs that sail past the walls, the gymnasium and auditorium standing over long
## classroom wings. Plan: OSM way 1089111012; looks from one photograph of the
## entrance and a USGS aerial; heights estimated. The school's badge is left out.

const NAME := "AmesHigh"
const AT := Vector2(1429.4, -1943.9)
const REPLACES: Array[String] = ["way/1089111012"]
const HEIGHT := 17.4

const TAN := Color("#D9CDB4")
const RIB := Color("#C4B598")
const GLASS := Color("#5F8494")
const WHITE := Color("#FAFAF4")
const POST := Color("#5E676C")
const ROOF := Color("#E4E1D8")
const ORANGE := Color("#EF6A2B")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var turn := rad_to_deg(0.2772)
	CampusParts.wings(kit, [[1450.9, -1959.7, 50.8, 218.9], [1446.6, -1859.6, 14.0, 137.6], [1403.9, -2009.7, 14.0, 118.2],
			[1364.0, -2035.3, 32.3, 25.9], [1388.4, -2025.1, 22.0, 75.7], [1503.8, -1887.8, 14.0, 51.6], [1488.3, -1792.4, 31.2, 14.5]],
			9.6, TAN, "ribbon", 2, WHITE, ROOF, turn)
	CampusParts.wings(kit, [[1413.6, -2075.8, 42.6, 24.9], [1436.0, -1861.2, 9.0, 98.4], [1469.3, -2009.0, 14.0, 51.0]], 9.6, GLASS, "curtain", 2, WHITE, ROOF, turn)
	## The gymnasium and the auditorium: tall ribbed boxes with a white brim.
	for block: Array in [[1482.7, -1826.7, 39.2, 54.4, 13.6], [1487.5, -1965.2, 24.0, 43.1, 14.6], [1443.0, -1900.0, 36.0, 44.0, 16.6]]:
		var foot := Vector3(block[0], 0, block[1])
		kit.box(foot, Vector3(block[2], block[4], block[3]), TAN, turn)
		for facing: float in [90.0, 270.0]:
			var count := int(block[3] / 2.4)
			for i: int in count:
				kit.box(CampusParts.point(foot, turn + facing, (i - (count - 1) * 0.5) * 2.4, 0.4, block[2] * 0.5 + 0.05), Vector3(0.9, block[4] - 1.0, 0.24), RIB, turn + facing, false)
		kit.box(foot + Vector3.UP * (block[4] as float), Vector3(block[2] + 2.4, 0.5, block[3] + 2.4), ROOF, turn)
	kit.box(Vector3(1443.0, 17.1, -1900.0), Vector3(20.0, 0.3, 26.0), ROOF, turn)
	## The entrance on the car-park side: a glass hall under one sailing roof.
	var door := Vector3(1478.0, 0, -1935.0)
	kit.facade(CampusParts.point(door, turn + 90.0, 0, 0, 4.0), Vector3(28.0, 10.4, 18.0), GLASS, "curtain", 3, POST, ROOF, turn + 90.0)
	kit.box(CampusParts.point(door, turn + 90.0, 0, 10.4, 7.0), Vector3(34.0, 0.7, 26.0), WHITE, turn + 90.0)
	kit.box(CampusParts.point(door, turn + 90.0, 0, 9.0, 13.2), Vector3(26.0, 0.9, 0.2), ORANGE, turn + 90.0, false)
	var walk := CampusParts.point(door, turn + 90.0, 20.0, 4.6, 26.0)
	kit.box(walk, Vector3(44.0, 0.6, 14.0), WHITE, turn + 90.0)
	for i: int in 5:
		for side: float in [-1.0, 1.0]:
			kit.box(CampusParts.point(door, turn + 90.0, 2.0 + i * 9.0, 0, 26.0 + side * 5.6), Vector3(0.5, 4.6, 0.5), POST, turn + 90.0)
	var wall := CampusParts.point(Vector3(1487.5, 0, -1965.2), turn + 90.0, 0, 10.6, 12.2)
	kit.box(wall + Vector3.DOWN * 1.7, Vector3(20.0, 3.4, 0.3), TAN, turn + 90.0, false)
	BlockLetters.write(kit, "AMES HIGH", CampusParts.point(wall, turn + 90.0, 0, 0, 0.2),
			CampusParts.point(Vector3.ZERO, turn + 90.0, 1, 0, 0), Vector3.UP, 2.2, ORANGE, 0.25)
	kit.crumb(Vector3(1450.9, 9.6, -1990.0))
