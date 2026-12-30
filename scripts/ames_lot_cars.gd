class_name AmesLotCars
extends Node3D
## The cars standing in the dressed lots (T-282): thousands of them, drawn as
## one car-shaped MultiMesh per map cell, each one a target. A drop that meets
## one (`hit_between`, asked by the drop itself, as it asks for swans) wakes
## it: the instance is hidden and a real parked `Car` of the same colour and
## class stands in its place, so the splat, the honk, the score and the favor
## are the ordinary car's. Only cars that were actually hit cost a node; they
## go back to being scenery once the pigeon has left, or when more than
## `AWAKE_MAX` stand at once.
##
## A lot can not be farmed: its visitor cars pay favor `Game.lot_visitor_payouts`
## times a run and then only score, and a car already hit stays spent.

## Relayed from the woken car — the CarSpawner passes it on like its own.
signal car_splatted(car: Car)

## Class shares, the traffic fleet's own (`CarSpawner.visitor_share`).
const VISITOR_SHARE := 0.40
const SUPERFAN_SHARE := 0.05
## The box a drop has to meet: the real car's collider, standing on the ground.
const HIT_BOX := AABB(Vector3(-0.95, 0.0, -2.2), Vector3(1.9, 1.45, 4.4))
const CELL := 6.0 ## Lookup cell (m); a stall is filed under its centre.
const REACH := 2.5 ## The hit box's farthest corner from its centre, flat (m).
const AWAKE_MAX := 24 ## Real cars standing at once.
const SLEEP_DIST := 90.0 ## A woken car this far from the pigeon is scenery again (m).
const SLEEP_SCAN := 0.5
const WARM_POOL := 3 ## Real cars built ahead, so the first hits build none.

const GLASS := Color(0.17, 0.20, 0.25)
const TIRE := Color(0.10, 0.10, 0.11)
const SILL := Color(0.45, 0.45, 0.46)

const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")

var player: Node3D = null ## Whose distance puts a woken car back to sleep.

var _stalls: Array[Transform3D] = [] ## World-local.
var _colors := PackedColorArray()
var _kinds := PackedByteArray() ## CitizenClass.Kind per car.
var _lot_of := PackedInt32Array()
var _mms: Array[MultiMesh] = []
var _mm_of := PackedInt32Array() ## Index into `_mms` per car...
var _slot_of := PackedInt32Array() ## ...and its instance there.
var _cells: Dictionary = {} ## Vector2i -> PackedInt32Array of car ids.
var _spent: Dictionary = {} ## Car id -> true once hit this run.
var _paid: Dictionary = {} ## Lot index -> visitor cars that paid favor this run.
var _awake: Dictionary = {} ## Car id -> Car, oldest first.
var _pool: Array[Car] = []
var _scan := 0.0


func _init() -> void:
	name = "LotCarStock"


func _ready() -> void:
	set_physics_process(false) ## Only a woken car needs watching.


## Takes every kept stall of the dressed lots and draws them under `root`.
func build(lots: Array[AmesParking.Lot], root: Node3D, cell_size: float, range_end: float) -> void:
	for l: int in lots.size():
		for xf: Transform3D in lots[l].stalls:
			_add(xf, l)
	var by_cell: Dictionary = {}
	for id: int in _stalls.size():
		var at := _stalls[id].origin
		var key := Vector2i(floori(at.x / cell_size), floori(at.z / cell_size))
		var filed: PackedInt32Array = by_cell.get(key, PackedInt32Array())
		filed.append(id)
		by_cell[key] = filed
	_mm_of.resize(_stalls.size())
	_slot_of.resize(_stalls.size())
	var mesh := make_mesh()
	for key: Vector2i in by_cell:
		var ids: PackedInt32Array = by_cell[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = ids.size()
		var box := AABB(_stalls[ids[0]].origin, Vector3.ZERO)
		for k: int in ids.size():
			var id := ids[k]
			mm.set_instance_transform(k, _stalls[id])
			mm.set_instance_color(k, _colors[id])
			_mm_of[id] = _mms.size()
			_slot_of[id] = k
			box = box.expand(_stalls[id].origin)
		mm.custom_aabb = box.grow(4.0)
		_mms.append(mm)
		var node := MultiMeshInstance3D.new()
		node.name = "LotBodies_%d_%d" % [key.x, key.y]
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = range_end
		root.add_child(node)


## One car: its class and paint come from its place in the list alone, so a
## rebuild paints the same town.
func _add(xf: Transform3D, lot: int) -> void:
	var id := _stalls.size()
	var roll := float(hash(id) % 1000) / 1000.0
	var kind := CitizenClass.Kind.CIVILIAN
	var color: Color = Car.BODY_PALETTE[hash(id * 7 + 1) % Car.BODY_PALETTE.size()]
	if roll < SUPERFAN_SHARE:
		kind = CitizenClass.Kind.SUPERFAN
		color = CitizenClass.SUPERFAN_CARDINAL
	elif roll < SUPERFAN_SHARE + VISITOR_SHARE:
		kind = CitizenClass.Kind.VISITOR
		color = CitizenClass.VISITOR_BLACK if hash(id * 7 + 2) % 2 == 0 else CitizenClass.TEAM_GOLD
	_stalls.append(xf)
	_colors.append(color)
	_kinds.append(kind)
	_lot_of.append(lot)
	var key := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
	var filed: PackedInt32Array = _cells.get(key, PackedInt32Array())
	filed.append(id)
	_cells[key] = filed


func count() -> int:
	return _stalls.size()


## A car's class, and where it stands (global).
func kind_of(id: int) -> CitizenClass.Kind:
	return _kinds[id] as CitizenClass.Kind


func place_of(id: int) -> Transform3D:
	return global_transform * _stalls[id]


func color_of(id: int) -> Color:
	return _colors[id]


func lot_of(id: int) -> int:
	return _lot_of[id]


func awake_count() -> int:
	return _awake.size()


## Whether hitting this car now would move favor: not twice, and a visitor's
## only while its lot still pays.
func pays_favor(id: int) -> bool:
	if _spent.has(id):
		return false
	return _kinds[id] != CitizenClass.Kind.VISITOR \
			or int(_paid.get(_lot_of[id], 0)) < Game.lot_visitor_payouts


## Every sleeping car whose centre is within reach of the flat box
## (world-local) — what the two queries below test exactly.
func _near(lo: Vector2, hi: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for cx: int in range(floori((lo.x - REACH) / CELL), floori((hi.x + REACH) / CELL) + 1):
		for cz: int in range(floori((lo.y - REACH) / CELL), floori((hi.y + REACH) / CELL) + 1):
			var filed: Variant = _cells.get(Vector2i(cx, cz))
			if filed != null:
				out.append_array(filed as PackedInt32Array)
	return out


## The first sleeping car a fall from `from` to `to` (global) meets:
## `{id, point, normal}`, or empty.
func hit_between(from: Vector3, to: Vector3) -> Dictionary:
	var a := to_local(from)
	var b := to_local(to)
	if minf(a.y, b.y) > HIT_BOX.end.y + 0.5:
		return {} ## Still above every car.
	var best := {}
	var best_d := INF
	for id: int in _near(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(maxf(a.x, b.x), maxf(a.z, b.z))):
		if _awake.has(id):
			continue ## A real car stands there; physics answers for it.
		var inv := _stalls[id].affine_inverse()
		var la := inv * a
		var lb := inv * b
		var at: Variant = la if HIT_BOX.has_point(la) else HIT_BOX.intersects_segment(la, lb)
		if at == null:
			continue
		var p: Vector3 = at
		var d := p.distance_squared_to(la)
		if d < best_d:
			best_d = d
			best = {"id": id, "point": global_transform * (_stalls[id] * p),
					"normal": (global_transform.basis * (_stalls[id].basis * _face_normal(p))).normalized()}
	return best


## The box face `p` lies on, as an outward normal: the roof unless a side is
## clearly nearer.
static func _face_normal(p: Vector3) -> Vector3:
	var top := HIT_BOX.end.y - p.y
	var side := HIT_BOX.end.x - absf(p.x)
	var end := HIT_BOX.end.z - absf(p.z)
	if top <= side and top <= end:
		return Vector3.UP
	if side <= end:
		return Vector3(signf(p.x), 0.0, 0.0)
	return Vector3(0.0, 0.0, signf(p.z))


## The sleeping car nearest `point` (global) whose box, grown by `slack`,
## holds it, or -1 — the reticle's question.
func car_at(point: Vector3, slack: float) -> int:
	var p := to_local(point)
	if p.y > HIT_BOX.end.y + slack:
		return -1
	var box := HIT_BOX.grow(slack)
	var best := -1
	var best_d := INF
	for id: int in _near(Vector2(p.x - slack, p.z - slack), Vector2(p.x + slack, p.z + slack)):
		if _awake.has(id) or not box.has_point(_stalls[id].affine_inverse() * p):
			continue
		var d := _stalls[id].origin.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = id
	return best


## Swaps a sleeping car for a real parked one and hands it over, ready to be
## splatted. Its favor book is settled here: `splatted_once` already set means
## the hit scores but pays no favor (Main's rule for every car).
func wake(id: int) -> Car:
	if _awake.size() >= AWAKE_MAX:
		_sleep(int(_awake.keys()[0]))
	var car := _take_car()
	car.repaint(_colors[id], kind_of(id))
	car.splatted_once = not pays_favor(id)
	if not car.splatted_once and kind_of(id) == CitizenClass.Kind.VISITOR:
		_paid[_lot_of[id]] = int(_paid.get(_lot_of[id], 0)) + 1
	_spent[id] = true
	_awake[id] = car
	set_physics_process(true)
	var at := place_of(id)
	car.visible = true
	car.collision_layer = 8
	car.process_mode = Node.PROCESS_MODE_INHERIT
	car.park_at(at.origin, at.basis.get_euler().y, at.origin)
	_mms[_mm_of[id]].set_instance_transform(_slot_of[id],
			Transform3D(Basis.from_scale(Vector3.ZERO), _stalls[id].origin))
	return car


## Puts a woken car back in the picture and its node back in the pool.
func _sleep(id: int) -> void:
	var car: Car = _awake[id]
	_awake.erase(id)
	set_physics_process(not _awake.is_empty())
	_mms[_mm_of[id]].set_instance_transform(_slot_of[id], _stalls[id])
	if is_instance_valid(car):
		_rest(car)
		_pool.append(car)


func _rest(car: Car) -> void:
	car.visible = false
	car.collision_layer = 0
	car.process_mode = Node.PROCESS_MODE_DISABLED


func _take_car() -> Car:
	return _new_car() if _pool.is_empty() else _pool.pop_back()


func _new_car() -> Car:
	var car: Car = CAR_SCENE.instantiate()
	car.flies_flag = false ## A flag would pop up with the splat.
	add_child(car)
	Car._fleet.erase(car) ## Traffic never has to steer round it.
	car.splatted.connect(car_splatted.emit)
	return car


## A fresh run: every car asleep, unspent, and every lot paying again.
func reset() -> void:
	for id: int in _awake.keys():
		_sleep(id)
	_spent.clear()
	_paid.clear()
	while not _stalls.is_empty() and _pool.size() < WARM_POOL:
		var car := _new_car()
		_rest(car)
		_pool.append(car)


func _physics_process(delta: float) -> void:
	_scan += delta
	if _scan < SLEEP_SCAN or _awake.is_empty() or player == null or not is_instance_valid(player):
		return
	_scan = 0.0
	for id: int in _awake.keys():
		if place_of(id).origin.distance_to(player.global_position) > SLEEP_DIST:
			_sleep(id)


## The parked car's shape: the traffic car's outline (1.4 m wide, 1.3 m tall,
## 4.2 m long) in under fifty triangles. White is paint — the instance colour
## tints it — and the glass and tyres are dark enough to stay dark under any.
static func make_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	## The body: nose, tail, flanks and a bonnet that rises to the belt line.
	var low := 0.20
	var f := -2.1
	var r := 2.1
	for x: float in [-0.7, 0.7]:
		_quad(v, n, c, Vector3(x, low, f), Vector3(x, 0.62, f), Vector3(x, 0.74, -0.95),
				Vector3(x, low, -0.95), Vector3(signf(x), 0, 0), Color.WHITE)
		_quad(v, n, c, Vector3(x, low, -0.95), Vector3(x, 0.74, -0.95), Vector3(x, 0.70, r),
				Vector3(x, low, r), Vector3(signf(x), 0, 0), Color.WHITE)
	_quad(v, n, c, Vector3(-0.7, low, f), Vector3(0.7, low, f), Vector3(0.7, 0.62, f),
			Vector3(-0.7, 0.62, f), Vector3(0, 0, -1), SILL)
	_quad(v, n, c, Vector3(-0.7, low, r), Vector3(0.7, low, r), Vector3(0.7, 0.70, r),
			Vector3(-0.7, 0.70, r), Vector3(0, 0, 1), SILL)
	_quad(v, n, c, Vector3(-0.7, 0.62, f), Vector3(0.7, 0.62, f), Vector3(0.7, 0.74, -0.95),
			Vector3(-0.7, 0.74, -0.95), Vector3(0, 1, 0), Color.WHITE)
	_quad(v, n, c, Vector3(-0.7, 0.74, -0.95), Vector3(0.7, 0.74, -0.95), Vector3(0.7, 0.70, r),
			Vector3(-0.7, 0.70, r), Vector3(0, 1, 0), Color.WHITE)
	## The cabin: glass all round, a painted roof.
	var foot: Array[Vector3] = [Vector3(-0.66, 0.72, -0.95), Vector3(0.66, 0.72, -0.95),
			Vector3(0.66, 0.70, 1.35), Vector3(-0.66, 0.70, 1.35)]
	var roof: Array[Vector3] = [Vector3(-0.52, 1.30, -0.30), Vector3(0.52, 1.30, -0.30),
			Vector3(0.52, 1.30, 0.90), Vector3(-0.52, 1.30, 0.90)]
	var out: Array[Vector3] = [Vector3(0, 0.6, -0.8), Vector3(0.97, 0.24, 0), Vector3(0, 0.6, 0.8),
			Vector3(-0.97, 0.24, 0)]
	for i: int in 4:
		var j := (i + 1) % 4
		_quad(v, n, c, foot[i], foot[j], roof[j], roof[i], out[i], GLASS)
	_quad(v, n, c, roof[0], roof[1], roof[2], roof[3], Vector3.UP, Color.WHITE)
	## The wheels: a dark six-sided disc on each flank.
	for x: float in [-0.72, 0.72]:
		for z: float in [-1.25, 1.25]:
			for k: int in range(1, 5):
				_tri(v, n, c, _rim(x, z, 0), _rim(x, z, k), _rim(x, z, k + 1),
						Vector3(signf(x), 0, 0), TIRE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, AmesMaterials.matte())
	return mesh


static func _rim(x: float, z: float, k: int) -> Vector3:
	var a := TAU * float(k) / 6.0
	return Vector3(x, 0.34 + sin(a) * 0.34, z + cos(a) * 0.36)


static func _quad(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray,
		p: Vector3, q: Vector3, r: Vector3, s: Vector3, normal: Vector3, color: Color) -> void:
	_tri(v, n, c, p, q, r, normal, color)
	_tri(v, n, c, p, r, s, normal, color)


## One triangle, wound clockwise seen from outside whatever order it came in.
static func _tri(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray,
		p: Vector3, q: Vector3, r: Vector3, normal: Vector3, color: Color) -> void:
	var flip := (q - p).cross(r - p).dot(normal) > 0.0
	v.append_array([p, r, q] if flip else [p, q, r])
	n.append_array([normal, normal, normal])
	c.append_array([color, color, color])
