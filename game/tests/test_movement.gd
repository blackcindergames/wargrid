@warning_ignore_start("untyped_declaration")
extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const Economy = preload("res://tests/economy_fixture.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")

func cases() -> Array[Callable]:
	var wrapped: Array[Callable] = []
	for test: Callable in [test_distance, test_short_zero, test_replacement, test_retarget, test_obstacle, test_blocked, test_invalid, test_replay, test_far_coordinates, test_route_shared_read_only, test_blocked_target_own_building, test_blocked_target_enemy_building_attack_move, test_blocked_target_no_free_cell, test_blocked_target_same_tick_build, test_blocked_target_air_skips, test_blocked_target_pocket, test_blocked_target_sealed, test_blocked_target_thin_wall, test_blocked_target_nearest_the_units, test_blocked_target_largest_group, test_blocked_target_later_sorted_build, test_blocked_target_judged_by_the_commandable_units]:
		wrapped.append(func(runner: Variant) -> bool: return Economy.run_legacy_speed(runner, test))
	return wrapped

func order(sim, target: Vector2, sequence: int = 0, tick: int = -1) -> Dictionary:
	return sim.issue_command({"tick": sim.snapshot().tick if tick < 0 else tick, "player": 1,
		"sequence": sequence, "type": "move", "entity_ids": [1], "target": [target.x, target.y]})

func entity(sim) -> Dictionary:
	return sim.snapshot().entities[0]

func position(sim) -> Vector2:
	var point: Array = entity(sim).position
	return Vector2(point[0], point[1])

func advance(sim, ticks: int) -> void:
	for i in range(ticks):
		sim.step()

func arrived(runner, sim, target: Vector2, label: String) -> void:
	runner.check(position(sim) == target, label + " exact target")
	var unit: Dictionary = entity(sim)
	runner.check(unit.get("status") == "arrived" and unit.order == null and unit.get("route") == [], label + " finished state")

func test_distance(runner) -> bool:
	var sim = Simulation.new()
	sim._entities[sim.spawn(1, Vector2(1.5, 1.5))].combat = null
	runner.check(entity(sim).get("status") == "idle", "M1 idle")
	runner.check(order(sim, Vector2(4.5, 1.5)).ok, "M1 accepted")
	advance(sim, 3)
	runner.check(position(sim).distance_to(Vector2(1.5 + 4.0 / 90.0, 1.5)) <= 1e-5, "M1 first budget")
	runner.check(entity(sim).get("status") == "moving", "M1 moving")
	advance(sim, 9)
	runner.check(position(sim).distance_to(Vector2(2.5 - 1.0 / 15.0, 1.5)) <= 1e-5, "M1 ten budgets (2 ramp ticks lose 1/15)")
	advance(sim, 22)
	arrived(runner, sim, Vector2(4.5, 1.5), "M1 arrival 32")
	var before: Dictionary = entity(sim)
	advance(sim, 30)
	runner.check(entity(sim) == before, "M1 arrival persists")
	return true

func test_short_zero(runner) -> bool:
	for target in [Vector2(1.55, 1.5), Vector2(1.5, 1.5)]:
		var sim = Simulation.new()
		sim.spawn(1, Vector2(1.5, 1.5))
		runner.check(order(sim, target).ok, "M2 accepted")
		advance(sim, 5)
		arrived(runner, sim, target, "M2 short/zero")
	return true

func test_replacement(runner) -> bool:
	var sim = Simulation.new()
	sim.spawn(1, Vector2(1.5, 1.5))
	runner.check(order(sim, Vector2(4.5, 1.5)).ok, "M3 first")
	runner.check(order(sim, Vector2(1.5, 4.5), 1).ok, "M3 second")
	advance(sim, 3)
	runner.check(position(sim).distance_to(Vector2(1.5, 1.5 + 0.8 / 30.0)) <= 1e-5, "M3 final order first ramp step")
	return true

func test_retarget(runner) -> bool:
	var sim = Simulation.new()
	sim.spawn(1, Vector2(1.5, 1.5))
	order(sim, Vector2(4.5, 1.5))
	advance(sim, 3)
	var before := position(sim)
	runner.check(order(sim, Vector2(1.5, 4.5), 1).ok, "M4 retarget accepted")
	runner.check(position(sim) == before, "M4 submission does not teleport")
	for i in range(100):
		sim.snapshot()
		runner.check(position(sim) == before, "M4 snapshot does not move")
		sim.step()
		var after := position(sim)
		runner.check(before.distance_to(after) <= 0.1 + 1e-5, "M4 bounded travel")
		before = after
	arrived(runner, sim, Vector2(1.5, 4.5), "M4 arrival")
	return true

func test_obstacle(runner) -> bool:
	var solids: Array[Vector2i] = [Vector2i(2, 1)]
	var sim = Simulation.new(solids)
	var nav = Navigation.new(solids)
	sim.spawn(1, Vector2(1.5, 1.5))
	runner.check(order(sim, Vector2(3.5, 1.5)).ok, "M5 accepted")
	for i in range(75):
		var before := position(sim)
		sim.step()
		var after := position(sim)
		runner.check(before.distance_to(after) <= 0.1 + 1e-5, "M5 budget")
		for sample in range(11):
			runner.check(nav.is_walkable(before.lerp(after, sample / 10.0)), "M5 sampled segment walkable")
	arrived(runner, sim, Vector2(3.5, 1.5), "M5 arrival 75")
	return true

func test_blocked(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in range(16):
		wall.append(Vector2i(3, y))
	var sim = Simulation.new(wall)
	sim._entities[sim.spawn(1, Vector2(1.5, 1.5))].combat = null
	runner.check(order(sim, Vector2(5.5, 1.5)).ok, "M6 accepts unreachable walkable target")
	sim.step()
	var before: Dictionary = entity(sim)
	runner.check(before.position == [1.5, 1.5] and before.get("status") == "blocked" and before.order == null and before.get("route") == [], "M6 blocked and cleared")
	advance(sim, 300)
	runner.check(entity(sim) == before, "M6 persistent blocked")
	runner.check(order(sim, Vector2(1.5, 2.5), 1).ok, "M6 recovery order")
	advance(sim, 24)
	arrived(runner, sim, Vector2(1.5, 2.5), "M6 recovery")
	return true

func test_invalid(runner) -> bool:
	var sim = Simulation.new([Vector2i(2, 2)])
	for point in [Vector2(-0.01, 0), Vector2(16, 0), Vector2(2.5, 2.5)]:
		var before: Dictionary = sim.snapshot()
		runner.check(sim.spawn(1, point) == -1 and sim.snapshot() == before, "M7 invalid spawn no ID")
	runner.check(sim.spawn(1, Vector2(1.5, 1.5)) == 1, "M7 first valid ID")
	order(sim, Vector2(4.5, 1.5))
	advance(sim, 3)
	for target in [Vector2(16, 0), Vector2(-0.01, 0)]:
		var before: Dictionary = sim.snapshot()
		runner.check(not order(sim, target, 1).ok, "M7 invalid target rejected")
		runner.check(sim.snapshot() == before, "M7 route and sequence unchanged")
	advance(sim, 30)
	arrived(runner, sim, Vector2(4.5, 1.5), "M7 original continues")
	return true

func replay(batch: int, reads: bool = false):
	var sim = Simulation.new([Vector2i(2, 1)])
	sim.spawn(1, Vector2(1.5, 1.5))
	order(sim, Vector2(3.5, 1.5))
	order(sim, Vector2(1.5, 5.5), 1, 17)
	order(sim, Vector2(4.5, 4.5), 2, 68)
	@warning_ignore("integer_division")
	for group in range(300 / batch):
		for tick in range(batch):
			if reads:
				var state: Dictionary = sim.snapshot().duplicate(true)
				if not state.map.blocked_cells.is_empty():
					state.map.blocked_cells[0][0] = 9
				state.map.size[0] = 9
				if not state.entities[0].route.is_empty():
					state.entities[0].route[0][0] = 99
				state.entities[0].route.clear()
			sim.step()
	return sim

func test_replay(runner) -> bool:
	var expected: Dictionary = replay(1).snapshot()
	for batch in [1, 3, 10]:
		runner.check(replay(batch, true).snapshot() == expected, "M8 exact replay batch " + str(batch))
	arrived(runner, replay(10), Vector2(4.5, 4.5), "M8 final")
	return true

func test_far_coordinates(runner) -> bool:
	var sim = Simulation.new([], Vector2i(64, 64))
	sim.spawn(1, Vector2(51.5, 48.5))
	order(sim, Vector2(54.5, 48.5))
	advance(sim, 12)
	runner.check(absf(entity(sim).position[0] - (52.5 - 1.0 / 15.0)) <= 1e-5, "M9 far coordinate ten-tick distance")
	advance(sim, 22)
	arrived(runner, sim, Vector2(54.5, 48.5), "M9 far coordinate arrival")
	return true

func test_route_shared_read_only(runner) -> bool:
	var sim = Simulation.new()
	sim.spawn(1, Vector2(0.5, 0.5))
	order(sim, Vector2(12.5, 9.5))
	for i in range(5): sim.step()
	var first: Dictionary = sim.snapshot()
	var route: Array = first.entities[0].route
	runner.check(not route.is_empty() and route.is_read_only() and route[0].is_read_only(), "M-route snapshot route is read-only")
	runner.check(is_same(route, sim.snapshot().entities[0].route), "M-route snapshots share an unchanged route")
	var length: int = route.size()
	for i in range(30): sim.step()
	runner.check(first.entities[0].route.size() == length and first.entities[0].route == route, "M-route a held snapshot keeps its route while the unit advances")
	return true

# Terrain and building footprints only, read from the snapshot.
func _walkable(sim, point: Vector2) -> bool:
	var cell := Vector2i(point.floor())
	var state: Dictionary = sim.snapshot()
	if state.terrain_cells.any(func(pair: Array) -> bool: return pair[0] == cell.x and pair[1] == cell.y): return false
	return not state.buildings.any(func(building: Dictionary) -> bool:
		var size: Vector2i = Definitions.building(building.kind).footprint
		return cell.x >= building.origin[0] and cell.x < building.origin[0] + size.x and cell.y >= building.origin[1] and cell.y < building.origin[1] + size.y)

func _blocked_world(blocked: Array[Vector2i] = [], credits: int = 0) -> Array:
	var sim = Economy.reveal(Simulation.new(blocked, Vector2i(32, 32)))
	sim.add_player(1, credits)
	sim.add_player(2, 0)
	return [sim, sim.spawn(1, Vector2(1.5, 1.5), "usa_rifle_infantry")]

func test_blocked_target_own_building(runner) -> bool:
	var world: Array = _blocked_world()
	var sim = world[0]
	var power: int = Economy.add_completed(sim, 1, "usa_power_plant", Vector2i(10, 10))
	var result: Dictionary = Economy.send(sim, {"type": "move", "entity_ids": [world[1]], "target": [10.5, 10.5]})
	runner.check(result.ok, "BT1 move onto an own building's cell is accepted: " + result.error)
	Economy.steps(sim, 600)
	var unit: Dictionary = Economy.object(sim, world[1])
	var spot := Vector2(unit.position[0], unit.position[1])
	runner.check(spot == Vector2(10.5, 9.5), "BT1 the unit stops on the nearest free cell, got " + str(spot))
	runner.check(_walkable(sim, spot) and Economy.object(sim, power).has("origin"), "BT1 it stands beside the building, not in it")
	return true

func test_blocked_target_enemy_building_attack_move(runner) -> bool:
	var world: Array = _blocked_world()
	var sim = world[0]
	var plant: int = Economy.add_completed(sim, 2, "usa_power_plant", Vector2i(10, 10))
	var result: Dictionary = Economy.send(sim, {"type": "attack_move", "entity_ids": [world[1]], "target": [11.5, 11.5]})
	runner.check(result.ok, "BT2 attack_move onto an enemy building's cell is accepted: " + result.error)
	Economy.steps(sim, 600)
	var unit: Dictionary = Economy.object(sim, world[1])
	runner.check(unit.position != [1.5, 1.5], "BT2 the unit set off")
	runner.check(Economy.object(sim, plant).hp < Economy.object(sim, plant).max_hp, "BT2 it reached the building and hit it")
	return true

func test_blocked_target_no_free_cell(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in range(6, 27):
		for x in range(6, 27):
			wall.append(Vector2i(x, y))
	var world: Array = _blocked_world(wall)
	var sim = world[0]
	var result: Dictionary = Economy.send(sim, {"type": "move", "entity_ids": [world[1]], "target": [16.5, 16.5]})
	runner.check(not result.ok and result.error == "Target must be walkable and within map", "BT3 no free cell within 10: refused with today's text, got " + result.error)
	result = Economy.send(sim, {"type": "attack_move", "entity_ids": [world[1]], "target": [16.5, 16.5]})
	runner.check(not result.ok and result.error == "Target must be walkable and within map", "BT3 attack_move refused the same way")
	var edge: Array[Vector2i] = wall.filter(func(cell: Vector2i) -> bool: return cell != Vector2i(26, 16))
	var open: Array = _blocked_world(edge)
	result = Economy.send(open[0], {"type": "move", "entity_ids": [open[1]], "target": [16.5, 16.5]})
	runner.check(result.ok, "BT3 a free cell exactly 10 cells away is enough: " + result.error)
	var off: Array = _blocked_world()
	result = Economy.send(off[0], {"type": "move", "entity_ids": [off[1]], "target": [40.5, 4.5]})
	runner.check(not result.ok and result.error == "Target outside map", "BT3 off the map stays refused")
	return true

func test_blocked_target_same_tick_build(runner) -> bool:
	var world: Array = _blocked_world([], 10000)
	var sim = world[0]
	var builder: int = sim.spawn(1, Vector2(4.5, 4.5), "usa_builder")
	var tick: int = sim.snapshot().tick
	runner.check(Economy.send(sim, {"tick": tick, "type": "build", "builder_id": builder, "building_kind": "usa_power_plant", "origin": [10, 10]}).ok, "BT4 build accepted")
	var result: Dictionary = Economy.send(sim, {"tick": tick, "type": "move", "entity_ids": [world[1]], "target": [10.5, 10.5]})
	runner.check(result.ok, "BT4 move onto the cell about to be built is accepted at send")
	Economy.steps(sim, 2)
	runner.check(not _walkable(sim, Vector2(10.5, 10.5)), "BT4 premise: the build took the cell first")
	var destination: Variant = Economy.object(sim, world[1]).destination
	runner.check(destination != null and _walkable(sim, Vector2(destination[0], destination[1])) and Vector2(destination[0], destination[1]).distance_to(Vector2(10.5, 10.5)) < 3.0, "BT4 the move snapped to a free cell beside it, got " + str(destination) + " builder " + str(Economy.object(sim, builder).destination))
	return true

func test_blocked_target_air_skips(runner) -> bool:
	var world: Array = _blocked_world()
	var sim = world[0]
	Economy.add_completed(sim, 1, "usa_power_plant", Vector2i(10, 10))
	var air: int = sim.spawn(1, Vector2(1.5, 3.5), "usa_collector")
	var result: Dictionary = Economy.send(sim, {"type": "move", "entity_ids": [air], "target": [10.5, 10.5]})
	runner.check(result.ok, "BT5 air unit move onto a building is accepted as before: " + result.error)
	Economy.steps(sim, 900)
	var unit: Dictionary = Economy.object(sim, air)
	runner.check(unit.position == [10.5, 10.5], "BT5 an air unit keeps the exact target, got " + str(unit.position))
	return true

func _spawn_at(sim, x: float, y: float) -> int:
	return sim.spawn(1, Vector2(x, y), "usa_rifle_infantry")

func _wall(x: int, size: int = 32) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(size): cells.append(Vector2i(x, y))
	return cells

func test_blocked_target_pocket(runner) -> bool:
	var world: Array = _blocked_world([Vector2i(9, 9), Vector2i(11, 9), Vector2i(10, 8), Vector2i(10, 10)])
	var sim = world[0]
	runner.check(sim._navigation.component_at(Vector2(10.5, 9.5)) != sim._navigation.component_at(Vector2(1.5, 1.5)), "BT6 premise: (10,9) is a sealed pocket")
	var result: Dictionary = Economy.send(sim, {"type": "move", "entity_ids": [world[1]], "target": [10.5, 10.5]})
	runner.check(result.ok, "BT6 move accepted: " + result.error)
	Economy.steps(sim, 600)
	var unit: Dictionary = Economy.object(sim, world[1])
	runner.check(unit.position == [9.5, 10.5] and unit.status == "arrived", "BT6 the unit reaches a cell outside the pocket, got " + str(unit.position))
	return true

func test_blocked_target_sealed(runner) -> bool:
	var ring: Array[Vector2i] = []
	for y in range(6, 27):
		for x in range(6, 27):
			if x < 14 or x > 18 or y < 14 or y > 18 or (x == 16 and y == 16): ring.append(Vector2i(x, y))
	var world: Array = _blocked_world(ring)
	var sim = world[0]
	var before: Dictionary = sim.snapshot()
	var result: Dictionary = Economy.send(sim, {"type": "move", "entity_ids": [world[1]], "target": [16.5, 16.5]})
	runner.check(not result.ok and result.error == "Target must be walkable and within map", "BT7 only unreachable free cells within 10: refused, got " + result.error)
	runner.check(sim.snapshot() == before, "BT7 refusal changes nothing")
	return true

func test_blocked_target_thin_wall(runner) -> bool:
	var sim = Economy.reveal(Simulation.new(_wall(10), Vector2i(32, 32)))
	sim.add_player(1, 0)
	var unit: int = _spawn_at(sim, 20.5, 16.5)
	runner.check(Economy.send(sim, {"type": "move", "entity_ids": [unit], "target": [10.5, 16.5]}).ok, "BT8 move onto the wall accepted")
	Economy.steps(sim, 600)
	runner.check(Economy.object(sim, unit).position == [11.5, 16.5], "BT8 the unit's side of the wall, got " + str(Economy.object(sim, unit).position))
	return true

func test_blocked_target_nearest_the_units(runner) -> bool:
	var sim = Economy.reveal(Simulation.new([Vector2i(10, 16)], Vector2i(32, 32)))
	sim.add_player(1, 0)
	var unit: int = _spawn_at(sim, 20.5, 16.5)
	runner.check(Economy.send(sim, {"type": "move", "entity_ids": [unit], "target": [10.5, 16.5]}).ok, "BT9 move accepted")
	Economy.steps(sim, 600)
	runner.check(Economy.object(sim, unit).position == [11.5, 16.5], "BT9 equally near cells: the one nearest the unit, got " + str(Economy.object(sim, unit).position))
	return true

func test_blocked_target_largest_group(runner) -> bool:
	var sim = Economy.reveal(Simulation.new(_wall(10), Vector2i(32, 32)))
	sim.add_player(1, 0)
	var lone: int = _spawn_at(sim, 1.5, 16.5)
	var right: Array = [_spawn_at(sim, 20.5, 14.5), _spawn_at(sim, 20.5, 18.5)]
	runner.check(Economy.send(sim, {"type": "move", "entity_ids": [lone, right[0], right[1]], "target": [10.5, 16.5]}).ok, "BT10 move accepted")
	Economy.steps(sim, 900)
	runner.check(Economy.object(sim, right[0]).position[0] < 14.0 and Economy.object(sim, right[1]).position[0] < 14.0, "BT10 the two units' side gets the order")
	var tied = Economy.reveal(Simulation.new(_wall(10), Vector2i(32, 32)))
	tied.add_player(1, 0)
	var first: int = _spawn_at(tied, 20.5, 16.5)
	var second: int = _spawn_at(tied, 1.5, 16.5)
	runner.check(Economy.send(tied, {"type": "move", "entity_ids": [second, first], "target": [10.5, 16.5]}).ok, "BT10 tied move accepted")
	Economy.steps(tied, 900)
	runner.check(Economy.object(tied, first).position == [11.5, 16.5], "BT10 a tie goes to the side of the lowest unit id, got " + str(Economy.object(tied, first).position))
	return true

func test_blocked_target_later_sorted_build(runner) -> bool:
	var sim = Economy.reveal(Simulation.new([], Vector2i(32, 32)))
	sim.add_player(1, 0)
	sim.add_player(2, 10000)
	var unit: int = _spawn_at(sim, 1.5, 1.5)
	var builder: int = sim.spawn(2, Vector2(4.5, 4.5), "usa_builder")
	Economy.add_completed(sim, 1, "usa_power_plant", Vector2i(10, 10))
	var tick: int = sim.snapshot().tick
	runner.check(Economy.send(sim, {"tick": tick, "type": "move", "entity_ids": [unit], "target": [10.5, 10.5]}).ok, "BT11 move accepted")
	runner.check(Economy.send(sim, {"tick": tick, "player": 2, "type": "build", "builder_id": builder, "building_kind": "usa_power_plant", "origin": [10, 8]}).ok, "BT11 later build accepted")
	Economy.steps(sim, 2)
	runner.check(not _walkable(sim, Vector2(10.5, 9.5)), "BT11 premise: the build covers the nearest cell")
	var destination: Variant = Economy.object(sim, unit).destination
	runner.check(destination != null and _walkable(sim, Vector2(destination[0], destination[1])), "BT11 the unit gets a free cell, got " + str(destination))
	return true

func test_blocked_target_judged_by_the_commandable_units(runner) -> bool:
	var sim = Economy.reveal(Simulation.new([Vector2i(10, 16)], Vector2i(32, 32)))
	sim.add_player(1, 0)
	var hub: int = Economy.add_completed(sim, 1, "frc_defence", Vector2i(20, 20))
	var inside: int = _spawn_at(sim, 18.5, 20.5)
	Economy.load_unit(runner, sim, inside, hub)
	var air: int = sim.spawn(1, Vector2(1.5, 3.5), "usa_collector")
	var target: Array = [10.5, 16.5]
	var mixed: Dictionary = {"type": "move", "entity_ids": [air, inside], "target": target, "tick": sim.tick(), "player": 1, "sequence": sim.last_sequence(1) + 1}
	runner.check(Economy.object(sim, inside).has("container_id") and sim.check_command(mixed) == "", "BT12 an air unit and a Tunnel Hub passenger ordered onto a blocked cell: the passenger is not commanded, so the air unit keeps the exact target, got '%s'" % sim.check_command(mixed))
	var ring: Array[Vector2i] = [Vector2i(10, 16)]
	for x in range(22, 29):
		for y in range(22, 29):
			if x == 22 or x == 28 or y == 22 or y == 28: ring.append(Vector2i(x, y))
	var split = Economy.reveal(Simulation.new(ring, Vector2i(32, 32)))
	split.add_player(1, 0)
	var car: int = split.spawn(1, Vector2(25.5, 25.5), "frc_light_vehicle")
	var riders: Array = [split.spawn(1, Vector2(24.5, 25.5), "usa_rifle_infantry"), split.spawn(1, Vector2(26.5, 25.5), "usa_rifle_infantry")]
	for rider: int in riders: Economy.load_unit(runner, split, rider, car)
	var walker: int = _spawn_at(split, 1.5, 16.5)
	var command: Dictionary = {"type": "move", "entity_ids": [walker, riders[0], riders[1]], "target": target, "tick": split.tick(), "player": 1, "sequence": split.last_sequence(1) + 1}
	runner.check(Economy.object(split, riders[0]).has("container_id") and split.check_command(command) == "", "BT12 two passengers of a Pickup sealed in a pocket do not outvote the walker that gets the order, got '%s'" % split.check_command(command))
	return true
