extends Node
## In-process run recorder + pilot channel for agent-driven playtesting
## (verification tooling, not gameplay). Two modes:
##
## **Session mode** — launched with a pilot session id (`--pilot-session=<id>`
## user arg after `--`, or `PIGEON_PILOT_SESSION` env): the instance owns
## `.captures/session_<id>/` exclusively (state/events JSONL, frame PNGs,
## and the `pilot_cmd_*.jsonl` command channel), so any number of instances
## can play concurrently without stealing each other's inputs. `tests/tools/
## pilot.py` is the launcher/driver. Per-instance knobs via env:
## `PIGEON_IMAGE_INTERVAL` (seconds between frames, 0 = no images),
## `PIGEON_MUTE=1`. The session is claimed via `started.json`; a second live
## process claiming the same id disables the recorder instead of corrupting
## the first one's stream. The window title carries the session id so
## OS-level window captures can target one instance among many.
##
## **Legacy mode** — no session id: inert unless `res://.captures/record.flag`
## exists at launch; then a shared `.captures/run_<timestamp>_p<pid>/` folder
## gets the same stream and the pilot channel is the shared `.captures/`
## directory (single instance only — concurrent instances would eat each
## other's commands). Enable by creating the flag file; first line may hold a
## custom image interval in seconds.

const FLAG_PATH := "res://.captures/record.flag"
const CAPTURES_DIR := "res://.captures"
const DEFAULT_IMAGE_INTERVAL := 0.1
const CRUMB_LIMIT := 15
## (T-170) The hidden-launch clearance: the window parks its bottom-right
## corner this many px up-left of the min screen corner, so measured frame
## slop (≤ 8 px x, ≤ 31 px y on this machine) can never drag a monitor edge
## into view. focuscheck re-proves the OS side with a 32 px bar.
const HIDE_MARGIN_PX := 80

var _session: String = ""
var _dir: String = ""
var _pilot_dir: String = CAPTURES_DIR
var _state_file: FileAccess
var _events_file: FileAccess
var _image_interval: float = DEFAULT_IMAGE_INTERVAL
var _frame: int = 0
var _title_stamps: int = 0
var _connected: Dictionary = {}
var _holds: Dictionary = {}
## Frame-step state (see the command docs above): ticks left in the current
## step window and whether one is running — zero/false unless commanded.
## Presses that arrived while frozen wait here; they press on the first
## running tick (an is_action_just_pressed consumer can only see a press made
## on a tick the player actually processed, and a frozen tree ticks nothing).
var _step_frames_left: int = 0
var _step_active: bool = false
var _pending_presses: Array[Dictionary] = []
## (T-168, round 1 review) The car this session's last successful
## `car_blinker` on:true forced — the on:false release targets THIS car, not
## whatever happens to be nearest at release time (the nearest read orphaned
## the forced car whenever the player had moved, leaving it solid-lit through
## recycles for the rest of the process). Null when nothing is forced.
var _dev_forced_car: Car = null
## (T-169) The call verb's signature cache, read once per METHOD NAME PER
## CLASS from get_method_list() (the ticket's cache rule — the round-1
## review made the key per class+script: the same method NAME carries
## different declared types on different classes, e.g. `set_scale` is
## Vector3 on Node3D and Vector2 on Control, and two scripts both define
## `_face` with different arities — car.gd vs elder.gd — so a name-only
## key let the first caller poison every later one):
## "<script_path>|<native_class>|<method>" → {"types": PackedInt64Array
## (one Variant.Type per declared parameter), "total": int, "required":
## int (total minus the defaults get_method_list reports)}. Same script
## implies same base class, so the key separates everything that differs.
var _call_sigs: Dictionary = {}
## PIGEON_PERF=1 adds an engine-monitor block to the state stream every 30
## frames (fps, script times, draw calls, nodes, physics-active) — the
## measurement stream for perf work (T-018); default sessions are unchanged.
var _perf_enabled: bool = false

@onready var _image_timer := Timer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_perf_enabled = OS.get_environment("PIGEON_PERF") == "1"
	_session = _resolve_session()
	if _session.is_empty():
		_start_legacy()
	else:
		_start_session()


## Session id from `--pilot-session=<id>` user args (after `--`) or the
## `PIGEON_PILOT_SESSION` env var; anything unsanitary means legacy mode.
func _resolve_session() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pilot-session="):
			var id := arg.get_slice("=", 1).strip_edges()
			if _valid_session_id(id):
				return id
			push_error("CaptureRecorder: rejecting malformed pilot session id '%s'" % id)
	var env := OS.get_environment("PIGEON_PILOT_SESSION").strip_edges()
	return env if _valid_session_id(env) else ""


func _valid_session_id(id: String) -> bool:
	if id.length() == 0 or id.length() > 64:
		return false
	var allowed := RegEx.new()
	allowed.compile("^[A-Za-z0-9_-]+$")
	return allowed.search(id) != null


## Exclusive per-instance channel under .captures/session_<id>/ — the layout
## pilot.py creates, polls and cleans up. Ownership is enforced by the
## launcher (pilot.py refuses a live owner before spawning); here a stale or
## hijacking claim is only audited, then overwritten.
func _start_session() -> void:
	Game.how_to_play_seen = true ## One Space press starts a pilot's run; the title's button still opens the screen.
	var base := "%s/session_%s" % [CAPTURES_DIR, _session]
	var claim_path := base + "/started.json"
	if FileAccess.file_exists(claim_path):
		var prev: Variant = JSON.parse_string(FileAccess.get_file_as_string(claim_path))
		var prev_pid := int(prev.get("pid", 0)) if typeof(prev) == TYPE_DICTIONARY else 0
		push_warning("CaptureRecorder: session '%s' had a previous claim (pid %d) — overwriting" % [_session, prev_pid])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	_dir = base
	_pilot_dir = base
	_state_file = FileAccess.open(_dir + "/state.jsonl", FileAccess.WRITE)
	_events_file = FileAccess.open(_dir + "/events.jsonl", FileAccess.WRITE)
	if OS.get_environment("PIGEON_MUTE") == "1":
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	var interval_env := OS.get_environment("PIGEON_IMAGE_INTERVAL")
	if interval_env.is_valid_float():
		_image_interval = interval_env.to_float()
	_hide_window()
	_start_stream()
	# The claim is written last: pilot.py treats its appearance as "this
	# instance booted and owns the session".
	var claim := {"pid": OS.get_process_id(), "dir": _dir, "image_interval": _image_interval}
	var claim_file := FileAccess.open(claim_path, FileAccess.WRITE)
	if claim_file != null:
		claim_file.store_line(JSON.stringify(claim))
	claim_file = null
	DisplayServer.window_set_title("Pigeon pilot %s" % _session)


## (T-170) The hidden-launch leg: when the launcher asked for a never-seen
## window (PIGEON_WINDOW_HIDDEN=1 — pilot.py's default launch, `--shown`
## skips it) and this build has a real window to hide, flag the window
## no-activate — the style update applies WS_EX_NOACTIVATE and every later
## show/foreground path takes the SW_SHOWNA branch — then move it fully
## off-screen through window_set_position, which is a raw MoveWindow with no
## clamp (unlike the engine's `--position`, which clamps an off-screen
## creation rect back onto the primary screen — probed live, the ticket's
## red-before). The ack is the machine-checkable event pilot sessions read.
## Timing, stated honestly: the engine shows the window in Main::setup2
## before autoloads run, so a sub-second blip at the cascade corner precedes
## the hide, and the boot-instant SetForegroundWindow happens before any
## game code can flag the window — measured denied in background launches
## (the agent-batch context this leg targets). Headless runs have no window
## and legacy flag-file mode never enters here (the session-mode guard skips
## both: no event, no error).
func _hide_window() -> void:
	if OS.get_environment("PIGEON_WINDOW_HIDDEN") != "1":
		return
	if DisplayServer.get_name() == "headless":
		return
	var win_id := DisplayServer.MAIN_WINDOW_ID
	var win_size := DisplayServer.window_get_size(win_id)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true, win_id)
	var hide_pos := _hide_position(_screen_positions(), win_size)
	DisplayServer.window_set_position(hide_pos, win_id)
	## The flag's style rebuild must not become a full HIDE: measured against
	## the shipped 4.7.2 (style 0x06CF0000 on a live session, IsWindowVisible
	## false), 4.7's _get_window_style re-applies WS_VISIBLE only when NOT
	## no-activate, so flagging an already-shown main window strips
	## WS_VISIBLE outright — and a fully hidden window stops DWM compositing,
	## which turns the OS `shot` into a stale boot-splash frame (measured: a
	## navy splash PNG minutes into a run) even though the in-process frame
	## stream keeps flowing. There is no DisplayServer.window_show in 4.7.2
	## (probed: the API surface has no such method), but the BORDERLESS flag
	## case re-shows the window itself — ShowWindow(SW_SHOWNOACTIVATE) when
	## no_focus is set (source-verified) — so re-asserting the flag's current
	## value (false) re-lights the window OFF-SCREEN without ever activating
	## it. End state: visible, off-screen, WS_EX_NOACTIVATE; PrintWindow
	## captures fresh, every later engine show/foreground path still takes
	## the no-activate branch.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false, win_id)
	_log_event("pilot_window_hidden", {
		"pos": [hide_pos.x, hide_pos.y],
		"no_focus": true,
		"size": [win_size.x, win_size.y],
	})


## (T-170) The top-left corner of every connected monitor, in order — the
## layout input of _hide_position.
func _screen_positions() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in DisplayServer.get_screen_count():
		out.append(DisplayServer.screen_get_position(i))
	return out


## (T-170) The PURE hide math: park the window's bottom-right corner at the
## min screen corner minus the window size minus HIDE_MARGIN_PX, so the
## window sits fully outside every monitor (each one's top-left is ≥ the min
## corner) with the margin to absorb frame slop. Static and DisplayServer-free
## so the sim suite can pin it against fixed monitor layouts headlessly
## (`pilot_window_hide_math`); 80 px on this machine's measured ≤ 8/≤ 31 px
## slop keeps a monitor edge from ever peeking back in.
static func _hide_position(screen_positions: Array[Vector2i],
		window_size: Vector2i) -> Vector2i:
	var min_corner := Vector2i.ZERO
	var first := true
	for p in screen_positions:
		if first:
			min_corner = p
			first = false
		else:
			min_corner = Vector2i(mini(min_corner.x, p.x), mini(min_corner.y, p.y))
	return Vector2i(min_corner.x - window_size.x - HIDE_MARGIN_PX,
			min_corner.y - window_size.y - HIDE_MARGIN_PX)


## Legacy flag-file mode, unchanged: one shared .captures/ channel.
func _start_legacy() -> void:
	if not FileAccess.file_exists(FLAG_PATH):
		return
	if FileAccess.file_exists("res://.captures/mute.flag"):
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	var interval_text := FileAccess.get_file_as_string(FLAG_PATH).strip_edges()
	if interval_text.is_valid_float() and interval_text.to_float() > 0.0:
		_image_interval = interval_text.to_float()
	var stamp := Time.get_datetime_string_from_system(true)
	stamp = stamp.replace(":", "").replace("-", "").replace("T", "_")
	# pid suffix: two instances launched in the same second must not share a folder
	_dir = "res://.captures/run_%s_p%d" % [stamp, OS.get_process_id()]
	_start_stream()


## Shared tail of both modes: open the image timer unless the interval is 0
## or rendering is headless (dummy renderer has no textures to grab).
func _start_stream() -> void:
	_log_event("run_start", {"image_interval": _image_interval, "dir": _dir, "session": _session})
	if _image_interval <= 0.0 or DisplayServer.get_name() == "headless":
		return
	_image_timer.wait_time = _image_interval
	_image_timer.timeout.connect(_save_image)
	add_child(_image_timer)
	_image_timer.start()


func _physics_process(_delta: float) -> void:
	# The engine re-titles the window ("Pigeon Simulator (DEBUG)") shortly
	# after autoload _ready, so the session title has to be re-stamped for a
	# while before it sticks (window-shot.ps1 matches on it).
	if not _session.is_empty() and _title_stamps < 600:
		_title_stamps += 1
		DisplayServer.window_set_title("Pigeon pilot %s" % _session)
	if _state_file == null:
		return
	## Deferred presses (made while frozen) flush on the first running tick —
	## the tree is live here, so is_action_just_pressed consumers see the press
	## the same tick it happened, before the step countdown runs.
	if not get_tree().paused and not _pending_presses.is_empty():
		for cmd in _pending_presses:
			_execute_press(cmd, int(cmd.get("frames", 1)))
		_pending_presses.clear()
	_pilot_step()
	## The step window: N ticks of world time, then back into the freeze —
	## this node processes through pause (ALWAYS), so the countdown runs even
	## while the tree is frozen and the re-pause lands on the tick the window
	## ends. One tick of the window is the tick the step command itself ran in.
	var step_ended := false
	if _step_active and _step_frames_left > 0:
		_step_frames_left -= 1
		if _step_frames_left <= 0:
			_step_active = false
			step_ended = true
			get_tree().paused = true
	_frame += 1
	_state_file.store_line(JSON.stringify(_snapshot()))
	if step_ended:
		## The state goes out before the event, so whoever waits on the event
		## (`pilot.py act`) reads the tick the step ended on.
		_state_file.flush()
		_log_event("pilot_step_done", {})
	if _frame % 30 == 0:
		_state_file.flush()
		_events_file.flush()


## One press-and-hold, from a live command or the deferred queue: registers
## the hold so the release lands `frames` ticks later, and presses now (the
## caller guarantees the tree is running — just_pressed consumers tick here).
func _execute_press(cmd: Dictionary, frames: int) -> void:
	if cmd.has("key"):
		var key_name := String(cmd["key"])
		var keycode := OS.find_keycode_from_string(key_name)
		if keycode == KEY_NONE:
			_log_event("pilot_bad_key", {"key": key_name})
			return
		_send_key(keycode, true)
		_holds["key:%s" % key_name] = {"frames": frames, "keycode": keycode}
		_log_event("pilot_key", {"key": key_name, "frames": frames})
	else:
		var action := String(cmd.get("action", ""))
		if action != "" and frames > 0:
			Input.action_press(action)
			_holds["action:%s" % action] = {"frames": frames, "keycode": 0}
			_log_event("pilot_press", {"action": action, "frames": frames})


## Pilot channel: an external driver drops one-shot command files named
## `pilot_cmd_*.jsonl` into `.captures/` (atomic new files — a live process
## appending to one file is never seen until exit on Windows, so appends are
## out). The game executes each file oldest-first and deletes it as the ack.
## Command formats: {"action": "flap", "frames": 7} (hold N physics frames),
## {"key": "Space", "frames": 2} (a real InputEventKey for menu screens),
## {"quit": true}. Holds can overlap. Dev-verb commands — any dict carrying a
## `dev` key, e.g. {"dev": "hunger_lock"} — belong to the dev-verb family and
## dispatch through _execute_dev() below (T-167).
## Frame-step debugging (owner ask, 2026-10-27): {"pause": true} freezes the
## whole tree, {"step": N} unpauses for exactly N physics ticks and
## re-pauses, {"resume": true} leaves pause for good. This node is
## PROCESS_MODE_ALWAYS, so commands keep flowing while frozen — the world only
## advances when a step says so. Action holds queued in the SAME command file
## as the step press on the first running tick (a hold sent while frozen is
## DEFERRED, not dropped — it presses on the first tick that actually runs;
## queue-then-step is the intended protocol). The step window pads ~4 ticks
## of engine pause-rebuild lag, so the world advances ~N ticks per step.
## step is refused while unpaused; the quit command works from pause.
func _pilot_step() -> void:
	var dir := DirAccess.open(_pilot_dir)
	if dir == null:
		return
	var names := dir.get_files_at(_pilot_dir)
	var cmds: PackedStringArray = PackedStringArray()
	for fname in names:
		if fname.begins_with("pilot_cmd_") and fname.ends_with(".jsonl"):
			cmds.append(fname)
	cmds.sort()
	for fname in cmds:
		var text := FileAccess.get_file_as_string(_pilot_dir + "/" + fname)
		# Consume before executing: the quit command returns out of this loop,
		# and a file left behind would poison the next session on this id — a
		# fresh instance would read the stale {"quit":true} at boot and exit
		# ~1 s in (observed live, T-018).
		dir.remove(fname)
		for line in text.split("\n"):
			if line.is_empty():
				continue
			var cmd: Variant = JSON.parse_string(line)
			if typeof(cmd) != TYPE_DICTIONARY:
				continue
			if cmd.get("quit", false):
				_log_event("pilot_quit", {})
				_state_file.flush()
				get_tree().quit()
				return
			if cmd.get("pause", false):
				_step_frames_left = 0
				_step_active = false
				get_tree().paused = true
				_log_event("pilot_pause", {})
				continue
			if cmd.get("resume", false):
				_step_frames_left = 0
				_step_active = false
				get_tree().paused = false
				_log_event("pilot_resume", {})
				continue
			var steps := int(cmd.get("step", 0))
			if steps > 0:
				if get_tree().paused:
					_step_active = true
					## +4: the scene tree hands PAUSABLE nodes their first live
					## tick ~2-3 recorder ticks after the unpause flip (measured
					## live: step at t, first player motion at t+44 ms), so the
					## raw window would close before the world ever advanced.
					## The pad is dead time, not world time.
					_step_frames_left = steps + 4
					get_tree().paused = false
					_log_event("pilot_step", {"frames": steps})
				else:
					_log_event("pilot_step_ignored", {"frames": steps})
				continue
			## (T-167) The dev family's single seam: a dict carrying `dev` is
			## consumed here — executed, logged unknown, or refused by the gate
			## — and never falls through to the gameplay verbs below. False
			## means "not a dev dict"; this loop keeps reading it as before.
			if _execute_dev(cmd):
				continue
			var frames := int(cmd.get("frames", 1))
			if cmd.has("key") or cmd.has("action"):
				if get_tree().paused and not (cmd.has("key") and _menu_accepting_keys()):
					## Frozen: defer, don't drop. A press made now lands on a
					## tick the player never processes (is_action_just_pressed
					## keys off the press tick) and expires unheard — park it
					## for the first running tick instead. (T-339) Key events
					## while Main's title overlay is open still dispatch right
					## away because TitleLayer runs PROCESS_MODE_ALWAYS.
					_pending_presses.append(cmd)
					_log_event("pilot_press_deferred", {"cmd": cmd})
					continue
				_execute_press(cmd, frames)
	for name_key in _holds.keys():
		var hold: Dictionary = _holds[name_key]
		var left := int(hold["frames"]) - 1
		if left <= 0:
			if int(hold["keycode"]) != 0:
				_send_key(int(hold["keycode"]), false)
			else:
				Input.action_release(String(name_key).trim_prefix("action:"))
			_holds.erase(name_key)
		else:
			hold["frames"] = left


## --- the dev-verb family (T-167) -------------------------------------------
##
## Pilot verbs for agent investigation sessions — a separate family from the
## gameplay verbs above. EVERY dev verb dispatches through _execute_dev(): it
## is the family's one seam, extended by later tickets (T-168 verb pack,
## T-169 call verb), never bypassed. Events: `pilot_dev` {verb, ...} on
## success (the ack an agent reads via `pilot.py events`),
## `pilot_dev_unknown` {verb} for an unrecognized `{"dev":...}` payload, and
## `pilot_dev_refused` {verb} when the debug-build gate refuses execution.
## (T-167) The hunger verbs act on the Game autoload's hunger clock (reachable
## by name from any script); (T-168) the starter pack acts on the world rig —
## the CarSpawner, the living cars, the Player — resolved per call through
## `_dev_spawner`/`_dev_player`. All of them flow while the tree is PAUSED —
## this node is PROCESS_MODE_ALWAYS, so frozen sessions still take dev
## commands.


## The family's front-door gate: dev verbs are agent tooling and exist on
## debug builds only. CaptureRecorder ships in exports (the 2026-10-17
## adversarial review flagged exactly this leak class), so the gate — not the
## verb list — is the standing fix. The `allowed` default-arg seam exists
## because the sim suite cannot flip OS.is_debug_build(): tests pass
## `allowed=false` explicitly, the production call site passes nothing.
func _dev_allowed() -> bool:
	return OS.is_debug_build()


## The single dev-verb seam. Returns TRUE when the dict belongs to the dev
## family — any dict carrying a `dev` key is consumed here (executed, logged
## unknown, or refused by the gate) and never re-parsed as a gameplay verb;
## FALSE for non-dev dicts so _pilot_step() keeps reading them. Refusal
## (allowed=false) and unknown verbs move no state. (T-168) Each verb logs
## its own `pilot_dev` ack with a machine-checkable payload — the hunger
## trio's payload shape is unchanged from T-167.
func _execute_dev(cmd: Dictionary, allowed: bool = _dev_allowed()) -> bool:
	if not cmd.has("dev"):
		return false
	var verb := String(cmd["dev"])
	if not allowed:
		_log_event("pilot_dev_refused", {"verb": verb, "reason": "not_allowed"})
		return true
	match verb:
		"hunger_lock":
			_dev_hunger_locked(true)
		"hunger_unlock":
			_dev_hunger_locked(false)
		"hunger_refill":
			_dev_hunger_refill()
		## (T-168) The starter pack: spawn a car, blink its lights, teleport
		## the pigeon, freeze traffic. Each routes through the real gameplay
		## API (the spawner's own spawn path, Car's own blinker state,
		## Player.reset_flight, Car's own frozen check) so a dev session
		## exercises the same code paths a player session would.
		"spawn_car":
			_dev_spawn_car()
		"car_blinker":
			_dev_car_blinker(cmd)
		"teleport":
			_dev_teleport(cmd)
		"freeze_traffic":
			_dev_freeze_traffic(cmd)
		## (T-169) The call verb: one-hop method invocation on the running
		## world — the fenced RPC below, its own event family
		## (pilot_call_result / pilot_call_error), not pilot_dev.
		"call":
			_dev_call(cmd)
		_:
			_log_event("pilot_dev_unknown", {"verb": verb})
			return true
	return true


## (T-167) The hunger lock pair, unchanged. Resolves the clock per call so a
## missing autoload refuses just this verb instead of gating the whole family.
func _dev_hunger_locked(lock: bool) -> void:
	var verb := "hunger_lock" if lock else "hunger_unlock"
	var hunger := get_tree().root.get_node_or_null("Game/Hunger") as Hunger
	if hunger == null:
		_log_event("pilot_dev_refused", {"verb": verb, "reason": "no_hunger"})
		return
	hunger.locked = lock
	_log_event("pilot_dev", {"verb": verb, "locked": hunger.locked,
			"value": snappedf(hunger.value, 0.01)})


## (T-167) The refill, unchanged: the clamped setter makes a refill-at-full a
## silent no-op broadcast (T-075); it does NOT clear the game-over latch —
## the lock is prevention, not revive.
func _dev_hunger_refill() -> void:
	var hunger := get_tree().root.get_node_or_null("Game/Hunger") as Hunger
	if hunger == null:
		_log_event("pilot_dev_refused", {"verb": "hunger_refill", "reason": "no_hunger"})
		return
	hunger.value = hunger.max_value
	_log_event("pilot_dev", {"verb": "hunger_refill", "locked": hunger.locked,
			"value": snappedf(hunger.value, 0.01)})


## --- the T-168 starter verb pack ---------------------------------------------


## `{"dev":"spawn_car"}` — ONE car near the player, through the spawner's own
## parked spawn path (`CarSpawner.dev_spawn_car`, the recorded entry point):
## the class draw, tailgate wiring, splat relay and `_cars` registration all
## ride the populate path, so the new car joins the managed fleet — cleanup,
## crosswalk yield, class quotas — instead of becoming an orphan. The ack
## carries the spawned node's path and the post-spawn fleet size.
func _dev_spawn_car() -> void:
	var spawner := _dev_spawner("CarSpawner") as CarSpawner
	if spawner == null:
		_log_event("pilot_dev_refused", {"verb": "spawn_car", "reason": "no_spawner"})
		return
	var car := spawner.dev_spawn_car()
	if car == null:
		_log_event("pilot_dev_refused", {"verb": "spawn_car", "reason": "no_spot"})
		return
	_log_event("pilot_dev", {"verb": "spawn_car", "node": String(car.get_path()),
			"p": _v(car.global_position), "fleet": spawner.living_cars().size()})


## `{"dev":"car_blinker","side":"left"|"right","on":true|false}` — forces the
## NEAREST car's blinker (−1/0/+1) through `Car.set_blinker_forced`: lamps
## held solid-lit while on (the T-162 blinkers ARE the car's lights), the
## route-driven arming logic overridden, and control handed back on on:false.
## The nearest read walks Car's static fleet registry, so hand-staged cars
## (the T-134 rigs) stay blinkable too. (Round 1 review) on:false releases
## the car THIS SESSION FORCED — remembered at force time, not whatever is
## nearest at release time; a stale reference falls back to the nearest car
## still carrying a forced tell, and with none the verb refuses.
func _dev_car_blinker(cmd: Dictionary) -> void:
	var side_text := String(cmd.get("side", ""))
	var side := 0
	if side_text == "left":
		side = -1
	elif side_text == "right":
		side = 1
	if side == 0:
		_log_event("pilot_dev_refused", {"verb": "car_blinker", "reason": "bad_side"})
		return
	var on := bool(cmd.get("on", true))
	var player := _dev_player()
	if player == null:
		_log_event("pilot_dev_refused", {"verb": "car_blinker", "reason": "no_player"})
		return
	if on:
		var car := _dev_nearest_car(player)
		if car == null:
			_log_event("pilot_dev_refused", {"verb": "car_blinker", "reason": "no_car"})
			return
		car.set_blinker_forced(side)
		_dev_forced_car = car ## The release targets THIS car, however far the player roams.
		_log_event("pilot_dev", {"verb": "car_blinker", "side": side_text, "on": true,
				"car": String(car.get_path()), "blinker": car.blinker,
				"forced": car.blinker_forced})
		return
	var target := _dev_forced_car
	if target == null or not is_instance_valid(target):
		target = _dev_nearest_forced_car()
	if target == null:
		_log_event("pilot_dev_refused", {"verb": "car_blinker", "reason": "no_forced"})
		return
	target.set_blinker_forced(0)
	_dev_forced_car = null
	_log_event("pilot_dev", {"verb": "car_blinker", "side": side_text, "on": false,
			"car": String(target.get_path()), "blinker": target.blinker,
			"forced": target.blinker_forced})


## `{"dev":"teleport","x":…,"y":…,"z":…,"yaw_deg":0.0}` — `Player.reset_flight`
## with the world-frame target: the existing API that zeroes velocity,
## touchdown velocity and flap state, so a teleport lands in a hover-friendly
## glide rather than carrying the old velocity into a wall. The x/y/z are
## converted through the player's parent (the harness rigs nest the pigeon
## under a moved Main instance; the live game's Main sits at the origin, so
## the conversion is identity there) and the ack reports the resolved global
## position.
func _dev_teleport(cmd: Dictionary) -> void:
	var player := _dev_player() as Player
	if player == null:
		_log_event("pilot_dev_refused", {"verb": "teleport", "reason": "no_player"})
		return
	var world := Vector3(float(cmd.get("x", 0.0)), float(cmd.get("y", 0.0)),
			float(cmd.get("z", 0.0)))
	var yaw := float(cmd.get("yaw_deg", 0.0))
	var parent := player.get_parent() as Node3D
	var local := world if parent == null else parent.to_local(world)
	player.reset_flight(local, yaw)
	_log_event("pilot_dev", {"verb": "teleport", "p": _v(player.global_position),
			"yaw_deg": snappedf(yaw, 0.01)})


## `{"dev":"freeze_traffic","on":true|false}` — the world-wide hold: Car's
## `_physics_process` returns at the flag (route progress, honk clocks and
## the blinker machine all stop, transforms stay put) and CarSpawner's
## `_physics_process` gates the recycle cadence on the same flag. `on:false`
## resumes exactly where everything stopped — no re-pathing, no teleports.
func _dev_freeze_traffic(cmd: Dictionary) -> void:
	var on := bool(cmd.get("on", true))
	Car.traffic_frozen = on
	_log_event("pilot_dev", {"verb": "freeze_traffic", "on": on})


## --- the T-169 call verb -----------------------------------------------------


## (T-169, rounds 1–2 review) The denied METHOD names: Object's whole
## enumerable write/dispatch family. The ticket's fence is "one hop, no
## chaining, no property writes, no self-calls into the channel", and a
## name check shorter than the family does not hold it — the round-1 six
## left live siblings that the round-2 review fired on real sessions:
## `set_indexed`/`set_thread_safe`/`set_deferred_thread_group` wrote hunger
## (99.88→50.0→40.0→30.0), `call_thread_safe`/`call_deferred_thread_group`
## dispatched reset (and queue_free'd a spawned car, corrupting the fleet
## to living_cars() == []), and — enabled by the typed-Object-accepts-null
## argument arm — `set_script [null]` STRIPPED a car's script, leaving a
## bare CharacterBody3D in the managed fleet. Round 1's evidence: a
## `{"method":"call","args":["queue_free"]}` wrap FREED the live Game
## autoload, `propagate_call` on /root fanned out into this recorder and
## ran a dev verb (a self-call into the channel), `set`/`set_deferred`
## wrote hunger, and `call_deferred` dispatched on the next tick.
## Denied everywhere, by exact name — the fence is uniform, not
## situational. Deliberate omissions, classification-checked against the
## full get_method_list enumeration (196 entries on a bare Node):
## `notification`/`notify_*`/`propagate_notification` carry only int
## notification codes — no callable rides on them, so they are not
## arbitrary dispatch; `rpc`/`rpc_id`/`rpc_config` are inert in this
## game (the engine refuses unconfigured RPCs and none are configured —
## live-tried in the round-2 review); and the fixed-purpose config
## setters (`set_name`, `set_process`, `set_meta`, …) are ordinary
## one-hop methods — a fence over every setter would be an allowlist in
## reverse.
const _CALL_DENIED_METHODS: Array[String] = [
	## teardown (self and others)
	"free", "queue_free", "_pilot_step",
	## dispatch by name — the engine runs what these name
	"call", "callv", "call_deferred", "call_thread_safe",
	"call_deferred_thread_group", "propagate_call", "emit_signal",
	## arbitrary writes by property name/path
	"set", "set_deferred", "set_indexed", "set_thread_safe",
	"set_deferred_thread_group",
	## destructive write — strips a class from a live node
	"set_script",
]


## `{"dev":"call","node":…,"method":…,"args":[…]}` (T-169) — ONE-hop method
## invocation on the running world from a JSONL line: a remote procedure
## call, NOT a scripting console. `node` resolves through _call_resolve
## (autoload name, dotted path from an autoload, or a /root/... path — no
## wildcards, no search), the method enters through `callv`, and THE single
## coercion rule applies: JSON arrays of 2–4 numbers coerce to
## Vector2/Vector3/Vector4 ONLY when the method's declared parameter type
## demands it (read once per method name per class from
## get_method_list()); everything else passes as raw JSON types with
## callv's own conversions (the channel delivers every JSON number as a
## float, and int-typed parameters accept it — measured 4.7.2). Results
## and errors are events, never crashes — the session continues either
## way: `pilot_call_result` {node, method, result} on success,
## `pilot_call_error` {node, method, error} for a malformed command, an
## unknown node, an unknown method, an arity/type failure, or a
## denylisted aim. THE FENCE (per the ticket, the line future extensions
## argue against): one hop only — no expression evaluation, no chaining
## on results (a returned object serializes as inert data), no property
## writes; denylisted are node paths resolving inside this recorder (no
## self-calls into the channel) and _CALL_DENIED_METHODS — Object's whole
## enumerable write/dispatch family: the teardown trio, every dispatch-by-
## name method (call/callv/call_deferred/call_thread_safe/
## call_deferred_thread_group/propagate_call/emit_signal), every
## arbitrary write by property name or path (set/set_deferred/set_indexed/
## set_thread_safe/set_deferred_thread_group), and the destructive
## set_script (see the const above for what each family smuggled in the
## round-1/round-2 reviews, and for the classification-checked
## omissions). Debug builds only, inherited from the _execute_dev gate —
## release exports refuse the verb before this runs.
func _dev_call(cmd: Dictionary) -> void:
	var node_text := String(cmd.get("node", ""))
	var method := String(cmd.get("method", ""))
	if node_text.is_empty() or method.is_empty():
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": "bad_command"})
		return
	var target := _call_resolve(node_text)
	if target == null:
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": "unknown_node"})
		return
	if target == self or is_ancestor_of(target):
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": "recorder_node"})
		return
	if method in _CALL_DENIED_METHODS:
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": "denied_method"})
		return
	if not target.has_method(method):
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": "unknown_method"})
		return
	var args_in: Variant = cmd.get("args", [])
	if typeof(args_in) != TYPE_ARRAY:
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": "bad_args"})
		return
	var prepared := _call_prepare_args(_call_signature(target, method), args_in)
	if not String(prepared["error"]).is_empty():
		_log_event("pilot_call_error", {"node": node_text, "method": method,
				"error": String(prepared["error"])})
		return
	var call_args: Array = prepared["args"]
	var ret: Variant = target.callv(method, call_args)
	_log_event("pilot_call_result", {"node": node_text, "method": method,
			"result": _call_serialize(ret)})


## (T-169) The resolver: a `/root/...` path goes straight to
## get_node_or_null; otherwise the first dotted component is an autoload
## name (the resolution root — autoloads sit as named children of root) and
## each further component resolves deterministically: a child node
## (get_node_or_null) first, then a script property that holds a node
## (`Game.hunger` — the clock NODE's name is "Hunger", but the autoload
## carries it in the `hunger` property). No wildcards, no search: a
## component that resolves to nothing refuses the whole call.
func _call_resolve(node_text: String) -> Node:
	if node_text.begins_with("/"):
		return get_tree().root.get_node_or_null(node_text)
	var parts := node_text.split(".")
	if parts[0].is_empty():
		return null
	var node := get_tree().root.get_node_or_null(parts[0])
	for i in range(1, parts.size()):
		if node == null or parts[i].is_empty():
			return null
		var child := node.get_node_or_null(parts[i])
		if child != null:
			node = child
			continue
		var prop: Variant = node.get(parts[i])
		if prop is Node:
			node = prop as Node
		else:
			return null
	return node


## (T-169) The declared signature for `method`, read ONCE per method name
## per class (see `_call_sigs`) from get_method_list() and kept in
## `_call_sigs`: {"types": PackedInt64Array (one Variant.Type per
## parameter, in order), "total": int, "required": int}. The required
## count comes from the METHOD dict's `default_args` key — measured live
## on 4.7.2 (the round-1 review's probe and this repo's: keys are
## name/args/default_args/flags/id/return, and reset_flight-style methods
## read `default_args: [0.0]`), so required = total − default count is
## computable and undershoot can refuse pre-call. A name the list does not
## carry yields the empty signature, which the arity gate refuses any args
## on.
func _call_signature(target: Node, method: String) -> Dictionary:
	var script: Script = target.get_script()
	var key := "%s|%s|%s" % [script.resource_path if script != null else "",
			target.get_class(), method]
	if _call_sigs.has(key):
		return _call_sigs[key]
	var sig := {"types": PackedInt64Array(), "total": 0, "required": 0}
	for m in target.get_method_list():
		if String(m.get("name", "")) != method:
			continue
		var declared: Array = m.get("args", [])
		var defaults: Array = m.get("default_args", [])
		var types := PackedInt64Array()
		for a in declared:
			types.append(int(a.get("type", TYPE_NIL)))
		sig = {"types": types, "total": types.size(),
				"required": types.size() - defaults.size()}
		break
	_call_sigs[key] = sig
	return sig


## (T-169) The coercion gate: arity refuses pre-call in BOTH directions —
## over `total` (the engine would refuse) and under `required` (total
## minus the declared defaults; the engine would refuse there too, with
## only a console ERROR and a null result to show for it, which read as a
## false void-success event). Each provided argument is checked against
## its declared type — a 2–4-number array coerces when the parameter
## demands a Vector2/3/4 (_call_vec_array), anything into an untyped
## (Variant) parameter passes raw (the array-stays-an-array law), and a
## JSON value a declared parameter cannot accept (_call_json_fits) refuses
## pre-call ("type") so the failure is a named event instead of a silent
## engine null.
func _call_prepare_args(sig: Dictionary, args_in: Array) -> Dictionary:
	var types: PackedInt64Array = sig["types"]
	if args_in.size() > int(sig["total"]) \
			or args_in.size() < int(sig["required"]):
		return {"args": [], "error": "arity"}
	var out: Array = []
	for i in args_in.size():
		var declared := TYPE_NIL
		if i < types.size():
			declared = int(types[i])
		var v: Variant = args_in[i]
		if declared == TYPE_VECTOR2 or declared == TYPE_VECTOR3 \
				or declared == TYPE_VECTOR4:
			var dims := 2 if declared == TYPE_VECTOR2 else 3
			if declared == TYPE_VECTOR4:
				dims = 4
			var coerced: Variant = _call_vec_array(v, dims)
			if coerced == null:
				return {"args": [], "error": "type"}
			out.append(coerced)
		elif not _call_json_fits(declared, v):
			return {"args": [], "error": "type"}
		else:
			out.append(v)
	return {"args": out, "error": ""}


## THE single coercion rule (T-169): an array of exactly `dims` numbers
## becomes the `dims`-wide float vector — and nothing else ever coerces.
func _call_vec_array(v: Variant, dims: int) -> Variant:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != dims:
		return null
	for e: Variant in v:
		if typeof(e) != TYPE_INT and typeof(e) != TYPE_FLOAT:
			return null
	match dims:
		2:
			return Vector2(float(v[0]), float(v[1]))
		3:
			return Vector3(float(v[0]), float(v[1]), float(v[2]))
		4:
			return Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
		_:
			return null


## (T-169) Which JSON values a declared parameter accepts as-is — the
## scalar half of the pre-call type check, mirroring callv's own argument
## conversion cell by cell (measured live on 4.7.2, probe + the round-1
## review's session; JSON delivers every number as a FLOAT, so the int
## arms are the float arms): numbers convert to int/float/bool params
## (take_int [2.0] ran; the review's set_blinker_forced [1] and
## get_child [0] ran through callv), String converts to StringName,
## NodePath and Color params (take_node_path ["Player"] and take_color
## ["red"] ran), a typed Object param accepts null, and everything else
## refuses exactly as the engine refuses it (string into a bool/number,
## number/bool into a String, arrays into anything, including the integer
## vectors — take_vec2i [[1,2]] refuses in the engine too). Refusing here
## names the failure in an event instead of leaving the engine's silent
## null to pose as a void success.
func _call_json_fits(declared: int, v: Variant) -> bool:
	var t := typeof(v)
	match declared:
		TYPE_NIL:
			return true
		TYPE_BOOL:
			return t == TYPE_BOOL or t == TYPE_INT or t == TYPE_FLOAT
		TYPE_INT:
			return t == TYPE_INT or t == TYPE_FLOAT or t == TYPE_BOOL
		TYPE_FLOAT:
			return t == TYPE_INT or t == TYPE_FLOAT or t == TYPE_BOOL
		TYPE_STRING:
			return t == TYPE_STRING
		TYPE_STRING_NAME:
			return t == TYPE_STRING
		TYPE_NODE_PATH:
			return t == TYPE_STRING
		TYPE_COLOR:
			return t == TYPE_STRING
		TYPE_ARRAY:
			return t == TYPE_ARRAY
		TYPE_DICTIONARY:
			return t == TYPE_DICTIONARY
		TYPE_OBJECT:
			return v == null
		_:
			return false


## (T-169) The result serializer — the coercion rule in reverse: known math
## types become number arrays, JSON-native values pass, everything else
## (an Object return above all — inert data, no chaining through the fence)
## serializes via str() with the type named.
func _call_serialize(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return v
		TYPE_VECTOR2:
			return [v.x, v.y]
		TYPE_VECTOR3:
			return [v.x, v.y, v.z]
		TYPE_VECTOR4:
			return [v.x, v.y, v.z, v.w]
		TYPE_VECTOR2I:
			return [v.x, v.y]
		TYPE_VECTOR3I:
			return [v.x, v.y, v.z]
		TYPE_VECTOR4I:
			return [v.x, v.y, v.z, v.w]
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in v:
				out.append(_call_serialize(e))
			return out
		TYPE_DICTIONARY:
			var map := {}
			for k: Variant in v.keys():
				map[str(k)] = _call_serialize(v[k])
			return map
		_:
			return "%s: %s" % [type_string(typeof(v)), str(v)]


## (T-168) The dev verbs' rig resolution, beside `_spawner`'s snapshot paths
## with the ORDER REVERSED: the current scene's direct child first, the
## Main-prefixed path second. The live game (current scene IS Main) and the
## autoplay harness (Main under the scene root) resolve identically either
## way; the reversal exists because a sim-suite run carries leftover Main
## instances named "Main" whose rigs are NOT the session under test, while a
## bare test rig (the T-054 `CarSpawner.new()` pattern) is the scene's own
## direct child.
func _dev_spawner(node_name: String) -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var node := scene.get_node_or_null(node_name)
	if node != null:
		return node
	return scene.get_node_or_null("Main/%s" % node_name)


## The dev verbs' player — the same reversed rule as `_dev_spawner`.
func _dev_player() -> Player:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var player := scene.get_node_or_null("Player") as Player
	if player != null:
		return player
	return scene.get_node_or_null("Main/Player") as Player


## The nearest living car (flat, centre to centre) to `player` — walked over
## Car's self-maintaining static fleet registry, so every living Car is a
## candidate regardless of which spawner seeded it. Null when no car lives.
func _dev_nearest_car(player: Node3D) -> Car:
	var best: Car = null
	var best_d := INF
	for car in Car._fleet:
		if car == null or not is_instance_valid(car):
			continue
		var d := Vector2(car.global_position.x - player.global_position.x,
				car.global_position.z - player.global_position.z).length()
		if d < best_d:
			best_d = d
			best = car
	return best


## The nearest living car still carrying a forced blinker tell — the on:false
## release's fallback when the remembered car reference went stale (freed by
## a mid-session replacement). Null when no car is forced.
func _dev_nearest_forced_car() -> Car:
	var best: Car = null
	var best_d := INF
	var anchor := Vector3.ZERO
	var player := _dev_player()
	if player != null:
		anchor = player.global_position
	for car in Car._fleet:
		if car == null or not is_instance_valid(car) or car.blinker_forced == 0:
			continue
		var d := Vector2(car.global_position.x - anchor.x,
				car.global_position.z - anchor.z).length()
		if d < best_d:
			best_d = d
			best = car
	return best


## A real key event through the input pipeline — reaches _unhandled_input
## handlers (menus) and updates action state via the InputMap, unlike
## Input.action_press which only feeds polling code.
func _send_key(keycode: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.physical_keycode = keycode as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _state_file != null:
			_state_file.flush()
		if _events_file != null:
			_events_file.flush()


## (T-339) True while Main's in-scene title overlay is open and listening for
## menu keys (`Space` to fly) on a paused tree.
func _menu_accepting_keys() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.get("title_open") == true


## (T-339) Scene name reported to the pilot stream: Main reports "Boot" while
## stepped boot runs, "Menu" while the title overlay is up, and "Main" in flight.
func _reported_scene_name(scene: Node) -> String:
	if scene == null:
		return ""
	if scene.get("title_open") == true:
		return "Menu"
	if scene.get("boot_in_progress") == true:
		return "Boot"
	return String(scene.name)


## One JSONL line of world state. Positions are absolute; consumers compute
## distances themselves so nothing here depends on what the player is near.
func _snapshot() -> Dictionary:
	var tree := get_tree()
	var player := _find_player() as Node3D
	var hunger_node := tree.root.get_node_or_null("Game/Hunger")
	var game := tree.root.get_node_or_null("Game")
	var out := {
		"t_ms": Time.get_ticks_msec(),
		"frame": _frame,
		"scene": _reported_scene_name(tree.current_scene),
	}
	if player != null:
		var yaw_wrapped := wrapf(player.rotation.y, -PI, PI)
		var pitch_wrapped := wrapf(player.rotation.x, -PI, PI)
		out["player"] = {
			"p": _v(player.global_position),
			"yaw": snappedf(yaw_wrapped, 0.01),
			"pitch": snappedf(pitch_wrapped, 0.01),
			"vel": _v((player as CharacterBody3D).velocity),
			"fwd": snappedf(player.get("forward_speed"), 0.01),
			"grounded": player.get("state") == 1,
			"stalled": player.get("stalled"),
		}
		out["poops"] = _collect_poops(player)
		out["off_world_resets"] = player.get("off_world_resets") ## (T-095) Guard-fire count in the state stream.
		out["splashes"] = player.get("splashes") ## (T-234) Water touches in the state stream — the pilot repro's counter read.
		out["updraft"] = snappedf(player.get("updraft_lift"), 0.01) ## (T-262) The column strength the bird stands in — the pilot lift checks read it.
		out["riding"] = player.get("is_riding_updraft") ## (T-318) The updraft autopilot is flying.
	if hunger_node != null:
		out["hunger"] = snappedf(hunger_node.get("value"), 0.01)
	if game != null:
		out["score"] = game.get("score")
		out["favor"] = game.get("favor") ## (T-182) The exploit-probe read: the
			## live splat grind's favor movement, state-line-visible.
		out["streak"] = game.get("_streak")
	var buzz: Array = []
	out["tourists"] = _collect_tourists(_spawner("TouristSpawner"), buzz)
	out["buzz"] = buzz ## (T-095) Flinch counts — index i here is tourist i in "tourists", same pass.
	out["cars"] = _collect_children(_spawner("CarSpawner"))
	out["elders"] = _collect_children(_spawner("ElderSpawner"))
	if player != null:
		out["crumbs"] = _nearest_crumbs(player.global_position)
	_ensure_connections(player)
	if _perf_enabled and _frame % 30 == 0:
		out["perf"] = {
			"fps": int(Performance.get_monitor(Performance.TIME_FPS)),
			"proc_us": int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0),
			"phys_us": int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000000.0),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			"render_objs": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			"phys_active": int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)),
		}
	return out


## Works both for a normal run (current scene IS Main) and the autoplay
## harness (Main instantiated under the autoplay scene root).
func _find_player() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null ## Mid-change_scene_to_file there is no scene to look in.
	for path in ["Main/Player", "Player"]:
		var node := scene.get_node_or_null(path)
		if node != null:
			return node
	return null


func _spawner(node_name: String) -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null ## Mid-change_scene_to_file there is no scene to look in.
	for path in ["Main/%s" % node_name, node_name]:
		var node := scene.get_node_or_null(path)
		if node != null:
			return node
	return null


func _v(p: Vector3) -> Array:
	return [
		snappedf(p.x, 0.01),
		snappedf(p.y, 0.01),
		snappedf(p.z, 0.01),
	]


func _collect_children(spawner: Node) -> Array:
	var list: Array = []
	if spawner == null:
		return list
	for child in spawner.get_children():
		if child is Node3D:
			list.append(_v(child.global_position))
	return list


## Tourist positions plus each one's `buzz_count` (T-095) in a single pass over
## the spawner's children: the `buzz` list the caller passes in stays
## index-aligned with the returned positions list by construction.
func _collect_tourists(spawner: Node, buzz: Array) -> Array:
	var list: Array = []
	if spawner == null:
		return list
	for child in spawner.get_children():
		if child is Node3D:
			list.append(_v(child.global_position))
			buzz.append(int(child.get("buzz_count")))
	return list


func _collect_poops(player: Node) -> Array:
	var list: Array = []
	for child in player.get_children():
		if child.get_script() != null and String(child.get_script().resource_path).ends_with("poop.gd"):
			list.append(_v((child as Node3D).global_position))
	return list


func _nearest_crumbs(centre: Vector3) -> Array:
	var spawner := _spawner("BreadSpawner")
	var entries: Array = []
	if spawner == null:
		return entries
	for crumb in spawner.get_children():
		if crumb is Node3D and not crumb.get("_consumed"):
			entries.append([centre.distance_squared_to(crumb.global_position), crumb])
	entries.sort_custom(func(a, b): return a[0] < b[0])
	var list: Array = []
	for i in mini(CRUMB_LIMIT, entries.size()):
		list.append(_v((entries[i][1] as Node3D).global_position))
	return list


## Wire event signals the first time each node shows up (scene changes between
## menu, main and the game-over screen, so this runs until everything sticks).
func _ensure_connections(player: Node) -> void:
	if player != null:
		_connect_once(player, "flapped", func(): _log_event("flap", {}))
		_connect_once(player, "pooped", func(p): _log_event("poop", {"p": _v((p as Node3D).global_position)}))
		_connect_once(player, "grounding_changed", func(g): _log_event("grounded" if g else "airborne", {}))
		## (T-095) The guard's snap home, with the void position it fired from —
		## since T-087 the emission carries that departure position as `from`
		## (the emit runs before `reset_flight`), and the listener MUST accept
		## it: Godot 4.7 never delivers a 1-arg signal to a 0-arg callable, so
		## the old zero-arg lambda both printed an engine ERROR per fire and
		## logged nothing.
		_connect_once(player, "off_world_reset",
				func(from: Vector3): _log_event("off_world_reset", {"p": _v(from)}))
		## (T-234) The water touch — the splash-and-bounce fired. The pilot
		## repro reads these off `events` beside the state's `grounded` line.
		_connect_once(player, "splashed",
				func(at: Vector3): _log_event("splash", {"p": _v(at)}))
		## (T-337) A swan's blow landed.
		_connect_once(player, "struck",
				func(at: Vector3): _log_event("swan_strike", {"p": _v(at)}))
	var world: AmesWorld = player.get("water_world") if player != null else null
	if world != null and not world.swans.is_empty() \
			and not _connected.has("%d:splatted" % world.swans[-1].get_instance_id()):
		for swan: Swan in world.swans: ## (T-338) A dropping hit a swan.
			_connect_once(swan, "splatted",
					func(s: Swan): _log_event("swan_splatted", {"p": _v(s.global_position), "swan": str(s.name)}))
	var hunger := get_tree().root.get_node_or_null("Game/Hunger")
	if hunger != null:
		_connect_once(hunger, "game_over", func(): _log_event("game_over", {}))
	var tourist_spawner := _spawner("TouristSpawner")
	if tourist_spawner != null:
		_connect_once(tourist_spawner, "tourist_splatted", func(t):
			_log_event("tourist_splatted", {"p": _v((t as Node3D).global_position)}))
	var car_spawner := _spawner("CarSpawner")
	if car_spawner != null:
		_connect_once(car_spawner, "car_splatted", func(c):
			_log_event("car_splatted", {"p": _v((c as Node3D).global_position)}))
	var elder_spawner := _spawner("ElderSpawner")
	if elder_spawner != null:
		_connect_once(elder_spawner, "bread_shared", func(e, crumbs):
			_log_event("elder_bread_shared", {"p": _v((e as Node3D).global_position), "crumbs": crumbs}))
		## (T-137) The grandpa shuffle's pilot event — the T-095 precedent:
		## from/to are seat indices into `City.elder_spots`, so pilot sessions
		## and agents can assert on the migration chain.
		_connect_once(elder_spawner, "elder_relocated", func(e, from_seat, to_seat):
			_log_event("elder_relocated", {"p": _v((e as Node3D).global_position),
					"from": from_seat, "to": to_seat}))
	var bread_spawner := _spawner("BreadSpawner")
	if bread_spawner != null:
		_connect_once(bread_spawner, "crumb_eaten", func(amount):
			_log_event("crumb_eaten", {"amount": snappedf(amount, 0.01)}))
	var game := get_tree().root.get_node_or_null("Game")
	if game != null:
		_connect_once(game, "hit_scored", func(points, multiplier, pos, style):
			_log_event("hit_scored", {"points": points, "multiplier": multiplier, "p": _v(pos), "style": style}))


func _connect_once(node: Node, signal_name: String, handler: Callable) -> void:
	var key := "%d:%s" % [node.get_instance_id(), signal_name]
	if _connected.has(key) or not node.has_signal(signal_name):
		return
	node.connect(signal_name, handler)
	_connected[key] = true


func _log_event(name: String, data: Dictionary) -> void:
	if _events_file == null:
		return
	var line := {"ev": name, "t_ms": Time.get_ticks_msec()}
	line.merge(data, true)
	_events_file.store_line(JSON.stringify(line))
	_events_file.flush()


func _save_image() -> void:
	if _dir.is_empty():
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty() or img.get_width() == 0:
		return
	img.save_png("%s/f%08d.png" % [_dir, _frame])
