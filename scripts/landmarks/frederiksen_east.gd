extends RefCounted
## Frederiksen Court, the eastern blocks: three-floor student apartments with a
## red-brown brick ground floor, white siding above, grey shingle roofs and a
## white gable on every bay. Plans: the OpenStreetMap ways below.

const NAME := "FrederiksenEast"
const AT := Vector2(830.4, -1188.4)
const REPLACES: Array[String] = [
	"way/183193746", "way/183193751", "way/183193754", "way/183194927",
	"way/183195478", "way/183195491", "way/183195498", "way/183195575",
	"way/183195582", "way/183195593", "way/183195763", "way/183195765",
	"way/183195768", "way/231380170", "way/231380173", "way/231380176",
	"way/231380180",
]
const HEIGHT := ApartmentBlock.TOP

## Middle x and z, width, depth, turn.
const BLOCKS: Array[Array] = [
	[898.6, -1305.0, 48.6, 19.5, 0.0],
	[942.7, -1224.4, 48.5, 19.5, 0.0],
	[951.5, -1272.8, 19.2, 48.4, 31.9],
	[729.6, -1286.7, 57.0, 22.5, 0.0],
	[729.1, -1339.9, 57.0, 22.8, 0.0],
	[899.0, -1104.1, 57.0, 22.5, 0.0],
	[774.8, -1112.1, 57.0, 22.5, 0.0],
	[906.7, -1159.9, 57.0, 22.8, 0.0],
	[857.4, -1146.0, 22.9, 56.9, 0.0],
	[955.4, -1134.2, 22.9, 56.8, 0.0],
	[747.2, -1165.0, 22.9, 56.9, 0.0],
	[786.1, -1314.9, 22.9, 56.8, 0.0],
	[799.7, -1165.0, 22.9, 56.8, 0.0],
	[743.3, -1395.7, 71.4, 22.8, 0.0],
	[777.9, -1070.1, 71.5, 22.8, 0.0],
	[751.6, -1000.5, 71.4, 22.8, 0.0],
	[866.5, -1007.0, 71.4, 22.8, 0.0],
]


static func build(kit: LandmarkKit) -> void:
	for block: Array in BLOCKS:
		ApartmentBlock.build(kit, block)
	kit.frame(Vector2.ZERO)
	kit.crumb(Vector3(898.6, ApartmentBlock.TOP, -1305.0))
