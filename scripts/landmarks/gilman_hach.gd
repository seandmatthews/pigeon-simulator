extends RefCounted
## The chemistry halls. Gilman (1914): red brick over a stone base, tall dark
## windows, a stone doorway, open courts, and a thicket of thin steel flues on the
## roof. Hach (2010): brick with a great curved corner of blue glass under a metal
## top floor. Plans: OSM ways 183214584 and 183213421; 16 and 17 m from the facts
## table; looks from one photograph of each. Which corner of Hach curves is
## estimated.

const NAME := "GilmanHach"
const AT := Vector2(130.0, -738.8)
const REPLACES: Array[String] = ["way/183214584", "way/183213421"]
const HEIGHT := 22.5

const BRICK := Color("#AE5F48")
const HACH := Color("#A24E3E")
const STONE := Color("#E9DEC4")
const GLASS := Color("#8CBAD2")
const DARK := Color("#46525A")
const METAL := Color("#C5C9CC")


static func build(kit: LandmarkKit) -> void:
	kit.frame(Vector2.ZERO)
	var plan: Array = [[128.5, -739.4, 39.9, 87.0], [157.4, -767.6, 19.0, 19.4], [99.1, -767.6, 19.0, 19.4],
			[157.4, -736.4, 19.0, 17.4], [99.1, -736.4, 19.0, 17.4], [159.4, -705.0, 26.0, 18.1], [99.1, -704.9, 19.0, 18.1]]
	CampusParts.wings(kit, plan, 15.6, BRICK, "punched", 4, STONE, Color("#A9A49C"))
	for w: Array in plan:
		kit.box(Vector3(w[0], 0, w[1]), Vector3(w[2] + 0.4, 2.0, w[3] + 0.4), STONE)
		kit.box(Vector3(w[0], 13.4, w[1]), Vector3(w[2] + 0.2, 0.4, w[3] + 0.2), STONE, 0.0, false)
	for x: float in [112.0, 145.0]: ## Plain brick towers at the front corners.
		kit.box(Vector3(x, 0, -697.0), Vector3(8.0, 17.6, 8.0), BRICK)
		kit.box(Vector3(x, 15.4, -697.0), Vector3(8.2, 0.4, 8.2), STONE, 0.0, false)
	CampusParts.portico(kit, Vector3(128.5, 0, -696.0), 0.0, 13.0, 4.0, 1.6, 5.6, 4, 0.4, 1.2, STONE, STONE)
	for i: int in 34: ## The flues.
		var x := 112.0 + (i % 6) * 6.6 + (i / 6 % 2) * 2.0
		var z := -778.0 + (i / 6) * 13.0
		kit.box(Vector3(x, 15.6, z), Vector3(0.32, 4.6 + (i * 7 % 5) * 0.55, 0.32), METAL, 0.0, false)
	## Hach.
	kit.facade(Vector3(40.0, 0, -819.4), Vector3(57.0, 13.4, 41.0), HACH, "punched", 3, STONE, Color("#D9D6CC"))
	kit.box(Vector3(40.0, 13.4, -821.0), Vector3(48.0, 3.6, 32.0), METAL)
	var bow := Vector3(14.0, 0, -813.0)
	kit.drum(bow, 14.6, 14.6, 13.8, GLASS, METAL, 28)
	kit.drum(bow, 14.7, 14.7, 0.9, STONE, STONE, 28, false)
	for i: int in 9:
		kit.drum(bow + Vector3.UP * (2.6 + i * 1.35), 14.72, 14.72, 0.16 if i % 3 else 0.5, METAL, METAL, 28, false)
	kit.drum(bow + Vector3.UP * 13.8, 15.1, 15.1, 0.6, METAL, METAL, 28)
	kit.crumb(Vector3(128.0, 15.6, -742.0))
