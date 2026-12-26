extends RefCounted
## University Village, the north-east rows (ISU family housing, 1965-68):
## sixteen townhouse rows in the shared TownhouseRow dress, each on the
## minimum rectangle of its OSM outline (the ways below). Which long face is
## the street is not in any photograph: it is the face towards the nearest of
## the village's own streets that runs parallel to the row, and it is unproven.
## Heights: TownhouseRow's; the photograph shows no chimney.

const NAME := "UniversityVillageNorthEast"
const AT := Vector2(735.9, -2155.2)
const REPLACES: Array[String] = [
	"way/183870914", "way/183870915", "way/183870916", "way/183870917", "way/183871960",
	"way/183871962", "way/183871963", "way/183871965", "way/183871969", "way/183871975",
	"way/183872183", "way/183872184", "way/183872185", "way/183872186", "way/183872401",
	"way/183872402",
]
const HEIGHT := TownhouseRow.TOP

## Middle x and z, length, depth, yaw in degrees, street side (+1 or -1), and
## the street that side was read towards.
const ROWS: Array[Array] = [
	[735.3, -2118.7, 26.5, 7.8, -0.6, 1], ## Blankenburg Drive
	[700.8, -2120.6, 26.7, 11.5, -0.3, 1], ## Blankenburg Drive
	[794.9, -2123.9, 27.0, 8.4, 5.3, 1], ## Blankenburg Drive
	[668.0, -2128.2, 26.7, 7.4, -1.2, 1], ## Blankenburg Drive
	[820.4, -2135.4, 35.5, 7.6, 95.3, -1], ## Stotts Road
	[711.2, -2152.4, 26.6, 8.4, 101.6, 1], ## Stotts Road
	[735.9, -2155.2, 35.5, 10.9, 105.3, 1], ## Stotts Road
	[783.5, -2155.4, 35.3, 11.3, 102.9, -1], ## Stotts Road
	[810.8, -2169.8, 35.4, 8.1, 13.5, -1], ## Edenburn Drive
	[696.3, -2181.8, 35.4, 7.8, 13.9, -1], ## Edenburn Drive
	[724.9, -2194.8, 35.3, 12.5, 105.3, 1], ## Stotts Road
	[684.4, -2210.0, 35.5, 8.1, 95.0, 1], ## Stotts Road
	[777.0, -2210.7, 35.0, 7.9, 15.2, -1], ## Edenburn Drive
	[812.9, -2220.5, 26.6, 10.7, 15.2, -1], ## Edenburn Drive
	[708.8, -2223.3, 25.5, 8.0, 15.3, -1], ## Edenburn Drive
	[760.2, -2233.4, 26.5, 7.9, 105.3, -1], ## Stotts Road
]


static func build(kit: LandmarkKit) -> void:
	for row: Array in ROWS:
		TownhouseRow.build(kit, row)
	kit.frame(AT, ROWS[6][4])
	kit.crumb(Vector3(0.0, HEIGHT, 0.0)) ## The Stotts Road row's ridge.
