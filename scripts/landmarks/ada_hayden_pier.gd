extends RefCounted
## Ada Hayden's fishing dock: a timber pier with grey metal rails between
## squared timber posts, on the north shore of the north lobe beside the main
## shelter and its parking. A head runs out into the water with a wing along
## the shore each side, as a true-scale aerial shows; the deck begins where the
## pack's own shoreline ends (OSM traces a notch of land round the real dock),
## so in the game the pier stands in the water and touches the shore. Look off
## two photographs, one of the survey and one on the park designer's page. The
## deck's height over the water and the post spacing are estimates.

const NAME := "AdaHaydenPier"
const AT := Vector2(1968.0, -5460.0)
const REPLACES: Array[String] = []
const HEIGHT := 2.1 ## The post caps above the deck.

const TIMBER := Color("#B08A62") ## The composite boards.
const RAIL := Color("#B9BDC0") ## Galvanised rails.
const GRAVEL := Color("#B9A984")
const DECK_Y := 0.85
const POST := 1.15 ## Post height above the deck.
const HEAD := Vector3(1968.0, 0.0, -5460.5) ## The head's middle: 20 m along the shore, 10 m out.
const WEST_WING := Vector3(1954.1, 0.0, -5468.1) ## 8.2 m along the shore, from the shore line out.
const EAST_WING := Vector3(1983.9, 0.0, -5465.5) ## 12.2 m along the shore, from its shore line out.
const HEAD_BACK := -5465.5 ## The head's landward edge, at the end of the mapped notch.
const HEAD_END := -5455.5 ## The head's end out in the water.
const WEST_END := -5465.0 ## The west wing's edge toward the open water.
const EAST_END := -5462.5 ## The east wing's edge toward the open water.
const WEST_SHORE := -5471.2
const EAST_SHORE := -5468.5


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var x0 := HEAD.x - 10.0
	var x1 := HEAD.x + 10.0
	kit.patch(PackedVector2Array([Vector2(WEST_WING.x - 4.1, WEST_SHORE - 8.0), Vector2(EAST_WING.x + 6.1, WEST_SHORE - 8.0),
			Vector2(EAST_WING.x + 6.1, WEST_SHORE - 0.2), Vector2(WEST_WING.x - 4.1, WEST_SHORE - 0.2)]), 0.06, GRAVEL)
	_deck(kit, HEAD, Vector2(20.0, 10.0))
	_deck(kit, WEST_WING, Vector2(8.2, 6.2))
	_deck(kit, EAST_WING, Vector2(12.2, 6.0))
	## The ramp from the notch of shore down onto the head's landward end.
	kit.hull(Vector3(HEAD.x, DECK_Y - 0.25, HEAD_BACK),
			[Vector3(-3.0, -0.8, 0.0), Vector3(3.0, -0.8, 0.0), Vector3(3.0, -0.8, -5.0), Vector3(-3.0, -0.8, -5.0)],
			[Vector3(-3.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0), Vector3(3.0, -0.5, -5.0), Vector3(-3.0, -0.5, -5.0)],
			TIMBER, TIMBER)
	## Rails round the water's edge: the head's end and sides, and each wing's
	## three outer sides.
	_rail_run(kit, Vector3(x0, 0, HEAD_END), Vector3(x1, 0, HEAD_END))
	_rail_run(kit, Vector3(x0, 0, HEAD_END), Vector3(x0, 0, WEST_END))
	_rail_run(kit, Vector3(x1, 0, HEAD_END), Vector3(x1, 0, EAST_END))
	_rail_run(kit, Vector3(WEST_WING.x - 4.1, 0, WEST_END), Vector3(x0, 0, WEST_END))
	_rail_run(kit, Vector3(WEST_WING.x - 4.1, 0, WEST_END), Vector3(WEST_WING.x - 4.1, 0, WEST_SHORE))
	_rail_run(kit, Vector3(WEST_WING.x - 4.1, 0, WEST_SHORE), Vector3(WEST_WING.x + 4.1, 0, WEST_SHORE))
	_rail_run(kit, Vector3(x1, 0, EAST_END), Vector3(EAST_WING.x + 6.1, 0, EAST_END))
	_rail_run(kit, Vector3(EAST_WING.x + 6.1, 0, EAST_END), Vector3(EAST_WING.x + 6.1, 0, EAST_SHORE))
	_rail_run(kit, Vector3(EAST_WING.x + 6.1, 0, EAST_SHORE), Vector3(EAST_WING.x - 6.1, 0, EAST_SHORE))
	kit.crumb(Vector3(HEAD.x, DECK_Y, HEAD_END - 3.0))


## A deck of `size` (along the shore, out into the water) with a pile under each corner.
static func _deck(kit: LandmarkKit, at: Vector3, size: Vector2) -> void:
	kit.box(at + Vector3.UP * (DECK_Y - 0.25), Vector3(size.x, 0.25, size.y), TIMBER)
	for side: float in [-1.0, 1.0]:
		for out: float in [-1.0, 1.0]:
			var pile := at + Vector3(side * (size.x * 0.5 - 0.5), -0.4, out * (size.y * 0.5 - 0.5))
			kit.box(pile, Vector3(0.35, DECK_Y - 0.25 + 0.4, 0.35), TIMBER)


## Posts every 3.5 m along a run at the deck's edge, each with its cap, and
## three rails between them.
static func _rail_run(kit: LandmarkKit, from: Vector3, to: Vector3) -> void:
	var run := to - from
	var length := run.length()
	var count := maxi(1, int(ceil(length / 3.5)))
	_post(kit, from)
	for i: int in count:
		var a := from.lerp(to, i / float(count))
		var b := from.lerp(to, (i + 1) / float(count))
		_post(kit, b)
		for h: float in [0.42, 0.74, 1.06]:
			kit.beam(a + Vector3.UP * (DECK_Y + h), b + Vector3.UP * (DECK_Y + h), 0.07, RAIL)


static func _post(kit: LandmarkKit, at: Vector3) -> void:
	kit.box(at + Vector3.UP * DECK_Y, Vector3(0.3, POST, 0.3), TIMBER, 0.0, false)
	kit.box(at + Vector3.UP * (DECK_Y + POST), Vector3(0.42, 0.08, 0.42), TIMBER, 0.0, false)
