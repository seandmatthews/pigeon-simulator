extends RefCounted
## State Gym (1913) in brick and limestone under a long skylit gable: two
## storeys of windows in every bay, a square one under an arch, between stone
## pilasters; a raised parapet on each end wall; the north door from Union
## Drive up a stair between limestone relief walls. The 2012 wing beside it
## carries its glass running track on white posts, and tan Beyer Hall stands
## across Union Drive at the far end of the white footbridge. Plans: OSM ways
## 183224403 and 158023212, the forecourt's beds and walls, and a USGS aerial.
## The 1913 hall follows two 1913 photographs of its outside (ISU University
## Photographs 04-08-I-StateGym 283-01-007 and 213-08-010) and the architect's
## interiors; the window sizes, the pavilion and the parapet are estimates read
## off them. No photograph of Beyer was found.

const NAME := "StateGymBeyer"
const AT := Vector2(-257.0, -205.0)
const REPLACES: Array[String] = ["way/183224403", "way/158023212"]
const HEIGHT := 19.6
const SPANS_ROAD := true ## The footbridge.

const BRICK := Color("#A9523D")
const STONE := Color("#EDE1C6")
const SLATE := Color("#8C989D")
const GLASS := Color("#8FBFCB")
const WHITE := Color("#F6F4EC")
const TAN := Color("#CDB18A")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	## The 1913 gym: a long hall between two square end blocks.
	kit.facade(Vector3(-230.6, 0, -252.7), Vector3(62.8, 12.0, 26.7), BRICK, "none", 2, STONE)
	kit.gable(Vector3(-230.6, 12.0, -252.7), Vector3(62.8, 6.4, 26.7), SLATE, BRICK, 0.0, 0.5)
	kit.box(Vector3(-230.6, 17.6, -252.7), Vector3(50.0, 1.7, 4.4), GLASS) ## The ridge skylight.
	kit.box(Vector3(-230.6, 19.3, -252.7), Vector3(50.6, 0.3, 5.0), WHITE)
	for x: float in [-268.6, -192.4]:
		kit.facade(Vector3(x, 0, -252.8), Vector3(13.4, 13.6, 23.4), BRICK, "punched", 3, STONE)
		kit.box(Vector3(x, 13.6, -252.8), Vector3(14.0, 0.7, 24.0), STONE)
	for facing: float in [0.0, 180.0]:
		var foot := CampusParts.point(Vector3(-230.6, 0, -252.7), facing, 0, 0, 13.35)
		kit.box(foot, Vector3(62.8, 1.6, 0.5), STONE, facing, false)
		kit.box(CampusParts.point(foot, facing, 0, 3.9, 0), Vector3(62.8, 0.5, 0.5), STONE, facing, false)
		kit.box(CampusParts.point(foot, facing, 0, 11.3, 0), Vector3(62.8, 0.7, 0.7), STONE, facing, false)
		for i: int in 11: ## Two storeys of windows in every bay: a square one, the belt course, an arch.
			var right := (i - 5) * 5.6
			var bay := CampusParts.point(foot, facing, right, 4.6, 0)
			CampusParts.arch(kit, bay, facing, Vector2(3.2, 6.6), STONE, 0.18)
			CampusParts.arch(kit, CampusParts.point(bay, facing, 0, 0.3, 0.1), facing, Vector2(2.6, 6.0), GLASS, 0.18)
			kit.box(CampusParts.point(foot, facing, right, 1.1, 0), Vector3(2.6, 2.4, 0.16), STONE, facing, false)
			kit.box(CampusParts.point(foot, facing, right, 1.35, 0.08), Vector3(2.1, 1.9, 0.12), GLASS, facing, false)
			if i < 10: ## A stone pilaster between the bays.
				kit.box(CampusParts.point(foot, facing, right + 2.8, 0.8, 0), Vector3(0.6, 10.6, 0.14), STONE, facing, false)
	## The raised parapets on both end walls, a shallow arc as the 1913 photographs show.
	for x: float in [-275.2, -185.6]:
		kit.box(Vector3(x, 14.3, -252.8), Vector3(0.6, 0.9, 23.6), BRICK, 0.0, false)
		for t: int in 6:
			var a := Vector3(x, 15.2 + 1.6 * sin(PI * t / 6.0), -264.5 + t * 3.9)
			var b := Vector3(x, 15.2 + 1.6 * sin(PI * (t + 1) / 6.0), -264.5 + (t + 1) * 3.9)
			kit.beam(a, b, 0.6, STONE)
	_north_entry(kit)
	## The 2012 wing: brick, a white roof, and the running track in its glass sleeve.
	kit.facade(Vector3(-303.9, 0, -219.7), Vector3(47.0, 11.6, 78.4), BRICK, "few", 2, WHITE, Color("#E8E4DA"))
	kit.facade(Vector3(-310.8, 0, -162.5), Vector3(31.1, 11.6, 36.0), BRICK, "few", 2, WHITE, Color("#E8E4DA"))
	kit.facade(Vector3(-278.6, 0, -205.0), Vector3(5.0, 11.6, 100.0), GLASS, "curtain", 2, WHITE, Color("#E8E4DA"))
	kit.box(Vector3(-273.6, 5.4, -203.0), Vector3(6.4, 0.9, 72.0), WHITE)
	kit.box(Vector3(-273.6, 6.3, -203.0), Vector3(6.0, 3.6, 71.6), GLASS)
	kit.box(Vector3(-273.6, 9.9, -203.0), Vector3(6.8, 1.0, 72.4), WHITE)
	for i: int in 10:
		var z := -237.0 + i * 7.6
		kit.box(Vector3(-270.8, 0, z), Vector3(0.6, 10.0, 0.6), WHITE)
	kit.facade(Vector3(-286.0, 0, -158.0), Vector3(17.0, 14.0, 14.0), GLASS, "curtain", 3, WHITE, Color("#E8E4DA")) ## The tall glass lobby.
	kit.box(Vector3(-286.0, 14.0, -158.0), Vector3(18.6, 0.6, 15.6), Color("#6E7478"))
	## The footbridge over Union Drive.
	var from := Vector3(-279.0, 0, -262.0)
	var to := Vector3(-265.0, 0, -314.0)
	var turn := rad_to_deg(atan2(to.x - from.x, to.z - from.z)) + 90.0
	var mid := (from + to) * 0.5
	kit.box(mid + Vector3.UP * 5.4, Vector3(from.distance_to(to), 0.5, 4.0), WHITE, turn)
	kit.box(mid + Vector3.UP * 5.9, Vector3(from.distance_to(to), 2.4, 3.6), GLASS, turn)
	kit.box(mid + Vector3.UP * 8.3, Vector3(from.distance_to(to), 0.4, 4.2), WHITE, turn)
	for t: float in [0.12, 0.38, 0.62, 0.88]:
		kit.box(from.lerp(to, t), Vector3(1.0, 5.4, 2.6), WHITE, turn)
	for i: int in 13:
		kit.box(from.lerp(to, i / 12.0) + Vector3.UP * 5.9, Vector3(0.24, 2.4, 3.8), WHITE, turn, false)
	## Beyer: the long bar and the pool behind it, a skylight on its roof.
	kit.facade(Vector3(-230.6, 0, -368.7), Vector3(94.0, 12.0, 26.7), TAN, "ribbon", 3, STONE, Color("#E8E4DA"))
	kit.facade(Vector3(-230.3, 0, -331.4), Vector3(63.1, 9.0, 47.8), TAN, "few", 2, STONE, Color("#E8E4DA"))
	kit.facade(Vector3(-265.2, 0, -313.9), Vector3(8.0, 9.0, 12.9), TAN, "few", 2, STONE)
	kit.box(Vector3(-230.3, 9.0, -331.0), Vector3(40.0, 1.2, 28.0), WHITE)
	kit.gable(Vector3(-230.3, 10.2, -331.0), Vector3(36.0, 2.2, 10.0), GLASS, GLASS, 0.0, 0.0)
	kit.crumb(Vector3(-311.0, 11.6, -162.0))


## The north door from Union Drive: a brick pavilion with an arched doorway, its
## stair between two limestone walls that carry the relief panels, the paved
## forecourt and the two planting beds the survey maps either side (ways
## 937913806 and 937913795). The pavilion's width and the walls' height are
## estimates; the stair, the walls and the beds follow OSM.
static func _north_entry(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var door := Vector2(-231.7, -267.8) ## The middle of the pavilion's north face.
	kit.box(Vector3(door.x, 0, door.y + 0.9), Vector3(11.0, 13.0, 1.8), BRICK)
	kit.box(Vector3(door.x, 13.0, door.y + 0.9), Vector3(11.6, 1.2, 2.2), STONE)
	CampusParts.arch(kit, Vector3(door.x, 0.9, door.y), 180.0, Vector2(4.4, 7.4), STONE, 0.2)
	kit.box(Vector3(door.x, 0.9, door.y - 0.06), Vector3(3.0, 5.2, 0.2), CampusParts.DARK, 0.0, false)
	for s: int in 5: ## Five steps up to the threshold.
		var tread := 0.18 * (s + 1)
		kit.box(Vector3(door.x, 0.0, -271.4 + s * 0.72 + 0.36), Vector3(4.4, tread, 0.72), STONE)
	for side: float in [-1.0, 1.0]: ## The relief walls, their panels facing the stair.
		var x := door.x + side * 4.35
		kit.box(Vector3(x, 0, -268.2), Vector3(3.9, 4.0, 5.6), STONE)
		kit.box(Vector3(door.x + side * 2.34, 0.6, -268.2), Vector3(0.12, 2.6, 3.6), Color("#C9B08A"), 0.0, false)
	kit.patch(PackedVector2Array([Vector2(-275.6, -279.5), Vector2(-184.3, -279.5), Vector2(-184.3, -266.7),
			Vector2(-275.6, -266.7)]), 0.03, Color("#CFCBC4"))
	for bed: Array in [
			[[-275.6, -264.3], [-275.6, -267.6], [-270.5, -267.6], [-270.5, -269.8], [-266.1, -269.5], [-263.9, -270.2],
				[-261.4, -270.6], [-256.5, -271.5], [-251.2, -273.1], [-246.1, -272.6], [-240.4, -272.3], [-238.9, -272.0],
				[-237.4, -271.0], [-237.4, -268.0], [-234.0, -268.0], [-234.0, -265.4], [-256.6, -265.4], [-262.2, -264.2]],
			[[-225.1, -271.0], [-220.1, -272.8], [-213.3, -271.3], [-211.0, -271.5], [-209.6, -273.8], [-208.9, -276.9],
				[-204.5, -276.9], [-203.5, -275.5], [-203.5, -266.6], [-205.0, -265.4], [-229.1, -265.4], [-229.1, -267.9],
				[-225.1, -267.9]]]:
		var ring := PackedVector2Array()
		for p: Array in bed:
			ring.append(Vector2(p[0], p[1]))
		kit.patch(ring, 0.06, Color("#6B5A45"))
	for p: Vector2 in [Vector2(-268.0, -266.8), Vector2(-259.0, -268.6), Vector2(-250.0, -270.8), Vector2(-241.0, -270.3),
			Vector2(-222.0, -269.5), Vector2(-215.0, -270.6), Vector2(-207.5, -274.0), Vector2(-206.0, -268.5)]:
		kit.drum(Vector3(p.x, 0.06, p.y), 1.3, 1.0, 1.1, Color("#3F6B35"), Color("#3F6B35"), 5, false)
