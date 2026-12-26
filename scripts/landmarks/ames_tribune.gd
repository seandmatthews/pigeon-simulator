extends RefCounted
## The Ames Tribune building (1929), 317 5th Street, on the north side of 5th:
## a two-storey front block of dark maroon brick, two big round-arched windows
## with cream half-rounds either side of a central entrance, under paired sash,
## dentil bands and a dark coping. The entrance stands in a cream stone
## surround under a stepped parapet: a shoulder each side, a low gable with a
## cream coping, a pale fan panel under it and a cream name panel below that.
## Low one-storey wings are set back either side, the one-storey press hall
## lies behind with a tall brick chimney at the east.
##
## Plan: OSM way 262264538, which both photographs agree with. The front block
## is x 2920.4-2937.7 with its street wall at z -362.6 and runs back to the
## hall; the east flank, 7 m deep, carries two more arched bays; the west wing
## is set back to z -366.4 and the east wing to z -369.5, both about 5 m tall;
## the hall is x 2912.5-2944.4, z -392 to -411.5.
## Front: read off the colour photograph (c.2008), a straight-on view: the
## front is 0.47 as tall as wide, so an 8.2 m parapet; the entrance bay is 26 %
## of the front (4.5 m), its gable reaching about 9.8 m. The 1964 photograph
## (Ames History Museum) is the corner view that shows the flank, the west
## wing's big window and awning, and the chimney at the east. The camera is on
## 5th Street looking north, so its right is east: the flagpole stands there.
## The chimney's height, the hall's and the wings' depths behind their street
## walls, and the east wing's windows are estimates. Colours are the audit's
## daylight values (the colour photograph is overcast). The name panel carries
## plain bars, no letters. About 3,000 triangles.

const NAME := "AmesTribune"
const AT := Vector2(2928.5, -387.0)
const REPLACES: Array[String] = ["way/262264538"]
const HEIGHT := 11.0 ## The chimney; the parapet is 8.2 and the gable 9.8.

const BRICK := Color("#7A3A32")
const CHIMNEY := Color("#5E3430")
const STONE := Color("#D8D0BE")
const STONE_BASE := Color("#CFC6B4")
const FAN := Color("#D2CABB")
const FAN_RAY := Color("#BDB4A4")
const FRAME := Color("#3A2A22")
const GLASS := Color("#7D929B")
const GLASS_UP := Color("#AEBCC2")
const DOOR_GLASS := Color("#8FA3AA")
const HEADER := Color("#4A2A26")
const DIAMOND := Color("#4A3030")
const COPING := Color("#3A3835")
const PAVING := Color("#BDB7AA")
const POLE := Color("#E8E6E0")
const LAMP := Color("#2A2622")
const LAMP_GLASS := Color("#E8E0C8")
const AWNING := Color("#26282A")
const FLAG_RED := Color("#B22234")
const FLAG_WHITE := Color("#F0EEEA")
const FLAG_BLUE := Color("#3C3B6E")

const FRONT_W := 17.3 ## The front block's width.
const FRONT_D := 29.5 ## Its depth, from the street wall back to the hall.
const PARAPET := 8.2
const COPING_H := 0.17
const WEST_WING_W := 7.1 ## Set back 3.9 m from the street wall.
const EAST_WING_W := 3.9 ## Set back 7 m from the street wall.
const HALL_X0 := -16.55 ## The hall is wider than the front block, west...
const HALL_X1 := 15.35 ## ... and east.
const HALL_D := 19.5
const LOW_H := 5.0
const HALL_H := 5.5
const BAY_W := 4.5 ## The entrance bay.
const SHOULDER := 8.6
const GABLE_TOP := 9.8
const PROUD := 0.4 ## How far the entrance bay stands out from the street wall.


## A thin plate on a wall: `at` is its bottom centre on the wall plane and
## `out` the way the wall faces.
static func _plate(kit: LandmarkKit, at: Vector3, out: Vector3, wide: float, tall: float,
		color: Color, thick: float = 0.08, proud: float = 0.06) -> void:
	var size := Vector3(wide, tall, thick) if out.z != 0.0 else Vector3(thick, tall, wide)
	kit.box(at + out * (proud - thick * 0.5), size, color, 0.0, false)


## The head of an arch as a thin plate on a wall that faces `out` and runs
## along `along`: a segmental arc `wide` across, rising `rise` from `at` (the
## springing line's centre on the wall plane). A rise of half the width makes
## a round arch.
static func _arch(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, wide: float,
		rise: float, color: Color, proud: float = 0.1) -> void:
	var half := wide * 0.5
	var radius := (half * half + rise * rise) / (2.0 * rise)
	var centre_y := rise - radius
	var inner: Array = []
	var outer: Array = []
	for i: int in 7:
		var dx := -half + wide * i / 6.0
		var p := along * dx + Vector3.UP * (centre_y + sqrt(maxf(0.0, radius * radius - dx * dx)))
		inner.append(p - out * 0.02)
		outer.append(p + out * proud)
	kit.hull(at, inner, outer, color, color, 0.0, false)


## A flat plate of any simple convex outline on a wall: `outline` is its
## corners as (along, up) offsets from `at`, in order round the shape.
static func _shape(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, outline: Array,
		color: Color, proud: float) -> void:
	var inner: Array = []
	var outer: Array = []
	for corner: Vector2 in outline:
		var p := along * corner.x + Vector3.UP * corner.y
		inner.append(p - out * 0.02)
		outer.append(p + out * proud)
	kit.hull(at, inner, outer, color, color, 0.0, false)


## A small diamond centred `at`, standing off the tympanum under it.
static func _diamond(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, size: float) -> void:
	var ring: Array = []
	for corner: Vector2 in [Vector2(0.0, size), Vector2(size, 0.0), Vector2(0.0, -size), Vector2(-size, 0.0)]:
		ring.append(along * corner.x + Vector3.UP * corner.y + out * 0.14)
	kit.hull(at, ring.map(func(p: Vector3) -> Vector3: return p - out * 0.03), ring, DIAMOND, DIAMOND,
			0.0, false)


## A paired one-over-one sash in cream sash bars over light glass, its sill
## at `at`.
static func _sash(kit: LandmarkKit, at: Vector3, out: Vector3, wide: float) -> void:
	_plate(kit, at, out, wide + 0.3, 0.14, STONE, 0.1, 0.08)
	_plate(kit, at + Vector3.UP * 0.14, out, wide + 0.14, 1.78, FRAME, 0.08, 0.05)
	_plate(kit, at + Vector3.UP * 0.21, out, wide, 1.64, GLASS_UP, 0.08, 0.09)
	_plate(kit, at + Vector3.UP * 0.21, out, 0.08, 1.64, STONE, 0.06, 0.13)
	_plate(kit, at + Vector3.UP * 0.95, out, wide, 0.08, STONE, 0.06, 0.13)


## A row of dentils, `count` blocks centred `at`, along `along`.
static func _dentils(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, count: int) -> void:
	for i: int in count:
		_plate(kit, at + along * ((i - (count - 1) * 0.5) * 0.52), out, 0.22, 0.3, HEADER, 0.06, 0.14)


## One arched bay centred `at` at the ground on a wall that faces `out` and
## runs along `along`: a round-arched window in a thin brick arch with a
## keystone, cream blocks at the springing and a cream half-round over dark
## glass, the sash above under a dentil band.
static func _bay(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3) -> void:
	_plate(kit, at + Vector3.UP * 0.66, out, 2.1, 0.14, STONE, 0.1, 0.08)
	_plate(kit, at + Vector3.UP * 0.73, out, 1.94, 1.63, FRAME, 0.08, 0.05)
	_plate(kit, at + Vector3.UP * 0.80, out, 1.8, 1.49, GLASS, 0.08, 0.09)
	_plate(kit, at + Vector3.UP * 0.80, out, 0.08, 1.49, STONE, 0.06, 0.13)
	_plate(kit, at + Vector3.UP * 1.50, out, 1.8, 0.08, STONE, 0.06, 0.13)
	_arch(kit, at + Vector3.UP * 2.29, out, along, 2.26, 1.13, HEADER, 0.07)
	_arch(kit, at + Vector3.UP * 2.29, out, along, 1.96, 0.98, STONE)
	_diamond(kit, at + Vector3.UP * 2.78, out, along, 0.2)
	_plate(kit, at + Vector3.UP * 3.22, out, 0.26, 0.5, STONE, 0.1, 0.15)
	for side: float in [-1.0, 1.0]:
		_plate(kit, at + along * (side * 1.12) + Vector3.UP * 2.15, out, 0.22, 0.28, STONE, 0.1, 0.13)
	_sash(kit, at + Vector3.UP * 4.36, out, 1.8)
	_dentils(kit, at + Vector3.UP * 6.55, out, along, 6)


## A brick pilaster centred `at` at the ground, up to the coping.
static func _pilaster(kit: LandmarkKit, at: Vector3, out: Vector3) -> void:
	var size := Vector3(0.6, PARAPET - COPING_H, 0.2) if out.z != 0.0 else Vector3(0.2, PARAPET - COPING_H, 0.6)
	kit.box(at, size, BRICK.darkened(0.1))


## A big multi-pane window in cream bars: `wide` across, `tall` up.
static func _multipane(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, wide: float,
		tall: float) -> void:
	_plate(kit, at, out, wide + 0.2, tall + 0.2, FRAME, 0.08, 0.04)
	_plate(kit, at + Vector3.UP * 0.1, out, wide, tall, GLASS_UP, 0.08, 0.07)
	for side: float in [-1.0, 1.0]:
		_plate(kit, at + Vector3.UP * 0.1 + along * (side * wide * 0.25), out, 0.1, tall, STONE, 0.06, 0.11)
	_plate(kit, at + Vector3.UP * (0.1 + tall * 0.5), out, wide, 0.1, STONE, 0.06, 0.11)


## A one-storey range with its dark coping and cream base.
static func _low(kit: LandmarkKit, centre: Vector3, size: Vector3, height: float) -> void:
	kit.box(centre, Vector3(size.x, height - 0.2, size.z), BRICK)
	kit.box(centre + Vector3.UP * (height - 0.2), Vector3(size.x + 0.1, 0.2, size.z + 0.1), COPING)


static func build(kit: LandmarkKit) -> void:
	## The origin is the middle of the front block's street wall: +x east, and
	## the building runs north, to -z, from it.
	kit.frame(Vector2(2929.05, -362.5))
	var south := Vector3.BACK ## The street wall.
	var east := Vector3.RIGHT ## Seen from the street it runs to the right.
	## The front block and its coping.
	kit.box(Vector3(0.0, 0.0, -FRONT_D * 0.5), Vector3(FRONT_W, PARAPET - COPING_H, FRONT_D), BRICK)
	kit.box(Vector3(0.0, PARAPET - COPING_H, -FRONT_D * 0.5),
			Vector3(FRONT_W + 0.1, COPING_H, FRONT_D + 0.1), COPING)
	## The street wall: two bays west of the door and two east, pilasters between.
	for x: float in [-7.05, -3.85, 3.85, 7.05]:
		_bay(kit, Vector3(x, 0.0, 0.0), south, east)
	for x: float in [-8.35, -5.45, -2.6, 2.6, 5.45, 8.35]:
		_pilaster(kit, Vector3(x, 0.0, 0.0), south)
	_plate(kit, Vector3(0.0, 0.0, 0.0), south, FRONT_W, 0.15, STONE_BASE, 0.08, 0.05)
	## The east flank, 7 m deep before the east wing: two more bays. The west
	## flank shows for 3.9 m: one.
	for z: float in [-1.75, -5.0]:
		_bay(kit, Vector3(FRONT_W * 0.5, 0.0, z), Vector3.RIGHT, Vector3.FORWARD)
	for z: float in [-0.35, -3.4, -6.7]:
		_pilaster(kit, Vector3(FRONT_W * 0.5, 0.0, z), Vector3.RIGHT)
	_bay(kit, Vector3(-FRONT_W * 0.5, 0.0, -1.95), Vector3.LEFT, Vector3.BACK)
	## The low wings, set back from the street wall, and the hall behind.
	_low(kit, Vector3(-FRONT_W * 0.5 - WEST_WING_W * 0.5, 0.0, -(3.9 + (FRONT_D - 3.9) * 0.5)),
			Vector3(WEST_WING_W, 0.0, FRONT_D - 3.9), LOW_H)
	_low(kit, Vector3(FRONT_W * 0.5 + EAST_WING_W * 0.5, 0.0, -(7.0 + (FRONT_D - 7.0) * 0.5)),
			Vector3(EAST_WING_W, 0.0, FRONT_D - 7.0), LOW_H)
	_low(kit, Vector3((HALL_X0 + HALL_X1) * 0.5, 0.0, -(FRONT_D + HALL_D * 0.5)),
			Vector3(HALL_X1 - HALL_X0, 0.0, HALL_D), HALL_H)
	var west_wall := -FRONT_W * 0.5 - WEST_WING_W * 0.5 ## The west wing's street wall, in x.
	_multipane(kit, Vector3(west_wall, 0.9, -3.9), south, east, 3.2, 2.0)
	kit.box(Vector3(west_wall, 3.2, -3.4), Vector3(3.6, 0.12, 1.0), AWNING, 0.0, false)
	_plate(kit, Vector3(west_wall, 0.0, -3.9), south, WEST_WING_W, 0.15, STONE_BASE, 0.08, 0.05)
	var east_wall := FRONT_W * 0.5 + EAST_WING_W * 0.5
	_multipane(kit, Vector3(east_wall, 0.9, -7.0), south, east, 2.6, 2.0)
	_plate(kit, Vector3(east_wall, 0.0, -7.0), south, EAST_WING_W, 0.15, STONE_BASE, 0.08, 0.05)
	for z: float in [-10.5, -17.5, -24.5]: ## The east wing on Kellogg Avenue.
		_multipane(kit, Vector3(HALL_X1 - 2.8, 0.9, z), Vector3.RIGHT, Vector3.FORWARD, 2.6, 2.0)
	for z: float in [-34.0, -44.0]: ## The hall's flanks.
		_multipane(kit, Vector3(HALL_X1, 0.9, z), Vector3.RIGHT, Vector3.FORWARD, 3.0, 2.2)
		_multipane(kit, Vector3(HALL_X0, 0.9, z), Vector3.LEFT, Vector3.BACK, 3.0, 2.2)
	for x: float in [-10.6, -0.6, 9.4]: ## And its back.
		_multipane(kit, Vector3(x, 0.9, -(FRONT_D + HALL_D)), Vector3.FORWARD, Vector3.LEFT, 3.0, 2.2)
	## The roof bulkhead behind the first east bay, the raised block of 1964.
	kit.box(Vector3(5.45, PARAPET, -1.7), Vector3(2.6, 0.9, 2.2), BRICK)
	kit.box(Vector3(5.45, PARAPET + 0.9, -1.7), Vector3(2.8, 0.12, 2.4), COPING)
	## The chimney at the east side of the hall, with a corbelled crown.
	kit.box(Vector3(13.9, 0.0, -37.5), Vector3(1.5, HEIGHT - 0.75, 1.5), CHIMNEY)
	kit.box(Vector3(13.9, HEIGHT - 0.75, -37.5), Vector3(1.8, 0.35, 1.8), CHIMNEY.darkened(0.12))
	kit.box(Vector3(13.9, HEIGHT - 0.4, -37.5), Vector3(1.9, 0.4, 1.9), COPING)
	## The entrance bay: proud of the wall, a shoulder each side, a low gable.
	kit.box(Vector3(0.0, 0.0, (PROUD - 6.0) * 0.5), Vector3(BAY_W, SHOULDER, 6.0 + PROUD), BRICK)
	kit.box(Vector3(0.0, SHOULDER, PROUD - 0.25), Vector3(BAY_W + 0.2, 0.12, 0.6), STONE)
	var half := BAY_W * 0.5
	_shape(kit, Vector3(0.0, SHOULDER - 0.02, 0.1), south, east,
			[Vector2(-half, 0.0), Vector2(half, 0.0), Vector2(0.0, GABLE_TOP - SHOULDER + 0.02)], BRICK, 0.3)
	for side: float in [-1.0, 1.0]: ## The gable's cream coping.
		kit.beam(Vector3(side * (half + 0.04), SHOULDER + 0.02, PROUD - 0.07),
				Vector3(0.0, GABLE_TOP + 0.06, PROUD - 0.07), 0.2, STONE)
	## Its door in a stone surround with a lamp each side, a sash, dentils, the
	## name panel and the pale fan panel under the gable.
	var face := Vector3(0.0, 0.0, PROUD) ## The bottom centre of the bay's street face.
	_shape(kit, face + Vector3.UP * 7.4, south, east, [Vector2(-1.05, 0.0), Vector2(1.05, 0.0),
			Vector2(1.05, 1.6), Vector2(0.0, 2.1), Vector2(-1.05, 1.6)], FAN, 0.06)
	for degree: float in [40.0, 65.0, 90.0, 115.0, 140.0]:
		var a := deg_to_rad(degree)
		kit.beam(face + Vector3.UP * 7.75 + south * 0.07,
				face + east * (cos(a) * 1.0) + Vector3.UP * (7.75 + sin(a) * 1.0) + south * 0.07,
				0.05, FAN_RAY)
	_plate(kit, face + Vector3.UP * 6.6, south, 2.6, 0.7, STONE, 0.1, 0.1)
	var letter_x := -1.21
	for bar: float in [0.22, 0.28, 0.24, 0.32, 0.24, 0.28, 0.24]:
		_plate(kit, face + Vector3.UP * 6.75 + east * (letter_x + bar * 0.5) + south * 0.1, south,
				bar, 0.4, FRAME, 0.04, 0.02)
		letter_x += bar + 0.1
	_dentils(kit, face + Vector3.UP * 6.22, south, east, 8)
	_sash(kit, face + Vector3.UP * 4.36, south, 1.7)
	_plate(kit, face + Vector3.UP * 4.22, south, 2.6, 0.14, STONE, 0.1, 0.08)
	_plate(kit, face + Vector3.UP * 0.15, south, 2.6, 4.07, STONE, 0.1, 0.08)
	_plate(kit, face + Vector3.UP * 0.15, south, 1.76, 2.35, FRAME, 0.1, 0.16)
	_arch(kit, face + Vector3.UP * 2.5, south, east, 1.76, 0.88, FRAME, 0.16)
	_plate(kit, face + Vector3.UP * 0.25, south, 1.5, 2.1, DOOR_GLASS, 0.08, 0.2)
	_plate(kit, face + Vector3.UP * 0.25, south, 0.07, 2.1, STONE, 0.06, 0.24)
	for side: float in [-1.0, 1.0]:
		kit.box(face + east * (side * 1.8) + Vector3.UP * 2.25 + south * 0.15, Vector3(0.2, 0.42, 0.2),
				LAMP, 0.0, false)
		_plate(kit, face + east * (side * 1.8) + Vector3.UP * 2.33, south, 0.13, 0.26, LAMP_GLASS, 0.06, 0.27)
	_plate(kit, face, south, BAY_W, 0.15, STONE_BASE, 0.08, 0.05)
	## The walk to the door, the flagpole before the east end and its plain three-band flag.
	kit.box(Vector3(0.0, 0.0, PROUD + 1.5), Vector3(3.0, 0.15, 3.0), PAVING)
	kit.box(Vector3(0.0, 0.0, PROUD + 3.3), Vector3(3.6, 0.07, 0.6), PAVING)
	kit.beam(Vector3(6.9, 0.0, 2.6), Vector3(6.9, 8.0, 2.6), 0.08, POLE)
	for band: Array in [[7.7, FLAG_RED], [7.4, FLAG_WHITE], [7.1, FLAG_BLUE]]:
		kit.panel(Vector3(6.95, band[0], 2.6), Vector3(1.4, 0.0, 0.0), Vector3(0.0, 0.3, 0.0),
				Vector3(0.0, 0.0, 0.05), band[1])
	kit.crumb(Vector3(-3.0, PARAPET, -20.0))
