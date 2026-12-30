extends Node
## A tiny HTTP server for the sim harness: serves the chunk bake the way the
## hosted game does, on this machine only, and misbehaves on request. It runs in
## the same process as the game under test, so it must never block.
##
## Every answer is labelled gzip with a body that is not packed. That is what a
## browser hands the engine: it has unpacked the file and kept the label (T-352).

const OK := "ok"
const MISSING := "missing" ## 404.
const CORRUPT := "corrupt" ## 200, but one byte is wrong.
const SILENT := "silent" ## Accepts the request and never answers.

## Chunk file name ("chunk_3_-2.json") -> the answers it gives, in order; the
## last one repeats. A chunk not listed always answers OK.
var script_for: Dictionary = {}
var requests: Dictionary = {} ## Chunk file name -> requests received.
var bad_names: PackedStringArray = [] ## Requests that did not name a chunk by its content.

var _server := TCPServer.new()
var _peers: Array[Dictionary] = [] ## {tcp, received, reply, silent}


## Starts on a free port and returns the address to give the fetcher.
func start() -> String:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_server.listen(0, "127.0.0.1")
	return "http://127.0.0.1:%d/" % _server.get_local_port()


func _process(_delta: float) -> void:
	while _server.is_connection_available():
		_peers.append({"tcp": _server.take_connection(), "received": "",
				"reply": PackedByteArray(), "silent": false})
	for peer: Dictionary in _peers.duplicate():
		var tcp: StreamPeerTCP = peer["tcp"]
		tcp.poll()
		if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peers.erase(peer)
			continue
		if peer["silent"]:
			continue
		var reply: PackedByteArray = peer["reply"]
		if reply.is_empty():
			if tcp.get_available_bytes() > 0:
				peer["received"] += tcp.get_utf8_string(tcp.get_available_bytes())
			if (peer["received"] as String).contains("\r\n\r\n"):
				_answer(peer)
			continue
		## In parts: the client reads on this same thread, so waiting for it to
		## empty a full socket would wait forever.
		var sent: int = tcp.put_partial_data(reply)[1]
		peer["reply"] = reply.slice(sent)
		if sent >= reply.size():
			tcp.disconnect_from_host()
			_peers.erase(peer)


func _answer(peer: Dictionary) -> void:
	var path := (peer["received"] as String).get_slice(" ", 1).trim_prefix("/").get_slice("?", 0)
	var parts := path.split(".") ## chunk_3_-2 . <hash> . json
	var file := parts[0] + ".json"
	var body := FileAccess.get_file_as_bytes(AmesWorld.CHUNKS_DIR.path_join(file))
	if parts.size() != 3 or body.is_empty() or not FileAccess.get_sha256(
			AmesWorld.CHUNKS_DIR.path_join(file)).begins_with(parts[1]):
		bad_names.append(path)
	var count := int(requests.get(file, 0))
	requests[file] = count + 1
	var answers: Array = script_for.get(file, [OK])
	var answer: String = answers[mini(count, answers.size() - 1)]
	var status := "200 OK"
	match answer:
		SILENT:
			peer["silent"] = true
			return
		MISSING:
			status = "404 Not Found"
			body = "not found".to_utf8_buffer()
		CORRUPT:
			body[body.size() / 2] = body[body.size() / 2] ^ 1
	var reply := ("HTTP/1.1 %s\r\nContent-Type: application/json\r\nContent-Encoding: gzip\r\nContent-Length: %d\r\nConnection: close\r\n\r\n"
			% [status, body.size()]).to_utf8_buffer()
	reply.append_array(body)
	peer["reply"] = reply
