class_name UpdraftRider
extends RefCounted
## The updraft autopilot (T-318). Fly into the core of a rising column and this
## takes the turn and the nose, and carries the pigeon up in a gentle spiral
## about the axis. It lets go near the top on the heading the bird came in on.
##
## It only decides *where to point*: `Player._steer` feeds the bank and pitch
## commands through the same controls a player's keys use, so a ride obeys the
## normal flight model. Flapping and pooping stay with the player.
##
## Steering hands control straight back. A press that began before the ride, or
## in its first moments, is the player still flying INTO the column, so it only
## counts once it has been held past `HELD_LIMIT`.

## Spiral radius (m): inside the full-strength core, wide enough to feel slow.
const ORBIT_RADIUS := 16.0
## The steepest bank the ride asks for (degrees); the player's own limit is 40.
const MAX_BANK_DEG := 28.0
## Airspeed (m/s) the nose holds; a hands-off bird would trim into a dive.
const RIDE_SPEED := 13.0
## A ride starts between these heights (m) over the column's base: low flight
## after bread or a car stays the player's, and the last stretch is not worth it.
const ENGAGE_MIN_HEIGHT := 6.0
const ENGAGE_MAX_HEIGHT := 130.0
## A column fading out below this strength neither starts nor keeps a ride.
const MIN_STRENGTH := 0.5
## Height (m) from which the ride looks for the way out: where the lift starts
## to taper.
const RELEASE_HEIGHT := AmesUpdrafts.TOP_HEIGHT * (1.0 - AmesUpdrafts.TOP_TAPER)
## The way out: velocity within this angle of the entry heading.
const RELEASE_ANGLE := deg_to_rad(15.0)
## Seconds after the start in which a new steering press is still "flying in",
## and the ride time at which one still held takes over.
const PRESS_GRACE := 0.7
const HELD_LIMIT := 1.8
## Stick deflection that counts as steering.
const STEER_THRESHOLD := 0.25
## No ride outlasts this (s), whatever keeps it from the top.
const MAX_SECONDS := 45.0

## True while the autopilot is flying.
var active: bool = false
## The column being ridden; null outside a ride.
var column: AmesUpdrafts.Column = null
## This tick's commands, in the units `_steer` already uses: the target bank
## (radians, left positive) and the pitch axis (-1..1, up positive).
var bank: float = 0.0
var pitch_command: float = 0.0
## Why the last ride ended: "steer", "top", "contact", "faded" or "timeout".
var last_release: String = ""

var _side: float = 1.0 ## +1 circles left (axis on the left), -1 right.
var _entry_heading := Vector2.ZERO
var _seconds: float = 0.0
var _press_started: float = -1.0 ## Ride time the current press began; -1 when released.
var _spent: bool = false ## This stay in the lift has had its ride.


## Forget everything: a teleport, a landing or an unwired world.
func reset() -> void:
	active = false
	column = null
	_spent = false


## One airborne tick. `turn` and `pitch` are the player's own axes.
func update(player: Player, updrafts: AmesUpdrafts, turn: float, pitch: float,
		delta: float) -> void:
	if not active and player.updraft_lift <= 0.0:
		_spent = false ## Clear of the lift: the next entry may ride again.
	var steering := maxf(absf(turn), absf(pitch)) > STEER_THRESHOLD
	var local := updrafts.world.to_local(player.global_position)
	var flat_velocity := Vector2(player.velocity.x, player.velocity.z)
	if not active:
		if _spent or flat_velocity.length() < 1.0:
			return
		var found := updrafts.core_at(local)
		if found == null or found.strength < MIN_STRENGTH:
			return
		var height := local.y - found.base_y
		if height < ENGAGE_MIN_HEIGHT or height > ENGAGE_MAX_HEIGHT:
			return
		_begin(found, local, flat_velocity, steering)
	else:
		_seconds += delta
		if not steering:
			_press_started = -1.0
		elif _press_started < 0.0:
			_press_started = _seconds
	var why := _release_reason(player, local, flat_velocity)
	if why != "":
		active = false
		column = null
		last_release = why
		return
	_guide(player, local, flat_velocity)


func _begin(found: AmesUpdrafts.Column, local: Vector3, flat_velocity: Vector2,
		steering: bool) -> void:
	active = true
	_spent = true
	column = found
	_seconds = 0.0
	_press_started = 0.0 if steering else -1.0
	_entry_heading = flat_velocity.normalized()
	## Circle towards whichever side the axis is on, so the entry never reverses.
	var to_axis := found.site - Vector2(local.x, local.z)
	_side = 1.0 if _entry_heading.cross(to_axis) <= 0.0 else -1.0


func _release_reason(player: Player, local: Vector3, flat_velocity: Vector2) -> String:
	if _press_started >= 0.0 \
			and (_press_started > PRESS_GRACE or _seconds > HELD_LIMIT):
		return "steer"
	if player.is_on_wall() or player.is_on_floor() or player.is_on_ceiling():
		return "contact"
	if column.strength < MIN_STRENGTH:
		return "faded"
	if _seconds > MAX_SECONDS:
		return "timeout"
	if local.y - column.base_y >= RELEASE_HEIGHT \
			and absf(flat_velocity.angle_to(_entry_heading)) < RELEASE_ANGLE:
		return "top"
	return ""


## Steer onto the circle: aim along its tangent, leaned in or out by how far
## off the radius the bird is, and carry the bank the circle itself needs.
func _guide(player: Player, local: Vector3, flat_velocity: Vector2) -> void:
	var outward := Vector2(local.x, local.z) - column.site
	var distance := outward.length()
	outward = outward / distance if distance > 0.1 else -_entry_heading
	## Screen-style axes (x east, y south): a left circle runs from east to north.
	var tangent := Vector2(outward.y, -outward.x) * _side
	var lean := atan((distance - ORBIT_RADIUS) / (ORBIT_RADIUS * 0.5))
	var aim := tangent * cos(lean) - outward * sin(lean)
	var error := -flat_velocity.angle_to(aim) ## Left positive, like the bank.
	var authority := clampf(player.forward_speed / player.glide_speed,
			player.min_control_authority, 1.0)
	var yaw_rate := _side * flat_velocity.length() / ORBIT_RADIUS + error * 1.2
	var limit := deg_to_rad(MAX_BANK_DEG)
	bank = clampf(yaw_rate / (player.full_bank_yaw_rate * authority)
			* deg_to_rad(player.max_bank_deg), -limit, limit)
	var nose := asin(clampf((-player.transform.basis.z).y, -1.0, 1.0))
	var want := clampf(deg_to_rad(3.0) * (player.forward_speed - RIDE_SPEED),
			deg_to_rad(-15.0), deg_to_rad(20.0))
	pitch_command = clampf(want - nose, -1.0, 1.0)
