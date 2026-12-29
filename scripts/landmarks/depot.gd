extends RefCounted
## The old railway depot, now Main Street Station: a long low brick station
## under a red tile hip roof, two brick gables with half-round windows curling up
## out of its track side, a stout chimney, and a platform roof on green timber
## brackets the whole length of the tracks. Plan: the survey's outline at
## (2653, -185). Heights are the audit's estimate from one photograph.

const NAME := "Depot"
const AT := Vector2(2653.0, -185.0)
const REPLACES: Array[String] = ["way/260524827"]
const HEIGHT := 13.6

const BRICK := Color("#B9734A")
const TILE := Color("#C4532E")
const CREAM := Color("#EFE1C2")
const GREEN := Color("#3FA07C")
const MAROON := Color("#7C2F28")
const GLASS := Color("#4F6874")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The station house and the lower wings at each end.
	kit.facade(Vector3(2647.0, 0, -186.0), Vector3(50.0, 5.4, 17.0), BRICK, "punched", 1, CREAM)
	kit.hip(Vector3(2647.0, 5.4, -186.0), Vector3(50.0, 5.4, 17.0), TILE, 33.0, 0.0, 1.0)
	kit.facade(Vector3(2685.5, 0, -186.0), Vector3(27.0, 4.2, 15.0), BRICK, "punched", 1, CREAM)
	kit.hip(Vector3(2684.0, 4.2, -186.0), Vector3(30.0, 3.4, 15.0), TILE, 20.0, 0.0, 0.8)
	kit.facade(Vector3(2614.0, 0, -186.0), Vector3(16.0, 4.2, 14.0), BRICK, "punched", 1, CREAM)
	kit.hip(Vector3(2616.0, 4.2, -186.0), Vector3(20.0, 3.4, 14.0), TILE, 8.0, 0.0, 0.8)
	for ridge: Array in [[2647.0, 10.7, 33.4], [2684.0, 7.5, 20.0], [2616.0, 7.5, 8.0]]:
		kit.box(Vector3(ridge[0], ridge[1], -186.0), Vector3(ridge[2], 0.22, 0.4), CREAM, 0.0, false)
	## The track-side gables: brick curling over a half-round window.
	for gable: Array in [[2636.0, 6.4, 3.4], [2651.0, 9.4, 4.7]]:
		_gable(kit, Vector3(gable[0], 5.2, -178.6), 0.0, gable[1], gable[2])
	_gable(kit, Vector3(2647.0, 5.2, -193.4), 180.0, 9.4, 4.7)
	## The chimney.
	kit.box(Vector3(2661.0, 6.0, -186.4), Vector3(2.8, 7.2, 2.0), BRICK.darkened(0.1))
	kit.box(Vector3(2661.0, 13.0, -186.4), Vector3(3.3, 0.6, 2.5), CREAM)
	_platform(kit)
	kit.crumb(Vector3(2661.0, 13.6, -186.4))


## A round-topped brick gable with a cream rim and a fan window.
static func _gable(kit: LandmarkKit, foot: Vector3, facing: float, width: float, height: float) -> void:
	CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, -3.0), facing, Vector2(width, height), BRICK, 3.0)
	CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, -0.3), facing, Vector2(width + 0.7, height + 0.4), CREAM, 0.5)
	CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, 0.2), facing, Vector2(width - 0.5, height - 0.3), BRICK, 0.08)
	var pane := width * 0.52
	CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0.7, 0.24), facing, Vector2(pane + 0.7, pane * 0.5 + 0.55), CREAM, 0.12)
	CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0.9, 0.34), facing, Vector2(pane, pane * 0.5 + 0.1), GLASS, 0.1)
	for i: int in 5:
		var a := PI * (i + 1) / 6.0
		kit.beam(CampusParts.point(foot, facing, 0, 0.95, 0.48), CampusParts.point(foot, facing,
				cos(a) * pane * 0.5, 0.95 + sin(a) * pane * 0.5, 0.48), 0.12, CREAM)
	for side: float in [-1.0, 1.0]:
		kit.box(CampusParts.point(foot, facing, side * (width * 0.5 + 0.5), -0.2, -0.3), Vector3(1.1, 1.2, 0.9), CREAM, facing, false)


## The platform roof: a maroon edge on dark posts with splayed green brackets.
static func _platform(kit: LandmarkKit) -> void:
	kit.hull(Vector3(2653.0, 3.7, -175.6), [Vector3(-46.4, 0, -2.4), Vector3(46.4, 0, -2.4), Vector3(46.4, 0, 2.4), Vector3(-46.4, 0, 2.4)],
			[Vector3(-46.4, 0.9, -2.4), Vector3(46.4, 0.9, -2.4), Vector3(46.4, 0.35, 2.4), Vector3(-46.4, 0.35, 2.4)], MAROON, TILE)
	for i: int in 12:
		var x := 2609.0 + i * 8.0
		kit.box(Vector3(x, 0, -173.9), Vector3(0.3, 3.8, 0.3), MAROON)
		for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
			kit.beam(Vector3(x, 2.1, -173.9), Vector3(x + way.x * 1.7, 3.65, -173.9 + way.y * 1.7), 0.32, GREEN)
	kit.box(Vector3(2653.0, 0, -175.2), Vector3(93.0, 0.3, 5.6), Color("#C9BFAC"))
	for x: float in [2628.0, 2644.0, 2668.0]: ## Benches.
		kit.box(Vector3(x, 0.3, -177.0), Vector3(2.4, 0.5, 0.7), Color("#8A5E3C"), 0.0, false)
