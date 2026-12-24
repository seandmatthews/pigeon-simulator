class_name ButterflySwarm
extends Node3D
## (T-298) The Reiman butterflies' draw: three MultiMeshes — a body, a left
## wing and a right wing per butterfly — so eight accents draw in THREE calls
## where each drew six of its own (48, over 24 materials). Each `Butterfly`
## node still works out its own pose and writes its slot's three transforms
## here (`write`); the meshes are baked once (`MeshKit.bake`: each body's two
## boxes in one surface, each wing's face and edge band in one) and the three
## MultiMeshes share one material.
##
## The scope guard is structural, the butterflies' own: no physics body, no
## area — collision_layer stays 0. DRESSING, not a system.

const ROUGHNESS := 0.8 ## Every part's material had it; now the one material does.

## (T-298) The draw horizon, the parts' own former range.
const VIS_RANGE_DESKTOP := 120.0
const VIS_RANGE_MOBILE := 80.0

var _bodies: MultiMesh
var _wings_l: MultiMesh
var _wings_r: MultiMesh

## Baked once; the first swarm builds them.
static var _body_mesh: ArrayMesh = null
static var _wing_meshes: Array[ArrayMesh] = []


func _init(count: int) -> void:
	name = "ReimanButterflyMeshes"
	_build_shared_meshes()
	_bodies = _mesh_node("Bodies", _body_mesh, count)
	_wings_l = _mesh_node("WingsL", _wing_meshes[0], count)
	_wings_r = _mesh_node("WingsR", _wing_meshes[1], count)


## One butterfly's slot: its body and its two wings, world-local.
func write(slot: int, body: Transform3D, wing_l: Transform3D, wing_r: Transform3D) -> void:
	_bodies.set_instance_transform(slot, body)
	_wings_l.set_instance_transform(slot, wing_l)
	_wings_r.set_instance_transform(slot, wing_r)


func vis_range() -> float:
	return VIS_RANGE_MOBILE if Game.is_mobile() else VIS_RANGE_DESKTOP


func _mesh_node(node_name: String, mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = vis_range()
	add_child(node)
	return mm


## The body in the butterfly's frame (the caber at the origin, the head
## bead forward) and each wing in its PIVOT's frame (the amber face with the
## edge band a hair behind it), the `side` ±1 signs carrying across.
static func _build_shared_meshes() -> void:
	if _body_mesh != null:
		return
	var caber := BoxMesh.new()
	caber.size = Butterfly.BODY_SIZE
	var head := BoxMesh.new()
	head.size = Vector3(0.02, 0.02, 0.03)
	_body_mesh = MeshKit.bake([
		{"mesh": caber, "xf": Transform3D(Basis.IDENTITY, Vector3.ZERO), "color": Butterfly.COLOR_BODY},
		{"mesh": head, "xf": Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, -0.085)), "color": Butterfly.COLOR_BODY},
	], ROUGHNESS)
	var face := QuadMesh.new()
	face.size = Butterfly.WING_SIZE
	face.orientation = PlaneMesh.FACE_Z ## The card faces ±Z; the flap rocks it.
	var band := QuadMesh.new()
	band.size = Vector2(Butterfly.WING_SIZE.x, Butterfly.WING_SIZE.y * 0.22)
	band.orientation = PlaneMesh.FACE_Z
	_wing_meshes = [
		MeshKit.bake(_wing_parts(face, band, 1.0), ROUGHNESS),
		MeshKit.bake(_wing_parts(face, band, -1.0), ROUGHNESS),
	]


static func _wing_parts(face: Mesh, band: Mesh, side: float) -> Array:
	var turn := Transform3D(Basis(Vector3.BACK, -0.12 * side), Vector3.ZERO) ## The resting backward sweep.
	return [
		{"mesh": face, "xf": Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.055 * side)) * turn,
			"color": Butterfly.COLOR_WING},
		{"mesh": band, "xf": Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.055 * side + 0.004 * side)) * turn,
			"color": Butterfly.COLOR_WING_EDGE},
	]
