extends RefCounted
## University Village, the south-east rows (ISU family housing, 1965-68): nine
## townhouse rows along Stotts Road in the shared TownhouseRow dress, each on
## the minimum rectangle of its OSM outline (the ways below). Which long face
## is the street is not in any photograph: it is the face towards the nearest
## of the village's own streets that runs parallel to the row, and it is
## unproven. Heights: TownhouseRow's; the photograph shows no chimney. The
## untagged block at 1730 Stotts Road (way 1347778130) is left as it stands.

const NAME := "UniversityVillageSouthEast"
const AT := Vector2(773.2, -1971.4)
const REPLACES: Array[String] = [
	"way/183868345", "way/183868346", "way/183868347", "way/183868348", "way/183868351",
	"way/183868354", "way/183870911", "way/183870912", "way/183870913",
]
const HEIGHT := TownhouseRow.TOP

## Middle x and z, length, depth, yaw in degrees, street side (+1 or -1), and
## the street that side was read towards.
const ROWS: Array[Array] = [
	[768.0, -1878.7, 16.7, 7.9, 8.1, 1], ## Bruner Drive
	[746.3, -1884.3, 32.4, 11.0, 97.5, -1], ## Stotts Road
	[773.9, -1899.1, 17.1, 7.9, 96.9, -1], ## Stotts Road
	[753.3, -1916.6, 17.6, 7.9, 6.8, -1], ## Blankenburg Drive
	[795.0, -1946.3, 34.8, 10.8, 96.9, -1], ## Stotts Road
	[773.2, -1971.4, 26.0, 7.7, 7.4, -1], ## Blankenburg Drive
	[818.9, -2046.5, 35.1, 8.3, 92.2, -1], ## Stotts Road
	[789.7, -2067.0, 34.9, 11.9, 91.5, -1], ## Stotts Road
	[814.8, -2079.7, 26.4, 10.9, 2.2, 1], ## Blankenburg Drive
]


static func build(kit: LandmarkKit) -> void:
	for row: Array in ROWS:
		TownhouseRow.build(kit, row)
	kit.frame(AT, ROWS[5][4])
	kit.crumb(Vector3(0.0, HEIGHT, 0.0)) ## The Blankenburg Drive row's ridge.
