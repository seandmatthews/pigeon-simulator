class_name AmesChunkRecords
extends RefCounted
## What the chunks tell the rest of the world, for the whole town at once.
##
## Building a chunk files records that later boot steps read: building tops,
## rooftop crumb hosts, Main Street shopfronts, the walls signs hang on. Placement (bread, café tables,
## pedestrian zones, parking, tailgates, updrafts, cornices) runs once, at boot,
## off those records. On the web only the spawn area's chunks are mounted by
## then, so the records would be missing for the rest of town: bread inside
## buildings, no roof bread, no cornices, no venue signs.
##
## So the records are baked. `data/ames/chunk_records.bin` holds the set a fully
## mounted world files, and a streamed world loads it before it places anything.
## Placement then comes out the same as on desktop, whatever has streamed in.
## A resident (desktop) world files its own and never reads this file.
##
## Written by `tools/bake_chunk_records.tscn` after every chunk bake, and after a
## code change to a hero building's roof. The Gate 1b row `streamed_world_matches`
## fails when the committed file is stale.

const PATH := "res://data/ames/chunk_records.bin"
const MAGIC := "AMESREC1"
const STAMP_BYTES := 32


## The file for `records`, stamped with the chunk bake they were filed from.
static func encode(records: Dictionary, bake_sha256: String) -> PackedByteArray:
	var out := MAGIC.to_utf8_buffer()
	out.append_array(bake_sha256.hex_decode())
	out.append_array(var_to_bytes(records))
	return out


## The baked records, or `{}` with an error when the file is missing, damaged or
## was baked from other chunks than `bake_sha256`.
static func load_for(bake_sha256: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(PATH)
	var head := MAGIC.length()
	if bytes.size() <= head + STAMP_BYTES \
			or bytes.slice(0, head).get_string_from_utf8() != MAGIC:
		push_error("AmesChunkRecords: %s is missing or not a records file" % PATH)
		return {}
	if bytes.slice(head, head + STAMP_BYTES).hex_encode() != bake_sha256:
		push_error("AmesChunkRecords: %s was baked from other chunks — run tools/bake_chunk_records.tscn" % PATH)
		return {}
	var decoded: Variant = bytes_to_var(bytes.slice(head + STAMP_BYTES))
	if not (decoded is Dictionary):
		push_error("AmesChunkRecords: %s does not decode" % PATH)
		return {}
	return decoded
