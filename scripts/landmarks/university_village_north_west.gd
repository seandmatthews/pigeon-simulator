extends RefCounted
## University Village, the north-west rows (ISU family housing, 1965-68): nine
## townhouse rows in the shared TownhouseRow dress, each on the minimum
## rectangle of its OSM outline (the ways below), so a sawtooth edge is
## squared off. Which long face is the street is not in any photograph: it is
## the face towards the nearest of the village's own streets that runs
## parallel to the row, and it is unproven. Heights: TownhouseRow's; the
## photograph shows no chimney.

const NAME := "UniversityVillageNorthWest"
const AT := Vector2(629.6, -2216.4)
const REPLACES: Array[String] = [
	"way/183872187", "way/183872214", "way/183872215", "way/183872216", "way/183872217",
	"way/183872405", "way/183872406", "way/183872407", "way/183872408",
]
const HEIGHT := TownhouseRow.TOP

## Middle x and z, length, depth, yaw in degrees, street side (+1 or -1), and
## the street that side was read towards.
const ROWS: Array[Array] = [
	[631.2, -2123.6, 35.4, 10.5, 0.1, 1], ## Blankenburg Drive
	[553.3, -2133.4, 16.5, 8.1, 2.1, 1], ## Blankenburg Drive
	[575.8, -2142.9, 35.8, 10.6, 92.1, 1], ## Long Road
	[534.8, -2159.5, 35.4, 11.4, 92.1, 1], ## Long Road
	[567.2, -2174.6, 34.6, 8.1, 2.1, -1], ## Edenburn Drive
	[655.5, -2175.8, 35.6, 11.2, 6.2, -1], ## Edenburn Drive
	[625.8, -2184.6, 34.6, 11.1, 93.0, -1], ## Long Road
	[662.0, -2201.5, 26.4, 8.2, 95.0, -1], ## Long Road
	[629.6, -2216.4, 34.1, 8.4, 5.0, -1], ## Edenburn Drive
]


static func build(kit: LandmarkKit) -> void:
	for row: Array in ROWS:
		TownhouseRow.build(kit, row)
	kit.frame(AT, ROWS[8][4])
	kit.crumb(Vector3(0.0, HEIGHT, 0.0)) ## The south row's ridge.
