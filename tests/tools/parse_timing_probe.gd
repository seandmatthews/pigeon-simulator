## parse_timing_probe.gd — T-223 evidence probe (streaming cost inputs).
## Times the two JSON costs a streamed map would pay per chunk on the device:
## FileAccess read + JSON.parse_string, sampled across the real chunk set and
## sized buckets, plus the core pack (what a spawn-region boot would parse).
## Run: godot --headless --path . --script tests/tools/parse_timing_probe.gd
extends SceneTree


func _time_ms(fn: Callable) -> float:
	var t := Time.get_ticks_usec()
	fn.call()
	return (Time.get_ticks_usec() - t) / 1000.0


func _init() -> void:
	var dir := DirAccess.open("res://data/ames/chunks")
	if dir == null:
		push_error("no chunks dir")
		quit(1)
		return
	var files: PackedStringArray = []
	for f in dir.get_files():
		if f.begins_with("chunk_") and f.ends_with(".json"):
			files.append(f)
	files.sort()
	print("chunks found: %d" % files.size())

	# Sample every 40th chunk (≈14 files across the map) + the 5 largest.
	var sample: PackedStringArray = []
	for i in range(0, files.size(), 40):
		sample.append(files[i])
	var sized: Array = Array(files).map(func(f: String) -> int:
		return int(FileAccess.get_file_as_string("res://data/ames/chunks/" + f).length()))
	var order: Array = range(files.size())
	order.sort_custom(func(a: int, b: int) -> bool: return sized[a] > sized[b])
	for i in 5:
		sample.append(files[order[i]])

	var parse_ms: Array[float] = []
	var lens: Array = []  # lambdas capture locals by value; collect through the array
	for f in sample:
		var path := "res://data/ames/chunks/" + f
		var ms := _time_ms(func() -> void:
			var text := FileAccess.get_file_as_string(path)
			lens.append(text.length())
			var parsed = JSON.parse_string(text)
			if parsed == null:
				push_error("parse failed: " + f))
		parse_ms.append(ms)
	var bytes_total := 0
	for n in lens:
		bytes_total += int(n)
	parse_ms.sort()
	var med := parse_ms[parse_ms.size() / 2]
	var mean := 0.0
	for m in parse_ms:
		mean += m
	mean /= parse_ms.size()
	print("sample=%d chunks bytes=%d (%.1f KB mean)" % [sample.size(), bytes_total, bytes_total / sample.size() / 1024.0])
	print("read+parse per chunk: median %.2f ms  mean %.2f ms  max %.2f ms" % [med, mean, parse_ms[parse_ms.size() - 1]])

	# The core pack: what a spawn-region boot parses up front.
	var core_lens: Array = []
	var cms := _time_ms(func() -> void:
		var core := FileAccess.get_file_as_string("res://data/ames/ames_core.json")
		core_lens.append(core.length())
		var parsed = JSON.parse_string(core)
		if parsed == null:
			push_error("core parse failed"))
	print("ames_core.json: %.1f KB, read+parse %.1f ms" % [int(core_lens[0]) / 1024.0, cms])
	print("est. whole 553-chunk parse (mean x 553): %.0f ms desktop" % (mean * 553))
	quit(0)
