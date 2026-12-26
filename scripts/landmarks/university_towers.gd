extends RefCounted
## University Towers (1966), the ten-storey slab at the east end of Campustown:
## nine floors of pale concrete balcony bands over dark glazed balconies, in
## three sections per face separated by recessed full-height red-brown brick
## piers, under a dark tenth floor, a concrete penthouse and a mast.
##
## Plan: OSM way 247526947, 26.1 x 49.3 m, east face on Lynn Avenue. The
## outline's 1.0-1.5 m notches are the piers: the 2017 photograph (Iowa State
## Daily, January, taken from Geoffroy Hall) shows the east face as three band
## sections 8.6 : 23.2 : 8.8 m wide between two brick piers 4.3 m wide, exactly
## the notches, so the piers are modelled recessed and the bands stand on the
## outline. The plan stays the full rectangle OSM traces: its south face is
## continuous, and the listed floor area (127,930 sq ft over ten floors) is the
## whole rectangle, not a slab round a court.
## Height: ten floors of 2.9 m, measured off the 2017 photograph (bands every
## 37.7 px against 12.9 px per metre), each a 1.5 m band over a 1.4 m opening;
## so 29.0 m of floors and a 29.5 m parapet. The penthouse, mast and the dark
## glazing tone are estimates. Colours: the brick and band values are the
## audit's neutral-daylight estimates (the 2017 photograph is in shade).
## About 1,500 triangles: 108 band slabs and the core, the rest facades.

const NAME := "UniversityTowers"
const AT := Vector2(280.75, 85.8)
const REPLACES: Array[String] = ["way/247526947"]
const HEIGHT := 36.0 ## The mast's tip: parapet 29.5, penthouse 32.9.

const BRICK := Color("#8E4A38")
const BAND := Color("#DCDAD2")
const GLASS := Color("#2A2E33")
const TOP := Color("#3A322E")
const CONCRETE := Color("#B9B4A8")
const MAST := Color("#5C6468")
const SIGN := Color("#5B9BD0")

const HX := 13.05 ## Half the plan's width, east-west; the east face is on Lynn Avenue.
const HZ := 24.6 ## Half the plan's depth, north-south.
const FLOOR := 2.9
const SLAB := 1.5 ## A band's height; the opening above it is the rest of the floor.
const BANDS := 26.1 ## Nine floors of bands.
const PARAPET := 29.5
const PROUD := 0.15 ## How far a band stands out over the glazing beneath it.


## One run of balcony bands: `wide` along the face, `deep` into the building,
## standing on the envelope line and facing `out`. The glazing is set back
## `PROUD`, and a slab band caps every floor.
static func _bands(kit: LandmarkKit, centre: Vector3, wide: float, deep: float,
		out: Vector3) -> void:
	var along_x := out.z != 0.0
	## The glazing stops 2 cm short of each end of the run, so its end faces
	## never lie in the slab bands' end faces (coplanar faces shimmer).
	var glass_size := Vector3(wide - 0.04, BANDS, deep - PROUD) if along_x \
			else Vector3(deep - PROUD, BANDS, wide - 0.04)
	var slab_size := Vector3(wide, SLAB, deep) if along_x else Vector3(deep, SLAB, wide)
	kit.facade(centre - out * (PROUD * 0.5), glass_size, GLASS, "curtain", 9, GLASS,
			Color("#CFC8B8"))
	for floor: int in 9:
		kit.box(Vector3(centre.x, floor * FLOOR, centre.z), slab_size, BAND, 0.0, false)


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT) ## +x east (Lynn Avenue), -z north; the origin is the plan's centre.
	## The brick core: every face of it shows only in the pier slots.
	kit.box(Vector3(0.0, 0.0, 0.0), Vector3(23.1, BANDS, 47.15), BRICK)
	## East and west faces own the corners; their three sections come from the
	## outline's notches.
	for side: Array in [[1.0, Vector3.RIGHT], [-1.0, Vector3.LEFT]]:
		for run: Array in [[20.3, 8.6], [0.1, 23.2], [-20.2, 8.8]]:
			_bands(kit, Vector3(side[0] * 12.3, 0.0, run[0]), run[1], 1.5, side[1])
	## North and south faces between the long faces' sections.
	for run: Array in [[7.65, 7.8], [-2.29, 12.08], [-9.94, 3.22]]:
		_bands(kit, Vector3(run[0], 0.0, -24.075), run[1], 1.05, Vector3.FORWARD)
	for run: Array in [[10.95, 1.2], [1.25, 12.46], [-9.74, 3.62]]:
		_bands(kit, Vector3(run[0], 0.0, 24.1), run[1], 1.0, Vector3.BACK)
	## The dark tenth floor runs over piers and bands alike, under a pale coping.
	kit.facade(Vector3(0.0, BANDS, 0.0), Vector3(2.0 * HX, PARAPET - BANDS, 2.0 * HZ),
			TOP, "ribbon", 1, BAND, Color("#CFC8B8"))
	## The penthouse, set toward the north-west corner as in the 2015 photograph,
	## its mast and two aerials.
	kit.facade(Vector3(-3.5, PARAPET, -13.0), Vector3(7.0, 3.4, 5.0), CONCRETE, "ribbon", 1,
			CONCRETE, Color("#77756F"))
	kit.beam(Vector3(-3.5, 32.9, -13.0), Vector3(-3.5, HEIGHT, -13.0), 0.2, MAST)
	for at: Vector3 in [Vector3(-5.5, 32.9, -11.5), Vector3(-1.5, 32.9, -14.5)]:
		kit.beam(at, at + Vector3.UP * 1.6, 0.12, MAST)
	## The pale blue banner on the north-east pier, high up as in 2017: a plain
	## board, no lettering.
	kit.panel(Vector3(11.58, 21.6, -11.9), Vector3(0.0, 0.0, -3.0), Vector3(0.0, 3.6, 0.0),
			Vector3(0.12, 0.0, 0.0), SIGN)
	kit.crumb(Vector3(4.0, PARAPET, 10.0))
