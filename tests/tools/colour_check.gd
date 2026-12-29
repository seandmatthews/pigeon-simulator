extends Node3D
## Rendered colour check (T-280): lays one patch of each shared town material
## flat under the game's own sun and sky light, photographs them from above and
## compares every patch with its authored hex. Run it once per renderer, on the
## box, because a headless run has no picture to read:
##
##   box.py godot -- --path . --audio-driver Dummy res://tests/tools/colour_check.tscn
##   (add --rendering-method gl_compatibility --rendering-driver opengl3 for the web's)
##
## Exits 1 when any channel of any patch is off by more than TOLERANCE.

const TOLERANCE := 0.09 ## Per channel, 0..1. The light is warm, so blue sits lowest.
const PATCH := 4.0
const SWATCHES: Dictionary = {
	"lawn": Color("#7FAB55"), "brick": Color("#8A4A36"), "limestone": Color("#C4BEB0"),
	"asphalt": Color("#56585C"), "lake": Color("#1F405C"),
}


func _ready() -> void:
	var main: MainGame = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var env := (main.get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate() as Environment
	var sun := DirectionalLight3D.new()
	sun.light_color = (main.get_node("Sun") as DirectionalLight3D).light_color
	sun.light_energy = (main.get_node("Sun") as DirectionalLight3D).light_energy
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0) ## As main.gd turns it.
	## In Compatibility a shadowed sun is a second, additive pass and lights
	## differently from an unshadowed one, so `-- --no-shadows` checks the
	## phone tier that sheds them.
	sun.shadow_enabled = not OS.get_cmdline_user_args().has("--no-shadows")
	if compat and sun.shadow_enabled:
		sun.light_energy = main.compat_sun_energy
		env.ambient_light_energy = main.compat_ambient_energy
	main.free()
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.0 * PATCH
	cam.position = Vector3(0.0, 50.0, 0.0)
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	add_child(cam)
	cam.make_current()

	var materials: Dictionary = {
		"matte": AmesMaterials.matte(), "ground": AmesMaterials.ground(),
		"foliage": AmesMaterials.foliage(false), "facade": AmesMaterials.facade(),
	}
	var spots: Array[Dictionary] = []
	var row := 0
	for family: String in materials:
		var column := 0
		for swatch: String in SWATCHES:
			var at := Vector3((column - 2) * PATCH, 0.0, (row - 1.5) * PATCH)
			var want: Color = SWATCHES[swatch]
			if family == "facade": ## Its top face is the roof: read that palette.
				want = AmesMaterials.ROOFS[column]
			_patch(at, materials[family], SWATCHES[swatch], column)
			spots.append({"family": family, "name": swatch, "at": at, "want": want})
			column += 1
		row += 1
	for _i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	var failures := 0
	for spot: Dictionary in spots:
		var got := picture.get_pixelv(Vector2i(cam.unproject_position(
				(spot["at"] as Vector3) + Vector3(0.7, 0.0, 0.7))))
		var want: Color = spot["want"]
		var gap := maxf(absf(got.r - want.r), maxf(absf(got.g - want.g), absf(got.b - want.b)))
		if gap > TOLERANCE:
			failures += 1
		print("COLOUR %s %s/%s want #%s got #%s gap %.3f" % ["OK" if gap <= TOLERANCE else "OFF",
				spot["family"], spot["name"], want.to_html(false), got.to_html(false), gap])
	print("COLOUR_CHECK DONE renderer=%s failures=%d" % [
			RenderingServer.get_current_rendering_method(), failures])
	get_tree().quit(1 if failures > 0 else 0)


func _patch(at: Vector3, material: Material, color: Color, roof: int) -> void:
	var box := BoxMesh.new()
	box.material = material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = box
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(
			Basis.from_scale(Vector3(PATCH * 0.9, 1.0, PATCH * 0.9)), at))
	mm.set_instance_color(0, color)
	mm.set_instance_custom_data(0, Color(1.0, 0.0, float(roof), 0.5))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	add_child(node)
