class_name ScorePopup
extends Node3D
## Floating "+100 ×2" score popup (T-009): a billboarded world-space Label3D
## spawned at the splat when the Game autoload fires hit_scored (Main
## instantiates it — the autoload stays presentation-free). It floats up a
## little, fades out and frees itself. setup() must run BEFORE add_child so
## the float tween starts from the hit position, not the origin.
## (T-038) A styled hit — the fast/low dive bonus — appends a " STYLE" tag and
## tints the label the HUD pulse gold, so every popup on screen decomposes into
## base × combo + style.

## The HUD pulse gold (`_pulse_score`'s flash color in main.gd) — a styled
## popup wears the same "special payout" language (T-038).
const STYLE_COLOR := Color(1.0, 0.85, 0.3)

@export var lifetime: float = 1.2 ## Seconds from spawn to gone.
@export var rise_height: float = 1.8 ## How far up it drifts over its lifetime (m).
## (T-059) Extra rise per concurrently-live earlier popup: chained hits inside
## one combo window used to rise in lockstep and merge into one unreadable line
## mid-rise — now each later popup stacks one step higher (capped at 4 steps,
## see _ready).
@export var rise_step: float = 0.9

## The text node — public so the sim harness can assert what it shows.
@onready var label: Label3D = %Text

## (T-059) The total rise this popup's tween targets: rise_height plus one
## rise_step per concurrently-live earlier popup, derived in _ready. Public so
## the sim harness can assert the stagger.
var rise_total: float = 0.0

var _points: int = 0
var _multiplier: int = 1
var _pos: Vector3 = Vector3.ZERO
var _style: bool = false ## (T-038) The fast/low dive bonus applied to this hit.
var _prefix: String = "" ## (T-151) The class word prepended verbatim ("" = bare legacy form).
var _tint: Color = Color(1.0, 1.0, 1.0, 1.0) ## (T-151) The favor tint (white = no claim).


## "+100" or "+100 ×2" — the ticket's popup format; static so tests can
## assert it without instancing the 3D node. (T-038) The style flag appends
## the STYLE tag in both multiplier shapes: "+150 STYLE" / "+150 ×2 STYLE";
## unstyled output stays byte-identical. (T-151) `prefix` is prepended
## VERBATIM — the caller carries any trailing space, so the empty default
## keeps every legacy form byte-identical ("+150", "+150 ×2", "+150 STYLE",
## "+150 ×2 STYLE"); the popup says nothing beyond the word it is handed.
## A hit worth no points is the prefix alone, never "+0".
static func format_text(points: int, multiplier: int, style: bool = false,
		prefix: String = "") -> String:
	if points <= 0:
		return prefix.strip_edges()
	var tag := " STYLE" if style else ""
	if multiplier > 1:
		return "%s+%d ×%d%s" % [prefix, points, multiplier, tag]
	return "%s+%d%s" % [prefix, points, tag]


## Every character a hit popup can show, each once. The boot draws this so the
## first hit does not have to rasterize its glyphs mid-flight.
static func alphabet() -> String:
	var words := "+-0123456789 × STYLE favor · no score car "
	for kind: CitizenClass.Kind in CitizenClass.Kind.values():
		words += CitizenClass.label(kind)
	var out := ""
	for ch in words:
		if not out.contains(ch):
			out += ch
	return out


## Stores the payload; _ready applies it and runs the float+fade tween.
## (T-151) `tint` rides the same hit — the favor gold/red Main composes from
## the stashed delta; the no-op white default keeps every un-claimed popup
## rendering exactly as before, and a styled hit keeps its STYLE gold over
## any favor tint.
func setup(points: int, multiplier: int, pos: Vector3, style: bool = false,
		prefix: String = "", tint: Color = Color(1.0, 1.0, 1.0, 1.0)) -> void:
	_points = points
	_multiplier = multiplier
	_pos = pos
	_style = style
	_prefix = prefix
	_tint = tint


func _ready() -> void:
	add_to_group("score_popups") ## The restart flow (T-010) clears popups mid-float.
	global_position = _pos
	label.text = format_text(_points, _multiplier, _style, _prefix)
	if _style:
		## (T-038) Tint the RGB only — the fade below owns the alpha channel.
		label.modulate = STYLE_COLOR
	else:
		## (T-151) The favor tint; the default is the label's own white, so
		## the no-op case renders byte-as-before and the fade below still owns
		## the alpha channel.
		label.modulate = _tint
	## (T-059) Stagger chained popups: every valid earlier popup still alive in
	## the group (never this one) adds one rise_step to the rise target, capped
	## at 4. Deterministic — plain group counting, no RNG. Self-cleaning: freed
	## popups stop counting, and restart_run()'s group sweep drains the group
	## between runs, so a fresh chain starts back at rise_height.
	var index := 0
	for node in get_tree().get_nodes_in_group("score_popups"):
		if node != self and is_instance_valid(node):
			index += 1
	rise_total = rise_height + mini(index, 4) * rise_step
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position", _pos + Vector3.UP * rise_total, lifetime)
	# The fade owns the back stretch — the number stays solid while it reads.
	tween.tween_property(label, "modulate:a", 0.0, lifetime * 0.6).set_delay(lifetime * 0.4)
	tween.chain().tween_callback(queue_free)
