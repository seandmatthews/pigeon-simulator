extends RefCounted
## The rows of agronomy glasshouses. Plan: OSM way 183189176; heights estimated.

const NAME := "AgronomyGreenhouses"
const AT := Vector2(836.0, -786.0)
const REPLACES: Array[String] = ["way/183189176"]
const HEIGHT := 6.3

const GLASS := Color("#BFE3E4")
const PALE := Color("#DDF3F1")
const FRAME := Color("#F4F6F2")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for row: Array in [[836.5, -767.5, 80.8, 13.1], [829.8, -785.0, 46.9, 13.6], [816.9, -805.9, 41.7, 13.6], [850.1, -805.2, 24.7, 12.2]]:
		var foot := Vector3(row[0], 0, row[1])
		var half: float = row[3] * 0.5
		kit.box(foot, Vector3(row[2], 3.0, row[3]), GLASS)
		kit.box(foot, Vector3(row[2] + 0.2, 0.7, row[3] + 0.2), Color("#B4664C"))
		kit.gable(foot + Vector3.UP * 3.0, Vector3(row[2], 3.2, row[3]), PALE, GLASS, 0.0, 0.0)
		var bays := int(row[2] / 4.5)
		for i: int in bays + 1:
			var x: float = -row[2] * 0.5 + row[2] * i / bays
			for side: float in [-1.0, 1.0]:
				kit.beam(foot + Vector3(x, 0, side * half), foot + Vector3(x, 3.05, side * half), 0.14, FRAME)
				kit.beam(foot + Vector3(x, 3.05, side * half), foot + Vector3(x, 6.24, 0), 0.14, FRAME)
	kit.box(Vector3(826.6, 0, -786.0), Vector3(3.2, 3.0, 26.0), GLASS)
	kit.crumb(Vector3(826.6, 3.0, -795.4))
