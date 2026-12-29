extends RefCounted
## The city power plant at the end of Main Street: two tall pale stacks (64 and
## 61 m), stepped metal halls, a bank of round cooling cells breathing steam, and
## a silver tank. Plans: OSM ways 237834119, 237834150, 237834138, 1104010142.
## The heights and mouths of the stacks and cells are from the state air permit;
## the second stack's place, the halls' heights and all colours are estimates,
## since the only photographs found show the plant by night.

const NAME := "PowerPlant"
const AT := Vector2(3451.2, -303.7)
const REPLACES: Array[String] = ["way/237834119", "way/237834150", "way/237834138", "way/1104010142"]
const HEIGHT := 64.0

const METAL := Color("#CFD6D2")
const BLUE := Color("#8FA9B8")
const BASE := Color("#E2D8C2")
const CONCRETE := Color("#DDD8CB")
const DARK := Color("#7C828A")
const STEAM := Color("#FCFDFE")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var roof := Color("#A9A79F")
	kit.facade(Vector3(3440.4, 0, -290.7), Vector3(52.6, 19.0, 33.9), METAL, "few", 3, BLUE, roof)
	kit.facade(Vector3(3437.9, 0, -323.2), Vector3(47.6, 26.0, 31.1), METAL, "few", 4, BLUE, roof)
	kit.facade(Vector3(3446.0, 26.0, -322.0), Vector3(22.0, 8.0, 18.0), BLUE, "ribbon", 2, METAL, roof)
	kit.facade(Vector3(3483.4, 0, -280.1), Vector3(33.4, 12.0, 12.7), METAL, "few", 2, BLUE, roof)
	kit.facade(Vector3(3430.7, 0, -269.0), Vector3(33.2, 8.0, 9.4), BASE, "punched", 2, BLUE, roof)
	kit.facade(Vector3(3408.2, 0, -276.2), Vector3(11.8, 10.0, 23.8), BASE, "few", 2, BLUE, roof)
	kit.facade(Vector3(3428.5, 0, -340.9), Vector3(28.9, 7.0, 4.5), BASE, "punched", 2, BLUE, roof)
	for hall: Array in [[3440.4, -290.7, 53.0, 34.3], [3437.9, -323.2, 48.0, 31.5]]:
		kit.box(Vector3(hall[0], 0, hall[1]), Vector3(hall[2], 4.0, hall[3]), BASE)
	_stack(kit, Vector3(3489.0, 0, -290.0), 64.0, 3.1, 1.75)
	_stack(kit, Vector3(3507.0, 0, -272.0), 61.0, 2.6, 1.3)
	## The sloped coal conveyor climbing to the boiler hall.
	kit.beam(Vector3(3481.6, 2.5, -306.0), Vector3(3456.0, 30.0, -322.0), 2.6, BLUE, true)
	for t: float in [0.3, 0.65]:
		var at := Vector3(3481.6, 2.5, -306.0).lerp(Vector3(3456.0, 30.0, -322.0), t)
		kit.box(Vector3(at.x, 0, at.z), Vector3(0.7, at.y - 0.8, 0.7), DARK)
	kit.box(Vector3(3481.6, 0, -305.4), Vector3(19.7, 5.0, 9.4), BASE, 45.0)
	kit.drum(Vector3(3485.8, 0, -325.5), 5.4, 5.4, 11.0, METAL, METAL, 20)
	kit.drum(Vector3(3485.8, 11.0, -325.5), 5.4, 0.4, 1.4, METAL, METAL, 20)
	_cooling(kit)
	kit.crumb(Vector3(3430.0, 26.0, -330.0))


## A tapering round stack with dark bands and a railed walk near the top.
static func _stack(kit: LandmarkKit, foot: Vector3, height: float, wide: float, narrow: float) -> void:
	kit.drum(foot, wide, narrow, height, CONCRETE, Color("#3C3E42"), 16)
	for t: float in [0.86, 0.95]:
		var r := lerpf(wide, narrow, t) + 0.12
		kit.drum(foot + Vector3.UP * height * t, r, r, height * 0.035, Color("#C2503C"), Color("#C2503C"), 16, false)
	var walk := lerpf(wide, narrow, 0.8)
	kit.drum(foot + Vector3.UP * height * 0.8, walk + 1.0, walk + 1.0, 0.25, DARK, DARK, 16)


## Five round cells on their louvred halls, each with a cotton-wool puff.
static func _cooling(kit: LandmarkKit) -> void:
	for bank: Array in [[-301.6, 2], [-273.6, 3]]:
		var count: int = bank[1]
		var length := count * 9.6 + 1.0
		kit.box(Vector3(3390.4, 0, bank[0]), Vector3(14.0, 11.0, length), BLUE)
		for i: int in 5: ## Louvres.
			kit.box(Vector3(3390.4, 1.4 + i * 1.9, bank[0]), Vector3(14.5, 0.5, length + 0.5), METAL, 0.0, false)
		for i: int in count:
			var at := Vector3(3390.4, 11.0, float(bank[0]) + (i - (count - 1) * 0.5) * 9.6)
			kit.drum(at, 4.9, 4.25, 7.7, METAL, DARK, 18)
			kit.drum(at + Vector3.UP * 7.2, 4.6, 4.6, 0.5, CONCRETE, DARK, 18)
			var lean := 1.0 + 0.35 * (i % 2)
			for puff: Vector3 in [Vector3(0.6, 7.4, 3.4), Vector3(3.0, 11.0, 4.4), Vector3(6.6, 15.4, 5.4)]:
				kit.dome(at + Vector3(puff.x * lean, puff.y, -puff.x * 0.4), puff.z, puff.z * 1.35, STEAM, 9, 4, false)
