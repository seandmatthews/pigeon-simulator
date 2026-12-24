extends RefCounted
## Kildee Hall, the animal scientists' red-brick block on Stange Road: a curved
## three-storey drum of dark glass in silver bars at the inside corner, tall
## arched windows between brick piers, pale stone belts, and a glazed top floor.
## Plan: OSM way 183200718. Height from the survey's fact sheet; the rest is read
## off two photographs of the entrance. Which corner the drum stands in is a guess.

const NAME := "Kildee"
const AT := Vector2(525.8, -754.5)
const REPLACES: Array[String] = ["way/183200718"]
const HEIGHT := 17.6

const BRICK := Color("#B4573F")
const STONE := Color("#E4D8BE")
const GLASS := Color("#3F5E7C")
const SILVER := Color("#D3DADD")
const GRAVEL := Color("#A9A79F")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	CampusParts.wings(kit, [[509.8, -748.4, 41.0, 55.0]], 17.0, BRICK, "punched", 4, STONE, GRAVEL)
	CampusParts.wings(kit, [[545.0, -799.1, 25.7, 23.6], [512.6, -781.1, 18.5, 10.6], [526.1, -782.5, 8.4, 13.3],
			[498.0, -709.5, 17.5, 22.8], [510.5, -709.6, 7.4, 14.2]], 9.0, BRICK, "punched", 2, STONE, GRAVEL)
	kit.box(Vector3(484.2, 0, -752.1), Vector3(10.1, 12.0, 47.5), BRICK)
	## The two-floor wing with arched windows and a glazed top.
	for part: Array in [[549.2, -771.2, 37.8, 32.4], [546.2, -742.6, 31.8, 24.7]]:
		kit.box(Vector3(part[0], 0, part[1]), Vector3(part[2], 8.6, part[3]), BRICK)
		kit.box(Vector3(part[0], 6.6, part[1]), Vector3(part[2] + 0.3, 0.4, part[3] + 0.3), STONE, 0.0, false)
		kit.box(Vector3(part[0], 8.6, part[1]), Vector3(part[2] + 0.4, 0.5, part[3] + 0.4), STONE)
		kit.facade(Vector3(part[0], 9.1, part[1]), Vector3(part[2] - 1.0, 3.6, part[3] - 1.0), GLASS, "curtain", 1, SILVER, GRAVEL)
	for i: int in 6: ## The south wall, looking over the lawn.
		var foot := Vector3(533.0 + i * 5.3, 0.8, -730.3)
		CampusParts.arch(kit, foot, 0.0, Vector2(2.6, 5.4), STONE, 0.1)
		CampusParts.arch(kit, foot + Vector3(0, 0.2, 0.1), 0.0, Vector2(2.1, 5.0), GLASS, 0.1)
		kit.box(foot + Vector3(2.65, -0.8, 0.1), Vector3(0.7, 8.6, 0.5), BRICK, 0.0, false)
	for i: int in 9:
		var foot := Vector3(562.2 if i < 4 else 568.3, 0.8, -751.0 + i * 5.4 if i < 4 else -785.0 + (i - 4) * 5.6)
		CampusParts.arch(kit, foot, 90.0, Vector2(2.6, 5.4), STONE, 0.1)
		CampusParts.arch(kit, foot + Vector3(0.1, 0.2, 0), 90.0, Vector2(2.1, 5.0), GLASS, 0.1)
	## The glass drum in the corner of the tall block and the low wing.
	var drum := Vector3(531.0, 0, -727.0)
	kit.drum(drum, 7.4, 7.4, 13.4, GLASS, SILVER, 20)
	for level: int in 7:
		kit.drum(drum + Vector3.UP * (0.4 + level * 2.15), 7.5, 7.5, 0.22, SILVER, SILVER, 20, false)
	for i: int in 20:
		var a := TAU * i / 20.0
		kit.box(drum + Vector3(sin(a) * 7.42, 0, cos(a) * 7.42), Vector3(0.18, 13.4, 0.18), SILVER, rad_to_deg(a), false)
	kit.box(drum + Vector3(0, 0, 7.4), Vector3(5.2, 2.7, 0.5), SILVER, 0.0, false)
	kit.box(drum + Vector3(0, 0, 7.6), Vector3(4.6, 2.4, 0.3), GLASS.lightened(0.2), 0.0, false)
	kit.box(Vector3(509.8, 17.0, -748.4), Vector3(41.6, 0.6, 55.6), STONE)
	kit.crumb(Vector3(509.8, 17.6, -748.4))
