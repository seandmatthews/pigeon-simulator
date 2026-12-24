extends Node
## Bakes `data/ames/chunk_records.bin` (see scripts/ames_chunk_records.gd): mounts
## every chunk of the committed bake and writes the records they file. Run it
## through the box door after every chunk bake, or after changing a hero
## building's roof in code, then pull and commit the file:
##   python tests/tools/box.py godot -- --headless --path . res://tools/bake_chunk_records.tscn
##   python tests/tools/box.py pull data/ames/chunk_records.bin data/ames/chunk_records.bin
## A scene, not a --script tool: the world names the Game autoload.

const AMES_WORLD_SCENE: PackedScene = preload("res://scenes/ames_world.tscn")


func _ready() -> void:
	get_tree().quit(0 if _bake() else 1)


func _bake() -> bool:
	AmesWorld.stream_override = 0
	var world := AMES_WORLD_SCENE.instantiate() as AmesWorld
	world.hold_generate = true
	add_child(world)
	world.generate_step_ground()
	world.generate_step_blocks()
	var records := world.chunk_records()
	var bytes := AmesChunkRecords.encode(records, world.bake_sha256())
	var file := FileAccess.open(AmesChunkRecords.PATH, FileAccess.WRITE)
	if file == null:
		push_error("bake_chunk_records: cannot write %s" % AmesChunkRecords.PATH)
		return false
	file.store_buffer(bytes)
	file.close()
	var back := AmesChunkRecords.load_for(world.bake_sha256())
	if var_to_bytes(back) != var_to_bytes(records):
		push_error("bake_chunk_records: the file does not read back equal")
		return false
	print("bake_chunk_records: %d bytes, %d tiles, %d roof spots, %d shopfronts" % [
			bytes.size(), (records["ground"] as Dictionary).size(),
			(records["roof_spots"] as Array).size(), (records["fabric_row_slots"] as Array).size()])
	return true
