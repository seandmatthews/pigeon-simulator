extends RefCounted
## The trail bridge over the opening in the causeway between Ada Hayden Lake's
## two lobes: a rust-red steel through-truss on concrete abutments, where the
## trail passes from one lobe to the other. The causeway once split the quarry
## in two; the opening lets boats through and the bridge carries the trail over
## it. Position and length: OSM way 44802047 (35 m, bridge = yes); the plan off
## an aerial; the look off one photograph on the park designer's page. The
## truss's height and the abutments are estimates.

const NAME := "AdaHaydenBridge"
const AT := Vector2(2062.6, -5033.6)
const REPLACES: Array[String] = []
const HEIGHT := 2.75

const DECK_Y := 0.32 ## Level with the causeway's trail.


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var from := Vector3(2045.0, DECK_Y, -5034.0)
	var to := Vector3(2080.3, DECK_Y, -5033.2)
	TrussBridge.build(kit, from, to, 3.0, 8, 2.3, TrussBridge.STEEL, TrussBridge.PLANK_GREY,
			TrussBridge.CONCRETE, Vector2(0.9, 2.4))
	kit.crumb((from + to) * 0.5)
