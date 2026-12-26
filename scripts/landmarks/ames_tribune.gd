extends RefCounted
## The Ames Tribune building (1929), 317 5th Street: two storeys of dark maroon
## brick on the south side of 5th Street, a row of big round-arched windows with
## cream tympana under paired sash and dentil bands, a central entrance in a
## cream stone surround under a stepped parapet with a fan and a name panel,
## the one-storey press hall behind, and a tall brick chimney.
##
## Plan: OSM way 262264538. The front block is 28.5 m wide and 22.5 m deep, the
## press hall behind it 31.9 by 19.5 m. OSM steps the street line back 3 to 7 m
## either side of the entrance; both photographs show one flat street wall with
## the entrance bay standing out about a metre, so the wall is built flat and
## the stepped footprint is left to the walk and the lawn.
## Front: two arched bays west of the door and four east, the door west of
## centre, the flagpole and the chimney at the east end, all read off the 1964
## photograph (Ames History Museum) with the camera on 5th Street: looking
## north, its right is east. The colour photograph (c.2008) shows the same wall.
## The east flank's three bays are an estimate: no photograph shows it.
## Heights are estimates from the photographs' proportions against a 9.5 m
## parapet; the chimney at 14 m is an estimate. Colours are the audit's
## daylight values (the colour photograph is overcast). The name panel carries
## plain bars, no letters. About 3,500 triangles.

const NAME := "AmesTribune"
const AT := Vector2(2928.5, -387.0)
const REPLACES: Array[String] = ["way/262264538"]
const HEIGHT := 14.0 ## The chimney; the parapet is 9.5 and the entrance cap 11.35.

const BRICK := Color("#6A3A36")
const CHIMNEY := Color("#5E3430")
const STONE := Color("#D8D0BE")
const FRAME := Color("#3A2A22")
const GLASS := Color("#22262A")
const DOOR_GLASS := Color("#5A6A72")
const HEADER := Color("#4A2A26")
const DIAMOND := Color("#4A3030")
const COPING := Color("#3A3835")
const PAVING := Color("#BDB7AA")
const POLE := Color("#E8E6E0")
const FLAG_RED := Color("#B22234")
const FLAG_WHITE := Color("#F0EEEA")
const FLAG_BLUE := Color("#3C3B6E")

const W := 28.5 ## The front block's width, west to east.
const FRONT_D := 22.5 ## Its depth, from the street wall north.
const HALL_D := 19.5 ## The press hall's depth behind it.
const PARAPET := 9.5
const BAY_W := 5.4 ## The entrance bay.
const BAY_X := 10.7 ## Its centre, 8.0 m from the west end.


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


## A small diamond centred `at`, standing off the tympanum under it.
static func _diamond(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, size: float) -> void:
	var ring: Array = []
	for corner: Vector2 in [Vector2(0.0, size), Vector2(size, 0.0), Vector2(0.0, -size), Vector2(-size, 0.0)]:
		ring.append(along * corner.x + Vector3.UP * corner.y + out * 0.14)
	kit.hull(at, ring.map(func(p: Vector3) -> Vector3: return p - out * 0.03), ring, DIAMOND, DIAMOND,
			0.0, false)


## A paired one-over-one sash with its stone sill and dark frame, centred `at`
## at the sill's level on a wall that faces `out`.
static func _sash(kit: LandmarkKit, at: Vector3, out: Vector3, wide: float) -> void:
	_plate(kit, at, out, wide + 0.5, 0.3, STONE, 0.1, 0.08)
	_plate(kit, at + Vector3.UP * 0.3, out, wide + 0.2, 1.95, FRAME, 0.08, 0.05)
	_plate(kit, at + Vector3.UP * 0.38, out, wide, 1.8, GLASS, 0.08, 0.08)
	_plate(kit, at + Vector3.UP * 0.3, out, 0.14, 1.95, FRAME, 0.1, 0.11)


## A row of dentils, `count` blocks centred `at`, along `along`.
static func _dentils(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3, count: int) -> void:
	for i: int in count:
		_plate(kit, at + along * ((i - (count - 1) * 0.5) * 0.5), out, 0.24, 0.3, HEADER, 0.06, 0.14)


## One arched bay centred `at` at the ground on a wall that faces `out` and
## runs along `along`: the big window with its cream tympanum and keystone,
## the sash above under a header band and dentils.
static func _bay(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3) -> void:
	_plate(kit, at + Vector3.UP * 0.05, out, 2.8, 0.45, STONE, 0.1, 0.08)
	_plate(kit, at + Vector3.UP * 0.45, out, 2.56, 2.25, FRAME, 0.08, 0.05)
	_plate(kit, at + Vector3.UP * 0.5, out, 2.4, 2.1, GLASS, 0.08, 0.07)
	_plate(kit, at + Vector3.UP * 0.5, out, 0.14, 2.1, FRAME, 0.1, 0.1)
	_plate(kit, at + Vector3.UP * 1.75, out, 2.4, 0.1, FRAME, 0.1, 0.1)
	_arch(kit, at + Vector3.UP * 2.6, out, along, 2.56, 1.4, STONE)
	_diamond(kit, at + Vector3.UP * 3.3, out, along, 0.27)
	_plate(kit, at + Vector3.UP * 3.85, out, 0.34, 0.7, STONE, 0.1, 0.16)
	_sash(kit, at + Vector3.UP * 5.0, out, 1.9)
	_plate(kit, at + Vector3.UP * 7.35, out, 2.7, 0.35, HEADER)
	_dentils(kit, at + Vector3.UP * 7.85, out, along, 5)


## A brick pilaster centred `at` at the ground, full height to the coping,
## with a stone block at the arch crowns.
static func _pilaster(kit: LandmarkKit, at: Vector3, out: Vector3, along: Vector3) -> void:
	var size := Vector3(0.8, PARAPET - 0.3, 0.24) if out.z != 0.0 else Vector3(0.24, PARAPET - 0.3, 0.8)
	kit.box(at, size, BRICK.darkened(0.14))
	_plate(kit, at + Vector3.UP * 3.6 + out * 0.12, out, 0.3, 0.6, STONE, 0.1, 0.1)


static func build(kit: LandmarkKit) -> void:
	## The origin is the front block's south-west corner: +x east, and the
	## building runs north, to -z, from the street wall.
	kit.frame(Vector2(2913.1, -369.5))
	var south := Vector3.BACK ## The street wall.
	var along := Vector3.RIGHT ## Seen from the street it runs to the right, east.
	## The front block, the press hall behind it and their copings.
	kit.box(Vector3(W * 0.5, 0.0, -FRONT_D * 0.5), Vector3(W, PARAPET - 0.3, FRONT_D), BRICK)
	kit.box(Vector3(W * 0.5, PARAPET - 0.3, -FRONT_D * 0.5), Vector3(W + 0.2, 0.3, FRONT_D + 0.2), COPING)
	kit.box(Vector3(W * 0.5 + 1.1, 0.0, -FRONT_D - HALL_D * 0.5), Vector3(W + 3.4, 5.25, HALL_D), BRICK)
	kit.box(Vector3(W * 0.5 + 1.1, 5.25, -FRONT_D - HALL_D * 0.5), Vector3(W + 3.6, 0.25, HALL_D + 0.2),
			COPING)
	## The street wall: two bays west of the door, four east, brick pilasters
	## between them.
	for x: float in [2.0, 6.0, 15.29, 19.06, 22.84, 26.61]:
		_bay(kit, Vector3(x, 0.0, 0.0), south, along)
	for x: float in [0.45, 4.0, 17.175, 20.95, 24.725, 28.05]:
		_pilaster(kit, Vector3(x, 0.0, 0.0), south, along)
	## The east flank: three bays, seen from Kellogg Avenue.
	for z: float in [-3.5, -11.25, -19.0]:
		_bay(kit, Vector3(W, 0.0, z), Vector3.RIGHT, Vector3.FORWARD)
	for z: float in [-7.4, -15.1]:
		_pilaster(kit, Vector3(W, 0.0, z), Vector3.RIGHT, Vector3.FORWARD)
	## The raised stack over the pilaster between the second and third east bays, as in 1964.
	kit.box(Vector3(20.95, PARAPET - 0.3, -1.2), Vector3(2.0, 2.3, 2.4), BRICK)
	kit.box(Vector3(20.95, PARAPET + 2.0, -1.2), Vector3(2.3, 0.15, 2.7), STONE)
	## The entrance bay: a metre proud of the wall, stepped up to a cap.
	kit.box(Vector3(BAY_X, 0.0, -3.0), Vector3(BAY_W, 9.8, 8.0), BRICK)
	kit.box(Vector3(BAY_X, 9.8, 0.8), Vector3(BAY_W + 0.3, 0.12, 0.5), STONE)
	kit.box(Vector3(BAY_X, 9.8, -1.0), Vector3(3.6, 1.1, 4.0), BRICK)
	kit.box(Vector3(BAY_X, 10.9, -1.0), Vector3(3.9, 0.15, 4.3), STONE)
	kit.box(Vector3(BAY_X, 11.05, 0.4), Vector3(2.4, 0.3, 1.0), STONE)
	## Its door in a stone surround, a sash, dentils, the name panel and the fan.
	var face := Vector3(BAY_X, 0.0, 1.0) ## The bottom centre of the bay's street face.
	_plate(kit, face + Vector3.UP * 0.05, south, 3.6, 5.3, STONE, 0.1, 0.08)
	_plate(kit, face + Vector3.UP * 0.05, south, 2.2, 2.5, FRAME, 0.1, 0.16)
	_plate(kit, face + Vector3.UP * 0.05, south, 1.7, 2.1, DOOR_GLASS, 0.08, 0.2)
	_plate(kit, face + Vector3.UP * 0.05, south, 0.1, 2.1, FRAME, 0.06, 0.24)
	_arch(kit, face + Vector3.UP * 2.55, south, along, 2.2, 1.5, FRAME, 0.16)
	_sash(kit, face + Vector3.UP * 5.0, south, 1.9)
	_dentils(kit, face + Vector3.UP * 7.85, south, along, 7)
	_plate(kit, face + Vector3.UP * 8.35, south, 3.6, 0.85, STONE, 0.1, 0.1)
	var letter_x := -1.53
	for bar: float in [0.26, 0.34, 0.3, 0.38, 0.3, 0.34, 0.3]:
		_plate(kit, face + Vector3.UP * 8.57 + along * (letter_x + bar * 0.5) + south * 0.1, south,
				bar, 0.42, FRAME, 0.04, 0.02)
		letter_x += bar + 0.14
	_arch(kit, face + Vector3.UP * 10.0, south, along, 1.7, 0.85, STONE)
	for degree: float in [30.0, 60.0, 120.0, 150.0]:
		var a := deg_to_rad(degree)
		kit.beam(face + Vector3.UP * 10.0 + south * 0.13,
				face + along * (cos(a) * 0.85) + Vector3.UP * (10.0 + sin(a) * 0.85) + south * 0.13,
				0.07, BRICK)
	## The walk to the door, the flagpole and its plain three-band flag.
	kit.box(Vector3(BAY_X, 0.0, 3.5), Vector3(3.0, 0.15, 7.0), PAVING)
	kit.box(Vector3(BAY_X, 0.0, 7.3), Vector3(3.6, 0.07, 0.6), PAVING)
	kit.beam(Vector3(27.9, 0.0, 3.5), Vector3(27.9, 9.0, 3.5), 0.08, POLE)
	for band: Array in [[8.4, FLAG_RED], [8.1, FLAG_WHITE], [7.8, FLAG_BLUE]]:
		kit.panel(Vector3(27.95, band[0], 3.5), Vector3(1.5, 0.0, 0.0), Vector3(0.0, 0.3, 0.0),
				Vector3(0.0, 0.0, 0.05), band[1])
	## The press hall's big multi-pane windows: two on each side, three at the back.
	for at: Array in [[W + 2.8, 1.2, -FRONT_D - 4.5, Vector3.RIGHT], [W + 2.8, 1.2, -FRONT_D - 14.5, Vector3.RIGHT],
			[-0.6, 1.2, -FRONT_D - 4.5, Vector3.LEFT], [-0.6, 1.2, -FRONT_D - 14.5, Vector3.LEFT],
			[6.0, 1.2, -FRONT_D - HALL_D, Vector3.FORWARD], [15.35, 1.2, -FRONT_D - HALL_D, Vector3.FORWARD],
			[24.7, 1.2, -FRONT_D - HALL_D, Vector3.FORWARD]]:
		var out: Vector3 = at[3]
		var foot: Vector3 = Vector3(at[0], at[1], at[2])
		var across := Vector3(0.0, 0.0, 1.0) if out.x != 0.0 else Vector3(1.0, 0.0, 0.0)
		_plate(kit, foot, out, 3.0, 2.2, GLASS, 0.08, 0.05)
		for side: float in [-0.75, 0.75]:
			_plate(kit, foot + across * side, out, 0.1, 2.2, STONE, 0.06, 0.09)
		_plate(kit, foot + Vector3.UP * 1.05, out, 3.0, 0.1, STONE, 0.06, 0.09)
	## The chimney at the east end of the press hall, with a corbelled crown.
	kit.box(Vector3(30.4, 0.0, -30.0), Vector3(1.5, HEIGHT - 0.75, 1.5), CHIMNEY)
	kit.box(Vector3(30.4, HEIGHT - 0.75, -30.0), Vector3(1.8, 0.35, 1.8), CHIMNEY.darkened(0.12))
	kit.box(Vector3(30.4, HEIGHT - 0.4, -30.0), Vector3(1.9, 0.4, 1.9), COPING)
	kit.crumb(Vector3(6.0, PARAPET, -11.25))
