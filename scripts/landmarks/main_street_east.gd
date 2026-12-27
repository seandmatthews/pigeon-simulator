extends RefCounted
## Main Street, Kellogg Avenue to Duff: the unbroken wall of narrow brick fronts, one
## to three floors high, that makes this street Ames. Plans: the OpenStreetMap ways
## below. Floors, brick tones and cornices follow the National Register nomination
## for the Main Street Historic District and photographs of the street.

const NAME := "MainStreetEast"
const AT := Vector2(3110.0, -272.0)
const REPLACES: Array[String] = [
	"way/237834135", "way/237834128", "way/237834126", "way/237834140",
	"way/237834123", "way/237834134", "way/237834147", "way/237834139",
	"way/237834125", "way/237834145", "way/237834124", "way/237834137",
	"way/237834132", "way/237834141", "way/237834149", "way/237834143",
	"way/237834144", "way/237834131", "way/237834142", "way/237834122",
	"way/237834136", "way/237834121", "way/237834151", "way/269752170",
	"way/269752167", "way/269752176", "way/269752178", "way/269752179",
	"way/269752173", "way/269752177", "way/269752180", "way/269752174",
	"way/269752154", "way/269752159", "way/269752166", "way/269752172",
	"way/269752171", "way/269752155", "way/269752175", "way/269752169",
	"way/269752156", "way/269752153", "way/269752158", "way/269752165",
	"way/269752168", "way/269752157", "way/269752162", "way/269752163",
	"way/269752161",
]
const HEIGHT := 14.5

## One shop front a row: which side of the street, middle, front line, width,
## depth, floors, brick, parapet and awning; "pub" or "brick pub"
## gives it a dark shop front.
const ROOMS: Array[Array] = [
	["north", 3026.5, -271.5, 7.9, 27.9, 2, MainStreetRoom.GREY, "plain", MainStreetRoom.NO_AWNING],
	["north", 3033.9, -271.6, 7.7, 28.0, 2, MainStreetRoom.ROSE, "step", MainStreetRoom.NO_AWNING],
	["north", 3041.2, -271.7, 7.8, 27.9, 2, MainStreetRoom.WINE, "dentil", MainStreetRoom.GREEN_AWNING],
	["north", 3053.1, -271.8, 16.5, 27.9, 3, MainStreetRoom.ORANGE, "step", MainStreetRoom.NO_AWNING],
	["north", 3064.3, -272.3, 7.2, 26.5, 1, MainStreetRoom.CREAM, "plain", MainStreetRoom.RED_AWNING],
	["north", 3070.6, -272.5, 6.6, 26.3, 2, MainStreetRoom.RED, "corbel", MainStreetRoom.NO_AWNING],
	["north", 3078.4, -272.7, 10.2, 29.3, 2, MainStreetRoom.YELLOW, "step", MainStreetRoom.GREEN_AWNING],
	["north", 3087.0, -272.8, 8.6, 27.7, 2, MainStreetRoom.ROSE, "plain", MainStreetRoom.NO_AWNING],
	["north", 3094.9, -272.8, 8.1, 27.9, 2, MainStreetRoom.WINE, "dentil", MainStreetRoom.RED_AWNING],
	["north", 3102.9, -273.0, 8.9, 29.9, 2, MainStreetRoom.BUFF, "step", MainStreetRoom.NO_AWNING],
	["north", 3109.5, -273.2, 5.3, 29.7, 2, MainStreetRoom.RED, "plain", MainStreetRoom.GREEN_AWNING],
	["north", 3121.2, -273.1, 18.7, 30.0, 2, MainStreetRoom.CREAM, "arch", MainStreetRoom.NO_AWNING],
	["north", 3134.3, -273.4, 8.2, 29.9, 2, MainStreetRoom.WHITE, "dentil", MainStreetRoom.NO_AWNING],
	["north", 3162.3, -274.0, 8.9, 28.2, 2, MainStreetRoom.WINE, "corbel", MainStreetRoom.NO_AWNING],
	["north", 3169.8, -274.3, 7.5, 26.5, 2, MainStreetRoom.RED, "step", MainStreetRoom.RED_AWNING],
	["north", 3179.5, -274.3, 12.9, 30.1, 2, MainStreetRoom.BUFF, "dentil", MainStreetRoom.NO_AWNING],
	["north", 3189.8, -274.5, 8.8, 26.9, 2, MainStreetRoom.RED, "step", MainStreetRoom.NO_AWNING],
	["north", 3198.5, -274.5, 8.8, 26.9, 2, MainStreetRoom.YELLOW, "step", MainStreetRoom.GREEN_AWNING],
	["north", 3206.2, -275.0, 7.8, 28.5, 1, MainStreetRoom.YELLOW, "step", MainStreetRoom.RED_AWNING],
	["north", 3216.1, -275.1, 12.7, 31.2, 1, MainStreetRoom.BUFF, "plain", MainStreetRoom.NO_AWNING],
	["north", 3224.3, -275.3, 4.0, 15.6, 1, MainStreetRoom.RED, "step", MainStreetRoom.NO_AWNING],
	["north", 3230.2, -275.4, 8.8, 31.1, 1, MainStreetRoom.CREAM, "plain", MainStreetRoom.GREEN_AWNING],
	["north", 3242.7, -275.7, 15.9, 16.9, 1, MainStreetRoom.WINE, "step", MainStreetRoom.NO_AWNING],
	["north", 3264.7, -288.5, 16.1, 17.9, 1, MainStreetRoom.BUFF, "plain", MainStreetRoom.NO_AWNING],
	["south", 3032.4, -247.0, 14.4, 30.8, 1, MainStreetRoom.BUFF, "dentil", MainStreetRoom.NO_AWNING],
	["south", 3042.9, -247.0, 7.5, 15.7, 2, MainStreetRoom.RED, "corbel", MainStreetRoom.NO_AWNING],
	["south", 3052.2, -247.5, 11.8, 26.9, 2, MainStreetRoom.WINE, "step", MainStreetRoom.GREEN_AWNING],
	["south", 3064.0, -247.5, 11.8, 26.9, 2, MainStreetRoom.YELLOW, "step", MainStreetRoom.NO_AWNING],
	["south", 3073.4, -247.7, 8.3, 20.1, 2, MainStreetRoom.ORANGE, "dentil", MainStreetRoom.RED_AWNING],
	["south", 3081.4, -247.9, 8.6, 27.7, 2, MainStreetRoom.ROSE, "step", MainStreetRoom.NO_AWNING],
	["south", 3090.1, -248.1, 10.1, 19.8, 1, MainStreetRoom.GREY, "step", MainStreetRoom.GREEN_AWNING],
	["south", 3097.2, -248.2, 5.0, 15.6, 1, MainStreetRoom.CREAM, "plain", MainStreetRoom.NO_AWNING],
	["south", 3102.3, -248.3, 7.1, 21.9, 2, MainStreetRoom.YELLOW, "step", MainStreetRoom.RED_AWNING],
	["south", 3109.4, -248.5, 8.0, 23.1, 2, MainStreetRoom.PLUM, "step", MainStreetRoom.NO_AWNING],
	["south", 3116.3, -248.6, 6.7, 22.6, 2, MainStreetRoom.ORANGE, "arch", MainStreetRoom.NO_AWNING, "pub"],
	["south", 3122.4, -248.7, 6.5, 22.1, 2, MainStreetRoom.RED, "dentil", MainStreetRoom.GREEN_AWNING],
	["south", 3127.9, -248.9, 5.5, 22.1, 2, MainStreetRoom.BUFF, "step", MainStreetRoom.NO_AWNING],
	["south", 3142.1, -249.4, 7.4, 20.2, 2, MainStreetRoom.CREAM, "step", MainStreetRoom.RED_AWNING],
	["south", 3149.4, -249.6, 7.9, 19.3, 2, MainStreetRoom.WINE, "corbel", MainStreetRoom.NO_AWNING],
	["south", 3157.0, -249.7, 8.1, 18.4, 2, MainStreetRoom.BUFF, "step", MainStreetRoom.PLUM_AWNING],
	["south", 3168.4, -250.1, 15.4, 18.6, 2, MainStreetRoom.RED, "corbel", MainStreetRoom.NO_AWNING, "brick pub"],
	["south", 3179.7, -250.3, 7.9, 16.5, 2, MainStreetRoom.ORANGE, "step", MainStreetRoom.GREEN_AWNING],
	["south", 3186.4, -250.3, 6.1, 15.5, 2, MainStreetRoom.RED, "dentil", MainStreetRoom.NO_AWNING],
	["south", 3193.3, -250.6, 8.3, 14.9, 1, MainStreetRoom.CREAM, "step", MainStreetRoom.RED_AWNING],
	["south", 3200.3, -250.7, 6.7, 13.9, 1, MainStreetRoom.RED, "step", MainStreetRoom.NO_AWNING],
	["south", 3205.8, -250.8, 5.2, 13.2, 1, MainStreetRoom.YELLOW, "step", MainStreetRoom.GREEN_AWNING],
	["south", 3210.6, -250.9, 5.2, 12.6, 1, MainStreetRoom.ORANGE, "step", MainStreetRoom.NO_AWNING],
	["south", 3215.4, -251.1, 5.3, 12.1, 1, MainStreetRoom.GREY, "step", MainStreetRoom.RED_AWNING],
	["south", 3220.2, -251.2, 5.1, 11.5, 1, MainStreetRoom.ROSE, "step", MainStreetRoom.NO_AWNING],
	["south", 3227.1, -251.4, 9.3, 11.0, 1, MainStreetRoom.WINE, "step", MainStreetRoom.GREEN_AWNING],
	["south", 3234.1, -251.5, 5.3, 9.9, 1, MainStreetRoom.BUFF, "step", MainStreetRoom.NO_AWNING],
]


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for room: Array in ROOMS:
		MainStreetRoom.build(kit, room)
	_whiskey_river_blade(kit)
	kit.crumb(Vector3(3053.1, 13.2, -285.8))


## Whiskey River's sign: a tall black blade with a rounded top, standing off the
## upper floor, its name in red capitals one above the other on both sides (as in
## photographs of the bar). It closes over the plain bar blade the street's dress
## hangs at this spot (`_build_main_street_fabric` in ames_world.gd).
static func _whiskey_river_blade(kit: LandmarkKit) -> void:
	const NAME_DOWN := "WHISKEY RIVER"
	const AT_BLADE := Vector3(3168.41, 3.6, -250.82)
	const BOARD := Color("#1D1B1F")
	const TUBE := Color("#FF6A4D")
	const PITCH := 0.4
	const LETTER := 0.35
	const WIDER := 2.4 ## The real letters are broad.
	var tall := NAME_DOWN.length() * PITCH + 0.2
	kit.box(AT_BLADE, Vector3(0.5, tall, 1.25), BOARD)
	kit.hip(AT_BLADE + Vector3.UP * tall, Vector3(0.5, 0.25, 1.25), BOARD, 0.5, 0.0, 0.0, 0.95)
	kit.hip(AT_BLADE + Vector3.UP * (tall + 0.25), Vector3(0.5, 0.16, 0.95), BOARD, 0.5, 0.0, 0.0, 0.4)
	for i: int in NAME_DOWN.length():
		var y := AT_BLADE.y + tall - 0.1 - (i + 0.5) * PITCH
		for side: float in [-1.0, 1.0]:
			BlockLetters.write(kit, NAME_DOWN[i], Vector3(AT_BLADE.x + side * 0.25, y, AT_BLADE.z),
					Vector3(0, 0, -side) * WIDER, Vector3.UP, LETTER, TUBE, 0.02)
