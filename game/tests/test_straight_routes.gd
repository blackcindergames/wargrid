@warning_ignore_start("untyped_declaration")
extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")

const TANK := "usa_tank"
const INFANTRY := "usa_rifle_infantry"
const TANK_RADIUS := 0.7211102550927978
const INFANTRY_RADIUS := 0.28
const EPSILON := 1e-9

func cases() -> Array[Callable]:
	return [test_open_ground_diagonal, test_corner_segments_keep_radius, test_tank_keeps_grid_in_corridor, test_infantry_straightens_beside_wall, test_unchanged_results, test_charge_is_astar_count, test_terrain_reroute_straightens]

func _building() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(5, 11):
		for x in range(6, 10):
			cells.append(Vector2i(x, y))
	return cells

func _wall_row(y: int, from_x: int, to_x: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(from_x, to_x + 1):
		cells.append(Vector2i(x, y))
	return cells

func _ordered(blocked: Array[Vector2i], kind: String, from: Vector2, to: Vector2, size: Vector2i = Vector2i(16, 16)) -> Simulation:
	var sim = Simulation.new(blocked, size)
	var id: int = sim.spawn(1, from, kind)
	sim.issue_command({"tick": sim.tick(), "player": 1, "sequence": 0, "type": "move", "entity_ids": [id], "target": [to.x, to.y]})
	sim.step()
	return sim

func _unit(sim) -> Dictionary:
	return sim.snapshot().entities[0]

func _grid_route(blocked: Array[Vector2i], from: Vector2, to: Vector2, size: Vector2i = Vector2i(16, 16)) -> Array:
	var points: Array = []
	for point: Vector2 in Navigation.new(blocked, size).route(from, to):
		points.append([point.x, point.y])
	return points

func _distance_to_square(ax: float, ay: float, bx: float, by: float, cell: Vector2i) -> float:
	var low := Vector2(cell.x, cell.y)
	var high := Vector2(cell.x + 1.0, cell.y + 1.0)
	var best: float = 1e30
	for corner: Vector2 in [low, high, Vector2(low.x, high.y), Vector2(high.x, low.y)]:
		best = minf(best, _point_to_segment(corner.x, corner.y, ax, ay, bx, by))
	for end: Array in [[ax, ay], [bx, by]]:
		var dx: float = maxf(maxf(low.x - end[0], 0.0), end[0] - high.x)
		var dy: float = maxf(maxf(low.y - end[1], 0.0), end[1] - high.y)
		best = minf(best, sqrt(dx * dx + dy * dy))
	return 0.0 if _crosses(ax, ay, bx, by, low, high) else best

func _point_to_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx: float = bx - ax
	var dy: float = by - ay
	var length_squared: float = dx * dx + dy * dy
	var t: float = 0.0 if length_squared == 0.0 else clampf(((px - ax) * dx + (py - ay) * dy) / length_squared, 0.0, 1.0)
	var ex: float = ax + t * dx - px
	var ey: float = ay + t * dy - py
	return sqrt(ex * ex + ey * ey)

func _crosses(ax: float, ay: float, bx: float, by: float, low: Vector2, high: Vector2) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	for axis in range(2):
		var start: float = ax if axis == 0 else ay
		var delta: float = (bx - ax) if axis == 0 else (by - ay)
		var lo: float = low.x if axis == 0 else low.y
		var hi: float = high.x if axis == 0 else high.y
		if absf(delta) < EPSILON:
			if start < lo or start > hi: return false
			continue
		var near: float = (lo - start) / delta
		var far: float = (hi - start) / delta
		t0 = maxf(t0, minf(near, far))
		t1 = minf(t1, maxf(near, far))
	return t0 <= t1

func _is_unit_step(a: Array, b: Array) -> bool:
	return absf(absf(float(b[0]) - float(a[0])) + absf(float(b[1]) - float(a[1])) - 1.0) < EPSILON

# Returns {straightened, worst}: how many segments skip grid cells, and the smallest gap to a blocked cell over them.
func _clearance(blocked: Array[Vector2i], position: Array, route: Array, size: Vector2i = Vector2i(16, 16)) -> Dictionary:
	var path: Array = [position] + route
	var straightened: int = 0
	var worst: float = 1e30
	for i in range(path.size() - 1):
		var a: Array = path[i]
		var b: Array = path[i + 1]
		if _is_unit_step(a, b): continue
		straightened += 1
		worst = minf(worst, minf(minf(a[0], b[0]), minf(a[1], b[1])))
		worst = minf(worst, minf(size.x - maxf(a[0], b[0]), size.y - maxf(a[1], b[1])))
		for cell in blocked:
			worst = minf(worst, _distance_to_square(a[0], a[1], b[0], b[1], cell))
	return {"straightened": straightened, "worst": worst}

func test_open_ground_diagonal(runner) -> bool:
	var to := Vector2(9.5, 6.5)
	var unit: Dictionary = _unit(_ordered([], INFANTRY, Vector2(1.5, 1.5), to))
	runner.check(unit.status == "moving" and unit.route == [[9.5, 6.5]], "SR1 a diagonal move across open ground is one segment to the destination: %s" % [unit.route])
	unit = _unit(_ordered([], TANK, Vector2(1.5, 1.5), to))
	runner.check(unit.route == [[9.5, 6.5]], "SR1 a tank crossing open ground also gets one segment: %s" % [unit.route])
	return true

func test_corner_segments_keep_radius(runner) -> bool:
	var blocked := _building()
	var pairs: Array = [[Vector2(2.5, 12.5), Vector2(12.5, 2.5)], [Vector2(2.5, 2.5), Vector2(12.5, 12.5)], [Vector2(12.5, 8.5), Vector2(2.5, 7.5)], [Vector2(3.5, 11.5), Vector2(13.5, 4.5)], [Vector2(2.5, 6.5), Vector2(13.5, 0.5)], [Vector2(2.5, 3.5), Vector2(15.5, 9.5)]]
	for kind: Array in [[TANK, TANK_RADIUS], [INFANTRY, INFANTRY_RADIUS]]:
		var straightened: int = 0
		for pair: Array in pairs:
			var unit: Dictionary = _unit(_ordered(blocked, kind[0], pair[0], pair[1]))
			var result: Dictionary = _clearance(blocked, unit.position, unit.route)
			straightened += result.straightened
			runner.check(result.worst >= kind[1] - EPSILON, "SR2 %s %s to %s keeps radius %.4f clear of blocked cells and the map edge, worst gap %.4f" % [kind[0], pair[0], pair[1], kind[1], result.worst])
		runner.check(straightened > 0, "SR2 %s straightens at least one segment around the building" % kind[0])
	return true

func _corridor(open: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(16):
		for x in range(16):
			if not open.has(Vector2i(x, y)): cells.append(Vector2i(x, y))
	return cells

func test_tank_keeps_grid_in_corridor(runner) -> bool:
	var straight: Array[Vector2i] = []
	for x in range(16):
		straight.append(Vector2i(x, 5))
	var blocked := _corridor(straight)
	var from := Vector2(1.5, 5.5)
	var to := Vector2(13.5, 5.5)
	var grid: Array = _grid_route(blocked, from, to)
	var tank: Dictionary = _unit(_ordered(blocked, TANK, from, to))
	runner.check(grid.size() == 12 and tank.route == grid, "SR3 a tank in a one-cell corridor keeps every grid waypoint: %s" % [tank.route])
	var bent: Array[Vector2i] = []
	for x in range(9):
		bent.append(Vector2i(x, 5))
	for y in range(5, 13):
		bent.append(Vector2i(8, y))
	var bent_blocked := _corridor(bent)
	var bent_to := Vector2(8.5, 12.5)
	var bent_grid: Array = _grid_route(bent_blocked, from, bent_to)
	var bent_tank: Dictionary = _unit(_ordered(bent_blocked, TANK, from, bent_to))
	runner.check(bent_grid.size() == 14 and bent_tank.route == bent_grid, "SR3 a tank keeps the grid route through a bent one-cell corridor: %s" % [bent_tank.route])
	return true

func test_infantry_straightens_beside_wall(runner) -> bool:
	var blocked: Array[Vector2i] = _wall_row(6, 0, 11)
	var from := Vector2(1.5, 5.5)
	var to := Vector2(9.5, 5.5)
	for kind: String in [INFANTRY, "china_rifle_infantry"]:
		var infantry: Dictionary = _unit(_ordered(blocked, kind, from, to))
		runner.check(infantry.route == [[9.5, 5.5]], "SR4 %s beside a wall drives one segment (body radius, not horde radius): %s" % [kind, infantry.route])
	var tank: Dictionary = _unit(_ordered(blocked, TANK, from, to))
	runner.check(tank.route == _grid_route(blocked, from, to) and tank.route.size() == 8, "SR4 a tank beside the same wall keeps the grid waypoints: %s" % [tank.route])
	return true

func test_unchanged_results(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in range(16):
		wall.append(Vector2i(8, y))
	var unreachable: Dictionary = _unit(_ordered(wall, TANK, Vector2(2.5, 2.5), Vector2(12.5, 12.5)))
	runner.check(unreachable.status == "blocked" and unreachable.route == [] and unreachable.order == null and unreachable.destination == null, "SR5 an unreachable target is blocked as before")
	var inside: Dictionary = _unit(_ordered([], INFANTRY, Vector2(2.2, 2.3), Vector2(2.8, 2.9)))
	var point := Vector2(2.8, 2.9)
	runner.check(inside.status == "moving" and inside.route == [[point.x, point.y]], "SR5 a same-cell move is the single target point: %s" % [inside.route])
	var same: Dictionary = _unit(_ordered([], TANK, Vector2(2.5, 2.5), Vector2(2.5, 2.5)))
	runner.check(same.status == "arrived" and same.route == [] and same.order == null, "SR5 a move to the unit's own position arrives with no route")
	var closed: Array[Vector2i] = [Vector2i(10, 10)]
	var sim = Simulation.new(closed, Vector2i(16, 16))
	var id: int = sim.spawn(1, Vector2(2.5, 2.5), INFANTRY)
	var answer: Dictionary = sim.issue_command({"tick": sim.tick(), "player": 1, "sequence": 0, "type": "move", "entity_ids": [id], "target": [10.5, 10.5]})
	sim.step()
	runner.check(not answer.ok and _unit(sim).status == "idle" and _unit(sim).route == [], "SR5 a target inside a blocked cell is refused and leaves no route: %s" % [answer])
	return true

func test_charge_is_astar_count(runner) -> bool:
	var blocked := _building()
	for kind in [INFANTRY, TANK]:
		var from := Vector2(2.5, 12.5)
		var to := Vector2(12.5, 2.5)
		var sim = _ordered(blocked, kind, from, to)
		var count: int = Navigation.new(blocked).route(from, to).size()
		runner.check(count > 4 and sim.path_cells() == count, "SR6 %s is charged the A* point count %d, charged %d" % [kind, count, sim.path_cells()])
	return true

func test_terrain_reroute_straightens(runner) -> bool:
	var sim = _ordered([], TANK, Vector2(2.5, 2.5), Vector2(13.5, 13.5))
	var wall: Array[Vector2i] = []
	for i in range(4, 12):
		wall.append(Vector2i(i, 15 - i))
	runner.check(sim.replace_blocked_cells(wall).ok, "SR7 the wall across the route is placed")
	sim.step()
	var unit: Dictionary = _unit(sim)
	var result: Dictionary = _clearance(wall, unit.position, unit.route)
	runner.check(unit.status == "moving" and result.straightened > 0 and result.worst >= TANK_RADIUS - EPSILON, "SR7 the re-route around a new wall is straightened and keeps the radius: %s %s" % [result, unit.route])
	return true
