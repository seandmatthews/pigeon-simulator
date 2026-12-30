class_name AmesChunkFetcher
extends Node
## Downloads chunk files for the web build, checks them, and retries.
##
## The world asks for a chunk with `want()` as often as it likes; this decides
## when a request really goes out. A download that fails, times out or does not
## match its SHA-256 is tried again after a growing delay. After GIVE_UP_AFTER
## tries `has_given_up()` turns true, one warning is logged, and later requests
## go out only once per `parked_delay`, so one missing file cannot become a
## stream of requests.
##
## Files are requested by content (`chunk_3_-2.<hash>.json`, written by
## tools/stage_web_chunks.py). A page that was open or cached before a deploy
## therefore asks for the chunks it was built with, which the deploy keeps.

const MAX_CONCURRENT := 6
const GIVE_UP_AFTER := 4
const HASH_CHARS := 12

## Seconds before the second, third and fourth try.
static var retry_delays := PackedFloat32Array([1.0, 2.0, 4.0])
## Seconds between tries once a chunk has been given up on.
static var parked_delay: float = 60.0
static var timeout_seconds: float = 30.0
## Tests set this to serve chunks over HTTP on any platform, from this address.
static var base_url_override: String = ""

var request_count: int = 0 ## Requests sent since this node was made.

var _base_url: String = ""
var _idle: Array[HTTPRequest] = []
var _in_flight: Dictionary = {} ## Vector2i -> true
var _failures: Dictionary = {} ## Vector2i -> failed tries so far
var _not_before_ms: Dictionary = {} ## Vector2i -> earliest time of the next try
var _ready_chunks: Array[Dictionary] = [] ## {entry, text}, checked, in arrival order


static func is_enabled() -> bool:
	return OS.has_feature("web") or not base_url_override.is_empty()


static func file_name_for(entry: Dictionary) -> String:
	return "%s.%s.json" % [str(entry["file"]).get_basename(),
			str(entry["sha256"]).left(HASH_CHARS)]


func _ready() -> void:
	_base_url = base_url_override
	if _base_url.is_empty():
		_base_url = str(JavaScriptBridge.eval("new URL('chunks/', window.location.href).href", true))
	for i in MAX_CONCURRENT:
		var request := HTTPRequest.new()
		request.name = "Request%d" % i
		request.timeout = timeout_seconds
		## The browser unpacks a compressed answer itself but leaves the gzip
		## label on; the engine would unpack it again and fail every chunk.
		request.accept_gzip = false
		add_child(request)
		_idle.append(request)


## Asks for a chunk. Does nothing while it is on its way, waiting to be mounted
## or waiting out a retry delay. False when every slot is busy: ask again later.
func want(entry: Dictionary) -> bool:
	var tile := _tile_of(entry)
	if _in_flight.has(tile) or Time.get_ticks_msec() < int(_not_before_ms.get(tile, 0)):
		return true
	if _idle.is_empty():
		return false
	var request: HTTPRequest = _idle.pop_back()
	_in_flight[tile] = true
	request_count += 1
	var url := _base_url + file_name_for(entry)
	var failures := int(_failures.get(tile, 0))
	if failures > 0:
		url += "?retry=%d" % failures ## Step around a bad copy in a cache.
	var err := request.request(url)
	if err != OK and err != ERR_CANT_CONNECT: ## For ERR_CANT_CONNECT the signal still comes.
		_idle.append(request)
		_fail(entry, "could not start (%s)" % error_string(err))
		return true
	request.request_completed.connect(
			func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
				_idle.append(request)
				_on_answer(entry, result, code, body),
			CONNECT_ONE_SHOT)
	return true


func has_ready() -> bool:
	return not _ready_chunks.is_empty()


## The next downloaded and checked chunk, `{entry, text}`.
func take_ready() -> Dictionary:
	var chunk: Dictionary = _ready_chunks.pop_front()
	_in_flight.erase(_tile_of(chunk["entry"]))
	return chunk


func has_given_up(entry: Dictionary) -> bool:
	return int(_failures.get(_tile_of(entry), 0)) >= GIVE_UP_AFTER


func _on_answer(entry: Dictionary, result: int, code: int, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail(entry, "result %d, HTTP %d" % [result, code])
		return
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	if not body.is_empty():
		hashing.update(body)
	if hashing.finish().hex_encode() != str(entry["sha256"]):
		_fail(entry, "the body does not match its checksum")
		return
	var tile := _tile_of(entry)
	_failures.erase(tile)
	_not_before_ms.erase(tile)
	_ready_chunks.append({"entry": entry, "text": body.get_string_from_utf8()})


func _fail(entry: Dictionary, reason: String) -> void:
	var tile := _tile_of(entry)
	var failures := int(_failures.get(tile, 0)) + 1
	_failures[tile] = failures
	_in_flight.erase(tile)
	var delay := parked_delay if failures >= GIVE_UP_AFTER else retry_delays[failures - 1]
	_not_before_ms[tile] = Time.get_ticks_msec() + int(delay * 1000.0)
	if failures == GIVE_UP_AFTER:
		push_warning("AmesChunkFetcher: %s failed %d times (%s)" % [
				file_name_for(entry), failures, reason])


static func _tile_of(entry: Dictionary) -> Vector2i:
	return Vector2i(int(entry["cx"]), int(entry["cz"]))
