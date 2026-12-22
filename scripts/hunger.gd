class_name Hunger
extends Node
## The survival clock (T-005). Hunger drains every physics tick — faster for a
## flap-paced climb, slowest while resting on the ground — and hits game over
## exactly once at zero (T-010 turns the signal into a screen). Eating bread
## (T-005 crumbs) restores a chunk. Owned by the Game autoload since T-009
## (score, combo and high score live there too); Main and the sim harness
## attach a player to it — attach_player() for late wiring, or plain
## assignment before add_child.

## Emitted only when the clamped value actually changes (T-075) — a write that
## lands on the value already stored stays silent. The HUD bar (and later the
## game-over flow) listens to this.
signal changed(value: float, max_value: float)

## Emitted exactly once, the tick hunger reaches zero. Never again until
## reset() — starvation is a one-way door within a run.
signal game_over

@export_group("Bar")
@export var max_value: float = 100.0 ## Full-bar size; all drains and restores are in these units.
@export var start_value: float = 100.0 ## Value after spawn or reset().

@export_group("Drain")
## Gliding/idle drain per second. A pure glide from full lasts
## max_value / drain_per_second ≈ 3.7 min; the design's "~3 min of lazy
## flying" is a flap-glide mix (see the ticket for the tuned mix).
@export var drain_per_second: float = 0.45
@export var flap_drain_multiplier: float = 2.0 ## Drain scale while flap heat is up — climbing costs.
@export var flap_heat_seconds: float = 0.7 ## Window after a flap impulse that still counts as "flapping".
@export var grounded_drain_multiplier: float = 0.6 ## Drain scale while resting on the ground.
@export var updraft_rest_fraction: float = 0.5 ## (T-262, restful soaring — the owner's 2026-12-21 pick) The share of the AIRBORNE drain a full-strength column rests away: the airborne rate is multiplied by (1 - this x the bird's `updraft_lift`), so a full column halves the drain (0.225/s circling) and it eases back to today's 0.45/s at the column's edge. Grounded keeps today's x0.6 with no rest — a roof inside a column is no cheaper than any other. At strength 0 the product is 1 and the node is byte-today (ames_hunger_pins gains this export's pin).

## The pigeon whose effort drives the drain — Main wires this via
## `player_path`; the sim harness assigns it directly.
var player: Player
@export var player_path: NodePath

## Current hunger, always clamped to [0, max_value]; a write that lands on the
## value already stored stays silent — changed fires only on a real change
## (T-075), so the drain parked at zero and eating at a full bar stop
## re-broadcasting every tick. While draining, consecutive ticks always differ,
## so live-drain emissions are unchanged.
var value: float:
	get: return _value
	set(new_value):
		var clamped := clampf(new_value, 0.0, max_value)
		if clamped == _value:
			return
		_value = clamped
		changed.emit(_value, max_value)

## True once game_over has fired; stays true until reset().
var game_over_emitted: bool = false

## (T-167) Dev-only freeze on the whole survival clock: when true,
## `_physics_process` returns before its first state write — no drain, no flap
## heat decay, nothing — so a pilot investigation session stops dying at the
## starvation ceiling. Default off; NEVER written by gameplay code (the only
## writers are the pilot channel's dev verbs `hunger_lock`/`hunger_unlock`
## through CaptureRecorder._execute_dev, refused outside debug builds), and
## deliberately not reset() material — the lock is a session-level dev toggle,
## not run state, so a restart inside a locked session stays locked. A locked
## bar emits no spurious `changed` signals (nothing writes `value`), so the
## HUD just sits (the T-075 silence guarantee).
var locked: bool = false

var _value: float
var _flap_heat: float = 0.0


func _ready() -> void:
	if player == null and not player_path.is_empty():
		player = get_node(player_path) as Player
	if player != null:
		attach_player(player)
	value = start_value


## Hooks the drain clock up to a player — safe to call again (idempotent) and
## safe to call after _ready, which is how Main attaches the player to the
## autoload-owned clock.
func attach_player(new_player: Player) -> void:
	player = new_player
	if new_player != null and not new_player.flapped.is_connected(_on_player_flapped):
		new_player.flapped.connect(_on_player_flapped)


func _physics_process(delta: float) -> void:
	if locked: ## (T-167) Dev lock — a full freeze, flap heat included: no drain, no state write.
		return
	if player == null or not is_instance_valid(player):
		return
	_flap_heat = maxf(_flap_heat - delta, 0.0)
	var rate := drain_per_second
	if player.is_grounded:
		rate *= grounded_drain_multiplier
	else:
		if _flap_heat > 0.0:
			rate *= flap_drain_multiplier
		## (T-262, restful soaring) Inside a live column the airborne drain
		## eases down in proportion to the lift the bird feels — the climb is
		## the cheap part of the flight and the thermals carry it. Nothing
		## restores: circling forever still starves (100 / 0.225 ≈ 444 s
		## against 222 s of straight glide), so the lose condition stands. At
		## strength 0 the product is 1 and the rate is today's, byte for byte.
		rate *= 1.0 - updraft_rest_fraction * clampf(player.updraft_lift, 0.0, 1.0)
	value = value - rate * delta
	if value <= 0.0 and not game_over_emitted:
		game_over_emitted = true
		game_over.emit()


## Restores a chunk of hunger — wired to the bread service's crumb_eaten.
func eat(amount: float) -> void:
	value = value + amount


## Fresh run state for restarts and the sim harness: refills the bar, clears
## the one-shot game-over latch and any flap heat.
func reset() -> void:
	_flap_heat = 0.0
	game_over_emitted = false
	value = start_value


func _on_player_flapped() -> void:
	_flap_heat = flap_heat_seconds
