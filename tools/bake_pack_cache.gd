extends SceneTree
## (T-295) Generates the data pack's binary runtime cache,
## `data/ames/ames_core.bin`, from the committed `data/ames/ames_core.json`:
## `AmesDataPack.PACK_CACHE_MAGIC`, the JSON's SHA-256, then the parsed pack
## as one Variant. `AmesDataPack.load_pack()` reads it at boot instead of
## parsing the JSON. Pure offline tool — run it through the box door after
## every re-distill of the pack, then pull the file and commit it:
##   python tests/tools/box.py godot -- --headless --path . \
##       --script tools/bake_pack_cache.gd
##   python tests/tools/box.py pull data/ames/ames_core.bin data/ames/ames_core.bin
## Deterministic by construction: the same JSON gives the same bytes, and the
## Gate 1b row `pack_cache` re-derives the encoding from the loaded tree and
## compares it with the committed file. Exits 1 and leaves the old file
## behind when the cache it wrote does not read back equal to the parse.

var _ok := false


func _initialize() -> void:
	var json_path: String = AmesDataPack.PACK_PATH
	var json_len := 0
	var json_file := FileAccess.open(json_path, FileAccess.READ)
	if json_file != null:
		json_len = json_file.get_length()
		json_file.close()
	var t0 := Time.get_ticks_msec()
	var text := FileAccess.get_file_as_string(json_path)
	var parsed: Variant = JSON.parse_string(text)
	var parse_ms := Time.get_ticks_msec() - t0
	if not (parsed is Dictionary) or (parsed as Dictionary).is_empty():
		_fail("cannot parse %s — nothing written" % json_path)
		return
	var stamp := FileAccess.get_sha256(json_path)
	var full_size := _write_cache(AmesDataPack.PACK_CACHE_PATH,
			AmesDataPack.PACK_CACHE_MAGIC, stamp, parsed as Dictionary)
	if full_size <= 0:
		return
	var runtime_pack := AmesDataPack.build_runtime_pack(parsed as Dictionary)
	var runtime_size := _write_cache(AmesDataPack.PACK_RUNTIME_PATH,
			AmesDataPack.PACK_RUNTIME_MAGIC, stamp, runtime_pack)
	if runtime_size <= 0:
		return
	_ok = true
	print("=== Ames pack caches (T-295 / T-325) ===")
	print("json: %d bytes, parsed in %d ms  full: %d bytes  runtime: %d bytes (buildings=%d)  stamp: %s" % [
			json_len, parse_ms, full_size, runtime_size,
			(runtime_pack.get("buildings", []) as Array).size(), stamp])
	for pair: Array in [["full", AmesDataPack.PACK_CACHE_PATH],
			["runtime", AmesDataPack.PACK_RUNTIME_PATH]]:
		t0 = Time.get_ticks_msec()
		var file := FileAccess.open(str(pair[1]), FileAccess.READ)
		file.get_buffer(40)
		var _cache: Variant = bytes_to_var(file.get_buffer(file.get_length() - 40))
		file.close()
		print("%s read back in %d ms" % [str(pair[0]), Time.get_ticks_msec() - t0])


func _write_cache(cache_path: String, magic: String, stamp: String,
		payload: Dictionary) -> int:
	var bytes := var_to_bytes(payload)
	var scratch := cache_path + ".tmp"
	var out := FileAccess.open(scratch, FileAccess.WRITE)
	if out == null:
		_fail("cannot open %s for writing" % scratch)
		return -1
	out.store_buffer(magic.to_utf8_buffer())
	out.store_buffer(stamp.hex_decode())
	out.store_buffer(bytes)
	out.close()
	## The proof before the file takes its name: the scratch reads back equal.
	var back := FileAccess.open(scratch, FileAccess.READ)
	if back == null:
		_fail("cannot read %s back" % scratch)
		return -1
	back.get_buffer(magic.length() + 32)
	var reread: Variant = bytes_to_var(back.get_buffer(back.get_length() - 40))
	back.close()
	if reread != payload:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
		_fail("%s does not read back equal — nothing written" % cache_path)
		return -1
	if FileAccess.file_exists(cache_path):
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path)) != OK:
			_fail("cannot replace %s" % cache_path)
			return -1
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(scratch),
			ProjectSettings.globalize_path(cache_path))
	if err != OK:
		_fail("cannot move %s into place (%s)" % [cache_path, err])
		return -1
	return bytes.size() + 40


func _fail(message: String) -> void:
	push_error("bake_pack_cache: " + message)


func _process(_delta: float) -> bool:
	quit(0 if _ok else 1)
	return true
