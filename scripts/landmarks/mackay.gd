extends RefCounted
## MacKay Hall (1911, doubled 1926): a 124 m limestone range along the lawn's
## north side under a dark slate roof, its centre stepping forward to the south,
## with Christian Petersen's little Marriage Ring pool in front.
## Plan: OSM way 158023238 and fountain node 840622956; the roof colour is from
## an aerial. No photograph of the front was found, so its heights (four rows of
## windows, as at Curtiss) and doorway are estimates.

const NAME := "MacKay"
const AT := Vector2(301.5, -643.7)
const REPLACES: Array[String] = ["way/158023238"]
const HEIGHT := 21.4

const STONE := Color("#DCD0B6")
const TRIM := Color("#EFE7D3")
const SLATE := Color("#59616C")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var top := 15.2
	for wing: Array in [[262.5, 45.6, -647.0, 17.6], [340.0, 47.0, -647.6, 19.0]]:
		kit.facade(Vector3(wing[0], 0, wing[2]), Vector3(wing[1], top, wing[3]), STONE, "punched", 4, TRIM)
		kit.box(Vector3(wing[0], 0, wing[2]), Vector3(wing[1] + 0.8, 2.8, wing[3] + 0.8), Color("#BBAE93"))
		kit.box(Vector3(wing[0], top, wing[2]), Vector3(wing[1] + 1.2, 0.5, wing[3] + 1.2), TRIM)
		kit.hip(Vector3(wing[0], top + 0.5, wing[2]), Vector3(wing[1], 4.2, wing[3]), SLATE,
				wing[1] - 14.0)
		for i: int in 5:
			CampusParts.dormer(kit, Vector3(wing[0] - 16.0 + i * 8.0, top + 1.2, wing[2] + wing[3] * 0.36),
					0.0, Vector3(2.0, 1.7, 2.4), TRIM, SLATE, TRIM)
	kit.facade(Vector3(301.0, 0, -643.6), Vector3(31.4, top + 1.2, 33.2), STONE, "punched", 4, TRIM)
	kit.box(Vector3(301.0, top + 1.2, -643.6), Vector3(32.4, 0.6, 34.2), TRIM)
	kit.hip(Vector3(301.0, top + 1.8, -643.6), Vector3(31.4, 4.4, 33.2), SLATE, 6.0)
	kit.box(Vector3(301.0, 0, -626.6), Vector3(9.0, 9.6, 1.6), TRIM)
	kit.gable(Vector3(301.0, 9.6, -626.6), Vector3(1.6, 2.2, 9.0), TRIM, TRIM, 90.0, 0.2, false)
	CampusParts.arch(kit, Vector3(301.0, 1.2, -625.8), 0.0, Vector2(4.2, 7.2), CampusParts.DARK)
	for i: int in 4:
		kit.box(Vector3(301.0, 0, -625.4 + i * 0.7), Vector3(8.0, 1.2 - i * 0.3, 0.7), TRIM)
	## The Marriage Ring: a round pool with three toddlers at the water's edge.
	var pool := Vector3(299.0, 0, -604.0)
	kit.drum(pool, 4.4, 4.4, 0.5, TRIM, TRIM, 20)
	kit.drum(pool + Vector3.UP * 0.5, 3.8, 3.8, 0.04, Color("#6CCBC4"), Color("#6CCBC4"), 20, false)
	for a: float in [0.3, 2.3, 4.3]:
		var foot := pool + Vector3(sin(a) * 4.1, 0.5, cos(a) * 4.1)
		kit.dome(foot, 0.42, 0.75, Color("#C98F5E"), 8, 3, false)
		kit.dome(foot + Vector3.UP * 0.65, 0.27, 0.42, Color("#D9A06C"), 8, 3, false)
	kit.crumb(Vector3(301.0, top + 6.2, -643.6))
