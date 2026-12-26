extends RefCounted
## Mary Greeley Medical Center and McFarland Clinic. The west tower: six
## storeys of brown brick along a gentle bow at the Kellogg end. The bed tower
## at the east: six storeys of dark brick over buff bands, re-skinned in 2015.
## Between them, the main entrance its photographs show: a four-storey curved
## glass atrium on rough stone piers under a steel eyebrow canopy, the round
## stair tower that carries the skywalk to the parking ramp, and a glass trellis
## over the drop-off in front of a two-storey entrance block with a white sign
## band. Plans: OSM relation 11700175 and way 255604119, drawn in 2016; the
## entrance, the towers' footprints and the lots are read off an aerial of the
## 2020s. Looks: five Shive-Hattery photographs and one night photograph. Every
## height is an estimate read against the six-storey towers. The mark and the
## lettering are not the medical center's: a plain blue square, plain capitals.

const NAME := "MaryGreeley"
const AT := Vector2(3150.0, -1115.0)
const REPLACES: Array[String] = ["relation/11700175", "way/255604119",
	"way/1151602297", "way/1151602296"] ## The last two: the skywalk's landing tower by the ramp.
const HEIGHT := 30.4
const SPANS_ROAD := true ## The skywalk and its landing tower cross 11th Street's old line.

const TAN := Color("#C98F62")
const TAUPE := Color("#A58E7E")
const PALE := Color("#EFE7D8")
const STONE := Color("#B3A58E") ## Rough rubble piers, tan, brown and grey.
const GLASS := Color("#7FB0C4")
const DARK := Color("#47525A")
const BRICK := Color("#5A4638") ## The bed tower's dark brown brick.
const BUFF := Color("#C9B58F")
const BLUE := Color("#2C86C9")
const ROOF := Color("#E4E1D8")
const WHITE := Color("#F2F1EC") ## Mullions, the sign band and canopies.
const STEEL := Color("#7B8388")
const CANOPY := Color("#C6C9C7") ## The eyebrow's perforated metal.
const BEIGE := Color("#CFC7B6") ## The entrance block's precast.
const FASCIA := Color("#3B4044")
const TRELLIS := Color("#DCE6E8")
const ASPHALT := Color("#B3B1AB") ## The lots read pale in the aerial.
const ROW := Color("#A5A39E") ## Stall rows, a tone darker.
const LINE := Color("#E8E8E2")
const MULCH := Color("#6B5F4C")
const TURF := Color("#6E9C48")

## The atrium: an arc of glass round this centre, north of the wall, facing due
## south. `theta` runs from due south toward east.
const BAY_AT := Vector2(3186.0, -1077.0)
const BAY_R := 21.7
const BAY_SWEEP := 45.0
const BAY_FACETS := 18 ## One glass pane between mullions per facet, as in the photographs.
const BAY_H := 18.4 ## Four storeys of 4.6 m.
const DRUM_AT := Vector3(3163.5, 0.0, -1064.0)
const DRUM_R := 7.0
const DRUM_H := 17.2


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	_west_tower(kit)
	_wings(kit)
	_bed_tower(kit)
	_entrance(kit)
	_atrium(kit)
	_lots(kit)
	kit.crumb(Vector3(3184.0, BAY_H, -1060.0))


## The west tower: five straight lengths that follow a gentle bow.
static func _west_tower(kit: LandmarkKit) -> void:
	for i: int in 5:
		var t := (i - 2) * 0.5
		var z := -1092.0 + (i - 2) * 19.6
		var x := 3074.0 - (1.0 - t * t) * 5.0
		var turn := -t * 14.0
		kit.facade(Vector3(x, 4.4, z), Vector3(20.6, 22.0, 23.0), TAUPE, "punched", 5, PALE, ROOF, 90.0 + turn)
		kit.box(Vector3(x, 0, z), Vector3(20.0, 4.4, 20.0), DARK, 90.0 + turn)
		kit.box(Vector3(x, 4.2, z), Vector3(20.8, 1.3, 23.6), PALE, 90.0 + turn, false)
		kit.box(Vector3(x, 26.4, z), Vector3(20.8, 0.9, 23.6), PALE, 90.0 + turn)
		for k: int in 3: ## Rough stone piers.
			kit.box(CampusParts.point(Vector3(x, 0, z), 270.0 + turn, (k - 1) * 6.8, 0, 11.0), Vector3(2.0, 4.4, 1.8), STONE, 270.0 + turn)
	kit.box(Vector3(3077.0, 27.3, -1092.0), Vector3(12.0, 3.1, 40.0), ROOF)


## The wings between the towers, and McFarland Clinic across the drive.
static func _wings(kit: LandmarkKit) -> void:
	CampusParts.wings(kit, [[3119.3, -1083.2, 52.0, 37.5], [3188.2, -1140.0, 87.6, 48.0]], 15.0, TAN, "ribbon", 4, PALE, ROOF)
	CampusParts.wings(kit, [[3175.5, -1078.4, 51.0, 33.0]], BAY_H, TAN, "ribbon", 4, PALE, ROOF)
	CampusParts.wings(kit, [[3226.0, -1105.0, 40.0, 22.0]], 15.0, TAN, "punched", 4, PALE, ROOF)
	CampusParts.wings(kit, [[3190.0, -1108.0, 70.0, 22.0]], 10.5, TAN, "punched", 3, PALE, ROOF)
	kit.facade(Vector3(3196.0, 0, -1144.0), Vector3(30.0, 21.0, 26.0), TAN, "punched", 6, PALE, ROOF)
	kit.box(Vector3(3196.0, 21.0, -1144.0), Vector3(16.0, 2.6, 14.0), ROOF)
	## The rooftop garden on the wing behind the entrance, a lawn in the aerial.
	_rect(kit, 3105.0, 3141.0, -1080.0, -1067.0, 15.06, TURF)
	CampusParts.wings(kit, [[3154.0, -1217.0, 48.0, 39.6], [3158.0, -1184.8, 27.8, 26.0]], 22.4, TAUPE, "ribbon", 6, PALE, ROOF)
	CampusParts.wings(kit, [[3123.0, -1210.4, 17.0, 34.0], [3161.3, -1240.8, 34.3, 8.6], [3183.1, -1211.0, 11.0, 18.8], [3127.2, -1191.2, 17.0, 11.8]], 8.4, PALE, "ribbon", 2, PALE, ROOF)
	kit.box(Vector3(3154.0, 22.4, -1217.0), Vector3(18.0, 3.0, 14.0), ROOF)


## The re-skinned bed tower: ribbon windows between buff bands, a plant room on
## top, and the Emergency Department's canopy on its south side.
static func _bed_tower(kit: LandmarkKit) -> void:
	kit.facade(Vector3(3223.5, 0, -1077.85), Vector3(45.0, 24.0, 32.3), BRICK, "ribbon", 6, BUFF, ROOF)
	kit.box(Vector3(3228.0, 24.0, -1082.0), Vector3(22.0, 3.0, 14.0), ROOF)
	for unit: Array in [[3212.0, -1070.0, 5.0, 4.0], [3238.0, -1090.0, 6.0, 5.0]]:
		kit.box(Vector3(unit[0], 24.0, unit[1]), Vector3(unit[2], 2.4, unit[3]), CANOPY)
	kit.box(Vector3(3232.0, 4.6, -1057.5), Vector3(18.0, 0.5, 7.0), WHITE)
	for x: float in [3225.0, 3239.0]:
		for z: float in [-1060.3, -1054.7]:
			kit.box(Vector3(x, 0, z), Vector3(0.35, 4.6, 0.35), STEEL)
	## The flagpole before the tower.
	kit.beam(Vector3(3212.0, 0, -1057.5), Vector3(3212.0, 21.0, -1057.5), 0.28, STEEL)
	for stripe: int in 3:
		kit.panel(Vector3(3212.2, 20.7 - stripe * 0.6, -1057.5), Vector3(3.0, 0, 0), Vector3(0, -0.6, 0),
				Vector3(0, 0, 0.03), Color("#B22234") if stripe != 1 else WHITE)


## The entrance block with its sign band, the glass trellis over the drop-off,
## and the round stair tower with the skywalk to the parking ramp.
static func _entrance(kit: LandmarkKit) -> void:
	kit.facade(Vector3(3118.5, 0, -1064.5), Vector3(77.0, 9.2, 7.0), BEIGE, "ribbon", 2, PALE, ROOF)
	kit.box(Vector3(3133.0, 6.2, -1060.9), Vector3(17.0, 2.0, 0.2), WHITE, 0.0, false)
	kit.box(Vector3(3126.2, 6.5, -1060.75), Vector3(1.4, 1.4, 0.12), BLUE, 0.0, false)
	BlockLetters.write(kit, "MARY GREELEY", Vector3(3136.4, 7.2, -1060.7), Vector3.RIGHT, Vector3.UP, 1.15, BLUE, 0.08)
	## The trellis: a pale glass roof on steel ribs and eight stone piers.
	kit.box(Vector3(3132.0, 5.0, -1054.5), Vector3(48.0, 0.3, 11.0), TRELLIS)
	for i: int in 11:
		kit.box(Vector3(3109.5 + i * 4.5, 5.3, -1054.5), Vector3(0.3, 0.3, 11.2), STEEL, 0.0, false)
	kit.box(Vector3(3132.0, 4.45, -1048.9), Vector3(48.2, 0.75, 0.2), FASCIA, 0.0, false)
	BlockLetters.write(kit, "MAIN ENTRANCE", Vector3(3132.0, 4.82, -1048.75), Vector3.RIGHT, Vector3.UP, 0.5, WHITE, 0.06)
	for x: float in [3110.0, 3125.3, 3140.6, 3155.8]:
		for z: float in [-1058.3, -1050.7]:
			kit.box(Vector3(x, 0, z), Vector3(1.2, 5.0, 1.2), STONE)
	## The round tower: glass between white rings, a white brim.
	kit.drum(DRUM_AT, DRUM_R, DRUM_R, DRUM_H, GLASS, ROOF, 24)
	for y: float in [0.0, 4.3, 8.6, 12.9]:
		kit.drum(DRUM_AT + Vector3.UP * y, DRUM_R + 0.1, DRUM_R + 0.1, 0.3, WHITE, WHITE, 24, false)
	for i: int in 12:
		var a := TAU * i / 12.0
		kit.box(DRUM_AT + Vector3(cos(a) * DRUM_R, 0, sin(a) * DRUM_R), Vector3(0.25, DRUM_H, 0.25), WHITE, -rad_to_deg(a), false)
	kit.drum(DRUM_AT + Vector3.UP * DRUM_H, DRUM_R + 0.6, DRUM_R + 0.9, 0.5, WHITE, ROOF, 24)
	## The skywalk, glass in a pale frame, on two piers, to its landing tower and on
	## to the parking ramp; and the ramp's second stair core beside it.
	kit.box(Vector3(3163.5, 5.4, -1046.5), Vector3(6.4, 3.2, 21.5), PALE)
	kit.box(Vector3(3163.5, 6.2, -1046.5), Vector3(6.5, 1.4, 21.0), GLASS, 0.0, false)
	for z: float in [-1052.0, -1047.0]:
		kit.box(Vector3(3163.5, 0, z), Vector3(0.9, 5.4, 0.9), PALE)
	kit.box(Vector3(3161.2, 0, -1038.2), Vector3(6.6, 14.0, 9.5), PALE)
	for y: float in [4.4, 8.6]:
		kit.box(Vector3(3161.2, y, -1038.2), Vector3(6.7, 1.5, 9.6), GLASS, 0.0, false)
	kit.box(Vector3(3161.2, 14.0, -1038.2), Vector3(7.0, 0.4, 9.9), ROOF)
	kit.box(Vector3(3179.0, 0, -1036.3), Vector3(6.5, 7.5, 14.1), BEIGE)
	kit.box(Vector3(3179.0, 3.6, -1036.3), Vector3(6.6, 1.3, 14.2), GLASS, 0.0, false)
	kit.box(Vector3(3179.0, 7.5, -1036.3), Vector3(6.9, 0.35, 14.5), ROOF)


## A point on the atrium's arc: `theta` degrees from due south toward east, `out`
## metres beyond the glass.
static func _bay_point(theta: float, out: float = 0.0) -> Vector3:
	var a := deg_to_rad(theta)
	return Vector3(BAY_AT.x + sin(a) * (BAY_R + out), 0.0, BAY_AT.y + cos(a) * (BAY_R + out))


## The curved glass atrium: a drum segment with a flat roof, eighteen glass
## facades round its arc, stone piers at four points, and the eyebrow canopy on
## steel struts. A mulch bed lies along its foot.
static func _atrium(kit: LandmarkKit) -> void:
	var step := 2.0 * BAY_SWEEP / BAY_FACETS
	var bottom: Array = []
	var top: Array = []
	for i: int in BAY_FACETS + 1:
		var p := _bay_point(-BAY_SWEEP + step * i)
		bottom.append(p)
		top.append(p + Vector3.UP * BAY_H)
	kit.hull(Vector3.ZERO, bottom, top, GLASS, ROOF)
	for i: int in BAY_FACETS:
		var theta := -BAY_SWEEP + step * (i + 0.5)
		var a := deg_to_rad(theta)
		var normal := Vector3(sin(a), 0.0, cos(a))
		var middle := _bay_point(theta)
		var turn := theta
		kit.facade(middle + normal * 0.1, Vector3(2.14, BAY_H - 0.1, 0.5), WHITE, "curtain", 4, WHITE, ROOF, turn)
		kit.box(middle + normal * 1.7 + Vector3.UP * (BAY_H - 0.3), Vector3(2.14, 0.8, 3.4), CANOPY, turn, false)
		kit.beam(_bay_point(-BAY_SWEEP + step * i, 0.3) + Vector3.UP * 15.0,
				_bay_point(-BAY_SWEEP + step * i, 3.1) + Vector3.UP * (BAY_H - 0.3), 0.16, STEEL)
	kit.beam(_bay_point(BAY_SWEEP, 0.3) + Vector3.UP * 15.0, _bay_point(BAY_SWEEP, 3.1) + Vector3.UP * (BAY_H - 0.3), 0.16, STEEL)
	for theta: float in [-BAY_SWEEP, -15.0, 15.0, BAY_SWEEP]:
		kit.box(_bay_point(theta, 0.35), Vector3(1.6, BAY_H, 1.0), STONE, theta)
	var bed := PackedVector2Array()
	for i: int in BAY_FACETS + 1:
		bed.append(Vector2(_bay_point(-BAY_SWEEP + step * i, 4.6).x, _bay_point(-BAY_SWEEP + step * i, 4.6).z))
	for i: int in BAY_FACETS + 1:
		bed.append(Vector2(_bay_point(BAY_SWEEP - step * i, 0.2).x, _bay_point(BAY_SWEEP - step * i, 0.2).z))
	kit.patch(bed, 0.07, MULCH)


## The lots the aerial shows on every side of the hospital, between Kellogg
## Avenue and Duff Avenue, with their stall rows. OSM maps none of them.
static func _lots(kit: LandmarkKit) -> void:
	_rect(kit, 3008.0, 3056.0, -1163.0, -1040.0, 0.05, ASPHALT) ## West of the tower.
	_rect(kit, 3008.0, 3110.0, -1263.0, -1167.0, 0.05, ASPHALT) ## North of the hospital.
	_rect(kit, 3192.0, 3252.0, -1263.0, -1167.0, 0.05, ASPHALT)
	_rect(kit, 3110.0, 3192.0, -1263.0, -1249.0, 0.05, ASPHALT)
	kit.patch(PackedVector2Array([Vector2(3057.0, -1062.0), Vector2(3252.0, -1062.0), Vector2(3252.0, -1036.0),
			Vector2(3093.0, -1036.0), Vector2(3093.0, -1038.0), Vector2(3057.0, -1038.0)]), 0.05, ASPHALT) ## The drop-off.
	_rect(kit, 3247.0, 3254.0, -1132.0, -1062.0, 0.05, ASPHALT) ## Along Duff Avenue.
	for x: float in [3010.0, 3025.0, 3040.0]: ## Stall rows, west lot: lines along north and south.
		_rect(kit, x, x + 11.0, -1150.0, -1045.0, 0.06, ROW)
		var z := -1148.6
		while z <= -1045.0:
			_rect(kit, x, x + 11.0, z - 0.06, z + 0.06, 0.07, LINE)
			z += 2.75
	for z: float in [-1256.0, -1239.5, -1223.0, -1206.5, -1190.0, -1176.0]: ## North lots: rows along east and west.
		_rect(kit, 3010.0, 3108.0, z, z + 11.0, 0.06, ROW)
		_rect(kit, 3194.0, 3250.0, z, z + 11.0, 0.06, ROW)


## A flat rectangle on the ground or a roof, lying at `y`.
static func _rect(kit: LandmarkKit, x0: float, x1: float, z0: float, z1: float, y: float, color: Color) -> void:
	kit.patch(PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]), y, color)
