class_name BreadCrumb
extends Area3D
## One bread-crumb pickup (T-005), a layer-5 `pickup` area that watches for the
## pigeon (layer 2). Eating is land-and-peck only: the crumb feeds when a
## GROUNDED pigeon is inside its eat radius — flying over, or skidding through
## after a hard touchdown, never feeds. On feeding it emits eaten(amount) and
## frees itself; the spawner re-seeds a fresh crumb elsewhere.
##
## (T-296) Who is inside the eat radius is the area's own knowledge: the
## `body_entered` / `body_exited` signals keep the list, and the physics tick
## runs only while it holds a body. (It used to poll `get_overlapping_bodies()`
## every tick — an array per crumb per tick, forty times a second, for crumbs
## nobody was anywhere near.) The spin and bob are cosmetic and ride render
## frames, and stop past the mesh's own visibility range.

## Fired once, right before freeing: `amount` is the hunger restored. Main
## relays the spawner's crumb_eaten into Hunger.eat.
signal eaten(amount: float)

@export var restore: float = 30.0 ## Hunger restored on eating (Hunger bar units).
@export var spin_rate: float = 1.6 ## Cosmetic spin (rad/s) so crumbs read as pickups from the air.

## Index into City.bread_spots this crumb occupies — the spawner frees the
## spot for respawn when the crumb is eaten. -1 for hand-placed crumbs.
var spot_index: int = -1

## (T-114) The favor this crumb's theft is worth, stamped at spawn: café
## TABLE crumbs cost the locals' favor, tailgate crumbs pay the visitors',
## everything else is nobody's. 0 = the crumb carries no ownership — the
## spawner only emits `crumb_favor` when this is non-zero.
var favor_delta: int = 0

var _consumed: bool = false
var _time: float = 0.0

## The bodies inside the eat radius, in the order they entered.
var _inside: Array[Node3D] = []
## The camera read every ANIM_CHECK_FRAMES render frames, null on a rig
## without one (headless) — then the spin always runs.
var _camera: Camera3D = null
var _frames_to_camera_check: int = 0

const ANIM_CHECK_FRAMES := 20 ## How often a crumb asks where the camera is.

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_physics_process(false) ## Nothing inside yet: nothing to check.


## Runs only while a body sits inside the eat radius — the signals switch it
## on and off.
func _physics_process(_delta: float) -> void:
	if _consumed:
		return
	for body: Node3D in _inside:
		if is_instance_valid(body) and body is Player and body.is_grounded:
			_consumed = true
			eaten.emit(restore)
			queue_free()
			return


## The cosmetic spin and bob. Render frames, not physics ticks: nothing reads
## them, and they should not cost a tick. Past the mesh's visibility range the
## crumb is not drawn, so the writes stop there.
func _process(delta: float) -> void:
	_time += delta
	_frames_to_camera_check -= 1
	if _frames_to_camera_check <= 0:
		_frames_to_camera_check = ANIM_CHECK_FRAMES
		_camera = get_viewport().get_camera_3d() if is_inside_tree() else null
	if _camera != null and _mesh.visibility_range_end > 0.0 \
			and _camera.global_position.distance_squared_to(global_position) \
					> _mesh.visibility_range_end * _mesh.visibility_range_end:
		return
	_mesh.rotation.y = spin_rate * _time
	_mesh.position.y = 0.04 + 0.03 * sin(_time * 2.6)


func _on_body_entered(body: Node3D) -> void:
	if _consumed:
		return
	_inside.append(body)
	set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	_inside.erase(body)
	if _inside.is_empty():
		set_physics_process(false)
