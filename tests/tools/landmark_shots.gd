extends Node
## Landmark photo rig: boots the real game scene, hides the HUD and the bird,
## and shoots a list of fixed camera views, so a landmark can be compared with
## a photograph of the real one and with itself after a change.
##
## Views come from landmark_shots.json: `at` [x, y, z] is the point looked at,
## `from` the compass bearing the camera stands on (0 north, 90 east), `dist`
## and `eye` its flat distance and height in metres, `fov` optional. `updraft`
## [x, z] stands an updraft there first.
## PNGs land in .godot/landmark_shots/. `--phone` shoots with the phone settings.
## Needs a rendered run on the box:
##   python tests/tools/box.py godot -- --path . --rendering-method gl_compatibility \
##       --rendering-driver opengl3 --audio-driver Dummy \
##       res://tests/tools/landmark_shots.tscn -- --only=campanile,hilton

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SHOTS_PATH := "res://tests/tools/landmark_shots.json"
const OUT_DIR := "res://.godot/landmark_shots"
const SETTLE_FRAMES := 6 ## Culling, shadows and distance fades catch up with a camera cut.
const DEFAULT_FOV := 55.0


func _ready() -> void:
	_run()


func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",", false)
		if arg == "--phone": ## The phone settings, through the play camera's own depth range.
			Game.mobile_override = 1
			Game.dpr_override = 2.0
	var main: MainGame = MAIN_SCENE.instantiate() as MainGame
	add_child(main)
	await get_tree().process_frame
	Game.hunger.locked = true ## The run must not starve and open the score screen mid-shoot.
	for node: Node in main.find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	var player: Node3D = main.get_node("Player") as Node3D
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	(main.get_node("PoopReticle") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("PoopReticle") as Node3D).visible = false
	var cam := Camera3D.new()
	var play_cam := player.get_node("ChaseCamera/SpringArm3D/Camera3D") as Camera3D
	cam.near = play_cam.near if Game.is_mobile() else 0.3
	cam.far = play_cam.far if Game.is_mobile() else 6000.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var shots: Array = JSON.parse_string(FileAccess.get_file_as_string(SHOTS_PATH))
	var taken := 0
	for shot: Dictionary in shots:
		var id := String(shot["id"])
		if not only.is_empty() and not _wanted(id, only):
			continue
		var at := Vector3(shot["at"][0], shot["at"][1], shot["at"][2])
		var bearing := deg_to_rad(float(shot["from"]))
		var eye := at + Vector3(sin(bearing), 0.0, -cos(bearing)) * float(shot["dist"])
		eye.y = float(shot["eye"])
		if shot.has("updraft"):
			(main.city as AmesWorld).updrafts.stage(0, shot["updraft"][0], shot["updraft"][1])
		cam.fov = float(shot.get("fov", DEFAULT_FOV))
		cam.look_at_from_position(eye, at)
		for _i in SETTLE_FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png("%s/%s.png" % [OUT_DIR, id])
		print("SHOT %s err=%d" % [id, err])
		taken += 1
	print("LANDMARK_SHOTS DONE count=%d" % taken)
	get_tree().quit(0 if taken > 0 else 1)


func _wanted(id: String, only: PackedStringArray) -> bool:
	for prefix: String in only:
		if id.begins_with(prefix):
			return true
	return false
