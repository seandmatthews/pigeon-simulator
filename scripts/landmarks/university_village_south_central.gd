extends RefCounted
## University Village, the south-central rows (ISU family housing, 1965-68):
## twenty-two townhouse rows between the Long Road bend and Stotts Road in the
## shared TownhouseRow dress, each on the minimum rectangle of its OSM outline
## (the ways below; way 183868847 is an L of two rows). Which long face is the
## street is not in any photograph: it is the face towards the nearest of the
## village's own streets that runs parallel to the row, and it is unproven.
## Heights: TownhouseRow's; the photograph shows no chimney.

const NAME := "UniversityVillageSouthCentral"
const AT := Vector2(661.7, -1979.3)
const REPLACES: Array[String] = [
	"way/183868086", "way/183868087", "way/183868088", "way/183868089", "way/183868090",
	"way/183868091", "way/183868094", "way/183868095", "way/183868096", "way/183868825",
	"way/183868826", "way/183868828", "way/183868833", "way/183868835", "way/183868839",
	"way/183868843", "way/183868844", "way/183868845", "way/183868846", "way/183868847",
	"way/183868848",
]
const HEIGHT := TownhouseRow.TOP

## Middle x and z, length, depth, yaw in degrees, street side (+1 or -1), and
## the street that side was read towards.
const ROWS: Array[Array] = [
	[683.3, -1843.5, 34.0, 7.7, 6.5, 1], ## Bruner Drive
	[646.8, -1845.9, 25.7, 7.4, 7.1, 1], ## Bruner Drive
	[640.1, -1870.8, 26.1, 7.5, 90.8, 1], ## Stotts Road
	[694.2, -1870.8, 25.8, 7.1, 90.3, 1], ## Stotts Road
	[668.7, -1876.3, 34.4, 7.9, 0.8, 1], ## Bruner Drive
	[663.9, -1898.6, 25.7, 7.9, 0.8, 1], ## Bruner Drive
	[641.3, -1912.9, 34.5, 10.5, 90.8, 1], ## Stotts Road
	[674.4, -1918.8, 33.3, 10.9, -22.3, 1], ## Bruner Drive
	[617.1, -1922.4, 35.2, 7.5, 97.2, -1], ## Long Road
	[644.1, -1956.7, 17.4, 7.7, -25.6, -1], ## Blankenburg Drive
	[689.7, -1963.4, 26.3, 12.6, -25.6, -1], ## Blankenburg Drive
	[716.7, -1964.6, 25.9, 10.1, 64.2, 1], ## Stotts Road
	[628.0, -1970.7, 25.4, 10.4, 64.4, -1], ## Long Road
	[661.7, -1979.3, 34.6, 10.9, 64.3, 1], ## Stotts Road
	[689.9, -1983.8, 17.3, 7.9, 64.3, 1], ## Stotts Road
	[635.7, -1992.8, 25.9, 7.9, -25.6, -1], ## Blankenburg Drive
	[605.2, -1996.7, 25.5, 8.4, 64.4, -1], ## Long Road
	[706.0, -1998.7, 33.1, 11.4, -25.6, -1], ## Blankenburg Drive
	[666.2, -2008.6, 17.3, 7.5, -25.6, -1], ## Blankenburg Drive
	[616.5, -2014.9, 17.9, 11.6, 64.4, -1], ## Long Road
	[645.0, -2017.7, 17.1, 7.9, 64.3, -1], ## Long Road
	[617.1, -2044.9, 33.5, 10.5, -25.6, -1], ## Blankenburg Drive
]


static func build(kit: LandmarkKit) -> void:
	for row: Array in ROWS:
		TownhouseRow.build(kit, row)
	kit.frame(AT, ROWS[13][4])
	kit.crumb(Vector3(0.0, HEIGHT, 0.0)) ## The long Stotts Road row's ridge.
