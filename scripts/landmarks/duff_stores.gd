extends RefCounted
## The two big stores on the east side of South Duff Avenue, and the tall pole
## signs down the avenue. Both stores front WEST onto their lots; their real
## outlines come straight from OSM ways 98658314 and 186655755.
##
## Sources. Plans: the OSM outlines, in game metres (the survey's transform).
## Roof colours and where the rooftop plant stands are read off a TRUE-scale
## aerial (square metres on both axes; the OSM outlines sit on both buildings
## there): white membrane roofs, the smaller store's brown-stained, small
## units round the roofs' edges and none in the smaller store's middle. The
## larger store's west face comes from one photograph: a tan wall under a wide
## coloured band, a pale strip above it, a glazed entrance under a flat
## canopy, tall dark light poles and blue cube cart signs by the doors. The
## smaller store's west front comes from another photograph, of its pickup
## entrance: grey precast on a darker base, a RED block over the entrance
## rising past the roof line, a thin silver canopy along the walkway, and a
## beige north wing under a red strip; it has no band. The aerial shows both
## stores' door aprons about where the doors stand here.
##
## Legal: no business name, logo, bullseye or sunburst is drawn anywhere. The
## larger store's band and the smaller store's red block carry the plain word
## STORE in the town's block letters, one door carries GARDEN, and every
## other pole sign is blank but for a white bar.
##
## Estimates: eaves 10 m and 11 m, the plant's sizes and heights, the exact
## places of the doors along their west faces, the canopy depths, the pole
## signs' places and their height. Every mast, pole and cart sign stands in a
## mapped lot on a stall line or in an aisle of the lot's own 2.6 x 12.5 m
## grid, or on the apron between a lot and its store, so no parked car can
## share its ground; all of them are visual only, so the dressed stalls stay
## as the data lays them.

const NAME := "DuffStores"
const AT := Vector2(3560.0, 560.0) ## Inside the larger store's map tile.
const REPLACES: Array[String] = ["way/98658314", "way/186655755"]
const HEIGHT := 19.2 ## The two store signs' caps, the tallest things here.

## The smaller store, north: OSM way 98658314, from its north-west corner.
const NORTH_RING: Array[Vector2] = [
	Vector2(3539.5, 308.0), Vector2(3635.7, 307.8), Vector2(3635.8, 400.4),
	Vector2(3624.4, 400.4), Vector2(3624.4, 409.0), Vector2(3619.8, 409.0),
	Vector2(3619.8, 429.2), Vector2(3530.1, 429.3), Vector2(3530.1, 423.4),
	Vector2(3528.1, 423.4), Vector2(3528.1, 399.8), Vector2(3530.3, 399.8),
	Vector2(3530.3, 393.0), Vector2(3533.7, 393.0), Vector2(3533.6, 378.2),
	Vector2(3535.6, 378.2), Vector2(3535.5, 347.3), Vector2(3539.6, 347.3),
]
## The larger store, south: OSM way 186655755, from its north-west corner.
const SOUTH_RING: Array[Vector2] = [
	Vector2(3512.6, 649.9), Vector2(3634.2, 650.0), Vector2(3634.2, 665.1),
	Vector2(3622.9, 665.1), Vector2(3622.9, 728.0), Vector2(3639.8, 728.0),
	Vector2(3639.8, 772.2), Vector2(3623.1, 772.1), Vector2(3623.1, 814.4),
	Vector2(3614.4, 823.7), Vector2(3598.7, 823.7), Vector2(3598.7, 834.5),
	Vector2(3566.3, 834.5), Vector2(3566.3, 828.9), Vector2(3518.5, 828.9),
	Vector2(3518.5, 814.0), Vector2(3509.7, 814.0), Vector2(3509.8, 775.0),
	Vector2(3518.5, 775.0), Vector2(3518.5, 733.7), Vector2(3510.9, 733.7),
	Vector2(3510.9, 703.0), Vector2(3527.2, 703.1), Vector2(3527.2, 667.1),
	Vector2(3512.6, 667.1),
]
## The concrete aprons between each store's west face and its lot: the doors
## open onto pavement, not lawn. Each ring is the store's own west outline
## closed along the mapped lot's boundary, which the lot's asphalt is painted
## to; the two flats abut at one level and never overlap. No tree stands in
## either strip. The widths (6 to 24 m) are what the mapping leaves.
const NORTH_APRON: Array[Vector2] = [
	Vector2(3539.5, 308.0), Vector2(3539.6, 347.3), Vector2(3535.5, 347.3),
	Vector2(3535.6, 378.2), Vector2(3533.6, 378.2), Vector2(3533.7, 393.0),
	Vector2(3530.3, 393.0), Vector2(3530.3, 399.8), Vector2(3528.1, 399.8),
	Vector2(3528.1, 423.4), Vector2(3530.1, 423.4), Vector2(3530.1, 429.3),
	Vector2(3518.04, 431.69), Vector2(3517.95, 384.3), Vector2(3519.77, 374.84),
	Vector2(3519.56, 361.1), Vector2(3522.24, 352.85), Vector2(3522.18, 347.4),
	Vector2(3524.75, 347.37), Vector2(3524.82, 327.36), Vector2(3527.52, 327.34),
	Vector2(3527.28, 308.75),
]
const SOUTH_APRON: Array[Vector2] = [
	Vector2(3512.6, 649.9), Vector2(3512.6, 667.1), Vector2(3527.2, 667.1),
	Vector2(3527.2, 703.1), Vector2(3510.9, 703.0), Vector2(3510.9, 733.7),
	Vector2(3518.5, 733.7), Vector2(3518.5, 775.0), Vector2(3509.8, 775.0),
	Vector2(3509.7, 814.0), Vector2(3518.5, 814.0), Vector2(3518.5, 828.9),
	Vector2(3503.04, 828.9), Vector2(3503.45, 649.9),
]

const NORTH_EAVE := 10.0
const SOUTH_EAVE := 11.0
## The dark canopy strips along the west edges of both roofs (aerial): the
## lower roof over the front walkways, painted 2 cm above the membrane. Each
## is the store's own outline cut at its strip's east boundary; the smaller
## store's mapped outline leaves its north half out (the lower roof there
## stands beyond the outline, and is not drawn).
const NORTH_STRIP: Array[Vector2] = [
	Vector2(3538.0, 429.29), Vector2(3530.1, 429.3), Vector2(3530.1, 423.4),
	Vector2(3528.1, 423.4), Vector2(3528.1, 399.8), Vector2(3530.3, 399.8),
	Vector2(3530.3, 393.0), Vector2(3533.7, 393.0), Vector2(3533.6, 378.2),
	Vector2(3535.6, 378.2), Vector2(3535.5, 347.3), Vector2(3538.0, 347.3),
]
const SOUTH_STRIP: Array[Vector2] = [
	Vector2(3512.6, 649.9), Vector2(3535.0, 649.92), Vector2(3535.0, 828.9),
	Vector2(3518.5, 828.9), Vector2(3518.5, 814.0), Vector2(3509.7, 814.0),
	Vector2(3509.8, 775.0), Vector2(3518.5, 775.0), Vector2(3518.5, 733.7),
	Vector2(3510.9, 733.7), Vector2(3510.9, 703.0), Vector2(3527.2, 703.1),
	Vector2(3527.2, 667.1), Vector2(3512.6, 667.1),
]
const PARAPET := 0.9 ## The pale lip's height round each roof.
const COPING := 0.5 ## ... and its width, half on the wall and half on the roof.
const BAND := 0.3 ## How far the coloured band stands off its wall.
const LETTER_STANDOFF := 0.08
const NORTH_BASE_H := 3.2 ## How high the smaller store's darker base course runs.
const WALK_CANOPY_Y := 4.9 ## The smaller store's walkway canopy, at its underside.
const NORTH_WALK_REACH := 5.0 ## How far that canopy reaches over the walkway.
const TOWER_RISE := 3.5 ## How far the red block rises past the smaller store's eave.
const TOWER_DEPTH := 2.5 ## ... and how deep it sits into the wall it stands on.

const NORTH_WALL := Color("#A7A9AA") ## Grey precast panels (the photograph).
const NORTH_BASE := Color("#7D7F81") ## The darker base course of the same wall.
const NORTH_RED := Color("#C31432") ## The entrance block, and the north wing's strip.
const NORTH_BEIGE := Color("#D6CFC0") ## The north wing (the photograph).
const NORTH_ROOF := Color("#DCD4C5") ## White membrane, brown-stained (aerial).
const WALK_CANOPY := Color("#C9CBCD") ## The thin silver canopy along the walkway.
const SOUTH_WALL := Color("#CFC3A8") ## Tan brick (the photograph, overcast).
const SOUTH_BAND := Color("#2F6FA8") ## The wide blue band.
const SOUTH_ROOF := Color("#E5E5E0") ## White membrane roof (aerial).
const SOUTH_CANOPY := Color("#EDE9DE")
const CREAM := Color("#E6DFD0") ## Both parapet strips.
const UNIT := Color("#B5B6B4") ## Rooftop plant.
const CANOPY_ROOF := Color("#6E7173") ## The dark west strips of the roofs (aerial).
const GLASS := Color("#24303A")
const MULLION := Color("#D8D8D2")
const WHITE := Color("#F2F1EC")
const POLE := Color("#B9BCBE") ## Galvanised grey: sign masts and cart-sign posts.
const FACE_NORTH := NORTH_RED ## The smaller store's sign face.
const FACE_SOUTH := Color("#1F3F6E") ## The larger store's.
const DARK_FRAME := Color("#3A3C3E") ## The smaller store's door frames (the photograph).
const LAMP := Color("#2B2D30") ## The lot light poles.
const CUBE := Color("#2F6FA8") ## The cart signs.
const APRON := Color("#A8A59D") ## Concrete, lighter than the lots' asphalt.
const FLAT := 0.03 ## The lots' own flat level (`AmesWorld.LOT_FLAT_Y`), which the aprons abut.

## Pole signs down the avenue: `[x, z, face, mast, width, height, word]`.
## The two store signs stand in their own lots by the road; the rest are blank
## faces in mapped lots either side of Duff, 14 m or more off the nearest
## street's edge.
const PYLONS: Array = [
	[3335.12, 380.25, FACE_NORTH, 13.0, 9.0, 6.0, "STORE"], ## The smaller store's.
	[3322.45, 751.44, FACE_SOUTH, 13.0, 9.0, 6.0, "STORE"], ## The larger store's.
	[3363.8, 149.1, FACE_SOUTH, 13.0, 6.0, 5.0, ""],
	[3266.9, 227.2, FACE_NORTH, 13.0, 6.0, 5.0, ""],
	[3266.3, 327.6, FACE_SOUTH, 13.0, 6.0, 5.0, ""],
	[3317.2, 478.7, FACE_NORTH, 13.0, 6.0, 5.0, ""],
	[3317.6, 565.2, FACE_SOUTH, 13.0, 6.0, 5.0, ""],
	[3255.9, 800.5, FACE_NORTH, 13.0, 6.0, 5.0, ""],
	[3378.7, 897.4, FACE_SOUTH, 13.0, 6.0, 5.0, ""],
	[3202.6, 1057.5, FACE_NORTH, 13.0, 6.0, 5.0, ""],
]

## Lot light poles on the stall lines of the two lots, and the cart signs on
## the larger store's apron, clear of both canopies.
const LIGHTS: Array[Vector2] = [
	Vector2(3524.92, 361.5), Vector2(3511.92, 374.0), Vector2(3498.92, 399.0),
	Vector2(3485.92, 336.5), Vector2(3501.85, 745.19), Vector2(3499.25, 782.69),
	Vector2(3486.25, 707.69), Vector2(3473.25, 770.19), Vector2(3460.25, 732.69),
]
const CARTS: Array[Vector2] = [
	Vector2(3505.0, 776.5), Vector2(3505.0, 812.5), Vector2(3506.5, 709.5),
	Vector2(3506.5, 727.0),
]


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	kit.patch(_packed(NORTH_APRON), FLAT, APRON)
	kit.patch(_packed(SOUTH_APRON), FLAT, APRON)
	_shell(kit, NORTH_RING, NORTH_EAVE, NORTH_WALL, NORTH_ROOF)
	_shell(kit, SOUTH_RING, SOUTH_EAVE, SOUTH_WALL, SOUTH_ROOF)
	_band(kit, SOUTH_RING, SOUTH_BAND, 6.0, 10.5)
	kit.patch(_packed(NORTH_STRIP), NORTH_EAVE + 0.02, CANOPY_ROOF)
	kit.patch(_packed(SOUTH_STRIP), SOUTH_EAVE + 0.02, CANOPY_ROOF)
	## The smaller store's front, off the photograph: the pickup doors on the
	## widest step of its west face, under the walkway canopy and the red
	## block that carries the word.
	_north_front(kit)
	_entrance(kit, 3535.5, 362.7, 20.0, WALK_CANOPY_Y - 0.4, WALK_CANOPY, 0.0, DARK_FRAME)
	## The larger store's front: the main doors under a white canopy on its
	## long south bay, the garden door north of it.
	_entrance(kit, 3509.7, 794.5, 30.0, 5.2, SOUTH_CANOPY, 5.0)
	_entrance(kit, 3510.9, 718.3, 12.0, 4.2, SOUTH_CANOPY, 3.0)
	_letters(kit, "STORE", 3518.5, 7.5, 754.3, 3.0)
	_letters(kit, "GARDEN", 3510.9, 7.6, 718.3, 1.3)
	_plant(kit, [
		[3550.0, 319.5, 3.5, 2.0, 3.0], [3556.0, 318.0, 3.0, 1.8, 2.5],
		[3562.0, 319.0, 4.0, 1.8, 3.0], [3589.0, 320.0, 3.0, 1.8, 2.5],
		[3606.0, 318.7, 3.0, 1.8, 2.5], [3610.0, 318.2, 2.5, 1.5, 2.0],
		[3547.0, 330.5, 3.5, 2.0, 3.0], [3545.0, 341.0, 3.0, 1.8, 3.0],
		[3545.0, 348.0, 3.0, 1.8, 3.0], [3544.5, 355.0, 3.0, 1.8, 3.0],
		[3544.5, 361.0, 3.0, 1.8, 3.0], [3549.5, 365.0, 3.5, 2.0, 3.0],
		[3546.0, 369.5, 3.0, 1.8, 2.5], [3538.0, 372.0, 3.0, 1.8, 2.5],
		[3542.5, 386.5, 3.0, 1.8, 2.5], [3548.0, 386.5, 3.0, 1.8, 2.5],
		[3542.5, 391.0, 3.0, 1.8, 2.5], [3603.5, 342.5, 3.5, 2.0, 3.0],
		[3609.0, 344.5, 2.5, 1.5, 2.0], [3606.0, 349.0, 3.0, 1.8, 2.5],
		[3606.5, 362.0, 3.0, 1.8, 2.5], [3610.5, 363.0, 2.5, 1.5, 2.0],
		[3589.0, 365.5, 3.0, 1.8, 2.5], [3590.0, 391.0, 3.5, 2.0, 3.0],
		[3572.0, 391.5, 2.5, 1.5, 2.0],
	], NORTH_EAVE)
	_plant(kit, [
		[3554.0, 654.5, 7.0, 3.0, 6.0], [3530.5, 666.5, 4.0, 2.5, 3.5],
		[3568.0, 666.5, 4.5, 2.5, 4.0], [3585.5, 661.5, 4.5, 2.5, 4.0],
		[3552.5, 685.5, 4.0, 2.5, 3.5], [3534.5, 698.5, 3.5, 2.0, 4.0],
		[3556.5, 706.5, 3.5, 2.0, 4.0], [3569.5, 699.5, 3.5, 2.0, 4.0],
		[3583.0, 678.0, 4.0, 2.5, 4.0], [3585.5, 689.0, 4.0, 2.5, 4.0],
		[3594.0, 703.5, 4.0, 2.0, 4.0], [3593.0, 732.0, 3.5, 2.0, 4.0],
		[3583.5, 737.5, 4.0, 2.5, 4.0], [3522.0, 727.5, 4.0, 2.5, 4.0],
		[3523.0, 738.5, 3.5, 2.0, 4.0], [3554.0, 728.5, 5.0, 2.5, 4.5],
		[3534.0, 736.0, 4.0, 2.0, 4.0], [3584.0, 745.0, 5.5, 2.5, 4.0],
		[3523.0, 750.0, 4.0, 2.0, 4.0], [3527.5, 765.5, 8.0, 2.5, 4.0],
		[3538.5, 766.0, 7.0, 2.5, 4.5], [3548.0, 766.0, 7.0, 2.5, 4.5],
		[3580.5, 764.0, 8.5, 2.5, 4.0], [3569.0, 756.5, 6.0, 2.0, 3.5],
		[3580.5, 753.5, 8.0, 2.0, 3.5], [3522.0, 761.0, 4.0, 2.0, 3.5],
	], SOUTH_EAVE)
	_lot_lights(kit)
	_cart_signs(kit)
	for pylon: Array in PYLONS:
		_pylon(kit, Vector2(pylon[0], pylon[1]), pylon[2], pylon[3], pylon[4], pylon[5], pylon[6])
	kit.crumb(Vector3(3575.0, SOUTH_EAVE, 742.0))


static func _packed(points: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p)
	return out


## Every edge of `ring` that has one: its ends, midpoint, outward normal
## (settled against the outline), the yaw that lays a box along it, and its
## length — for the trims that follow the walls.
static func _edges(ring: Array[Vector2], outline: PackedVector2Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n := ring.size()
	for i: int in n:
		var a := ring[i]
		var b := ring[(i + 1) % n]
		var along := b - a
		if along.length() < 0.01:
			continue
		var mid := (a + b) * 0.5
		var normal := Vector2(along.y, -along.x).normalized()
		if Geometry2D.is_point_in_polygon(mid + normal * 0.05, outline):
			normal = -normal ## The other side is the street side.
		out.append({"a": a, "b": b, "mid": mid, "out": normal,
				"turn": rad_to_deg(atan2(-along.y, along.x)), "length": along.length()})
	return out


## One store: its real outline as a plain-walled block with a flat roof and
## the pale coping following every edge. Each coping bar runs its own width
## past both ends: at an outer corner the two bars then close the mitre, and
## at a step the run lies over the roof.
static func _shell(kit: LandmarkKit, ring: Array[Vector2], eave: float, wall: Color,
		roof: Color) -> void:
	var outline := _packed(ring)
	kit.extrude(Vector3.ZERO, outline, eave, wall, roof)
	for edge: Dictionary in _edges(ring, outline):
		var mid: Vector2 = edge["mid"]
		kit.box(Vector3(mid.x, eave, mid.y),
				Vector3(float(edge["length"]) + 2.0 * COPING, PARAPET, COPING), CREAM,
				float(edge["turn"]), false)


## The coloured band, `band_lo` to `band_hi` up the wall, following every
## edge. Each bar runs its own thickness past both ends: at an outer corner
## the two bars then close the mitre, and at a step the run lies inside the
## wall.
static func _band(kit: LandmarkKit, ring: Array[Vector2], band: Color, band_lo: float,
		band_hi: float) -> void:
	for edge: Dictionary in _edges(ring, _packed(ring)):
		var mid: Vector2 = edge["mid"]
		var normal: Vector2 = edge["out"]
		kit.box(Vector3(mid.x + normal.x * BAND * 0.5, band_lo, mid.y + normal.y * BAND * 0.5),
				Vector3(float(edge["length"]) + 2.0 * BAND, band_hi - band_lo, BAND), band,
				float(edge["turn"]), false)


## The smaller store's west front, off the photograph: the darker base course
## and the thin silver walkway canopy along every west-facing edge and the
## return between them, so the canopy keeps its reach across the steps; the
## north wing is beige under a red strip instead. Over the pickup doors'
## bay, the red block runs from the canopy up past the roof line and carries
## the word. None of it is solid: a car may park at the wall, and the bird
## lands on the roof the outline gives.
static func _north_front(kit: LandmarkKit) -> void:
	for edge: Dictionary in _edges(NORTH_RING, _packed(NORTH_RING)):
		var mid: Vector2 = edge["mid"]
		var normal: Vector2 = edge["out"]
		var turn := float(edge["turn"])
		var length := float(edge["length"])
		var faces_west := normal.x < -0.5
		## An east-west return of the west front: it lies west of the store's
		## middle and is neither the north nor the south wall.
		var is_return := absf(normal.y) > 0.5 \
				and maxf((edge["a"] as Vector2).x, (edge["b"] as Vector2).x) < 3545.0
		if not (faces_west or is_return):
			continue
		var wing := mid.x > 3539.0 ## The beige north wing.
		if faces_west:
			kit.box(Vector3(mid.x + normal.x * 0.04, 0.0, mid.y + normal.y * 0.04),
					Vector3(length, NORTH_EAVE if wing else NORTH_BASE_H, 0.08),
					NORTH_BEIGE if wing else NORTH_BASE, turn, false)
		var strip := WALK_CANOPY if mid.x < 3539.0 else NORTH_RED
		kit.box(Vector3(mid.x + normal.x * NORTH_WALK_REACH * 0.5, WALK_CANOPY_Y,
				mid.y + normal.y * NORTH_WALK_REACH * 0.5),
				Vector3(length, 0.12, NORTH_WALK_REACH), strip, turn, false)
		if faces_west:
			kit.box(Vector3(mid.x + normal.x * (NORTH_WALK_REACH - 0.1), WALK_CANOPY_Y - 0.45,
					mid.y + normal.y * (NORTH_WALK_REACH - 0.1)),
					Vector3(length, 0.6, 0.2), strip, turn, false)
	var face_x := 3535.5 - 0.3 ## The red block stands a little proud of the wall.
	kit.box(Vector3(face_x + TOWER_DEPTH * 0.5, WALK_CANOPY_Y + 0.12, 362.75),
			Vector3(TOWER_DEPTH, NORTH_EAVE + TOWER_RISE - WALK_CANOPY_Y - 0.12, 31.5),
			NORTH_RED, 0.0, false)
	BlockLetters.write(kit, "STORE", Vector3(face_x, 9.0, 362.75), Vector3(0, 0, 1),
			Vector3.UP, 2.6, WHITE, LETTER_STANDOFF)


## A word in block letters, centred at (`wall_x`, `y`, `zc`) on a west face:
## the letters stand `LETTER_STANDOFF` off the band, which is `BAND` proud of
## the wall at `wall_x`.
static func _letters(kit: LandmarkKit, word: String, wall_x: float, y: float, zc: float,
		height: float) -> void:
	BlockLetters.write(kit, word, Vector3(wall_x - BAND, y, zc), Vector3(0, 0, 1),
			Vector3.UP, height, WHITE, LETTER_STANDOFF)


## The rooftop plant: pale boxes on the roof, solid, so the bird can land on
## them. `[x, z, width, height, depth]`.
static func _plant(kit: LandmarkKit, units: Array, eave: float) -> void:
	for u: Array in units:
		kit.box(Vector3(u[0], eave, u[1]), Vector3(u[2], u[3], u[4]), UNIT)
		kit.box(Vector3(u[0], eave + u[3], u[1]), Vector3(u[2] + 0.3, 0.25, u[4] + 0.3),
				UNIT.darkened(0.2), 0.0, false)


## A glazed entrance set into a west face at `x`: a run of dark glass between
## `frame` mullions, and, where `reach` is above zero, a flat canopy
## cantilevered that far out over the lot. Nothing reaches the ground beside
## the glass, so a car may park at the wall.
static func _entrance(kit: LandmarkKit, x: float, zc: float, width: float, height: float,
		canopy: Color, reach: float, frame: Color = MULLION) -> void:
	kit.box(Vector3(x - 0.05, 0.0, zc), Vector3(0.1, height, width), GLASS, 0.0, false)
	kit.box(Vector3(x - 0.12, 0.0, zc), Vector3(0.12, 0.35, width), frame.darkened(0.3), 0.0, false)
	kit.box(Vector3(x - 0.12, height - 0.3, zc), Vector3(0.12, 0.3, width), frame, 0.0, false)
	var bays := maxi(int(width / 3.5), 1)
	for i: int in bays + 1:
		var z := zc - width * 0.5 + width * i / float(bays)
		kit.box(Vector3(x - 0.12, 0.0, z), Vector3(0.12, height, 0.14), frame, 0.0, false)
	if reach <= 0.0:
		return ## The canopy is the front's own, drawn along its whole walkway.
	kit.box(Vector3(x - reach * 0.5, height + 0.4, zc), Vector3(reach, 0.35, width + 2.0),
			canopy, 0.0, false)
	kit.box(Vector3(x - reach + 0.15, height + 0.15, zc), Vector3(0.3, 0.85, width + 2.0),
			canopy, 0.0, false)


## Tall dark light poles in the two lots, with two lamp heads each. Visual only.
static func _lot_lights(kit: LandmarkKit) -> void:
	for at: Vector2 in LIGHTS:
		kit.box(Vector3(at.x, 0.0, at.y), Vector3(0.3, 12.0, 0.3), LAMP, 0.0, false)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(at.x + side * 1.0, 11.9, at.y), Vector3(2.2, 0.12, 0.14), LAMP, 0.0, false)
			kit.box(Vector3(at.x + side * 1.9, 11.7, at.y), Vector3(0.9, 0.3, 0.5), LAMP, 0.0, false)


## A blue cube on a short post by a door: the lot's cart signs. Visual only.
static func _cart_signs(kit: LandmarkKit) -> void:
	for at: Vector2 in CARTS:
		kit.box(Vector3(at.x, 0.0, at.y), Vector3(0.2, 1.8, 0.2), POLE, 0.0, false)
		kit.box(Vector3(at.x, 1.8, at.y), Vector3(1.0, 1.0, 1.0), CUBE, 0.0, false)


## A pole sign: a grey mast, a double-faced box with a white bar across each
## face, and where a word is given, the word in block letters on both faces.
## `pole` is the mast's height, `w` and `h` the box.
static func _pylon(kit: LandmarkKit, at: Vector2, face: Color, pole: float, w: float, h: float,
		word: String) -> void:
	kit.box(Vector3(at.x, 0.0, at.y), Vector3(0.8, 0.8, 0.8), POLE.darkened(0.2), 0.0, false)
	kit.box(Vector3(at.x, 0.8, at.y), Vector3(0.45, pole - 0.8, 0.45), POLE, 0.0, false)
	kit.box(Vector3(at.x, pole, at.y), Vector3(w, h, 0.6), face, 0.0, false)
	kit.box(Vector3(at.x, pole + h, at.y), Vector3(w + 0.2, 0.2, 0.8), POLE.darkened(0.2), 0.0, false)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(at.x, pole + 0.6, at.y + side * 0.31), Vector3(w - 1.0, h * 0.16, 0.04),
				WHITE, 0.0, false)
		if word != "":
			BlockLetters.write(kit, word, Vector3(at.x, pole + h * 0.6, at.y + side * 0.24),
					Vector3(side, 0, 0), Vector3.UP, 1.5, WHITE, LETTER_STANDOFF)
