@warning_ignore_start("untyped_declaration")
extends RefCounted

# Red tests for P22 (docs/superpowers/specs/2026-11-29-p22-fog-of-war.md, "Proposed interface"). The new API is reached
# only through has_method() + call() until it is built, so the suite parses and fails with the name of what is missing.

const Fixture = preload("res://tests/economy_fixture.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const SIZE := Vector2i(48, 48)
const PERSIST := 150
const SCOUT := "usa_builder"
const NOT_VISIBLE := "Target not visible"

func cases() -> Array[Callable]:
	return [test_static_data, test_initial_counters_and_team_sharing, test_grey_after_persist_ticks, test_returning_viewer_cancels_grey, test_disc_edge_update, test_ghost_recorded_with_hp, test_ghost_survives_death_and_drops_when_lit, test_visibility_three_outcomes, test_hidden_target_refused_at_send, test_bot_seat_gets_same_refusal, test_hidden_at_execute_refused, test_ghost_of_dead_building_becomes_move, test_attack_under_way_keeps_target, test_bot_state_filtered, test_view_state_filtered, test_same_commands_same_fog, test_grey_deadline_is_hashed]

func world() -> RefCounted:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 0, "human", 1)
	sim.add_player(2, 0, "human", 2)
	sim.add_player(3, 0, "ai", 3)
	return sim

func has_all(runner, sim, tag: String, names: Array) -> bool:
	var ok := true
	for name: String in names:
		if not sim.has_method(name):
			runner.check(false, "%s Simulation.%s is missing" % [tag, name])
			ok = false
	return ok

func takes_team_argument(runner, sim, tag: String, name: String) -> bool:
	for entry: Dictionary in sim.get_method_list():
		if entry.name == name and entry.args.size() >= 1: return true
	runner.check(false, "%s Simulation.%s takes no player/team argument yet" % [tag, name])
	return false

func sight_of(runner, tag: String, kind: String) -> float:
	var definitions: Variant = CombatDefinitions
	if not definitions.has_method("sight"):
		runner.check(false, "%s CombatDefinitions.sight(kind) is missing" % tag)
		return -1.0
	return definitions.call("sight", kind)

func grid(sim, team: int) -> PackedInt32Array:
	return sim.call("fog_grid", team)

func cell_value(sim, team: int, cell: Vector2i) -> int:
	return grid(sim, team)[cell.y * SIZE.x + cell.x]

func disc(center: Vector2i, sight: float) -> Dictionary:
	var radius: int = ceili(sight)
	var cells: Dictionary = {}
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cell := Vector2i(center.x + dx, center.y + dy)
			if dx * dx + dy * dy <= radius * radius + radius and cell.x >= 0 and cell.y >= 0 and cell.x < SIZE.x and cell.y < SIZE.y:
				cells[cell] = true
	return cells

func stepped(sim, count: int) -> void:
	for index in range(count): sim.step()

func visibility(sim, player: int, id: int) -> String:
	return str(sim.call("visibility", player, id))

func ghost_ids(sim, team: int) -> Array:
	var ids: Array = []
	for row: Dictionary in sim.call("ghosts", team): ids.append(row.id)
	return ids

func cell_of(origin: Variant) -> Vector2i:
	return origin if origin is Vector2i else Vector2i(origin[0], origin[1])

func send_at(sim, player: int, payload: Dictionary) -> Dictionary:
	payload.player = player
	return Fixture.send(sim, payload)

# A team-1 scout sees a team-2 building, leaves at once, and the cells grey; the building is then a ghost.
func ghost_world(runner, tag: String) -> Dictionary:
	var sim = world()
	if not has_all(runner, sim, tag, ["fog_grid", "visibility", "ghosts"]): return {}
	var building: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 10))
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 3)
	var hp: int = Fixture.object(sim, building).hp
	sim.remove_object(scout)
	stepped(sim, PERSIST)
	runner.check(visibility(sim, 1, building) == "visible", "%s the building stays visible while the grey timer runs (150 steps after the viewer left)" % tag)
	sim.step()
	runner.check(visibility(sim, 1, building) == "ghost", "%s the building is a ghost on the step the cells grey, got %s" % [tag, visibility(sim, 1, building)])
	return {"sim": sim, "building": building, "hp": hp}

func test_static_data(runner) -> bool:
	var sim = world()
	var simulation: Variant = Simulation
	runner.check(simulation.get_script_constant_map().get("FOG_PERSIST_TICKS", -1) == PERSIST, "FOG1 Simulation.FOG_PERSIST_TICKS is 150 (5 s at 30 ticks/s)")
	for kind in ["usa_tank", "usa_light_vehicle", "usa_rifle_infantry", SCOUT, "usa_collector", "usa_barracks", "usa_command_center", "usa_defence"]:
		var sight: float = sight_of(runner, "FOG1", kind)
		if sight < 0.0: return true
		runner.check(sight > 0.0 and sight >= CombatDefinitions.vision(kind), "FOG1 sight(%s) is positive and at least its acquire range %.1f, got %.1f" % [kind, CombatDefinitions.vision(kind), sight])
	has_all(runner, sim, "FOG1", ["fog_grid", "visibility", "ghosts"])
	return true

func test_initial_counters_and_team_sharing(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG2", ["fog_grid"]): return true
	sim.add_player(4, 0, "human", 1)
	var first: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	var second: int = sim.spawn(4, Vector2(10.5, 10.5), SCOUT)
	runner.check(first > 0 and second > 0, "FOG2 fixture spawns two scouts for one team")
	var before: PackedInt32Array = grid(sim, 1)
	runner.check(before.size() == SIZE.x * SIZE.y and before.count(1) == before.size(), "FOG2 before the first step every cell reads 1 (seen before), size %d count(1)=%d" % [before.size(), before.count(1)])
	sim.step()
	var sight: float = sight_of(runner, "FOG2", SCOUT)
	if sight < 0.0: return true
	var lit: Dictionary = disc(Vector2i(10, 10), sight)
	var wrong: int = 0
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			var expected: int = 4 if lit.has(Vector2i(x, y)) else 1
			if cell_value(sim, 1, Vector2i(x, y)) != expected: wrong += 1
	runner.check(wrong == 0, "FOG2 two viewers of one team read 2 + 2 = 4 in the disc and 1 outside; %d cells differ" % wrong)
	runner.check(grid(sim, 2).count(1) == SIZE.x * SIZE.y, "FOG2 team 2 has no viewer, so its grid stays all 1 whatever team 1 sees")
	return true

func test_grey_after_persist_ticks(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG3", ["fog_grid"]): return true
	var sight: float = sight_of(runner, "FOG3", SCOUT)
	if sight < 0.0: return true
	var scout: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	stepped(sim, 2)
	var lit: Dictionary = disc(Vector2i(10, 10), sight)
	sim.remove_object(scout)
	sim.step()
	var after_leaving: PackedInt32Array = grid(sim, 1)
	runner.check(lit.keys().all(func(cell: Vector2i) -> bool: return after_leaving[cell.y * SIZE.x + cell.x] == 2), "FOG3 the step after the last viewer leaves, its whole disc reads 2 (lit, no viewer)")
	stepped(sim, PERSIST - 1)
	var held: PackedInt32Array = grid(sim, 1)
	runner.check(lit.keys().all(func(cell: Vector2i) -> bool: return held[cell.y * SIZE.x + cell.x] == 2), "FOG3 the disc still reads 2 on the %dth step after the viewer left" % PERSIST)
	sim.step()
	runner.check(grid(sim, 1).count(1) == SIZE.x * SIZE.y, "FOG3 on the next step (150 steps after the first one without a viewer) every cell reads 1 again, count(1)=%d" % grid(sim, 1).count(1))
	return true

func test_returning_viewer_cancels_grey(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG3", ["fog_grid"]): return true
	var scout: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	stepped(sim, 2)
	sim.remove_object(scout)
	stepped(sim, 100)
	sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	stepped(sim, 100)
	runner.check(cell_value(sim, 1, Vector2i(10, 10)) == 3, "FOG3 a viewer back before the deadline lights the cell again (2 + 1 = 3) and the old deadline does not grey it, got %d" % cell_value(sim, 1, Vector2i(10, 10)))
	return true

func test_disc_edge_update(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG4", ["fog_grid"]): return true
	var sight: float = sight_of(runner, "FOG4", SCOUT)
	if sight < 0.0: return true
	var scout: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	sim.step()
	var counter: Variant = sim.get("fog_cell_updates")
	if not counter is int:
		runner.check(false, "FOG4 Simulation.fog_cell_updates (counter cells the last step changed) is missing")
		return true
	runner.check(counter == disc(Vector2i(10, 10), sight).size(), "FOG4 a viewer that appears changes exactly its disc: %s vs %d" % [str(counter), disc(Vector2i(10, 10), sight).size()])
	runner.check(send_at(sim, 1, {"type": "move", "entity_ids": [scout], "target": [16.5, 10.5]}).ok, "FOG4 move accepted")
	var previous: PackedInt32Array = grid(sim, 1)
	var old_cell := Vector2i(10, 10)
	for index in range(300):
		sim.step()
		var position: Array = Fixture.object(sim, scout).position
		var cell := Vector2i(floori(position[0]), floori(position[1]))
		var now: PackedInt32Array = grid(sim, 1)
		var changed: int = 0
		for slot in range(now.size()):
			if now[slot] != previous[slot]: changed += 1
		if cell == old_cell:
			runner.check(sim.get("fog_cell_updates") == 0 and changed == 0, "FOG4 a step inside one cell changes no fog cell, changed %d updates %s" % [changed, str(sim.get("fog_cell_updates"))])
		else:
			var old_disc: Dictionary = disc(old_cell, sight)
			var new_disc: Dictionary = disc(cell, sight)
			var edge: int = 0
			for key: Vector2i in old_disc:
				if not new_disc.has(key): edge += 1
			for key: Vector2i in new_disc:
				if not old_disc.has(key): edge += 1
			runner.check(sim.get("fog_cell_updates") == edge and changed == edge, "FOG4 one cell of movement changes only the two discs' symmetric difference (%d cells): updates %s, changed %d" % [edge, str(sim.get("fog_cell_updates")), changed])
			return true
		previous = now
	runner.check(false, "FOG4 the scout never left its cell")
	return true

func test_ghost_recorded_with_hp(runner) -> bool:
	var state: Dictionary = ghost_world(runner, "FOG5")
	if state.is_empty(): return true
	var sim = state.sim
	var far: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(40, 40))
	sim.step()
	var rows: Array = state.sim.call("ghosts", 1)
	runner.check(rows.size() == 1 and rows[0].id == state.building, "FOG5 exactly the seen building is remembered, rows %s" % str(rows))
	if rows.size() == 1:
		runner.check(rows[0].kind == "usa_barracks" and rows[0].owner == 2 and cell_of(rows[0].origin) == Vector2i(30, 10) and rows[0].hp == state.hp and rows[0].completed == true, "FOG5 the ghost row records kind, owner, origin, hp and completed as last seen: %s (hp was %d)" % [str(rows[0]), state.hp])
		runner.check(rows[0].get("seen_tick", -1) > 0 and rows[0].get("seen_tick", -1) <= state.sim.tick(), "FOG5 the ghost row carries the tick it was last seen, got %s" % str(rows[0].get("seen_tick")))
	runner.check(visibility(sim, 1, far) == "hidden" and not ghost_ids(sim, 1).has(far), "FOG5 a building never seen is hidden and not remembered")
	runner.check(state.sim.call("ghosts", 2).is_empty(), "FOG5 team 2 remembers no enemy building")
	return true

func test_ghost_survives_death_and_drops_when_lit(runner) -> bool:
	var state: Dictionary = ghost_world(runner, "FOG5")
	if state.is_empty(): return true
	var sim = state.sim
	var tank: int = sim.spawn(3, Vector2(34.5, 10.5), "usa_tank")
	sim.step()
	runner.check(send_at(sim, 3, {"type": "attack", "entity_ids": [tank], "target_id": state.building}).ok, "FOG5 the attacker next to the building may target it")
	var damaged: bool = false
	for index in range(600):
		sim.step()
		if Fixture.object(sim, state.building).get("hp", state.hp) < state.hp:
			damaged = true
			break
	runner.check(damaged, "FOG5 the fixture damages the building out of team 1's sight")
	var rows: Array = sim.call("ghosts", 1)
	runner.check(rows.size() == 1 and rows[0].hp == state.hp, "FOG5 the ghost keeps its recorded hp %d while the real building is damaged, rows %s" % [state.hp, str(rows)])
	sim.remove_object(state.building)
	sim.step()
	runner.check(ghost_ids(sim, 1) == [state.building] and visibility(sim, 1, state.building) == "ghost", "FOG5 the ghost outlives the destroyed building")
	sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 2)
	runner.check(ghost_ids(sim, 1).is_empty() and visibility(sim, 1, state.building) == "hidden", "FOG5 lighting a footprint cell drops the ghost of a destroyed building; it is hidden afterwards")
	return true

func test_visibility_three_outcomes(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG6", ["visibility", "fog_grid"]): return true
	sim.add_player(4, 0, "human", 1)
	var own: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	var ally: int = sim.spawn(4, Vector2(40.5, 40.5), SCOUT)
	var near: int = sim.spawn(2, Vector2(11.5, 10.5), SCOUT)
	var far: int = sim.spawn(2, Vector2(25.5, 25.5), SCOUT)
	stepped(sim, 2)
	runner.check(visibility(sim, 1, own) == "visible" and visibility(sim, 1, ally) == "visible", "FOG6 own and allied units are always visible")
	runner.check(visibility(sim, 1, near) == "visible", "FOG6 an enemy unit in the disc is visible, got %s" % visibility(sim, 1, near))
	runner.check(visibility(sim, 1, far) == "hidden", "FOG6 an enemy unit outside every disc is hidden, got %s" % visibility(sim, 1, far))
	runner.check(visibility(sim, 1, 99999) == "hidden", "FOG6 an id that does not exist is hidden, like a hidden one")
	sim.remove_object(own)
	stepped(sim, PERSIST)
	runner.check(visibility(sim, 1, near) == "visible", "FOG6 an enemy unit in the trail is still visible while the 150 steps run (design Q3 a)")
	sim.step()
	runner.check(visibility(sim, 1, near) == "hidden", "FOG6 an enemy unit is hidden once the trail cells grey, got %s" % visibility(sim, 1, near))
	return true

func test_hidden_target_refused_at_send(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG8", ["visibility"]): return true
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var hidden: int = sim.spawn(2, Vector2(40.5, 40.5), SCOUT)
	var visible: int = sim.spawn(2, Vector2(12.5, 10.5), SCOUT)
	stepped(sim, 2)
	var command := {"tick": sim.tick(), "player": 1, "sequence": 0, "type": "attack", "entity_ids": [tank], "target_id": hidden}
	runner.check(sim.check_command(command) == NOT_VISIBLE, "FOG8 check_command refuses a hidden target with '%s', got '%s'" % [NOT_VISIBLE, sim.check_command(command)])
	var result: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [tank], "target_id": hidden})
	runner.check(not result.ok and result.error == NOT_VISIBLE, "FOG8 issue_command refuses a hidden target with '%s', got %s" % [NOT_VISIBLE, str(result)])
	command.target_id = 99999
	runner.check(sim.check_command(command) == NOT_VISIBLE, "FOG8 an id that does not exist gets the same refusal, got '%s'" % sim.check_command(command))
	command.target_id = visible
	runner.check(sim.check_command(command).is_empty(), "FOG8 a visible target is accepted, got '%s'" % sim.check_command(command))
	var defence: int = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(20, 20))
	var battery := {"tick": sim.tick(), "player": 1, "sequence": 0, "type": "defence_attack", "building_id": defence, "target_id": hidden}
	runner.check(sim.check_command(battery) == NOT_VISIBLE, "FOG8 defence_attack on a hidden target is refused with '%s', got '%s'" % [NOT_VISIBLE, sim.check_command(battery)])
	return true

func test_bot_seat_gets_same_refusal(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG9", ["visibility"]): return true
	var tank: int = sim.spawn(3, Vector2(10.5, 10.5), "usa_tank")
	var hidden: int = sim.spawn(1, Vector2(40.5, 40.5), SCOUT)
	var visible: int = sim.spawn(1, Vector2(12.5, 10.5), SCOUT)
	stepped(sim, 2)
	var command := {"tick": sim.tick(), "player": 3, "sequence": 0, "type": "attack", "entity_ids": [tank], "target_id": hidden}
	runner.check(sim.check_command(command) == NOT_VISIBLE, "FOG9 a bot seat (controller ai) is refused a hidden target like a human, got '%s'" % sim.check_command(command))
	command.target_id = visible
	runner.check(sim.check_command(command).is_empty(), "FOG9 the bot seat may attack what its team sees, got '%s'" % sim.check_command(command))
	return true

func test_hidden_at_execute_refused(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG10", ["visibility"]): return true
	var tank: int = sim.spawn(1, Vector2(40.5, 40.5), "usa_tank")
	var watcher: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	var target: int = sim.spawn(2, Vector2(11.5, 10.5), SCOUT)
	stepped(sim, 2)
	runner.check(visibility(sim, 1, target) == "visible", "FOG10 fixture: the target is visible when the order is sent")
	var due: int = sim.tick() + PERSIST + 10
	var sent: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [tank], "target_id": target, "tick": due, "sequence": 0})
	runner.check(sent.ok, "FOG10 an order against a visible target is accepted at send, got %s" % str(sent))
	sim.remove_object(watcher)
	var row: Dictionary = {}
	for index in range(PERSIST + 20):
		sim.step()
		for outcome: Dictionary in sim.command_results():
			if outcome.player == 1 and outcome.sequence == 0: row = outcome.duplicate()
	runner.check(visibility(sim, 1, target) == "hidden", "FOG10 fixture: the target greyed before the order's tick")
	runner.check(not row.is_empty() and row.ok == false and row.error == NOT_VISIBLE, "FOG10 execute refuses a target that went hidden after send with '%s', got %s" % [NOT_VISIBLE, str(row)])
	return true

func test_ghost_of_dead_building_becomes_move(runner) -> bool:
	var state: Dictionary = ghost_world(runner, "FOG11")
	if state.is_empty(): return true
	var sim = state.sim
	var tank: int = sim.spawn(1, Vector2(20.5, 20.5), "usa_tank")
	sim.step()
	runner.check(sim.check_command({"tick": sim.tick(), "player": 1, "sequence": 5, "type": "attack", "entity_ids": [tank], "target_id": state.building}).is_empty(), "FOG11 an attack on a remembered building is accepted")
	sim.remove_object(state.building)
	sim.step()
	var start: Array = Fixture.object(sim, tank).position
	var sent: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [tank], "target_id": state.building})
	runner.check(sent.ok, "FOG11 an attack on the ghost of a destroyed building is still accepted, got %s" % str(sent))
	var rows: Array = []
	for index in range(90):
		sim.step()
		for outcome: Dictionary in sim.command_results(): rows.append(outcome.duplicate())
	var unit: Dictionary = Fixture.object(sim, tank)
	var centre := Vector2(31.0, 11.0)
	runner.check(not rows.is_empty() and rows.all(func(outcome: Dictionary) -> bool: return outcome.ok), "FOG11 the execute row stays ok, so the refusal does not tell the player the building died, got %s" % str(rows))
	runner.check(unit.combat.target_id == null and Vector2(unit.position[0], unit.position[1]).distance_to(centre) < Vector2(start[0], start[1]).distance_to(centre) - 1.0, "FOG11 the units move toward the ghost's footprint centre without a target, target %s, from %s to %s" % [str(unit.combat.target_id), str(start), str(unit.position)])
	return true

func test_attack_under_way_keeps_target(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG12", ["visibility"]): return true
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var runner_car: int = sim.spawn(2, Vector2(13.5, 10.5), "usa_light_vehicle")
	stepped(sim, 2)
	runner.check(send_at(sim, 1, {"type": "attack", "entity_ids": [tank], "target_id": runner_car}).ok, "FOG12 the tank may attack the visible scout car")
	runner.check(send_at(sim, 2, {"type": "move", "entity_ids": [runner_car], "target": [46.5, 10.5]}).ok, "FOG12 the scout car drives away")
	var kept_in_fog: int = 0
	var hidden_steps: int = 0
	for index in range(400):
		sim.step()
		if visibility(sim, 1, runner_car) == "hidden":
			hidden_steps += 1
			if Fixture.object(sim, tank).get("combat", {}).get("target_id", null) == runner_car: kept_in_fog += 1
	runner.check(hidden_steps > 0, "FOG12 fixture: the scout car drives out of sight")
	runner.check(hidden_steps > 0 and kept_in_fog > 0, "FOG12 an attack under way is not re-checked: the tank keeps its target on %d of %d steps in fog" % [kept_in_fog, hidden_steps])
	return true

func hidden_enemy_world() -> Dictionary:
	var sim = world()
	var building: int = Fixture.add_completed(sim, 1, "usa_barracks", Vector2i(30, 10))
	var scout: int = sim.spawn(3, Vector2(29.5, 11.5), SCOUT)
	var near: int = sim.spawn(1, Vector2(28.5, 11.5), SCOUT)
	var far: int = sim.spawn(1, Vector2(5.5, 40.5), SCOUT)
	var own: int = sim.spawn(3, Vector2(20.5, 40.5), SCOUT)
	stepped(sim, 3)
	return {"sim": sim, "building": building, "scout": scout, "near": near, "far": far, "own": own}

func test_bot_state_filtered(runner) -> bool:
	var state: Dictionary = hidden_enemy_world()
	var sim = state.sim
	if not has_all(runner, sim, "FOG13", ["fog_grid"]) or not takes_team_argument(runner, sim, "FOG13", "bot_state"): return true
	var full: Dictionary = sim.bot_state()
	runner.check(full.entities.any(func(row: Dictionary) -> bool: return row.id == state.far), "FOG13 bot_state() without a player stays unfiltered")
	var seen: Dictionary = sim.call("bot_state", 3)
	var ids: Array = seen.entities.map(func(row: Dictionary) -> int: return row.id)
	runner.check(ids.has(state.near) and ids.has(state.own) and not ids.has(state.far), "FOG13 bot_state(3) lists the visible enemy unit and its own, and leaves out the hidden enemy unit; ids %s" % str(ids))
	runner.check(seen.buildings.any(func(row: Dictionary) -> bool: return row.id == state.building), "FOG13 the enemy building the bot's team sees is listed")
	sim.remove_object(state.scout)
	sim.remove_object(state.own)
	stepped(sim, PERSIST + 1)
	var later: Dictionary = sim.call("bot_state", 3)
	var ghosts: Array = later.buildings.filter(func(row: Dictionary) -> bool: return row.id == state.building)
	runner.check(ghosts.size() == 1 and ghosts[0].get("ghost", false) == true, "FOG13 a remembered building appears in bot_state(3).buildings with ghost true, got %s" % str(ghosts))
	var never: int = Fixture.add_completed(sim, 1, "usa_barracks", Vector2i(2, 44))
	sim.step()
	runner.check(not sim.call("bot_state", 3).buildings.any(func(row: Dictionary) -> bool: return row.id == never), "FOG13 a never-seen enemy building is left out of the bot's view")
	var human: Dictionary = sim.call("bot_state", 2)
	runner.check(not human.buildings.any(func(row: Dictionary) -> bool: return row.id == state.building), "FOG13 the filter does not depend on the controller: a human seat that never saw it gets none either")
	return true

func test_view_state_filtered(runner) -> bool:
	var state: Dictionary = hidden_enemy_world()
	var sim = state.sim
	if not has_all(runner, sim, "FOG14", ["fog_grid", "ghosts"]) or not takes_team_argument(runner, sim, "FOG14", "view_state"): return true
	var unfiltered: Dictionary = sim.view_state()
	runner.check(unfiltered.units.id.has(state.far) and not unfiltered.has("fog"), "FOG14 view_state() without a team stays unfiltered and has no fog key")
	var view: Dictionary = sim.call("view_state", 3)
	runner.check(view.units.id.has(state.near) and view.units.id.has(state.own) and not view.units.id.has(state.far), "FOG14 view_state(3).units leaves out the hidden enemy unit and keeps the visible and own ones")
	var mask: Variant = view.get("fog")
	runner.check(mask is PackedByteArray and mask.size() == SIZE.x * SIZE.y, "FOG14 view_state(team) carries a fog PackedByteArray of width x height")
	if mask is PackedByteArray and mask.size() == SIZE.x * SIZE.y:
		var counters: PackedInt32Array = grid(sim, 3)
		var wrong: int = 0
		for slot in range(counters.size()):
			if mask[slot] != (1 if counters[slot] >= 2 else 0): wrong += 1
		runner.check(wrong == 0, "FOG14 the mask is 1 where fog_grid reads 2 or more and 0 where it reads 1; %d cells differ" % wrong)
	runner.check(view.get("ghosts", null) == sim.call("ghosts", 3), "FOG14 view_state(team).ghosts equals ghosts(team)")
	return true

func scripted_run() -> RefCounted:
	var sim = world()
	Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 10))
	var scout: int = sim.spawn(1, Vector2(22.5, 11.5), SCOUT)
	sim.spawn(2, Vector2(12.5, 30.5), SCOUT)
	sim.spawn(3, Vector2(40.5, 40.5), "usa_tank")
	Fixture.send(sim, {"type": "move", "entity_ids": [scout], "target": [29.5, 11.5], "player": 1})
	stepped(sim, 120)
	sim.remove_object(scout)
	stepped(sim, 200)
	return sim

func test_same_commands_same_fog(runner) -> bool:
	var first = scripted_run()
	var second = scripted_run()
	if not has_all(runner, first, "FOG15", ["fog_grid", "ghosts"]): return true
	for team in [1, 2, 3]:
		runner.check(grid(first, team) == grid(second, team), "FOG15 two runs of the same commands give equal fog_grid for team %d" % team)
		runner.check(first.call("ghosts", team) == second.call("ghosts", team), "FOG15 two runs of the same commands give equal ghosts for team %d" % team)
	runner.check(not first.call("ghosts", 1).is_empty(), "FOG15 fixture: the scout passed the building, so team 1 remembers it")
	runner.check(first.snapshot().has("fog"), "FOG15 snapshot() has a fog key (per-team grey deadlines and ghost rows)")
	runner.check(StateHash.digest(first.snapshot()) == StateHash.digest(second.snapshot()), "FOG15 two runs of the same commands give one digest")
	return true

func test_grey_deadline_is_hashed(runner) -> bool:
	var runs: Array = []
	for leave_step in [5, 6]:
		var sim = world()
		var scout: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
		stepped(sim, leave_step)
		sim.remove_object(scout)
		stepped(sim, 12 - leave_step)
		runs.append(sim)
	if not has_all(runner, runs[0], "FOG16", ["fog_grid"]): return true
	runner.check(grid(runs[0], 1) == grid(runs[1], 1), "FOG16 fixture: both runs read the same counters at tick 12")
	runner.check(StateHash.digest(runs[0].snapshot()) != StateHash.digest(runs[1].snapshot()), "FOG16 the digest differs when the grey deadlines differ, or the peers would desync 150 steps later")
	return true
