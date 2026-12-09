extends Node
## T-254 round-2 regression probe (reviewer finding A): the tree-deflected
## top-speed dive onto the resident Ames ground. The round-2 tiled plate
## still let the deflected bird UNDER the lawn: crown deflection at the
## campus spot, then the lawn crossing at (319.6, -284) sank origin
## -0.20 -> -1.10 with 24-56 m of under-lawn sliding (1.6-5.3 s) before
## popping back up. Flies the dive hands-off for a FIXED window without
## breaking at the first grounded tick (the crown itself reads as floor for
## a tick — breaking there is how the round-2 suite row missed this), and
## reports min y, under-plate time, grounded<->air flips and guard resets.
##
##   godot --headless --path . --fixed-fps 60 res://tests/tools/ground_dive_probe.tscn

const TICKS_MAX := 1500
const DIVE_SPEED := 28.8
const DIVE_PITCH_DEG := -33.0
const START_DEFAULT := Vector3(230.0, 70.0, -280.0) ## The campus lawn, the reviewer's spot.

var _world: Node3D
var _player: Player


func _ready() -> void:
	_run()


func _run() -> void:
	var tree := get_tree()
	await tree.process_frame
	_world = (load("res://scenes/ames_world.tscn") as PackedScene).instantiate()
	add_child(_world)
	await tree.physics_frame
	await tree.physics_frame
	_player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	add_child(_player)
	await tree.physics_frame
	## Spots: the reviewer's campus lawn (round 2), its sibling (the -0.33
	## dip), and the round-1 Welch road. DIVE_KNOB=dive flies the round-1
	## cap-speed dive; default is the teleport + hands-off mush drop.
	var start := START_DEFAULT
	var spot := OS.get_environment("DIVE_SPOT")
	if spot != "":
		var parts := spot.split(",")
		start = Vector3(parts[0].to_float(), parts[1].to_float(), parts[2].to_float())
	var shape := (_player.get_node("Shape") as CollisionShape3D).shape as SphereShape3D
	shape.radius = 0.13
	_player.reset_flight(start, -90.0)
	_player.velocity = Vector3.ZERO
	var knob := OS.get_environment("DIVE_KNOB")
	if knob == "dive":
		## The round-1 recipe: nose-down at the cap along the nose.
		_player.rotate_object_local(Vector3.RIGHT, deg_to_rad(DIVE_PITCH_DEG))
		_player.velocity = (-_player.transform.basis.z) * DIVE_SPEED
	## else: the teleport + hands-off read of the round-2 recipe — a mush drop.
	_player.off_world_resets = 0
	var min_y := INF
	var under_ticks := 0
	var flips := 0
	var was_grounded := false
	var verdict := "NO VERDICT"
	for i in TICKS_MAX:
		await tree.physics_frame
		var p := _player.global_position
		min_y = minf(min_y, p.y)
		if p.y < 0.0:
			under_ticks += 1
		if _player.is_grounded != was_grounded:
			flips += 1
			was_grounded = _player.is_grounded
		if i < 8 or i % 30 == 0 or p.y < 0.3:
			print("DIVE i=%d p=(%.1f, %.3f, %.1f) vy=%.2f floor=%s grounded=%s resets=%d" % [
					i, p.x, p.y, p.z, _player.velocity.y, _player.is_on_floor(),
					_player.is_grounded, _player.off_world_resets])
		if _player.off_world_resets > 0:
			verdict = "TUNNELED (guard fired)"
			break
		if i > 600 and absf(_player.velocity.y) < 0.01 and _player.is_grounded \
				and p.y > -0.02:
			verdict = "SETTLED (rest y %.3f)" % p.y
			break
	print("DIVE RESULT: %s | min y %.3f | under-plate ticks %d (%.2f s) | flips %d | resets %d" % [
			verdict, min_y, under_ticks, under_ticks / 60.0, flips,
			_player.off_world_resets])
	print("DIVE DONE")
	tree.quit(0)
