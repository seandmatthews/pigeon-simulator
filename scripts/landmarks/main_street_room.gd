class_name MainStreetRoom
extends RefCounted
## One shop front of downtown's Main Street: a "commercial room" of brick with a
## glass shop below, sash windows above, and its own parapet, cornice and awning.

const RED := Color("#B0523A")
const WINE := Color("#8C4738")
const ROSE := Color("#B8654F")
const ORANGE := Color("#C77B45")
const YELLOW := Color("#D6A961")
const BUFF := Color("#CDB28A")
const CREAM := Color("#EADFC6")
const WHITE := Color("#F1ECE0")
const GREY := Color("#C4C2B9")
const PLUM := Color("#8D545A")

const NO_AWNING := Color(0, 0, 0, 0)
const GREEN_AWNING := Color("#2C7A58")
const RED_AWNING := Color("#C03530")
const PLUM_AWNING := Color("#7A3548")

## A pub's shop front: dark window frames, posts and sign board, and no awning.
const PUB := Color("#5C6468") ## The facade's dark metal trim.
const PUB_BOARD := Color("#23262A")

const STONE := Color("#E3D8C2")
const TILE := Color("#B9573A")
const TAR := Color("#77756F")
const FLOORS: Array[float] = [0.0, 5.4, 9.6, 13.2] ## Roof height by number of floors.


static func build(kit: LandmarkKit, room: Array) -> void:
	var out := 1.0 if room[0] == "north" else -1.0 ## Towards the street.
	var x: float = room[1]
	var front: float = room[2]
	var width: float = room[3] + 0.3 ## A hand's breadth over, so neighbours always meet.
	var depth: float = room[4]
	var floors: int = room[5]
	var wall: Color = room[6]
	var top := FLOORS[floors]
	var trim := STONE if wall != CREAM and wall != WHITE else Color("#CFC4AE")
	var pub: bool = room.size() > 9
	kit.facade(Vector3(x, 0, front - out * depth * 0.5), Vector3(width, top, depth), wall,
			"storefront", floors, PUB if pub else trim, TAR)
	if pub: ## The board over the glass hides the facade's striped awnings.
		var inside := width - 1.2 ## Rooms overlap a little; stay off the neighbours.
		kit.box(Vector3(x, 2.6, front + out * 0.04), Vector3(inside, 1.2, 0.18), PUB_BOARD, 0.0, false)
		kit.box(Vector3(x, 0, front + out * 0.04), Vector3(inside, 0.75, 0.18), PUB_BOARD, 0.0, false)
		if room[9] == "brick pub": ## Brick right down to the board, with no stone band.
			kit.box(Vector3(x, 3.8, front + out * 0.03), Vector3(inside, 1.55, 0.14), wall, 0.0, false)
	## The parapet stands above the roof line and gives every room its own top.
	kit.box(Vector3(x, top, front - out * 0.25), Vector3(width, 0.6, 0.5), wall)
	match room[7]:
		"plain":
			kit.box(Vector3(x, top + 0.6, front - out * 0.2), Vector3(width, 0.2, 0.7), trim, 0.0, false)
		"step": ## A raised middle with a stone cap on each level.
			kit.box(Vector3(x, top + 0.6, front - out * 0.25), Vector3(width * 0.45, 0.5, 0.5), wall)
			kit.box(Vector3(x, top + 1.1, front - out * 0.2), Vector3(width * 0.5, 0.2, 0.7), trim, 0.0, false)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(x + side * width * 0.37, top + 0.6, front - out * 0.2),
						Vector3(width * 0.25, 0.18, 0.7), trim, 0.0, false)
		"dentil": ## A deep cornice on a row of blocks.
			kit.box(Vector3(x, top + 0.3, front + out * 0.1), Vector3(width, 0.45, 1.1), trim)
			for i: int in 7:
				kit.box(Vector3(x + (i - 3) * width / 7.0, top - 0.05, front + out * 0.2),
						Vector3(width / 16.0, 0.35, 0.4), trim, 0.0, false)
		"corbel": ## Brick stepping out under the coping.
			for i: int in 3:
				kit.box(Vector3(x, top - 0.5 + i * 0.3, front + out * (0.06 + i * 0.1)),
						Vector3(width, 0.3, 0.3), wall.darkened(0.14 * (i % 2)), 0.0, false)
			kit.box(Vector3(x, top + 0.6, front - out * 0.1), Vector3(width, 0.22, 0.9), trim, 0.0, false)
		"arch": ## A row of little round arches under the coping.
			for i: int in 6:
				CampusParts.arch(kit, Vector3(x + (i - 2.5) * width / 6.4, top - 0.75, front),
						0.0 if out > 0.0 else 180.0, Vector2(width / 8.0, 0.9), trim, 0.12)
			kit.box(Vector3(x, top + 0.6, front - out * 0.1), Vector3(width, 0.25, 0.9), trim, 0.0, false)
		"tile": ## A little red tiled hip along the street edge.
			kit.hull(Vector3(x, top + 0.2, front - out * 0.2),
					[Vector3(-width * 0.5, 0, -1.0), Vector3(width * 0.5, 0, -1.0),
					Vector3(width * 0.5, 0, 1.0), Vector3(-width * 0.5, 0, 1.0)],
					[Vector3(-width * 0.44, 1.1, -0.1), Vector3(width * 0.44, 1.1, -0.1),
					Vector3(width * 0.44, 1.1, 0.1), Vector3(-width * 0.44, 1.1, 0.1)], TILE, TILE)
	var awning: Color = room[8]
	if awning.a > 0.0:
		var half := width * 0.42
		kit.hull(Vector3(x, 2.65, front), [Vector3(-half, 0, 0), Vector3(half, 0, 0),
				Vector3(half, 0, out * 1.5), Vector3(-half, 0, out * 1.5)],
				[Vector3(-half, 0.9, 0), Vector3(half, 0.9, 0), Vector3(half, 0.12, out * 1.5),
				Vector3(-half, 0.12, out * 1.5)], awning, awning, 0.0, false)
