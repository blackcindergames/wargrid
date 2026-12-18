extends "res://scripts/simulation/simulation.gd"

const Planner = preload("res://scripts/simulation/trial_planner.gd")
const NODES := 128
const ROUTES := 20
const LOW := 0xffffffff

var _planner: Planner
var _batch_tick := -2
var _defer := false
var _shared_target: Array = []
var _gave_first_leg := false

func _init(cells: Array[Vector2i], size: Vector2i) -> void:
	super(cells, size)
	_rebuild()

func _rebuild() -> void:
	_planner = Planner.new(_navigation)
	_movement_lab = _planner
	_gave_first_leg = false

func _release_orders(final: Dictionary) -> void:
	for id: int in final.keys():
		var command: Dictionary = final[id]
		var unit: Dictionary = _entities[id]
		if command.type != "move" or command.has("group_speed") or unit.has("group_speed"): continue
		if unit.order == null or unit.order.type != "move" or unit.order.target != command.target: continue
		if unit.construction_id != null or (unit.collection != null and unit.collection.enabled): continue
		if unit.combat != null and unit.combat.mode != "move": continue
		if unit.status == "moving" or unit.status == "path_pending": final.erase(id)
	super(final)

func _assign_move(members: Array[Dictionary], target: Array) -> void:
	if _planner != _movement_lab: _rebuild()
	var offset := _path_queue.size()
	if offset == 0:
		_shared_target = target
		_planner.reset()
		_gave_first_leg = false
	for unit in members:
		if unit.status != "moving" and unit.status != "path_pending":
			unit.move_after = _tick + START_DELAY_TICKS
	if not members.is_empty(): _planner.set_origin(members[0].position)
	super(members, target)
	_defer = false
	if members.size() <= ROUTES:
		if offset > 0 and not _planner.search.paused:
			_path_queue = _path_queue.slice(offset) + _path_queue.slice(0, offset)
	elif offset == 0:
		_defer = _batch_tick != _tick - 1
		_batch_tick = _tick
	if offset != 0 or _path_queue.is_empty(): return
	_arrange(Vector2i(floori(target[0]), floori(target[1])))

func _arrange(target: Vector2i) -> void:
	var n := _path_queue.size()
	var axis := target * n
	for id in _path_queue: axis -= _cell(_entities[id].position)
	if axis == Vector2i.ZERO: axis = Vector2i.RIGHT
	var queue := PackedInt64Array()
	var units := PackedInt64Array()
	var goals := PackedInt64Array()
	var slots := {}
	# Low bits break ties by unit id or destination cell, independent of insertion order.
	for id in _path_queue:
		var unit: Dictionary = _entities[id]
		_planner.body = maxf(_planner.body, CombatDefinitions.radius(unit.kind))
		var p := _cell(_entities[id].position)
		var dest: Array = unit.destination
		var cell := _cell(dest)
		var key := (cell.y << 16) + cell.x
		slots[key] = dest
		queue.append(((p - target).length_squared() << 32) + id)
		units.append(((axis.x * p.y - axis.y * p.x) << 32) + id)
		goals.append(((axis.x * cell.y - axis.y * cell.x) << 32) + key)
	queue.sort()
	units.sort()
	goals.sort()
	for i in n: _path_queue[i] = queue[i] & LOW
	var width := ceili(n / ceilf(sqrt(n)))
	for start in range(0, n, width):
		var front := PackedInt64Array()
		var ends := PackedInt64Array()
		for i in range(start, mini(n, start + width)):
			var id := units[i] & LOW
			var p := _cell(_entities[id].position)
			var key := goals[i] & LOW
			front.append(((-axis.x * p.x - axis.y * p.y) << 32) + id)
			ends.append(((-axis.x * (key & 65535) - axis.y * (key >> 16)) << 32) + key)
		front.sort()
		ends.sort()
		for i in front.size(): _entities[front[i] & LOW].destination = slots[ends[i] & LOW]

func _service_paths() -> void:
	_path_cells = 0
	if _path_queue.is_empty(): return
	if _defer and _batch_tick == _tick:
		_start_direct()
		return
	if _planner != _movement_lab: _rebuild()
	_planner.search.remaining = NODES
	for i in ROUTES:
		var unit: Dictionary = _entities[_path_queue[0]]
		var start := Vector2(unit.position[0], unit.position[1])
		var goal := Vector2(unit.destination[0], unit.destination[1])
		var share: bool = unit.order != null and unit.order.target == _shared_target
		var route := _planner.route(_navigation, start, goal, CombatDefinitions.radius(unit.kind), share)
		if _planner.search.paused: break
		_path_queue.pop_front()
		if route.is_empty():
			_stop_unit(unit)
			unit.status = "blocked"
		else:
			unit.route = []
			for point in route: unit.route.append(_frozen([point.x, point.y]))
			unit.status = "moving"
		if _path_queue.is_empty() or _planner.search.remaining == 0: break
	_path_cells = NODES - _planner.search.remaining
	if _path_queue.is_empty():
		_planner.reset()
	elif not _gave_first_leg and not _planner.shared.is_empty():
		_start_toward(_planner.shared[0][0])
	elif _batch_tick == _tick:
		_start_direct()

func _start_direct() -> void:
	for id in _path_queue:
		var unit: Dictionary = _entities[id]
		if unit.move_after <= _tick: _start_leg(unit, unit.destination[0], unit.destination[1], 0.0)

func _start_toward(bend: Vector2) -> void:
	_gave_first_leg = true
	for id in _path_queue:
		var unit: Dictionary = _entities[id]
		if unit.order != null and unit.order.target == _shared_target: _start_leg(unit, bend.x, bend.y, 2.0)

func _start_leg(unit: Dictionary, tx: float, ty: float, minimum: float) -> void:
	var x: float = unit.position[0]
	var y: float = unit.position[1]
	var dx := tx - x
	var dy := ty - y
	var distance := sqrt(dx * dx + dy * dy)
	if distance < minimum or distance == 0.0: return
	var fraction := minf(1.0, 4.0 / distance)
	var point := [x + dx * fraction, y + dy * fraction]
	if not RouteStraightener._clear(_navigation, x, y, point, CombatDefinitions.radius(unit.kind)): return
	unit.route = [_frozen(point)]
	unit.status = "moving"

func _advance(unit: Dictionary) -> void:
	var order: Variant = unit.order
	super(unit)
	if (unit.status == "arrived" or (_defer and _batch_tick == _tick)) and _path_queue.has(unit.id):
		unit.route = []
		unit.status = "path_pending"
		unit.order = order

func snapshot() -> Dictionary:
	var state := super()
	var paths := []
	for path in _planner.shared:
		var points := []
		for point: Vector2 in path: points.append([point.x, point.y])
		paths.append(points)
	state["trial"] = [_batch_tick, _gave_first_leg, _planner.body, paths, _planner.search.snapshot(), _shared_target.duplicate(), _defer]
	return state

func waiting() -> int:
	return _path_queue.size()
