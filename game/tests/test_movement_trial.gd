@warning_ignore_start("untyped_declaration")
extends RefCounted

const Army = preload("res://scripts/debug/movement_army.gd")

func cases() -> Array[Callable]:
	return [test_p5_trial, test_p5_retarget, test_p5_lab_scene, test_p5_resume, test_p5_terrain, test_p5_redirect_moving, test_p5_island]

func test_p5_trial(runner) -> bool:
	var army := Army.new(true)
	var sim := army.sim
	var start: Array = sim.snapshot().entities
	runner.check(army.move(Army.LONG), "long order accepted")
	sim.step()
	runner.check(sim.snapshot().path_queue.size() == 300, "defer route delivery on order tick")
	var peak := 0
	while sim.tick() < 5:
		sim.step()
		peak = maxi(peak, sim.path_cells())
	var state := sim.snapshot()
	runner.check(_plain(state.trial), "planner snapshot uses plain rows")
	var moved := 0
	for i in start.size():
		if start[i].position != state.entities[i].position: moved += 1
	runner.check(peak > 0 and peak <= 128, "bounded rectangle expansions %d" % peak)
	runner.check(moved == 300 and state.path_queue.size() >= 220, "checked first steps while queued %d" % moved)
	while sim.tick() < 40: sim.step()
	state = sim.snapshot()
	runner.check(state.path_queue.is_empty(), "finish the long order")
	var goals := {}
	for unit: Dictionary in state.entities:
		if unit.status == "moving" and unit.route.back() == unit.destination: goals[unit.destination] = true
	runner.check(goals.size() == 300, "300 distinct final slots %d" % goals.size())
	return true

func test_p5_retarget(runner) -> bool:
	var previous := {}
	for run in 2:
		var army := Army.new(true)
		army.move(Army.LONG)
		for tick in 6: army.sim.step()
		runner.check(army.move(Army.SHORT), "replace an unfinished order")
		army.sim.step()
		var state := army.sim.snapshot()
		runner.check(state.trial[3].is_empty() and state.trial[4] == {"paths": []}, "discard old paths and frontier")
		runner.check(state.path_queue.size() == 300 and state.entities[0].route.is_empty(), "discard old legs")
		for tick in 40: army.sim.step()
		state = army.sim.snapshot()
		var redirected := 0
		for unit: Dictionary in state.entities:
			if unit.status == "moving" and unit.order.target == [Army.SHORT.x, Army.SHORT.y]: redirected += 1
		runner.check(redirected == 300 and state.path_queue.is_empty(), "new routes %d" % redirected)
		if run: runner.check(previous == state, "repeatable trial")
		previous = state
	return true

func test_p5_lab_scene(runner) -> bool:
	var lab = preload("res://scenes/movement_lab.tscn").instantiate()
	runner.root.add_child(lab)
	runner.check(lab.trial and lab.army.ids.size() == 300, "open with the mixed army")
	var key := InputEventKey.new()
	key.pressed = true
	var expected := true
	for code: Key in [KEY_3, KEY_TAB, KEY_4, KEY_TAB]:
		if code == KEY_TAB: expected = not expected
		key.keycode = code
		lab._unhandled_input(key)
		for tick in 5: lab._physics_process(1.0 / 30)
		var unit: Dictionary = lab.army.sim.snapshot().entities[0]
		runner.check(lab.trial == expected and lab.army.ids.size() == 1 and unit.status == "moving", "play cliff order %s" % code)
	runner.check(lab.trial and lab.army.sim.tick() == 5, "compare from the same start")
	lab.free()
	return true

func test_p5_resume(runner) -> bool:
	const Planner = preload("res://scripts/simulation/trial_planner.gd")
	const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
	var cells: Array[Vector2i] = []
	for y in range(2, 14): cells.append(Vector2i(8, y))
	var nav := Navigation.new(cells, Vector2i(16, 16))
	var planner := Planner.new(nav)
	var start := Vector2(3.5, 6.5)
	var goal := Vector2(12.5, 6.5)
	planner.search.remaining = 1
	var route := planner.route(nav, start, goal, 0.28)
	runner.check(route.is_empty() and planner.search.paused, "one expansion keeps the frontier")
	planner.search.remaining = 1
	route = planner.route(nav, Vector2(10.5, 6.5), goal, 0.28)
	runner.check(route == [goal] and not planner.search.paused, "a clear leg releases the waiting queue")
	planner.reset()
	for tick in 32:
		planner.search.remaining = 1
		route = planner.route(nav, start, goal, 0.28)
		if not planner.search.paused: break
	runner.check(not route.is_empty() and route.back() == goal and planner.fallbacks == 0, "resume to completion")
	return true

func test_p5_terrain(runner) -> bool:
	var army := Army.new(true)
	army.move(Army.LONG)
	for tick in 7: army.sim.step()
	var map := Army.Maps.load("res://data/maps/ashfall.json")
	var cells := Army.Maps.blocked_cells(map)
	for y in range(85, 106):
		for x in range(25, 27):
			if map.cells[y][x] == ".": cells.append(Vector2i(x, y))
	runner.check(army.sim.replace_blocked_cells(cells).ok, "add wall during movement")
	runner.check(army.sim.snapshot().path_queue.size() == 300, "terrain edit invalidates all legs")
	for tick in 60: army.sim.step()
	var state := army.sim.snapshot()
	var moving := 0
	for unit: Dictionary in state.entities:
		if unit.status == "moving": moving += 1
	runner.check(moving == 300 and state.path_queue.is_empty(), "rebuild after the wall %d" % moving)
	return true

func _plain(value: Variant) -> bool:
	if value is Dictionary:
		for key: Variant in value:
			if not key is String or not _plain(value[key]): return false
		return true
	if value is Array:
		for item: Variant in value:
			if not _plain(item): return false
		return true
	return value == null or value is int or value is float or value is String or value is bool

func test_p5_redirect_moving(runner) -> bool:
	var army := Army.new(true)
	army.move(Army.LONG)
	for tick in 6: army.sim.step()
	army.move(Army.LONG + Vector2.ONE)
	army.sim.step()
	var idle := 0
	for tick in 4:
		army.sim.step()
		for unit: Dictionary in army.sim.snapshot().entities:
			if unit.status == "moving" and unit.speed > 0.0 and unit.move_after >= army.sim.tick(): idle += 1
	runner.check(idle == 0, "avoid adding start delay at speed %d" % idle)
	return true

func test_p5_island(runner) -> bool:
	var army := Army.new(true, 2)
	army.move(Vector2(1, 102))
	for tick in 40: army.sim.step()
	var unit: Dictionary = army.sim.snapshot().entities[0]
	runner.check(unit.status == "moving" and unit.destination != [1.0, 102.0], "nearby reachable slot for isolated click %s" % unit.status)
	return true
