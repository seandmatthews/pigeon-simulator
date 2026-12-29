class_name PrecastSlab
extends RefCounted
## The university's tall residence slabs: warm tan precast pressed into a deep
## grid, one dark window to each cell, blank ends and a penthouse on the roof.

const TAN := Color("#D9BF98")
const RIB := Color("#E9D5B2")
const PENT := Color("#BFA98A")
const GRAVEL := Color("#A9A79F")


## A slab whose long side runs along x when `along_x`, else along z.
static func build(kit: LandmarkKit, middle: Vector3, length: float, depth: float, floors: int,
		height: float, along_x: bool) -> void:
	var size := Vector3(length, height, depth) if along_x else Vector3(depth, height, length)
	kit.facade(middle, size, TAN, "punched", floors, TAN.darkened(0.22), GRAVEL)
	for end: float in [-1.0, 1.0]: ## The blank end walls stand a little proud.
		kit.box(CampusParts.point(middle, 0.0 if along_x else 90.0, end * (length * 0.5 + 0.1), 0, 0),
				Vector3(0.6, height, depth + 0.5), TAN, 0.0 if along_x else 90.0, false)
	var facing := 0.0 if along_x else 90.0
	var bays := maxi(1, floori((length - 0.6) / 3.6)) ## The facade's own window pitch.
	for side: float in [-1.0, 1.0]:
		for i: int in bays + 1:
			kit.box(CampusParts.point(middle, facing, (float(i) / bays - 0.5) * length, 0, side * (depth * 0.5 + 0.12)),
					Vector3(0.7, height, 0.5), RIB, facing, false)
		for level: int in floors + 1:
			kit.box(CampusParts.point(middle, facing, 0, clampf(level * height / floors - 0.35, 0.0, height), side * (depth * 0.5 + 0.1)),
					Vector3(length, 0.7, 0.4), RIB, facing, false)
	kit.box(middle + Vector3.UP * height, size * Vector3(1, 0, 1) + Vector3(0.6, 0.6, 0.6), RIB)
	kit.box(CampusParts.point(middle, facing, -length * 0.12, height + 0.6, 0), Vector3(length * 0.3, 3.4, depth * 0.55), PENT, facing)


## A stack of open balconies up one end, a dark gap behind each rail.
static func balconies(kit: LandmarkKit, foot: Vector3, facing: float, width: float, floors: int, height: float) -> void:
	kit.box(foot, Vector3(width, height, 0.3), Color("#4B443E"), facing, false)
	for level: int in floors:
		kit.box(CampusParts.point(foot, facing, 0, level * height / floors, 1.0), Vector3(width, 1.25, 2.1), PENT, facing)
	for side: float in [-1.0, 1.0]:
		kit.box(CampusParts.point(foot, facing, side * width * 0.5, 0, 1.0), Vector3(0.6, height, 2.4), TAN, facing)
