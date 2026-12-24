extends RefCounted
## Campustown's two tall blocks. Legacy Tower (2004): white grid of deep blue-grey
## balconies along its length, and on its Stanton end a blank white strip rising
## to a gable between bands of glass. Cyclone Plaza (2002): a white and
## blue-grey bow with a dark glass lift shaft up its middle and small balconies
## stacked beside it, over a brown brick base. Plans: OSM ways 236800162 and
## 246557466. Looks from the architect's own photographs; heights are the
## town's building facts table, ten and nine storeys.

const NAME := "CampustownTowers"
const AT := Vector2(110.0, 100.0)
const REPLACES: Array[String] = ["way/236800162", "way/246557466"]
const HEIGHT := 41.6

const WHITE := Color("#F3F2EC")
const CLAY := Color("#DAD0B8")
const RECESS := Color("#7E8DA0")
const BAND := Color("#9DB0C4")
const GLASS := Color("#3A5A80")
const DARK := Color("#26364C")
const BROWN := Color("#7B6255")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_legacy(kit)
	_cyclone(kit)


static func _legacy(kit: LandmarkKit) -> void:
	kit.box(Vector3(96.8, 0, 92.7), Vector3(56.6, 9.6, 37.9), CLAY)
	kit.box(Vector3(96.8, 9.6, 92.7), Vector3(55.0, 27.0, 36.4), RECESS)
	for y: int in 8: ## Floors, then fins: together they cut the balcony grid.
		kit.box(Vector3(96.8, 9.6 + y * 3.75, 92.7), Vector3(56.8, 1.2, 38.2), WHITE)
	for i: int in 13:
		kit.box(Vector3(69.3 + i * 4.58, 9.6, 92.7), Vector3(0.8, 27.0, 38.3), WHITE)
	kit.box(Vector3(96.8, 36.8, 92.7), Vector3(57.4, 0.7, 38.8), WHITE)
	for x: float in [125.3, 68.3]: ## Glass corners and the blank strip with its gable.
		var out := 1.0 if x > 90.0 else -1.0
		kit.facade(Vector3(x - out * 0.4, 4.0, 92.7), Vector3(1.4, 32.6, 36.6), GLASS, "ribbon", 9, WHITE)
		kit.box(Vector3(x, 0, 92.7), Vector3(2.6, 37.0, 13.0), WHITE)
		for i: int in 9:
			kit.box(Vector3(x + out * 1.32, 6.0 + i * 3.5, 92.7), Vector3(0.1, 1.7, 0.9), DARK, 0.0, false)
	kit.box(Vector3(118.0, 37.5, 92.7), Vector3(17.0, 1.6, 21.0), WHITE)
	kit.gable(Vector3(118.0, 38.0, 92.7), Vector3(17.6, 3.6, 13.4), Color("#C9CDD0"), WHITE, 0.0, 0.5)
	kit.box(Vector3(126.4, 0, 84.0), Vector3(0.3, 3.2, 5.0), DARK, 0.0, false)
	kit.crumb(Vector3(118.0, 41.6, 92.7))


static func _cyclone(kit: LandmarkKit) -> void:
	var y0 := 10.0
	kit.facade(Vector3(167.6, 0, 173.6), Vector3(44.0, y0, 27.0), BROWN, "punched", 3, WHITE)
	kit.facade(Vector3(167.6, y0, 173.6), Vector3(44.0, 17.0, 27.0), WHITE, "punched", 5, BAND)
	for i: int in 5: ## Blue-grey courses between the white ones.
		kit.box(Vector3(167.6, y0 + i * 3.4, 173.6), Vector3(44.2, 0.8, 27.2), BAND, 0.0, false)
	## The bow on the Chamberlain side, bulging three metres past the wall.
	var bow: Array = []
	for i: int in 11:
		var t := i / 10.0
		bow.append(Vector3(lerpf(154.0, 181.0, t), 0, 160.4 - sin(PI * t) * 5.0))
	for level: int in 9:
		var y := level * 3.05
		var lid := bow.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * 1.9)
		var gap := bow.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * 1.15)
		var coat := BROWN if level < 3 else (WHITE if level % 2 else BAND.lightened(0.25))
		kit.hull(Vector3(0, y, 0), bow, lid, coat, coat)
		kit.hull(Vector3(0, y + 1.9, 0), bow, gap, DARK.lightened(0.18), DARK, 0.0, false)
		if level > 0: ## A balcony each side of the lift.
			for x: float in [162.0, 173.0]:
				kit.box(Vector3(x, y, 155.0), Vector3(2.8, 0.25, 1.7), WHITE, 0.0, false)
				kit.box(Vector3(x, y + 0.9, 154.2), Vector3(2.8, 0.14, 0.12), DARK, 0.0, false)
	for hoop: Array in [[27.4, 2.2, WHITE], [29.6, 1.0, BAND], [30.6, 0.9, WHITE]]:
		kit.hull(Vector3(0, hoop[0], 0), bow, bow.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * hoop[1]),
				hoop[2], hoop[2])
	for x: float in [166.2, 168.8]:
		kit.box(Vector3(x, 1.0, 155.2), Vector3(2.0, 27.4, 0.9), DARK, 0.0, false)
	kit.box(Vector3(167.5, 1.0, 155.0), Vector3(0.6, 28.4, 1.2), WHITE, 0.0, false)
