extends Node
## Writes `tools/ames_landmark_footprints.json`: the ground plan of every building
## in `scripts/landmarks/`, which only the game's own code knows. The distiller
## reads it to keep trees out of their walls. Run it after adding a landmark or
## moving its walls, then re-distill:
##   python tests/tools/box.py godot -- --headless --path . res://tools/bake_landmark_footprints.tscn
##   python tests/tools/box.py pull tools/ames_landmark_footprints.json tools/ames_landmark_footprints.json
## A scene, not a --script tool: the landmarks name classes that name the autoloads.

const PATH := "res://tools/ames_landmark_footprints.json"


func _ready() -> void:
	var out: Array = []
	for landmark: Script in AmesLandmarks.ALL:
		var kit := LandmarkKit.new()
		landmark.build(kit)
		var facts := landmark.get_script_constant_map()
		var rings: Array = []
		for ring: PackedVector2Array in kit.trunk_blockers():
			var points: Array = []
			for p: Vector2 in ring:
				points.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01)])
			rings.append(points)
		out.append({"name": facts["NAME"], "replaces": facts["REPLACES"], "rings": rings})
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_error("bake_landmark_footprints: cannot write %s" % PATH)
		get_tree().quit(1)
		return
	file.store_string("[\n" + ",\n".join(out.map(func(e: Dictionary) -> String: return JSON.stringify(e))) + "\n]\n")
	file.close()
	print("bake_landmark_footprints: %d landmarks" % out.size())
	get_tree().quit()
