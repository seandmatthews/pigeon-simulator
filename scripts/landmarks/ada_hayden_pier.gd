extends RefCounted
## Ada Hayden's fishing dock: a timber T-pier with grey metal rails between
## squared timber posts, on the north shore of the north lobe beside the main
## shelter and its parking. Plan off an aerial: a head running south out from
## the shore with a wing along the shore each side; look off two photographs,
## one of the survey and one on the park designer's page. The deck's height over
## the water and the post spacing are estimates.

const NAME := "AdaHaydenPier"
const AT := Vector2(1964.0, -5468.0)
const REPLACES: Array[String] = []
const HEIGHT := 2.1 ## The post caps above the deck.

const TIMBER := Color("#B08A62") ## The composite boards.
const RAIL := Color("#B9BDC0") ## Galvanised rails.
const GRAVEL := Color("#B9A984")
const DECK_Y := 0.85
const POST := 1.15 ## Post height above the deck.
const HEAD := Vector3(1964.0, 0.0, -5468.0) ## The head's middle: 13 m along the shore, 16 m out.
const SHORE := -5476.0 ## The shore line the wings stand along.
const WATER := -5472.0 ## The wings' edge toward the open water.
const END := -5460.0 ## The head's end out in the water, past the shore the map traces.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var x0 := HEAD.x - 6.5
	var x1 := HEAD.x + 6.5
	kit.patch(PackedVector2Array([Vector2(x0 - 4.0, SHORE - 6.5), Vector2(x1 + 4.0, SHORE - 6.5),
			Vector2(x1 + 4.0, SHORE - 0.5), Vector2(x0 - 4.0, SHORE - 0.5)]), 0.06, GRAVEL)
	_deck(kit, HEAD, Vector2(13.0, 16.0))
	for side: float in [-1.0, 1.0]:
		_deck(kit, Vector3(HEAD.x + side * 10.5, 0.0, (SHORE + WATER) * 0.5), Vector2(8.0, 4.0))
	## The ramp from the shore up onto the head's landward end.
	kit.hull(Vector3(HEAD.x, DECK_Y - 0.25, SHORE),
			[Vector3(-3.0, -0.8, 0.0), Vector3(3.0, -0.8, 0.0), Vector3(3.0, -0.8, -6.0), Vector3(-3.0, -0.8, -6.0)],
			[Vector3(-3.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0), Vector3(3.0, -0.48, -6.0), Vector3(-3.0, -0.48, -6.0)],
			TIMBER, TIMBER)
	## Rails round the water's edge: the head's end and sides, and each wing's
	## three outer sides.
	_rail_run(kit, Vector3(x0, 0, END), Vector3(x1, 0, END))
	_rail_run(kit, Vector3(x0, 0, END), Vector3(x0, 0, WATER))
	_rail_run(kit, Vector3(x1, 0, END), Vector3(x1, 0, WATER))
	for side: float in [-1.0, 1.0]:
		var inner := HEAD.x + side * 6.5
		var outer := HEAD.x + side * 14.5
		_rail_run(kit, Vector3(inner, 0, WATER), Vector3(outer, 0, WATER))
		_rail_run(kit, Vector3(outer, 0, WATER), Vector3(outer, 0, SHORE))
		_rail_run(kit, Vector3(outer, 0, SHORE), Vector3(inner, 0, SHORE))
	kit.crumb(Vector3(HEAD.x, DECK_Y, END - 2.0))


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
