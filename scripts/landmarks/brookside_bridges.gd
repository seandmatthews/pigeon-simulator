extends RefCounted
## Brookside Park's two bridges over Ioway Creek. The footbridge on the park
## drive: a rust-red steel through-truss with a timber deck, on abutments, where
## the trail crosses the creek (OSM way 55875392: 34.5 m, surface wood); its look
## off the survey's photograph. The railway where the line crosses the creek a
## little way up stream: stone abutments flanking the two tracks on each bank and
## a dark plate girder under each rail, off the survey's second photograph. The
## crossing is the Union Pacific line's and the creek's mapped centrelines; the
## truss's height, the abutments and the ramps are estimates.

const NAME := "BrooksideBridges"
const AT := Vector2(1761.6, -690.5)
const REPLACES: Array[String] = []
const HEIGHT := 3.25

const DECK_Y := 0.9
const GIRDER := Color("#2E2B28") ## The rail bridge's steel, dark with rust.
const APPROACH := Color("#B9A984") ## The gravel ramps.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var from := Vector3(1744.3, DECK_Y, -689.0)
	var to := Vector3(1778.8, DECK_Y, -692.0)
	TrussBridge.build(kit, from, to, 2.6, 7, 2.2, TrussBridge.STEEL, TrussBridge.TIMBER,
			TrussBridge.STONE, Vector2(1.3, 2.6))
	var along := (to - from).normalized()
	_ramp(kit, from, -along, 2.6)
	_ramp(kit, to, along, 2.6)
	kit.crumb((from + to) * 0.5)
	_railway(kit)


## The trail's ramp up to a deck end: six metres of gravel rising from the ground.
static func _ramp(kit: LandmarkKit, end: Vector3, outward: Vector3, width: float) -> void:
	var across := Vector3(-outward.z, 0.0, outward.x)
	var half := across * width * 0.5
	var far := outward * 6.0
	var foot := Vector3(end.x, end.y - 0.3, end.z)
	kit.hull(foot, [-half + Vector3.DOWN * 0.75, half + Vector3.DOWN * 0.75, half + far + Vector3.DOWN * 0.75,
			-half + far + Vector3.DOWN * 0.75], [-half, half, half + far + Vector3.DOWN * 0.53,
			-half + far + Vector3.DOWN * 0.53], APPROACH, APPROACH)


## The railway over the creek: the line runs east-south-east, the creek
## north-north-west, and they cross at (1778.7, -467.3). Four stone blocks flank
## the two tracks on the two banks, clear of the ballast; a plate girder under
## each rail of the main track spans the water between them.
static func _railway(kit: LandmarkKit) -> void:
	var along := Vector2(0.914, 0.405) ## Down the line.
	var across := Vector2(-0.405, 0.914)
	var crossing := Vector2(1778.7, -467.3)
	var band := crossing + across * -2.25 ## The middle of the two tracks.
	var turn := rad_to_deg(atan2(along.x, along.y))
	for bank: float in [-1.0, 1.0]:
		var at := band + along * bank * 5.55
		for side: float in [-1.0, 1.0]:
			var p := at + across * side * 5.95
			kit.box(Vector3(p.x, -0.3, p.y), Vector3(1.8, 1.3, 4.5), TrussBridge.STONE.darkened(0.22), turn)
	for side: float in [-1.0, 1.0]:
		var p := crossing + across * side * 0.72
		kit.box(Vector3(p.x, -0.36, p.y), Vector3(0.5, 0.5, 7.6), GIRDER, turn, false)
