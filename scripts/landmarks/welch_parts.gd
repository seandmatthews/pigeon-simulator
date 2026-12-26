class_name WelchParts
extends RefCounted
## Pieces the Campustown shop and bar fronts share (`welch_*.gd`): a glass
## shopfront, framed windows, flat bands, sloped and barrel awnings, blade and
## box signs, iron rails, string lights. Everything is drawn through the
## `LandmarkKit` handed in, so every box's `at` is the middle of its FOOT, as
## the kit's own `base`. A wall stands in the plane x = `x` and faces `out`
## (+1 east, -1 west); `facing` is `CampusParts`' convention (0 south, 90 east,
## 180 north, 270 west). Nothing here is solid: the landmark's own walls carry
## the bird.

const GLASS := Color("#2B3238")
const IRON := Color("#1E2024")
const METAL := Color("#4A4C50")
const CREAM := Color("#D9D4BE")
const WHITE := Color("#F0EDE4")
const BULB := Color("#FFF3C8")


## A pane of glass set in a wall from `at` up `h`, its face just proud of the
## wall plane.
static func pane(kit: LandmarkKit, at: Vector3, facing: float, w: float, h: float,
		color: Color = GLASS) -> void:
	kit.box(CampusParts.point(at, facing, 0.0, 0.0, -0.02), Vector3(w, h, 0.06), color,
			facing, false)


## A framed window from `at` up `h`: a surround proud of the wall, dark glass set
## in it, and mullions splitting it into `panes`.
static func window(kit: LandmarkKit, at: Vector3, facing: float, w: float, h: float,
		frame: Color, glass: Color = GLASS, panes: int = 2) -> void:
	kit.box(CampusParts.point(at, facing, 0.0, 0.0, 0.05), Vector3(w, h, 0.14), frame,
			facing, false)
	kit.box(CampusParts.point(at, facing, 0.0, 0.1, 0.06), Vector3(w - 0.2, h - 0.2, 0.14),
			glass, facing, false)
	for i: int in range(1, panes):
		kit.box(CampusParts.point(at, facing, -w * 0.5 + w * i / panes, 0.1, 0.07),
				Vector3(0.07, h - 0.2, 0.14), frame, facing, false)


## A flat band on a wall from `at` up `h` (a bulkhead, fascia or sill), standing
## `proud` of it.
static func band(kit: LandmarkKit, at: Vector3, facing: float, w: float, h: float,
		color: Color, proud: float = 0.06) -> void:
	kit.box(CampusParts.point(at, facing, 0.0, 0.0, proud * 0.5), Vector3(w, h, proud + 0.04),
			color, facing, false)


## A shopfront on a wall in the plane x = `x` from z0 to z1: a bulkhead to
## `sill`, glass from there to `head`, a dark mullion every `pitch` metres.
static func shopfront(kit: LandmarkKit, x: float, out: float, z0: float, z1: float, sill: float,
		head: float, bulkhead: Color, pitch: float = 1.9, mullion: Color = IRON) -> void:
	var facing := 90.0 if out > 0.0 else 270.0
	var mid := (z0 + z1) * 0.5
	if sill > 0.0:
		band(kit, Vector3(x, 0.0, mid), facing, z1 - z0, sill, bulkhead)
	pane(kit, Vector3(x, sill, mid), facing, z1 - z0, head - sill)
	var bays := maxi(1, roundi((z1 - z0) / pitch))
	for i: int in range(1, bays):
		band(kit, Vector3(x, sill, z0 + (z1 - z0) * i / bays), facing, 0.08, head - sill, mullion, 0.1)


## A door `h` tall with its foot at `at`: a dark leaf in a thin frame.
static func door(kit: LandmarkKit, at: Vector3, facing: float, w: float, h: float, leaf: Color,
		frame: Color = IRON) -> void:
	band(kit, at, facing, w + 0.16, h + 0.08, frame, 0.04)
	band(kit, at, facing, w, h, leaf, 0.06)


## A parapet cap over a flat-roofed box whose foot centre is `at`: the coping
## every front carries, a hand's breadth wider than the wall on each side.
static func coping(kit: LandmarkKit, at: Vector3, size: Vector3, color: Color = METAL) -> void:
	kit.box(at, Vector3(size.x + 0.12, 0.15, size.z + 0.12), color, 0.0, false)


## An iron railing from `a` to `b` (both at its foot), `h` tall: a post every
## `pitch` metres and two rails.
static func fence(kit: LandmarkKit, a: Vector3, b: Vector3, h: float, pitch: float = 1.3,
		color: Color = IRON) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / pitch))
	for i: int in n + 1:
		var p := a.lerp(b, float(i) / n)
		kit.beam(p, p + Vector3.UP * h, 0.05, color)
	for y: float in [h * 0.95, h * 0.45]:
		kit.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.04, color)


## A string of lights from `a` to `b`, sagging `sag` metres: a dark line and
## `count` warm bulbs hanging under it.
static func lights(kit: LandmarkKit, a: Vector3, b: Vector3, sag: float, count: int) -> void:
	var prev := a
	for i: int in range(1, count + 1):
		var t := float(i) / count
		var p := a.lerp(b, t) - Vector3.UP * sag * sin(PI * t)
		kit.beam(prev, p, 0.025, IRON)
		kit.box(p - Vector3.UP * 0.26, Vector3(0.09, 0.14, 0.09), BULB, 0.0, false)
		prev = p


## A line drawn on a surface: `pts` lie on it, `off` lifts the line and points
## the way the surface faces, `w` is the line's width.
static func stroke(kit: LandmarkKit, pts: Array[Vector3], w: float, off: Vector3,
		color: Color) -> void:
	for i: int in pts.size() - 1:
		var d := pts[i + 1] - pts[i]
		var side := d.cross(off).normalized() * w * 0.5
		kit.panel(pts[i] - side, d, side * 2.0, off, color)


## A disc centred on `center`, facing along z (a sign round): its two faces look
## north and south.
static func disc(kit: LandmarkKit, center: Vector3, r: float, thick: float, color: Color,
		segments: int = 16) -> void:
	var ring: Array = []
	for i: int in segments:
		var a := TAU * i / segments
		ring.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	kit.hull(center - Vector3(0.0, 0.0, thick * 0.5), ring,
			ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0.0, 0.0, thick)),
			color, color, 0.0, false)


## A flat diamond centred on `at`, lifted `along` off the wall behind it.
static func diamond(kit: LandmarkKit, at: Vector3, r: float, along: Vector3, color: Color) -> void:
	var flat := along.cross(Vector3.UP).normalized() * r
	var ring: Array = [-flat, Vector3.UP * r, flat, -Vector3.UP * r]
	kit.hull(at, ring, ring.map(func(p: Vector3) -> Vector3: return p + along),
			color, color, 0.0, false)


## A flat oval centred on `center`, facing south, lifted `thick` off it.
static func oval(kit: LandmarkKit, center: Vector3, rx: float, ry: float, thick: float,
		color: Color) -> void:
	var ring: Array = []
	for i: int in 14:
		var a := TAU * i / 14.0
		ring.append(Vector3(cos(a) * rx, sin(a) * ry, 0.0))
	kit.hull(center, ring, ring.map(func(p: Vector3) -> Vector3: return p + Vector3(0.0, 0.0, thick)),
			color, color, 0.0, false)


## A flat rectangle centred on `center` on a south-facing surface, `angle` round
## its centre, lifted `off`.
static func tilted(kit: LandmarkKit, center: Vector3, w: float, h: float, angle: float,
		off: Vector3, color: Color) -> void:
	var u := Vector3(cos(angle) * w, sin(angle) * w, 0.0)
	var v := Vector3(-sin(angle) * h, cos(angle) * h, 0.0)
	kit.panel(center - (u + v) * 0.5, u, v, off, color)


## A quarter-barrel awning on a wall in the plane x = `x` from z0 to z1: it
## leaves the wall level at `top` and turns down to a vertical edge `depth` out
## and `drop` lower. `tints` colours the arc from the wall outward, one a segment.
static func barrel(kit: LandmarkKit, x: float, out: float, z0: float, z1: float, top: float,
		depth: float, drop: float, tints: Array[Color]) -> void:
	var steps := tints.size()
	for i: int in steps:
		var a0 := PI * 0.5 * i / steps
		var a1 := PI * 0.5 * (i + 1) / steps
		var p0 := Vector2(depth * sin(a0), top - drop * (1.0 - cos(a0)))
		var p1 := Vector2(depth * sin(a1), top - drop * (1.0 - cos(a1)))
		var inward := (Vector2(0.0, top - drop) - (p0 + p1) * 0.5).normalized() * 0.07
		var lift := Vector3(out * inward.x, inward.y, 0.0)
		var outer: Array = [Vector3(out * p0.x, p0.y, z0), Vector3(out * p0.x, p0.y, z1),
				Vector3(out * p1.x, p1.y, z1), Vector3(out * p1.x, p1.y, z0)]
		var inner: Array = [outer[0] + lift, outer[1] + lift, outer[2] + lift, outer[3] + lift]
		kit.hull(Vector3(x, 0.0, 0.0), outer, inner, tints[i], tints[i], 0.0, false)


## A letter-shaped bar on a barrel awning's arc between angles `a0` and `a1`
## (radians up the quarter turn), `w` wide along the awning, centred on zc.
static func arc_bar(kit: LandmarkKit, x: float, out: float, zc: float, a0: float, a1: float,
		w: float, depth: float, drop: float, top: float, color: Color) -> void:
	var p0 := Vector2(depth * sin(a0), top - drop * (1.0 - cos(a0)))
	var p1 := Vector2(depth * sin(a1), top - drop * (1.0 - cos(a1)))
	var along := (p1 - p0).normalized()
	var n := Vector3(out * -along.y, along.x, 0.0).normalized() * 0.02
	var a := Vector3(x + out * p0.x, p0.y, zc - w * 0.5)
	var b := Vector3(x + out * p1.x, p1.y, zc - w * 0.5)
	kit.panel(a + n, b - a, Vector3(0.0, 0.0, w), n, color)


## A solid swept along z from z0 to z1: `profile` is (out, up) off a wall in the
## plane x = `x` that faces `out`. Sloped awnings and canopies.
static func sweep_z(kit: LandmarkKit, x: float, out: float, z0: float, z1: float,
		profile: PackedVector2Array, color: Color, sides: Dictionary = {}) -> void:
	var near: Array = []
	var far: Array = []
	for p: Vector2 in profile:
		near.append(Vector3(out * p.x, p.y, z0))
		far.append(Vector3(out * p.x, p.y, z1))
	kit.hull(Vector3(x, 0.0, 0.0), near, far, color, color, 0.0, false, sides)


## The same swept along x from x0 to x1 off a wall in the plane z = `z` that
## faces `out` (+1 south, -1 north).
static func sweep_x(kit: LandmarkKit, z: float, out: float, x0: float, x1: float,
		profile: PackedVector2Array, color: Color, sides: Dictionary = {}) -> void:
	var near: Array = []
	var far: Array = []
	for p: Vector2 in profile:
		near.append(Vector3(x0, p.y, out * p.x))
		far.append(Vector3(x1, p.y, out * p.x))
	kit.hull(Vector3(0.0, 0.0, z), near, far, color, color, 0.0, false, sides)


## A box awning on a wall in the plane x = `x` from z0 to z1: level underneath
## at `under`, a valance `tall` deep at its outer edge `depth` out, and a top
## rising back to the wall. `face` colours the valance and underside, `top` the slope.
static func box_awning(kit: LandmarkKit, x: float, out: float, z0: float, z1: float, under: float,
		depth: float, tall: float, rise: float, face: Color, top: Color) -> void:
	sweep_z(kit, x, out, z0, z1, PackedVector2Array([Vector2(0.0, under), Vector2(depth, under),
			Vector2(depth, under + tall), Vector2(0.0, under + tall + rise)]), face,
			{2: top, 3: top})


## A standing-seam canopy: a thin sloped slab `depth` out from the wall at
## `high`, falling to `low`, with a seam every `pitch` metres and a tie rod back
## up to the wall over every third seam.
static func canopy(kit: LandmarkKit, x: float, out: float, z0: float, z1: float, high: float,
		low: float, depth: float, color: Color, seam: Color, pitch: float = 1.0) -> void:
	sweep_z(kit, x, out, z0, z1, PackedVector2Array([Vector2(0.0, high), Vector2(depth, low),
			Vector2(depth, low - 0.08), Vector2(0.0, high - 0.08)]), color)
	var n := maxi(1, roundi((z1 - z0) / pitch))
	for i: int in n + 1:
		var z := z0 + (z1 - z0) * i / n
		kit.beam(Vector3(x + out * 0.05, high + 0.01, z),
				Vector3(x + out * (depth - 0.05), low + 0.01, z), 0.04, seam)
		if i % 3 == 1:
			kit.beam(Vector3(x + out * (depth - 0.05), low + 0.05, z),
					Vector3(x, high + 1.1, z), 0.03, METAL)
	kit.box(Vector3(x + out * depth, low - 0.2, (z0 + z1) * 0.5), Vector3(0.06, 0.2, z1 - z0),
			seam, 0.0, false)


## A blade sign on a wall in the plane x = `x` facing `out`: a board `proj` out
## from the wall, `h` tall with its foot at `y`, on an iron arm under it and a
## stay from the wall above.
static func blade(kit: LandmarkKit, x: float, out: float, z: float, y: float, proj: float,
		h: float, color: Color, thick: float = 0.12) -> void:
	kit.beam(Vector3(x, y - 0.06, z), Vector3(x + out * (proj - 0.05), y - 0.06, z), 0.06, IRON)
	kit.box(Vector3(x + out * proj * 0.5, y, z), Vector3(proj, h, thick), color, 0.0, false)
	kit.beam(Vector3(x, y + h + 0.3, z), Vector3(x + out * proj * 0.7, y + h, z), 0.03, IRON)


## A box sign standing off a wall in the plane x = `x` facing `out`: a slab
## `deep` out from the wall, `w` along it and `h` tall with its foot at `y`.
static func box_sign(kit: LandmarkKit, x: float, out: float, z: float, y: float, w: float, h: float,
		deep: float, color: Color) -> void:
	kit.box(Vector3(x + out * (deep * 0.5 - 0.02), y, z), Vector3(deep + 0.04, h, w),
			color, 0.0, false)
