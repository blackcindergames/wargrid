@warning_ignore_start("untyped_declaration")
extends RefCounted

# P5 test list item 1 (movement-core-design.md, "P5 tests"): seeded fuzz and invariants on today's movement.

const Simulation = preload("res://scripts/simulation/simulation.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const SIZE := Vector2i(24, 16)
const KINDS: Array[String] = ["usa_tank", "usa_rifle_infantry", "china_heavy_tank", "usa_builder"]
const SEEDS: Array[int] = [11, 12, 13, 14, 15, 16]
const UNITS := 10
const GROUP := 4
const ROUND_TICKS: Array[int] = [0, 300, 600]
const EDIT_TICK := 150
const END_TICK := 2400
const SAMPLE_TICKS := 30
const CHECKPOINTS := 80
# 5 s, the design's last-resort time.
const STUCK_TICKS := 150
# Groups of at most four, plus one cell of margin for P5's front-first slots.
const ARRIVED_CELLS := 2
const NEIGHBORS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

func cases() -> Array[Callable]:
	return [test_fuzz_invariants, test_fuzz_same_seed_same_snapshots]

func _rect(x: int, y: int, w: int, h: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cy in range(y, y + h):
		for cx in range(x, x + w):
			cells.append(Vector2i(cx, cy))
	return cells

func _ring(x: int, y: int, inner: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in _rect(x, y, inner + 2, inner + 2):
		if cell.x == x or cell.y == y or cell.x == x + inner + 1 or cell.y == y + inner + 1: cells.append(cell)
	return cells

func _open_cells(blocked: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in _rect(0, 0, SIZE.x, SIZE.y):
		if not blocked.has(cell): cells.append(cell)
	return cells

func _centre(cell: Vector2i) -> Array:
	return [cell.x + 0.5, cell.y + 0.5]

# Even seeds get a closed box, so some orders have no path.
func _world(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blocked := {}
	for i in rng.randi_range(4, 6):
		for cell: Vector2i in _rect(rng.randi_range(2, SIZE.x - 6), rng.randi_range(2, SIZE.y - 6), rng.randi_range(1, 4), rng.randi_range(1, 4)): blocked[cell] = true
	var sealed: Array[Vector2i] = []
	if seed_value % 2 == 0:
		var corner := Vector2i(rng.randi_range(1, SIZE.x - 7), rng.randi_range(1, SIZE.y - 7))
		for cell: Vector2i in _ring(corner.x, corner.y, 4): blocked[cell] = true
		for cell: Vector2i in _rect(corner.x + 1, corner.y + 1, 4, 4):
			if not blocked.has(cell): sealed.append(cell)
	var open := _open_cells(blocked)
	var spawns: Array = []
	for i in UNITS:
		var cell: Vector2i = open.pop_at(rng.randi_range(0, open.size() - 1))
		spawns.append([_centre(cell), KINDS[i % KINDS.size()]])
	var orders: Array = []
	for tick: int in ROUND_TICKS:
		var picked: Array = range(UNITS)
		for i in range(picked.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var swap = picked[i]
			picked[i] = picked[j]
			picked[j] = swap
		if tick > 0: picked = picked.slice(0, rng.randi_range(3, UNITS - 3))
		for start in range(0, picked.size(), GROUP):
			orders.append({"tick": tick, "units": picked.slice(start, start + GROUP), "target": open[rng.randi_range(0, open.size() - 1)]})
	if not sealed.is_empty(): orders[-1].target = sealed[rng.randi_range(0, sealed.size() - 1)]
	var edits: Array = []
	for i in 8:
		edits.append(_rect(rng.randi_range(1, SIZE.x - 4), rng.randi_range(1, SIZE.y - 4), rng.randi_range(1, 3), rng.randi_range(1, 3)))
	var cells: Array[Vector2i] = []
	cells.assign(blocked.keys())
	return {"blocked": cells, "spawns": spawns, "orders": orders, "edits": edits}

func _cell(position: Array) -> Vector2i:
	return Vector2i(floori(position[0]), floori(position[1]))

func _reachable(blocked: Dictionary, from: Vector2i, to: Vector2i) -> bool:
	if blocked.has(to) or blocked.has(from): return false
	var seen := {from: true}
	var frontier: Array[Vector2i] = [from]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		if cell == to: return true
		for offset: Vector2i in NEIGHBORS:
			var next: Vector2i = cell + offset
			if next.x < 0 or next.y < 0 or next.x >= SIZE.x or next.y >= SIZE.y or blocked.has(next) or seen.has(next): continue
			seen[next] = true
			frontier.append(next)
	return false

func _edit(sim, world: Dictionary, blocked: Dictionary) -> int:
	for rect: Array in world.edits:
		var cells: Array[Vector2i] = []
		cells.assign(blocked.keys())
		for cell: Vector2i in rect:
			if not blocked.has(cell): cells.append(cell)
		if sim.replace_blocked_cells(cells).ok:
			for cell: Vector2i in rect: blocked[cell] = true
			return rect.size()
	return 0

func _issue(sim, world: Dictionary, ids: Array[int], targets: Dictionary, sequence: int) -> Dictionary:
	var refused: Array = []
	for order: Dictionary in world.orders:
		if order.tick != sim.tick(): continue
		var entity_ids: Array = []
		for index: int in order.units:
			entity_ids.append(ids[index])
			targets[ids[index]] = order.target
		var result: Dictionary = sim.issue_command({"tick": sim.tick(), "player": 1, "sequence": sequence, "type": "move", "entity_ids": entity_ids, "target": _centre(order.target)})
		sequence += 1
		if not result.ok: refused.append(result.error)
	return {"sequence": sequence, "refused": refused}

func _run(seed_value: int) -> Dictionary:
	var world := _world(seed_value)
	var sim = Simulation.new(world.blocked, SIZE)
	var blocked := {}
	for cell: Vector2i in world.blocked: blocked[cell] = true
	var ids: Array[int] = []
	for spawn: Array in world.spawns:
		ids.append(sim.spawn(1, Vector2(spawn[0][0], spawn[0][1]), spawn[1]))
	var out := {"seed": seed_value, "ids": ids, "targets": {}, "refused": [], "edited": 0, "inside": [], "stuck": [], "samples": []}
	var still := {}
	var sequence: int = 0
	while sim.tick() < END_TICK:
		var issued: Dictionary = _issue(sim, world, ids, out.targets, sequence)
		sequence = issued.sequence
		out.refused.append_array(issued.refused)
		if sim.tick() == EDIT_TICK: out.edited = _edit(sim, world, blocked)
		sim.step()
		var state: Dictionary = sim.snapshot()
		_watch(state, blocked, still, out)
		if state.tick % SAMPLE_TICKS == 0: out.samples.append({"digest": StateHash.digest(state), "state": state})
	out["final"] = sim.snapshot()
	out["blocked"] = blocked
	return out

func _watch(state: Dictionary, blocked: Dictionary, still: Dictionary, out: Dictionary) -> void:
	for unit: Dictionary in state.entities:
		if blocked.has(_cell(unit.position)) and out.inside.size() < 5: out.inside.append("unit %d (%s) at %s on tick %d" % [unit.id, unit.kind, unit.position, state.tick])
		var travelling: bool = not unit.status in ["arrived", "blocked", "idle"]
		var last: Array = still.get(unit.id, [])
		if not travelling or last.is_empty() or last[1] != unit.position:
			still[unit.id] = [state.tick, unit.position]
		elif state.tick - last[0] == STUCK_TICKS + 1:
			out.stuck.append("unit %d (%s) %s at %s since tick %d" % [unit.id, unit.kind, unit.status, unit.position, last[0]])

func _endings(run: Dictionary) -> Dictionary:
	var counts := {"arrived": 0, "no_path": 0, "wrong": [], "farthest": 0}
	for unit: Dictionary in run.final.entities:
		var target: Vector2i = run.targets[unit.id]
		var offset: Vector2i = (_cell(unit.position) - target).abs()
		var distance: int = maxi(offset.x, offset.y)
		if unit.status == "arrived" and distance <= ARRIVED_CELLS:
			counts.arrived += 1
			counts.farthest = maxi(counts.farthest, distance)
		elif unit.status == "blocked" and not _reachable(run.blocked, _cell(unit.position), target):
			counts.no_path += 1
		else:
			counts.wrong.append("unit %d (%s) %s at %s, %d cells from target cell %s, path %s" % [unit.id, unit.kind, unit.status, unit.position, distance, target, _reachable(run.blocked, _cell(unit.position), target)])
	return counts

func test_fuzz_invariants(runner) -> bool:
	var arrived: int = 0
	var no_path: int = 0
	for seed_value: int in SEEDS:
		var run: Dictionary = _run(seed_value)
		runner.check(run.refused.is_empty() and run.edited > 0, "MF0 seed %d: every move accepted %s and a mid-run terrain edit placed (%d cells)" % [seed_value, run.refused, run.edited])
		runner.check(run.inside.is_empty(), "MF1 seed %d: no unit centre inside a blocked cell: %s" % [seed_value, run.inside])
		var endings: Dictionary = _endings(run)
		arrived += endings.arrived
		no_path += endings.no_path
		runner.check(endings.wrong.is_empty(), "MF2 seed %d: every order ends arrived within %d cells of its target cell (farthest %d), or blocked with no four-way path to it: %s" % [seed_value, ARRIVED_CELLS, endings.farthest, endings.wrong])
		runner.check(run.stuck.is_empty(), "MF3 seed %d: no travelling unit keeps its position for more than %d ticks: %s" % [seed_value, STUCK_TICKS, run.stuck])
	runner.check(arrived > 0 and no_path > 0, "MF0 the seeds reach both endings: %d arrived, %d blocked with no path" % [arrived, no_path])
	return true

func test_fuzz_same_seed_same_snapshots(runner) -> bool:
	for seed_value: int in SEEDS:
		var first: Array = _run(seed_value).samples
		var second: Array = _run(seed_value).samples
		var differ: int = -1
		for i in mini(first.size(), second.size()):
			if first[i].digest != second[i].digest or first[i].state != second[i].state:
				differ = first[i].state.tick
				break
		runner.check(first.size() == CHECKPOINTS and first.size() == second.size(), "MF4 seed %d: %d and %d checkpoints, every %d ticks" % [seed_value, first.size(), second.size(), SAMPLE_TICKS])
		runner.check(differ == -1, "MF4 seed %d: two runs give equal snapshots and digests at every checkpoint (first difference at tick %d)" % [seed_value, differ])
	return true
