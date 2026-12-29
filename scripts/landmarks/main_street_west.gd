extends RefCounted
## Main Street, Clark Avenue to Kellogg: the unbroken wall of narrow brick fronts, one
## to three floors high, that makes this street Ames. Plans: the OpenStreetMap ways
## below. Floors, brick tones and cornices follow the National Register nomination
## for the Main Street Historic District and photographs of the street.

const NAME := "MainStreetWest"
const AT := Vector2(2900.0, -270.0)
const REPLACES: Array[String] = [
	"way/853984668", "way/853984669", "way/241720026", "way/241720029",
	"way/241720046", "way/241720047", "way/241720030", "way/241720034",
	"way/241720043", "way/241720036", "way/241720032", "way/241720041",
	"way/241720048", "way/241720039", "way/241720040", "way/241720038",
	"way/254335399", "way/254335400", "way/254335401", "way/254335402",
	"way/254335403", "way/254335404", "way/254335405", "way/254335406",
	"way/254335407", "way/254335408",
]
const HEIGHT := 14.0

## One shop front a row: which side of the street, middle, front line, width,
## depth, floors, brick, parapet and awning.
const ROOMS: Array[Array] = [
	["north", 2731.9, -268.1, 12.0, 24.8, 2, MainStreetRoom.BUFF, "plain", MainStreetRoom.NO_AWNING],
	["north", 2718.2, -271.1, 15.6, 18.0, 2, MainStreetRoom.WINE, "plain", MainStreetRoom.GREEN_AWNING],
	["north", 2776.2, -265.4, 21.2, 23.5, 1, MainStreetRoom.CREAM, "plain", MainStreetRoom.NO_AWNING],
	["north", 2806.1, -266.0, 16.0, 16.7, 2, MainStreetRoom.RED, "step", MainStreetRoom.RED_AWNING],
	["north", 2824.5, -266.4, 21.9, 39.0, 2, MainStreetRoom.BUFF, "plain", MainStreetRoom.NO_AWNING],
	["north", 2849.4, -266.8, 28.8, 36.5, 1, MainStreetRoom.CREAM, "plain", MainStreetRoom.NO_AWNING],
	["north", 2895.9, -268.5, 13.9, 30.8, 1, MainStreetRoom.CREAM, "plain", MainStreetRoom.GREEN_AWNING],
	["north", 2910.1, -268.6, 15.0, 30.8, 2, MainStreetRoom.WINE, "corbel", MainStreetRoom.GREEN_AWNING],
	["north", 2925.6, -268.7, 16.6, 30.8, 2, MainStreetRoom.ORANGE, "tile", MainStreetRoom.NO_AWNING],
	["north", 2938.0, -268.9, 8.5, 15.8, 2, MainStreetRoom.YELLOW, "step", MainStreetRoom.RED_AWNING],
	["north", 2946.1, -268.9, 7.9, 15.8, 2, MainStreetRoom.ORANGE, "dentil", MainStreetRoom.NO_AWNING],
	["north", 2952.9, -269.0, 6.5, 31.2, 2, MainStreetRoom.RED, "step", MainStreetRoom.GREEN_AWNING],
	["south", 2802.4, -241.9, 38.1, 31.0, 2, MainStreetRoom.RED, "plain", MainStreetRoom.NO_AWNING],
	["south", 2827.0, -242.1, 12.4, 30.9, 2, MainStreetRoom.ORANGE, "step", MainStreetRoom.GREEN_AWNING],
	["south", 2841.7, -242.5, 18.4, 31.1, 2, MainStreetRoom.ROSE, "plain", MainStreetRoom.NO_AWNING],
	["south", 2857.6, -242.8, 14.7, 31.0, 2, MainStreetRoom.WINE, "step", MainStreetRoom.RED_AWNING],
	["south", 2896.7, -243.9, 16.3, 31.5, 1, MainStreetRoom.CREAM, "step", MainStreetRoom.NO_AWNING],
	["south", 2913.0, -244.2, 17.6, 34.7, 3, MainStreetRoom.WINE, "dentil", MainStreetRoom.NO_AWNING],
	["south", 2932.4, -244.5, 22.3, 41.2, 1, MainStreetRoom.PLUM, "step", MainStreetRoom.GREEN_AWNING],
	["south", 2946.4, -244.6, 8.4, 27.9, 2, MainStreetRoom.ORANGE, "step", MainStreetRoom.NO_AWNING],
	["south", 2954.1, -244.8, 8.5, 23.2, 2, MainStreetRoom.YELLOW, "corbel", MainStreetRoom.RED_AWNING],
	["south", 2962.2, -245.0, 8.7, 23.3, 2, MainStreetRoom.RED, "dentil", MainStreetRoom.NO_AWNING],
	["south", 2970.2, -245.1, 8.6, 35.8, 2, MainStreetRoom.BUFF, "step", MainStreetRoom.GREEN_AWNING],
	["south", 2977.9, -245.3, 8.3, 34.1, 2, MainStreetRoom.RED, "step", MainStreetRoom.NO_AWNING],
	["south", 2986.2, -245.3, 8.3, 34.1, 2, MainStreetRoom.ORANGE, "step", MainStreetRoom.RED_AWNING],
	["south", 2993.5, -245.4, 8.3, 33.4, 2, MainStreetRoom.GREY, "plain", MainStreetRoom.NO_AWNING],
	["south", 3000.6, -245.6, 7.1, 32.4, 2, MainStreetRoom.WINE, "dentil", MainStreetRoom.GREEN_AWNING],
]


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for room: Array in ROOMS:
		MainStreetRoom.build(kit, room)
	kit.crumb(Vector3(2913.0, 13.2, -226.8))
