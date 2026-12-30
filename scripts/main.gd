class_name MainGame
extends Node3D
## Game shell: wires the survival loop together — the player, the city services
## (bread T-005, tourists T-007, cars T-008) and the HUD. All game-wide state —
## score, combo, high score and the Hunger clock — lives in the Game autoload
## since T-009; Main attaches the player and the services to it and renders the
## results: the HUD stats line, the bread pointer's wayfinding (T-037) and
## world-space score popups at each splat.
## The fail state (T-010) listens to Game.hunger.game_over and opens the score
## screen; restart_run() rebuilds the run in place and menu.tscn sits in front.

const HINT_AIR := "W/S pitch · A/D turn · Space flap · F poop · land by bread to eat"
const HINT_GROUND := "Grounded! W/S waddle · A/D turn · Space flap off · walk into crumbs to eat"
## The same lines for a phone, where the controls are a stick and two buttons.
const TOUCH_HINT_AIR := "Stick steers · FLAP · POOP · land by bread to eat"
const TOUCH_HINT_GROUND := "Grounded! Stick waddles · FLAP to take off · walk into crumbs to eat"
const TOUCH_RECAP_AIR := "Air: stick steers · FLAP · POOP"
const TOUCH_RECAP_GROUND := "Ground: stick waddles · FLAP to take off · walk into crumbs to eat"
## (T-023) The edge-of-world hint: shown on the same line while airborne past
## the apron — the one place with no floor ahead — naming WHY the course keeps
## bending home, ahead of the T-042 guard's fall.
const HINT_EDGE := "Nothing out there — turn back"
## (T-318) Shown while the updraft autopilot flies: what is happening, and how to stop it.
const HINT_UPDRAFT := "Riding the updraft — steer to take over"
## (T-060) The lead coach: shown on the same slot while the pigeon is airborne
## with a clean tourist-splat slate and a living tourist strolling ahead within
## coach_range. A ~15 m lead is the right order for a 4 m drop at cruise:
## sqrt(2·4/12) ≈ 0.82 s of fall at ~20 m/s. Per-run only — reset_run() zeroes
## tourist_hits, so a fresh run re-teaches; nothing persists.
const COACH_POOP := "F poop · release ~15 m early to lead them"
const TOUCH_COACH_POOP := "Tap POOP ~15 m early to lead them"
## (T-079) How long the "landing ended the ×N combo" note stays up after a
## landing kills a live combo — game time, like the HUD pulses and the T-040
## strip, so it freezes with a paused or ended run.
const COMBO_NOTE_SECONDS := 2.5
## (T-114) How long the favor delta note ("Favor: <n> / <max>  (<+delta>)")
## stays up beside the balance — the combo note's exact game-time machinery,
## so it freezes with a paused or ended run too.
const FAVOR_NOTE_SECONDS := 2.5
## (T-114) The delta note's tints: the HUD-pulse gold (main.gd's escalation
## flash) for gains, the hunger tier-2 red for losses, and the column's own
## scene fill at rest — the tint is an ALWAYS-WRITTEN override (never
## removed: removing it would strip the scene's own font_color override too).
const FAVOR_REST_COLOR := Color(1.0, 1.0, 1.0, 0.75)
const FAVOR_GAIN_COLOR := Color(1.0, 0.85, 0.3)
const FAVOR_LOSS_COLOR := Color(1.0, 0.32, 0.25)
const SCORE_POPUP_SCENE: PackedScene = preload("res://scenes/score_popup.tscn")
const HIT_MARKER_SCENE: PackedScene = preload("res://scenes/hit_marker.tscn")
const MENU_SCENE_PATH := "res://scenes/menu.tscn"
## (T-173, T-177) The resident Ames world root — swapped in for the scene's
## staged Windrow City at `_ready` (`Game.world`, default "ames" since the R1
## cutover). Every boot — game scene and instanced-Main rigs alike — plays
## Ames now; the swap keeps main.tscn world-agnostic.
const AMES_WORLD_SCENE: PackedScene = preload("res://scenes/ames_world.tscn")

## Hunger warning tiers (T-019): the bar is the fail state's messenger, so it
## changes color — and then pulses — as the clock runs down. All driven in
## game time so the flash stays deterministic under --fixed-fps and freezes
## with the world when the run is paused or over.
const HUNGER_TIER_WARN := 0.5 ## Below half the bar turns amber.
const HUNGER_TIER_DANGER := 0.25 ## Below a quarter it turns red and starts pulsing.
const HUNGER_TIER_CRITICAL := 0.10 ## Under 10% it flashes fast, from a darker red.
const TIER_REST_COLORS: Array[Color] = [
	Color(1.0, 1.0, 1.0), ## Tier 0 — healthy: untouched white.
	Color(1.0, 0.72, 0.35), ## Tier 1 — amber: start thinking about bread.
	Color(1.0, 0.32, 0.25), ## Tier 2 — red: pulsing alarm.
	Color(1.0, 0.16, 0.14), ## Tier 3 — dark red base: fast flash, still distinct if a beat is missed.
]
const TIER_PULSE_HZ: Array[float] = [0.0, 0.0, 3.0, 6.0] ## Flash rate per tier — 0 = static color.
const TIER_PULSE_TO := Color(1.0, 0.85, 0.8) ## The bright end both pulsing tiers breathe toward.
const HOME_NOTE_SECONDS := 2.5 ## (T-087, folded from T-100) Game-time seconds the "home again" note stays up.

@export_group("Juice") ## T-013
@export var hit_shake: float = 0.3 ## Camera-shake fraction per scored splat — your hits land with a tick.
@export var pulse_base_scale: float = 1.14 ## HUD pulse size at a ×2 escalation, growing per extra combo step.
@export var pulse_seconds: float = 0.3 ## Seconds the HUD pulse takes to settle back.
@export var combo_strip_seconds: float = 2.5 ## (T-040) Seconds the HUD combo strip keeps showing the last hit — game time, so it freezes with a paused or ended run.

@export_group("Off-world return") ## T-087: the guard's presentation beat — feathers at the departure point, a warm fade over the cut, the camera snapped home, the note.
@export var return_fade_peak: float = 0.65 ## Peak alpha of the warm full-screen fade that covers the guard's hard cut (taste value — Gate 3).
@export var return_fade_seconds: float = 0.6 ## Total game-time seconds the fade takes to rise to its peak and fall back to transparent.
@export var return_fade_color: Color = Color(1.0, 0.85, 0.6, 1.0) ## Warm tone of the fade — "came home", not danger.

@export_group("Coach") ## T-060: the poop lead coach.
@export var coach_range: float = 30.0 ## Flat metres at which a tourist ahead of the nose makes the lead worth teaching (a 4 m drop travels ~16 m at cruise, so the lesson must fire well before the tourist is under the beak).

@export_group("Boot") ## (T-129) The stepped city boot: the world comes up in slices the engine can render between, instead of one synchronous burst before the first frame.
## Stepped boot ON by default — the shipped game path. Instanced-Main rigs (the
## sim harness, the autoplay pilot) are detected as rigs (their parent is not
## the tree root, where change_scene_to_file mounts the game scene) and keep
## the synchronous boot regardless, so every existing scenario boots
## byte-as-today without touching them.
@export var stepped_boot: bool = true
## One paint frame between boot phases (the whole point — the engine renders
## between the slices). Exposed so a rig CAN force the sync-per-phase behavior
## without editing the boot code.
@export var boot_paint_frames: int = 1
## (T-339) Show the title overlay over the live 3D town once stepped boot
## finishes (one continuous loading screen instead of a second load on Fly).
## Ignored on sync instanced-Main rigs (`_boot_is_stepped() == false`).
@export var show_title_on_boot: bool = true

@export_group("Compatibility light") ## Light levels for the web renderer while the sun casts shadows; every other case uses the pair in main.tscn. Check with tests/tools/colour_check.tscn.
@export_range(0.0, 1.15) var compat_sun_energy: float = 0.18
@export_range(0.0, 1.0) var compat_ambient_energy: float = 0.45

@export_group("Web warm-up diet") ## (T-129, leg 3) Feature-tagged web-only overrides — experiments, each kept only if its trace delta proves it. No desktop setting moves: the diet applies only when the game runs on the web build (via the T-126 `Game.is_web()` seam) AND boots stepped.
@export var web_diet_enabled: bool = true ## Master switch for the web-only overrides below.
@export var web_shadow_atlas_size: int = 2048 ## Directional shadow atlas halved from the engine default 4096 — cheaper first-shadow compile and fill on the Compatibility renderer.
@export var web_max_physics_steps: int = 3 ## Caps catch-up ticks per stalled frame (engine default 8): a shader-compile stall repays its physics debt over more, shorter frames instead of compounding into a slideshow. At a sustained ≥ 20 fps this never dilates game time (3 × 20 = 60).

@export_group("Mobile performance tier") ## Adaptive tier active only when `Game.is_mobile()` is true: keeps ≥30 fps on mobile WebGL2 by scaling 3D resolution independently of the crisp 2D HUD, collapsing 4-split shadows to 1-split orthogonal, and tightening far clip + fog.
@export var mobile_diet_enabled: bool = true
@export var mobile_shadow_atlas_size: int = 1024
@export var mobile_shadow_distance: float = 65.0
@export var mobile_dpr_target: float = 1.15 ## Target effective 3D pixel density relative to CSS px (scales 3D down on 2x-3x Retina phones).
@export var mobile_min_render_scale: float = 0.55
@export var mobile_max_render_scale: float = 0.75
@export var mobile_camera_far: float = 2000.0 ## Well past the haze: the flat layers' depth bias cuts them off at about 1175 m.
@export var mobile_fog_begin: float = 400.0
@export var mobile_fog_end: float = AmesWorld.MOBILE_HAZE_END
@export var mobile_reticle_hz: float = 15.0
## (T-265) Dynamic 3D resolution governor on mobile: steps `scaling_3d_scale`
## down (and sheds shadows as a last resort) if rolling FPS dips below 28,
## and restores sharply when above 42. Inactive on desktop and fixed-fps rigs.
@export var mobile_governor_enabled: bool = true
@export var mobile_governor_floor_scale: float = 0.45
@export var mobile_governor_low_fps: float = 28.0
@export var mobile_governor_high_fps: float = 42.0

## (T-129) One entry per finished boot phase: {name: String, ms: int} — the
## machine-readable record behind the ms-per-phase trace line. The boot prints
## one `BOOT phase=<name> ms=<n>` line per phase and a `BOOT total` line at the
## end, on desktop AND web builds (the web numbers ride the browser console).
var boot_trace: Array[Dictionary] = []
## (T-324) Time spent in each `_boot_paint()` yield between phases: {after: String, ms: int}.
var boot_gaps: Array[Dictionary] = []
var boot_total_ms: int = 0

## (T-129, leg 3) What the last web diet actually applied, e.g.
## {"shadow_atlas": 2048, "msaa": 0, "max_physics_steps": 3} — empty when the
## diet did not run (desktop, or disabled). The machine read for the harness:
## this engine build's RenderingServer exposes the atlas SETTER only, so the
## recorded value (plus its `BOOT web_diet:` line) is the shadow half's channel;
## msaa and the steps cap are read live off the engine.
var web_diet_applied: Dictionary = {}

## What the mobile performance tier applied — empty on desktop runs.
var mobile_diet_applied: Dictionary = {}

## (T-129) Emitted after the LAST boot phase and the player handoff — the web
## export shell listens (via `JavaScriptBridge`) and only then fades the
## branded loader out over the live game.
signal boot_finished

@onready var stats_label: Label = %StatsLabel
@onready var hint_label: Label = %HintLabel
## The one persistent poop target (T-105) — the live/frozen reticle that
## replaced T-046's per-drop ring. Sibling of Player/City; the player stays
## decoupled from it (it reads the player, never the reverse).
@onready var poop_reticle: PoopReticle = %PoopReticle
@onready var bread_pointer: Label = %BreadPointer
## The bread globe (T-111) — the pointer slot's pigeon-frame instrument: a
## drawn 40 px Control that replaced the T-037 chevron (T-057 screen-space
## rebuild, T-098 climb cue and T-058 stern suffix all retired into its one
## geometric encoding). Main hands it the target's pigeon-local direction and
## the target change; the globe draws and flashes.
@onready var bread_globe: BreadGlobe = %BreadGlobe
## The last-hit line (T-040) — sits under the pointer slot in the left column.
@onready var combo_strip: Label = %ComboStrip
## The landing-cost note (T-079) — one row under the strip in the same column:
## it names the combo a landing just erased, so the ×N's disappearance teaches
## the rule at the instant it bites.
@onready var combo_note: Label = %ComboNote
## (T-114) The favor meter — one row under the landing note in the same
## column: the elders' favor as a signed balance against `Game.favor_max`,
## with a 2.5 s delta note after every change. Rest text "Favor: <n> / <max>"
## (debt is shown, not hidden). Under it sits the scene-static %FavorGoal
## caption (T-116) — the win rule in the meter's own row; no code writer.
@onready var favor_label: Label = %FavorLabel
@onready var hunger_bar: ProgressBar = %HungerBar
## The "home again" note (T-087, folded from T-100) — sits under the combo
## strip in the left column, shown by the return beat, self-hiding.
@onready var home_note: Label = %HomeNote
## The pigeon's map (T-221) — the whole-town toggle (Tab, or the touch MAP
## button). Main wires its player and world AFTER the boot's world swap, like
## the spawners; the map reads the elder system's own tables for its parks.
@onready var pigeon_map: PigeonMap = %PigeonMap
## The warm full-screen fade (T-087) that covers the guard's hard cut. Its
## alpha is driven by `_process` from `return_fade_peak`/`return_fade_seconds`;
## the scene only carries the at-rest transparent warm tone.
@onready var return_fade: ColorRect = %ReturnFade
@onready var hud_layer: CanvasLayer = $HUD
@onready var touch_controls: TouchControls = $TouchControls
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var game_over_screen: GameOverScreen = $GameOverScreen
@onready var title_layer: CanvasLayer = $TitleLayer
@onready var how_to_play: HowToPlay = $HowToPlay
@onready var title_menu: Control = %TitleMenu
@onready var player: Player = $Player
@onready var city: City = $City
@onready var bread_spawner: BreadSpawner = $BreadSpawner
@onready var tourist_spawner: TouristSpawner = $TouristSpawner
@onready var car_spawner: CarSpawner = $CarSpawner
@onready var elder_spawner: ElderSpawner = $ElderSpawner
## (T-129) The cafe furniture service joins the boot staging (it used to
## self-populate in its own _ready like the rest).
@onready var cafe_spawner: CafeSpawner = $CafeSpawner

var _combo_shown: int = 0 ## The multiplier the HUD last displayed — escalations past it pulse.
var _stats_cache: String = "" ## (T-055) The stats line last pushed to the label — the string is recomposed every frame but assigned only when score, combo or the rounded hunger percent actually moved.
var _score_pulse: Tween
var hud_warning_tier: int = 0 ## The hunger warning band the bar currently shows (0 healthy … 3 critical).
## (T-075) The rounded hunger percent the bar last painted — −1 so the _ready
## re-fire paints the initial full bar.
var _hunger_percent_shown: int = -1
var _pulse_phase: float = 0.0 ## Game-time phase of the tier flash — advanced only while a tier pulses.
var _last_hit_kind: String = "" ## (T-040) "Tourist"/"Car", stashed by the splat handlers — hit_scored carries points but not the target kind.
## (T-151) The last splat's citizen class and the favor it booked. hit_scored
## keeps its exact 4-arg payload (three harness listeners use 4-arg lambdas),
## so Main carries the class through — popup word, strip word, favor tint —
## from the node it already had in hand at splat time. Only read while
## `_last_hit_kind` is set: an empty kind is the synthetic Game.add_*_hit
## path, and those class-free entries claim no class and no tint.
var _last_hit_class: CitizenClass.Kind = CitizenClass.Kind.CIVILIAN
var _last_hit_favor_delta: int = 0 ## (T-151) Game.splat_favor's return for the last splat — 0 when the T-147 gate skipped the call or no splat happened yet.
## (T-151, T-346) Per-class splat tallies for the end screen, people and cars
## apart: every splat counts, repeats included, keyed on Kind. Cleared with the
## HUD stash in restart_run().
var _people_tally: Dictionary = {}
var _car_tally: Dictionary = {}
## (T-151) The combo strip's at-rest fill — the T-019 white the SCENE carries,
## captured in _ready and restored when the strip clears or restarts, so the
## favor tint never outlives its hit even if the scene retunes the fill.
var _combo_strip_rest_color: Color = Color(1.0, 1.0, 1.0, 0.75)
var _combo_strip_tint_shown: Color = Color(1.0, 1.0, 1.0, 0.75) ## (T-151) The strip tint last written — the T-055 write-only-on-change guard for the color half.
var _combo_strip_left: float = 0.0 ## (T-040) Game-time seconds left before the strip clears; 0 = at rest, empty.
var _return_fade_phase: float = -1.0 ## (T-087) <0 idle; 0..return_fade_seconds while the return fade runs — game time, like the tier pulse.
var _home_note_phase: float = 0.0 ## (T-087, folded from T-100) Game-time seconds the note has shown; advanced only while visible.
var _combo_note_left: float = 0.0 ## (T-079) Game-time seconds left before the landing note clears; 0 = at rest, empty.
var _favor_note_left: float = 0.0 ## (T-114) Game-time seconds left before the favor delta note clears back to the rest text; 0 = at rest.
var _favor_tint_shown: Color = FAVOR_REST_COLOR ## (T-114) The tint last written — the T-055 write-only-on-change guard for the color half.
var boot_failed: bool = false ## True when the spawn area could not be loaded; the run never starts.
var boot_in_progress: bool = false ## (T-339) True while `_boot_stepped()` is running (CaptureRecorder reports "Boot").
var title_open: bool = false ## (T-339) True while the title overlay is open over the live paused town.
var _hint_air: String = HINT_AIR ## The three hint lines in the words of this device.
var _hint_ground: String = HINT_GROUND
var _coach_poop: String = COACH_POOP
var _run_ended: bool = false ## (T-115) The FIRST ending to fire owns the run — starvation and victory both latch once, so this only guards the same-frame double fire.
var _edge_hinting: bool = false ## (T-023) True while the edge hint owns the hint line — re-evaluated every _process frame, so grounding (including the guard's teleport-then-drop) self-clears it and hands the label back to the steady-state writers (`_update_hint`, and `_on_grounding_changed`'s edge write) instead of the writers fighting.
## (T-111) The crumb the bread globe last drew — the flash memory: re-aiming
## at a DIFFERENT instance (a valid neighbour, or the fresh pick after the
## previous was just eaten and freed) flashes the globe; city-mode frames
## never touch it, so returning inside the ring re-flashes only if the
## nearest crumb actually differs. Comparisons are instance identity, and a
## freed previous compares equal to null in Godot 4 — so the drawn latch
## below, not a null test, carries the "first acquisition never flashes"
## half of the contract.
var _last_bread_target: BreadCrumb = null
## (T-111) True once any bread-mode frame has drawn a target this run. The
## "first acquisition from nothing never flashes" latch: false only before
## the first bread frame and across restart_run's reset, so the eat→re-aim
## moment (memory freed but the latch set) still counts as a change.
var _drew_bread_target: bool = false
## (T-297) What the bread label last showed — the word and the rounded
## metres. `_aim_bread_pointer` writes the label only when this would change.
var _pointer_what: String = ""
var _pointer_metres: int = -1
## (T-265) Mobile dynamic 3D resolution governor state.
var _gov_active: bool = false
var _gov_elapsed: float = 0.0
var _gov_frames: int = 0
var _gov_scale: float = 0.75
var _gov_boot_scale: float = 0.75
var _gov_low_streak: int = 0
var _gov_high_streak: int = 0
var _gov_shadows_shed: bool = false
var _scene_sun_energy: float = -1.0 ## The scene file's light pair, kept by `_match_light_to_renderer`.
var _scene_ambient_energy: float = 0.0
## (T-299) WebGL2 shader prewarm state — mounted on the active camera across
## the stepped boot's spawner paint frames, freed synchronously before flight.
var shader_prewarm_done: bool = false
var shader_prewarm_probes: int = 0
var _shader_prewarm: ShaderPrewarm = null


func _ready() -> void:
	$Sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	_match_light_to_renderer()
	if Game.world == AmesWorld.WORLD_ID: ## (T-173/T-177) the world flag: always true since the cutover — one world root.
		_swap_to_ames_world()
	if Game.speaks_touch():
		_use_touch_words()
	_combo_strip_rest_color = combo_strip.get_theme_color("font_color") ## (T-151) The scene's own T-019 fill — the tint the strip restores to.
	_combo_strip_tint_shown = _combo_strip_rest_color
	player.grounding_changed.connect(_on_grounding_changed)
	player.grounding_changed.connect(Game.on_grounding_changed) ## Landing ends the combo.
	player.pooped.connect(_on_player_pooped) ## Release conditions feed the style bonus.
	player.off_world_reset.connect(_on_off_world_reset) ## (T-087) The guard's return beat: poof, fade, camera snap, note.
	bread_spawner.crumb_eaten.connect(Game.hunger.eat)
	bread_spawner.crumb_eaten.connect(player.peck) ## Every swallowed crumb plays the eat peck (T-011).
	bread_spawner.crumb_favor.connect(Game.add_favor) ## (T-114) Owned bread books its theft.
	Game.favor_noted.connect(_on_favor_noted) ## (T-114) The HUD favor meter.
	tourist_spawner.tourist_splatted.connect(_on_tourist_splatted)
	car_spawner.car_splatted.connect(_on_car_splatted)
	Game.hit_scored.connect(_on_hit_scored)
	Game.hunger.attach_player(player)
	player.struck.connect(Game.hunger.lose_to_strike) ## (T-337) A swan's blow costs bread.
	Game.hunger.changed.connect(_on_hunger_changed)
	Game.hunger.game_over.connect(_on_game_over)
	Game.favor_maxed.connect(_on_favor_maxed) ## (T-115) The victory ending — the ceiling's own run-ender.
	## (T-221) The map reads the RESIDENT world: wired here, after the swap
	## above re-pointed `city` (the @onready `$City` grabbed the staged
	## Windrow node, which is already on its way out).
	pigeon_map.player = player
	pigeon_map.city = city
	title_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	title_layer.visible = false
	title_menu.close()
	title_menu.play_requested.connect(_on_play_requested)
	title_menu.how_to_play_requested.connect(_open_how_to_play.bind(false))
	how_to_play.closed.connect(_on_how_to_play_closed)
	pause_menu.restart_requested.connect(restart_run)
	pause_menu.menu_requested.connect(_to_menu)
	pause_menu.quit_requested.connect(_quit)
	game_over_screen.continue_requested.connect(continue_after_victory)
	game_over_screen.restart_requested.connect(restart_run)
	game_over_screen.menu_requested.connect(_to_menu)
	## (T-129) The boot: main.tscn's City holds its generate and its spawners
	## hold their first populate (staged_boot/hold_generate in the scene file),
	## so THIS decides when the world comes up — one synchronous burst on the
	## rig path, ordered slices on the game path (see `_boot_is_stepped`).
	if _boot_is_stepped():
		if not show_title_on_boot:
			Sfx.start_ambience()
		_boot_stepped()
		return
	Sfx.start_ambience() ## The looping city bed under everything (T-012).
	_boot_sync()


## (T-129) The rig tell: `change_scene_to_file` mounts the game scene directly
## under the tree root; every instanced-Main rig (sim harness scenarios, the
## autoplay pilot) parents its Main to its own driver node instead. The export
## flag stays the game-facing switch — this check is what keeps the harness's
## sync-flag defaults green untouched.
func _boot_is_stepped() -> bool:
	return stepped_boot and get_parent() == get_tree().root


## (T-173, T-177) The world flag's swap: the scene's staged Windrow City node
## (which has NOT generated — main.tscn stages it with hold_generate) gives
## its name, spot, staged-boot flag and every spawner's `city` reference to a
## fresh AmesWorld root, then frees. Runs at the top of _ready, BEFORE any
## boot phase: the spawners bound `$City` in their own (earlier) _ready, so
## their references are re-pointed here, still ahead of every populate. Since
## the T-177 cutover EVERY boot takes this branch (the default is ames; the
## Windrow generate path is retired) — game scene and instanced-Main rigs
## alike; the staged Windrow node exists only to be swapped away.
func _swap_to_ames_world() -> void:
	var windrow := city
	windrow.name = "WindrowCity" ## Free the name before the replacement claims it.
	var ames: AmesWorld = AMES_WORLD_SCENE.instantiate() as AmesWorld
	ames.name = "City"
	ames.position = windrow.position
	ames.hold_generate = windrow.hold_generate ## The stepped-boot contract rides the swap.
	add_child(ames)
	city = ames
	car_spawner.city = ames
	bread_spawner.city = ames
	tourist_spawner.city = ames
	elder_spawner.city = ames
	cafe_spawner.city = ames
	windrow.queue_free()


## (T-129) The synchronous boot — the rig path: the whole `city.generate()`
## burst and every spawner populate land inside _ready (scene child order,
## cars ahead of bread — the tailgate-crumb handover), exactly where
## City._ready and every spawner _ready performed them before T-129 held
## them. (T-178 round 2) The pigeon is placed on the corridor BEFORE the
## spawners populate — the same ordering rule the stepped path follows — so
## every band spawner anchors on the pigeon on BOTH boot paths (the round-1
## fix's claim, now true here too). The one `BOOT` line keeps the trace
## contract on this path.
func _boot_sync() -> void:
	var t0 := Time.get_ticks_msec()
	_apply_mobile_diet() ## Active only when `Game.is_mobile()` is true; desktop untouched.
	city.generate()
	_place_pigeon_on_corridor()
	_populate_staged_spawners()
	var ms := Time.get_ticks_msec() - t0
	boot_trace.append({"name": "sync_boot", "ms": ms})
	print("BOOT phase=sync_boot ms=%d" % ms)
	_finish_boot()


## (T-129) The stepped boot — the game path: the world comes up in slices the
## engine renders between (ground/slabs → buildings → visuals → spawners in
## batches, cars first — the tailgate-crumb handover — then tourists, bread,
## elders, cafes), the pigeon held frozen mid-scene until the world stands
## under it. Every phase prints its ms and records `boot_trace`; the final
## paint hands a first WARM frame to the player before the boot ends.
func _boot_stepped() -> void:
	var t0 := Time.get_ticks_msec()
	boot_in_progress = true
	boot_gaps.clear()
	boot_total_ms = 0
	_apply_web_diet() ## (T-129, leg 3) Web-only overrides, before any phase runs.
	_apply_mobile_diet() ## Mobile performance tier (no-op on desktop).
	player.process_mode = Node.PROCESS_MODE_DISABLED ## The pigeon hangs frozen while the world builds under it.
	_hold_recycle_scans(true)
	if show_title_on_boot:
		_set_gameplay_ui_visible(false)
		pause_menu.locked = true
	## (T-324) Keep the half-built 3D town hidden behind the HTML loader while
	## intermediate phases yield to paint the loading bar, so WebGL2 does not
	## re-render the town + shadow map 20+ times before boot finishes.
	_set_boot_world_hidden(true)
	_boot_run_phase("city_ground", func() -> void: city.generate_step_ground())
	_signal_web_progress(0.05)
	await _boot_paint("city_ground")
	if not is_inside_tree():
		return
	if AmesWorld.is_streamed() and AmesChunkFetcher.is_enabled() and city is AmesWorld:
		## (T-228) Web streaming mode: fetch & mount the spawn campus ring over
		## HTTP; remaining chunks stream on approach as the pigeon flies.
		var t_stream := Time.get_ticks_msec()
		var spawn_ready: bool = await (city as AmesWorld).stream_boot_spawn_chunks(
				func(f: float) -> void: _signal_web_progress(0.05 + 0.55 * f))
		if not is_inside_tree():
			return
		if not spawn_ready:
			_set_boot_world_hidden(false)
			_abort_boot()
			return
		var ms_stream := Time.get_ticks_msec() - t_stream
		boot_trace.append({"name": "city_blocks_0", "ms": ms_stream})
		print("BOOT phase=city_blocks_0 ms=%d (streamed)" % ms_stream)
		await _boot_paint("city_blocks_0")
		if not is_inside_tree():
			return
	elif city.has_method("generate_step_blocks_slice"):
		## (T-225) Sub-slice chunk construction into ~90 ms paintable batches
		## so WASM/mobile browsers paint live loader progress instead of freezing.
		var batch := 0
		var more := true
		while more:
			var slice_name := "city_blocks_%d" % batch
			var t_slice := Time.get_ticks_msec()
			more = city.call("generate_step_blocks_slice", 90)
			var ms_slice := Time.get_ticks_msec() - t_slice
			boot_trace.append({"name": slice_name, "ms": ms_slice})
			print("BOOT phase=%s ms=%d" % [slice_name, ms_slice])
			batch += 1
			var block_frac := clampf(float(batch) / 14.0, 0.0, 1.0)
			_signal_web_progress(0.05 + 0.55 * block_frac)
			await _boot_paint(slice_name)
			if not is_inside_tree():
				return
	else:
		_boot_run_phase("city_blocks", city.generate_step_blocks)
		_signal_web_progress(0.60)
		await _boot_paint("city_blocks")
		if not is_inside_tree():
			return
	if city.has_method("finish_slice_count"):
		var n_fin: int = city.call("finish_slice_count")
		for fi in n_fin:
			var idx := fi
			var vis_name := "city_visuals_%d" % idx
			_boot_run_phase(vis_name,
					func() -> void: city.call("generate_step_finish_slice", idx))
			_signal_web_progress(0.60 + 0.25 * float(idx + 1) / float(n_fin))
			await _boot_paint(vis_name)
			if not is_inside_tree():
				return
	else:
		_boot_run_phase("city_visuals", city.generate_step_finish)
		_signal_web_progress(0.85)
		await _boot_paint("city_visuals")
		if not is_inside_tree():
			return
	_place_pigeon_on_corridor() ## (T-178 round 1) The bands anchor on the pigeon, not the scene default.
	_start_shader_prewarm() ## (T-299) Compile lazy VFX/custom shaders while the loader is still up.
	## Spawner batches — cars first (their populate anchors the tailgate crumbs
	## the bread batch's survivor pass must find — the load-bearing order from
	## bread_spawner.gd's T-114 note), then tourists, bread, elders, cafes.
	_boot_run_phase("spawn_cars", car_spawner.populate)
	_signal_web_progress(0.88)
	await _boot_paint("spawn_cars")
	if not is_inside_tree():
		return
	_boot_run_phase("spawn_tourists", tourist_spawner.populate)
	_signal_web_progress(0.91)
	await _boot_paint("spawn_tourists")
	if not is_inside_tree():
		return
	_boot_run_phase("spawn_bread", bread_spawner.populate)
	_signal_web_progress(0.94)
	await _boot_paint("spawn_bread")
	if not is_inside_tree():
		return
	_boot_run_phase("spawn_elders", elder_spawner.populate)
	_signal_web_progress(0.97)
	await _boot_paint("spawn_elders")
	if not is_inside_tree():
		return
	_boot_run_phase("spawn_cafes", cafe_spawner.populate)
	## (T-181) The crosswalk yield's senses re-read AFTER the zone crowd
	## exists — the tourists populate after the cars, and the T-180 band
	## yield must watch them (the MU corner's Lincoln Way crossing).
	car_spawner.refresh_watched()
	_signal_web_progress(1.0)
	## (T-324) Reveal the completed world once right before the final warm frame
	## so WebGL2 uploads and renders the full scene behind the loader with zero
	## first-second flight hitch.
	_set_boot_world_hidden(false)
	if show_title_on_boot:
		## (T-339) Paint the title overlay over the live 3D town on the warm
		## frame so the single HTML loader fades directly onto the interactive
		## title screen with zero second loading screen.
		title_open = true
		title_layer.visible = true
		title_menu.open()
	await _boot_paint("warm") ## The first warm frame: a fully built world on screen.
	if not is_inside_tree():
		_stop_shader_prewarm()
		return
	_stop_shader_prewarm()
	_finish_boot()
	_hold_recycle_scans(false)
	player.process_mode = Node.PROCESS_MODE_INHERIT ## The world stands under it — the pigeon flies.
	boot_in_progress = false
	if show_title_on_boot:
		get_tree().paused = true ## Hold bird, hunger, traffic and governor until Fly.
	boot_total_ms = Time.get_ticks_msec() - t0
	var phases_ms := 0
	for entry: Dictionary in boot_trace:
		phases_ms += int(entry["ms"])
	var gaps_ms := 0
	for gap: Dictionary in boot_gaps:
		gaps_ms += int(gap["ms"])
	print("BOOT phase=total ms=%d phases=%d phases_ms=%d gaps_ms=%d" % [
			boot_total_ms, boot_trace.size(), phases_ms, gaps_ms])
	pigeon_map.keep_survey() ## (T-347) The map's ground, before the pack lets it go.
	if AmesDataPack.is_runtime_pack:
		AmesDataPack.release_boot_layers() ## (T-325) Free boot-only pack RAM on web.
	boot_finished.emit()
	_signal_web_ready() ## (T-129, leg 2) The web shell fades its loader from here.


## (T-339) Shows or hides gameplay HUD + TouchControls (suppressed during boot
## and while the title overlay is up).
func _set_gameplay_ui_visible(shown: bool) -> void:
	hud_layer.visible = shown
	touch_controls.visible = shown and touch_controls.should_show()


## (T-339) Opens the title overlay over the live paused town: hides HUD/touch,
## locks Esc pause, refreshes high score, and pauses gameplay/governor.
func _open_title_overlay() -> void:
	title_open = true
	pause_menu.locked = true
	_set_gameplay_ui_visible(false)
	title_layer.visible = true
	title_menu.open()
	get_tree().paused = true


## Fly: a first-time player reads the How to play screen on the way in.
func _on_play_requested() -> void:
	if Game.how_to_play_seen:
		start_from_title()
	else:
		_open_how_to_play(true)


## Swaps the title for the How to play screen; the town stays paused behind it.
## A phone gets its real controls on screen for the notes to point at. They are
## inert while the tree is paused.
func _open_how_to_play(fly: bool) -> void:
	title_layer.visible = false
	var phone := Game.speaks_touch()
	touch_controls.visible = phone
	how_to_play.open(fly, touch_controls if phone else null)


func _on_how_to_play_closed(fly: bool) -> void:
	if not Game.how_to_play_seen:
		Game.mark_how_to_play_seen()
	touch_controls.visible = false
	if fly:
		start_from_title()
	else:
		title_layer.visible = true
		title_menu.return_from_how_to_play()


## (T-339) Dismisses the title overlay straight into flight: zero scene swap,
## zero second loading screen, ambience starts inside the player's Fly gesture.
func start_from_title() -> void:
	if not title_open:
		return
	title_open = false
	title_menu.close()
	title_layer.visible = false
	pause_menu.locked = false
	Game.hunger.reset()
	_on_hunger_changed(Game.hunger.value, Game.hunger.max_value)
	_set_gameplay_ui_visible(true)
	_gov_elapsed = 0.0
	_gov_frames = 0
	get_tree().paused = false
	Sfx.start_ambience()


## (T-324) Hides or reveals the 3D world and spawner subtrees while the stepped
## boot runs behind the HTML loader. Leaves `player` (and its Camera3D +
## ShaderPrewarm child) visible so shader prewarm still renders on paint frames.
func _set_boot_world_hidden(hidden: bool) -> void:
	for n: Node3D in [city, car_spawner, bread_spawner, tourist_spawner,
			elder_spawner, cafe_spawner]:
		if n != null and is_instance_valid(n):
			n.visible = not hidden


## Holds the band spawners' recycle scans while the world loads, so a slow load
## hands over the population it staged, not one the scan has already moved.
func _hold_recycle_scans(held: bool) -> void:
	for spawner: BandSpawner in [car_spawner, tourist_spawner]:
		spawner.set_physics_process(not held)


## (T-129) One boot phase: run it, record and print its ms — the trace line the
## ticket's knob decisions read, emitted on desktop AND web builds alike.
func _boot_run_phase(phase_name: String, phase: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	phase.call()
	var ms := Time.get_ticks_msec() - t0
	boot_trace.append({"name": phase_name, "ms": ms})
	print("BOOT phase=%s ms=%d" % [phase_name, ms])


## (T-299) Mounts the tiny ShaderPrewarm rig inside the active camera's frustum
## during the stepped boot so GL Compatibility / WebGL2 compiles dynamic VFX
## and custom shaders before gameplay begins.
func _start_shader_prewarm() -> void:
	_stop_shader_prewarm()
	var cam: Camera3D = player.get_node_or_null("ChaseCamera/SpringArm3D/Camera3D") as Camera3D
	if cam == null and is_inside_tree():
		cam = get_viewport().get_camera_3d()
	if cam == null:
		return
	_shader_prewarm = ShaderPrewarm.new()
	shader_prewarm_probes = _shader_prewarm.probe_count()
	cam.add_child(_shader_prewarm)


## (T-299) Synchronously removes and frees the prewarm rig once its warm frames
## have rendered — zero leaked nodes before `boot_finished` fires.
func _stop_shader_prewarm() -> void:
	if _shader_prewarm != null and is_instance_valid(_shader_prewarm):
		var parent := _shader_prewarm.get_parent()
		if parent != null:
			parent.remove_child(_shader_prewarm)
		_shader_prewarm.free()
	_shader_prewarm = null
	if shader_prewarm_probes > 0:
		shader_prewarm_done = true


func _exit_tree() -> void:
	_stop_shader_prewarm()
	if title_open and get_tree() != null:
		get_tree().paused = false


## (T-129, T-324) Let the engine paint one full frame between phases — and
## record the paint-gap duration so phases + gaps add up to `phase=total`.
func _boot_paint(after_name: String = "") -> void:
	var t0 := Time.get_ticks_msec()
	for _i in boot_paint_frames:
		await get_tree().process_frame
	var ms := Time.get_ticks_msec() - t0
	if not after_name.is_empty():
		boot_gaps.append({"after": after_name, "ms": ms})
		print("BOOT gap=%s ms=%d" % [after_name, ms])


## (T-129) The staged spawners' first populate, in main.tscn child order on the
## sync path (cars ahead of bread — the tailgate-crumb handover). Each first
## populate wires its `regenerated` listener, so restarts re-seed exactly as
## always. (T-181) The tail re-reads the crosswalk yield's senses — the zone
## crowd exists by then and the T-180 band yield must watch it.
func _populate_staged_spawners() -> void:
	car_spawner.populate()
	bread_spawner.populate()
	tourist_spawner.populate()
	elder_spawner.populate()
	cafe_spawner.populate()
	car_spawner.refresh_watched()


## (T-178 round 1) The pigeon stands on the spawn corridor BEFORE the citizen
## spawners populate: every band spawner anchors its placement on the pigeon's
## position, and a populate against the scene-default transform staged the
## whole car fleet around the world origin — 26 cars 2–91 m from the origin,
## 99–382 m (median ~305 m) from the pigeon the boot was about to place —
## leaving ~30 s of recycle scans to pull it in. Runs on both boot paths
## ahead of `_populate_staged_spawners()` / the spawn phases, and idempotently
## from `_finish_boot` (a re-reset on the already-placed pigeon is a no-op:
## same corridor, zeroed velocity).
func _place_pigeon_on_corridor() -> void:
	player.respawn_point = city.to_local(city.spawn_point)
	## (T-023, the T-244 rectangle re-pin) The edge nudge's home: the span is
	## symmetric about the City origin and the apron (the ground collider is
	## exactly `city_span + ground_extra * 2` wide) ends half that width out —
	## 367 m at defaults, ~250 m beyond the 234 m city edge. The same
	## never-stale argument applies: restart_run() regenerates the same-seed
	## city in place, so one wiring here is enough for the run's lifetime.
	player.home_center = city.home_center() ## (T-173) world-owned guard center: the bake bounds center on ames.
	player.home_rect_half = city.home_rect_half() ## (T-244) world-owned rectangle law: each engage edge sits EDGE_CUE_LEAD inside the plate seam, so the cue fires before the straight edge on every axis.
	player.water_world = city as AmesWorld ## (T-234) the water the bird reads (null past the cast on a world that carries none).
	## (T-262) The thermal columns the bird reads, and the system's pigeon —
	## the floor's focus follows the bird from here on (the water_world
	## wiring's neighbour, never stale across restarts for the same reason).
	player.updraft_world = city as AmesWorld
	var ames_updraft_world := city as AmesWorld
	if ames_updraft_world != null:
		ames_updraft_world.set_stream_player(player) ## (T-228)
		ames_updraft_world.set_swan_prey(player) ## (T-337)
		if ames_updraft_world.updrafts != null:
			ames_updraft_world.updrafts.player = player
	player.reset_flight(player.respawn_point)


## The city-dependent tail every boot path ends with — the spawn-corridor wiring
## from _ready's last lines, byte-as-today (T-042/T-023's never-stale notes).
func _finish_boot() -> void:
	_place_pigeon_on_corridor()
	Game.hunger.reset()
	_on_hunger_changed(Game.hunger.value, Game.hunger.max_value)


## (T-129, leg 3) The web-only warm-up diet: smaller directional shadow atlas,
## MSAA off, and a lower per-frame physics catch-up cap — experiments against
## the first-draw stall, gated on the T-126 `Game.is_web()` seam so no desktop
## setting ever moves. Applied only on the stepped (game) boot, before any
## phase runs.
func _apply_web_diet() -> void:
	if not web_diet_enabled or not Game.is_web():
		return
	RenderingServer.directional_shadow_atlas_set_size(web_shadow_atlas_size, true)
	if not Game.is_mobile():
		RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun != null and not Game.is_mobile():
		## Desktop web halves shadow pass count (4 splits → 2) with negligible
		## difference inside the 100 m shadow distance.
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	Engine.max_physics_steps_per_frame = web_max_physics_steps
	web_diet_applied = {
		"shadow_atlas": web_shadow_atlas_size,
		"msaa": get_viewport().msaa_3d,
		"max_physics_steps": Engine.max_physics_steps_per_frame,
	}
	print("BOOT web_diet: shadow_atlas=%d msaa=off max_physics_steps=%d" % [
			web_shadow_atlas_size, web_max_physics_steps])


## The scene's sun and ambient make a sunlit surface show its authored colour.
## That holds everywhere except the web's Compatibility renderer while the sun
## casts shadows: there the sun is a second pass added on top of the first, and
## the same energies bleach pale walls. So that one case gets its own pair, and
## the frame-rate governor calls this again whenever it turns shadows off or on.
func _match_light_to_renderer() -> void:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if sun == null or world_env == null or world_env.environment == null:
		return
	if _scene_sun_energy < 0.0: ## First call: keep the scene's pair to return to.
		_scene_sun_energy = sun.light_energy
		_scene_ambient_energy = world_env.environment.ambient_light_energy
		world_env.environment = world_env.environment.duplicate() as Environment
	sun.light_energy = compat_sun_energy if sun.shadow_enabled else _scene_sun_energy
	world_env.environment.ambient_light_energy = \
			compat_ambient_energy if sun.shadow_enabled else _scene_ambient_energy


## Adaptive mobile performance tier: runs only when `Game.is_mobile()` is true.
## Keeps 2D HUD and touch controls at native DPR while scaling 3D fill rate on
## high-DPI mobile screens, collapsing directional shadows to a single 65 m
## orthogonal pass, tightening far clip + matched fog, and halving reticle
## raycast frequency.
func _apply_mobile_diet() -> void:
	if not mobile_diet_enabled or not Game.is_mobile():
		return
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	var dpr := Game.device_pixel_ratio()
	var render_scale := clampf(mobile_dpr_target / dpr,
			mobile_min_render_scale, mobile_max_render_scale)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = render_scale
	Engine.max_physics_steps_per_frame = web_max_physics_steps
	RenderingServer.directional_shadow_atlas_set_size(mobile_shadow_atlas_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_HARD)
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = mobile_shadow_distance
	var cam := player.get_node_or_null("ChaseCamera/SpringArm3D/Camera3D") as Camera3D
	if cam != null:
		cam.far = mobile_camera_far
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		## Duplicate so we never mutate the shared scene resource across runs.
		var env := world_env.environment.duplicate() as Environment
		env.fog_depth_begin = mobile_fog_begin
		env.fog_depth_end = mobile_fog_end
		world_env.environment = env
	if poop_reticle != null:
		poop_reticle.set_live_refresh_hz(mobile_reticle_hz)
	mobile_diet_applied = {
		"shadow_atlas": mobile_shadow_atlas_size,
		"shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
		"shadow_distance": mobile_shadow_distance,
		"render_scale": render_scale,
		"camera_far": mobile_camera_far,
		"fog_begin": mobile_fog_begin,
		"fog_end": mobile_fog_end,
		"reticle_hz": mobile_reticle_hz,
	}
	_gov_active = mobile_governor_enabled
	_gov_scale = render_scale
	_gov_boot_scale = render_scale
	_gov_elapsed = 0.0
	_gov_frames = 0
	_gov_low_streak = 0
	_gov_high_streak = 0
	_gov_shadows_shed = false
	print("BOOT mobile_diet: scale=%.2f (dpr=%.2f) shadow=ortho/%d/%.0fm far=%.0f fog=%.0f..%.0f" % [
			render_scale, dpr, mobile_shadow_atlas_size, mobile_shadow_distance,
			mobile_camera_far, mobile_fog_begin, mobile_fog_end])


## (T-265) One 1 Hz governor step on mobile: drops 3D render scale toward
## `mobile_governor_floor_scale` (and sheds directional shadows as a last resort
## after two consecutive <26 fps windows) to hold a 30 fps floor, stepping back
## up with 2-window hysteresis when headroom exceeds `mobile_governor_high_fps`.
func step_mobile_fps_governor(avg_fps: float) -> void:
	if not _gov_active:
		return
	var vp := get_viewport()
	if avg_fps < mobile_governor_low_fps:
		_gov_high_streak = 0
		_gov_low_streak += 1
		if _gov_scale > mobile_governor_floor_scale + 0.001:
			_gov_scale = maxf(mobile_governor_floor_scale, _gov_scale - 0.05)
			if vp != null:
				vp.scaling_3d_scale = _gov_scale
			_gov_low_streak = 0
		elif avg_fps < mobile_governor_low_fps - 2.0 and _gov_low_streak >= 2 \
				and not _gov_shadows_shed:
			var sun := get_node_or_null("Sun") as DirectionalLight3D
			if sun != null:
				sun.shadow_enabled = false
				_match_light_to_renderer()
			_gov_shadows_shed = true
			_gov_low_streak = 0
	elif avg_fps > mobile_governor_high_fps:
		_gov_low_streak = 0
		_gov_high_streak += 1
		if _gov_high_streak >= 2:
			_gov_high_streak = 0
			if _gov_shadows_shed:
				var sun := get_node_or_null("Sun") as DirectionalLight3D
				if sun != null:
					sun.shadow_enabled = true
					_match_light_to_renderer()
				_gov_shadows_shed = false
			elif _gov_scale < _gov_boot_scale - 0.001:
				_gov_scale = minf(_gov_boot_scale, _gov_scale + 0.05)
				if vp != null:
					vp.scaling_3d_scale = _gov_scale
	else:
		_gov_low_streak = 0
		_gov_high_streak = 0


## (T-225) Feed sliced-boot progress (0..1) to the web shell progress bar.
func _signal_web_progress(frac: float) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.pigeonBootProgress && window.pigeonBootProgress(%.3f);" % clampf(frac, 0.0, 1.0), true)


## The town could not be loaded, so there is nothing safe to fly over. The world
## stays frozen and the loader page says so, with a button that reloads it.
func _abort_boot() -> void:
	boot_in_progress = false
	boot_failed = true
	title_open = false
	title_layer.visible = false
	title_menu.close()
	get_tree().paused = true
	print("BOOT failed: the spawn area did not load")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.pigeonFailed && window.pigeonFailed();", true)


## (T-129, leg 2) Tell the web export shell the game is warm: the loader holds
## until THIS lands — after the last boot phase and a first warm frame — then
## fades out over the live game. Desktop builds never reach the bridge.
func _signal_web_ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.pigeonReady && window.pigeonReady();", true)


func _process(delta: float) -> void:
	var combo := Game.combo_multiplier()
	var combo_text := ("    ×%d combo" % combo) if combo >= 2 else ""
	if Game.combo_max > 0 and combo >= Game.combo_max:
		combo_text += " (max)"
	## (T-055) The content moves at human pace (score, combo, rounded hunger %),
	## so the label write happens only on change — the composition stays local.
	var stats := "Score: %d%s    Hunger: %d%%" % [
			Game.score, combo_text, roundi(Game.hunger.value)]
	if stats != _stats_cache:
		_stats_cache = stats
		stats_label.text = stats
	if combo >= 2 and combo > _combo_shown:
		_pulse_score(combo) ## Escalation — the score line pulses (T-013).
	_combo_shown = combo
	var pulse_hz: float = TIER_PULSE_HZ[hud_warning_tier]
	if pulse_hz > 0.0: ## Danger tiers breathe between their rest color and the bright end.
		_pulse_phase += delta * pulse_hz * TAU
		var beat := 0.5 + 0.5 * sin(_pulse_phase)
		hunger_bar.modulate = TIER_REST_COLORS[hud_warning_tier].lerp(TIER_PULSE_TO, beat)
	_update_bread_pointer() ## Wayfinding (T-037) — refreshed alongside the stats line.
	_update_edge_hint() ## The T-023 turn-back cue past the apron — same game-time cadence.
	_update_hint() ## The T-060 poop lead coach — owns the slot's steady state, same game-time cadence.
	if _combo_strip_left > 0.0: ## (T-040) The strip expires in game time like the tier pulse —
		_combo_strip_left -= delta ## deterministic under --fixed-fps, frozen while paused/over.
		if _combo_strip_left <= 0.0:
			_combo_strip_left = 0.0
			combo_strip.text = ""
			_show_strip_tint(_combo_strip_rest_color) ## (T-151) The favor tint never outlives its hit.
	if _return_fade_phase >= 0.0: ## (T-087) The return fade runs in game time like the tier pulse —
		_return_fade_phase += delta ## deterministic under --fixed-fps, frozen with a paused world.
		if _return_fade_phase >= return_fade_seconds:
			_return_fade_phase = -1.0
			return_fade.color.a = 0.0
		else:
			var half := return_fade_seconds * 0.5
			var rise := _return_fade_phase / half
			return_fade.color.a = return_fade_peak * minf(rise, 2.0 - rise) ## Rise over the first half, fall over the rest.
	if home_note.visible: ## (T-087, folded from T-100) The note expires in game time like the combo strip.
		_home_note_phase += delta
		if _home_note_phase >= HOME_NOTE_SECONDS:
			home_note.visible = false
			_home_note_phase = 0.0
	if _combo_note_left > 0.0: ## (T-079) The landing note expires on the same game-time
		_combo_note_left -= delta ## cadence as the strip — the countdown guard makes the
		if _combo_note_left <= 0.0: ## clear a once-per-expiry write, never per-frame churn.
			_combo_note_left = 0.0
			combo_note.text = ""
			combo_note.visible = false
	if _favor_note_left > 0.0: ## (T-114) The favor delta note expires on the same
		_favor_note_left -= delta ## game-time cadence — frozen by pause like the strip.
		if _favor_note_left <= 0.0:
			_favor_note_left = 0.0
			_show_favor(Game.favor, 0) ## Back to the rest text, no tint.
	if _gov_active and delta > 0.0 and delta < 0.25 \
			and player.process_mode != Node.PROCESS_MODE_DISABLED \
			and not get_tree().paused:
		_gov_elapsed += delta
		_gov_frames += 1
		if _gov_elapsed >= 1.0:
			var avg_fps := float(_gov_frames) / _gov_elapsed
			_gov_elapsed = 0.0
			_gov_frames = 0
			step_mobile_fps_governor(avg_fps)


## The HUD pulse (T-013): a combo escalation bumps the score line up a size —
## a bit more with every extra step, capped — flashes it gold, then the whole
## thing eases back to rest within pulse_seconds. Scale arcs up (TRANS_BACK,
## a little overshoot) and back in two sequential steps; the color fade runs
## alongside the settle. A new escalation mid-pulse kills and restarts it, so
## the label always ends back at rest.
func _pulse_score(combo: int) -> void:
	stats_label.pivot_offset = stats_label.size * 0.5
	stats_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	var peak := Vector2.ONE * (pulse_base_scale + 0.05 * clampf(combo - 2, 0.0, 4.0))
	if _score_pulse != null and _score_pulse.is_valid():
		_score_pulse.kill()
	_score_pulse = create_tween()
	_score_pulse.tween_property(stats_label, "scale", peak, pulse_seconds * 0.4) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_score_pulse.tween_property(stats_label, "scale", Vector2.ONE, pulse_seconds * 0.6) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_score_pulse.parallel().tween_property(stats_label, "theme_override_colors/font_color",
			Color.WHITE, pulse_seconds)


## The bread pointer (T-037), on the T-111 bread globe: one HUD slot under the
## hint block, two modes, no minimap. Inside the town the slot aims the
## globe's segment at the nearest living crumb and counts the metres down
## ("bread 23 m"); past the town's edge the same slot aims home instead
## ("city 141 m", horizontal distance to city.spawn_point). The edge is the
## WORLD's — `City.is_off_city()`, the `home_center()` / `home_rect_half()`
## convention (T-260): half the city span on the base world, the T-244 engage
## rectangle on Ames, so from Ames's spawn to its farthest corner the slot
## points at crumbs. Until T-260 this method tested half the city span
## itself, a 117 m circle about a pack origin that sits on the Ames map's
## west edge — "city" from nearly the whole town. The segment carries the
## target's direction RELATIVE TO
## THE PIGEON'S OWN ORIENTATION — steer along it and you intersect the bread —
## so vertical (the T-098 climb cue's job) and stern (the T-058 suffix's job)
## are the same geometric fact as the bearing, and the readout text is the
## minimal remainder: "<what> <n> m", nothing else.
## Hidden whenever it has nothing to say. The flash: when the bread branch
## names a crumb that is a DIFFERENT instance than the one last drawn — a
## just-eaten (freed) previous counts, first acquisition from nothing never
## flashes, city frames never touch the memory — the globe flashes gold and
## back over its flash_seconds of game time.
func _update_bread_pointer() -> void:
	var pigeon_pos := player.global_position
	if city.is_off_city(pigeon_pos): ## (T-260) The world's own edge: the base circle, Ames's T-244 rectangle.
		var home := city.spawn_point
		var flat_home := Vector2(home.x - pigeon_pos.x, home.z - pigeon_pos.z)
		bread_globe.visible = true
		_aim_bread_pointer(home, "city", flat_home.length())
		return
	var crumb := bread_spawner.nearest_crumb(pigeon_pos)
	if crumb == null:
		bread_pointer.visible = false
		bread_globe.clear()
		return
	if crumb != _last_bread_target or not _drew_bread_target:
		if _drew_bread_target:
			bread_globe.flash() ## A different crumb than the one last drawn.
		_last_bread_target = crumb
		_drew_bread_target = true
	bread_globe.visible = true
	_aim_bread_pointer(crumb.global_position, "bread",
			pigeon_pos.distance_to(crumb.global_position))


## Points the shared slot at `target`: text "<what> <m> m" — the whole readout
## since T-111 (the T-098 ▲/▼ cue and the T-058 stern suffix are gone; the
## globe's segment slope and down-swing ARE those reads now). The globe aims
## through the same mapping every frame: the target's direction in the
## pigeon's own frame — `basis.inverse() * delta.normalized()`, full basis
## (bank included) — handed to BreadGlobe.aim(), which projects it through its
## fixed tilted vantage. The only guard that survives from the T-057 camera
## era is the zero-delta one: a target ON the pigeon (delta length² < 0.0001)
## has no honest direction — normalized() would be a NaN — so the last drawn
## direction is kept instead. The widget reads no camera: behind-lens and
## degenerate-unprojection hazards do not exist for a pigeon-frame instrument.
## (T-297) The label is written only when what it would say changes — the
## rounded metres and the word — not every frame.
func _aim_bread_pointer(target: Vector3, what: String, distance: float) -> void:
	bread_pointer.visible = true
	bread_globe.visible = true
	var to_target := target - player.global_position
	if to_target.length_squared() < 0.0001:
		return ## Zero-delta: keep the last drawn direction — never a NaN.
	var metres := roundi(distance)
	if what != _pointer_what or metres != _pointer_metres:
		_pointer_what = what
		_pointer_metres = metres
		bread_pointer.text = "%s %d m" % [what, metres]
	bread_globe.aim(player.global_transform.basis.inverse() * to_target.normalized())


## Names the touch controls wherever the scene names keys: the hint line, the
## pause menu's recap and buttons, and the score screen's buttons.
func _use_touch_words() -> void:
	_hint_air = TOUCH_HINT_AIR
	_hint_ground = TOUCH_HINT_GROUND
	_coach_poop = TOUCH_COACH_POOP
	hint_label.text = _hint_air
	(%AirControls as Label).text = TOUCH_RECAP_AIR
	(%GroundControls as Label).text = TOUCH_RECAP_GROUND
	Game.drop_key_names(pause_menu)
	Game.drop_key_names(game_over_screen)


## The edge-of-world hint (T-023, the T-244 rectangle re-pin): while the cue
## is wired (a non-zero `home_rect_half`) and the pigeon is airborne past the
## engage rectangle — the same shared edge test (`past_home_edge()`) the nudge
## itself reads, so the hint names WHY the course keeps bending home exactly
## where it starts bending, on every axis, before the plate's straight seam —
## instead of letting the pigeon discover the void by falling. Back inside (or
## grounded — which includes the T-042 guard's teleport, whose drop lands on
## the corridor well inside the rectangle) the normal air/ground hint returns.
## The `_edge_hinting` flag coordinates the two writers: the grounding handler
## leaves the line alone while the edge hint owns it, and every write here is
## edge-triggered, so idle frames touch nothing. The T-087 beat's
## `%ReturnFade`/`%HomeNote` are separate UI — untouched here.
func _update_edge_hint() -> void:
	var past_edge := not player.is_grounded and player.past_home_edge()
	if past_edge == _edge_hinting:
		return ## Idle frame — no write.
	_edge_hinting = past_edge
	hint_label.text = HINT_EDGE if past_edge \
			else (_hint_ground if player.is_grounded else _hint_air)


## The hint slot's steady-state owner (T-060): while the T-023 edge hint is up
## it yields (`_update_edge_hint` writes the line that frame); otherwise the
## slot reads COACH_POOP exactly while the lesson applies — airborne, no
## tourist splat on this run's slate yet (keyed on `Game.tourist_hits`, NOT on
## `hit_scored`, so a car splat never kills the coach; `reset_run()` zeroes it,
## so a fresh run re-teaches) and a living tourist strolling ahead within
## coach_range — the lead is only worth teaching with a target to lead. Any
## other state shows the plain grounding hint. This absorbs
## `_on_grounding_changed`'s edge write the next _process frame (its write
## still fires first, so landing/takeoff swaps the line instantly; this frame
## re-decides whether the coach should own it) — one steady-state decision, no
## fight, no flicker. Every write is guarded by a text-changed check so idle
## frames touch nothing (the T-035/T-055 redundant-write pattern).
func _update_hint() -> void:
	if _edge_hinting:
		return ## (T-023) The turn-back cue owns the line while it is up.
	var eligible := not player.is_grounded and Game.tourist_hits == 0 \
			and _tourist_ahead_within(coach_range)
	var want := _coach_poop if eligible \
			else (_hint_ground if player.is_grounded else _hint_air)
	if player.is_riding_updraft:
		want = HINT_UPDRAFT
	if hint_label.text != want:
		hint_label.text = want


## True while some living tourist stands within `range_m` (flat) of the pigeon
## AND ahead-ish of its nose — the flat forward vector dotted with the flat
## pigeon→tourist offset stays positive. The dot test keeps the lesson pointed
## where the player is heading. (T-297) The scan is `TouristSpawner.any_living_ahead`'s
## one allocation-free pass; it used to go through `living_tourists()`, which
## builds two arrays a call, sixty times a second until the first splat.
func _tourist_ahead_within(range_m: float) -> bool:
	var flat_fwd := -player.transform.basis.z
	flat_fwd.y = 0.0
	if flat_fwd.length_squared() < 0.0001:
		return false
	return tourist_spawner.any_living_ahead(player.global_position, flat_fwd.normalized(), range_m)


## The hunger bar mirrors Game.hunger.changed — the number stays on the stats
## line, and the bar carries the T-019 warning tiers. (T-075) The write-back is
## guarded: max_value is assigned only when it differs, and the bar's value
## only when the rounded percent OR the warning tier changes — a tier boundary
## can cross while the rounded percent stands still (50.4% → percent 50,
## tier 0; 49.98% → percent 50, tier 1) — so the setter's per-drain-tick
## emissions for a bar creeping 0.225%/s leave the Control untouched between
## real changes. Entering a tier paints its rest color and rewinds the pulse
## phase (entering a quiet tier leaves the bar parked there — never stranded
## mid-flash), while the _process pulse owns the animation between ticks. The
## explicit re-fires in _ready and restart_run stay: idempotent against the
## caches, so a skipped write only happens when the bar already shows that
## state.
func _on_hunger_changed(value: float, max_value: float) -> void:
	if hunger_bar.max_value != max_value:
		hunger_bar.max_value = max_value
	var fraction := value / max_value if max_value > 0.0 else 0.0
	var tier := 3
	if fraction > HUNGER_TIER_CRITICAL:
		tier = 2
	if fraction > HUNGER_TIER_DANGER:
		tier = 1
	if fraction > HUNGER_TIER_WARN:
		tier = 0
	var percent := roundi(fraction * 100.0)
	if percent != _hunger_percent_shown or tier != hud_warning_tier:
		_hunger_percent_shown = percent
		hunger_bar.value = value
	if tier != hud_warning_tier:
		hud_warning_tier = tier
		_pulse_phase = 0.0
		hunger_bar.modulate = TIER_REST_COLORS[tier]


## Release conditions for the style bonus: where and how fast the poop left
## the pigeon — the Game autoload judges "fast/low dive" from this.
## (T-105, replacing T-046's per-drop marker spawn) Main freezes the ONE
## persistent reticle onto the fresh drop — the reticle is instanced in
## main.tscn and never spawns or frees per press; a re-press under cooldown
## re-snaps it to the newest drop. The player stays decoupled, the same shape
## the harness asserts for poop.gd itself.
func _on_player_pooped(poop: Poop) -> void:
	poop_reticle.lock_to(poop)
	Game.on_poop_released(poop.global_position, poop.linear_velocity)


## The return beat (T-087): Main's half of the off-world guard's presentation,
## fired synchronously from the guard while `from` is still the void position
## (the emit precedes reset_flight). Feathers poof at the departure point — the
## same OneShotBurst the flap uses, self-cleaning via the juice_effects group —
## the chase camera snaps onto its corridor follow target so the next frame
## dampens in place instead of lerping ~755 m across the world, the warm HUD
## fade starts rising to cover the cut, and the "home again" note shows (the
## T-100 consolidation). The snap is deferred because the emit fires BEFORE
## reset_flight: called synchronously it would read the void position and
## re-create the very cross-world chase it exists to kill — deferred, it runs
## after the same frame's reset and lands on the corridor target. Still no
## sound, no popup: the guard's quiet contract keeps its audio silence — this
## is only the visual beat.
func _on_off_world_reset(from: Vector3) -> void:
	var poof: OneShotBurst = player.feather_scene.instantiate()
	add_child(poof)
	poof.global_transform = Transform3D(Basis.IDENTITY, from)
	player.chase_camera.call_deferred("snap_home") ## (T-087) After this frame's reset_flight — see above.
	return_fade.color = Color(return_fade_color.r, return_fade_color.g,
			return_fade_color.b, 0.0)
	_return_fade_phase = 0.0
	home_note.visible = true
	_home_note_phase = 0.0


## Tourist splats feed the Game autoload's table (100 base, DESIGN); the popup
## spawns from the hit_scored event. (T-040) hit_scored carries points but not
## the target kind, so the kind word for the HUD combo strip is stashed here —
## the synchronous add_tourist_hit → hit_scored chain reads it right back.
## (T-114) The splat also books the per-class favor delta — deliberately a
## separate call beside the score call, NOT a changed add_*_hit signature: the
## harness stages synthetic `Game.add_tourist_hit` calls (the T-060 coach leg)
## and those must stay favor-silent. (T-147) The favor call is ONCE per
## target: the gate reads the node's own `splatted_once` — false exactly on
## the first splat (the flag is set after the synchronous emit returns — the
## order is the whole gate, see Tourist.splatted_once) — so repeats keep the
## score, the marker and the panic but book zero favor. (T-151) The class and
## the booked favor delta ride the same stash: the delta is staged from
## Game.splat_favor_delta — the SAME pure table splat_favor itself runs —
## before add_tourist_hit, so the synchronous hit_scored chain composes this
## hit's popup and strip with the tint already known. The real splat_favor
## call stays AFTER the score book (order unchanged from T-147): a favor
## climb that ends the run opens the score screen with the counters already
## counting THIS splat.
func _on_tourist_splatted(tourist: Tourist) -> void:
	_last_hit_kind = "Tourist"
	_last_hit_class = tourist.citizen_class ## (T-151) Read here already — now it reaches the readouts.
	_people_tally[tourist.citizen_class] = \
			int(_people_tally.get(tourist.citizen_class, 0)) + 1 ## (T-151) Every splat counts.
	var books_favor: bool = not tourist.splatted_once ## (T-147) First splat only — repeats book 0.
	_last_hit_favor_delta = Game.splat_favor_delta(tourist.citizen_class, false) \
			if books_favor else 0
	_spawn_hit_marker(tourist) ## The ring marks WHICH body took the hit (T-040).
	Game.add_tourist_hit(tourist.global_position, Game.splat_scores(tourist.citizen_class))
	if books_favor:
		_last_hit_favor_delta = Game.splat_favor(tourist.citizen_class, false)


## Car splats feed the Game autoload's table (30 base — the cheap target,
## DESIGN pillar 3); the popup spawns from the hit_scored event. Same kind
## stash and marker as the tourist path (T-040). (T-114) The car's own class
## books the vehicle favor delta — the visitor car is the jackpot. (T-147)
## The favor call is ONCE per target: the gate reads the node's own
## `splatted_once` — false exactly on the first splat (the flag is set after
## the synchronous relay chain returns — the order is the whole gate, see
## Car.splatted_once) — so re-splatting a parked car keeps the honk, the
## score and the combo but books zero favor, both signs. (T-151) Class +
## delta + tally as on the tourist path: the tint's delta stages from the
## shared pure table before the score chain fires; the real booking stays
## after it, so a victory opened by this very splat reads complete counters.
func _on_car_splatted(car: Car) -> void:
	_last_hit_kind = "Car"
	_last_hit_class = car.citizen_class ## (T-151)
	_car_tally[car.citizen_class] = \
			int(_car_tally.get(car.citizen_class, 0)) + 1 ## (T-151) Every splat counts.
	var books_favor: bool = not car.splatted_once ## (T-147) First splat only — repeats book 0.
	_last_hit_favor_delta = Game.splat_favor_delta(car.citizen_class, true) \
			if books_favor else 0
	_spawn_hit_marker(car) ## The ring marks WHICH body took the hit (T-040).
	Game.add_car_hit(car.global_position, Game.splat_scores(car.citizen_class))
	if books_favor:
		_last_hit_favor_delta = Game.splat_favor(car.citizen_class, true)


## The hit marker (T-040): a one-shot ring burst at the hit point, parented to
## the hit body (the poop.gd burst-parenting pattern) so it rides a moving
## tourist/car for its brief life; OneShotBurst frees it when it burns out.
func _spawn_hit_marker(target: Node3D) -> void:
	var marker: OneShotBurst = HIT_MARKER_SCENE.instantiate()
	target.add_child(marker)
	marker.global_transform = Transform3D(Basis.IDENTITY, target.global_position)


## Every scored hit gets a floating "+100 ×2" at the splat (T-009), a tiny
## camera shake on the pigeon's own handiwork (T-013) and the HUD pulse when
## the combo escalates (fired from _process). (T-040) It also composes the HUD
## combo strip — kind + points, " ×N" once chained — the "what/worth" line that
## outlives the world popup's short life on screen. (T-038) The style flag
## rides along too: the popup tags and tints styled payouts. (T-151) The
## splat's class NAMES the readout — "Visitor +100" / "Civilian car +30" —
## and the favor it booked tints both the popup and the strip (gold gains,
## red losses, the at-rest colors at 0). The signal keeps its exact 4-arg
## payload, so the class comes from the stash the splat handlers set; an
## empty kind — the synthetic Game.add_tourist_hit / add_car_hit entries —
## composes the bare legacy form claiming no class and no tint. A styled
## popup keeps its STYLE gold over the gain tint. A hit that cost favor opens
## with the cost and stays red: "-1 favor · Civilian +100" on the strip, and
## only "-1 favor · Civilian" on the popup (T-285).
func _on_hit_scored(points: int, multiplier: int, pos: Vector3, style: bool) -> void:
	var prefix := _last_hit_class_prefix()
	if _last_hit_favor_delta < 0:
		prefix = "%d favor · %s" % [_last_hit_favor_delta, prefix]
	elif points <= 0:
		prefix += "· no score"
	var popup_tint := Color(1.0, 1.0, 1.0, 1.0)
	var strip_tint := _combo_strip_rest_color
	if _last_hit_favor_delta > 0:
		popup_tint = FAVOR_GAIN_COLOR
		strip_tint = FAVOR_GAIN_COLOR
	elif _last_hit_favor_delta < 0:
		popup_tint = FAVOR_LOSS_COLOR
		strip_tint = FAVOR_LOSS_COLOR
	var popup: ScorePopup = SCORE_POPUP_SCENE.instantiate()
	var costly := _last_hit_favor_delta < 0 ## Only the cost floats up: short enough to read, and no prize for a mistake.
	popup.setup(0 if costly else points, multiplier, pos, style and not costly, prefix, popup_tint)
	add_child(popup)
	player.chase_camera.add_shake(hit_shake)
	combo_strip.text = ScorePopup.format_text(points, multiplier, false, prefix)
	_combo_strip_left = combo_strip_seconds
	_show_strip_tint(strip_tint)


## (T-151) The class word the last splat's readouts open with — "Visitor ",
## "Civilian car " (the prefix carries its own trailing space) — or "" when
## the stash is empty: the synthetic add_*_hit entries render the bare legacy
## forms, claiming no class. Composed from the kind stash the T-040 chain
## already keeps; the ticket's own word list, spelled by CitizenClass.label.
func _last_hit_class_prefix() -> String:
	if _last_hit_kind.is_empty():
		return ""
	var word := CitizenClass.label(_last_hit_class)
	if _last_hit_kind == "Car":
		return "%s car " % word
	return "%s " % word


## (T-151) The combo strip's favor tint — gold gains, red losses, the scene's
## T-019 fill at rest — guarded so idle frames never touch the Control (the
## T-055 write-only-on-change pattern).
func _show_strip_tint(tint: Color) -> void:
	if _combo_strip_tint_shown != tint:
		_combo_strip_tint_shown = tint
		combo_strip.add_theme_color_override("font_color", tint)


## (T-114) The favor meter's driver: every `Game.favor_noted` re-writes the
## label — rest text is the signed balance against the elders' ceiling
## (T-116: "Favor: <n> / <favor_max>", interpolated from the export so a
## retune re-labels itself), and a non-zero delta appends the
## note ("Favor: <n> / <favor_max>  (<+d> <cause>)", T-153), tints the row (gold gains, red
## losses) and arms the 2.5 s game-time expiry that `_process` clears back to
## rest. Both writes are guarded (the T-055 write-only-on-change rule): idle
## frames touch nothing. The autoload books; this renders.
func _on_favor_noted(favor: int, delta: int, cause: String) -> void:
	_show_favor(favor, delta, cause)
	if delta != 0:
		_favor_note_left = FAVOR_NOTE_SECONDS ## A fresh change restarts the window.


## (T-114) Composes and writes the favor row — guarded text, guarded tint.
## delta 0 is the at-rest form: balance against the T-115 ceiling, the
## column's scene fill. Debt still reads — the T-114 no-floor lock shown.
func _show_favor(favor: int, delta: int, cause: String = "") -> void:
	var text := "Favor: %d / %d" % [favor, Game.favor_max]
	if delta != 0:
		text += "  (%s)" % ("%+d %s" % [delta, cause]).strip_edges()
	if favor_label.text != text:
		favor_label.text = text
	var tint := FAVOR_REST_COLOR
	if delta > 0:
		tint = FAVOR_GAIN_COLOR
	elif delta < 0:
		tint = FAVOR_LOSS_COLOR
	if _favor_tint_shown != tint:
		_favor_tint_shown = tint
		favor_label.add_theme_color_override("font_color", tint)


## The fail state (T-010): starvation opens the score screen — final score,
## the persisted high score, the splat breakdown and the favor — and freezes the
## run (the screen owns the pause; Esc-pausing is locked out by PauseMenu).
## The signal fires exactly once per run (T-005 latch). (T-115) The
## `_run_ended` guard makes the first ending the owner: if a victory already
## opened the screen this same frame, starvation changes nothing (and vice
## versa in _on_favor_maxed).
func _on_game_over() -> void:
	if _run_ended:
		return
	_run_ended = true
	pause_menu.locked = true
	_set_gameplay_ui_visible(false) ## (T-346) The frozen HUD would contradict the screen.
	game_over_screen.open(Game.score, Game.high_score,
			Game.tourist_hits, Game.car_hits, _people_tally, _car_tally,
			Game.favor, Game.record_beaten)
	print("HUNGER: game over — signal fired at zero")


## (T-115) The victory ending: the elders' favor reached `favor_max` (fired
## exactly once per run by the autoload's own latch), so the run ends as a
## WIN — the same screen contract as starvation, in the victory register.
## The same `_run_ended` first-wins rule as _on_game_over guards the
## same-frame double fire (hunger reaching zero and a splat crossing the
## ceiling in one physics frame must not open the screen twice).
func _on_favor_maxed() -> void:
	if _run_ended:
		return
	_run_ended = true
	pause_menu.locked = true
	_set_gameplay_ui_visible(false) ## (T-346) The frozen HUD would contradict the screen.
	game_over_screen.open_victory(Game.score, Game.high_score,
			Game.tourist_hits, Game.car_hits, _people_tally, _car_tally,
			Game.favor, Game.record_beaten)


## (T-344) Dismisses the victory screen and resumes the same run in place:
## score, favor, hits, hunger and flight state stand untouched, PauseMenu
## unlocks, and `_run_ended` clears so a later starvation still ends the run
## cleanly. `Game.favor_maxed_emitted` remains latched so victory fires once.
func continue_after_victory() -> void:
	if not game_over_screen.is_open or not Game.favor_maxed_emitted:
		return
	game_over_screen.close()
	_set_gameplay_ui_visible(true)
	get_tree().paused = false
	pause_menu.locked = false
	_run_ended = false


## In-place fresh run (T-010): zeroes the autoload state, regenerates the SAME
## world (on Ames the generate call takes the T-033 same-seed fast path — the
## committed bake stands untouched, `regenerated` still re-seeds every spawner,
## so the layout — and the score comparability — is the world it was), clears
## transient effects and drops the pigeon back on the spawn corridor.
## Deliberately not a scene reload: this exact path is what the score screen's
## restart and the autoplay pilot drive, headless-safe.
func restart_run() -> void:
	Game.reset_run()
	get_tree().paused = false
	pause_menu.locked = false
	pause_menu.close()
	game_over_screen.close()
	_set_gameplay_ui_visible(true)
	for popup in get_tree().get_nodes_in_group("score_popups"):
		popup.queue_free()
	for poop in get_tree().get_nodes_in_group("poops"):
		poop.queue_free()
	## (T-105) No marker/group cleanup: the reticle is instanced in main.tscn
	## and persists across restarts by design — the poops loop above frees its
	## locked drop, and the reticle's validity poll flips it back to live on
	## its own; reset_flight below returns the player to AIR with a zeroed
	## cooldown, so the next tick drives the right state.
	combo_strip.text = "" ## (T-040) A fresh run starts with no last hit on the strip.
	_combo_strip_left = 0.0
	_show_strip_tint(_combo_strip_rest_color) ## (T-151) …and no favor tint mid-display.
	_last_hit_kind = "" ## (T-151) The stash joins the HUD reset — it never did before, so a
	_last_hit_class = CitizenClass.Kind.CIVILIAN ## post-restart synthetic hit inherited the old run's
	_last_hit_favor_delta = 0 ## class word; now it claims nothing, like a fresh Main.
	_people_tally.clear() ## (T-151) A fresh run's breakdown claims no stale split.
	_car_tally.clear()
	_return_fade_phase = -1.0 ## (T-087) A fresh run never inherits a mid fade or a stale note.
	return_fade.color.a = 0.0
	home_note.visible = false
	_home_note_phase = 0.0
	combo_note.text = "" ## (T-079) …and no landing note mid-display — Game.reset_run()
	combo_note.visible = false ## zeroes the streak but knows nothing of the HUD.
	_combo_note_left = 0.0
	_favor_note_left = 0.0 ## (T-114) …and no favor note mid-display — Game.reset_run()
	_show_favor(Game.favor, 0) ## zeroed the balance; the row follows it, rest text and tint.
	_run_ended = false ## (T-115) A fresh run can end again — either ending re-arms here.
	_edge_hinting = false ## (T-023) A fresh run drops the pigeon on the corridor, well inside the radius — the next _process frame rewrites the normal hint, so no stale edge text across the reset.
	_last_bread_target = null ## (T-111) A fresh run's first bread acquisition is flash-less: the
	_drew_bread_target = false ## flash memory empties and any running flash dies with the globe below.
	bread_globe.clear()
	pigeon_map.close() ## (T-221) A fresh run starts with the map down — the next Tab re-opens it on the new world.
	city.generate(city.seed_value)
	var ames := city as AmesWorld
	if ames != null:
		ames.calm_swans() ## (T-337)
	player.reset_flight(city.to_local(city.spawn_point))
	_on_hunger_changed(Game.hunger.value, Game.hunger.max_value)


## Back to the title screen — (T-339) in-place reset + title overlay over the
## standing Ames town (zero scene reload, zero second loading screen on Fly).
func _to_menu() -> void:
	Sfx.stop_ambience() ## The title screen isn't the city (T-012).
	restart_run()
	_open_title_overlay()


func _quit() -> void:
	get_tree().quit()


## The player signals every landing/takeoff so the hint always shows the
## controls that currently do something (T-003 grounded readability).
## (T-079) LOAD-BEARING ORDER: _ready connects this handler BEFORE
## Game.on_grounding_changed, and connections fire in connect order — so the
## combo_multiplier() read below still sees the PRE-reset streak; Game's
## _end_combo only runs once this returns. Reordering the two connects in
## _ready silently kills the note (the read would always be ×0) — the sim
## scenario drives the real signal precisely to keep this covered.
func _on_grounding_changed(grounded: bool) -> void:
	## (T-023) The edge hint owns the line while `_edge_hinting` is up — every
	## past-edge frame is airborne, so grounding always makes the condition
	## false and the next _process frame rewrites the normal hint here anyway.
	## (T-060) This stays the edge write it always was: it makes a
	## landing/takeoff hint swap immediate, and `_update_hint` re-decides the
	## steady state (coach vs plain grounding hint) the very next _process
	## frame — one reconciliation, no fight.
	## Only the hint write yields; the combo-note read below stays live in both
	## writers (the load-bearing order note above still holds).
	if not _edge_hinting:
		hint_label.text = _hint_ground if grounded else _hint_air
	if not grounded:
		return
	## Read while the streak is still live — see the order note above.
	var multiplier := Game.combo_multiplier()
	if multiplier < 2: ## ×0/×1 landings lose nothing worth naming.
		return
	var note := "landing ended the ×%d combo" % multiplier
	if combo_note.text != note: ## (T-035/T-055) Guarded writes: repeat landings and
		combo_note.text = note ## same-text re-shots touch nothing but the countdown.
	if not combo_note.visible:
		combo_note.visible = true
	_combo_note_left = COMBO_NOTE_SECONDS ## A fresh loss restarts the window.
