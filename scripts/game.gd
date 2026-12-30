extends Node
## The Game autoload (T-009): all game-wide state lives here — the score table
## (DESIGN: tourist 100, car 30), the combo (consecutive hits without landing
## escalate ×1 → ×2 → ×3 …, reset by landing or by combo_window), the +50%
## style bonus for hits born of a fast/low dive, the high score persisted to
## user:// the moment a run FIRST beats it (T-073: further beats in the same
## run only mark a dirty flag, flushed whenever the run ends or the app closes), the Hunger
## clock (T-005, moved off Main) and the park elders' favor (T-114 — a
## per-run currency the splat handlers, the bread steals and the elder share
## all book through; T-115 caps it at favor_max and fires favor_maxed there,
## the victory ending). Main wires the player and the city services
## into it and renders the results (HUD line, world-space popups); the autoload
## itself stays presentation-free so the sim harness can drive it headless.

## Fired on every resolved hit: the points scored, the combo multiplier that
## applied, the world-space hit position (popups spawn there) and whether the
## style bonus applied. Main listens; the juice pass (T-013) may too.
signal hit_scored(points: int, multiplier: int, pos: Vector3, style: bool)

## (T-114) Fired on every favor change: the new balance and the delta that
## moved it (negatives allowed). Main listens and renders the HUD meter; the
## autoload itself stays presentation-free — it only books and emits.
signal favor_changed(favor: int, delta: int)

## Fired with every `favor_changed`, naming the cause ("superfan car", "table
## crumb"); "" when the caller gave none (T-153).
signal favor_noted(favor: int, delta: int, cause: String)
signal favor_maxed ## (T-115) Fired once, the moment favor first reaches favor_max.

@export_group("Points")
@export var tourist_points: int = 100 ## Splatting a tourist (DESIGN table — the skill shot).
@export var car_points: int = 30 ## Splatting a car — the deliberately cheap target (DESIGN pillar 3).

@export_group("Combo")
@export var combo_window: float = 20.0 ## Seconds without a hit that end the chain.
@export var combo_max: int = 10 ## Multiplier cap (T-283: a full lot of cars would otherwise pay without end); 0 = escalates forever.

@export_group("Style bonus")
@export var style_bonus_fraction: float = 0.5 ## +50% for a fast/low dive hit (DESIGN table).
@export var style_min_speed: float = 14.0 ## Poop release speed (m/s) that counts as "fast".
@export var style_max_height: float = 6.0 ## Poop release height (m) that counts as "low".
@export var style_release_window: float = 3.0 ## A release only styles hits resolved within this many seconds.

@export_group("Favor (T-114, T-115)")
@export var favor_max: int = 100 ## The elders' ceiling — reaching it ends the run as a victory (the T-115 ticket carries the one-pass-harvest arithmetic).
@export var favor_visitor_splat: int = 6 ## Splatting a VISITOR pedestrian: the best target there is.
@export var favor_visitor_car_splat: int = 3 ## A visitor vehicle: bigger and often parked, so worth less than a person.
@export var favor_civilian_splat: int = -1 ## Friendly fire on a local pedestrian.
@export var favor_civilian_car_splat: int = -2 ## Friendly fire on a local car.
@export var favor_superfan_splat: int = -8 ## The rare loyalist — costs a lot, pedestrian or car.
@export var favor_steal_table: int = -1 ## Stealing a café tabletop crumb (civilians' bread).
@export var favor_steal_visitor: int = 1 ## Stealing a tailgate crumb (visitors' bread).
@export var lot_visitor_payouts: int = 2 ## (T-282) Visitor cars that pay favor in one parking lot, per run; the rest there only score.
@export var elder_loaf_cost: int = 2 ## Favor per crumb the elders share (a 2-crumb share spends 4).

## Where the high score persists. Sim scenarios redirect it so test runs never
## touch the real record.
var save_path: String = "user://highscore.cfg"

## The web build's second copy of the record — see `_save_high_score()`.
const WEB_HIGH_SCORE_KEY := "pigeon-simulator.high_score"

## (T-122) Where settings persist — same redirect rules as `save_path`.
var settings_path: String = "user://settings.cfg"

## (T-122) Invert pitch: `pitch_axis()` negates the action axis, so the W/S
## pair (and the T-119 stick, which feeds the same actions) swap meaning in
## flight. Default false = today's controls exactly. The grounded waddle is
## deliberately NOT inverted — it is forward/back, not pitch.
var invert_pitch: bool = false

## True once this player has read the How to play screen; until then the first Fly
## press opens it. Saved beside the settings.
var how_to_play_seen: bool = false

## (T-122) Live bus volumes, 0..1 linear. Defaults are no change from the
## shipped default_bus_layout dB — a stored value only lands when a file exists.
var volume_master: float = 1.0
var volume_sfx: float = 1.0
var volume_ambience: float = 1.0

## (T-122) The settings' own Master mute. The boot policy seeds it at boot
## (T-219: audible in an export, silent from source unless opted in); a saved
## settings file overrides under the `audio/mute` key — the player's own choice,
## either way. With no file (or no key) this never leaves the boot value.
var settings_muted: bool = true

## (T-219) The source-run seam behind the sound rule: -1 = ask the engine
## (`is_source_run()`), 0/1 force "export"/"source" — the T-126 `web_override`
## pattern, so the sim scenarios can pin BOTH boot branches from inside the
## editor binary they run under.
var source_run_override: int = -1

## (T-126) The web seam: every quit affordance gates on `is_web()` — a browser
## tab cannot close itself, so the desktop quit paths are silent no-ops on the
## web build and the buttons simply must not exist there. Sim scenarios pin
## BOTH branches through `web_override` (−1 = ask the OS; 0/1 force).
var web_override: int = -1

## Mobile performance tier seam (mirrors `web_override`): −1 = detect from the
## OS / web shell's capability-first `window.pigeonDeviceClass`, 0 = force
## desktop, 1 = force mobile. Sim scenarios pin both branches through it.
var mobile_override: int = -1
## Test seam for device pixel ratio (<= 0 = read from web shell / OS).
var dpr_override: float = -1.0
var _web_mobile_cached: int = -1
var _web_dpr_cached: float = -1.0

## The worlds a boot can pick (T-173): after the R1 cutover (T-177, owner fork
## 2026-11-09 — master plan §11.2) there is ONE world — the resident Ames bake
## (`AmesWorld`). The Windrow procedural generator was retired at the cutover
## (no debug toggle; it survives only in git history), so "windrow" is no
## longer a legal value: an explicit `windrow` flag or saved setting resolves
## to the default exactly like any unknown value. Which world boots is still a
## setting, not a scene edit — main.tscn stays byte-identical either way; Main
## swaps the world root at `_ready` when this says "ames".
const WORLDS: Array[String] = ["ames"]

## (T-173, T-177) Which world boots — the default IS Ames since the R1
## cutover. Persisted under the settings file's `game` section; an explicit
## boot flag (the `--world=` user arg or the pilot's PIGEON_WORLD env — see
## `boot_world`) beats the file, a saved file beats the default, and anything
## else keeps "ames".
var world: String = "ames"

## (T-173) True when `boot_world` resolved an EXPLICIT flag this boot —
## `load_settings` must not clobber it with the file's (or default) value.
var _world_boot_forced: bool = false


func is_web() -> bool:
	if web_override >= 0:
		return web_override == 1
	return OS.has_feature("web")


## True on mobile devices (native Android/iOS or a mobile web browser classified
## capability-first by the web shell). Desktop browsers and desktop native runs
## return false so desktop quality stays untouched.
func is_mobile() -> bool:
	if mobile_override >= 0:
		return mobile_override == 1
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if OS.has_feature("web"):
		if _web_mobile_cached < 0:
			var cls: Variant = JavaScriptBridge.eval("window.pigeonDeviceClass || ''", true)
			if typeof(cls) == TYPE_STRING and not String(cls).is_empty():
				_web_mobile_cached = 1 if String(cls) == "mobile" else 0
			else:
				_web_mobile_cached = 1 if DisplayServer.is_touchscreen_available() else 0
		return _web_mobile_cached == 1
	return false


## Whether on-screen text should name the touch controls instead of keys: phones
## and tablets, or the desktop preview (`PIGEON_TOUCH=1`). A laptop that merely
## has a touchscreen keeps its key names.
func speaks_touch() -> bool:
	return is_mobile() or OS.get_environment("PIGEON_TOUCH") == "1"


## Drops the key name from every button under `root`: "Restart (R)" → "Restart".
func drop_key_names(root: Node) -> void:
	var key_name := RegEx.create_from_string(" \\((Esc|Space|R|M|Q|W/S)\\)$")
	for button: Button in root.find_children("*", "Button", true, false):
		button.text = key_name.sub(button.text, "")


## Reported device pixel ratio (≥ 1.0) used by the mobile 3D resolution scaler
## so high-DPI phones (2×–3× DPR) avoid shading 3M+ pixels per frame while the
## 2D HUD and touch controls keep native Retina sharpness.
func device_pixel_ratio() -> float:
	if dpr_override > 0.0:
		return maxf(dpr_override, 1.0)
	if OS.has_feature("web"):
		if _web_dpr_cached <= 0.0:
			var raw: Variant = JavaScriptBridge.eval(
					"Number(window.pigeonDevicePixelRatio || window.devicePixelRatio) || 1", true)
			_web_dpr_cached = maxf(float(raw) if raw != null else 1.0, 1.0)
		return _web_dpr_cached
	if DisplayServer.get_name() == "headless":
		return 1.0
	return maxf(DisplayServer.screen_get_scale(), 1.0)


## (T-173, T-177) The boot-time world resolution, the `boot_muted`/
## `pilot_time_scale` pattern: the pilot's PIGEON_WORLD env, then a `--world=`
## user arg (after `--` on the CLI), then the default. Anything outside
## `WORLDS` is no flag at all — a mistyped (or retired "windrow") value must
## never silently mean anything but Ames, the one world since the R1 cutover.
## Returns the resolved world and marks `_world_boot_forced` when an explicit
## one landed.
func boot_world(user_args: PackedStringArray) -> String:
	var raw := OS.get_environment("PIGEON_WORLD")
	for arg in user_args:
		if arg.begins_with("--world="):
			raw = arg.get_slice("=", 1)
	if raw in WORLDS:
		_world_boot_forced = true
		return raw
	return "ames"

## Play sessions launched by tests/tools/pilot.py set PIGEON_NO_PERSIST=1 so N
## concurrent agent-driven runs never fight over (or wipe) the real record.
var _persistence_enabled: bool = OS.get_environment("PIGEON_NO_PERSIST") != "1"

## (T-219) True when this process is a run FROM SOURCE — the editor binary:
## every editor/F5 session, every direct `godot --path .`, every pilot session,
## gate and probe an agent launches. False in an exported game, which is the
## only thing a player ever runs. `OS.has_feature("editor")` is a compile-time
## fact of the binary, so no launch flag a player could pass flips it.
func is_source_run() -> bool:
	if source_run_override >= 0:
		return source_run_override == 1
	return OS.has_feature("editor")


## Boot audio policy — the sound rule (owner, 2026-11-23; re-scopes T-101):
## PLAYERS HEAR THE GAME, AGENTS NEVER MAKE IT AUDIBLE. An exported game boots
## audible; a run from source boots silent unless the owner opts in for a
## sound-design session. Priority order: the pilot's PIGEON_MUTE=1 always mutes;
## PIGEON_SOUND=1 or a `--sound` user arg (after `--` on the CLI, or the
## editor's Main Run Args) opts in; anything else follows the binary. Applied
## once in _ready.
func boot_muted(user_args: PackedStringArray) -> bool:
	if OS.get_environment("PIGEON_MUTE") == "1":
		return true
	if OS.get_environment("PIGEON_SOUND") == "1":
		return false
	if user_args.has("--sound"):
		return false
	return is_source_run()

## Agent slow-mo (T-132): the pilot's `--time-scale=<v>` user arg (or the
## PIGEON_TIME_SCALE env, which the arg beats) scales the whole simulation
## through Engine.time_scale — every process/physics delta, Timer and Tween
## runs time_scale×, so the world advances that fraction of realtime while
## frames keep painting at full rate (2026-10-22 binary probe: the ~60/s tick
## rate never changes, every delta scales). Slow-mo only: anything absent,
## unparseable, NaN or outside [0.01, 1.0] resolves 1.0 — a mistyped flag must
## never silently mean something other than no flag. Applied once in _ready;
## flagless launches (and every gate) are byte-unaffected.
func pilot_time_scale(user_args: PackedStringArray) -> float:
	var raw := OS.get_environment("PIGEON_TIME_SCALE")
	for arg in user_args:
		if arg.begins_with("--time-scale="):
			raw = arg.get_slice("=", 1)
	if raw.is_empty():
		return 1.0
	var value := raw.to_float()
	if is_nan(value) or value < 0.01 or value > 1.0:
		return 1.0
	return value

## (T-132) The applier half of the seam — _ready wires this to the real user
## args; the sim harness drives it directly to pin that the parsed value lands
## on Engine.time_scale (a wiring revert fails that leg, not just the table).
func apply_pilot_time_scale(user_args: PackedStringArray) -> void:
	Engine.time_scale = pilot_time_scale(user_args)

## Points this run so far — zeroed only by reset_run().
var score: int = 0

## The park elders' favor (T-114) — the per-run currency earned by splatting
## black-and-gold visitors and stolen visitor bread, spent on the bread they
## share, nicked by every local you hit or rob. Zeroed only by reset_run().
var favor: int = 0

## (T-115) True once `favor_maxed` has fired this run — the
## `Hunger.game_over_emitted` latch pattern; `reset_run()` clears it, so a
## fresh climb can win again.
var favor_maxed_emitted: bool = false

## Tourists splatted this run — the game-over score screen's breakdown (T-010).
var tourist_hits: int = 0
## Cars splatted this run — the game-over score screen's breakdown (T-010).
var car_hits: int = 0

## Best score ever seen. The record is written to save_path the moment a run
## FIRST beats it (T-073) — that write keeps a crash or an Alt-F4 safe as of
## the first beat. Further beats in the same run only mark
## `_high_score_dirty`, flushed at game over, on restart or return to menu, on
## quit, and when a web page is hidden or closed — so a crash mid-chain
## keeps the record as of the first beat, not the last.
var high_score: int = 0

## True once this run pushed the record up — the score screen's "new high
## score" banner reads this, so an exact tie can't fake it.
var record_beaten: bool = false

## (T-073) True after this run's FIRST record-beating write, so every later
## beat in the same run skips the synchronous disk write and only marks the
## dirty flag instead.
var _saved_this_run: bool = false

## (T-073) True while a run has beats past the first that save_path has not
## seen yet — `_flush_high_score()` writes and clears it.
var _high_score_dirty: bool = false

## (T-073) Real disk writes performed by `_save_high_score()` since boot, past
## the `_persistence_enabled` guard — the sim harness's throttle assertion
## counts this, never the beat count.
var _save_count: int = 0

## Keeps the page-hide callback alive: JavaScriptBridge drops one nobody holds.
var _page_hidden_callback: JavaScriptObject

## The hunger clock (T-005), created in _ready — Main attaches the player to
## it; the sim harness builds its own instances directly.
var hunger: Hunger

var _streak: int = 0 ## Consecutive hits since the last landing/window reset.
var _combo_idle: float = 0.0 ## Seconds since the last hit.
var _release_pos: Vector3 = Vector3.ZERO
var _release_speed: float = 0.0
var _release_age: float = 999.0 ## Seconds since the last poop release; starts stale.


func _ready() -> void:
	settings_muted = boot_muted(OS.get_cmdline_user_args())
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), settings_muted)
	apply_pilot_time_scale(OS.get_cmdline_user_args()) ## (T-132) agent slow-mo opt-in; flagless boots stay 1.0.
	world = boot_world(OS.get_cmdline_user_args()) ## (T-173/T-177) the world setting's boot seam; default ames.
	hunger = Hunger.new()
	hunger.name = "Hunger"
	add_child(hunger)
	hunger.game_over.connect(_flush_high_score) ## (T-073) Starvation flushes the run's dirty beats.
	load_high_score()
	_watch_web_page()
	load_settings() ## (T-122) A saved file overrides the boot policy; no file changes nothing.


## (T-122) The pitch axis every flight consumer reads: the raw action axis
## times the invert sign. One helper so keyboard and the touch joystick invert
## together; the grounded waddle deliberately keeps its own raw axis.
func pitch_axis() -> float:
	var axis := Input.get_axis("pitch_down", "pitch_up")
	return -axis if invert_pitch else axis


## (T-122) Pushes every stored volume + the mute onto the audio buses — boot
## (via load_settings) and the settings panel's write-through both land here.
func apply_audio_settings() -> void:
	_apply_bus_volume("Master", volume_master)
	_apply_bus_volume("SFX", volume_sfx)
	_apply_bus_volume("Ambience", volume_ambience)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), settings_muted)


func _apply_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0, 1.0)))


## (T-122) Reads settings_path into the live settings and applies them. A
## missing file is an early-out — the boot-time state stands untouched, so a
## settings-less launch behaves byte-identically to the pre-T-122 game.
func load_settings() -> void:
	if not _persistence_enabled:
		return
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	invert_pitch = bool(cfg.get_value("controls", "invert_pitch", false))
	volume_master = clampf(float(cfg.get_value("audio", "master", 1.0)), 0.0, 1.0)
	volume_sfx = clampf(float(cfg.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	volume_ambience = clampf(float(cfg.get_value("audio", "ambience", 1.0)), 0.0, 1.0)
	## (T-219) The stored mute is the player's OWN choice, read under `mute`. The
	## T-101-era key `muted` is deliberately NOT read: it stored the old boot
	## DEFAULT (true), not a decision, and would pin every player who ever opened
	## Settings to silence now that exports boot audible. No key = the boot
	## policy stands.
	if cfg.has_section_key("audio", "mute"):
		settings_muted = bool(cfg.get_value("audio", "mute"))
	how_to_play_seen = bool(cfg.get_value("game", "how_to_play_seen", how_to_play_seen))
	if not _world_boot_forced: ## (T-173/T-177) an explicit boot flag outranks the file.
		var saved_world := str(cfg.get_value("game", "world", "ames"))
		if saved_world in WORLDS:
			world = saved_world
	if cfg.has_section("audio"): ## A file that holds only the How to play mark leaves the shipped mix alone.
		apply_audio_settings()


## Remembers that the player has read the How to play screen. Adds its own key to
## the file and nothing else: writing the whole set would store the boot's mute as
## if the player had chosen it.
func mark_how_to_play_seen() -> void:
	how_to_play_seen = true
	if not _persistence_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path) ## No file yet is fine: the save below makes one.
	cfg.set_value("game", "how_to_play_seen", true)
	cfg.save(settings_path)


## (T-122) Write-through for the settings panel — every control change saves
## immediately, so a crash keeps the player's choices.
func save_settings() -> void:
	if not _persistence_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "invert_pitch", invert_pitch)
	cfg.set_value("audio", "master", volume_master)
	cfg.set_value("audio", "sfx", volume_sfx)
	cfg.set_value("audio", "ambience", volume_ambience)
	cfg.set_value("audio", "mute", settings_muted) ## (T-219) The player's own mute — see load_settings.
	cfg.set_value("game", "how_to_play_seen", how_to_play_seen)
	cfg.set_value("game", "world", world) ## (T-173) the world setting persists with the rest.
	cfg.save(settings_path)


func _physics_process(delta: float) -> void:
	_release_age += delta
	if _streak > 0:
		_combo_idle += delta
		if _combo_idle >= combo_window:
			_end_combo()


## The multiplier the most recent hit was worth (and the next chain hit will
## beat): 1, 2, 3 … capped by combo_max when set. 0 = no chain live.
func combo_multiplier() -> int:
	if combo_max > 0:
		return mini(_streak, combo_max)
	return _streak


## Whether a splat of this class earns score. A superfan's never does (T-285).
func splat_scores(kind: CitizenClass.Kind) -> bool:
	return kind != CitizenClass.Kind.SUPERFAN


## Scores a tourist splat at `pos` — the DESIGN skill shot, 100 base. The hit
## counts either way; with `scores` false it pays nothing.
func add_tourist_hit(pos: Vector3, scores: bool = true) -> int:
	tourist_hits += 1
	return _register_hit(tourist_points, pos) if scores else _register_unpaid_hit(pos)


## Scores a car splat at `pos` — the cheap target, 30 base.
func add_car_hit(pos: Vector3, scores: bool = true) -> int:
	car_hits += 1
	return _register_hit(car_points, pos) if scores else _register_unpaid_hit(pos)


## (T-115) Books a favor delta — negatives allowed, NO floor (debt stays legal,
## the T-114 lock), TOP-ONLY cap at favor_max: the balance never exceeds the
## ceiling. Emits favor_changed with the APPLIED delta (favor_after -
## favor_before — identical to the requested delta everywhere below the cap;
## on the clamping add the victory screen covers the difference). The first
## add to reach favor_max also flushes the T-073 dirty record (the run just
## ended — the victory path pays the flush the hunger path pays in _ready's
## hunger.game_over wiring) and fires favor_maxed exactly once per run; Main
## listens and ends the run. The autoload stays presentation-free.
func add_favor(delta: int, cause: String = "") -> void:
	var before := favor
	favor = mini(favor + delta, favor_max)
	favor_changed.emit(favor, favor - before)
	favor_noted.emit(favor, favor - before, cause)
	if favor >= favor_max and not favor_maxed_emitted:
		favor_maxed_emitted = true
		_flush_high_score()
		favor_maxed.emit()


## (T-114) The favor a splat is worth: the per-class delta table, cars
## included — a visitor on foot is worth the most and the superfan pays the
## same on foot or on wheels. Books through add_favor and returns the delta.
func splat_favor(kind: CitizenClass.Kind, vehicle: bool) -> int:
	var delta := splat_favor_delta(kind, vehicle)
	add_favor(delta, CitizenClass.label(kind).to_lower() + (" car" if vehicle else ""))
	return delta


## (T-151) The pure table half of splat_favor — the delta a splat of this
## class WOULD book, without booking it. Exposed so Main can stage the hit
## readouts' favor tint before the synchronous add_*_hit → hit_scored chain
## fires, while the real booking (and any victory it triggers) stays exactly
## where it has always been: after the score book, so the game-over screen
## opens with the tourist/car counters already counting the in-flight splat.
## One table, one source of truth — splat_favor() runs this same lookup.
func splat_favor_delta(kind: CitizenClass.Kind, vehicle: bool) -> int:
	var delta: int
	match kind:
		CitizenClass.Kind.VISITOR:
			delta = favor_visitor_car_splat if vehicle else favor_visitor_splat
		CitizenClass.Kind.SUPERFAN:
			delta = favor_superfan_splat
		_:
			delta = favor_civilian_car_splat if vehicle else favor_civilian_splat
	return delta


## Records the release conditions of a poop (Main relays player.pooped): the
## "fast/low dive" half of the style test is judged here, at drop time, not at
## impact — gravity gives every falling drop speed, but only a dive releases
## it fast AND low.
func on_poop_released(pos: Vector3, velocity: Vector3) -> void:
	_release_pos = pos
	_release_speed = velocity.length()
	_release_age = 0.0


## A landing always ends the chain (Main relays grounding_changed).
func on_grounding_changed(grounded: bool) -> void:
	if grounded:
		_end_combo()


## Fresh-run state (restarts, the sim harness): zeroes the score, the
## tourist/car breakdown and the combo, refills hunger. The high score is
## deliberately kept — it persists — and any beat not yet on disk is written
## first, because the bookkeeping that remembers it is cleared here.
## (T-114) Favor is per-run state too — zeroed with the score — and the
## (T-115) victory latch re-arms with it, so a fresh run can max out again.
func reset_run() -> void:
	_flush_high_score()
	score = 0
	favor = 0
	favor_maxed_emitted = false
	tourist_hits = 0
	car_hits = 0
	record_beaten = false
	_saved_this_run = false
	_end_combo()
	_release_age = 999.0
	hunger.reset()


## Reads the persisted record (boot, and the sim harness's restart round-trip).
func load_high_score() -> void:
	if not _persistence_enabled:
		return
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		high_score = int(cfg.get_value("score", "high", 0))
	if OS.has_feature("web"):
		var stored: Variant = JavaScriptBridge.eval(
				"(function(){try{return Number(localStorage.getItem('%s'))||0;}catch(e){return 0;}})()"
						% WEB_HIGH_SCORE_KEY, true)
		if stored != null:
			high_score = maxi(high_score, int(stored))


func _register_hit(base_points: int, pos: Vector3) -> int:
	_streak += 1
	_combo_idle = 0.0
	var style := _is_style_hit()
	var bonus := (1.0 + style_bonus_fraction) if style else 1.0
	var points := roundi(float(base_points) * combo_multiplier() * bonus)
	score += points
	if score > high_score:
		high_score = score
		record_beaten = true
		if not _saved_this_run: ## (T-073) The FIRST beat writes on its frame — a crash keeps the record.
			_saved_this_run = true
			_save_high_score()
		else: ## Further beats in the same run only mark the flag; game over or quit flushes.
			_high_score_dirty = true
	hit_scored.emit(points, combo_multiplier(), pos, style)
	return points


## A hit that pays nothing (T-285). It still fires `hit_scored`, with 0 points, so
## the player gets an answer. It neither lengthens the chain nor restarts its
## clock, because both would be worth score on the next hit.
func _register_unpaid_hit(pos: Vector3) -> int:
	hit_scored.emit(0, combo_multiplier(), pos, false)
	return 0


## The +50% style bonus: the hit came from a poop released during a fast, low
## pass, and released recently — a stale drop from a forgotten dive pays plain.
func _is_style_hit() -> bool:
	return _release_age <= style_release_window \
			and _release_speed >= style_min_speed \
			and _release_pos.y <= style_max_height


func _end_combo() -> void:
	_streak = 0
	_combo_idle = 0.0


## (T-073) Writes the run's accumulated beats past the first-beat save — at
## game over (hunger.game_over), when a run is reset, at the window close
## request, when a web page is hidden, or at teardown.
## A no-op while nothing is dirty.
func _flush_high_score() -> void:
	if not _high_score_dirty:
		return
	_save_high_score()
	_high_score_dirty = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_flush_high_score() ## (T-073) Alt-F4 / quit paths flush too; the dirty guard makes it a no-op when clean.


## A closing browser tab sends no quit notification, so the page's own events
## flush the record. `pagehide` covers closing and navigating away;
## `visibilitychange` covers a phone switching apps and then killing the tab.
func _watch_web_page() -> void:
	if not OS.has_feature("web"):
		return
	_page_hidden_callback = JavaScriptBridge.create_callback(_on_web_page_hidden)
	JavaScriptBridge.get_interface("window").addEventListener("pagehide", _page_hidden_callback)
	JavaScriptBridge.get_interface("document").addEventListener(
			"visibilitychange", _page_hidden_callback)


func _on_web_page_hidden(_args: Array) -> void:
	_flush_high_score()


## On the web `user://` reaches IndexedDB asynchronously, on a later frame that
## a closing tab never runs. localStorage is written before the call returns,
## so the record goes there too, and load_high_score() takes the higher one.
func _save_high_score() -> void:
	if not _persistence_enabled:
		return
	_save_count += 1
	var cfg := ConfigFile.new()
	cfg.set_value("score", "high", high_score)
	cfg.save(save_path)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('%s','%d');}catch(e){}" % [
				WEB_HIGH_SCORE_KEY, high_score], true)
