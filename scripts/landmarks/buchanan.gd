extends RefCounted
## Buchanan Hall: eight floors of tan-brown brick striped from top to bottom with
## white window bays, a blank brick lift tower standing over one end and a low
## glazed white lobby. Plan: OSM way 183324232. Height by floor count at 3.1 m;
## looks from two photographs.

const NAME := "Buchanan"
const AT := Vector2(535.0, 62.6)
const REPLACES: Array[String] = ["way/183324232"]
const HEIGHT := 32.0

const BRICK := Color("#B98A66")
const WHITE := Color("#F3EFE6")
const GLASS := Color("#5E7988")
const LINE := Color("#7E5C46")


## A slab with its white bays on both long faces.
static func _slab(kit: LandmarkKit, x: float, z: float, length: float, depth: float, along_x: bool) -> void:
	var facing := 0.0 if along_x else 90.0
	var height := 27.0
	kit.box(Vector3(x, 0, z), Vector3(length, height, depth), BRICK, facing)
	var bays := int(length / 6.2)
	for side: float in [0.0, 180.0]:
		for level: int in 8:
			kit.box(CampusParts.point(Vector3(x, 0, z), facing + side, 0, 3.1 + level * 3.0, depth * 0.5), Vector3(length, 0.22, 0.12), LINE, facing + side, false)
		for i: int in bays:
			var foot := CampusParts.point(Vector3(x, 0, z), facing + side, (i - (bays - 1) * 0.5) * 6.2, 2.8, depth * 0.5)
			kit.box(foot, Vector3(3.0, height - 2.3, 0.7), WHITE, facing + side, false)
			for level: int in 8:
				for half: float in [-0.65, 0.65]:
					kit.panel(CampusParts.point(foot, facing + side, half - 0.45, 0.9 + level * 3.0, 0.36),
							CampusParts.point(Vector3.ZERO, facing + side, 0.9, 0, 0), Vector3.UP * 1.5,
							CampusParts.point(Vector3.ZERO, facing + side, 0, 0, 0.05), GLASS)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_slab(kit, 508.2, 58.4, 49.8, 13.4, false)
	_slab(kit, 541.7, 82.0, 53.6, 12.0, true)
	kit.box(Vector3(513.0, 0, 84.0), Vector3(12.0, 32.0, 13.0), BRICK)
	kit.facade(Vector3(534.0, 0, 61.0), Vector3(20.0, 4.4, 18.0), GLASS, "curtain", 1, WHITE, Color("#E4E1D8"))
	kit.box(Vector3(534.0, 4.4, 61.0), Vector3(22.0, 0.9, 20.0), WHITE)
	kit.crumb(Vector3(534.0, 5.3, 61.0))
