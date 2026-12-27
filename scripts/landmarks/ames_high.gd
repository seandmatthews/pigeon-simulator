extends RefCounted
## Ames High School (2022): ribbed pale concrete and dark glass under thin white
## roofs that sail past the walls, the gymnasium and auditorium standing over long
## classroom wings. Plan: OSM way 1089111012; looks from one photograph of the
## entrance and a USGS aerial; heights estimated. The school's badge is left out.
##
## The grounds, read off a true-scale aerial of the 2020s (square metres on both
## axes; the earlier pictures this file was first measured from were squashed
## north-south, and OSM's outlines now line up with this one). The stadium
## south-west of the school: an eight-lane track round the mapped football pitch
## (OSM way 199421736, a regulation 109 x 49 m), lettered AMES in its end zones,
## with the home stand and press box along the north-west straight and a roofed
## stand over the south-east straight; the striped lawn on the old school's site
## west of the school (the old building is demolished and not in OSM); the three
## mapped lots (OSM ways 1089111056, 1089111047, 1089111057) and the unmapped
## one by 20th Street, with their stall rows; and the mapped drives between them.
## The two sheds by the track (OSM ways 1089111016 and 1089111013) are the ticket
## booths, plain pale boxes. No court is mapped or visible at the school.

const NAME := "AmesHigh"
const AT := Vector2(1429.4, -1943.9)
const REPLACES: Array[String] = ["way/1089111012", "way/1089111016", "way/1089111013"]
const HEIGHT := 17.4

const TAN := Color("#D9CDB4")
const RIB := Color("#C4B598")
const GLASS := Color("#5F8494")
const WHITE := Color("#FAFAF4")
const POST := Color("#5E676C")
const ROOF := Color("#E4E1D8")
const ORANGE := Color("#EF6A2B")

const TRACK := Color("#8A95A1") ## The blue-grey track.
const TURF := Color("#5E8A3C")
const STRIPE := Color("#54803A") ## Every other mowing stripe.
const END_ZONE := Color("#2F5A35")
const LINE := Color("#E8E8E2")
const ASPHALT := Color("#B3B1AB") ## The lots read pale in the aerial.
const ALUMINIUM := Color("#C8CAC8")
const SEAT := Color("#8E9498")
const BLEACHER_BLUE := Color("#9FB3C0")
const PRESS := Color("#D8D4C8")
const BOOTH := Color("#E3E0D6") ## The ticket booths by the track.

## The stadium is centred on the mapped pitch and turned with it: the pitch's
## axis runs 19.75 degrees south of east. +x of the frame runs down the pitch
## toward its east end, +z toward the south-east straight.
const STADIUM_AT := Vector2(1289.6, -1781.9)
const STADIUM_YAW := -19.75
const TRACK_HALF := 46.0 ## Half the straights' length, to the curves' centres.
const TRACK_R := 45.5 ## The outer radius of the eight lanes.
const LANES := 8
const LANE := 1.22
const FIELD_HALF := 54.7 ## The end lines, 120 yards apart.
const FIELD_WIDE := 24.5 ## The sidelines, 160 feet apart.
const GOAL := 45.7 ## The goal lines.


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
	_stadium(kit)
	_booths(kit)
	_old_site(kit)
	_lots(kit)
	kit.crumb(Vector3(1450.9, 9.6, -1990.0))


## The outline of a running track: two straights `half` long joined by
## semicircles of `radius`, in the current frame, +x along the axis.
static func _oval(half: float, radius: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for end: float in [1.0, -1.0]:
		var start := -PI * 0.5 if end > 0.0 else PI * 0.5
		for i: int in 17:
			var a := start + PI * i / 16.0
			ring.append(Vector2(end * half + cos(a) * radius, sin(a) * radius))
	return ring


## The stadium: the blue-grey ring, seven white lines between its eight lanes,
## the striped field with its lines and lettered end zones, and the two stands.
static func _stadium(kit: LandmarkKit) -> void:
	kit.frame(STADIUM_AT, STADIUM_YAW)
	kit.patch(_oval(TRACK_HALF, TRACK_R), 0.055, TRACK)
	for lane: int in LANES - 1:
		var r := TRACK_R - (lane + 1) * LANE
		for side: float in [-1.0, 1.0]:
			_rect(kit, -TRACK_HALF, TRACK_HALF, side * r - 0.06, side * r + 0.06, 0.065, LINE)
		for end: float in [1.0, -1.0]:
			var start := -PI * 0.5 if end > 0.0 else PI * 0.5
			for i: int in 12:
				var a0 := start + PI * i / 12.0
				var a1 := start + PI * (i + 1) / 12.0
				kit.patch(PackedVector2Array([
						Vector2(end * TRACK_HALF + cos(a0) * (r - 0.06), sin(a0) * (r - 0.06)),
						Vector2(end * TRACK_HALF + cos(a1) * (r - 0.06), sin(a1) * (r - 0.06)),
						Vector2(end * TRACK_HALF + cos(a1) * (r + 0.06), sin(a1) * (r + 0.06)),
						Vector2(end * TRACK_HALF + cos(a0) * (r + 0.06), sin(a0) * (r + 0.06))]), 0.065, LINE)
	var inner := TRACK_R - LANES * LANE
	kit.patch(_oval(TRACK_HALF, inner), 0.07, TURF)
	for i: int in 10: ## Mowing stripes across the field, goal line to goal line.
		if i % 2 == 0:
			_rect(kit, -FIELD_HALF + i * FIELD_HALF / 5.0, -FIELD_HALF + (i + 1) * FIELD_HALF / 5.0,
					-inner + 1.5, inner - 1.5, 0.074, STRIPE)
	## The field: the regulation pitch OSM maps, its two end zones dark.
	_rect(kit, GOAL, FIELD_HALF, -FIELD_WIDE, FIELD_WIDE, 0.078, END_ZONE)
	_rect(kit, -FIELD_HALF, -GOAL, -FIELD_WIDE, FIELD_WIDE, 0.078, END_ZONE)
	for side: float in [-1.0, 1.0]:
		_rect(kit, -FIELD_HALF, FIELD_HALF, side * FIELD_WIDE - 0.08, side * FIELD_WIDE + 0.08, 0.082, LINE)
		_rect(kit, side * FIELD_HALF - 0.08, side * FIELD_HALF + 0.08, -FIELD_WIDE, FIELD_WIDE, 0.082, LINE)
		_rect(kit, side * GOAL - 0.1, side * GOAL + 0.1, -FIELD_WIDE, FIELD_WIDE, 0.082, LINE)
	for k: int in range(-4, 5):
		_rect(kit, k * 9.14 - 0.06, k * 9.14 + 0.06, -FIELD_WIDE, FIELD_WIDE, 0.082, LINE)
	BlockLetters.write(kit, "AMES", Vector3(50.2, 0.09, 0.0), Vector3(0, 0, -1), Vector3(-1, 0, 0), 6.0, LINE, 0.02)
	BlockLetters.write(kit, "AMES", Vector3(-50.2, 0.09, 0.0), Vector3(0, 0, 1), Vector3(1, 0, 0), 6.0, LINE, 0.02)
	## The home stand rises away from the north-west straight, its press box on top.
	kit.hull(Vector3.ZERO, [Vector3(-35, 0, -47), Vector3(50, 0, -47), Vector3(50, 0, -58), Vector3(-35, 0, -58)],
			[Vector3(-35, 1.6, -47), Vector3(50, 1.6, -47), Vector3(50, 8.0, -58), Vector3(-35, 8.0, -58)],
			ALUMINIUM, ALUMINIUM)
	for v: float in [-49.5, -52.0, -54.5, -57.0]:
		kit.box(Vector3(7.5, 1.6 + (-v - 47.0) * 6.4 / 11.0, v), Vector3(85.0, 0.12, 0.3), SEAT, 0.0, false)
	kit.box(Vector3(20.0, 8.0, -55.5), Vector3(16.0, 3.0, 4.5), PRESS)
	kit.box(Vector3(20.0, 9.0, -53.2), Vector3(16.1, 1.2, 0.1), GLASS, 0.0, false)
	## The visitors' stand along the south-east straight, roofed in blue: the
	## roof runs out over the outer lanes on posts.
	kit.hull(Vector3.ZERO, [Vector3(-32, 0, 47), Vector3(32, 0, 47), Vector3(32, 0, 58), Vector3(-32, 0, 58)],
			[Vector3(-32, 1.6, 47), Vector3(32, 1.6, 47), Vector3(32, 6.0, 58), Vector3(-32, 6.0, 58)],
			BLEACHER_BLUE, BLEACHER_BLUE)
	kit.box(Vector3(0.0, 8.6, 48.5), Vector3(66.0, 0.3, 21.0), BLEACHER_BLUE)
	for i: int in 9:
		kit.box(Vector3(-32.0 + i * 8.0, 0.0, 46.5), Vector3(0.35, 8.6, 0.35), SEAT)
	for v: float in [49.5, 52.0, 54.5, 57.0]:
		kit.box(Vector3(0.0, 1.6 + (v - 47.0) * 4.4 / 11.0, v), Vector3(64.0, 0.12, 0.3), SEAT, 0.0, false)


## The two ticket booths by the track: small flat pale boxes where the game
## drew pitched-roof houses.
static func _booths(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.box(Vector3(1189.6, 0, -1829.7), Vector3(10.0, 4.6, 19.4), BOOTH, -11.5)
	kit.box(Vector3(1189.6, 4.6, -1829.7), Vector3(10.8, 0.35, 20.2), ROOF, -11.5)
	kit.box(Vector3(1189.6, 2.6, -1829.7), Vector3(10.1, 1.1, 19.5), GLASS, -11.5, false)
	kit.box(Vector3(1420.8, 0, -1763.9), Vector3(7.4, 4.0, 11.4), BOOTH)
	kit.box(Vector3(1420.8, 4.0, -1763.9), Vector3(8.0, 0.3, 12.0), ROOF)
	kit.box(Vector3(1420.8, 2.3, -1763.9), Vector3(7.5, 0.9, 11.5), GLASS, 0.0, false)


## The old school's site west of the drive, mown in stripes in the aerial. The
## building itself is gone and OSM does not hold it, so only the lawn is drawn.
static func _old_site(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for i: int in 9:
		_rect(kit, 1194.0 + i * 13.1, 1194.0 + (i + 1) * 13.1, -2066.0, -1994.0, 0.056,
				TURF if i % 2 == 0 else STRIPE)


const LOT_NORTH: Array = [
	Vector2(1439.3, -1745.0), Vector2(1439.1, -1751.9), Vector2(1436.0, -1755.8), Vector2(1436.3, -1771.1),
	Vector2(1438.4, -1775.1), Vector2(1441.0, -1777.5), Vector2(1444.7, -1778.0), Vector2(1445.6, -1779.2),
	Vector2(1445.5, -1783.5), Vector2(1513.1, -1783.3), Vector2(1513.0, -1759.4), Vector2(1514.6, -1758.3),
	Vector2(1526.2, -1758.5), Vector2(1527.4, -1759.7), Vector2(1527.4, -1764.6), Vector2(1598.2, -1767.5),
	Vector2(1598.7, -1763.0), Vector2(1599.9, -1762.3), Vector2(1611.0, -1762.4), Vector2(1611.9, -1763.3),
	Vector2(1611.7, -1767.9), Vector2(1637.0, -1769.3), Vector2(1636.9, -1763.4), Vector2(1638.0, -1762.7),
	Vector2(1645.2, -1763.0), Vector2(1646.0, -1737.8), Vector2(1641.0, -1737.3), Vector2(1640.0, -1736.2),
	Vector2(1640.4, -1731.2), Vector2(1529.1, -1726.4), Vector2(1528.5, -1731.6), Vector2(1526.6, -1732.7),
	Vector2(1521.3, -1733.8), Vector2(1518.1, -1736.1), Vector2(1516.4, -1740.2), Vector2(1516.3, -1746.3),
	Vector2(1516.1, -1750.1), Vector2(1515.4, -1751.0), Vector2(1514.4, -1751.0), Vector2(1513.5, -1750.4),
	Vector2(1513.4, -1749.3), Vector2(1513.5, -1745.0),
]
const LOT_EAST: Array = [
	Vector2(1556.7, -1926.2), Vector2(1528.5, -1911.3), Vector2(1531.1, -1906.5), Vector2(1525.4, -1903.4),
	Vector2(1529.0, -1896.6), Vector2(1526.6, -1895.2), Vector2(1526.7, -1873.6), Vector2(1530.8, -1865.7),
	Vector2(1526.0, -1863.2), Vector2(1529.6, -1856.3), Vector2(1525.9, -1854.4), Vector2(1526.9, -1833.7),
	Vector2(1531.0, -1825.0), Vector2(1526.2, -1822.7), Vector2(1530.9, -1812.8), Vector2(1525.9, -1810.5),
	Vector2(1526.8, -1792.6), Vector2(1534.7, -1777.8), Vector2(1546.7, -1784.1), Vector2(1548.2, -1781.2),
	Vector2(1552.4, -1783.4), Vector2(1562.7, -1783.2), Vector2(1567.0, -1785.6), Vector2(1568.5, -1783.0),
	Vector2(1573.3, -1785.7), Vector2(1604.7, -1793.0), Vector2(1622.6, -1802.5),
]
const LOT_STAFF: Array = [
	Vector2(1495.0, -2005.1), Vector2(1511.9, -2013.9), Vector2(1466.9, -2099.3), Vector2(1449.9, -2090.4),
]
## The unmapped lot between 20th Street and the striped lawn.
const LOT_PRACTICE: Array = [Vector2(1194.0, -2101.0), Vector2(1322.0, -2101.0), Vector2(1322.0, -2066.0), Vector2(1194.0, -2066.0)]
## The mapped drives, each a centreline: the west drive from 20th Street, the
## loop road round the west grounds, the entrance drive, the east drive and the
## north lot's aisles.
const DRIVE_WEST: Array = [
	Vector2(1322.8, -2122.6), Vector2(1323.1, -2055.1), Vector2(1325.6, -2040.9), Vector2(1330.4, -2029.0),
	Vector2(1399.6, -1894.7), Vector2(1408.8, -1874.9), Vector2(1413.8, -1858.0), Vector2(1417.4, -1832.5),
	Vector2(1422.7, -1804.4), Vector2(1428.8, -1790.3), Vector2(1435.1, -1780.7), Vector2(1446.3, -1771.7),
]
const DRIVE_LOOP: Array = [
	Vector2(1200.2, -2093.2), Vector2(1189.8, -2092.4), Vector2(1178.3, -2088.7), Vector2(1169.4, -2082.6),
	Vector2(1162.3, -2073.8), Vector2(1158.6, -2063.4), Vector2(1157.5, -2051.7), Vector2(1159.3, -2043.9),
	Vector2(1162.2, -2037.2), Vector2(1191.1, -1978.5), Vector2(1191.1, -1969.5), Vector2(1187.7, -1959.0),
	Vector2(1177.5, -1940.2), Vector2(1173.4, -1927.0), Vector2(1171.4, -1914.6), Vector2(1174.3, -1897.3),
	Vector2(1180.6, -1885.5), Vector2(1195.3, -1869.0), Vector2(1269.0, -1840.4),
]
const DRIVE_ENTRANCE: Array = [
	Vector2(1437.1, -2124.3), Vector2(1437.0, -2106.1), Vector2(1438.0, -2096.9), Vector2(1442.1, -2085.4),
	Vector2(1485.8, -2004.9), Vector2(1491.6, -1998.4), Vector2(1499.7, -1994.4), Vector2(1507.1, -1992.7),
	Vector2(1515.6, -1993.9), Vector2(1534.2, -2004.0),
]
const DRIVE_EAST: Array = [
	Vector2(1566.6, -1942.4), Vector2(1525.2, -1920.9), Vector2(1522.0, -1917.1), Vector2(1520.7, -1912.1),
	Vector2(1520.4, -1905.3), Vector2(1519.6, -1773.5), Vector2(1559.3, -1773.9), Vector2(1567.1, -1774.4),
	Vector2(1580.3, -1776.8), Vector2(1618.4, -1785.2), Vector2(1642.7, -1797.6),
]
const DRIVE_NORTH: Array = [
	Vector2(1519.6, -1773.5), Vector2(1454.6, -1772.9), Vector2(1449.9, -1772.7), Vector2(1446.3, -1771.7),
	Vector2(1443.5, -1769.1), Vector2(1442.5, -1765.3), Vector2(1442.7, -1760.7), Vector2(1444.5, -1756.8),
	Vector2(1446.7, -1755.4), Vector2(1450.3, -1754.4), Vector2(1455.5, -1754.1), Vector2(1519.8, -1754.8),
	Vector2(1625.8, -1758.8), Vector2(1632.4, -1758.7), Vector2(1636.1, -1755.8), Vector2(1637.2, -1750.6),
	Vector2(1636.9, -1744.3), Vector2(1633.1, -1740.2), Vector2(1626.4, -1739.6), Vector2(1527.9, -1735.9),
]


## The lots and the drives between them. The game paves only lots of 1.5 ha and
## up; none of these reaches 0.9 ha, so none is drawn twice.
static func _lots(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for drive: Array in [DRIVE_WEST, DRIVE_LOOP, DRIVE_ENTRANCE, DRIVE_EAST, DRIVE_NORTH]:
		_drive(kit, drive, 7.0)
	var north := PackedVector2Array(LOT_NORTH)
	var east := PackedVector2Array(LOT_EAST)
	var staff := PackedVector2Array(LOT_STAFF)
	var practice := PackedVector2Array(LOT_PRACTICE)
	for lot: PackedVector2Array in [north, east, staff, practice]:
		kit.patch(lot, 0.05, ASPHALT)
	## Stall rows: lines across the row, every 2.75 m along it.
	for z: float in [-1774.0, -1754.0, -1735.0]:
		_stalls(kit, north, Vector2(1540.0, z), Vector2.RIGHT, 100.0)
	for x: float in [1536.0, 1550.0, 1564.0, 1578.0, 1592.0, 1606.0]:
		_stalls(kit, east, Vector2(x, -1850.0), Vector2.DOWN, 75.0)
	var long := Vector2(0.467, 0.884) ## The staff lot's long axis.
	for side: float in [-6.0, 0.0, 6.0]:
		_stalls(kit, staff, Vector2(1480.9, -2052.2) + Vector2(0.884, -0.467) * side, long, 44.0)
	for z: float in [-2089.0, -2073.0]:
		_stalls(kit, practice, Vector2(1259.0, z), Vector2.RIGHT, 59.0)


## One row of stalls: white lines five metres long across the row, every 2.75 m
## along it, each kept only where both its ends lie inside `lot`.
static func _stalls(kit: LandmarkKit, lot: PackedVector2Array, at: Vector2, along: Vector2, half: float) -> void:
	var across := Vector2(-along.y, along.x)
	var t := -half + 1.4
	while t <= half:
		var p := at + along * t
		var a := p - across * 2.5
		var b := p + across * 2.5
		if Geometry2D.is_point_in_polygon(a, lot) and Geometry2D.is_point_in_polygon(b, lot):
			kit.patch(PackedVector2Array([a, b, b + along * 0.12, a + along * 0.12]), 0.07, LINE)
		t += 2.75


## A drive: a band `width` metres wide along a mapped centreline.
static func _drive(kit: LandmarkKit, line: Array, width: float) -> void:
	for i: int in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var side := (b - a).normalized().orthogonal() * width * 0.5
		kit.patch(PackedVector2Array([a - side, b - side, b + side, a + side]), 0.05, ASPHALT)


## A flat rectangle on the ground, lying at `y`, in the current frame.
static func _rect(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float, y: float, color: Color) -> void:
	kit.patch(PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]), y, color)
