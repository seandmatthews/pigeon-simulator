extends RefCounted
## Frederiksen Court, the western blocks: three-floor student apartments with a
## red-brown brick ground floor, white siding above, grey shingle roofs and a
## white gable on every bay. Plans: the OpenStreetMap ways below.

const NAME := "FrederiksenWest"
const AT := Vector2(578.3, -1216.0)
const REPLACES: Array[String] = [
	"way/183193990", "way/183193991", "way/183194108", "way/183194115",
	"way/183194160", "way/183194161", "way/183194938", "way/183195507",
	"way/183195764", "way/183195767", "way/231380160", "way/231380167",
]
const HEIGHT := ApartmentBlock.TOP

## Middle x and z, width, depth, turn.
const BLOCKS: Array[Array] = [
	[565.1, -1161.0, 19.5, 48.3, 0.0],
	[510.7, -1320.4, 48.6, 19.5, 0.0],
	[512.4, -1202.4, 48.6, 19.5, 0.0],
	[487.8, -1276.8, 19.5, 48.3, 0.0],
	[533.4, -1276.8, 19.5, 48.3, 0.0],
	[489.6, -1155.5, 19.5, 48.3, 0.0],
	[654.4, -1164.5, 57.0, 22.8, 0.0],
	[633.2, -1109.5, 22.9, 56.9, 0.0],
	[673.0, -1312.6, 23.3, 56.9, 0.0],
	[677.7, -1110.2, 22.9, 56.8, 0.0],
	[545.3, -1106.7, 71.5, 22.8, 0.0],
	[657.2, -1395.8, 71.5, 22.8, 0.0],
]


static func build(kit: LandmarkKit) -> void:
	for block: Array in BLOCKS:
		ApartmentBlock.build(kit, block)
	kit.frame(Vector2.ZERO)
	kit.crumb(Vector3(565.1, ApartmentBlock.TOP, -1161.0))
