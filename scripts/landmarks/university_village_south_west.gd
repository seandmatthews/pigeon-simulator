extends RefCounted
## University Village, the south-west rows (ISU family housing, 1965-68):
## eighteen townhouse rows west of the Long Road bend in the shared
## TownhouseRow dress, each on the minimum rectangle of its OSM outline (the
## ways below). Which long face is the street is not in any photograph: it is
## the face towards the nearest of the village's own streets that runs
## parallel to the row, and it is unproven. Heights: TownhouseRow's; the
## photograph shows no chimney.

const NAME := "UniversityVillageSouthWest"
const AT := Vector2(533.2, -2032.8)
const REPLACES: Array[String] = [
	"way/183867901", "way/183867906", "way/183867909", "way/183867911", "way/183868083",
	"way/183868084", "way/183868085", "way/183868819", "way/183868820", "way/183868821",
	"way/183868822", "way/183868823", "way/183868824", "way/183868849", "way/183868850",
	"way/183868963", "way/183868964", "way/183868965",
]
const HEIGHT := TownhouseRow.TOP

## Middle x and z, length, depth, yaw in degrees, street side (+1 or -1), and
## the street that side was read towards.
const ROWS: Array[Array] = [
	[575.4, -1838.6, 16.8, 7.3, 7.1, 1], ## Bruner Drive
	[597.9, -1856.2, 33.9, 10.6, 97.1, -1], ## Long Road
	[568.6, -1860.5, 25.4, 7.6, 97.1, -1], ## Long Road
	[590.4, -1882.8, 25.3, 6.9, 7.1, 1], ## Bruner Drive
	[505.4, -1905.0, 25.5, 7.1, 0.6, 1], ## Bruner Drive
	[591.6, -1906.2, 34.3, 10.4, 7.2, 1], ## Bruner Drive
	[561.1, -1909.1, 26.1, 7.3, 97.2, -1], ## Long Road
	[480.8, -1919.8, 43.1, 10.3, 90.6, 1], ## Long Road
	[510.8, -1926.1, 17.4, 7.7, 90.6, 1], ## Long Road
	[578.3, -1932.5, 47.9, 10.4, 7.2, 1], ## Bruner Drive
	[498.9, -1955.3, 32.2, 11.0, -29.3, -1], ## Blankenburg Drive
	[582.1, -1997.5, 17.1, 7.5, -25.6, -1], ## Blankenburg Drive
	[507.7, -1999.1, 26.1, 8.2, -28.8, -1], ## Blankenburg Drive
	[590.3, -2023.1, 34.6, 9.6, 64.3, -1], ## Long Road
	[533.2, -2032.8, 25.9, 8.1, 16.1, -1], ## Blankenburg Drive
	[508.4, -2043.0, 31.8, 10.1, 106.2, 1], ## Long Road
	[536.5, -2066.0, 42.2, 9.8, 106.2, 1], ## Long Road
	[505.2, -2075.2, 34.6, 8.5, 16.2, -1], ## Blankenburg Drive
]


static func build(kit: LandmarkKit) -> void:
	for row: Array in ROWS:
		TownhouseRow.build(kit, row)
	kit.frame(AT, ROWS[14][4])
	kit.crumb(Vector3(0.0, HEIGHT, 0.0)) ## The Blankenburg Drive row's ridge.
