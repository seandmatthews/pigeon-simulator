extends Control
## Title screen (T-010): placeholder logo text, the persisted high score and
## "press Space to fly". Space (the `flap` action) starts a run in
## main.tscn — the same key that flaps, so the hand never moves. Q quits.
## Esc does nothing here (T-097) — it is the in-run pause only.
## Scene flow: menu.tscn ↔ main.tscn.
## (T-129) The Fly press answers INSTANTLY: on desktop the "warming up the
## city" note shows in the title's own navy, paints one frame, and only then
## does the scene hand off — main.tscn's stepped boot builds the world in
## slices behind the swap instead of stalling. (T-131) On the web the export
## shell's own loader is that feedback — the note stands down there, so the
## press never paints the same words on the same navy twice.

## (T-339) Emitted in overlay mode when Fly / Space / pad Start is pressed so
## Main dismisses the title overlay straight into flight without reloading.
signal play_requested

## The "How to play" button. Main owns that screen and shows it.
signal how_to_play_requested

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
## (T-339) Translucent navy scrim when mounted over the live 3D Ames town.
const OVERLAY_BG_COLOR := Color(0.16, 0.22, 0.33, 0.62)

## (T-339) True when mounted inside Main's TitleLayer over the live 3D town.
## False keeps standalone scenes/menu.tscn behavior for unit tests and legacy paths.
@export var overlay_mode: bool = false

## (T-197) The survey's photograph credits, summarized for the credits screen —
## every one of the 81 CC-licensed survey photographs across the ten cluster
## folders, its photographer named (the CC-BY-family obligation), with the
## per-photo record living in the repository at
## docs/references/ames-survey/images/<cluster>/CREDITS.md.
const SURVEY_PHOTOGRAPHERS := "Adam Guenther; Alex Hanson; Carl Wycoff; " \
		+ "Cburnett; Chelmonkey; Crcjfly; Dagwin57; David Wilson; Dirk DBQ; " \
		+ "Dirk Hansen; Don Graham; Etoribio5474; GardenLover2008; " \
		+ "Hadley Wickham; HMHC; IAHilltopper; Jamo2008; Jerold Crawford; " \
		+ "Jim Roberts; Josejuan05; kirkmwilkins; lindyi; Magicpiano; makzu; " \
		+ "Manop; Mark Hesseltine; Mhermsenwhite; Pud00; Ron Reiring; " \
		+ "Ryan Moomey; Scott McLeod; Shubert Ciencia; Tallness456; Ted Taber; " \
		+ "Tim Kiser; Tony Webster; Tyler Silvest; User:Divyamistry; " \
		+ "User:Manop; vharjadi"

## What a phone reads instead of the scene's key names.
const TOUCH_SUBTITLE := "a pigeon over Ames, Iowa — tap Fly to start"
const TOUCH_CONTROLS := "left stick steers · FLAP to fly · POOP to splat · Map and Pause at the top"

@onready var high_score_label: Label = %HighScoreLabel
## The T-129 handoff beat — hidden at rest, shown for one painted frame between
## the Fly press and the scene swap.
@onready var warmup_note: Label = %WarmupNote

## (T-230) The title's own layer — everything a panel would otherwise draw
## over or let focus walk onto. Hidden while Settings or Credits is open.
@onready var _title_layer: Array = [%Title, %Subtitle, %HighScoreLabel,
		%FlyButton, %HowToPlayButton, %SettingsButton, %CreditsButton]

var _handing_off: bool = false ## One run handoff per press — guards the await frame against re-entry.


func _ready() -> void:
	## The record was loaded by the Game autoload at boot; a beaten-and-quit
	## session shows it here (T-009 persistence made visible).
	refresh_high_score()
	%SettingsPanel.closed.connect(_close_settings) ## (T-122)
	## (T-197) The credits screen: the ODbL attribution obligation lands here
	## (ODBL-NOTE.md — from this ticket on the screen is the surfacing point).
	%CreditsButton.pressed.connect(_open_credits)
	%BackButton.pressed.connect(_close_credits)
	%HowToPlayButton.pressed.connect(func() -> void: how_to_play_requested.emit())
	%CreditsText.text = _credits_text()
	## (T-126) The Q hint is a desktop affordance — strip it on the web.
	if Game.is_web():
		$Footer.text = $Footer.text.replace(" · Q quit", "")
	if Game.speaks_touch():
		%Subtitle.text = TOUCH_SUBTITLE
		%ControlsLabel.text = TOUCH_CONTROLS
	if overlay_mode:
		$Background.color = OVERLAY_BG_COLOR
		return
	%FlyButton.grab_focus()
	_fade_web_loader() ## (T-129) The title's own half of the two-sided web contract.


## Refreshes the persisted high-score line (initial boot and every return to menu).
func refresh_high_score() -> void:
	high_score_label.text = "High score: %d" % Game.high_score \
			if Game.high_score > 0 else "No high score yet — go be a menace"


## (T-339) Opens the title overlay over the live town: refreshes the high score,
## clears any sub-panel, re-arms the Fly press, and focuses FlyButton.
func open() -> void:
	_handing_off = false
	%SettingsPanel.visible = false
	%CreditsPanel.visible = false
	warmup_note.visible = false
	_show_title_layer(true)
	refresh_high_score()
	visible = true
	%FlyButton.grab_focus()


## Back on the title from the How to play screen, on the button that opened it.
func return_from_how_to_play() -> void:
	open()
	%HowToPlayButton.grab_focus()


## (T-339) Closes the title overlay without touching the underlying scene.
func close() -> void:
	%SettingsPanel.visible = false
	%CreditsPanel.visible = false
	_show_title_layer(true)
	visible = false


## (T-129, leg 2) The web export shell's loader covered the whole engine boot;
## once THIS scene has painted its first warm frames the title is live, so the
## loader may fade out over it. The run-side half rides main.gd's
## `boot_finished` (and `_start_run` brings the loader back for the city
## warm-up). Desktop builds never reach the bridge.
func _fade_web_loader() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.pigeonReady && window.pigeonReady();", true)


func _unhandled_input(event: InputEvent) -> void:
	if overlay_mode and not is_visible_in_tree():
		return
	if _overlay_open():
		return ## (T-230) A panel is modal: no Space / pad Start / Q behind it (Esc stays inert — T-097).
	if event.is_action_pressed("flap"):
		if overlay_mode:
			get_viewport().set_input_as_handled()
		_start_run()
	elif event is InputEventJoypadButton and event.is_action_pressed("pause"):
		## (T-127) Pad Start is the Fly button. The joypad gate keeps the
		## keyboard's Esc (the same `pause` action) inert here — T-097.
		if overlay_mode:
			get_viewport().set_input_as_handled()
		_start_run()
	elif event.is_action_pressed("quit") and not Game.is_web(): ## (T-126) Gated on web.
		get_tree().quit()


## (T-230) True while Settings or Credits is up — the modal guard both input
## paths and the sim harness read.
func _overlay_open() -> bool:
	return %SettingsPanel.visible or %CreditsPanel.visible


## (T-230) Hide or show the title's own layer while a panel is open: nothing
## bleeds through the panel, and keyboard focus cannot walk onto a hidden
## button (the viewport skips invisible controls when it resolves arrows).
func _show_title_layer(shown: bool) -> void:
	for c: CanvasItem in _title_layer:
		c.visible = shown


## (T-122) The title screen hosts the same settings panel as the pause menu.
## (T-230) The layer beneath hides; the panel takes focus.
func _on_settings_pressed() -> void:
	_show_title_layer(false)
	%SettingsPanel.open()


## (T-197) The credits screen — the three attribution classes: OSM map data,
## the survey's CC photographs, the bundled OFL font. The ODbL obligation is
## quoted through AmesDataPack.ATTRIBUTION (the one source of the wording —
## ODBL-NOTE.md's law that nothing retypes it).
func _open_credits() -> void:
	%SettingsPanel.visible = false ## One overlay at a time.
	_show_title_layer(false)
	%CreditsPanel.visible = true
	%BackButton.grab_focus()


func _close_credits() -> void:
	%CreditsPanel.visible = false
	_show_title_layer(true)
	%CreditsButton.grab_focus() ## (T-230) the closed panel hands focus back


## The credits text, assembled from the three attribution classes (plain
## concatenation — a `%`-format at the tail of a `+` chain binds to the last
## segment only, which left raw placeholders in the text once).
func _credits_text() -> String:
	## (T-247) The town opens its own credits; the derive-from sentence moved
	## up here unchanged, so nothing is said twice.
	return "THE TOWN\nAmes, Iowa. The street grid, building footprints, places and " \
			+ "landmarks derive from OpenStreetMap.\n\n" \
			+ "MAP DATA\n" \
			+ AmesDataPack.ATTRIBUTION \
			+ " (ODbL)\n\n" \
			+ "PHOTOGRAPHS\n81 survey photographs by 40 Wikimedia Commons and " \
			+ "Flickr photographers — CC BY / CC BY-SA / CC BY-ND:\n" \
			+ SURVEY_PHOTOGRAPHERS + "\n" \
			+ "Per-photo credits: docs/references/ames-survey/images/<cluster>/CREDITS.md\n\n" \
			+ "FONT\nOswald — © The Oswald Project Authors, " \
			+ "SIL Open Font License 1.1 (assets/fonts/OFL.txt).\n\n" \
			+ "Full asset credits: assets/CREDITS.md"


func _close_settings() -> void:
	%SettingsPanel.visible = false
	_show_title_layer(true)
	%SettingsButton.grab_focus() ## (T-230) the closed panel hands focus back


## (T-131) The web handoff's feedback is the export shell's loader — showing
## the title's WarmupNote too painted the same words on the same navy a frame
## ahead of it (the "two identical loading screens" report). Desktop has no
## shell, so the note IS the feedback there. Lives behind a method so
## `web_handoff_single_screen` can pin both branches through the T-126
## `Game.web_override` seam without driving `_start_run` — that ends in
## `change_scene_to_file` and would swap the harness's own scene (the T-097
## never-feed-flap rule).
func _web_loader_covers_handoff() -> bool:
	return Game.is_web()


## The one way into the game — shared by the Space shortcut and the button.
## (T-129) The desktop handoff paints its beat first: show "warming up the
## city", yield one frame so it reaches the screen, then change scene — the
## press answered with visible feedback, not a frozen last frame. The
## two-sided T-129 web contract stands (the shell's loader covered the boot
## to this title and returns to cover the city warm-up until Main's
## `boot_finished` fades it over the world) — but (T-131) the shell's loader
## IS the web handoff's visible answer, so the web branch skips the note and
## the paint frame: `pigeonLoading()` is a synchronous JS call and the
## deferred scene change needs no frame of its own.
func _start_run() -> void:
	if _handing_off:
		return
	_handing_off = true
	if overlay_mode:
		play_requested.emit()
		return
	if _web_loader_covers_handoff():
		JavaScriptBridge.eval("window.pigeonLoading && window.pigeonLoading();", true)
	else:
		warmup_note.visible = true
		await get_tree().process_frame
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)
