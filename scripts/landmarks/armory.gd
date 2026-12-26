extends RefCounted
## The Armory: a drill hall in tan brick under one great rust-red steel arch
## (the 150 ft clear span Day records, running north and south over the 210 ft
## shed), a dark skylit monitor on its crown, and the 1941 flat-roofed addition
## along its west side. Plan: OSM way 162986350; the arch, the monitor and the
## roof's colour from a USGS aerial and Day's account (steel arches, 150 x 210
## ft); the rise, the wall colour and the rust shade are estimates, for no
## photograph from the ground was found.

const NAME := "Armory"
const AT := Vector2(-64.9, -761.9)
const REPLACES: Array[String] = ["way/162986350"]
const HEIGHT := 18.4

const TAN := Color("#C9A880")
const STONE := Color("#EADFC8")
const RUST := Color("#B35B3E") ## The arch roof: rust red, not orange.
const DARK := Color("#59616B")
const GLASS := Color("#CFE4EA")


static func build(kit: LandmarkKit) -> void:
	kit.frame(AT)
	kit.facade(Vector3.ZERO, Vector3(62.8, 8.6, 71.6), TAN, "punched", 2, STONE, Color("#D9D6CC"))
	kit.box(Vector3(0, 8.6, 0), Vector3(63.2, 0.5, 72.0), STONE)
	## The drill shed's arch: 45.7 m clear span, springing at the wall head, its ends in tan.
	var hall := Vector3(8.5, 9.1, 0.0)
	kit.vault(hall, Vector3(62.0, 8.2, 45.7), RUST, TAN, 90.0, 0.0, 16)
	## The monitor on the crown: a dark box with a row of skylights either side.
	kit.box(hall + Vector3(0, 7.4, 0), Vector3(9.0, 1.6, 56.0), DARK)
	kit.box(hall + Vector3(0, 8.9, 0), Vector3(9.6, 0.3, 56.6), DARK.lightened(0.1))
	for i: int in 8:
		for side: float in [-1.0, 1.0]:
			kit.box(hall + Vector3(side * 4.6, 7.6, -24.5 + i * 7.0), Vector3(0.2, 1.2, 4.4), GLASS, 0.0, false)
	for facing: float in [0.0, 180.0]: ## Each end: a stone-edged gable with one great arched window.
		var foot := CampusParts.point(Vector3.ZERO, facing, 0, 0, 35.8)
		for side: float in [-1.0, 1.0]:
			kit.box(CampusParts.point(foot, facing, side * 13.0, 0, 0.3), Vector3(4.0, 11.0, 1.6), TAN, facing)
			kit.box(CampusParts.point(foot, facing, side * 13.0, 11.0, 0.3), Vector3(4.6, 0.6, 2.2), STONE, facing)
		CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, 0.1), facing, Vector2(9.0, 8.2), STONE, 0.2)
		CampusParts.arch(kit, CampusParts.point(foot, facing, 0, 0, 0.25), facing, Vector2(7.6, 7.4), DARK, 0.15)
	kit.crumb(Vector3(-22.0, 9.1, 0.0)) ## The flat roof of the west addition.
