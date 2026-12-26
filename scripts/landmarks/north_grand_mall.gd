extends RefCounted
## North Grand Mall (1974, its north end rebuilt about 2008): a long T of
## mid-grey roof on a pale apron, the white lower roofs at its north-west
## corner and south-west vestibule, and the detached grey box to the east.
##
## Sources. Plans: OSM ways 237254809 (the mall) and 258839612 (the east box),
## both checked against a registered USGS aerial, which also gave the roof
## colours and the split between the grey and white roofs. Looks: photographs
## taken 2008 to 2013 of the west face (the two white pipe pylons over a dark
## glass band, red-brown brick towers with pale panels, a maroon canopy over a
## lower brick wing, a tan wall with a maroon hip canopy), of the Grand Avenue
## face (a pale wall between two dark brick towers) and of the anchor wall
## (precast panels over tan brick with a navy stripe).
##
## Estimates: the heights (the pylons 19 m, the rest read off the photographs
## against them), where along the west face the pylons, towers and glass bands
## stand (the aerial at 0.2 m cannot show them), the east face's two dark
## towers, and the apron outline, which keeps a metre or more off every street,
## building and mapped parking lot in the pack. No name is written anywhere;
## the pylon boards are blank. The pigeons-on-the-pylon idea is left out.

const NAME := "NorthGrandMall"
const AT := Vector2(2280.4, -2954.6)
const REPLACES: Array[String] = ["way/237254809", "way/258839612"]
const HEIGHT := 19.0

const ROOF := Color("#8E9094") ## The mid-grey T roof (the spine and the west strip).
const ROOF_NORTH := Color("#85878D") ## The north box's roof, one tone darker, so the T's bar reads.
const ROOF_WHITE := Color("#D9D7D1") ## The lower white roofs at the north-west.
const ROOF_VESTIBULE := Color("#E6E5E1") ## The south-west vestibule and the canopies.
const TAN := Color("#B5AE9D") ## Precast wall panels.
const PALE := Color("#C9C8C3") ## The paler blank walls of the north box.
const PANEL := Color("#CFCEC9") ## The anchor's precast panels.
const BRICK_TAN := Color("#C9B992") ## Tan brick below the anchor's stripe.
const NAVY := Color("#24386A")
const BRICK := Color("#82493D") ## Red-brown brick towers.
const BRICK_DARK := Color("#5A4038") ## The dark brick towers on the east face.
const BRICK_WING := Color("#6A3E34")
const PANEL_PALE := Color("#CFCEC9") ## The towers' inset panels.
const MAROON := Color("#5C3436")
const POST := Color("#3A2E2A")
const GLASS := Color("#1C2228")
const MULLION := Color("#D8D8D2")
const FASCIA := Color("#141414")
const WHITE := Color("#F2F1EC") ## The pylons.
const ASPHALT := Color("#B5B3AD") ## The lots read pale in the aerial.
const LINE := Color("#E8E8E2")
const POLE := Color("#B9BCBE")
const LAMP := Color("#6B6F72")
const BOX_ROOF := Color("#9A98A2") ## The east box's lighter roof.
const BOX_WALL := Color("#D4D1C9")
const SKYLIGHT := Color("#E8E8E4")
const UNIT := Color("#B5B6B4") ## Rooftop plant.

## Stall rows: the wall side they back onto, that wall's x or z, and the run
## along it. One 5 m line every 2.75 m, as the town's dressed lots paint them.
const STALL_ROWS: Array = [
	["n", -3091.0, 2265.0, 2336.0], ## Along the north box's north wall.
	["n", -3091.0, 2232.0, 2247.0], ## Along the north-west box's north wall.
	["w", 2223.2, -2988.0, -2913.0], ## Along the anchor wall.
	["e", 2337.2, -3085.0, -3041.0], ## Along the north box's east wall.
	["e", 2333.0, -2940.0, -2818.0], ## Along the spine's east wall, south of the drive.
	["s", -2813.0, 2226.0, 2251.0], ## Along the vestibule's south wall.
	["w", 2224.0, -2840.0, -2818.0], ## In front of the vestibule's glass.
]


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_asphalt(kit)
	## The roof plan: grey where the aerial is grey, white where it is white.
	_mass(kit, 2231.0, -3091.0, 2264.0, -3040.0, 9.0, 9.5, TAN, ROOF_WHITE) ## The north-west box.
	_mass(kit, 2248.5, -3102.5, 2258.6, -3091.0, 5.7, 6.0, TAN, ROOF_WHITE) ## Its north vestibule.
	_mass(kit, 2264.0, -3091.0, 2337.2, -3032.0, 9.4, 10.0, PALE, ROOF_NORTH) ## The north box: the T's bar.
	_mass(kit, 2237.0, -3040.0, 2252.0, -3004.0, 5.3, 5.6, BRICK_WING, ROOF_WHITE) ## The brick wing.
	_mass(kit, 2252.0, -3032.0, 2333.0, -2814.5, 8.4, 9.0, TAN, ROOF) ## The spine.
	_mass(kit, 2223.2, -2990.0, 2252.0, -2911.0, 7.8, 8.4, PANEL, ROOF) ## The west strip.
	_mass(kit, 2224.0, -2866.0, 2253.0, -2813.0, 7.5, 8.0, TAN, ROOF_VESTIBULE) ## The vestibule.
	_mass(kit, 2268.3, -2814.5, 2306.2, -2806.7, 7.6, 8.0, TAN, ROOF) ## The south tail.
	_mass(kit, 2365.0, -2920.0, 2397.0, -2888.5, 7.6, 8.2, BOX_WALL, BOX_ROOF) ## The east box.
	_west_face(kit)
	_anchor_wall(kit)
	_east_face(kit)
	_east_box(kit)
	_rooftops(kit)
	kit.crumb(Vector3(2292.0, 9.0, -2925.0))


## The main entrance side, north to south: a brick tower, ribbed wall, a
## pylon, the glass band under a dark fascia with its bollards, the second
## pylon, ribbed wall and the tall brick tower, then the maroon canopy over
## the brick wing. The vestibule at the south-west end takes the mall's other
## entrance: a maroon hip canopy on posts, glass, and a twin-lamp pole.
static func _west_face(kit: LandmarkKit) -> void:
	_tower(kit, 2228.5, -3090.0, 2234.5, -3083.0, 11.5)
	_ribs(kit, 2231.0, -3082.6, -3078.2, 0.3, 8.7)
	_pylon(kit, Vector2(2224.5, -3080.5))
	_storefront(kit, "w", 2231.0, -3077.0, -3052.0)
	_ribs(kit, 2231.0, -3051.6, -3041.6, 0.3, 8.7)
	_pylon(kit, Vector2(2224.5, -3049.5))
	for i: int in 5:
		kit.box(Vector3(2229.3, 0.0, -3074.0 + 5.5 * i), Vector3(0.3, 1.1, 0.3), WHITE)
	_tower(kit, 2228.0, -3041.0, 2237.0, -3029.0, 13.0)
	_stripe(kit, "w", 2228.0, -3036.5, -3033.5, 0.0, 3.0, GLASS)
	## The lower brick wing: a maroon canopy on slim posts over big dark windows.
	kit.box(Vector3(2235.5, 4.0, -3017.5), Vector3(3.0, 0.35, 23.0), MAROON)
	for i: int in 6:
		kit.box(Vector3(2234.3, 0.0, -3027.0 + 3.8 * i), Vector3(0.25, 4.0, 0.25), POST)
	for i: int in 4:
		_stripe(kit, "w", 2237.0, -3026.0 + 5.0 * i, -3022.5 + 5.0 * i, 0.8, 3.2, GLASS)
	_storefront(kit, "n", -3102.5, 2250.0, 2257.0, 3.2) ## The north vestibule's glass.
	## The recess by the south entrance court: doors under a flat white portico.
	_stripe(kit, "w", 2252.0, -2898.0, -2872.0, 0.0, 3.8, GLASS)
	kit.box(Vector3(2246.5, 4.3, -2887.0), Vector3(13.0, 0.3, 28.0), ROOF_VESTIBULE)
	for z: float in [-2898.0, -2876.0]:
		kit.box(Vector3(2241.0, 0.0, z), Vector3(0.3, 4.3, 0.3), POLE)
	## The south-west vestibule: the hip-canopy entrance at its north end, glass
	## south of it, a twin-lamp pole in front.
	_storefront(kit, "w", 2224.0, -2842.0, -2816.0)
	_stripe(kit, "w", 2224.0, -2858.0, -2846.0, 0.0, 3.6, GLASS)
	kit.hip(Vector3(2222.0, 4.4, -2852.0), Vector3(12.0, 1.5, 4.5), MAROON, 7.0, 90.0, 0.3)
	for z: float in [-2857.0, -2847.0]:
		kit.box(Vector3(2220.2, 0.0, z), Vector3(0.3, 4.4, 0.3), POST)
	_light_pole(kit, Vector3(2214.0, 0.0, -2832.0), 11.0)


## The anchor wall: precast panels with a joint every few metres over a navy
## stripe and tan brick, wrapping onto the north face by the entrance court.
static func _anchor_wall(kit: LandmarkKit) -> void:
	for face: Array in [["w", 2223.2, -2989.8, -2911.2], ["n", -2990.0, 2223.4, 2251.8]]:
		_stripe(kit, face[0], face[1], face[2], face[3], 0.0, 4.6, BRICK_TAN)
		_stripe(kit, face[0], face[1], face[2], face[3], 4.6, 5.2, NAVY)
	var z := -2986.4
	while z < -2913.0:
		_stripe(kit, "w", 2223.2, z - 0.05, z + 0.05, 5.2, 7.8, TAN.darkened(0.22), 0.09)
		z += 3.6


## The Grand Avenue side: two dark brick towers on the north box, a white
## arcade along the spine with shops behind it, and the east entrance.
static func _east_face(kit: LandmarkKit) -> void:
	for span: Array in [[-3086.0, -3079.0], [-3046.0, -3039.0]]:
		kit.box(Vector3(2338.7, 0.0, (span[0] + span[1]) * 0.5), Vector3(3.0, 12.0, span[1] - span[0]), BRICK_DARK)
		kit.box(Vector3(2338.7, 12.0, (span[0] + span[1]) * 0.5), Vector3(3.3, 0.3, span[1] - span[0] + 0.3), PALE)
	_storefront(kit, "e", 2333.0, -3024.0, -2981.0, 3.8)
	kit.box(Vector3(2335.15, 4.2, -3002.5), Vector3(4.3, 0.4, 47.0), ROOF_VESTIBULE)
	for i: int in 8:
		kit.box(Vector3(2336.8, 0.0, -3024.0 + 6.0 * i), Vector3(0.3, 4.2, 0.3), POLE)
	## The east entrance from the Grand Avenue drive: a low vestibule with glass.
	_mass(kit, 2333.0, -2956.0, 2335.5, -2940.0, 5.6, 6.2, TAN, ROOF)
	_storefront(kit, "e", 2335.5, -2952.0, -2944.0, 3.2)


## The detached box east of the mall: a lighter grey roof, a navy band and a
## white canopy along its north side.
static func _east_box(kit: LandmarkKit) -> void:
	_stripe(kit, "w", 2365.0, -2918.0, -2890.0, 3.2, 4.0, NAVY)
	_stripe(kit, "n", -2920.0, 2367.0, 2395.0, 3.2, 4.0, NAVY)
	_stripe(kit, "s", -2888.5, 2367.0, 2395.0, 3.2, 4.0, NAVY)
	_stripe(kit, "w", 2365.0, -2912.0, -2896.0, 0.0, 3.2, GLASS)
	kit.box(Vector3(2386.0, 4.3, -2922.75), Vector3(42.0, 0.3, 5.5), ROOF_VESTIBULE)
	for x: float in [2368.0, 2381.0, 2394.0, 2405.0]:
		kit.box(Vector3(x, 0.0, -2925.0), Vector3(0.3, 4.3, 0.3), POLE)


## Skylight strips and plant, the white flecks the aerial shows on the grey roof.
static func _rooftops(kit: LandmarkKit) -> void:
	for x: float in [2278.0, 2308.0]:
		for i: int in 17:
			_flat(kit, x - 0.8, x + 0.8, -3026.0 + 12.0 * i, -3021.0 + 12.0 * i, 9.03, SKYLIGHT)
	for i: int in 4:
		_flat(kit, 2299.2, 2300.8, -3082.0 + 10.0 * i, -3072.0 + 10.0 * i, 10.03, SKYLIGHT)
	for unit: Array in [[2286.0, 10.8, -3000.0], [2318.0, 10.6, -2960.0], [2270.0, 10.4, -2905.0],
			[2312.0, 10.8, -2870.0], [2290.0, 10.6, -2835.0]]:
		kit.box(Vector3(unit[0], 9.0 + (unit[1] - 9.0) * 0.5, unit[2]), Vector3(3.0, unit[1] - 9.0, 2.4), UNIT)


## The apron and its stall rows. The apron is the perimeter drives round the
## mall and its east entrance drive: clear of Ferndale Avenue, the mapped
## lots, Harbor Freight and Grand Avenue by a metre or more. The mall's own
## outline sits inside it and hides the middle.
static func _asphalt(kit: LandmarkKit) -> void:
	kit.patch(PackedVector2Array([Vector2(2212, -3101), Vector2(2350, -3101), Vector2(2350, -2964),
			Vector2(2427, -2964), Vector2(2427, -2946), Vector2(2350, -2946), Vector2(2350, -2802),
			Vector2(2333, -2802), Vector2(2333, -2809), Vector2(2253, -2809), Vector2(2253, -2803.7),
			Vector2(2209, -2803.7), Vector2(2209, -2948), Vector2(2212, -2948)]), 0.03, ASPHALT)
	for row: Array in STALL_ROWS:
		var u := float(row[2]) + 1.4
		while u <= float(row[3]):
			match row[0]:
				"n":
					_flat(kit, u - 0.06, u + 0.06, float(row[1]) - 5.5, float(row[1]) - 0.5, 0.06, LINE)
				"s":
					_flat(kit, u - 0.06, u + 0.06, float(row[1]) + 0.5, float(row[1]) + 5.5, 0.06, LINE)
				"w":
					_flat(kit, float(row[1]) - 5.5, float(row[1]) - 0.5, u - 0.06, u + 0.06, 0.06, LINE)
				"e":
					_flat(kit, float(row[1]) + 0.5, float(row[1]) + 5.5, u - 0.06, u + 0.06, 0.06, LINE)
			u += 2.75


## A flat-roofed block: the roof box shows as a parapet band above the wall
## box, which stands 6 cm proud of it. Only the roof box is solid.
static func _mass(kit: LandmarkKit, x0: float, z0: float, x1: float, z1: float,
		wall_h: float, top: float, wall: Color, roof: Color) -> void:
	kit.box(Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5), Vector3(x1 - x0, top, z1 - z0), roof)
	kit.box(Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5),
			Vector3(x1 - x0 + 0.12, wall_h, z1 - z0 + 0.12), wall, 0.0, false)


## A flat rectangle on the ground or a roof, lying at `y`.
static func _flat(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float, y: float,
		color: Color) -> void:
	kit.quad([Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1)],
			Vector3.UP * y, color)


## A stripe flat on a wall: `side` is the face it looks to, `plane` that face's
## x (w, e) or z (n, s), `u0..u1` runs along it and `y0..y1` up it. It stands
## 10 cm off the plane, clear of the 6 cm the wall boxes stand proud.
static func _stripe(kit: LandmarkKit, side: String, plane: float, u0: float, u1: float,
		y0: float, y1: float, color: Color, lift: float = 0.1) -> void:
	var corners: Array = []
	var off := Vector3.ZERO
	if side == "w" or side == "e": ## The plane is an x and the run goes along z.
		corners = [Vector3(plane, y0, u0), Vector3(plane, y0, u1),
				Vector3(plane, y1, u1), Vector3(plane, y1, u0)]
		off = Vector3(-lift if side == "w" else lift, 0.0, 0.0)
	else: ## The plane is a z and the run goes along x.
		corners = [Vector3(u0, y0, plane), Vector3(u1, y0, plane),
				Vector3(u1, y1, plane), Vector3(u0, y1, plane)]
		off = Vector3(0.0, 0.0, -lift if side == "n" else lift)
	kit.quad(corners, off, color)


## A shopfront: dark glass between white mullions, under a dark fascia.
static func _storefront(kit: LandmarkKit, side: String, plane: float, u0: float, u1: float,
		height: float = 4.0) -> void:
	_stripe(kit, side, plane, u0, u1, 0.0, height, GLASS)
	_stripe(kit, side, plane, u0, u1, height, height + 1.0, FASCIA)
	_stripe(kit, side, plane, u0, u1, height * 0.68, height * 0.68 + 0.1, MULLION, 0.14)
	var bays := int(floor((u1 - u0) / 3.2))
	for i: int in bays + 1:
		var u := u0 + (u1 - u0) * i / float(maxi(bays, 1))
		_stripe(kit, side, plane, u - 0.07, u + 0.07, 0.0, height, MULLION, 0.14)


## Vertical panel joints on a west-facing wall, every 0.6 m.
static func _ribs(kit: LandmarkKit, x: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var z := z0
	while z <= z1:
		_stripe(kit, "w", x, z - 0.05, z + 0.05, y0, y1, TAN.darkened(0.2), 0.09)
		z += 0.6


## A brick tower rising over the roofline, a pale panel set into its west face
## under a thin coping.
static func _tower(kit: LandmarkKit, x0: float, z0: float, x1: float, z1: float, height: float) -> void:
	kit.box(Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5), Vector3(x1 - x0, height, z1 - z0), BRICK)
	kit.box(Vector3((x0 + x1) * 0.5, height, (z0 + z1) * 0.5),
			Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), PANEL_PALE)
	_stripe(kit, "w", x0, z0 + 0.8, z1 - 0.8, 2.8, height - 1.1, PANEL_PALE)


## One white bundle-of-pipes pylon, 19 m tall: eight tubes from a planter, a
## square ring with flared trumpets at the crown, a blank board at 11 m and a
## cap at the top.
static func _pylon(kit: LandmarkKit, at: Vector2) -> void:
	var foot := Vector3(at.x, 0.0, at.y)
	kit.box(foot, Vector3(5.2, 0.6, 5.2), TAN)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kit.beam(foot + Vector3(sx * 1.9, 0.6, sz * 1.9), foot + Vector3(sx * 0.45, 18.4, sz * 0.45),
					0.38, WHITE)
			_trumpet(kit, foot + Vector3(sx * 1.6, 5.0, sz * 1.6), Vector3(sx, 0.0, sz).normalized())
	for sx: float in [-1.0, 1.0]: ## The mid tubes.
		kit.beam(foot + Vector3(sx * 1.9, 0.6, 0.0), foot + Vector3(sx * 0.45, 18.4, 0.0), 0.3, WHITE)
		kit.beam(foot + Vector3(0.0, 0.6, sx * 1.9), foot + Vector3(0.0, 18.4, sx * 0.45), 0.3, WHITE)
	for i: int in 4: ## The crown ring.
		var a := Vector3(1.9, 6.2, 1.9).rotated(Vector3.UP, TAU * i / 4.0)
		var b := Vector3(1.9, 6.2, 1.9).rotated(Vector3.UP, TAU * (i + 1) / 4.0)
		kit.beam(foot + a, foot + b, 0.24, WHITE)
	kit.box(foot + Vector3.UP * 10.15, Vector3(0.5, 1.7, 3.4), WHITE)
	for sz: float in [-1.0, 1.0]:
		kit.box(foot + Vector3(-0.4, 9.85, sz * 1.9), Vector3(0.3, 0.25, 0.4), LAMP)
	kit.box(foot + Vector3.UP * 18.4, Vector3(1.1, 0.6, 1.1), WHITE)


## A flared fin where a pylon's tube passes the crown.
static func _trumpet(kit: LandmarkKit, at: Vector3, out: Vector3) -> void:
	var side := Vector3(-out.z, 0.0, out.x)
	var bottom: Array = []
	var top: Array = []
	for c: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
		bottom.append(out * c[0] * 0.35 + side * c[1] * 0.35)
		top.append(Vector3.UP * 1.5 + out * (1.0 + c[0] * 0.45) + side * c[1] * 1.6)
	kit.hull(at, bottom, top, WHITE, WHITE, 0.0, false)


## A galvanised pole with two lamp heads.
static func _light_pole(kit: LandmarkKit, at: Vector3, height: float) -> void:
	kit.box(at + Vector3.UP * height * 0.5, Vector3(0.28, height, 0.28), POLE)
	for side: float in [-1.0, 1.0]:
		kit.beam(at + Vector3.UP * (height - 0.4), at + Vector3(side * 1.6, height + 0.25, 0.0), 0.14, POLE)
		kit.box(at + Vector3(side * 1.8, height + 0.35, 0.0), Vector3(0.9, 0.3, 0.5), LAMP)
