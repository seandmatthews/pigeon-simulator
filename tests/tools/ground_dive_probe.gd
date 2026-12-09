extends Node
## T-254 round-1 regression probe (reviewer finding 1): the top-speed
## hands-off dive (the flight model's own cap, 28.8 m/s at -33 deg) onto the
## resident Ames ground, flown for BOTH collider radii in one run with the
## per-tick contact trace and an underground collider survey. This is the
## diagnostic that isolated the tunnel: on the round-1 branch the seated
## r 0.13 sphere crossed the world-wide plate box's top face with NO sweep
## hit, touched floor once, then lost it and sank out of the 1 m plate
## (lateral recovery jitter, "SANK PAST -1.5") while the legacy r 0.3 floored
## immediately — and the survey showed only the plate itself down there. The
## fix (AmesWorld.GROUND_TILE/GROUND_SEAT: modest tiled boxes at the lawn
## line) is machine-pinned by the `ground_plate_holds_fast_diver` suite row;
## this probe remains the both-radii A/B tool.
##
##   godot --headless --path . --fixed-fps 60 res://tests/tools/ground_dive_probe.tscn

const TICKS_MAX := 900
const DIVE_SPEED := 28.8
const DIVE_PITCH_DEG := -33.0
const START := Vector3(150.0, 70.0, -213.0) ## Welch road, the reviewer's repro.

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
	for radius: float in [0.13, 0.3]:
		await _dive(radius)
	_survey_underground()
	print("DIVE DONE")
	tree.quit(0)


## One dive: force the collider radius, drop the bird into the steady dive
## attitude and let its own flight state machine run to a verdict.
func _dive(radius: float) -> void:
	var tree := get_tree()
	var shape := (_player.get_node("Shape") as CollisionShape3D).shape as SphereShape3D
	shape.radius = radius
	_player.reset_flight(START, -90.0)
	_player.velocity = Vector3.ZERO
	## The stall code drops the nose with NEGATIVE right-axis rotation.
	_player.rotate_object_local(Vector3.RIGHT, deg_to_rad(DIVE_PITCH_DEG))
	_player.velocity = (-_player.transform.basis.z) * DIVE_SPEED
	_player.off_world_resets = 0
	var verdict := "NO VERDICT"
	for i in TICKS_MAX:
		await tree.physics_frame
		var p := _player.global_position
		if i < 6 or (p.y < 6.0 and p.y > -1.5):
			var cols := ""
			for k in _player.get_slide_collision_count():
				var c := _player.get_slide_collision(k)
				cols += " [%s/%s]" % [c.get_collider().name,
						(c.get_collider() as Node).get_parent().name]
			print("DIVE r=%.2f i=%d p=%s vel=%s floor=%s resets=%d cols=%s" % [
					radius, i, p, _player.velocity, _player.is_on_floor(),
					_player.off_world_resets, cols])
		if p.y < -1.5 and not _player.is_grounded:
			verdict = "SANK PAST -1.5"
			break
		if _player.off_world_resets > 0:
			verdict = "TUNNELED (guard fired)"
			break
		if _player.is_grounded:
			verdict = "LANDED (rest y %.3f at %s)" % [p.y, p]
			break
	print("DIVE r=%.2f RESULT: %s" % [radius, verdict])
	await tree.physics_frame


## Name everything whose shape overlaps a 2 m sphere at the impact point.
func _survey_underground() -> void:
	var space := _player.get_world_3d().direct_space_state
	var params := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.0
	params.shape = sphere
	params.transform = Transform3D(Basis.IDENTITY, START + Vector3(95.0, -0.5, 0.0))
	params.collision_mask = 0xFFFFFFFF
	var hits := space.intersect_shape(params, 32)
	print("DIVE SURVEY underground near the impact point r2: %d hits" % hits.size())
	for h in hits:
		var col := h["collider"] as CollisionObject3D
		print("DIVE SURVEY hit %s (%s) owner %s layer %d" % [
				col.name, col.get_class(), col.get_parent().name,
				col.collision_layer])
