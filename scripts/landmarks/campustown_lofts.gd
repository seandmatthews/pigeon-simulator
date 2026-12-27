extends RefCounted
## The student blocks on Lincoln Way's south side. 23 Twenty Lincoln (2015):
## brown brick bays of different heights with pale panels on the top two floors
## over a white canopy. The Edge (2016): red brick, sand panels, two white top
## floors, stepping along Chamberlain. And Memorial Lutheran's thin spire.
## Plans: OSM ways 377558125 and 486943472; looks from the builders' photographs.
## The spire is placed from the survey's note of it, with no photograph seen.

const NAME := "CampustownLofts"
const AT := Vector2(230.0, 60.0)
const REPLACES: Array[String] = ["way/377558125", "way/486943472"]
const HEIGHT := 31.0

const BRICK := Color("#8F5A48")
const RED_BRICK := Color("#A9563F")
const TAN := Color("#C9BBA2")
const PALE := Color("#ECEDEA")
const SAND := Color("#EBCB9C")
const DARK := Color("#4A3A36")
const GLASS := Color("#6E8A96")


## A stepped bay: brick below, a paler top two floors, a thin dark coping.
static func _bay(kit: LandmarkKit, x: float, z: float, w: float, d: float, h: float, low: Color,
		top: Color, split: float) -> void:
	kit.facade(Vector3(x, 0, z), Vector3(w, h * split, d), low, "punched", roundi(h * split / 3.4), TAN)
	kit.facade(Vector3(x, h * split, z), Vector3(w, h * (1.0 - split), d), top, "punched",
			maxi(1, roundi(h * (1.0 - split) / 3.4)), PALE)
	kit.box(Vector3(x, h, z), Vector3(w + 0.4, 0.5, d + 0.4), top.darkened(0.15), 0.0, true)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## 23 Twenty: three bays to Lincoln Way, two wings behind.
	_bay(kit, 197.0, 25.0, 21.0, 19.0, 26.0, BRICK, TAN, 0.72)
	_bay(kit, 215.5, 26.4, 15.0, 18.0, 23.4, BRICK.darkened(0.12), PALE, 0.70)
	_bay(kit, 233.6, 25.2, 21.4, 18.6, 22.4, BRICK, PALE, 0.70)
	_bay(kit, 194.4, 50.0, 16.4, 32.0, 23.4, BRICK, PALE, 0.70)
	_bay(kit, 200.4, 72.6, 20.0, 15.6, 22.4, BRICK.darkened(0.12), PALE, 0.70)
	_bay(kit, 235.4, 44.4, 19.2, 20.0, 22.4, BRICK, TAN, 0.70)
	kit.box(Vector3(215.6, 0.4, 15.9), Vector3(56.0, 3.6, 0.5), GLASS, 0.0, false)
	for x: int in 9:
		kit.box(Vector3(188.0 + x * 6.9, 0, 15.7), Vector3(1.1, 4.2, 0.9), BRICK, 0.0, false)
	kit.box(Vector3(215.6, 4.2, 14.9), Vector3(59.0, 0.7, 3.0), PALE)
	## The name stands on the canopy's edge, on a dark board that keeps it off the brick.
	var name_width := BlockLetters.width("23 TWENTY", 1.5)
	kit.box(Vector3(216.0, 4.9, 13.9), Vector3(name_width + 1.6, 2.3, 0.3), DARK, 0.0, false)
	BlockLetters.write(kit, "23 TWENTY", Vector3(216.0, 6.05, 13.75), Vector3.LEFT,
			Vector3.UP, 1.5, PALE, 0.09)
	## The Edge, stepped back along its diagonal.
	_bay(kit, 251.0, 61.5, 17.0, 13.6, 24.0, RED_BRICK, PALE, 0.70)
	_bay(kit, 249.6, 77.0, 21.6, 18.0, 24.0, RED_BRICK, PALE, 0.70)
	_bay(kit, 229.6, 84.6, 21.0, 14.0, 22.6, RED_BRICK, PALE, 0.70)
	_bay(kit, 233.6, 108.0, 50.6, 41.0, 24.0, RED_BRICK, PALE, 0.70)
	_bay(kit, 271.4, 118.8, 25.0, 19.0, 22.6, RED_BRICK, PALE, 0.70)
	for x: int in 5: ## Sand panels between the windows, over the white canopy.
		kit.box(Vector3(214.0 + x * 10.0, 5.6, 128.6), Vector3(4.2, 10.8, 0.3), SAND, 0.0, false)
		kit.box(Vector3(208.2, 5.6, 92.0 + x * 7.6), Vector3(0.3, 10.8, 3.4), SAND, 0.0, false)
	kit.box(Vector3(233.6, 0.5, 128.7), Vector3(48.0, 3.4, 0.4), GLASS, 0.0, false)
	kit.box(Vector3(233.6, 4.3, 129.4), Vector3(52.0, 0.8, 2.4), PALE)
	kit.box(Vector3(283.6, 0.0, 128.4), Vector3(1.6, 6.0, 1.6), PALE)
	kit.box(Vector3(207.4, 13.0, 128.9), Vector3(0.6, 7.0, 1.8), Color("#23272E"), 0.0, false)
	## The spire: a white shaft and a long copper needle on the church's street side.
	kit.box(Vector3(343.2, 0, 27.6), Vector3(3.4, 15.0, 3.4), PALE)
	kit.hip(Vector3(343.2, 15.0, 27.6), Vector3(3.4, 14.6, 3.4), Color("#7FAE9C"), 0.0, 0.0, 0.3, 0.0)
	kit.box(Vector3(343.2, 29.4, 27.6), Vector3(0.16, 1.6, 0.16), Color("#E8B23C"), 0.0, false)
	kit.box(Vector3(343.2, 30.2, 27.6), Vector3(0.9, 0.16, 0.16), Color("#E8B23C"), 0.0, false)
	kit.crumb(Vector3(197.0, 26.5, 25.0))
