extends RefCounted
## The Fountain of the Four Seasons (Christian Petersen, 1941), on the walk
## between the Memorial Union and the Campanile: a turquoise pool inside a wide
## stone rim, a raised bowl in the middle and four kneeling figures round it.
## Site: OSM. The pool's 12 m width is estimated from people sitting on it.
## The low curved stone wall across Union Drive is the campus entry wall.

const NAME := "FourSeasons"
const AT := Vector2(348.9, -174.5)
const REPLACES: Array[String] = []
const HEIGHT := 5.2

const STONE := Color("#E2D3B8")
const WATER := Color("#5FD6CC")
const FIGURE := Color("#D9C39C")
const SPRAY := Color("#EFFBFC")
const PAVER := Color("#C99A7E")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.patch(_circle(13.0, 24), 0.05, PAVER)
	kit.drum(Vector3.ZERO, 6.4, 6.4, 0.55, STONE, STONE, 28)
	kit.drum(Vector3(0, 0.55, 0), 5.6, 5.6, 0.03, WATER, WATER, 28, false)
	kit.drum(Vector3(0, 0.5, 0), 2.0, 2.15, 0.95, STONE, STONE, 16)
	kit.drum(Vector3(0, 1.45, 0), 1.85, 1.85, 0.03, WATER, WATER, 16, false)
	for i: int in 4:
		var turn := 90.0 * i
		var at := CampusParts.point(Vector3.ZERO, turn, 0, 0.5, 2.7)
		kit.box(at, Vector3(1.3, 0.35, 1.2), STONE, turn, false)
		## Folded legs, a bowed body, a round head.
		kit.box(CampusParts.point(at, turn, 0, 0.35, 0.1), Vector3(1.0, 0.5, 1.0), FIGURE, turn, false)
		kit.drum(CampusParts.point(at, turn, 0, 0.8, -0.15), 0.46, 0.3, 0.95, FIGURE, FIGURE, 10, false)
		kit.dome(CampusParts.point(at, turn, 0, 1.6, 0.0), 0.3, 0.5, FIGURE.darkened(0.12), 10, 3, false)
	kit.drum(Vector3(0, 1.4, 0), 0.32, 0.1, 3.0, SPRAY, SPRAY, 8, false)
	kit.dome(Vector3(0, 4.1, 0), 0.55, 1.1, SPRAY, 8, 3, false)
	for i: int in 8:
		var a := TAU * i / 8.0 + 0.2
		var dir := Vector3(sin(a), 0, cos(a))
		kit.beam(Vector3(0, 2.2, 0) + dir * 0.2, Vector3(0, 2.0, 0) + dir * 1.0, 0.09, SPRAY)
		kit.beam(Vector3(0, 2.0, 0) + dir * 1.0, Vector3(0, 1.5, 0) + dir * 1.6, 0.09, SPRAY)
	for i: int in 5: ## Stone benches round the north side.
		var turn := 126.0 + 27.0 * i
		kit.box(CampusParts.point(Vector3.ZERO, turn, 0, 0, 11.0), Vector3(3.6, 0.5, 0.7), STONE, turn)
	for i: int in 9: ## The entry wall, in chords of a shallow curve.
		var a := deg_to_rad(-20.0 + 5.0 * i)
		kit.box(Vector3(-4.0 + sin(a) * 36.0, 0, 4.5 - cos(a) * 36.0), Vector3(3.3, 1.5, 0.8), STONE,
				-rad_to_deg(a))
	kit.crumb(Vector3(0, 0.55, 6.0))


static func _circle(radius: float, sides: int) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i: int in sides:
		ring.append(Vector2(sin(TAU * i / sides), cos(TAU * i / sides)) * radius)
	return ring
