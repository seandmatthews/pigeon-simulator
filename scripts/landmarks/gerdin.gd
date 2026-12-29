extends RefCounted
## The Gerdin Business Building: rose precast piers standing a metre proud of
## floor-high dark glass, a rose parapet band, a tall glazed corner where the
## wings meet, and its terrace lawn held above the footway by a rough stone
## wall with junipers along its coping. Plan: OSM way 158023223 (the walls) and
## its lawn, way 1078912161 (the terrace); 14 m from the facts table; the
## piers, the glass, the wall and the shrubs follow one photograph of the
## south-east corner (campus-west-north/gerdin.jpg). The rose shades, the pier
## pitch and depth, the wall's height and the plant counts are estimates read
## off that photograph.

const NAME := "Gerdin"
const AT := Vector2(485.0, -281.2)
const REPLACES: Array[String] = ["way/158023223"]
const HEIGHT := 17.0

const ROSE := Color("#DBBBAE") ## The piers and the parapet, lit.
const ROSE_DARK := Color("#C9A597") ## The spandrels set back between them.
const ROSE_PALE := Color("#E3CBBE")
const GLASS := Color("#5F7A8A")
const ROCK := Color("#B89A78")
const LAWN := Color("#72AC48")
const JUNIPER := Color("#3F6B35")
const PALE := Color("#E4E1D8")
const WALK := Color("#CFCBC4")

## The lawn way, as surveyed: the terrace rises behind the wall on its south-east side.
const LAWN_RING: Array = [
	[479.3, -231.5], [484.9, -232.2], [490.0, -233.4], [492.7, -234.8], [494.3, -236.2], [496.0, -239.2],
	[498.9, -244.2], [501.8, -249.4], [505.3, -254.1], [509.1, -258.6], [513.5, -262.8], [520.3, -269.4],
	[527.2, -275.8], [529.0, -277.5], [529.7, -279.5], [529.8, -282.1], [527.9, -292.8], [527.3, -294.4],
	[526.2, -294.8], [525.8, -293.5], [524.5, -291.9], [523.4, -288.8], [524.1, -284.7], [524.1, -280.0],
	[522.1, -277.3], [518.4, -274.1], [515.3, -273.4], [514.3, -273.7], [514.4, -275.3], [516.1, -276.8],
	[516.7, -279.4], [516.5, -281.3], [515.3, -282.2], [501.4, -265.3], [501.5, -261.4], [502.4, -260.1],
	[502.6, -257.4], [501.9, -255.5], [500.4, -254.7], [498.3, -254.2], [496.1, -254.0], [494.2, -253.1],
	[492.8, -251.9], [492.4, -250.4], [492.7, -247.6], [492.8, -246.5], [492.1, -243.4], [489.2, -239.2],
	[487.0, -237.6], [484.2, -237.4], [482.0, -233.5], [481.0, -232.5],
]
const TERRACE := 1.2 ## Metres the lawn stands above the footway.


## One front: a dark glass band per storey between piers that stand a metre proud,
## under a parapet band in the same rose.
static func _front(kit: LandmarkKit, x: float, z: float, facing: float, width: float) -> void:
	var foot := Vector3(x, 0, z)
	var bays := int(width / 4.6)
	for level: int in 3:
		kit.box(CampusParts.point(foot, facing, 0, 0.8 + level * 4.3, 0.02), Vector3(width - 0.6, 3.3, 0.1),
				GLASS, facing, false)
	for i: int in bays + 1:
		kit.box(CampusParts.point(foot, facing, (i / float(bays) - 0.5) * (width - 1.3), 0, 0.5),
				Vector3(1.3, 14.0, 1.0), ROSE, facing, false)
	kit.box(CampusParts.point(foot, facing, 0, 12.7, 0.3), Vector3(width, 1.3, 0.6), ROSE_PALE, facing, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	for w: Array in [[489.7, -302.1, 64.0, 39.8], [468.0, -262.0, 33.0, 41.0], [492.7, -271.8, 18.0, 21.5]]:
		kit.box(Vector3(w[0], 0, w[1]), Vector3(w[2], 14.0, w[3]), ROSE_DARK)
		kit.box(Vector3(w[0], 14.0, w[1]), Vector3(w[2] - 1.4, 0.2, w[3] - 1.4), PALE)
	_front(kit, 489.7, -322.0, 180.0, 64.0)
	_front(kit, 457.7, -302.1, 270.0, 39.8)
	_front(kit, 451.5, -262.0, 270.0, 41.0)
	_front(kit, 468.0, -241.5, 0.0, 33.0)
	_front(kit, 484.5, -251.2, 90.0, 19.4)
	_front(kit, 521.7, -302.1, 90.0, 39.8)
	_front(kit, 511.6, -282.2, 0.0, 19.6)
	## The glazed corner where the wings meet, and the plant rooms on the roof.
	kit.facade(Vector3(503.4, 0, -277.0), Vector3(12.0, 13.4, 12.0), GLASS, "curtain", 3, ROSE, PALE)
	kit.box(Vector3(498.0, 14.0, -304.0), Vector3(24.0, 3.0, 14.0), PALE)
	kit.box(Vector3(466.0, 14.0, -266.0), Vector3(12.0, 2.4, 12.0), PALE)
	_terrace(kit)
	kit.crumb(Vector3(480.0, 14.2, -300.0))


## The terrace: the mapped lawn raised on a rough stone wall, the wall's coping and
## its junipers along the south-east side, the footway below it, and the shrubs
## at the building's foot.
static func _terrace(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var ring := PackedVector2Array()
	var mid := Vector2.ZERO
	for p: Array in LAWN_RING:
		mid += Vector2(p[0], p[1])
	mid /= LAWN_RING.size()
	for p: Array in LAWN_RING: ## Drawn a little inside its surveyed line, off the walls.
		var q := mid + (Vector2(p[0], p[1]) - mid) * 0.985
		ring.append(q)
	kit.extrude(Vector3.ZERO, ring, TERRACE, ROCK, LAWN)
	## The wall along the south-east side, in three runs that follow the footway's line.
	for run: Array in [[496.0, -239.2, 509.1, -258.6], [509.1, -258.6, 529.0, -277.5], [529.6, -279.5, 528.0, -293.5]]:
		var a := Vector2(run[0], run[1])
		var b := Vector2(run[2], run[3])
		var along := b - a
		var turn := -rad_to_deg(along.angle())
		var at := Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
		kit.box(at, Vector3(along.length() + 0.6, TERRACE + 0.3, 0.7), ROCK, turn)
		kit.box(at + Vector3.UP * (TERRACE + 0.3), Vector3(along.length() + 0.8, 0.2, 0.9), WALK, turn, false)
		## The footway below the wall.
		var out := along.orthogonal().normalized() * 1.6 ## South-east of the line.
		if out.x + out.y < 0.0:
			out = -out
		kit.patch(PackedVector2Array([a + out * 0.4, b + out * 0.4, b + out * 3.4, a + out * 3.4]), 0.03, WALK)
		for i: int in int(along.length() / 3.2): ## Junipers along the coping.
			var q := a.lerp(b, (i + 0.5) / int(along.length() / 3.2)) - out.normalized() * 1.0
			kit.drum(Vector3(q.x, TERRACE, q.y), 1.0, 0.7, 0.9, JUNIPER, JUNIPER, 5, false)
	## Shrubs at the foot of the two wings that meet at the glazed corner.
	for p: Vector2 in [Vector2(503.0, -267.5), Vector2(504.0, -272.0), Vector2(506.5, -277.0), Vector2(516.0, -284.5),
			Vector2(519.5, -285.0), Vector2(523.0, -286.0)]:
		kit.drum(Vector3(p.x, TERRACE, p.y), 1.6, 1.3, 1.6, JUNIPER, JUNIPER, 6, false)
	## The white sculpture on the lawn before the corner.
	kit.beam(Vector3(507.5, TERRACE, -279.0), Vector3(510.5, TERRACE + 4.6, -281.0), 0.6, Color("#F2F2EC"), true)
	kit.beam(Vector3(512.5, TERRACE, -282.0), Vector3(508.5, TERRACE + 3.6, -280.0), 0.5, Color("#F2F2EC"))
