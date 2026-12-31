class_name ShaderPrewarm
extends Node3D
## (T-299) Boot-time WebGL2 shader prewarm rig: mounts tiny 1 cm proxy nodes
## directly inside the active camera's frustum while the stepped boot's loading
## screen is still up so GL Compatibility / WebGL2 compiles and links the lazy
## shader programs for dynamically spawned VFX before flight starts.
##
## Every proxy is a plain visual node (MeshInstance3D / MultiMeshInstance3D /
## GPUParticles3D / Label3D) — never a gameplay scene instance — so nothing
## ever joins `juice_effects`, `poops`, or any physics layer. Main tears this
## node down synchronously before `boot_finished` fires.

const SPLAT_BURST_SCENE: PackedScene = preload("res://scenes/splat_burst.tscn")
const FEATHER_POOF_SCENE: PackedScene = preload("res://scenes/feather_poof.tscn")
const DUST_PUFF_SCENE: PackedScene = preload("res://scenes/dust_puff.tscn")
const HIT_MARKER_SCENE: PackedScene = preload("res://scenes/hit_marker.tscn")
const SCORE_POPUP_SCENE: PackedScene = preload("res://scenes/score_popup.tscn")
const POOP_SCENE: PackedScene = preload("res://scenes/poop.tscn")
const CAR_PAINT_MESH: ArrayMesh = preload("res://assets/generated/models/cars/car_paint.res")

## Probe names mounted by this rig — read by Gate 1b (`shader_prewarm`).
var probe_names: PackedStringArray = PackedStringArray()


func _init() -> void:
	name = "ShaderPrewarm"
	## The rig hangs under the pigeon, which is disabled until the boot ends. A
	## particle node that cannot process never steps, so its process shader
	## would not compile until the first real burst.
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = Vector3(0.0, 0.0, -2.0)
	scale = Vector3.ONE * 0.01
	_build_probes()


func probe_count() -> int:
	return probe_names.size()


func _build_probes() -> void:
	_add_particle_probe("SplatBurst", SPLAT_BURST_SCENE)
	_add_particle_probe("FeatherPoof", FEATHER_POOF_SCENE)
	_add_particle_probe("DustPuff", DUST_PUFF_SCENE)
	_add_particle_probe("HitMarker", HIT_MARKER_SCENE)
	_add_poop_probes()
	_add_score_popup_probe()
	_add_car_honk_probe()
	_add_quad_probe("SplashRing", SplashRing.make_material(0.42))
	_add_updraft_probe()
	_add_sign_probes()
	_add_ames_materials_probes()


## Reads `process_material` and `draw_pass_1` off a throwaway scene instance
## (never added to the tree, so `OneShotBurst._ready()` never runs and
## `juice_effects` is untouched) into a plain 1-particle GPUParticles3D.
func _add_particle_probe(probe_name: String, scene: PackedScene) -> void:
	var proto := scene.instantiate() as GPUParticles3D
	if proto == null:
		return
	var proc_mat: Material = proto.process_material
	var draw_mesh: Mesh = proto.draw_pass_1
	proto.free()
	var particles := GPUParticles3D.new()
	particles.name = probe_name
	particles.amount = 1
	particles.lifetime = 0.25
	particles.one_shot = true
	particles.fixed_fps = 0 ## Step on every drawn frame; the boot only draws a few.
	particles.explosiveness = 1.0
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.process_material = proc_mat
	particles.draw_pass_1 = draw_mesh
	particles.emitting = true
	add_child(particles)
	probe_names.append(probe_name)


## Reads the ball (opaque + emission) and decal (alpha + unshaded) meshes off
## a throwaway `poop.tscn` instance — never added to the tree or `poops`.
func _add_poop_probes() -> void:
	var proto := POOP_SCENE.instantiate()
	var ball := proto.get_node_or_null("BallMesh") as MeshInstance3D
	var splat := proto.get_node_or_null("SplatMesh") as MeshInstance3D
	var ball_mesh: Mesh = ball.mesh if ball != null else null
	var splat_mesh: Mesh = splat.mesh if splat != null else null
	proto.free()
	if ball_mesh != null:
		_add_mesh_probe("PoopBall", ball_mesh)
	if splat_mesh != null:
		_add_mesh_probe("PoopSplat", splat_mesh)


## (T-341) Prewarms the ScorePopup Label3D shader (billboard + shaded + thick
## outline) and rasterizes its 96 px glyph atlas during boot so the first
## scored splat does not stall WebGL2.
func _add_score_popup_probe() -> void:
	var proto := SCORE_POPUP_SCENE.instantiate()
	var src := proto.get_node_or_null("Text") as Label3D
	var label := Label3D.new()
	label.name = "ScorePopup"
	label.text = ScorePopup.alphabet()
	if src != null:
		label.font = src.font
		label.font_size = src.font_size
		label.outline_size = src.outline_size
		label.pixel_size = src.pixel_size
		label.billboard = src.billboard
		label.shaded = src.shaded
		label.modulate = src.modulate
		label.outline_modulate = src.outline_modulate
	proto.free()
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)
	probe_names.append("ScorePopup")


## (T-341) Prewarms the lit + emission Car paint StandardMaterial3D permutation
## (shadow-casting, matching Car/Visual/Body) so the first car honk/splat never
## compiles a new WebGL2 shader mid-flight.
func _add_car_honk_probe() -> void:
	var base_mat := CAR_PAINT_MESH.surface_get_material(0) as StandardMaterial3D
	if base_mat == null:
		return
	var mat := base_mat.duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Car.HONK_TINT
	mat.emission_energy_multiplier = 0.0
	var inst := MeshInstance3D.new()
	inst.name = "CarHonk"
	inst.mesh = CAR_PAINT_MESH
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(inst)
	probe_names.append("CarHonk")


## One 1-instance MultiMesh using the exact shared `AmesUpdrafts.stream_shader()`
## resource and `use_custom_data = true` so the WebGL2 instanced custom shader
## compiles before the player approaches any thermal column.
func _add_updraft_probe() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_custom_data(0, Color(0.25, 0.0, 0.0, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = AmesUpdrafts.stream_shader()
	mat.set_shader_parameter("range_end", AmesUpdrafts.RANGE_END)
	mat.set_shader_parameter("column_top", 1.0)
	mat.set_shader_parameter("life_strength", 1.0)
	mat.set_shader_parameter("despawn_warn", 0.0)
	var node := MultiMeshInstance3D.new()
	node.name = "UpdraftStream"
	node.multimesh = mm
	node.material_override = mat
	node.extra_cull_margin = 10.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	probe_names.append("UpdraftStream")


## Lit + unlit sign body materials plus an unshaded Oswald Label3D so both
## StandardMaterial3D permutations and the Label3D text shader compile upfront.
func _add_sign_probes() -> void:
	_add_quad_probe("SignLit",
			SignText._shared_material(Color(0.93, 0.91, 0.86), 0.6, true, 0.9))
	_add_quad_probe("SignUnlit",
			SignText._shared_material(Color(0.92, 0.87, 0.74), 0.6, false, 0.0))
	var label := Label3D.new()
	label.name = "SignLabel"
	label.text = "A"
	label.font = SignText.FONT
	label.font_size = 32
	label.pixel_size = 0.005
	label.shaded = false
	label.outline_size = 0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)
	probe_names.append("SignLabel")


## (T-335, T-324) Shared `AmesMaterials` world shaders so WebGL2 compiles all 8
## variants during the loading screen using the exact geometry path (`MultiMesh`
## vs `MeshInstance3D`) each material actually uses in `AmesWorld`.
func _add_ames_materials_probes() -> void:
	var mobile := Game.is_mobile()
	_add_mm_probe("AmesFacade", AmesMaterials.facade_for(mobile), true)
	_add_quad_probe("AmesGround", AmesMaterials.ground())
	_add_quad_probe("AmesPlate", AmesMaterials.plate(AmesBaker.DISTRICT_GROUND["residential"]))
	_add_mm_probe("AmesWater", AmesMaterials.water(AmesWorld.WATER_ROUGHNESS), false)
	_add_mm_probe("AmesFoliage", AmesMaterials.foliage(not mobile), false)
	_add_quad_probe("AmesLandmark", AmesMaterials.landmark())
	_add_mm_probe("AmesMatte", AmesMaterials.matte(), false)
	_add_mm_probe("AmesMatteTwoSided", AmesMaterials.matte_two_sided(), false)


func _add_mm_probe(probe_name: String, mat: Material, with_custom: bool) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = with_custom
	mm.mesh = box
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_color(0, Color.WHITE)
	if with_custom:
		mm.set_instance_custom_data(0, Color(3.2, 0.0, 0.0, 0.5))
	var node := MultiMeshInstance3D.new()
	node.name = probe_name
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	probe_names.append(probe_name)


func _add_quad_probe(probe_name: String, mat: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = mat
	_add_mesh_probe(probe_name, quad)


func _add_mesh_probe(probe_name: String, mesh: Mesh) -> void:
	var inst := MeshInstance3D.new()
	inst.name = probe_name
	inst.mesh = mesh
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	probe_names.append(probe_name)
