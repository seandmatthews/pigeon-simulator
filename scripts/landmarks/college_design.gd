extends RefCounted
## The College of Design (1978): two narrow five-storey boxes of buff concrete
## and window ribbons, set at 45 degrees to the campus with a barrel of glass over
## the atrium between them, and the big blue steel sculpture on the lawn. Plan:
## OSM relation 11697605 and a USGS aerial; looks from the college's photographs.
## Height is five floors at 3.8 m. The sculpture's spot on the lawn is estimated.

const NAME := "CollegeOfDesign"
const AT := Vector2(-248.9, -641.2)
const REPLACES: Array[String] = ["relation/11697605"]
const HEIGHT := 23.6

const BUFF := Color("#D6C6A8")
const GLASS := Color("#7C98A6")
const VAULT := Color("#BFE0E6")
const FRAME := Color("#4B5257")
const BLUE := Color("#1F6FB8")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT, rad_to_deg(0.7782))
	for z: float in [-10.6, 10.6]:
		kit.box(Vector3(0, 0, z), Vector3(76.0, 19.4, 10.4), BUFF)
		for level: int in 5: ## Ribbons round both long faces and the ends.
			var y := 1.5 + level * 3.7
			kit.box(Vector3(0, y, z + signf(z) * 5.2), Vector3(70.0, 1.6, 0.16), GLASS, 0.0, false)
			for i: int in 14:
				kit.box(Vector3(-32.5 + i * 5.0, y, z + signf(z) * 5.3), Vector3(0.24, 1.6, 0.14), BUFF, 0.0, false)
	kit.box(Vector3.ZERO, Vector3(73.0, 17.6, 11.0), VAULT)
	kit.vault(Vector3.UP * 17.6, Vector3(73.0, 6.0, 10.8), VAULT, VAULT)
	for i: int in 13: ## The vault's dark ribs.
		var x := -36.0 + i * 6.0
		for n: int in 8:
			var a := PI * n / 8.0
			var b := PI * (n + 1) / 8.0
			kit.beam(Vector3(x, 17.6 + sin(a) * 5.85, -cos(a) * 5.4), Vector3(x, 17.6 + sin(b) * 5.85, -cos(b) * 5.4), 0.28, FRAME)
	for x: float in [-41.0, 41.0]: ## Stair towers at the ends.
		kit.box(Vector3(x, 0, 4.0 * signf(x)), Vector3(8.0, 21.0, 11.0), BUFF)
	kit.box(Vector3(10.0, 0, 20.5), Vector3(16.0, 4.0, 10.0), BUFF) ## The low entrance.
	kit.box(Vector3(10.0, 0.6, 25.6), Vector3(12.0, 2.8, 0.2), GLASS, 0.0, false)
	## The sculpture: two leaning blue prisms and the folded arm between them.
	kit.frame(Vector2(-204.0, -622.0), 40.0)
	kit.hull(Vector3(-6.0, 0, 0), [Vector3(-1.4, 0, -1.2), Vector3(1.4, 0, -1.2), Vector3(1.4, 0, 1.2), Vector3(-1.4, 0, 1.2)],
			[Vector3(-0.4, 7.0, -1.2), Vector3(3.0, 7.8, -1.2), Vector3(3.0, 7.8, 1.2), Vector3(-0.4, 7.0, 1.2)], BLUE, BLUE.lightened(0.2))
	kit.hull(Vector3(4.6, 0, 0), [Vector3(-1.0, 0, -1.4), Vector3(2.0, 0, -1.4), Vector3(2.0, 0, 1.4), Vector3(-1.0, 0, 1.4)],
			[Vector3(-2.8, 9.0, -1.4), Vector3(1.4, 9.4, -1.4), Vector3(1.4, 9.4, 1.4), Vector3(-2.8, 9.0, 1.4)], BLUE, BLUE.lightened(0.2))
	kit.beam(Vector3(-4.4, 5.4, 0), Vector3(-1.2, 2.0, 0), 1.9, BLUE.darkened(0.12), true)
	kit.beam(Vector3(-1.2, 2.0, 0), Vector3(3.6, 5.0, 0), 1.9, BLUE.darkened(0.06), true)
	kit.beam(Vector3(5.4, 8.6, 0), Vector3(13.0, 0.6, 0), 2.0, BLUE.darkened(0.15), true)
	kit.frame(AT, rad_to_deg(0.7782))
	kit.crumb(Vector3(0.0, 19.4, 12.0))
