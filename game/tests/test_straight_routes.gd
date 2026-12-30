@warning_ignore_start("untyped_declaration")
extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const RouteStraightener = preload("res://scripts/simulation/route_straightener.gd")

const TANK := "usa_tank"
const INFANTRY := "usa_rifle_infantry"
const TANK_RADIUS := 0.7211102550927978
const INFANTRY_RADIUS := 0.28
const EPSILON := 1e-9

func cases() -> Array[Callable]:
	return [test_p5_group, test_p5_cliff, test_open_ground_diagonal, test_corner_segments_keep_radius, test_tank_keeps_grid_in_corridor, test_infantry_straightens_beside_wall, test_unchanged_results, test_charge_is_astar_count, test_terrain_reroute_straightens, test_tank_leaves_wall_for_clear_goal, test_probes_past_unseen_waypoint, test_matches_plain_capsule_scan, test_rejoin_clearance]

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
	var answer: Dictionary = sim.issue_command({"tick": sim.tick(), "player": 1, "sequence": 0, "type": "move", "entity_ids": [id], "target": [20.5, 10.5]})
	sim.step()
	runner.check(not answer.ok and _unit(sim).status == "idle" and _unit(sim).route == [], "SR5 a target outside the map is refused and leaves no route: %s" % [answer])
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

func test_tank_leaves_wall_for_clear_goal(runner) -> bool:
	var blocked: Array[Vector2i] = []
	for y in range(2, 10):
		blocked.append(Vector2i(10, y))
	var from := Vector2(2.5, 5.5)
	var to := Vector2(13.5, 14.5)
	var grid: Array = _grid_route(blocked, from, to)
	var tank: Dictionary = _unit(_ordered(blocked, TANK, from, to))
	var result: Dictionary = _clearance(blocked, tank.position, tank.route)
	runner.check(grid.has([9.5, 7.5]), "SR9 the grid route runs along the wall (precondition): %s" % [grid])
	runner.check(tank.route == [[to.x, to.y]] and result.worst >= TANK_RADIUS - EPSILON, "SR9 a tank whose grid route runs along a wall drives one segment to a goal with a clear direct line: %s" % [tank.route])
	return true

# Fixture from owner's P25 match 2 (private), shifted to a small map: a heavy tank's grid route runs north, then east along buildings it cannot hug.
func test_probes_past_unseen_waypoint(runner) -> bool:
	var blocked: Array[Vector2i] = []
	for y in range(4, 7):
		for x in range(5, 8):
			blocked.append(Vector2i(x, y))
	blocked.append_array([Vector2i(9, 6), Vector2i(11, 9), Vector2i(12, 9), Vector2i(11, 10), Vector2i(12, 10)])
	var from := Vector2(6.3201145260372, 16.2238672295133)
	var to := Vector2(13.5, 6.5)
	var size := Vector2i(16, 20)
	var grid: Array = _grid_route(blocked, from, to, size)
	runner.check(grid.size() >= 16 and grid.has([8.5, 7.5]), "SR10 the grid route runs north, then east along the buildings (precondition): %s" % [grid])
	var tank: Dictionary = _unit(_ordered(blocked, TANK, from, to, size))
	var result: Dictionary = _clearance(blocked, tank.position, tank.route, size)
	runner.check(tank.route.size() <= 3 and tank.route[-1] == [to.x, to.y] and result.worst >= TANK_RADIUS - EPSILON, "SR10 the tank drives past the buildings in at most three segments: %s" % [tank.route])
	return true

# The straightener's area filter and end-point check are shortcuts; this reference scans every cell near the segment.
func test_matches_plain_capsule_scan(runner) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var routes: int = 0
	var differ: int = 0
	for size: Vector2i in [Vector2i(63, 20), Vector2i(64, 24), Vector2i(65, 18)]:
		var blocked: Array[Vector2i] = []
		for y in range(size.y):
			for x in range(size.x):
				if rng.randf() < 0.12: blocked.append(Vector2i(x, y))
		var nav = Navigation.new(blocked, size)
		for i in range(40):
			var from := Vector2(rng.randi_range(0, size.x - 1) + 0.5, rng.randi_range(0, size.y - 1) + 0.5)
			var to := Vector2(rng.randi_range(0, size.x - 1) + 0.5, rng.randi_range(0, size.y - 1) + 0.5)
			var points: Array[Vector2] = nav.route(from, to)
			if points.size() < 2: continue
			var route: Array = points.map(func(p): return [float(p.x), float(p.y)])
			for radius: float in [INFANTRY_RADIUS, 0.5, TANK_RADIUS, 0.835]:
				routes += 1
				if RouteStraightener.straighten(nav, from.x, from.y, route, radius) != _plain_straighten(nav, from.x, from.y, route, radius): differ += 1
	runner.check(routes >= 200 and differ == 0, "SR8 straightened routes equal a plain capsule scan (%d of %d differ)" % [differ, routes])
	return true

func test_rejoin_clearance(runner) -> bool:
	var nav := Navigation.new([Vector2i(5,5)],Vector2i(16,16))
	for y: float in [0.5, 0.75, 3.0, 4.25, 4.5]:
		var gap := RouteStraightener.clearance_squared(nav,2.0,y,[9.0,y],0.6,0.5)
		var room := minf(1.1,minf(y,5.0-y))
		runner.check(gap == (room * room if room >= 0.6 else -1.0),"rejoin clearance includes the wall and map edge at y=%s" % y)
	return true

func _plain_straighten(nav, ax: float, ay: float, route: Array, radius: float) -> Array:
	var kept: Array = []
	var next: int = 0
	while next < route.size():
		if next < route.size() - 1 and _plain_clear(nav, ax, ay, route[route.size() - 1], radius):
			kept.append(route[route.size() - 1])
			break
		var passed: int = next
		var step: int = 1
		var failed: int = route.size()
		while passed + step < route.size():
			if _plain_clear(nav, ax, ay, route[passed + step], radius):
				passed += step
				step *= 2
			else:
				failed = passed + step
				break
		while failed - passed > 1:
			var middle: int = (passed + failed) >> 1
			if _plain_clear(nav, ax, ay, route[middle], radius): passed = middle
			else: failed = middle
		if passed + 2 < route.size() and RouteStraightener.pinned(nav, route[passed + 1][0], route[passed + 1][1], radius):
			for probe in range(mini(passed + 1 + RouteStraightener.LOOKAHEAD, route.size() - 1), passed + 1, -1):
				if _plain_clear(nav, ax, ay, route[probe], radius):
					passed = probe
					break
		kept.append(route[passed])
		ax = route[passed][0]
		ay = route[passed][1]
		next = passed + 1
	return kept

func _plain_clear(nav, ax: float, ay: float, end: Array, radius: float) -> bool:
	var bx: float = end[0]
	var by: float = end[1]
	for cx in range(floori(minf(ax, bx) - radius) - 1, floori(maxf(ax, bx) + radius) + 2):
		for cy in range(floori(minf(ay, by) - radius) - 1, floori(maxf(ay, by) + radius) + 2):
			if not nav.is_cell_open(cx, cy) and _segment_to_cell_squared(ax, ay, bx, by, cx, cy) < radius * radius: return false
	return true

# Same expressions as the straightener, so the comparison is bit for bit.
func _segment_to_cell_squared(ax: float, ay: float, bx: float, by: float, cx: int, cy: int) -> float:
	var x0: float = cx
	var y0: float = cy
	if _segment_crosses_cell(ax, ay, bx, by, x0, y0): return 0.0
	var best: float = minf(_point_to_cell(ax, ay, x0, y0), _point_to_cell(bx, by, x0, y0))
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
		best = minf(best, _point_to_segment_squared(x0 + corner.x, y0 + corner.y, ax, ay, bx, by))
	return best

func _segment_crosses_cell(ax: float, ay: float, bx: float, by: float, x0: float, y0: float) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	for axis in range(2):
		var a: float = ax if axis == 0 else ay
		var d: float = (bx - ax) if axis == 0 else (by - ay)
		var low: float = x0 if axis == 0 else y0
		if d == 0.0:
			if a < low or a > low + 1.0: return false
		else:
			t0 = maxf(t0, minf((low - a) / d, (low + 1.0 - a) / d))
			t1 = minf(t1, maxf((low - a) / d, (low + 1.0 - a) / d))
	return t0 <= t1

func _point_to_cell(px: float, py: float, x0: float, y0: float) -> float:
	var ex: float = maxf(maxf(x0 - px, 0.0), px - (x0 + 1.0))
	var ey: float = maxf(maxf(y0 - py, 0.0), py - (y0 + 1.0))
	return ex * ex + ey * ey

func _point_to_segment_squared(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx: float = bx - ax
	var dy: float = by - ay
	var length_squared: float = dx * dx + dy * dy
	var t: float = 0.0 if length_squared == 0.0 else clampf(((px - ax) * dx + (py - ay) * dy) / length_squared, 0.0, 1.0)
	var ex: float = ax + t * dx - px
	var ey: float = ay + t * dy - py
	return ex * ex + ey * ey

func test_p5_group(runner) -> bool:
	for mode: String in ["mesh", "grid"]:
		var open := Simulation.new([], Vector2i(16, 16), mode)
		var id := open.spawn(1, Vector2(2.5, 2.5), "usa_builder")
		open.issue_command({"tick": 0, "player": 1, "sequence": 0, "type": "move", "entity_ids": [id], "target": [6.9, 5.5]})
		open.step()
		runner.check(_unit(open).destination == [Vector2(6.9, 5.5).x, 5.5], "%s keep a safe click near a cell edge" % mode)
		var sim := Simulation.new(_wall_row(6, 4, 9), Vector2i(16, 16), mode)
		var ids: Array[int] = []
		for x in range(2, 8): ids.append(sim.spawn(1, Vector2(x + 0.5, 2.5), "usa_builder"))
		sim.issue_command({"tick": 0, "player": 1, "sequence": 0, "type": "move", "entity_ids": ids, "target": [6.5, 5.5]})
		sim.step()
		var goals: Array = []
		for unit: Dictionary in sim.snapshot().entities:
			runner.check(unit.status == "moving" and unit.destination[1] <= 5.0 and not goals.has(unit.destination), "%s safe distinct slots %s" % [mode, unit.destination])
			goals.append(unit.destination)
	return true

func test_p5_cliff(runner) -> bool:
	const MapData = preload("res://scripts/simulation/map_data.gd")
	var map := MapData.load("res://data/maps/ashfall.json")
	var cells := MapData.blocked_cells(map)
	var size := Vector2i(map.size[0], map.size[1])
	for move: Array in [[Vector2(173.7, 17.3), Vector2(143.33, 44.71)], [Vector2(139.16, 9.5), Vector2(181.34, 7.32)]]:
		for mode: String in ["old", "mesh", "grid", "trial"]:
			const Trial = preload("res://scripts/simulation/movement_trial.gd")
			var sim = Trial.new(cells, size) if mode == "trial" else Simulation.new(cells, size, mode)
			var id: int = sim.spawn(1, move[0], "usa_builder")
			sim.issue_command({"tick": 0, "player": 1, "sequence": 0, "type": "move", "entity_ids": [id], "target": [move[1].x, move[1].y]})
			sim.step()
			while _unit(sim).status == "path_pending" and sim.tick() < 30: sim.step()
			var unit := _unit(sim)
			var planned := _cliff_gap(map.cells, unit.position, unit.route)
			var driven := 2.0
			while unit.status == "moving" and sim.tick() < 3000:
				var previous: Array = unit.position
				sim.step()
				unit = _unit(sim)
				driven = minf(driven, _cliff_gap(map.cells, previous, [unit.position]))
			var detail := "%s %s planned %.5f driven %.5f tick %d" % [mode, move[1], planned, driven, sim.tick()]
			runner.check(sim.movement_fallbacks() == 0, "F94 no fallback " + detail)
			runner.check(unit.status == "arrived" and Vector2(unit.position[0], unit.position[1]).is_equal_approx(move[1]), detail)
			runner.check(minf(planned, driven) >= TANK_RADIUS if mode != "old" else driven < TANK_RADIUS, detail)
	return true

func _cliff_gap(rows: Array, start: Array, route: Array) -> float:
	var a := start
	var gap := 2.0
	for b: Array in route:
		for y in range(floori(minf(a[1], b[1])) - 1, floori(maxf(a[1], b[1])) + 2):
			for x in range(floori(minf(a[0], b[0])) - 1, floori(maxf(a[0], b[0])) + 2):
				if rows[y][x] != ".":
					gap = minf(gap, _distance_to_square(a[0], a[1], b[0], b[1], Vector2i(x, y)))
		a = b
	return gap
