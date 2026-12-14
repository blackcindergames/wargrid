@warning_ignore_start("untyped_declaration")
extends RefCounted

const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const PINNED_DEFEAT: String = "b66f67048691611c"
const PINNED_DEFEAT_UPDATES: Array[int] = [1, 11]
const PINNED_DEFEAT_VERSION: int = 12
const PINNED_POCKET: Array[String] = ["c8a087a601757417", "7d5177c701757417", "965a9358aa4ccea9"]

func cases() -> Array[Callable]:
	return [test_map_lists_shared_read_only, test_incremental_matches_rebuild, test_unblock_rect_cases, test_defeat_removals_exact, test_defeat_gates_exact, test_site_removal_keeps_hole_blocked, test_rect_open_across_words, test_pinch_build_falls_back, test_death_updates_locally]

func test_incremental_matches_rebuild(runner) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var local: int = 0
	var full: int = 0
	var mismatches: int = 0
	var twin_mismatches: int = 0
	for map_index in range(40):
		var size := Vector2i(rng.randi_range(12, 40), rng.randi_range(12, 40))
		var blocked: Array[Vector2i] = []
		for y in range(size.y):
			for x in range(size.x):
				if rng.randf() < 0.2: blocked.append(Vector2i(x, y))
		var nav = Navigation.new(blocked, size)
		var twin = Navigation.new(blocked, size)
		var mine: Array[Array] = []
		for step in range(30):
			var current: Array[Vector2i] = []
			current.assign(nav.snapshot().blocked_cells.map(func(c): return Vector2i(c[0], c[1])))
			var rect: Array[Vector2i] = []
			if not mine.is_empty() and rng.randf() < 0.5:
				var index: int = rng.randi_range(0, mine.size() - 1)
				rect.assign(mine[index])
				mine.remove_at(index)
				current = current.filter(func(c): return not rect.has(c))
			else:
				var side: int = rng.randi_range(2, 3)
				var origin := Vector2i(rng.randi_range(0, size.x - side), rng.randi_range(0, size.y - side))
				for y in range(side):
					for x in range(side): rect.append(origin + Vector2i(x, y))
				if rect.any(func(c): return current.has(c)): continue
				mine.append(rect)
				current.append_array(rect)
			var how: String = nav.replace_blocked_cells(current)
			var twin_how: String = twin.unblock_rect(rect) if current.size() < twin.snapshot().blocked_cells.size() else twin.replace_blocked_cells(current)
			if how == "local": local += 1
			elif how == "full": full += 1
			if twin_how != how or not _twin_equal(nav, twin, size): twin_mismatches += 1
			if not _same_as_rebuild(nav, current, size, rng): mismatches += 1
	runner.check(mismatches == 0, "NI1 incremental equals rebuild (%d mismatches)" % mismatches)
	runner.check(local >= 50 and full >= 50, "NI1 both paths exercised (local %d, full %d)" % [local, full])
	runner.check(twin_mismatches == 0, "NI1 unblock_rect equals replace_blocked_cells (%d mismatches)" % twin_mismatches)
	return true

func test_unblock_rect_cases(runner) -> bool:
	var size := Vector2i(14, 12)
	var wall: Array[Vector2i] = []
	for y in range(size.y): wall.append(Vector2i(5, y))
	var rows: Array = [
		["pocket merge", wall, [Vector2i(5, 6)], "full"],
		["3x3 in the open", _with(wall, _rect(Vector2i(9, 2), Vector2i(3, 3))), _rect(Vector2i(9, 2), Vector2i(3, 3)), "local"],
		["2x2 beside the wall", _with(wall, _rect(Vector2i(6, 8), Vector2i(2, 2))), _rect(Vector2i(6, 8), Vector2i(2, 2)), "local"],
		["enclosed block", _with(wall, _rect(Vector2i(8, 3), Vector2i(3, 3))), _rect(Vector2i(9, 4), Vector2i(1, 1)), "full"],
		["cell not blocked", wall, [Vector2i(9, 9)], "none"],
	]
	for row: Array in rows:
		var rect: Array[Vector2i] = []
		rect.assign(row[2])
		var rest: Array[Vector2i] = []
		rest.assign(row[1].filter(func(c: Vector2i) -> bool: return not rect.has(c)))
		var blocked: Array[Vector2i] = []
		blocked.assign(row[1])
		var nav = Navigation.new(blocked, size)
		var twin = Navigation.new(blocked, size)
		var how: String = nav.unblock_rect(rect)
		runner.check(how == row[3] and twin.replace_blocked_cells(rest) == how, "NI4 %s: %s" % [row[0], how])
		runner.check(_twin_equal(nav, twin, size) and _same_as_rebuild(nav, rest, size, RandomNumberGenerator.new()), "NI4 %s equals a rebuild" % row[0])
	return true

func _defeat_world() -> RefCounted:
	var sim = Fixture.make_world(0, Vector2i(48, 48))
	sim.add_player(2, 0)
	sim.add_player(3, 0)
	var wall: Array[Vector2i] = []
	for y in range(47):
		if y != 10: wall.append(Vector2i(20, y))
	for y in range(19, 24):
		for x in range(39, 44):
			if x == 39 or x == 43 or y == 19 or y == 23: wall.append(Vector2i(x, y))
	wall.erase(Vector2i(39, 21))
	sim.replace_blocked_cells(wall)
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(2, 2))
	Fixture.add_completed(sim, 2, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 3, "usa_command_center", Vector2i(40, 2))
	var plug: int = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(20, 10))
	for origin in [Vector2i(8, 20), Vector2i(9, 20), Vector2i(30, 25), Vector2i(12, 30), Vector2i(32, 5), Vector2i(14, 40), Vector2i(26, 10), Vector2i(39, 21)]:
		Fixture.add_completed(sim, 1, "usa_defence", origin)
	for pair: Array in [["frc_defence", Vector2i(30, 30)], ["frc_factory", Vector2i(34, 14)]]:
		sim.remove_object(Fixture.add_completed(sim, 1, pair[0], pair[1]))
	for hole: Dictionary in sim._buildings.values().filter(func(b: Dictionary) -> bool: return b.has("rebuild")):
		hole.rebuild.site_id = Construction.place_rebuild(sim, hole)
	sim._replace_union(sim._union_cells())
	var walker: int = sim.spawn(2, Vector2(10.5, 20.5), "usa_rifle_infantry")
	var guard: int = sim.spawn(3, Vector2(25.5, 12.5), "usa_rifle_infantry")
	Fixture.send(sim, {"type": "move", "player": 2, "entity_ids": [walker], "target": [30.5, 10.5]})
	var combat: Dictionary = sim._entities[guard].combat
	combat.mode = "retaliate"
	combat.target_id = plug
	combat.goal = [28.5, 12.5]
	combat.until = 400
	sim.start_match([1, 2, 3] as Array[int])
	return sim

func test_defeat_removals_exact(runner) -> bool:
	var sim = _defeat_world()
	Fixture.steps(sim, 5)
	var builds: int = sim.navigation_builds()
	var local: int = sim.navigation_local_updates()
	var version: int = sim._navigation_version
	for building: Dictionary in sim.snapshot().buildings:
		if building.owner == 1 and Registry.kind(building.kind).counts_for_victory: sim.remove_object(building.id)
	Fixture.steps(sim, 31)
	var updates: Array[int] = [sim.navigation_builds() - builds, sim.navigation_local_updates() - local]
	var digest: String = StateHash.digest(sim.snapshot())
	runner.check(sim.snapshot().match.defeated == [1] and sim.snapshot().buildings.all(func(b: Dictionary) -> bool: return b.owner != 1), "NI5 player 1 is defeated and owns nothing")
	runner.check(digest == PINNED_DEFEAT, "NI5 state after the defeat as before the change (%s)" % digest)
	runner.check(sim._navigation_version - version == PINNED_DEFEAT_VERSION, "NI5 every changed removal bumps the navigation version (%d)" % (sim._navigation_version - version))
	runner.check(updates == PINNED_DEFEAT_UPDATES, "NI5 full and local updates as before the change %s" % [updates])
	return true

func _pocket_world() -> RefCounted:
	var sim = Fixture.make_world(0, Vector2i(48, 48))
	sim.add_player(2, 0)
	sim.add_player(3, 0)
	var wall: Array[Vector2i] = []
	for y in range(48):
		if y != 10:
			wall.append(Vector2i(20, y))
			wall.append(Vector2i(24, y))
	sim.replace_blocked_cells(wall)
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(2, 2))
	Fixture.add_completed(sim, 2, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 3, "usa_command_center", Vector2i(40, 2))
	var low: int = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(30, 12))
	Fixture.add_completed(sim, 1, "usa_defence", Vector2i(20, 10))
	Fixture.add_completed(sim, 1, "usa_defence", Vector2i(24, 10))
	var high: int = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(30, 6))
	var late: int = sim.spawn(2, Vector2(27.5, 8.5), "usa_rifle_infantry")
	var walker: int = sim.spawn(2, Vector2(35.5, 20.5), "usa_rifle_infantry")
	var early: int = sim.spawn(2, Vector2(27.5, 11.5), "usa_rifle_infantry")
	Fixture.send(sim, {"type": "move", "player": 2, "entity_ids": [walker], "target": [30.5, 25.5]})
	for pair: Array in [[late, high], [early, low]]:
		var combat: Dictionary = sim._entities[pair[0]].combat
		combat.mode = "retaliate"
		combat.target_id = pair[1]
		combat.goal = [22.5, 10.5]
		combat.until = 400
	sim.start_match([1, 2, 3] as Array[int])
	return sim

# The guard `late` goes home across two defences that are removed after its target, `early` before them: only the later removal opens the way.
func test_defeat_gates_exact(runner) -> bool:
	var sim = _pocket_world()
	Fixture.steps(sim, 3)
	for building: Dictionary in sim.snapshot().buildings:
		if building.owner == 1 and Registry.kind(building.kind).counts_for_victory: sim.remove_object(building.id)
	var digests: Array[String] = []
	for count: int in [1, 1, 28]:
		Fixture.steps(sim, count)
		digests.append(StateHash.digest(sim.snapshot()))
	runner.check(sim.snapshot().match.defeated == [1] and sim.snapshot().buildings.all(func(b: Dictionary) -> bool: return b.owner != 1), "NI7 player 1 is defeated and owns nothing")
	runner.check(digests == PINNED_POCKET, "NI7 state after the defeat as before the change %s" % [digests])
	return true

func test_site_removal_keeps_hole_blocked(runner) -> bool:
	var sim = _defeat_world()
	var sites: Array = sim._buildings.values().filter(func(b: Dictionary) -> bool: return b.has("hole_id"))
	runner.check(sites.size() == 2, "NI6 fixture has two hole and site pairs")
	for site: Dictionary in sites:
		var builds: int = sim.navigation_builds() + sim.navigation_local_updates()
		sim.remove_object(site.id)
		var rebuilt = Simulation.new(sim._union_cells(), Vector2i(48, 48))
		runner.check(sim.snapshot().map == rebuilt.snapshot().map and sim.navigation_builds() + sim.navigation_local_updates() == builds, "NI6 the hole still blocks after its site goes (%s)" % site.kind)
	return true

func _rect(origin: Vector2i, extent: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(extent.y):
		for x in range(extent.x): cells.append(origin + Vector2i(x, y))
	return cells

func _with(cells: Array[Vector2i], more: Array[Vector2i]) -> Array[Vector2i]:
	return cells + more

func _twin_equal(a, b, size: Vector2i) -> bool:
	if a.snapshot() != b.snapshot() or a._blocked != b._blocked: return false
	for y in range(size.y):
		for x in range(size.x):
			var point := Vector2(x + 0.5, y + 0.5)
			if a.component_at(point) != b.component_at(point) or a.clearance_squared(x, y) != b.clearance_squared(x, y): return false
	return a._component_cells == b._component_cells

func _same_as_rebuild(nav, cells: Array[Vector2i], size: Vector2i, rng: RandomNumberGenerator) -> bool:
	var fresh = Navigation.new(cells, size)
	if nav.snapshot() != fresh.snapshot(): return false
	var open: Array[Vector2] = []
	for y in range(size.y):
		for x in range(size.x):
			var point := Vector2(x + 0.5, y + 0.5)
			if nav.clearance_squared(x, y) != fresh.clearance_squared(x, y): return false
			if nav.cells_in_component(nav.component_at(point)) != fresh.cells_in_component(fresh.component_at(point)): return false
			if nav.is_walkable(point): open.append(point)
	if open.is_empty(): return true
	for i in range(10):
		var from: Vector2 = open[rng.randi_range(0, open.size() - 1)]
		var to: Vector2 = open[rng.randi_range(0, open.size() - 1)]
		if nav.route(from, to) != fresh.route(from, to): return false
		var x0: int = rng.randi_range(-1, size.x - 1)
		var y0: int = rng.randi_range(-1, size.y - 1)
		var x1: int = rng.randi_range(x0, size.x)
		var y1: int = rng.randi_range(y0, size.y)
		if nav.rect_open(x0, y0, x1, y1) != _rect_open_by_cells(nav, x0, y0, x1, y1): return false
	return true

func _rect_open_by_cells(nav, x0: int, y0: int, x1: int, y1: int) -> bool:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if not nav.is_cell_open(x, y): return false
	return true

func test_rect_open_across_words(runner) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var size := Vector2i(130, 4)
	var blocked: Array[Vector2i] = [Vector2i(0, 0), Vector2i(63, 1), Vector2i(64, 2), Vector2i(127, 3), Vector2i(129, 0)]
	var nav = Navigation.new(blocked, size)
	var wrong: int = 0
	for i in range(2000):
		var x0: int = rng.randi_range(0, size.x - 1)
		var y0: int = rng.randi_range(0, size.y - 1)
		var x1: int = rng.randi_range(x0, size.x - 1)
		var y1: int = rng.randi_range(y0, size.y - 1)
		if nav.rect_open(x0, y0, x1, y1) != _rect_open_by_cells(nav, x0, y0, x1, y1): wrong += 1
	runner.check(wrong == 0, "NI5 rect_open agrees with a cell scan across 64-cell words (%d wrong)" % wrong)
	return true

func test_pinch_build_falls_back(runner) -> bool:
	var sim = Fixture.make_world()
	var wall: Array[Vector2i] = []
	for y in range(32):
		if y != 4 and y != 5: wall.append(Vector2i(10, y))
	sim.replace_blocked_cells(wall)
	var before: int = sim.navigation_builds()
	var result: Dictionary = Fixture.send(sim, {"type":"build","builder_id":1,"building_kind":"usa_power_plant","origin":[10,4]})
	runner.check(sim.navigation_builds() == before + 1, "NI2 the gap-closing build does one full build at issue")
	sim.step()
	runner.check(result == {"ok": true, "error": ""}, "NI2 command result as before the change")
	runner.check(sim.snapshot().buildings[0].approach == [9.5, 4.5], "NI2 approach as before the change")
	return true

func test_death_updates_locally(runner) -> bool:
	var sim = Fixture.make_world()
	runner.check(Fixture.send(sim, {"type":"build","builder_id":1,"building_kind":"usa_power_plant","origin":[8,4]}).ok, "NI3 build accepted")
	sim.step()
	var id: int = sim.snapshot().buildings[0].id
	var builds: int = sim.navigation_builds()
	var local: int = sim.navigation_local_updates()
	sim._remove_building(id)
	runner.check(sim.navigation_builds() == builds and sim.navigation_local_updates() == local + 1, "NI3 removal updates in place")
	var rebuilt = Simulation.new(sim._union_cells(), Vector2i(32, 32))
	runner.check(sim.snapshot().map == rebuilt.snapshot().map, "NI3 map equals a rebuilt simulation's")
	return true

func test_map_lists_shared_read_only(runner) -> bool:
	var sim = Fixture.make_world()
	var a: Dictionary = sim.snapshot()
	var b: Dictionary = sim.snapshot()
	runner.check(is_same(a.map.blocked_cells, b.map.blocked_cells) and is_same(a.terrain_cells, b.terrain_cells), "SM1 map lists are shared between snapshots")
	runner.check(a.map.blocked_cells.is_read_only() and a.terrain_cells.is_read_only(), "SM1 map lists are read-only")
	runner.check(Fixture.send(sim, {"type":"build","builder_id":1,"building_kind":"usa_power_plant","origin":[8,4]}).ok, "SM1 build accepted")
	sim.step()
	var rebuilt = Simulation.new(sim._union_cells(), Vector2i(32, 32))
	runner.check(sim.snapshot().map == rebuilt.snapshot().map, "SM1 map after placement equals a rebuilt simulation's")
	var wall: Array[Vector2i] = [Vector2i(20, 20)]
	runner.check(sim.replace_blocked_cells(wall).ok and sim.snapshot().terrain_cells == [[20, 20]], "SM1 terrain cache follows replace_blocked_cells")
	return true
