extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Trial = preload("res://scripts/simulation/movement_trial.gd")
const Maps = preload("res://scripts/simulation/map_data.gd")
const Rows = preload("res://scripts/simulation/view_rows.gd")
const LONG := Vector2(143.33, 44.71)
const SHORT := Vector2(41.5, 136.5)

const CLIFFS := [[Vector2(173.7, 17.3), LONG], [Vector2(139.16, 9.5), Vector2(181.34, 7.32)]]

# Scenarios 4-9 are the drills; each has its own small map.
const FIRST_DRILL := 4
const DRILLS := ["Head-on pass", "Crossing", "Crowded bend", "Split and Stop", "Defended gap", "Packed arrival"]
const MIX: Array[String] = ["usa_tank", "usa_light_vehicle", "usa_rifle_infantry"]
const STILL := 0.0005
const BOX_VALUE := 75
const SPLIT_BACK := 45
const SPLIT_STOP := 90
const GAP_CLOSE := 1500
const GAP_FRIEND := 2700
const GAP_CELL := Vector2i(20, 8)
const SIDE_CELLS: Array[Vector2i] = [Vector2i(20, 11), Vector2i(20, 12)]
const ARRIVAL_GOAL := Vector2(26.5, 15.5)

var sim: Simulation
var ids: Array[int] = []
var goal := Vector2.ZERO
var order_distance := 0.0
var clicks := 0
var note := ""
var waits := {}
var longest := 0
var longest_id := -1
var scout := -1
var runners: Array[int] = []
var enemy := -1
var friend := -1
var supply := false
var _repeat_arrival := false
var _mode := "old"
var _sequences := {}
var _script := {}
var _start := 0
var _credits := 0
var _wall: Array[Vector2i] = []
var _last := {}
var _still := {}
var _waiting := [Rows.STATUSES.find("moving"), Rows.STATUSES.find("path_pending"), Rows.STATUSES.find("blocked")]

func _init(trial: bool, scenario: int = 0) -> void:
	_mode = "new" if trial else "old"
	if scenario >= FIRST_DRILL:
		_drill(scenario - FIRST_DRILL)
		return
	var map := Maps.load("res://data/maps/ashfall.json")
	_create(Maps.blocked_cells(map), Vector2i(map.size[0], map.size[1]))
	if scenario >= 2:
		_spawn(1, CLIFFS[scenario - 2][0], "usa_builder")
		return
	for y in range(107, 122):
		for x in range(4, 24):
			_spawn(1, Vector2(x + 0.5, y + 0.5), ["usa_tank", "usa_rifle_infantry", "usa_builder"][(x + y) % 3])

func set_trial(on: bool) -> void:
	_mode = "new" if on else "old"
	sim.set_movement_mode(_mode)

func move(target: Vector2) -> bool:
	goal = target
	clicks += 1
	order_distance = mean_distance(sim.view_state().units)
	return command(1, "move", {"entity_ids": ids, "target": [target.x, target.y]})

func command(player: int, type: String, payload: Dictionary) -> bool:
	var body := {"tick": sim.tick(), "player": player, "sequence": _sequences.get(player, 0), "type": type}
	body.merge(payload)
	var result := sim.issue_command(body)
	if result.ok: _sequences[player] = body.sequence + 1
	return result.ok

# One lab tick: scripted orders, the sim step, then the wait record. Returns the view the lab draws.
func step() -> Dictionary:
	for event: Callable in _script.get(sim.tick() - _start, []): event.call()
	sim.step()
	var view := sim.view_state()
	observe(view.units)
	if _repeat_arrival and clicks == 1 and view.units.status.count(Rows.STATUSES.find("arrived")) == ids.size():
		_repeat_arrival = false
		note = "Parked. Repeating the click in one second"
		_at(sim.tick() - _start + 30, _click_again)
	return view

func fallbacks() -> int:
	return sim.movement_fallbacks()

# A unit waits while it has somewhere to go and has not moved since the last tick.
func observe(rows: Rows) -> void:
	for id in ids:
		var i := rows.index_of(id)
		if i < 0: continue
		var here := Vector2(rows.x[i], rows.y[i])
		var before: Vector2 = _last.get(id, Vector2.INF)
		var held := before.distance_to(here) < STILL and _waiting.has(rows.status[i])
		_last[id] = here
		_still[id] = _still.get(id, 0) + 1 if held else 0
		if _still[id] > waits.get(id, 0): waits[id] = _still[id]
		if _still[id] > longest:
			longest = _still[id]
			longest_id = id

func mean_distance(rows: Rows) -> float:
	var total := 0.0
	for id in ids:
		var i := rows.index_of(id)
		if i >= 0: total += Vector2(rows.x[i], rows.y[i]).distance_to(goal)
	return total / maxf(1.0, ids.size())

# Boxes delivered since the drill began; -1 when the drill has no supply route.
func deliveries(view: Dictionary) -> int:
	if not supply: return -1
	for player: Dictionary in view.players:
		if player.id == 1: return int((player.credits - _credits) / float(BOX_VALUE))
	return 0

func _create(cells: Array[Vector2i], size: Vector2i) -> void:
	sim = Simulation.new(cells, size)
	sim.set_movement_mode(_mode)

func _spawn(owner: int, at: Vector2, kind: String) -> int:
	var id := sim.spawn(owner, at, kind)
	assert(id > 0, "drill unit placed")
	if owner == 1: ids.append(id)
	return id

func _block(corner: Vector2, size: Vector2i) -> Array[int]:
	var made: Array[int] = []
	for y in size.y:
		for x in size.x: made.append(_spawn(1, corner + Vector2(x, y), MIX[(x + y) % MIX.size()]))
	return made

func _at(tick: int, event: Callable) -> void:
	if not _script.has(tick): _script[tick] = []
	_script[tick].append(event)

func _send(group: Array, target: Vector2) -> void:
	command(1, "move", {"entity_ids": group, "target": [target.x, target.y]})

static func _carve(size: Vector2i, open: Array[Rect2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			if not open.any(func(room: Rect2i) -> bool: return room.has_point(cell)): cells.append(cell)
	return cells

func _drill(index: int) -> void:
	note = DRILLS[index]
	match index:
		0: _head_on()
		1: _crossing()
		2: _bend()
		3: _split()
		4: _gap()
		5: _arrival()

func _head_on() -> void:
	_create([], Vector2i(44, 20))
	var west := _block(Vector2(3.5, 7.5), Vector2i(2, 6))
	var east := _block(Vector2(39.5, 7.5), Vector2i(2, 6))
	_at(0, _send.bind(west, Vector2(40.5, 10.0)))
	_at(0, _send.bind(east, Vector2(3.5, 10.0)))

func _crossing() -> void:
	_create([], Vector2i(44, 32))
	var west := _block(Vector2(3.5, 13.5), Vector2i(2, 5))
	var north := _block(Vector2(19.5, 3.5), Vector2i(5, 2))
	_at(0, _send.bind(west, Vector2(40.5, 16.0)))
	_at(0, _send.bind(north, Vector2(21.5, 28.5)))

func _bend() -> void:
	_create(_carve(Vector2i(40, 28), [Rect2i(1, 2, 34, 5), Rect2i(30, 2, 5, 24)]), Vector2i(40, 28))
	_block(Vector2(1.5, 2.5), Vector2i(6, 4))
	_at(0, move.bind(Vector2(32.5, 24.5)))

func _split() -> void:
	_create([], Vector2i(48, 20))
	var column := _block(Vector2(3.5, 8.5), Vector2i(8, 3))
	scout = column[4]
	_at(0, _send.bind(column, Vector2(42.5, 10.0)))
	_at(SPLIT_BACK, _send.bind([scout], Vector2(4.5, 10.5)))
	_at(SPLIT_STOP, command.bind(1, "stop", {"entity_ids": [scout]}))

func _gap() -> void:
	supply = true
	var wall: Array[Vector2i] = []
	for y in 24:
		if y != GAP_CELL.y and y != SIDE_CELLS[0].y and y != SIDE_CELLS[1].y: wall.append(Vector2i(GAP_CELL.x, y))
	_wall = wall + SIDE_CELLS
	_create(wall, Vector2i(40, 24))
	sim.add_player(1, 5000)
	sim.add_player(2, 0)
	var pile := sim.add_supply_source(Vector2i(27, 8), 500, Vector2i.ONE)
	var builder := _spawn(1, Vector2(9.5, 8.5), "frc_builder")
	command(1, "build", {"builder_id": builder, "building_kind": "frc_supply_center", "origin": [12, 7]})
	for _i in 1200:
		sim.step()
		if sim.snapshot().buildings.any(func(b: Dictionary) -> bool: return b.completed): break
	for unit: Dictionary in sim.snapshot().entities:
		if unit.owner == 1 and unit.kind == "frc_builder":
			runners.append(unit.id)
			if not ids.has(unit.id): ids.append(unit.id)
	_credits = int(sim.snapshot().players[0].credits)
	enemy = sim.spawn(2, Vector2(GAP_CELL) + Vector2(0.5, 0.5), "usa_rifle_infantry")
	friend = _spawn(1, Vector2(3.5, 20.5), "usa_rifle_infantry")
	# The drill measures a blockade over several trips. Gunfire would kill the runner first.
	sim._entities[enemy].combat = null
	sim._entities[friend].combat = null
	_start = sim.tick()
	note = "Riflemen hold fire. Enemy blocks the gap, side route open"
	_at(0, command.bind(1, "gather", {"entity_ids": runners, "source_id": pile}))
	_at(GAP_CLOSE, _close_side)
	_at(GAP_FRIEND, _friend_in)

func _close_side() -> void:
	if not sim.replace_blocked_cells(_wall).ok:
		_at(sim.tick() - _start + 1, _close_side)
		return
	command(2, "move", {"entity_ids": [enemy], "target": [38.5, 2.5]})
	note = "Side route closed, rifleman withdrawing: deliveries should resume"

func _friend_in() -> void:
	_send([friend], Vector2(GAP_CELL) + Vector2(0.5, 0.5))
	note = "Friendly rifleman steps into the gap: the runner should pass"

func _arrival() -> void:
	_create([], Vector2i(40, 30))
	_block(Vector2(3.5, 12.5), Vector2i(8, 5))
	_at(0, move.bind(ARRIVAL_GOAL))
	_repeat_arrival = true

func _click_again() -> void:
	note = "Second click. Did the group get closer?"
	move(ARRIVAL_GOAL)
