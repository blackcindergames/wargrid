@warning_ignore_start("untyped_declaration")
extends RefCounted

const Planner = preload("res://scripts/simulation/trial_planner.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")

const INFANTRY := 0.34
const VEHICLE := 0.6
const FOOT := "china_rifle_infantry"
const TANK := "china_light_vehicle"

func cases() -> Array[Callable]:
	return [test_one_cell_gap_by_class, test_two_cell_gap_admits_vehicles, test_sealed_goal_costs_no_search, test_shared_corridor,
		test_local_edit_matches_fresh_build, test_local_edit_touches_only_nearby_tiles, test_escape_from_too_close,
		test_slot_is_reachable_and_safe, test_edits_are_repeatable]

func _wall(x: int, height: int, gaps: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in height:
		if not gaps.has(y): cells.append(Vector2i(x, y))
	return cells

func _safe(nav: Navigation, start: Vector2, path: Array[Vector2], radius: float) -> bool:
	var last := start
	for point in path:
		for cell: Array in nav.snapshot().blocked_cells:
			var corner := Vector2(cell[0],cell[1])
			for edge: Vector2 in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				var pair := Geometry2D.get_closest_points_between_segments(last,point,corner,corner+edge)
				if pair[0].distance_to(pair[1]) < radius - 0.00001: return false
				corner += edge
		last = point
	return true

func _crosses_wall_at(start: Vector2, path: Array[Vector2], x: float) -> float:
	var last := start
	for point in path:
		if (last.x - x) * (point.x - x) <= 0.0 and last.x != point.x:
			return last.y + (point.y - last.y) * (x - last.x) / (point.x - last.x)
		last = point
	return -1.0

func test_one_cell_gap_by_class(runner) -> bool:
	var nav := Navigation.new(_wall(10, 12, [9]), Vector2i(20, 12))
	var planner := Planner.new(nav)
	var start := Vector2(2.5, 1.5)
	var goal := Vector2(17.5, 1.5)
	var foot := planner.route(nav, start, goal, INFANTRY)
	runner.check(not foot.is_empty() and foot.back() == goal, "infantry route reaches the goal")
	runner.check(_safe(nav, start, foot, INFANTRY), "infantry route keeps clearance")
	var crossing := _crosses_wall_at(start, foot, 10.5)
	runner.check(crossing >= 9.0 and crossing <= 10.0, "infantry uses the one-cell gap %f" % crossing)
	runner.check(planner.searches == 1, "one corridor search %d" % planner.searches)
	runner.check(planner.route(nav, start, goal, VEHICLE).is_empty(), "vehicle cannot use a one-cell gap")
	runner.check(planner.searches == 1, "vehicle refused by reachability, not search %d" % planner.searches)
	return true

func test_two_cell_gap_admits_vehicles(runner) -> bool:
	var nav := Navigation.new(_wall(10, 12, [9, 10]), Vector2i(20, 12))
	var planner := Planner.new(nav)
	var start := Vector2(2.5, 1.5)
	var goal := Vector2(17.5, 1.5)
	var tank := planner.route(nav, start, goal, VEHICLE)
	runner.check(not tank.is_empty() and tank.back() == goal and _safe(nav, start, tank, VEHICLE), "vehicle route is safe")
	var crossing := _crosses_wall_at(start, tank, 10.5)
	runner.check(crossing >= 9.5 and crossing <= 10.5, "vehicle uses the wide gap %f" % crossing)
	return true

func test_sealed_goal_costs_no_search(runner) -> bool:
	var nav := Navigation.new(_wall(10, 12, []), Vector2i(20, 12))
	var planner := Planner.new(nav)
	for radius in [INFANTRY, VEHICLE]:
		runner.check(planner.route(nav, Vector2(2.5, 1.5), Vector2(17.5, 1.5), radius).is_empty(), "sealed goal has no route %f" % radius)
	runner.check(planner.searches == 0, "labels answer without searching %d" % planner.searches)
	return true

func test_shared_corridor(runner) -> bool:
	var nav := Navigation.new(_wall(10, 12, [9, 10]), Vector2i(20, 12))
	var planner := Planner.new(nav)
	var goals: Array[Vector2] = [Vector2(17.5, 1.5), Vector2(16.5, 2.5), Vector2(17.5, 3.5)]
	var starts: Array[Vector2] = [Vector2(2.5, 1.5), Vector2(3.5, 2.5), Vector2(2.5, 4.5)]
	for i in 3:
		var path := planner.route(nav, starts[i], goals[i], VEHICLE)
		runner.check(not path.is_empty() and _safe(nav, starts[i], path, VEHICLE), "shared route %d is safe" % i)
	runner.check(planner.searches == 1, "one search for one rectangle pair %d" % planner.searches)
	planner.route(nav, starts[0], goals[0], INFANTRY)
	runner.check(planner.searches == 2, "other clearance class searches separately %d" % planner.searches)
	planner.reset()
	runner.check(planner.searches == 0, "reset clears the count")
	planner.route(nav, starts[1], goals[1], VEHICLE)
	runner.check(planner.searches == 1, "reset clears the corridor cache %d" % planner.searches)
	return true

func _edit(nav: Navigation, planner, cells: Array) -> void:
	var previous: Array = nav.snapshot().blocked_cells
	var next: Array[Vector2i] = []
	next.assign(cells)
	nav.replace_blocked_cells(next)
	planner.update_map(nav, previous)

func _edits() -> Array:
	var closed := _wall(16, 12, [5, 6])
	var sealed_vehicle := _wall(16, 12, [6])
	var opened := _wall(16, 12, [4, 5, 6, 7])
	return [closed, sealed_vehicle, _wall(16, 12, []), opened, []]

func test_local_edit_matches_fresh_build(runner) -> bool:
	var nav := Navigation.new([], Vector2i(40, 12))
	var planner := Planner.new(nav)
	var start := Vector2(2.5, 1.5)
	var goal := Vector2(37.5, 1.5)
	var step := 0
	for cells in _edits():
		_edit(nav, planner, cells)
		var fresh := Planner.new(nav)
		runner.check(planner.layout() == fresh.layout(), "edit %d: tiles and links match a fresh build" % step)
		for radius in [INFANTRY, VEHICLE]:
			var local := planner.route(nav, start, goal, radius)
			var rebuilt := fresh.route(nav, start, goal, radius)
			runner.check(local.is_empty() == rebuilt.is_empty(), "edit %d: reachability matches at %f" % [step, radius])
			runner.check(local.is_empty() or _safe(nav, start, local, radius), "edit %d: local route is safe at %f" % [step, radius])
		step += 1
	_edit(nav, planner, _wall(16, 12, [6]))
	runner.check(planner.route(nav, start, goal, INFANTRY).size() > 0 and planner.route(nav, start, goal, VEHICLE).is_empty(), "a one-cell gap on a tile border keeps the class split")
	return true

func test_local_edit_touches_only_nearby_tiles(runner) -> bool:
	var nav := Navigation.new([], Vector2i(64, 12))
	var planner := Planner.new(nav)
	planner.rebuilt = 0
	var cells: Array[Vector2i] = [Vector2i(5, 5)]
	_edit(nav, planner, cells)
	runner.check(planner.rebuilt > 0 and planner.rebuilt <= 2, "one cell repairs its tile only %d" % planner.rebuilt)
	planner.rebuilt = 0
	cells = [Vector2i(5, 5), Vector2i(16, 5)]
	_edit(nav, planner, cells)
	runner.check(planner.rebuilt > 0 and planner.rebuilt <= 4, "a border cell repairs both sides only %d" % planner.rebuilt)
	return true

func test_escape_from_too_close(runner) -> bool:
	var nav := Navigation.new(_wall(10, 12, []), Vector2i(20, 12))
	var planner := Planner.new(nav)
	var start := Vector2(9.6, 5.5)
	var goal := Vector2(2.5, 5.5)
	var path := planner.route(nav, start, goal, VEHICLE)
	runner.check(path.size() >= 2 and path.back() == goal, "pinned vehicle gets a route")
	runner.check(path.size() >= 2 and path[0].x < start.x, "first leg moves away from the wall")
	runner.check(path.size() >= 2 and _safe(nav, path[0], path.slice(1), VEHICLE), "rest of the route is clear")
	runner.check(planner.route(nav, start, Vector2(10.5, 5.5), VEHICLE).is_empty(), "never routes farther in")
	return true

func test_slot_is_reachable_and_safe(runner) -> bool:
	var nav := Navigation.new(_wall(10, 12, []), Vector2i(20, 12))
	var planner := Planner.new(nav)
	planner.set_origin([2.5, 2.5])
	runner.check(planner.slot(nav, Vector2(3.5, 5.5), FOOT) == Vector2(3.5, 5.5), "open reachable point stays")
	runner.check(planner.slot(nav, Vector2(15.5, 5.5), FOOT) == null, "other side of a sealed wall is not reachable")
	runner.check(planner.slot(nav, Vector2(10.5, 5.5), FOOT) == null, "blocked cell has no slot")
	runner.check(planner.slot(nav, Vector2(9.5, 5.5), FOOT) == Vector2(9.5, 5.5), "infantry may stand a half cell from the wall")
	runner.check(planner.slot(nav, Vector2(9.5, 5.5), TANK) == Vector2(9.0, 5.5), "vehicle slot moves to safe ground in the cell")
	return true

func test_edits_are_repeatable(runner) -> bool:
	var runs: Array[Array] = []
	for run in 2:
		var nav := Navigation.new([], Vector2i(40, 12))
		var planner := Planner.new(nav)
		var seen: Array = []
		for cells in _edits():
			_edit(nav, planner, cells)
			for radius in [INFANTRY, VEHICLE]:
				seen.append(planner.route(nav, Vector2(2.5, 1.5), Vector2(37.5, 9.5), radius))
		seen.append(planner.layout())
		runs.append(seen)
	runner.check(runs[0] == runs[1], "same edits, same routes and tiles")
	return true
