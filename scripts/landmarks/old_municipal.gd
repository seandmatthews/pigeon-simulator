extends RefCounted
## Two brick neighbours a block north of Main Street. The Municipal Building
## (1916) on Kellogg: near-black red brick, a cream cornice, its name cut in a
## raised parapet, a tall stone doorway up a stair. The Masonic Temple (1916) on
## Douglas at 5th: tan brick, three floors of paired windows under stone lintels
## and round-arched doors. Plans: OSM ways 237834146 and 237834152; looks and
## heights from one photograph of each.

const NAME := "OldMunicipal"
const AT := Vector2(3080.0, -323.0)
const REPLACES: Array[String] = ["way/237834146", "way/237834152"]
const HEIGHT := 13.6

const DARK := Color("#7E4A3C")
const CREAM := Color("#EADCC2")
const TAN := Color("#C58E58")
const GLASS := Color("#5C7482")
const BLACK := Color("#30343A")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_municipal(kit)
	_masonic(kit)
	kit.crumb(Vector3(3121.8, 13.6, -327.3))


static func _municipal(kit: LandmarkKit) -> void:
	kit.facade(Vector3(3036.6, 0, -321.4), Vector3(26.4, 10.6, 22.2), DARK, "punched", 3, CREAM)
	kit.box(Vector3(3045.6, 0, -309.0), Vector3(8.3, 7.0, 3.9), DARK)
	kit.box(Vector3(3036.6, 0, -321.4), Vector3(27.0, 2.2, 22.8), CREAM)
	kit.box(Vector3(3036.6, 9.2, -321.4), Vector3(28.0, 0.7, 23.8), CREAM)
	kit.box(Vector3(3036.6, 10.6, -321.4), Vector3(26.8, 0.4, 22.6), CREAM)
	var foot := Vector3(3023.4, 0, -321.4) ## The Kellogg Avenue face, looking west.
	kit.box(CampusParts.point(foot, 270.0, 0, 10.0, -0.3), Vector3(11.0, 1.9, 1.0), DARK, 270.0)
	kit.box(CampusParts.point(foot, 270.0, 0, 11.9, -0.3), Vector3(11.6, 0.35, 1.3), CREAM, 270.0)
	kit.box(CampusParts.point(foot, 270.0, 0, 10.5, 0.22), Vector3(9.4, 1.1, 0.12), CREAM, 270.0, false)
	BlockLetters.write(kit, "MUNICIPAL BUILDING", CampusParts.point(foot, 270.0, 0, 11.05, 0.3),
			Vector3(0, 0, 1), Vector3.UP, 0.55, Color("#7A6B55"), 0.06)
	kit.box(CampusParts.point(foot, 270.0, 0, 1.4, 0.3), Vector3(3.8, 5.6, 0.9), CREAM, 270.0)
	kit.box(CampusParts.point(foot, 270.0, 0, 7.0, 0.4), Vector3(4.6, 0.5, 1.3), CREAM, 270.0)
	kit.box(CampusParts.point(foot, 270.0, 0, 1.4, 0.8), Vector3(2.1, 2.9, 0.1), BLACK, 270.0, false)
	kit.box(CampusParts.point(foot, 270.0, 0, 4.6, 0.8), Vector3(2.1, 1.2, 0.1), GLASS, 270.0, false)
	for i: int in 5:
		kit.box(CampusParts.point(foot, 270.0, 0, 0, 1.1 + i * 0.4), Vector3(4.4, 1.4 - i * 0.27, 0.4), CREAM, 270.0)
	for side: float in [-1.0, 1.0]: ## The globe lamps.
		kit.box(CampusParts.point(foot, 270.0, side * 3.0, 0, 2.4), Vector3(0.14, 2.6, 0.14), BLACK, 270.0)
		kit.dome(CampusParts.point(foot, 270.0, side * 3.0, 2.6, 2.4), 0.32, 0.6, Color("#FFF8E4"), 8, 3, false)


static func _masonic(kit: LandmarkKit) -> void:
	var middle := Vector3(3121.85, 0, -327.3)
	kit.facade(middle, Vector3(29.0, 13.0, 23.5), TAN, "none", 3, CREAM)
	kit.box(middle + Vector3.UP * 13.0, Vector3(29.4, 0.6, 23.9), Color("#5E4A3A"))
	kit.box(middle + Vector3.UP * 4.5, Vector3(29.4, 0.45, 23.9), CREAM)
	## Paired windows between stone lintels and sills, seven bays on 5th, five on Douglas.
	for face: Array in [[180.0, 7, 29.0, 11.75], [90.0, 5, 23.5, 14.5]]:
		var facing: float = face[0]
		var bays: int = face[1]
		var pitch: float = (face[2] - 1.6) / bays
		var foot := CampusParts.point(middle, facing, 0, 0, face[3])
		for level: int in 2:
			var y := 5.7 + level * 3.7
			for i: int in bays:
				var x := (i - (bays - 1) * 0.5) * pitch
				for half: float in [-0.62, 0.62]:
					kit.box(CampusParts.point(foot, facing, x + half, y, 0.05), Vector3(1.1, 2.1, 0.14), CREAM, facing, false)
					kit.box(CampusParts.point(foot, facing, x + half, y + 0.12, 0.12), Vector3(0.86, 1.86, 0.1), GLASS, facing, false)
				kit.box(CampusParts.point(foot, facing, x, y + 2.15, 0.12), Vector3(3.0, 0.4, 0.4), Color("#6A5442"), facing, false)
		kit.box(CampusParts.point(foot, facing, 0, 0.5, 0.02), Vector3(face[2] - 5.0, 3.3, 0.16), BLACK, facing, false)
	for i: int in 3: ## The round-headed doors at the corner of 5th.
		var x := 6.0 + i * 2.7
		var foot := CampusParts.point(middle, 180.0, -x, 0, 11.8)
		CampusParts.arch(kit, foot, 180.0, Vector2(2.5, 4.2), CREAM, 0.25)
		CampusParts.arch(kit, CampusParts.point(foot, 180.0, 0, 0.1, 0.2), 180.0, Vector2(1.8, 3.7), BLACK, 0.12)
