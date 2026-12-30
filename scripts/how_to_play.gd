class_name HowToPlay
extends CanvasLayer
## One screen that says what the run is for and what the controls do. Main shows
## it before a player's first flight, and the title's "How to play" button
## brings it back.
##
## With a keyboard the card lists the keys. On a phone the card holds only the
## goal, and a note points at each control where it really sits: Main leaves the
## touch layer up, drawn over this one, and the notes read their places from it.

## The screen was dismissed. `fly` is true when the run should start.
signal closed(fly: bool)

const INK := Color(1.0, 0.92, 0.6)
const NOTE_FONT := 22
const PHONE_SCALE := 1.25 ## A phone shows the canvas at about half size, so its text grows.
const UPRIGHT_SCALE := 2.0 ## Held upright it shows the canvas at about a third.
const GAP := 26.0 ## From a note to the control it explains.
const RING_GAP := 6.0 ## From a control to the ring drawn round it.

const STICK_NOTE := "STEER\nUp climbs, down dives.\nLeft and right turn."
const STICK_NOTE_INVERTED := "STEER\nUp dives, down climbs.\nLeft and right turn."
const FLAP_NOTE := "FLAP\nTap to gain height\nand to take off."
const POOP_NOTE := "POOP\nAim with the ring\non the ground."
const TOP_NOTE := "MAP the town,\nPAUSE the game"

@onready var _pointers: Control = %Pointers
@onready var _card: PanelContainer = %Card
@onready var _go: Button = %GoButton
@onready var _notes: Dictionary = {"stick": %StickNote, "flap": %FlapNote,
		"poop": %PoopNote, "top": %TopNote}

var _touch: TouchControls = null ## The layer the notes point at; null on a keyboard.
var _fly: bool = false
var _marks: Array[Dictionary] = [] ## {rect, round, from}: the control, its shape, where its line starts.


func _ready() -> void:
	visible = false
	_pointers.draw.connect(_draw_pointers)
	_go.pressed.connect(func() -> void: _close(_fly))
	get_viewport().size_changed.connect(_lay_out)
	_card.minimum_size_changed.connect(_place_card) ## The goal's height is known only once its lines have wrapped.


## Opens over the paused town. `fly` starts the run on the way out; `touch` is
## the live touch layer on a phone, null where the player has keys.
func open(fly: bool, touch: TouchControls) -> void:
	_fly = fly
	_touch = touch
	visible = true
	_go.text = "Fly" if fly else "Back"
	%Keys.visible = touch == null
	%PadLine.visible = touch == null
	%PitchWords.text = "dive / climb" if Game.invert_pitch else "climb / dive"
	(_notes["stick"] as Label).text = STICK_NOTE_INVERTED if Game.invert_pitch else STICK_NOTE
	(_notes["flap"] as Label).text = FLAP_NOTE
	(_notes["poop"] as Label).text = POOP_NOTE
	(_notes["top"] as Label).text = TOP_NOTE
	_lay_out()
	_go.grab_focus()


func _close(fly: bool) -> void:
	if not visible:
		return
	visible = false
	closed.emit(fly)


## Space, pad A and pad Start go on; Esc backs out to the title. Taking the event
## here keeps the pause menu from opening on the press that ends this screen.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var pad_start := event is InputEventJoypadButton and event.is_action_pressed("pause")
	if event.is_action_pressed("flap") or pad_start:
		get_viewport().set_input_as_handled()
		_close(_fly)
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)


## Sizes the text for the screen's shape and, on a phone, seats every note beside
## its control.
func _lay_out() -> void:
	if not visible:
		return
	var safe := TouchControls.canvas_safe_rect(get_viewport())
	var upright := safe.size.y > safe.size.x
	var k := UPRIGHT_SCALE if upright else PHONE_SCALE if _touch != null else 1.0
	_scale_card(k)
	_place_card()
	_marks.clear()
	for note: Label in _notes.values():
		note.visible = _touch != null
		note.add_theme_font_size_override("font_size", roundi(NOTE_FONT * k))
		note.size = Vector2.ZERO ## Shrinks to its text, which carries its own line breaks.
	if _touch != null:
		var spots := _touch.control_rects()
		var stick: Rect2 = spots["stick"]
		var flap: Rect2 = spots["flap"]
		var poop: Rect2 = spots["poop"]
		var top: Rect2 = (spots["map"] as Rect2).merge(spots["pause"])
		var gap := GAP * k
		_seat("stick", Vector2(stick.position.x, stick.position.y - gap), Vector2(0.0, 1.0))
		_seat("flap", Vector2(flap.end.x, minf(flap.position.y, poop.position.y) - gap), Vector2.ONE)
		_seat("poop", Vector2(poop.position.x - gap, poop.get_center().y), Vector2(1.0, 0.5))
		_seat("top", Vector2(top.end.x, top.end.y + gap), Vector2(1.0, 0.0))
		_mark("stick", stick, true, Vector2(stick.get_center().x, stick.position.y - gap))
		_mark("flap", flap, true, Vector2(flap.get_center().x, minf(flap.position.y, poop.position.y) - gap))
		_mark("poop", poop, true, Vector2(poop.position.x - gap, poop.get_center().y))
		_mark("top", top, false, Vector2(top.get_center().x, top.end.y + gap))
	_pointers.queue_redraw()


func _scale_card(k: float) -> void:
	for text: Control in %Card.find_children("*", "Control", true, false):
		if text is Label or text is Button:
			if not text.has_meta("font"):
				text.set_meta("font", text.get_theme_font_size("font_size"))
			text.add_theme_font_size_override("font_size", roundi(int(text.get_meta("font")) * k))
	%Goal.custom_minimum_size.x = 540.0 * k


## Fits the card to its text and centres it; on a sideways phone it goes to the
## top, clear of the notes along the bottom.
func _place_card() -> void:
	var safe := TouchControls.canvas_safe_rect(get_viewport())
	_card.reset_size()
	_card.position = safe.position + (safe.size - _card.size) * 0.5
	if _touch != null and safe.size.x >= safe.size.y:
		_card.position.y = safe.position.y + 20.0


## Puts `anchor` (0..1 across the note) of a note at `at`.
func _seat(id: String, at: Vector2, anchor: Vector2) -> void:
	var note: Label = _notes[id]
	note.size = note.get_minimum_size()
	note.position = at - note.size * anchor


func _mark(id: String, rect: Rect2, is_round: bool, from: Vector2) -> void:
	_marks.append({"id": id, "rect": rect, "round": is_round, "from": from})


func _draw_pointers() -> void:
	for mark in _marks:
		var rect: Rect2 = (mark["rect"] as Rect2).grow(RING_GAP)
		var from: Vector2 = mark["from"]
		var center := rect.get_center()
		var tip: Vector2
		if mark["round"]:
			_pointers.draw_arc(center, rect.size.x * 0.5, 0.0, TAU, 64, INK, 3.0, true)
			tip = center + (from - center).normalized() * rect.size.x * 0.5
		else:
			_pointers.draw_rect(rect, INK, false, 3.0)
			tip = from.clamp(rect.position, rect.end)
		_pointers.draw_line(from, tip, INK, 3.0, true)
