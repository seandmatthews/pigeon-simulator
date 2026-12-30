class_name GameOverScreen
extends CanvasLayer
## The run-ending score screen. Opened by Main in one of two registers (T-115):
## starvation (T-010 — the hunger clock fired game_over) shows "STARVED!" over
## the scene's dark red wash, and victory shows "THE TOWN IS YOURS!" over a
## warm gold wash with a comedy line and the favor balance in the breakdown.
## Both registers carry the same contract: the final score, the persisted high
## score, the people and car splat breakdown and the favor, then a frozen run (the same
## `get_tree().paused` contract as the pause menu). Space or R restarts
## through Main.restart_run(); M returns to the title screen. Runs in
## PROCESS_MODE_ALWAYS so it listens while the world is frozen. Each open
## writes EVERY mode-dependent property (title, dim, note, breakdown suffix),
## so the two registers can never leak into each other across restarts.
##
## Space is also "flap", so a player is usually mashing or holding it as the run
## ends. The screen therefore opens deaf: nothing answers for `input_lockout`
## seconds, and flap only counts as "fly again" once the player has let it rest
## for `flap_rest` seconds, however long they mash.

signal continue_requested
signal restart_requested
signal menu_requested

const STARVED_TITLE := "STARVED!"
const VICTORY_TITLE := "THE TOWN IS YOURS!"
## The starvation register's dark red wash — the scene's own Dim color
## (scenes/main.tscn), rewritten by open() so a victory screen can never
## leak into a later starvation screen across restarts in one session.
const STARVED_DIM := Color(0.12, 0.02, 0.02, 0.7)

## (T-115) The victory register's warm gold wash — tunable; Gate 3 judges.
@export var victory_dim: Color = Color(0.44, 0.32, 0.06, 0.65)

## Seconds after opening during which no key, pad button or tap is answered.
@export var input_lockout: float = 0.8

## Seconds flap must go untouched before it can mean "fly again". Longer than
## the gap between two flaps, so only a player who has stopped can restart.
@export var flap_rest: float = 0.6

@onready var score_label: Label = %ScoreLabel
@onready var high_label: Label = %HighLabel
@onready var breakdown_label: Label = %BreakdownLabel
@onready var new_record_label: Label = %NewRecordLabel
@onready var title_label: Label = %Title
## (T-115) The victory note under the breakdown — shown only by open_victory.
@onready var victory_note: Label = %VictoryNote
## Direct child (no unique name — PauseMenu's sibling `Dim` would collide on
## the shared one).
@onready var dim_rect: ColorRect = $Dim
@onready var continue_button: Button = %ContinueButton
@onready var again_button: Button = %AgainButton
@onready var menu_button: Button = %MenuButton

var is_open: bool = false

var _is_victory: bool = false
var _lockout_left: float = 0.0 ## Seconds until the screen answers at all.
var _flap_rested: float = 0.0 ## Seconds since flap was last down.
var _flap_armed: bool = false ## True once flap has rested and the lockout is over.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_process(false)


## Runs only while the screen is open and still partly deaf. The buttons come
## back with the lockout, so a click or tap always works from then on; the
## focus waits for flap to rest, because a focused button answers Space too.
func _process(delta: float) -> void:
	_flap_rested = 0.0 if Input.is_action_pressed("flap") else _flap_rested + delta
	if _lockout_left > 0.0:
		_lockout_left -= delta
		if _lockout_left > 0.0:
			return
		_set_buttons_enabled(true)
	if _flap_rested < flap_rest:
		return
	_flap_armed = true
	again_button.grab_focus()
	set_process(false)


func _set_buttons_enabled(enabled: bool) -> void:
	continue_button.disabled = not enabled
	again_button.disabled = not enabled
	menu_button.disabled = not enabled


## Opens the screen over a frozen run. `beaten` highlights a freshly raised
## record; `people` and `cars` split the two hit counts by `CitizenClass.Kind`.
## The labels carry the numbers the sim harness asserts.
func open(score: int, high_score: int, people_hits: int, car_hits: int,
		people: Dictionary, cars: Dictionary, favor: int, beaten: bool) -> void:
	_open(score, high_score, people_hits, car_hits, people, cars, favor, beaten, false)


## (T-115) Opens the screen in the victory register — the ceiling moment. The
## title, dim and note switch to the victory dressing. Same freeze contract as
## open().
func open_victory(score: int, high_score: int, people_hits: int, car_hits: int,
		people: Dictionary, cars: Dictionary, favor: int, beaten: bool) -> void:
	_open(score, high_score, people_hits, car_hits, people, cars, favor, beaten, true)


## The shared open core: both registers write EVERY mode-dependent property —
## neither relies on scene defaults — so no register leaks across restarts.
func _open(score: int, high_score: int, people_hits: int, car_hits: int,
		people: Dictionary, cars: Dictionary, favor: int, beaten: bool, victory: bool) -> void:
	is_open = true
	_is_victory = victory
	visible = true
	get_tree().paused = true
	Sfx.play_ending("stinger_win" if victory else "stinger_lose") ## (T-123) The ending finally sounds.
	score_label.text = "Score: %d" % score
	high_label.text = "High score: %d" % high_score
	title_label.text = VICTORY_TITLE if victory else STARVED_TITLE
	dim_rect.color = victory_dim if victory else STARVED_DIM
	victory_note.visible = victory
	victory_note.text = victory_line(int(people.get(CitizenClass.Kind.VISITOR, 0)) \
			+ int(cars.get(CitizenClass.Kind.VISITOR, 0)))
	continue_button.visible = victory
	breakdown_label.text = "%s\n%s\nFavor: %d / %d" % [
			tally_line("People splatted", people_hits, people),
			tally_line("Cars splatted", car_hits, cars),
			favor, Game.favor_max]
	new_record_label.visible = beaten
	_lockout_left = input_lockout
	_flap_rested = 0.0
	_flap_armed = false
	_set_buttons_enabled(false)
	set_process(true)


## One breakdown line (T-346): the total, then who they were, so people are
## never listed under cars — "People splatted: 3 (visitor 1 · civilian 2)".
static func tally_line(what: String, total: int, tally: Dictionary) -> String:
	var parts := PackedStringArray()
	for kind: CitizenClass.Kind in [CitizenClass.Kind.VISITOR,
			CitizenClass.Kind.CIVILIAN, CitizenClass.Kind.SUPERFAN]:
		var n := int(tally.get(kind, 0))
		if n > 0:
			parts.append("%s %d" % [CitizenClass.label(kind).to_lower(), n])
	if parts.is_empty():
		return "%s: %d" % [what, total]
	return "%s: %d (%s)" % [what, total, " · ".join(parts)]


## The victory note (T-346): says only what the run really did.
static func victory_line(visitors: int) -> String:
	if visitors <= 0:
		return "Not one visitor splatted, and the park elders love their pigeon anyway."
	if visitors == 1:
		return "One visitor went home splatted. The park elders are delighted with their pigeon."
	return "%d visitors went home splatted. The park elders are delighted with their pigeon." % visitors


## Closes the screen; the caller owns the pause state (restart_run unpauses).
func close() -> void:
	is_open = false
	_is_victory = false
	visible = false
	set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("flap"):
		_flap_rested = 0.0 ## Also catches a tap too short for _process to see.
	if not is_open or _lockout_left > 0.0:
		return
	if _is_victory and (event.is_action_pressed("pause") \
			or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		continue_requested.emit()
	elif (_flap_armed and event.is_action_pressed("flap")) \
			or event.is_action_pressed("restart"):
		restart_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("to_menu"):
		menu_requested.emit()
		get_viewport().set_input_as_handled()


## Button plumbing — the .tscn connections land here.
func _on_continue_pressed() -> void:
	if _is_victory:
		continue_requested.emit()


func _on_again_pressed() -> void:
	restart_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()
