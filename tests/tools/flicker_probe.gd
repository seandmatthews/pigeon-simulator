extends Node
## Rendered flicker check: from fixed views of water, lawns and streets, moves
## the camera a few millimetres at a time and counts the pixels that change
## colour a lot and change back. Moving that little cannot change a sound
## picture, so what is left is flat layers fighting for the same depth.
## Needs the display:
##   python tests/tools/box.py godot -- --path . --rendering-method gl_compatibility \
##       --rendering-driver opengl3 --audio-driver Dummy res://tests/tools/flicker_probe.tscn
## Add `-- --phone` for the phone settings.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STEPS := 8
const NUDGE := 0.004 ## Metres between frames.
const BIG_CHANGE := 0.10 ## A channel must move by this much (0..1) to count.
## name, eye, target.
const VIEWS: Array[Array] = [
	["laverne_low", Vector3(120, 35, 60), Vector3(300, 0, -60)],
	["laverne_high", Vector3(0, 160, 250), Vector3(290, 0, -60)],
	["campus_high", Vector3(300, 220, 300), Vector3(300, 0, -500)],
	["ada_hayden", Vector3(1500, 180, -4300), Vector3(1700, 0, -5300)],
	["skunk_river", Vector3(3900, 150, -600), Vector3(4500, 0, -1400)],
	["downtown_high", Vector3(2700, 200, 200), Vector3(3100, 0, -400)],
	["whole_town", Vector3(300, 600, 1800), Vector3(1500, 0, -1500)],
]


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--phone"):
		Game.mobile_override = 1
		Game.dpr_override = 2.0
	var main: Node3D = MAIN_SCENE.instantiate() as Node3D
	add_child(main)
	await get_tree().process_frame
	Game.hunger.locked = true
	for node: Node in main.find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	var player: Node3D = main.get_node("Player") as Node3D
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	var cam := Camera3D.new()
	var play_cam := player.get_node("ChaseCamera/SpringArm3D/Camera3D") as Camera3D
	cam.near = play_cam.near ## Depth precision depends on these two.
	cam.far = play_cam.far
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	for i: int in 60:
		await get_tree().process_frame
	main.process_mode = Node.PROCESS_MODE_DISABLED ## Nothing but the camera may move.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/flicker"))
	for view: Array in VIEWS:
		await _measure(cam, view[0], view[1], view[2])
	print("FLICKER DONE")
	get_tree().quit()


func _measure(cam: Camera3D, label: String, eye: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(eye, at)
	for i: int in 8:
		await get_tree().process_frame
	var frames: Array[PackedByteArray] = []
	var size := Vector2i.ZERO
	for i: int in STEPS:
		cam.position = eye + Vector3(1, 1, 0) * NUDGE * i
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		if i == 0:
			img.save_png("res://.godot/flicker/%s.png" % label)
		size = img.get_size()
		frames.append(img.get_data())
	var limit := int(BIG_CHANGE * 255.0)
	var bad := 0
	var marks := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for p: int in range(0, frames[0].size(), 3):
		var turns := 0
		for i: int in range(2, STEPS):
			for c: int in 3:
				var back := absi(frames[i][p + c] - frames[i - 2][p + c])
				if absi(frames[i - 1][p + c] - frames[i][p + c]) > limit and back < limit / 2:
					turns += 1
					break
		if turns >= 2:
			bad += 1
			@warning_ignore("integer_division")
			marks.set_pixel((p / 3) % size.x, (p / 3) / size.x, Color.RED)
	marks.save_png("res://.godot/flicker/%s_marks.png" % label)
	print("FLICKER view=%s pixels=%d share=%.3f%%" % [label, bad, 100.0 * bad / (size.x * size.y)])
