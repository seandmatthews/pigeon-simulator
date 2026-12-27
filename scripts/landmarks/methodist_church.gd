extends RefCounted
## First United Methodist, the silver-domed church on Kellogg at 6th: orange
## brick under brown shingles, a big traceried window in the front gable over an
## arched porch, a round chapel on the corner, and behind them an eight-sided
## stone lantern with a silver dome. Plan: OSM way 853984836. Heights are the
## audit's estimate from one photograph of the west front.

const NAME := "MethodistChurch"
const AT := Vector2(3050.1, -419.9)
const REPLACES: Array[String] = ["way/853984836"]
const HEIGHT := 29.2

const BRICK := Color("#C9643A")
const STONE := Color("#EADFCB")
const ROOF := Color("#6E4334")
const SILVER := Color("#CBD2D6")
const GLASS := Color("#5C7186")


static func _windows(kit: LandmarkKit, foot: Vector3, facing: float, count: int, pitch: float) -> void:
	for i: int in count:
		var at := CampusParts.point(foot, facing, (i - (count - 1) * 0.5) * pitch, 3.4, 0.0)
		CampusParts.arch(kit, at, facing, Vector2(1.7, 4.6), STONE, 0.12)
		CampusParts.arch(kit, CampusParts.point(at, facing, 0, 0.15, 0.1), facing, Vector2(1.25, 4.2), GLASS, 0.1)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The sanctuary and its hipped roof.
	kit.box(Vector3(3048.0, 0, -424.0), Vector3(40.0, 10.0, 30.0), BRICK)
	kit.box(Vector3(3048.0, 0, -424.0), Vector3(40.4, 2.0, 30.4), STONE.darkened(0.15))
	kit.box(Vector3(3048.0, 9.6, -424.0), Vector3(40.8, 0.5, 30.8), STONE)
	kit.hip(Vector3(3048.0, 10.1, -424.0), Vector3(40.0, 7.4, 30.0), ROOF, 12.0, 0.0, 0.8)
	## The front gable on Kellogg.
	var foot := Vector3(3026.0, 0, -420.0)
	kit.box(Vector3(3031.0, 0, -420.0), Vector3(10.0, 10.4, 14.0), BRICK)
	kit.gable(Vector3(3033.0, 10.4, -420.0), Vector3(14.0, 6.6, 14.0), ROOF, BRICK, 0.0, 0.0)
	for side: float in [-1.0, 1.0]: ## The stone rake of the gable.
		kit.beam(CampusParts.point(foot, 270.0, side * 7.2, 10.3, 0.1), CampusParts.point(foot, 270.0, 0, 17.1, 0.1), 0.45, STONE)
	CampusParts.arch(kit, CampusParts.point(foot, 270.0, 0, 7.2, 0.0), 270.0, Vector2(6.2, 5.4), STONE, 0.2)
	CampusParts.arch(kit, CampusParts.point(foot, 270.0, 0, 7.6, 0.15), 270.0, Vector2(5.3, 4.6), GLASS, 0.12)
	for x: float in [-1.55, -0.52, 0.52, 1.55]: ## Tracery.
		kit.box(CampusParts.point(foot, 270.0, x, 7.6, 0.3), Vector3(0.18, 2.9, 0.1), STONE, 270.0, false)
	kit.box(CampusParts.point(foot, 270.0, 0, 9.4, 0.3), Vector3(5.2, 0.18, 0.1), STONE, 270.0, false)
	## The arched porch and its steps.
	kit.box(CampusParts.point(foot, 270.0, 0, 0, 1.4), Vector3(8.0, 5.4, 2.8), BRICK, 270.0)
	kit.gable(CampusParts.point(foot, 270.0, 0, 5.4, 1.4), Vector3(2.8, 1.5, 8.0), STONE, BRICK, 0.0, 0.2)
	CampusParts.arch(kit, CampusParts.point(foot, 270.0, 0, 1.4, 2.8), 270.0, Vector2(5.6, 4.0), STONE, 0.15)
	CampusParts.arch(kit, CampusParts.point(foot, 270.0, 0, 1.4, 2.95), 270.0, Vector2(4.8, 3.5), Color("#2F3A44"), 0.08)
	for x: float in [-1.2, 0.0, 1.2]:
		kit.box(CampusParts.point(foot, 270.0, x, 1.4, 3.05), Vector3(0.16, 3.1, 0.08), STONE, 270.0, false)
	for i: int in 5:
		kit.box(CampusParts.point(foot, 270.0, 0, 0, 3.1 + i * 0.45), Vector3(6.4, 1.4 - i * 0.27, 0.45), STONE.darkened(0.12), 270.0)
	## The round chapel on the 6th Street corner.
	var chapel := Vector3(3033.6, 0, -437.0)
	kit.drum(chapel, 9.0, 9.0, 9.4, BRICK, BRICK, 8)
	kit.drum(chapel + Vector3.UP * 9.0, 9.5, 9.5, 0.7, STONE, STONE, 8)
	kit.drum(chapel + Vector3.UP * 9.7, 9.7, 0.3, 6.8, ROOF, ROOF, 8)
	kit.drum(chapel + Vector3.UP * 16.4, 0.3, 0.0, 1.6, STONE, STONE, 6, false)
	for facing: float in [225.0, 270.0, 180.0]:
		_windows(kit, CampusParts.point(chapel, facing, 0, 0, 8.32), facing, 2, 2.9)
	_windows(kit, Vector3(3052.0, 0, -439.0), 180.0, 4, 5.4)
	## The south wing and the plain later annex.
	kit.facade(Vector3(3034.0, 0, -405.0), Vector3(16.0, 9.6, 14.0), BRICK, "punched", 3, STONE, Color("#77756F"))
	kit.hip(Vector3(3036.0, 9.6, -405.0), Vector3(18.0, 4.2, 14.4), ROOF, 5.0, 0.0, 0.5)
	kit.facade(Vector3(3052.0, 0, -401.6), Vector3(32.0, 8.0, 16.0), BRICK.darkened(0.12), "punched", 2, STONE, Color("#77756F"))
	kit.facade(Vector3(3071.0, 0, -426.0), Vector3(7.0, 7.4, 36.0), BRICK.darkened(0.12), "punched", 2, STONE, Color("#77756F"))
	_lantern(kit, Vector3(3042.0, 0, -426.0))
	kit.crumb(Vector3(3052.0, 8.0, -398.0))


## The eight-sided stone lantern, its silver dome and spike.
static func _lantern(kit: LandmarkKit, foot: Vector3) -> void:
	kit.drum(foot + Vector3.UP * 13.0, 3.9, 3.9, 3.2, STONE, STONE, 8)
	kit.drum(foot + Vector3.UP * 16.2, 3.2, 3.2, 5.0, STONE, STONE, 8)
	for i: int in 8:
		var facing := i * 45.0
		CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 16.7, 2.96), facing, Vector2(1.5, 3.9), Color("#3E4C5A"), 0.12)
		var corner := foot + Basis(Vector3.UP, deg_to_rad(facing + 22.5)) * Vector3(0, 16.2, 3.5)
		kit.drum(corner, 0.42, 0.42, 5.0, STONE, STONE, 5, false)
		kit.drum(corner + Vector3.UP * 5.0, 0.42, 0.0, 1.8, SILVER, SILVER, 5, false)
	kit.drum(foot + Vector3.UP * 21.2, 3.5, 3.5, 0.45, STONE, STONE, 8)
	kit.dome(foot + Vector3.UP * 21.6, 3.2, 4.4, SILVER, 16, 5)
	kit.drum(foot + Vector3.UP * 25.7, 0.55, 0.45, 0.9, SILVER, SILVER, 8, false)
	kit.drum(foot + Vector3.UP * 26.6, 0.28, 0.0, 2.6, Color("#E8B23C"), Color("#E8B23C"), 6, false)
