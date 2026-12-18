extends "res://scripts/simulation/simulation.gd"

const Planner = preload("res://scripts/simulation/trial_planner.gd")
const NODES := 128
const ROUTES := 20
const LOW := 0xffffffff

var _planner: Planner
var _ready_tick := 0
var _gave_first_leg := false

func _init(cells: Array[Vector2i], size: Vector2i) -> void:
	super(cells, size)
	_rebuild()

func _rebuild() -> void:
	_planner = Planner.new(_navigation)
	_movement_lab = _planner
	_gave_first_leg = false

func _assign_move(members: Array[Dictionary], target: Array) -> void:
	if _planner != _movement_lab: _rebuild()
	_planner.reset()
	_gave_first_leg = false
	_ready_tick = _tick + 1
	var offset := _path_queue.size()
	if not members.is_empty(): _planner.set_origin(members[0].position)
	super(members, target)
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
	if _path_queue.is_empty() or _tick < _ready_tick: return
	if _planner != _movement_lab: _rebuild()
	_planner.search.remaining = NODES
	for i in ROUTES:
		var unit: Dictionary = _entities[_path_queue[0]]
		var start := Vector2(unit.position[0], unit.position[1])
		var goal := Vector2(unit.destination[0], unit.destination[1])
		var route := _planner.route(_navigation, start, goal, CombatDefinitions.radius(unit.kind))
		if _planner.search.paused: break
		_path_queue.pop_front()
		if route.is_empty():
			_stop_unit(unit)
			unit.status = "blocked"
		else:
			if unit.route.is_empty() and unit.speed == 0.0: unit.move_after = _tick + START_DELAY_TICKS
			unit.route = []
			for point in route: unit.route.append(_frozen([point.x, point.y]))
			unit.status = "moving"
		if _path_queue.is_empty() or _planner.search.remaining == 0: break
	_path_cells = NODES - _planner.search.remaining
	if _path_queue.is_empty():
		_planner.reset()
	elif not _gave_first_leg and not _planner.shared.is_empty():
		_start_toward(_planner.shared[0][0])

func _start_toward(bend: Vector2) -> void:
	_gave_first_leg = true
	for id in _path_queue:
		var unit: Dictionary = _entities[id]
		var x: float = unit.position[0]
		var y: float = unit.position[1]
		var dx := bend.x - x
		var dy := bend.y - y
		var distance := sqrt(dx * dx + dy * dy)
		if distance < 2.0: continue
		var fraction := minf(1.0, 4.0 / distance)
		var point := [x + dx * fraction, y + dy * fraction]
		if not RouteStraightener._clear(_navigation, x, y, point, CombatDefinitions.radius(unit.kind)): continue
		unit.route = [_frozen(point)]
		unit.status = "moving"
		if unit.speed == 0.0: unit.move_after = _tick + START_DELAY_TICKS

func _advance(unit: Dictionary) -> void:
	var order: Variant = unit.order
	super(unit)
	if unit.status == "arrived" and _path_queue.has(unit.id):
		unit.status = "path_pending"
		unit.order = order

func snapshot() -> Dictionary:
	var state := super()
	var paths := []
	for path in _planner.shared:
		var points := []
		for point: Vector2 in path: points.append([point.x, point.y])
		paths.append(points)
	state["trial"] = [_ready_tick, _gave_first_leg, _planner.body, paths, _planner.search.snapshot()]
	return state

func waiting() -> int:
	return _path_queue.size()
