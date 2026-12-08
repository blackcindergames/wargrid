@warning_ignore_start("untyped_declaration")
extends RefCounted

# Red tests for P22 (docs/superpowers/specs/2026-11-29-p22-fog-of-war.md, "Proposed interface"). The new API is reached
# only through has_method() + call() until it is built, so the suite parses and fails with the name of what is missing.
# Players 1, 2, 3 sit on teams 11, 12, 13 and player 4 on team 11, so a player id is never mistaken for a team id.

const Fixture = preload("res://tests/economy_fixture.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const MapData = preload("res://scripts/simulation/map_data.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Construction = preload("res://scripts/simulation/construction.gd")

const SIZE := Vector2i(48, 48)
const PERSIST := 150
const GRACE := 7
const ONLINE_DELAY := 4
const SCOUT := "usa_builder"
const NOT_VISIBLE := "Target not visible"
const NOT_SEEN_SITE := "Build site in fog: move a unit closer"
const TA := 11
const TB := 12
const TC := 13
const GUARD_SCAN := 13.2

func cases() -> Array[Callable]:
	return [test_static_data, test_initial_counters_and_team_sharing, test_grey_after_persist_ticks, test_returning_viewer_cancels_grey, test_disc_edge_update, test_foundation_lights_nothing, test_ghost_recorded_with_hp, test_ghost_survives_death_and_drops_when_lit, test_unit_visibility_outcomes, test_one_lit_footprint_cell_is_visible, test_hidden_target_refused_at_send, test_bot_seat_gets_same_refusal, test_order_grace_at_execute, test_ghost_of_dead_building_becomes_move, test_attack_under_way_keeps_target, test_auto_target_needs_vision, test_auto_target_skips_ghost, test_bot_state_filtered, test_view_state_filtered, test_hidden_shooter_not_in_view, test_first_wave_goes_to_unchecked_start, test_scout_heads_for_unchecked_start, test_released_scout_returns_home, test_first_wave_attacks_what_scout_lit, test_no_scout_from_builders_and_collectors, test_only_a_vehicle_scouts, test_wave_goes_to_last_seen_unit, test_wave_goes_to_longest_unlit_pile, test_same_commands_same_fog, test_grey_deadline_is_hashed, test_passenger_adds_no_disc, test_enemy_passenger_not_in_bot_state, test_last_seen_is_hashed, test_defence_attack_on_ghost_judged_by_range, test_hidden_attacker_does_not_pull_guards, test_order_grace_edge, test_order_grace_online_slack, test_masked_ghost_attack_becomes_move, test_masked_ghost_attack_walks_to_the_cell, test_defence_attack_on_masked_ghost_judged_by_range, test_joining_bot_searches_with_the_wave, test_joiner_ignores_a_seen_unit_when_no_building_is_known, test_wave_ignores_a_seen_aircraft, test_team_view_map_equals_reference, test_hidden_footprint_not_in_nav, test_bot_commands_ignore_the_hidden_enemy_start, test_blind_bot_ignores_scrambled_hidden_enemy, test_fogged_pile_shows_last_seen_amount, test_pile_removed_in_fog_stays_until_lit, test_bot_state_has_no_live_piles, test_pile_freezes_at_the_amount_seen_last, test_build_needs_every_footprint_cell_lit, test_hidden_blocker_reads_as_fog, test_build_rechecks_fog_at_execute, test_bot_walks_to_a_fogged_site, test_unloaded_passenger_lights_nothing_mid_tick, test_bot_state_has_only_its_own_sequence, test_pile_search_skips_a_closed_side, test_bot_build_spot_skips_rock, test_fog_check_edges, test_shot_events_carry_impact, test_last_seen_after_reveal_and_late_team, test_still_enemy_seen_by_arriving_viewer, test_fog_trace_of_moving_dying_and_new_viewers]

func world() -> RefCounted:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 0, "human", TA)
	sim.add_player(2, 0, "human", TB)
	sim.add_player(3, 0, "ai", TC)
	sim.add_player(4, 0, "human", TA)
	return Fixture.check_fog(sim)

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

func at_least(values: PackedInt32Array, minimum: int) -> int:
	var found: int = 0
	for value in values:
		if value >= minimum: found += 1
	return found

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

func target_of(sim, unit: int) -> Variant:
	var combat: Variant = Fixture.object(sim, unit).get("combat", null)
	return combat.target_id if combat != null else null

func results_for(sim, player: int, rows: Dictionary) -> void:
	for outcome: Dictionary in sim.command_results():
		if outcome.player == player: rows[outcome.sequence] = outcome.duplicate()

# A team-11 scout sees a team-12 building, leaves at once, and the cells grey; the building is then a ghost.
func ghost_world(runner, tag: String) -> Dictionary:
	var sim = world()
	if not has_all(runner, sim, tag, ["fog_grid", "visibility", "ghosts"]): return {}
	var building: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 10))
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 3)
	var recorded: Dictionary = Fixture.object(sim, building)
	sim.remove_object(scout)
	stepped(sim, PERSIST)
	runner.check(visibility(sim, 1, building) == "visible", "%s the building stays visible while the grey timer runs (step S through S+149 after the viewer left)" % tag)
	sim.step()
	runner.check(visibility(sim, 1, building) == "ghost", "%s the building is a ghost from step S+150, got %s" % [tag, visibility(sim, 1, building)])
	return {"sim": sim, "building": building, "hp": recorded.hp, "max_hp": recorded.max_hp, "work": recorded.work}

func test_static_data(runner) -> bool:
	var sim = world()
	var simulation: Variant = Simulation
	var constants: Dictionary = simulation.get_script_constant_map()
	runner.check(constants.get("FOG_PERSIST_TICKS", -1) == PERSIST, "FOG1 Simulation.FOG_PERSIST_TICKS is 150 (5 s at 30 ticks/s)")
	runner.check(constants.get("FOG_ORDER_GRACE_TICKS", -1) == GRACE, "FOG1 Simulation.FOG_ORDER_GRACE_TICKS is 7 (Q6 a, owner ruling 2026-11-30)")
	for kind in ["usa_tank", "usa_light_vehicle", "usa_rifle_infantry", SCOUT, "usa_collector", "usa_barracks", "usa_command_center", "usa_defence"]:
		var sight: float = sight_of(runner, "FOG1", kind)
		if sight < 0.0: return true
		runner.check(sight > 0.0 and sight >= CombatDefinitions.vision(kind), "FOG1 sight(%s) is positive and at least its acquire range %.1f, got %.1f" % [kind, CombatDefinitions.vision(kind), sight])
	has_all(runner, sim, "FOG1", ["fog_grid", "visibility", "ghosts"])
	return true

func test_initial_counters_and_team_sharing(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG2", ["fog_grid"]): return true
	var first: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	var second: int = sim.spawn(4, Vector2(12.5, 10.5), SCOUT)
	runner.check(first > 0 and second > 0, "FOG2 fixture spawns two scouts of one team two cells apart")
	var before: PackedInt32Array = grid(sim, TA)
	runner.check(before.size() == SIZE.x * SIZE.y and before.count(1) == before.size(), "FOG2 before the first step every cell reads 1 (seen before), size %d count(1)=%d" % [before.size(), before.count(1)])
	sim.step()
	var sight: float = sight_of(runner, "FOG2", SCOUT)
	if sight < 0.0: return true
	var in_first: Dictionary = disc(Vector2i(10, 10), sight)
	var in_second: Dictionary = disc(Vector2i(12, 10), sight)
	var wrong: int = 0
	var overlap: int = 0
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			var cell := Vector2i(x, y)
			var seen: int = int(in_first.has(cell)) + int(in_second.has(cell))
			if seen == 2: overlap += 1
			var expected: int = 2 + seen if seen > 0 else 1
			if cell_value(sim, TA, cell) != expected: wrong += 1
	runner.check(overlap > 0 and wrong == 0, "FOG2 two viewers of one team read 2 + (in A) + (in B) and 1 outside both discs, overlap %d cells; %d cells differ" % [overlap, wrong])
	runner.check(grid(sim, TB).count(1) == SIZE.x * SIZE.y, "FOG2 team 12 has no viewer, so its grid stays all 1 whatever team 11 sees")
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
	var after_leaving: PackedInt32Array = grid(sim, TA)
	runner.check(lit.keys().all(func(cell: Vector2i) -> bool: return after_leaving[cell.y * SIZE.x + cell.x] == 2), "FOG3 step S (the first vision pass without a viewer): the whole disc reads 2 (lit, no viewer)")
	stepped(sim, PERSIST - 1)
	var held: PackedInt32Array = grid(sim, TA)
	runner.check(lit.keys().all(func(cell: Vector2i) -> bool: return held[cell.y * SIZE.x + cell.x] == 2), "FOG3 step S+%d: the disc still reads 2" % (PERSIST - 1))
	sim.step()
	runner.check(grid(sim, TA).count(1) == SIZE.x * SIZE.y, "FOG3 step S+%d: every cell reads 1 again, count(1)=%d" % [PERSIST, grid(sim, TA).count(1)])
	return true

func test_returning_viewer_cancels_grey(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG3b", ["fog_grid"]): return true
	var scout: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	stepped(sim, 2)
	sim.remove_object(scout)
	stepped(sim, 100)
	sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	stepped(sim, 100)
	runner.check(cell_value(sim, TA, Vector2i(10, 10)) == 3, "FOG3b a viewer back before step S+150 lights the cell again (2 + 1 = 3) and the old deadline does not grey it, got %d" % cell_value(sim, TA, Vector2i(10, 10)))
	return true

func test_disc_edge_update(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG4", ["fog_grid", "fog_cell_updates"]): return true
	var sight: float = sight_of(runner, "FOG4", SCOUT)
	if sight < 0.0: return true
	var scout: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	sim.step()
	var appeared: int = sim.call("fog_cell_updates")
	runner.check(appeared == disc(Vector2i(10, 10), sight).size(), "FOG4 a viewer that appears writes exactly its disc: %d vs %d" % [appeared, disc(Vector2i(10, 10), sight).size()])
	runner.check(send_at(sim, 1, {"type": "move", "entity_ids": [scout], "target": [16.5, 10.5]}).ok, "FOG4 move accepted")
	var previous: PackedInt32Array = grid(sim, TA)
	var old_cell := Vector2i(10, 10)
	for index in range(300):
		sim.step()
		var position: Array = Fixture.object(sim, scout).position
		var cell := Vector2i(floori(position[0]), floori(position[1]))
		var now: PackedInt32Array = grid(sim, TA)
		var changed: int = 0
		for slot in range(now.size()):
			if now[slot] != previous[slot]: changed += 1
		var written: int = sim.call("fog_cell_updates")
		if cell == old_cell:
			runner.check(written == 0 and changed == 0, "FOG4 a step inside one cell writes no fog cell, changed %d writes %d" % [changed, written])
		else:
			var old_disc: Dictionary = disc(old_cell, sight)
			var new_disc: Dictionary = disc(cell, sight)
			var edge: int = 0
			for key: Vector2i in old_disc:
				if not new_disc.has(key): edge += 1
			for key: Vector2i in new_disc:
				if not old_disc.has(key): edge += 1
			runner.check(written == edge and changed == edge, "FOG4 one cell of movement writes only the two discs' symmetric difference (%d cells): writes %d, changed %d" % [edge, written, changed])
			return true
		previous = now
	runner.check(false, "FOG4 the scout never left its cell")
	return true

func test_foundation_lights_nothing(runner) -> bool:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 10000, "human", TA)
	if not has_all(runner, sim, "FOG17", ["fog_grid"]): return true
	var builder_sight: float = sight_of(runner, "FOG17", SCOUT)
	var building_sight: float = sight_of(runner, "FOG17", "usa_barracks")
	if builder_sight < 0.0 or building_sight < 0.0: return true
	var builder: int = sim.spawn(1, Vector2(15.5, 20.5), SCOUT)
	sim.step()
	runner.check(send_at(sim, 1, {"type": "build", "builder_id": builder, "building_kind": "usa_barracks", "origin": [20, 20]}).ok, "FOG17 fixture: the build order on a site the builder lights is accepted")
	var checked: int = 0
	for index in range(3000):
		sim.step()
		var row: Dictionary = {}
		for building: Dictionary in sim.snapshot().buildings:
			if building.kind == "usa_barracks": row = building
		if row.is_empty(): continue
		var position: Array = Fixture.object(sim, builder).position
		var builder_disc: Dictionary = disc(Vector2i(floori(position[0]), floori(position[1])), builder_sight)
		if not row.completed:
			if index % 20 != 0: continue
			checked += 1
			var lit: int = at_least(grid(sim, TA), 3)
			runner.check(lit == builder_disc.size(), "FOG17 a foundation lights nothing: %d cells read 3 or more, the builder's own disc holds %d" % [lit, builder_disc.size()])
			continue
		sim.step()
		position = Fixture.object(sim, builder).position
		var union: Dictionary = disc(Vector2i(floori(position[0]), floori(position[1])), builder_sight)
		union.merge(disc(Vector2i(21, 21), building_sight))
		var lit_after: int = at_least(grid(sim, TA), 3)
		runner.check(checked > 0 and lit_after == union.size(), "FOG17 the completed building looks from origin + footprint / 2: %d cells read 3 or more, builder and building discs hold %d (foundation steps checked: %d)" % [lit_after, union.size(), checked])
		return true
	runner.check(false, "FOG17 fixture: the barracks never completed")
	return true

func test_ghost_recorded_with_hp(runner) -> bool:
	var state: Dictionary = ghost_world(runner, "FOG5")
	if state.is_empty(): return true
	var sim = state.sim
	var far: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(40, 40))
	sim.step()
	var rows: Array = sim.call("ghosts", TA)
	runner.check(rows.size() == 1 and rows[0].id == state.building, "FOG5 exactly the seen building is remembered, rows %s" % str(rows))
	if rows.size() == 1:
		runner.check(rows[0].kind == "usa_barracks" and rows[0].owner == 2 and cell_of(rows[0].origin) == Vector2i(30, 10) and rows[0].max_hp == state.max_hp and rows[0].completed == true and rows[0].work == state.work, "FOG5 the ghost row records kind, owner, origin, max_hp, completed and work as the building read when last seen (FOG5b checks hp): %s, building read max_hp %d work %d" % [str(rows[0]), state.max_hp, state.work])
		runner.check(rows[0].get("seen_tick", -1) > 0 and rows[0].get("seen_tick", -1) <= sim.tick(), "FOG5 the ghost row carries the tick it was last seen, got %s" % str(rows[0].get("seen_tick")))
	runner.check(visibility(sim, 1, far) == "hidden" and not ghost_ids(sim, TA).has(far), "FOG5 a building never seen is hidden and not remembered")
	runner.check(sim.call("ghosts", TB).is_empty(), "FOG5 team 12 remembers no enemy building")
	return true

func test_ghost_survives_death_and_drops_when_lit(runner) -> bool:
	var state: Dictionary = ghost_world(runner, "FOG5b")
	if state.is_empty(): return true
	var sim = state.sim
	var tank: int = sim.spawn(3, Vector2(34.5, 10.5), "usa_tank")
	sim.step()
	runner.check(send_at(sim, 3, {"type": "attack", "entity_ids": [tank], "target_id": state.building}).ok, "FOG5b the attacker next to the building may target it")
	var damaged: bool = false
	for index in range(600):
		sim.step()
		if Fixture.object(sim, state.building).get("hp", state.hp) < state.hp:
			damaged = true
			break
	runner.check(damaged, "FOG5b the fixture damages the building out of team 11's sight")
	var rows: Array = sim.call("ghosts", TA)
	runner.check(rows.size() == 1 and rows[0].hp == state.hp, "FOG5b the ghost keeps its recorded hp %d while the real building is damaged, rows %s" % [state.hp, str(rows)])
	sim.remove_object(state.building)
	sim.step()
	runner.check(ghost_ids(sim, TA) == [state.building] and visibility(sim, 1, state.building) == "ghost", "FOG5b the ghost outlives the destroyed building")
	sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 2)
	runner.check(ghost_ids(sim, TA).is_empty() and visibility(sim, 1, state.building) == "hidden", "FOG5b lighting a footprint cell drops the ghost of a destroyed building; it is hidden afterwards")
	return true

func test_unit_visibility_outcomes(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG6", ["visibility", "fog_grid"]): return true
	var own: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	var ally: int = sim.spawn(4, Vector2(40.5, 40.5), SCOUT)
	var near: int = sim.spawn(2, Vector2(11.5, 10.5), SCOUT)
	var far: int = sim.spawn(2, Vector2(25.5, 25.5), SCOUT)
	stepped(sim, 2)
	runner.check(visibility(sim, 1, own) == "visible" and visibility(sim, 1, ally) == "visible" and visibility(sim, 4, own) == "visible", "FOG6 own and allied units are always visible")
	runner.check(visibility(sim, 1, near) == "visible" and visibility(sim, 4, near) == "visible", "FOG6 an enemy unit in the disc is visible to every player of the team, got %s and %s" % [visibility(sim, 1, near), visibility(sim, 4, near)])
	runner.check(visibility(sim, 1, far) == "hidden", "FOG6 an enemy unit outside every disc is hidden, got %s" % visibility(sim, 1, far))
	runner.check(visibility(sim, 1, 99999) == "hidden", "FOG6 an id that does not exist is hidden, like a hidden one")
	sim.remove_object(own)
	stepped(sim, PERSIST)
	runner.check(visibility(sim, 1, near) == "visible", "FOG6 an enemy that was already in the trail stays visible through step S+149 (holds under Q3 a and b)")
	sim.step()
	runner.check(visibility(sim, 1, near) == "hidden", "FOG6 an enemy unit is hidden once the trail cells grey at step S+150, got %s" % visibility(sim, 1, near))
	return true

func test_one_lit_footprint_cell_is_visible(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG18", ["visibility", "fog_grid"]): return true
	var sight: float = sight_of(runner, "FOG18", SCOUT)
	if sight < 0.0: return true
	var building: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 10))
	var footprint: Array[Vector2i] = [Vector2i(30, 10), Vector2i(31, 10), Vector2i(30, 11), Vector2i(31, 11)]
	var viewer := Vector2i(-1, -1)
	for x in range(30):
		for y in range(SIZE.y):
			var lit: Dictionary = disc(Vector2i(x, y), sight)
			if footprint.filter(func(cell: Vector2i) -> bool: return lit.has(cell)).size() == 1: viewer = Vector2i(x, y)
	runner.check(viewer.x >= 0, "FOG18 fixture: some scout cell lights exactly one of the four footprint cells")
	if viewer.x < 0: return true
	sim.spawn(1, Vector2(viewer.x + 0.5, viewer.y + 0.5), SCOUT)
	stepped(sim, 2)
	var lit_cells: int = footprint.filter(func(cell: Vector2i) -> bool: return cell_value(sim, TA, cell) >= 2).size()
	runner.check(lit_cells == 1 and visibility(sim, 1, building) == "visible", "FOG18 one lit footprint cell makes the building visible (recorded departure from Zero Hour): %d cells lit, %s" % [lit_cells, visibility(sim, 1, building)])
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

func grace_world() -> Dictionary:
	var sim = world()
	var tanks: Array = [sim.spawn(1, Vector2(40.5, 40.5), "usa_tank"), sim.spawn(1, Vector2(40.5, 38.5), "usa_tank")]
	var watcher: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	var target: int = sim.spawn(2, Vector2(11.5, 10.5), SCOUT)
	stepped(sim, 2)
	return {"sim": sim, "tanks": tanks, "watcher": watcher, "target": target}

func grey_tick(runner) -> int:
	var state: Dictionary = grace_world()
	var sim = state.sim
	runner.check(visibility(sim, 1, state.target) == "visible", "FOG10 fixture: the target is visible when the orders are sent")
	sim.remove_object(state.watcher)
	for index in range(PERSIST + 40):
		sim.step()
		if visibility(sim, 1, state.target) == "hidden": return sim.tick()
	return -1

func test_order_grace_at_execute(runner) -> bool:
	if not has_all(runner, world(), "FOG10", ["visibility"]): return true
	var grey: int = grey_tick(runner)
	runner.check(grey > 0, "FOG10 fixture: the target greys within %d steps of the watcher leaving" % (PERSIST + 40))
	if grey < 0: return true
	var state: Dictionary = grace_world()
	var sim = state.sim
	var soon: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [state.tanks[0]], "target_id": state.target, "tick": grey + 2, "sequence": 0})
	var late: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [state.tanks[1]], "target_id": state.target, "tick": grey + 2 * GRACE, "sequence": 1})
	runner.check(soon.ok and late.ok, "FOG10 orders against a visible target are accepted at send, got %s and %s" % [str(soon), str(late)])
	sim.remove_object(state.watcher)
	var rows: Dictionary = {}
	while sim.tick() < grey + 2 * GRACE + 4:
		sim.step()
		results_for(sim, 1, rows)
	runner.check(visibility(sim, 1, state.target) == "hidden", "FOG10 fixture: the target is hidden when the later order runs")
	runner.check(rows.has(0) and rows[0].ok == true, "FOG10 an order that runs %d ticks after the target greyed (inside the %d-tick grace) is accepted, got %s" % [2, GRACE, str(rows.get(0))])
	runner.check(rows.has(1) and rows[1].ok == false and rows[1].error == NOT_VISIBLE, "FOG10 an order that runs %d ticks after the target greyed (twice the grace) is refused with '%s', got %s" % [2 * GRACE, NOT_VISIBLE, str(rows.get(1))])
	return true

func test_ghost_of_dead_building_becomes_move(runner) -> bool:
	var state: Dictionary = ghost_world(runner, "FOG11")
	if state.is_empty(): return true
	var sim = state.sim
	var tank: int = sim.spawn(1, Vector2(12.5, 30.5), "usa_tank")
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
	runner.check(unit.combat.target_id == null and Vector2(unit.position[0], unit.position[1]).distance_to(centre) < Vector2(start[0], start[1]).distance_to(centre) - 1.0, "FOG11 (Q8 a) the units move toward the ghost's footprint centre without a target, target %s, from %s to %s" % [str(unit.combat.target_id), str(start), str(unit.position)])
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
			if target_of(sim, tank) == runner_car: kept_in_fog += 1
	runner.check(hidden_steps > 0, "FOG12 fixture: the scout car drives out of sight")
	runner.check(hidden_steps > 0 and kept_in_fog == hidden_steps, "FOG12 an attack under way is not re-checked: the tank keeps its target on %d of %d steps in fog" % [kept_in_fog, hidden_steps])
	return true

# Removing a target makes an attack-moving tank rescan GUARD_SCAN cells; the target sits just outside the tank's sight disc.
func shell_world(runner, tag: String, ghost: bool, lit: bool) -> Dictionary:
	var sight: float = sight_of(runner, tag, "usa_tank")
	if sight < 0.0: return {}
	var gap: int = ceili(sight) + 1
	runner.check(float(gap) <= GUARD_SCAN, "%s fixture: a target %d cells away is outside the %.1f-cell sight disc and inside the %.1f-cell scan" % [tag, gap, sight, GUARD_SCAN])
	if float(gap) > GUARD_SCAN: return {}
	var sim
	var target: int
	var tank_at: Vector2
	var light_at: Vector2
	if ghost:
		var state: Dictionary = ghost_world(runner, tag)
		if state.is_empty(): return {}
		sim = state.sim
		target = state.building
		tank_at = Vector2(30.5 - gap, 10.5)
		light_at = Vector2(29.5, 11.5)
	else:
		sim = world()
		if not has_all(runner, sim, tag, ["fog_grid", "visibility"]): return {}
		tank_at = Vector2(10.5, 30.5)
		target = sim.spawn(2, tank_at + Vector2(gap, 0.0), SCOUT)
		light_at = tank_at + Vector2(gap, 4.0)
	var tank: int = sim.spawn(1, tank_at, "usa_tank")
	var decoy: int = sim.spawn(2, tank_at + Vector2(3.0, 0.0), SCOUT)
	runner.check(tank > 0 and decoy > 0 and target > 0, "%s fixture spawns the tank, the decoy and the target" % tag)
	if lit: sim.spawn(1, light_at, "usa_light_vehicle")
	runner.check(send_at(sim, 1, {"type": "attack_move", "entity_ids": [tank], "target": [46.5, tank_at.y]}).ok, "%s fixture: attack-move accepted" % tag)
	stepped(sim, 12)
	runner.check(target_of(sim, tank) == decoy, "%s fixture: the tank engages the decoy in reach, got %s" % [tag, str(target_of(sim, tank))])
	var expected: String = "visible" if lit else ("ghost" if ghost else "hidden")
	runner.check(visibility(sim, 1, target) == expected, "%s fixture: the target reads %s for team 11, got %s" % [tag, expected, visibility(sim, 1, target)])
	sim.remove_object(decoy)
	var acquired: Variant = null
	for index in range(3):
		sim.step()
		if target_of(sim, tank) != null: acquired = target_of(sim, tank)
	return {"acquired": acquired, "target": target}

func test_auto_target_needs_vision(runner) -> bool:
	var hidden: Dictionary = shell_world(runner, "FOG19", false, false)
	if hidden.is_empty(): return true
	runner.check(hidden.acquired == null, "FOG19 an attack-moving tank whose target was removed scans %.1f cells but picks no enemy outside its team's vision, got %s" % [GUARD_SCAN, str(hidden.acquired)])
	var lit: Dictionary = shell_world(runner, "FOG19b", false, true)
	if lit.is_empty(): return true
	runner.check(lit.acquired == lit.target, "FOG19b the same enemy, lit by a second viewer, is picked, got %s" % str(lit.acquired))
	return true

func test_auto_target_skips_ghost(runner) -> bool:
	var ghost: Dictionary = shell_world(runner, "FOG20", true, false)
	if ghost.is_empty(): return true
	runner.check(ghost.acquired == null, "FOG20 automatic targeting never picks a ghost: a remembered building inside the scan stays untargeted, got %s" % str(ghost.acquired))
	var lit: Dictionary = shell_world(runner, "FOG20b", true, true)
	if lit.is_empty(): return true
	runner.check(lit.acquired == lit.target, "FOG20b the same building, lit again, is picked, got %s" % str(lit.acquired))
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
	var view: Dictionary = sim.call("view_state", TC)
	runner.check(view.units.id.has(state.near) and view.units.id.has(state.own) and not view.units.id.has(state.far), "FOG14 view_state(13).units leaves out the hidden enemy unit and keeps the visible and own ones")
	runner.check(view.buildings.any(func(row: Dictionary) -> bool: return row.id == state.building and row.get("ghost", false) != true), "FOG14 a visible enemy building is listed with its live values")
	var mask: Variant = view.get("fog")
	runner.check(mask is PackedByteArray and mask.size() == SIZE.x * SIZE.y, "FOG14 view_state(team) carries a fog PackedByteArray of width x height")
	if mask is PackedByteArray and mask.size() == SIZE.x * SIZE.y:
		var counters: PackedInt32Array = grid(sim, TC)
		var wrong: int = 0
		for slot in range(counters.size()):
			if mask[slot] != (1 if counters[slot] >= 2 else 0): wrong += 1
		runner.check(wrong == 0, "FOG14 the mask is 1 where fog_grid reads 2 or more and 0 where it reads 1; %d cells differ" % wrong)
	sim.remove_object(state.scout)
	sim.remove_object(state.own)
	var never: int = Fixture.add_completed(sim, 1, "usa_barracks", Vector2i(2, 44))
	stepped(sim, PERSIST + 1)
	var later: Dictionary = sim.call("view_state", TC)
	var rows: Array = later.buildings.filter(func(row: Dictionary) -> bool: return row.id == state.building)
	var recorded: Array = sim.call("ghosts", TC)
	runner.check(rows.size() == 1 and rows[0].get("ghost", false) == true and recorded.size() == 1 and rows[0].hp == recorded[0].hp, "FOG14 view_state(13).buildings lists the remembered building once, with ghost true and its recorded hp, got %s" % str(rows))
	runner.check(not later.buildings.any(func(row: Dictionary) -> bool: return row.id == never), "FOG14 a never-seen enemy building is left out of view_state(13).buildings, so a pick on its footprint finds nothing")
	runner.check(sim.view_state().buildings.any(func(row: Dictionary) -> bool: return row.id == never), "FOG14 view_state() without a team still lists every building")
	return true

func test_hidden_shooter_not_in_view(runner) -> bool:
	var sim = world()
	if not has_all(runner, sim, "FOG21", ["visibility"]) or not takes_team_argument(runner, sim, "FOG21", "view_state"): return true
	sim.spawn(1, Vector2(5.5, 5.5), SCOUT)
	var shooter: int = sim.spawn(2, Vector2(30.5, 30.5), "usa_tank")
	var victim: int = sim.spawn(3, Vector2(30.5, 34.5), SCOUT)
	stepped(sim, 2)
	runner.check(send_at(sim, 2, {"type": "attack", "entity_ids": [shooter], "target_id": victim}).ok, "FOG21 fixture: team 12 attacks a team 13 unit far from team 11")
	var shots: int = 0
	for index in range(120):
		sim.step()
		for event: Dictionary in sim.combat_events():
			if event.type != "shot" or event.attacker_id != shooter: continue
			shots += 1
			var view: Dictionary = sim.call("view_state", TA)
			runner.check(visibility(sim, 1, shooter) == "hidden" and not view.units.id.has(shooter) and not view.units.id.has(victim), "FOG21 the shooter and victim of a hidden shot are absent from view_state(11).units; the presentation's skip of flash, line and sound is not covered here")
	runner.check(shots > 0, "FOG21 fixture: the tank fires at least once in 120 steps")
	return true

func first_wave_orders(sim, army: Array) -> Array:
	var found: Array = []
	var limit: int = Skirmish.FIRST_WAVE_TICK + 4000
	while sim.tick() < limit and found.is_empty():
		Skirmish.issue_opponent(sim, 2)
		if Skirmish.decides(sim.tick(), 2):
			found = sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == 2 and command.type in ["attack", "attack_move"] and command.get("entity_ids", []).any(func(id: int) -> bool: return army.has(id)))
		sim.step()
	return found

func hunt_world() -> RefCounted:
	var sim = Skirmish.create(false, "human", {1: "usa", 2: "usa"}, Skirmish.MAP_PATH, [2, 1] as Array[int], 2, [11, 12] as Array[int])
	var state: Dictionary = sim.snapshot()
	for row: Dictionary in state.entities + state.buildings:
		if row.owner == 1: sim.remove_object(row.id)
	return sim

func bot_looks(sim, at: Vector2, other: Array = [], other_kind: String = SCOUT) -> void:
	while sim.tick() % Skirmish.DECISION_TICKS != 2 - 1: sim.step()
	var scouts: Array = [sim.spawn(2, at, SCOUT)]
	for spot: Vector2 in other: scouts.append(sim.spawn(1, spot, other_kind))
	sim.step()
	Skirmish.issue_opponent(sim, 2)
	for id: int in scouts: sim.remove_object(id)

func first_wave_goal(sim) -> Variant:
	while sim.tick() < Skirmish.FIRST_WAVE_TICK - 30: sim.step()
	var army: Array = []
	for at in [Vector2(7.5, 16.5), Vector2(5.5, 16.5), Vector2(3.5, 16.5), Vector2(1.5, 16.5)]: army.append(sim.spawn(2, at, "usa_tank"))
	var orders: Array = first_wave_orders(sim, army)
	if orders.is_empty() or orders[0].type != "attack_move": return null
	return Vector2(orders[0].target[0], orders[0].target[1])

func test_wave_goes_to_last_seen_unit(runner) -> bool:
	var sim = hunt_world()
	if not has_all(runner, sim, "FOG22b", ["visibility"]): return true
	bot_looks(sim, Vector2(41.5, 14.5), [Vector2(35.5, 14.5)])
	var goal: Variant = first_wave_goal(sim)
	runner.check(goal != null and goal.distance_to(Vector2(35.5, 14.5)) <= 3.0, "FOG22b with the enemy start checked and no building known, the first wave attack-moves to the cell where the team last saw an enemy unit (35.5, 14.5), got %s" % str(goal))
	return true

func test_wave_ignores_a_seen_aircraft(runner) -> bool:
	var sim = hunt_world()
	if not has_all(runner, sim, "FOG22f", ["visibility"]): return true
	bot_looks(sim, Vector2(41.5, 14.5), [Vector2(35.5, 14.5)], "usa_collector")
	var goal: Variant = first_wave_goal(sim)
	runner.check(goal != null and goal.distance_to(Vector2(35.5, 14.5)) > 3.0, "FOG22f an aircraft is no ground target: the cell where the team last saw only a helicopter is not the search goal, got %s" % str(goal))
	return true

func test_wave_goes_to_longest_unlit_pile(runner) -> bool:
	var sim = hunt_world()
	if not has_all(runner, sim, "FOG22c", ["visibility"]): return true
	bot_looks(sim, Vector2(41.5, 14.5))
	bot_looks(sim, Vector2(44.5, 7.5))
	var goal: Variant = first_wave_goal(sim)
	runner.check(goal != null and goal.distance_to(Vector2(44.0, 6.5)) <= 2.0, "FOG22c with every start spot checked and no enemy unit seen, the first wave attack-moves to the supply pile lit longest ago (near 44, 6.5; its own pile is lit by its collectors), got %s" % str(goal))
	return true

func lose_scout(sim) -> void:
	while sim.tick() % Skirmish.DECISION_TICKS != 2 - 1: sim.step()
	var scout: int = spawn_near(sim, 2, "usa_light_vehicle", 0)
	sim.step()
	Skirmish.issue_opponent(sim, 2)
	sim.remove_object(scout)

func test_first_wave_goes_to_unchecked_start(runner) -> bool:
	var sim = Skirmish.create(false, "human", {1: "usa", 2: "usa"}, Skirmish.MAP_PATH, [] as Array[int], 2, [11, 12] as Array[int])
	if not has_all(runner, sim, "FOG22", ["visibility"]): return true
	lose_scout(sim)
	while sim.tick() < Skirmish.FIRST_WAVE_TICK - 30: sim.step()
	var army: Array = []
	for at in [Vector2(30.5, 10.5), Vector2(30.5, 12.5), Vector2(32.5, 10.5)]: army.append(sim.spawn(2, at, "usa_rifle_infantry"))
	army.append(sim.spawn(2, Vector2(32.5, 12.5), "usa_tank"))
	var orders: Array = first_wave_orders(sim, army)
	runner.check(not orders.is_empty(), "FOG22 fixture: the bot sends its first wave within 4000 ticks of FIRST_WAVE_TICK")
	if orders.is_empty(): return true
	var order: Dictionary = orders[0]
	if order.type == "attack":
		runner.check(visibility(sim, 2, order.target_id) != "hidden", "FOG22 a bot team that has seen no enemy building names no never-seen id, but the first wave attacks id %d" % order.target_id)
	var spot: Vector2 = Vector2(MapData.start_cell(sim.map_data(), 1)) + Vector2(0.5, 0.5)
	var goes_there: bool = order.type == "attack_move" and Vector2(order.target[0], order.target[1]).distance_to(spot) <= 8.0
	runner.check(goes_there, "FOG22 the first wave attack-moves to the enemy start spot its team has not checked (near %s), got %s" % [str(spot), str(order)])
	return true

func scout_world() -> RefCounted:
	return Skirmish.create(false, "human", {1: "usa", 2: "usa"}, Skirmish.MAP_PATH, [] as Array[int], 2, [11, 12] as Array[int])

func rally_of(sim, player: int) -> Vector2:
	return Vector2(MapData.start_cell(sim.map_data(), player)) + Vector2(0.5, 0.5)

func spawn_near(sim, player: int, kind: String, shift: int) -> int:
	for step in 12:
		var id: int = sim.spawn(player, rally_of(sim, player) + Vector2(shift + step, shift), kind)
		if id >= 0: return id
	return -1

func decide_for(sim, player: int, ticks: int, keep: Callable) -> Array:
	var found: Array = []
	for step in ticks:
		Skirmish.issue_opponent(sim, player)
		if Skirmish.decides(sim.tick(), player): found.append_array(sim.snapshot().pending_commands.filter(keep))
		sim.step()
	return found

func test_scout_heads_for_unchecked_start(runner) -> bool:
	var sim = scout_world()
	if not has_all(runner, sim, "FOG22d", ["visibility"]): return true
	while sim.tick() < 600: sim.step()
	var car: int = spawn_near(sim, 2, "usa_light_vehicle", 0)
	var spot: Vector2 = rally_of(sim, 1)
	var rifle: int = spawn_near(sim, 2, "usa_rifle_infantry", 3)
	var moves: Array = decide_for(sim, 2, 90, func(command: Dictionary) -> bool: return command.player == 2 and command.get("entity_ids", []).has(car) and command.get("target", []).size() == 2 and Vector2(command.target[0], command.target[1]).distance_to(spot) <= 2.0)
	runner.check(not moves.is_empty() and moves[0].type == "move" and moves[0].entity_ids == [car], "FOG22d before the first wave a bot with a light vehicle moves it, and only it, to the nearest unchecked enemy start spot (%s), got %s" % [str(spot), str(moves)])
	runner.check(Fixture.object(sim, rifle).position[0] > spot.x + 10.0, "FOG22d the rifleman beside the car stays home")
	return true

func test_released_scout_returns_home(runner) -> bool:
	var sim = scout_world()
	if not has_all(runner, sim, "FOG22g", ["visibility"]): return true
	while sim.tick() < 600: sim.step()
	var car: int = spawn_near(sim, 2, "usa_light_vehicle", 0)
	var home: Vector2 = rally_of(sim, 2)
	var orders: Array = decide_for(sim, 2, 1500, func(command: Dictionary) -> bool: return command.player == 2 and command.get("entity_ids", []).has(car) and command.type == "move")
	var last: Dictionary = orders.back() if not orders.is_empty() else {}
	runner.check(not last.is_empty() and Vector2(last.target[0], last.target[1]).distance_to(home) <= 1.0, "FOG22g once the scout has checked the enemy start spot its last order is a move back to the rally %s, got %s" % [str(home), str(last)])
	runner.check(Fixture.object(sim, car).hp > 0, "FOG22g the released scout is still alive")
	return true

func test_first_wave_attacks_what_scout_lit(runner) -> bool:
	var sim = scout_world()
	if not has_all(runner, sim, "FOG22e", ["visibility"]): return true
	while sim.tick() < Skirmish.FIRST_WAVE_TICK - 1200: sim.step()
	spawn_near(sim, 2, "usa_light_vehicle", 0)
	var army: Array = []
	for shift in 4: army.append(spawn_near(sim, 2, "usa_tank", shift * 3 + 3))
	var orders: Array = []
	while sim.tick() < Skirmish.FIRST_WAVE_TICK + 4000 and orders.is_empty():
		orders = decide_for(sim, 2, 1, func(command: Dictionary) -> bool: return command.player == 2 and command.type in ["attack", "attack_move"] and command.get("entity_ids", []).any(func(id: int) -> bool: return army.has(id)))
	runner.check(not orders.is_empty(), "FOG22e fixture: the bot sends its first wave within 4000 ticks of FIRST_WAVE_TICK")
	if orders.is_empty(): return true
	var target: Variant = orders[0].get("target_id")
	var owner: int = -1
	for building: Dictionary in sim.snapshot().buildings:
		if building.id == target: owner = building.owner
	runner.check(orders[0].type == "attack" and owner == 1, "FOG22e once the scout has lit the enemy base the first wave attacks an enemy building, not a start-spot search; got %s" % str(orders[0]))
	return true

func test_no_scout_from_builders_and_collectors(runner) -> bool:
	var sim = scout_world()
	if not has_all(runner, sim, "FOG22f", ["visibility"]): return true
	while sim.tick() < 600: sim.step()
	spawn_near(sim, 2, "usa_builder", 0)
	spawn_near(sim, 2, "usa_collector", 3)
	var spot: Vector2 = rally_of(sim, 1)
	var trips: Array = decide_for(sim, 2, 90, func(command: Dictionary) -> bool: return command.player == 2 and command.get("target", []).size() == 2 and Vector2(command.target[0], command.target[1]).distance_to(spot) <= 8.0)
	runner.check(trips.is_empty(), "FOG22f a bot with only builders and collectors sends nothing toward the enemy start spot, got %s" % str(trips))
	return true

func test_only_a_vehicle_scouts(runner) -> bool:
	var sim = scout_world()
	if not has_all(runner, sim, "FOG22j", ["visibility"]): return true
	while sim.tick() < 600: sim.step()
	var rifle: int = spawn_near(sim, 2, "usa_rifle_infantry", 0)
	var spot: Vector2 = rally_of(sim, 1)
	var toward: Callable = func(command: Dictionary) -> bool: return command.player == 2 and command.get("target", []).size() == 2 and Vector2(command.target[0], command.target[1]).distance_to(spot) <= 2.0
	var none: Array = decide_for(sim, 2, 90, toward)
	runner.check(none.is_empty(), "FOG22j a bot with a rifleman and no vehicle sends no scout, got %s" % str(none))
	var car: int = spawn_near(sim, 2, "usa_light_vehicle", 3)
	var moves: Array = decide_for(sim, 2, 90, toward)
	runner.check(not moves.is_empty() and moves[0].entity_ids == [car] and rifle != car, "FOG22j once a vehicle exists it scouts, got %s" % str(moves))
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
	if not has_all(runner, first, "FOG15", ["fog_grid", "ghosts", "fog_mismatches"]): return true
	for team in [TA, TB, TC]:
		runner.check(grid(first, team) == grid(second, team), "FOG15 two runs of the same commands give equal fog_grid for team %d" % team)
		runner.check(first.call("ghosts", team) == second.call("ghosts", team), "FOG15 two runs of the same commands give equal ghosts for team %d" % team)
	runner.check(not first.call("ghosts", TA).is_empty(), "FOG15 fixture: the scout passed the building, so team 11 remembers it")
	runner.check(first.call("fog_mismatches") == 0 and second.call("fog_mismatches") == 0, "FOG15 the debug rebuild from viewers never disagreed with the incremental grid (a fixture building included), got %s and %s" % [str(first.call("fog_mismatches")), str(second.call("fog_mismatches"))])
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
	runner.check(grid(runs[0], TA) == grid(runs[1], TA), "FOG16 fixture: both runs read the same counters at tick 12")
	runner.check(StateHash.digest(runs[0].snapshot()) != StateHash.digest(runs[1].snapshot()), "FOG16 the digest differs when the grey deadlines differ, or the peers would desync 150 steps later")
	return true

func load_as(sim, player: int, unit: int, host: int) -> bool:
	if not send_at(sim, player, {"type": "enter", "entity_ids": [unit], "target_id": host}).ok: return false
	for index in range(600):
		sim.step()
		if Fixture.object(sim, unit).has("container_id"): return true
	return false

func test_passenger_adds_no_disc(runner) -> bool:
	var sim = world()
	var car: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rifle: int = sim.spawn(1, Vector2(11.5, 10.5), "usa_rifle_infantry")
	sim.step()
	var edge := Vector2i(25, 10)
	var shared := Vector2i(22, 10)
	runner.check(cell_value(sim, TA, edge) >= 3 and cell_value(sim, TA, shared) >= 4, "FOG17b fixture: the rifleman's 16-cell disc lights the cell 15 cells from the car, and both discs count on the cell 12 cells away")
	runner.check(load_as(sim, 1, rifle, car), "FOG17b fixture: the rifleman boards the car")
	runner.check(cell_value(sim, TA, edge) == 2, "FOG17b a loaded unit gives up its disc: the cell only the rifleman lit has no viewer, got %d" % cell_value(sim, TA, edge))
	runner.check(cell_value(sim, TA, shared) == 3, "FOG17b the transport looks with its own sight alone: one viewer on the cell 12 cells from the car, got %d" % cell_value(sim, TA, shared))
	runner.check(sim.fog_mismatches() == 0, "FOG17b the rebuild from live objects agrees with the grid through boarding, got %d mismatches" % sim.fog_mismatches())
	return true

func test_enemy_passenger_not_in_bot_state(runner) -> bool:
	var sim = world()
	sim.spawn(1, Vector2(30.5, 30.5), SCOUT)
	var car: int = sim.spawn(2, Vector2(33.5, 30.5), "usa_light_vehicle")
	var rifle: int = sim.spawn(2, Vector2(34.5, 30.5), "usa_rifle_infantry")
	var other: int = sim.spawn(2, Vector2(32.5, 33.5), "usa_rifle_infantry")
	sim.step()
	var before: Array = sim.bot_state(1).entities.map(func(row: Dictionary) -> int: return row.id)
	runner.check(before.has(car) and before.has(rifle) and before.has(other), "FOG18b fixture: the team sees the car and both riflemen before boarding, got %s" % str(before))
	runner.check(load_as(sim, 2, rifle, car), "FOG18b fixture: the enemy rifleman boards the car")
	var after: Array = sim.bot_state(1).entities.map(func(row: Dictionary) -> int: return row.id)
	runner.check(after.has(car) and after.has(other) and not after.has(rifle), "FOG18b an enemy passenger is absent from bot_state(1).entities while its car and the other rifleman stay, got %s" % str(after))
	return true

func test_last_seen_is_hashed(runner) -> bool:
	var blind: Dictionary = Registry.kind(SCOUT).duplicate(true)
	blind.erase("sight")
	blind.erase("builds")
	Registry.add_test_kind("x_blind_scout", blind)
	var runs: Array = []
	for leave_step in [5, 6]:
		var sim = world()
		sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
		var enemy: int = sim.spawn(2, Vector2(12.5, 10.5), "x_blind_scout")
		stepped(sim, leave_step)
		sim.remove_object(enemy)
		stepped(sim, 8 - leave_step)
		runs.append(sim)
	Registry.clear_test_kinds()
	runner.check(grid(runs[0], TA) == grid(runs[1], TA) and grid(runs[0], TB) == grid(runs[1], TB), "FOG19c fixture: both runs read the same counters at tick 8")
	runner.check(runs[0].snapshot().fog[0].last_seen != runs[1].snapshot().fog[0].last_seen, "FOG19c fixture: the last-seen tick of the removed enemy differs by one")
	runner.check(StateHash.digest(runs[0].snapshot()) != StateHash.digest(runs[1].snapshot()), "FOG19c the digest differs when only a last-seen tick differs, or peers would disagree on the order grace")
	return true

func hidden_attacker_world(seen: bool) -> Dictionary:
	var row: Dictionary = Registry.kind("usa_tank").duplicate(true)
	row.sight = 2
	row.erase("vision")
	Registry.add_test_kind("x_blind_tank", row)
	var sim = world()
	Fixture.add_completed(sim, 2, "usa_power_plant", Vector2i(1, 1))
	var battery: int = Fixture.add_completed(sim, 2, "usa_defence", Vector2i(30, 10))
	var victim: int = sim.spawn(1, Vector2(23.5, 10.5), "x_blind_tank")
	if seen: sim.spawn(1, Vector2(26.5, 14.5), SCOUT)
	var shots: int = 0
	for index in range(40):
		sim.step()
		for event: Dictionary in sim.combat_events():
			if event.type == "shot" and event.attacker_id == battery: shots += 1
		if shots > 0: break
	var target: Variant = target_of(sim, victim)
	Registry.clear_test_kinds()
	return {"shots": shots, "target": target, "battery": battery}

func test_hidden_attacker_does_not_pull_guards(runner) -> bool:
	var hidden: Dictionary = hidden_attacker_world(false)
	var seen: Dictionary = hidden_attacker_world(true)
	runner.check(hidden.shots > 0 and seen.shots > 0, "FOG24 fixture: the enemy battery shoots the guard in both runs, got %d and %d shots" % [hidden.shots, seen.shots])
	runner.check(seen.target == seen.battery, "FOG24 fixture: a battery the team sees draws the guard's fire, got %s" % str(seen.target))
	runner.check(hidden.target == null, "FOG24 a battery the team cannot see does not: the guard keeps no target, got %s" % str(hidden.target))
	return true

func last_seen_of(sim, id: int) -> int:
	for row: Array in sim.snapshot().fog[0].last_seen:
		if row[0] == id: return row[1]
	return -1

func test_order_grace_edge(runner) -> bool:
	var probe: Dictionary = grace_world()
	probe.sim.remove_object(probe.watcher)
	var last: int = -1
	for index in range(PERSIST + 40):
		probe.sim.step()
		if visibility(probe.sim, 1, probe.target) == "hidden": break
		last = last_seen_of(probe.sim, probe.target)
	runner.check(last > 0, "FOG10b fixture: the target's last-seen tick is recorded before it greys")
	if last < 0: return true
	var state: Dictionary = grace_world()
	var sim = state.sim
	var on_edge: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [state.tanks[0]], "target_id": state.target, "tick": last + GRACE, "sequence": 0})
	var past: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [state.tanks[1]], "target_id": state.target, "tick": last + GRACE + 1, "sequence": 1})
	sim.remove_object(state.watcher)
	var rows: Dictionary = {}
	while sim.tick() < last + GRACE + 3:
		sim.step()
		results_for(sim, 1, rows)
	runner.check(on_edge.ok and past.ok and rows.has(0) and rows.has(1), "FOG10b fixture: both orders were sent and ran, got %s and %s" % [str(rows.get(0)), str(rows.get(1))])
	runner.check(rows.has(0) and rows[0].ok == true, "FOG10b an order that runs exactly %d ticks after the last sighting is accepted, got %s" % [GRACE, str(rows.get(0))])
	runner.check(rows.has(1) and rows[1].ok == false and rows[1].error == NOT_VISIBLE, "FOG10b an order that runs %d ticks after the last sighting is refused with '%s', got %s" % [GRACE + 1, NOT_VISIBLE, str(rows.get(1))])
	return true

# Online, lockstep stamps a click on picture S for tick S + ONLINE_DELAY + 1 (relay/room.go inputDelay).
func test_order_grace_online_slack(runner) -> bool:
	var probe: Dictionary = grace_world()
	probe.sim.remove_object(probe.watcher)
	var last_picture: int = -1
	for index in range(PERSIST + 40):
		probe.sim.step()
		if visibility(probe.sim, 1, probe.target) != "visible": break
		last_picture = probe.sim.tick()
	runner.check(last_picture > 0, "FOG10c fixture: the target leaves the picture within %d steps" % (PERSIST + 40))
	if last_picture < 0: return true
	var state: Dictionary = grace_world()
	var sim = state.sim
	var execute: int = last_picture + ONLINE_DELAY + 1 + 1
	var sent: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [state.tanks[0]], "target_id": state.target, "tick": execute, "sequence": 0})
	sim.remove_object(state.watcher)
	var rows: Dictionary = {}
	while sim.tick() < execute + 2:
		sim.step()
		results_for(sim, 1, rows)
	runner.check(sent.ok and rows.has(0) and rows[0].ok == true, "FOG10c a click on the last picture showing the target, run with the online delay plus one tick of slack, is accepted, got %s" % str(rows.get(0)))
	return true

func hole_world(runner, tag: String) -> Dictionary:
	var sim = world()
	Fixture.add_completed(sim, 2, "usa_command_center", Vector2i(40, 40))
	var barracks: int = Fixture.add_completed(sim, 2, "frc_barracks", Vector2i(30, 10))
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	sim.remove_object(barracks)
	stepped(sim, 3)
	var hole: int = -1
	for row: Dictionary in sim.snapshot().buildings:
		if row.has("rebuild"): hole = row.id
	runner.check(hole >= 0 and visibility(sim, 1, hole) == "visible", "%s fixture: the team sees the hole the destroyed barracks left" % tag)
	sim.remove_object(scout)
	var tank: int = sim.spawn(1, Vector2(12.5, 30.5), "usa_tank")
	while hole >= 0 and Fixture.object(sim, hole).get("rebuild", {}).get("worker_id", null) == null and sim.tick() < 900: sim.step()
	runner.check(visibility(sim, 1, hole) == "ghost" and Fixture.object(sim, hole).rebuild.worker_id != null, "%s fixture: the hole is a ghost and its laborer works it, got %s" % [tag, visibility(sim, 1, hole)])
	return {"sim": sim, "hole": hole, "tank": tank}

func test_masked_ghost_attack_becomes_move(runner) -> bool:
	var state: Dictionary = hole_world(runner, "FOG25")
	var sim = state.sim
	var tank: int = state.tank
	var sent: Dictionary = send_at(sim, 1, {"type": "attack", "entity_ids": [tank], "target_id": state.hole})
	runner.check(sent.ok, "FOG25 an attack on a remembered hole that is being worked is accepted at send, got %s" % str(sent))
	var rows: Array = []
	for index in range(10):
		sim.step()
		for outcome: Dictionary in sim.command_results(): rows.append(outcome.duplicate())
	runner.check(rows.all(func(outcome: Dictionary) -> bool: return outcome.ok) and target_of(sim, tank) == null, "FOG25 at execute the order becomes a move without an error and the tank takes no target, got %s, target %s" % [str(rows), str(target_of(sim, tank))])
	return true

func test_masked_ghost_attack_walks_to_the_cell(runner) -> bool:
	var state: Dictionary = hole_world(runner, "FOG33")
	var sim = state.sim
	var ghost: Dictionary = sim.ghosts(TA).filter(func(row: Dictionary) -> bool: return row.id == state.hole)[0]
	var cell := Vector2(ghost.origin[0], ghost.origin[1])
	var start: Array = Fixture.object(sim, state.tank).position
	send_at(sim, 1, {"type": "attack", "entity_ids": [state.tank], "target_id": state.hole})
	stepped(sim, 90)
	var now: Array = Fixture.object(sim, state.tank).position
	runner.check(Vector2(now[0], now[1]).distance_to(cell) < Vector2(start[0], start[1]).distance_to(cell) - 1.0, "FOG33 an attack on the ghost of a hole whose laborer respawned in the fog becomes a move to the ghost cell, not a dropped order: from %s to %s, ghost at %s" % [str(start), str(now), str(cell)])
	return true

func blind_defence_world(runner, tag: String, spot: Vector2i) -> Dictionary:
	var row: Dictionary = Registry.kind("usa_defence").duplicate(true)
	row.sight = 1.0
	row.vision = 1.0
	Registry.add_test_kind("x_blind_defence", row)
	var state: Dictionary = ghost_world(runner, tag)
	if state.is_empty(): return {}
	Fixture.add_completed(state.sim, 1, "usa_power_plant", Vector2i(1, 40))
	state.defence = Fixture.add_completed(state.sim, 1, "x_blind_defence", spot)
	return state

func defence_order(state: Dictionary) -> Dictionary:
	return send_at(state.sim, 1, {"type": "defence_attack", "building_id": state.defence, "target_id": state.building})

func test_defence_attack_on_ghost_judged_by_range(runner) -> bool:
	var near: Dictionary = blind_defence_world(runner, "FOG23", Vector2i(24, 12))
	if near.is_empty():
		Registry.clear_test_kinds()
		return true
	runner.check(visibility(near.sim, 1, near.building) == "ghost", "FOG23 fixture: a defence in range of the ghost, with sight 1, does not light it")
	runner.check(defence_order(near).ok, "FOG23 a defence_attack on a remembered building in weapon range is accepted")
	near.sim.remove_object(near.building)
	near.sim.step()
	var sent: Dictionary = defence_order(near)
	runner.check(sent.ok, "FOG23 the same order after the building died is accepted too, so the refusal does not tell the player it died, got %s" % str(sent))
	stepped(near.sim, 3)
	runner.check(Fixture.object(near.sim, near.defence).combat.target_id == null, "FOG23 the defence drops the dead target on its next tick")
	var far: Dictionary = blind_defence_world(runner, "FOG23b", Vector2i(12, 30))
	if far.is_empty():
		Registry.clear_test_kinds()
		return true
	var live: Dictionary = defence_order(far)
	far.sim.remove_object(far.building)
	far.sim.step()
	var dead: Dictionary = defence_order(far)
	runner.check(not live.ok and live.error == "Target out of range" and dead.error == live.error, "FOG23b a ghost out of weapon range is refused the same way living or dead, got %s and %s" % [str(live), str(dead)])
	Registry.clear_test_kinds()
	return true

func test_defence_attack_on_masked_ghost_judged_by_range(runner) -> bool:
	var row: Dictionary = Registry.kind("usa_defence").duplicate(true)
	row.sight = 1.0
	row.vision = 1.0
	Registry.add_test_kind("x_blind_defence", row)
	var state: Dictionary = hole_world(runner, "FOG35")
	var sim = state.sim
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(1, 44))
	var near: int = Fixture.add_completed(sim, 1, "x_blind_defence", Vector2i(24, 12))
	var far: int = Fixture.add_completed(sim, 1, "x_blind_defence", Vector2i(12, 34))
	var sent: Dictionary = send_at(sim, 1, {"type": "defence_attack", "building_id": near, "target_id": state.hole})
	var away: Dictionary = send_at(sim, 1, {"type": "defence_attack", "building_id": far, "target_id": state.hole})
	runner.check(visibility(sim, 1, state.hole) == "ghost" and sent.ok and not away.ok and away.error == "Target out of range", "FOG35 a defence order on a worked hole's ghost is judged from the last-seen cell: in range accepted, out of range refused with the range error, got %s and %s" % [str(sent), str(away)])
	Registry.clear_test_kinds()
	return true

func search_team_world() -> RefCounted:
	var sim = Skirmish.create(false, "human", {1: "usa", 2: "usa", 3: "usa"}, ASHFALL, [1, 3, 4] as Array[int], 3, [11, 12, 12] as Array[int])
	for row: Dictionary in sim.snapshot().entities + sim.snapshot().buildings:
		if row.owner == 1: sim.remove_object(row.id)
	return sim

func test_joining_bot_searches_with_the_wave(runner) -> bool:
	var sim = search_team_world()
	while sim.tick() < Skirmish.FIRST_WAVE_TICK - 30: sim.step()
	var armies: Dictionary = {2: [], 3: []}
	for seat: int in armies:
		for shift in 4: armies[seat].append(spawn_near(sim, seat, "usa_tank", shift * 3 + 3))
	var ordered: Dictionary = {}
	var limit: int = Skirmish.FIRST_WAVE_TICK + 4000
	while sim.tick() < limit and ordered.size() < 2:
		Skirmish.issue_opponents(sim, [2, 3])
		for command: Dictionary in sim.snapshot().pending_commands:
			if command.type == "attack_move" and command.player in armies and command.get("entity_ids", []).any(func(id: int) -> bool: return armies[command.player].has(id)): ordered[command.player] = command
		sim.step()
	runner.check(ordered.has(2) and ordered.has(3), "FOG34 both bots of a team send their army to search a start spot when no enemy building is known, the joiner too, got orders for seats %s" % str(ordered.keys()))
	return true

func test_joiner_ignores_a_seen_unit_when_no_building_is_known(runner) -> bool:
	var sim = search_team_world()
	while sim.tick() < Skirmish.FIRST_WAVE_TICK - 30: sim.step()
	var armies: Dictionary = {2: [], 3: []}
	for seat: int in armies:
		for shift in 4: armies[seat].append(spawn_near(sim, seat, "usa_tank", shift * 3 + 3))
	var bait: int = sim.spawn(1, rally_of(sim, 2) + Vector2(10, 10), "usa_rifle_infantry")
	var ordered: Dictionary = {}
	var chased: Array = []
	var seen: bool = false
	var limit: int = Skirmish.FIRST_WAVE_TICK + 4000
	while sim.tick() < limit:
		if not sim.snapshot().entities.any(func(row: Dictionary) -> bool: return row.id == bait): bait = sim.spawn(1, rally_of(sim, 2) + Vector2(10, 10), "usa_rifle_infantry")
		seen = seen or visibility(sim, 2, bait) != "hidden"
		Skirmish.issue_opponents(sim, [2, 3])
		for command: Dictionary in sim.snapshot().pending_commands:
			if command.player not in armies or not command.get("entity_ids", []).any(func(id: int) -> bool: return armies[command.player].has(id)): continue
			if command.type == "attack": chased.append(command)
			if command.type == "attack_move": ordered[command.player] = command
		sim.step()
	runner.check(seen, "FOG37 fixture: an enemy unit (respawned when shot) is in the team's sight before the waves decide")
	runner.check(chased.is_empty() and ordered.has(3), "FOG37 with no enemy building known and one enemy unit in sight, the joiner and its wave search with attack_move and none attacks the unit, got attacks %s and search orders for seats %s" % [str(chased), str(ordered.keys())])
	return true

func view_reference(sim, team: int) -> Array:
	var all: Dictionary = sim.view_state(-1)
	var drop: Dictionary = {}
	for row: Dictionary in all.buildings:
		for cell: Vector2i in Construction.cells(row.kind, cell_of(row.origin)): drop[cell] = true
	for source: Dictionary in all.sources:
		for cell: Vector2i in Construction.block(Registry.source_footprint(source), cell_of(source.origin)): drop[cell] = true
	var cells: Array[Vector2i] = []
	for pair: Array in all.map.blocked_cells:
		if not drop.has(cell_of(pair)): cells.append(cell_of(pair))
	for row: Dictionary in sim.view_state(team).buildings: cells.append_array(Construction.cells(row.kind, cell_of(row.origin)))
	for source: Dictionary in all.sources: cells.append_array(Construction.block(Registry.source_footprint(source), cell_of(source.origin)))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var pairs: Array = []
	for cell: Vector2i in cells:
		if pairs.is_empty() or pairs.back() != [cell.x, cell.y]: pairs.append([cell.x, cell.y])
	return pairs

func test_team_view_map_equals_reference(runner) -> bool:
	var sim = Fixture.check_fog(Simulation.new([Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 5)], SIZE))
	sim.add_player(1, 0, "human", TA)
	sim.add_player(2, 0, "human", TB)
	sim.add_supply_source(Vector2i(20, 20), 10, Registry.SOURCE_FOOTPRINT, false)
	Fixture.add_completed(sim, 1, "usa_barracks", Vector2i(8, 8))
	var shown: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 10))
	var hidden: int = Fixture.add_completed(sim, 2, "usa_power_plant", Vector2i(40, 40))
	var dead: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 30))
	var scouts: Array = [sim.spawn(1, Vector2(29.5, 11.5), SCOUT), sim.spawn(1, Vector2(29.5, 31.5), SCOUT)]
	stepped(sim, 3)
	sim.remove_object(scouts[1])
	var scout: int = scouts[0]
	stepped(sim, PERSIST + 1)
	runner.check(visibility(sim, 1, dead) == "ghost" and sim.view_state(TA).map.blocked_cells == view_reference(sim, TA), "FOG36 a hidden live building with a ghost keeps the cells of its ghost row in the team's map")
	sim.remove_object(dead)
	sim.step()
	var map: Array = sim.view_state(TA).map.blocked_cells
	runner.check(visibility(sim, 1, shown) == "visible" and visibility(sim, 1, hidden) == "hidden" and visibility(sim, 1, dead) == "ghost", "FOG36 fixture: one enemy building shown, one hidden, one remembered after its death, got %s %s %s" % [visibility(sim, 1, shown), visibility(sim, 1, hidden), visibility(sim, 1, dead)])
	runner.check(map.has([30, 10]) and map.has([30, 30]) and map.has([20, 20]) and map.has([5, 5]) and not map.has([40, 40]), "FOG36 the team's map blocks the shown building, the ghost, the pile and the terrain, and leaves the hidden building out")
	runner.check(map == view_reference(sim, TA), "FOG36 the team's view map equals terrain, piles and shown buildings sorted, %d cells against %d" % [map.size(), view_reference(sim, TA).size()])
	sim.remove_object(scout)
	stepped(sim, 2)
	runner.check(sim.view_state(TA).map.blocked_cells == view_reference(sim, TA), "FOG36 the map still equals the reference after a change")
	var ashfall = Skirmish.create(false, "human", {1: "usa", 2: "usa"}, ASHFALL, [1, 3] as Array[int], 2, [11, 12] as Array[int])
	stepped(ashfall, 3)
	var other: Array = ashfall.view_state(TA).map.blocked_cells
	runner.check(other == view_reference(ashfall, TA) and other.size() < ashfall.view_state(-1).map.blocked_cells.size(), "FOG36 on Ashfall the team's map equals the reference and omits the hidden enemy base")
	return true

func blocks(sim, team: int, cell: Vector2i) -> bool:
	return sim.view_state(team).map.blocked_cells.has([cell.x, cell.y])

func test_hidden_footprint_not_in_nav(runner) -> bool:
	var sim = world()
	var building: int = Fixture.add_completed(sim, 2, "usa_barracks", Vector2i(30, 10))
	var own: int = Fixture.add_completed(sim, 1, "usa_barracks", Vector2i(5, 5))
	sim.step()
	runner.check(not blocks(sim, TA, Vector2i(30, 10)), "FOG26 a never-seen enemy footprint is not in view_state(team).map blocked cells")
	runner.check(blocks(sim, TA, Vector2i(5, 5)) and blocks(sim, TB, Vector2i(30, 10)), "FOG26 an own footprint is")
	runner.check(blocks(sim, 0, Vector2i(30, 10)) and sim.view_state().map.blocked_cells.has([30, 10]), "FOG26 the unfiltered view keeps every footprint")
	runner.check(not sim.bot_state(1).has("map") and not sim.bot_state(1).has("blocked_cells"), "FOG26 bot_state carries no map")
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 3)
	runner.check(blocks(sim, TA, Vector2i(30, 10)), "FOG26 a seen enemy footprint is in the view")
	sim.remove_object(scout)
	stepped(sim, PERSIST + 1)
	runner.check(visibility(sim, 1, building) == "ghost" and blocks(sim, TA, Vector2i(30, 10)), "FOG26 a ghost's footprint stays")
	sim.remove_object(building)
	stepped(sim, 2)
	runner.check(visibility(sim, 1, building) == "ghost" and blocks(sim, TA, Vector2i(30, 10)), "FOG26 the ghost of a destroyed building keeps its footprint")
	sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 2)
	runner.check(not blocks(sim, TA, Vector2i(30, 10)), "FOG26 a footprint of a dropped ghost leaves the view")
	runner.check(own > 0 and sim.view_state(TA).map.size == [SIZE.x, SIZE.y], "FOG26 the map size is kept")
	return true

const ASHFALL := "res://data/maps/ashfall.json"

func scouting_commands(enemy_spot: int) -> Dictionary:
	var sim = Skirmish.create(false, "human", {1: "usa", 2: "usa"}, ASHFALL, [enemy_spot, 3] as Array[int], 2, [11, 12] as Array[int])
	while sim.tick() < 600: sim.step()
	var car: int = spawn_near(sim, 2, "usa_light_vehicle", 0)
	spawn_near(sim, 2, "usa_rifle_infantry", 3)
	var rows: Array = decide_for(sim, 2, 90, func(command: Dictionary) -> bool: return command.player == 2)
	return {"car": car, "rows": rows.map(func(command: Dictionary) -> Array: return [command.type, command.get("entity_ids", []), command.get("target", [])])}

func test_bot_commands_ignore_the_hidden_enemy_start(runner) -> bool:
	var north: Dictionary = scouting_commands(6)
	var west: Dictionary = scouting_commands(1)
	var nearest: Array = ["move", [north.car], [69.5, 168.5]]
	runner.check(north.car >= 0 and north.rows.has(nearest), "FOG27 fixture: the bot sends its car to the nearest start spot, Ashfall start 2 (69.5, 168.5), got %s" % str(north.rows))
	runner.check(north.rows == west.rows, "FOG27 the same bot observations with the enemy on Ashfall start 6 or start 1 give the same commands, got %s versus %s" % [str(north.rows), str(west.rows)])
	return true

const BLIND_WINDOW := 240

func enemy_rows(sim, owner: int) -> Array:
	var state: Dictionary = sim.snapshot()
	var rows: Array = []
	for key in ["entities", "buildings"]:
		for row: Dictionary in state[key]:
			if row.owner == owner: rows.append(row)
	return rows

func enemy_signature(sim) -> Array:
	var signature: Array = enemy_rows(sim, 1).map(func(row: Dictionary) -> String: return "%s %s %s" % [row.kind, str(row.get("position", row.get("origin"))), str(row.hp)])
	signature.sort()
	return signature

func scramble_hidden_enemy(sim, keep: bool) -> void:
	for row: Dictionary in enemy_rows(sim, 1):
		if keep: Fixture.set_hp(sim, row.id, 1)
	var cell: Vector2i = MapData.start_cell(sim.map_data(), 1)
	var added: Array[int] = [Fixture.add_completed(sim, 1, "usa_barracks", cell + Vector2i(10, -10))]
	for step in 3: added.append(spawn_near(sim, 1, "usa_rifle_infantry", 5 + step))
	for id in added:
		if not keep: sim.remove_object(id)

func blind_commands(enemy_spot: int, keep: bool) -> Dictionary:
	var sim = Skirmish.create(false, "human", {1: "usa", 2: "usa"}, ASHFALL, [enemy_spot, 3] as Array[int], 2, [11, 12] as Array[int])
	while sim.tick() < 600: sim.step()
	var car: int = spawn_near(sim, 2, "usa_light_vehicle", 0)
	spawn_near(sim, 2, "usa_rifle_infantry", 3)
	scramble_hidden_enemy(sim, keep)
	var rows: Array = decide_for(sim, 2, BLIND_WINDOW, func(command: Dictionary) -> bool: return command.player == 2)
	var all_hidden: bool = not enemy_rows(sim, 1).is_empty() and enemy_rows(sim, 1).all(func(row: Dictionary) -> bool: return visibility(sim, 2, row.id) == "hidden")
	return {"car": car, "all_hidden": all_hidden, "signature": enemy_signature(sim), "rows": rows.map(func(command: Dictionary) -> Array: return [command.type, command.get("entity_ids", []), command.get("target", [])])}

func test_blind_bot_ignores_scrambled_hidden_enemy(runner) -> bool:
	var plain: Dictionary = blind_commands(6, false)
	var scrambled: Dictionary = blind_commands(1, true)
	runner.check(plain.all_hidden and scrambled.all_hidden, "FOG28 fixture: every enemy object stays hidden from the bot's team for the whole window")
	runner.check(plain.signature != scrambled.signature and plain.signature.size() != scrambled.signature.size(), "FOG28 fixture: the scramble changes the hidden enemy's positions, health and number of objects")
	runner.check(plain.rows.size() >= 2 and plain.rows.any(func(row: Array) -> bool: return row[0] == "move" and row[1] == [plain.car]), "FOG28 fixture: the bot issues commands in the window, scout included, got %s" % str(plain.rows))
	runner.check(plain.rows == scrambled.rows, "FOG28 scrambling every enemy object the bot's team cannot see (start spot, positions, health, existence) leaves its commands unchanged, got %s versus %s" % [str(plain.rows), str(scrambled.rows)])
	return true

# A team-11 scout sees a pile at (30, 10), leaves, and the cells grey; a team-12 collector then drains it out of team 11's sight.
func pile_world(boxes: int, delete_when_empty: bool = false) -> Dictionary:
	var sim = world()
	var pile: int = sim.add_supply_source(Vector2i(30, 10), boxes, Registry.SOURCE_FOOTPRINT, delete_when_empty)
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 3)
	var lit: Dictionary = pile_row(sim, TA, pile)
	sim.remove_object(scout)
	stepped(sim, PERSIST + 1)
	return {"sim": sim, "pile": pile, "lit": lit}

func pile_row(sim, team: int, pile: int) -> Dictionary:
	for row: Dictionary in sim.view_state(team).sources:
		if row.id == pile: return row
	return {}

func drain(sim, pile: int, boxes: int) -> int:
	var air: int = sim.spawn(2, Vector2(36.5, 12.5), "usa_collector")
	send_at(sim, 2, {"type": "gather", "entity_ids": [air], "source_id": pile})
	for index in range(1000):
		if pile_row(sim, -1, pile).get("boxes", 0) <= boxes: break
		sim.step()
	return air

func test_fogged_pile_shows_last_seen_amount(runner) -> bool:
	var state: Dictionary = pile_world(4)
	var sim = state.sim
	runner.check(state.lit.get("boxes", -1) == 4, "FOG29 fixture: the lit pile shows 4 boxes, got %s" % str(state.lit))
	drain(sim, state.pile, 0)
	runner.check(pile_row(sim, -1, state.pile).get("boxes", -1) == 0 and pile_row(sim, TB, state.pile).get("boxes", -1) == 0, "FOG29 fixture: team 12's collector empties the pile")
	runner.check(pile_row(sim, TA, state.pile).get("boxes", -1) == 4, "FOG29 a pile emptied in the fog shows team 11 the 4 boxes it last saw, got %s" % str(pile_row(sim, TA, state.pile)))
	sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 2)
	runner.check(pile_row(sim, TA, state.pile).get("boxes", -1) == 0, "FOG29 re-sighting the pile shows the live 0, got %s" % str(pile_row(sim, TA, state.pile)))
	return true

func test_pile_removed_in_fog_stays_until_lit(runner) -> bool:
	var state: Dictionary = pile_world(4, true)
	var sim = state.sim
	drain(sim, state.pile, 0)
	sim.step()
	runner.check(pile_row(sim, -1, state.pile).is_empty(), "FOG30 fixture: the emptied pile is deleted")
	runner.check(pile_row(sim, TA, state.pile).get("boxes", -1) == 4, "FOG30 a pile deleted in the fog stays in team 11's view at its last-seen 4 boxes, got %s" % str(pile_row(sim, TA, state.pile)))
	sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	stepped(sim, 2)
	runner.check(pile_row(sim, TA, state.pile).is_empty(), "FOG30 re-sighting drops the deleted pile from team 11's view")
	return true

# The bot reads piles from public map data only; a live amount here would leak what fog hides.
func test_bot_state_has_no_live_piles(runner) -> bool:
	var state: Dictionary = pile_world(20)
	var sim = state.sim
	drain(sim, state.pile, 12)
	var rows: Array = []
	with_boxes(sim.bot_state(1), rows)
	runner.check(rows.is_empty(), "FOG31 bot_state(1) holds no supply pile amounts, got %s" % str(rows))
	return true

func with_boxes(value: Variant, found: Array) -> void:
	if value is Dictionary:
		if value.has("boxes"): found.append(value)
		for key: Variant in value: with_boxes(value[key], found)
	elif value is Array:
		for item: Variant in value: with_boxes(item, found)

func test_pile_freezes_at_the_amount_seen_last(runner) -> bool:
	var sim = world()
	var pile: int = sim.add_supply_source(Vector2i(30, 10), 20)
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), SCOUT)
	sim.remove_object(drain(sim, pile, 16))
	sim.step()
	var lit: int = pile_row(sim, TA, pile).get("boxes", -1)
	runner.check(lit <= 16 and lit > 8, "FOG32 fixture: team 11 watches the pile drained to %d" % lit)
	sim.remove_object(scout)
	stepped(sim, PERSIST + 1)
	drain(sim, pile, 8)
	runner.check(pile_row(sim, -1, pile).get("boxes", -1) <= 8, "FOG32 fixture: the pile is drained further in the fog")
	runner.check(pile_row(sim, TA, pile).get("boxes", -1) == lit, "FOG32 the fogged pile shows the %d boxes team 11 saw last, not the initial 20 or the live amount, got %s" % [lit, str(pile_row(sim, TA, pile))])
	return true

func build_world() -> Dictionary:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 10000, "human", TA)
	sim.add_player(2, 10000, "human", TB)
	Fixture.check_fog(sim)
	var builder: int = sim.spawn(1, Vector2(10.5, 10.5), SCOUT)
	return {"sim": sim, "builder": builder}

func preview_at(state: Dictionary, origin: Vector2i) -> Dictionary:
	return state.sim.preview_build(1, state.builder, "usa_barracks", origin)

func test_build_needs_every_footprint_cell_lit(runner) -> bool:
	var state: Dictionary = build_world()
	stepped(state.sim, 2)
	var fog: PackedInt32Array = grid(state.sim, TA)
	runner.check(fog[10 * SIZE.x + 18] >= 2 and fog[10 * SIZE.x + 19] == 1, "FOG38 fixture: the footprint at (18, 10) is half lit, half grey")
	runner.check(preview_at(state, Vector2i(12, 10)).ok, "FOG38 a footprint with every cell lit can be placed, got %s" % str(preview_at(state, Vector2i(12, 10))))
	var half: Dictionary = preview_at(state, Vector2i(18, 10))
	runner.check(not half.ok and half.error == NOT_SEEN_SITE, "FOG38 a footprint with one grey cell is refused with '%s', got %s" % [NOT_SEEN_SITE, str(half)])
	var command := {"tick": state.sim.tick(), "player": 1, "sequence": 0, "type": "build", "builder_id": state.builder, "building_kind": "usa_barracks", "origin": [18, 10]}
	runner.check(state.sim.check_command(command) == NOT_SEEN_SITE, "FOG38 the build order on that footprint is refused at send, got '%s'" % state.sim.check_command(command))
	var seen: int = state.sim.spawn(2, Vector2(13.5, 11.5), SCOUT)
	stepped(state.sim, 1)
	var blocked: Dictionary = preview_at(state, Vector2i(12, 10))
	runner.check(visibility(state.sim, 1, seen) == "visible" and not blocked.ok and blocked.error != NOT_SEEN_SITE, "FOG38 a visible blocker in a lit footprint keeps its own refusal, got %s" % str(blocked))
	return true

func test_hidden_blocker_reads_as_fog(runner) -> bool:
	var empty: Dictionary = build_world()
	var hidden: Dictionary = build_world()
	var plant: int = Fixture.add_completed(hidden.sim, 2, "usa_power_plant", Vector2i(19, 10))
	var unit: int = hidden.sim.spawn(2, Vector2(19.5, 12.5), SCOUT)
	stepped(empty.sim, 2)
	stepped(hidden.sim, 2)
	runner.check(visibility(hidden.sim, 1, plant) == "hidden" and visibility(hidden.sim, 1, unit) == "hidden", "FOG39 fixture: the enemy power plant and unit under the footprint are hidden")
	for origin: Vector2i in [Vector2i(18, 10), Vector2i(18, 11)]:
		var answer: Dictionary = preview_at(hidden, origin)
		runner.check(answer == preview_at(empty, origin), "FOG39 a hidden blocker under the footprint at %s answers exactly like empty fog, got %s vs %s" % [str(origin), str(answer), str(preview_at(empty, origin))])
		runner.check(answer.error == NOT_SEEN_SITE and answer.cells.is_empty(), "FOG39 that answer is the fog refusal with no cells to tint, got %s" % str(answer))
	return true

func test_build_rechecks_fog_at_execute(runner) -> bool:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 10000, "human", TA)
	Fixture.check_fog(sim)
	var builder: int = sim.spawn(1, Vector2(4.5, 4.5), SCOUT)
	var watcher: int = sim.spawn(1, Vector2(33.5, 33.5), SCOUT)
	stepped(sim, 2)
	var due: int = sim.tick() + PERSIST + 20
	var sent: Dictionary = send_at(sim, 1, {"type": "build", "builder_id": builder, "building_kind": "usa_barracks", "origin": [30, 30], "tick": due, "sequence": 0})
	runner.check(sent.ok, "FOG40 fixture: the build on a lit site is accepted at send, got %s" % str(sent))
	sim.remove_object(watcher)
	var rows: Dictionary = {}
	while sim.tick() <= due:
		sim.step()
		results_for(sim, 1, rows)
	runner.check(rows.has(0) and rows[0].ok == false and rows[0].error == NOT_SEEN_SITE, "FOG40 the build whose site greyed before it ran is refused at execute with '%s', got %s" % [NOT_SEEN_SITE, str(rows.get(0))])
	var credits: int = -1
	for row: Dictionary in sim.snapshot().players:
		if row.id == 1: credits = row.credits
	runner.check(credits == 10000 and sim.snapshot().buildings.is_empty(), "FOG40 nothing is placed and the credits stay 10000, got %d and %d buildings" % [credits, sim.snapshot().buildings.size()])
	return true

# A bot whose next site is not lit walks its builder there instead of sending a build the fog refuses.
func test_bot_walks_to_a_fogged_site(runner) -> bool:
	var sim = Skirmish.create(true, "ai", {1: "usa", 2: "frc"})
	sim.step()
	var site: Vector2i = MapData.slot(sim.map_data(), 2, "frc_supply_center")
	var fog: PackedInt32Array = grid(sim, sim.team_of(2))
	var width: int = int(sim.map_data().size[0])
	var fogged: bool = Construction.cells("frc_supply_center", site).any(func(cell: Vector2i) -> bool: return fog[cell.y * width + cell.x] < 2)
	runner.check(fogged, "FOG41 fixture: the FRC bot's supply cache slot %s is partly grey at start" % str(site))
	var refused: Array = []
	var built: int = -1
	for index in range(1500):
		Skirmish.issue_opponents(sim, [2])
		sim.step()
		for outcome: Dictionary in sim.command_results():
			if outcome.player == 2 and outcome.error == NOT_SEEN_SITE: refused.append(outcome.tick)
		if built < 0 and sim.snapshot().buildings.any(func(row: Dictionary) -> bool: return row.owner == 2 and row.kind == "frc_supply_center"): built = sim.tick()
	runner.check(built > 0, "FOG41 the bot places its supply cache on the fogged slot within 1500 ticks, got tick %d" % built)
	runner.check(refused.is_empty(), "FOG41 the bot never sends a build the fog refuses, refused at %s" % str(refused))
	return true

# Spec "Rule": queries in tick N see the vision of the end of tick N - 1, even when an earlier order that tick made a new id.
func test_unloaded_passenger_lights_nothing_mid_tick(runner) -> bool:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 10000, "human", TA)
	sim.add_player(2, 0, "human", TB)
	sim.add_player(4, 0, "human", TA)
	Fixture.check_fog(sim)
	var car: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rifle: int = sim.spawn(1, Vector2(11.5, 10.5), "usa_rifle_infantry")
	var builder: int = sim.spawn(1, Vector2(10.5, 14.5), SCOUT)
	var tank: int = sim.spawn(4, Vector2(9.5, 12.5), "usa_tank")
	var target: int = sim.spawn(2, Vector2(25.5, 10.5), SCOUT)
	sim.step()
	var due: int = sim.tick() + 600 + PERSIST + GRACE + 2
	var attack: Dictionary = send_at(sim, 4, {"type": "attack", "entity_ids": [tank], "target_id": target, "tick": due, "sequence": 0})
	runner.check(attack.ok, "FOG42 fixture: the teammate's attack on the enemy the rifleman sees is accepted at send, got %s" % str(attack))
	runner.check(load_as(sim, 1, rifle, car), "FOG42 fixture: the rifleman boards the car")
	while sim.tick() < due: sim.step()
	runner.check(visibility(sim, 1, target) == "hidden", "FOG42 fixture: the enemy 15 cells from the car is hidden while the rifleman rides, got %s" % visibility(sim, 1, target))
	var build: Dictionary = send_at(sim, 1, {"type": "build", "builder_id": builder, "building_kind": "usa_barracks", "origin": [12, 16]})
	var unload: Dictionary = send_at(sim, 1, {"type": "unload", "target_id": car})
	runner.check(build.ok and unload.ok, "FOG42 fixture: the build and the unload are accepted, got %s and %s" % [str(build), str(unload)])
	sim.step()
	var built: bool = sim.command_results().any(func(row: Dictionary) -> bool: return row.player == 1 and row.ok)
	var rows: Dictionary = {}
	results_for(sim, 4, rows)
	runner.check(built, "FOG42 fixture: the build ran that tick and made a new id")
	runner.check(rows.has(0) and rows[0].ok == false and rows[0].error == NOT_VISIBLE, "FOG42 an attack run on the unload tick, after a build made a new id, is judged by the vision of the tick before, got %s" % str(rows.get(0)))
	runner.check(visibility(sim, 1, target) == "visible", "FOG42 the unloaded rifleman lights the enemy from the next tick, got %s" % visibility(sim, 1, target))
	return true

func test_bot_state_has_only_its_own_sequence(runner) -> bool:
	var sim = world()
	var mine: int = sim.spawn(3, Vector2(10.5, 10.5), SCOUT)
	var theirs: int = sim.spawn(1, Vector2(40.5, 40.5), SCOUT)
	sim.step()
	runner.check(send_at(sim, 3, {"type": "move", "entity_ids": [mine], "target": [12.5, 10.5]}).ok and send_at(sim, 1, {"type": "move", "entity_ids": [theirs], "target": [41.5, 40.5]}).ok, "FOG43 fixture: both seats sent an order")
	var rows: Array = sim.bot_state(3).last_sequences
	runner.check(rows.size() == 1 and rows[0].player == 3, "FOG43 a bot's state holds only its own command count, not the enemy's, got %s" % str(rows))
	return true

func pile_map(rows: Array) -> Dictionary:
	return {"size": [rows[0].length(), rows.size()], "cells": rows, "sources": [{"origin": [4, 4], "boxes": 10}]}

# The pile search walks to the first open side of the pile (south, north, east, west), not into rock or off the map.
func test_pile_search_skips_a_closed_side(runner) -> bool:
	var size: Vector2i = Registry.source_footprint(pile_map(["."]).sources[0])
	var open_rows: Array = []
	for y in range(4 + size.y + 2): open_rows.append(".".repeat(4 + size.x + 2))
	var open: Dictionary = pile_map(open_rows)
	var south := Vector2(4 + size.x / 2.0, 4 + size.y + 0.5)
	runner.check(Skirmish.pile_goal(open, open.sources[0]) == south, "FOG44 an open pile is searched from its south side, got %s" % str(Skirmish.pile_goal(open, open.sources[0])))
	var rows: Array = []
	for y in range(4 + size.y + 1): rows.append(("#" if y == 4 + size.y else ".").repeat(4 + size.x + 2))
	var walled: Dictionary = pile_map(rows)
	var goal: Vector2 = Skirmish.pile_goal(walled, walled.sources[0])
	runner.check(goal == Vector2(4 + size.x / 2.0, 3.5), "FOG44 a pile with rock to the south is searched from the north, got %s" % str(goal))
	rows.pop_back()
	var edge: Dictionary = pile_map(rows)
	goal = Skirmish.pile_goal(edge, edge.sources[0])
	runner.check(goal == Vector2(4 + size.x / 2.0, 3.5), "FOG44 a pile against the bottom edge is searched from the north, got %s" % str(goal))
	return true

func test_bot_build_spot_skips_rock(runner) -> bool:
	var rows: Array = []
	for y in range(12): rows.append(".".repeat(12))
	var open: Dictionary = pile_map(rows)
	var near: Vector2 = Skirmish.build_spot(open, "usa_barracks", Vector2i(5, 5), [2.5, 5.5])
	runner.check(near == Vector2(4.5, 5.5), "FOG45 the builder walks to the open cell beside the site nearest to it, got %s" % str(near))
	rows[5] = "....#......."
	var walled: Dictionary = pile_map(rows)
	var spot: Vector2 = Skirmish.build_spot(walled, "usa_barracks", Vector2i(5, 5), [2.5, 5.5])
	runner.check(spot != Vector2(4.5, 5.5) and Construction.perimeter("usa_barracks", Vector2i(5, 5)).has(Vector2i(spot.floor())), "FOG45 a rock on the nearest cell beside the site sends the builder to another side cell, got %s" % str(spot))
	return true

func test_fog_check_edges(runner) -> bool:
	var state: Dictionary = build_world()
	var fresh: Dictionary = preview_at(state, Vector2i(12, 10))
	runner.check(fresh.ok, "FOG46 a builder spawned this tick already lights its site for the preview, got %s" % str(fresh))
	stepped(state.sim, 2)
	var spawn: Dictionary = {"sim": state.sim, "builder": state.sim.spawn(1, Vector2(1.5, 10.5), SCOUT)}
	stepped(state.sim, 1)
	var off: Dictionary = preview_at(spawn, Vector2i(-1, 10))
	runner.check(not off.ok and off.error != NOT_SEEN_SITE, "FOG46 a footprint partly off the map with its map cells lit keeps the map-edge refusal, got %s" % str(off))
	return true

func test_shot_events_carry_impact(runner) -> bool:
	var sim = Fixture.reveal(world())
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var rifle: int = sim.spawn(1, Vector2(10.5, 20.5), "usa_rifle_infantry")
	sim.spawn(2, Vector2(13.5, 10.5), "usa_builder")
	sim.spawn(2, Vector2(12.5, 20.5), "usa_builder")
	var seen: Dictionary = {}
	for index in range(300):
		sim.step()
		for event: Dictionary in sim.combat_events():
			if event.type == "shot" and not event.splash: seen[event.attacker_id] = event.get("impact")
	runner.check(seen.get(tank) == true and seen.get(rifle) == false, "FOG47 a cannon shot carries impact true and a rifle shot false, got tank %s rifle %s" % [str(seen.get(tank)), str(seen.get(rifle))])
	return true

func test_last_seen_after_reveal_and_late_team(runner) -> bool:
	var sim = Simulation.new([], SIZE)
	sim.add_player(1, 0, "human", TA)
	sim.add_player(2, 0, "human", TB)
	Fixture.check_fog(sim)
	sim.spawn(1, Vector2(5.5, 5.5), "usa_rifle_infantry")
	var far: int = sim.spawn(2, Vector2(42.5, 42.5), "usa_rifle_infantry")
	sim.step()
	runner.check(last_seen_of(sim, far) == -1, "FOG29 fixture: the far enemy is unseen before the reveal")
	Fixture.reveal(sim)
	sim.step()
	runner.check(last_seen_of(sim, far) == sim.tick() - 1, "FOG29 revealing mid-match sees an enemy that never moved, got %d" % last_seen_of(sim, far))
	sim.add_player(3, 0, "ai", TC)
	sim.step()
	runner.check(sim.fog_mismatches() == 0, "FOG29 a team added after the units exist tracks them too, got %d mismatches" % sim.fog_mismatches())
	return true

func test_still_enemy_seen_by_arriving_viewer(runner) -> bool:
	var sim = world()
	var scout: int = sim.spawn(1, Vector2(4.5, 10.5), "usa_light_vehicle")
	var still: int = sim.spawn(2, Vector2(44.5, 10.5), "usa_rifle_infantry")
	sim.step()
	runner.check(last_seen_of(sim, still) == -1, "FOG30 fixture: the enemy starts out of sight")
	var sent: Dictionary = send_at(sim, 1, {"type": "move", "entity_ids": [scout], "target": [40.5, 10.5]})
	runner.check(sent.ok, "FOG30 fixture: move accepted, got %s" % sent)
	for index in range(400):
		sim.step()
		if visibility(sim, 1, still) == "visible": break
	runner.check(last_seen_of(sim, still) == sim.tick() - 1, "FOG30 an enemy that never moved is seen the tick a viewer's disc reaches its cell, got %d at tick %d" % [last_seen_of(sim, still), sim.tick()])
	runner.check(sim.fog_mismatches() == 0, "FOG30 the rebuild agrees, got %d mismatches" % sim.fog_mismatches())
	return true

const TRACE_FOG := 314632987
const TRACE_DIGEST := "08e2fad0483bd90f"

func test_fog_trace_of_moving_dying_and_new_viewers(runner) -> bool:
	var sim = world()
	var walker: int = sim.spawn(1, Vector2(6.5, 6.5), "usa_light_vehicle")
	var mover: int = sim.spawn(2, Vector2(40.5, 8.5), "usa_rifle_infantry")
	var rifles: Array = [sim.spawn(2, Vector2(24.5, 24.5), "usa_rifle_infantry"), sim.spawn(3, Vector2(25.5, 25.5), "usa_rifle_infantry"), sim.spawn(3, Vector2(26.5, 24.5), "usa_tank")]
	sim.spawn(1, Vector2(23.5, 26.5), SCOUT)
	Fixture.send(sim, {"type": "move", "entity_ids": [walker], "target": [38.5, 40.5], "player": 1})
	Fixture.send(sim, {"type": "move", "entity_ids": [mover], "target": [8.5, 36.5], "player": 2})
	var trace: int = 0
	var start: int = sim.snapshot().entities.size()
	for tick in 330:
		if tick == 40: sim.remove_object(mover)
		if tick == 60: Fixture.add_completed(sim, 3, "usa_barracks", Vector2i(36, 30))
		if tick == 90: sim.spawn(1, Vector2(30.5, 6.5), "usa_light_vehicle")
		if tick == 120: sim.remove_object(walker)
		if tick == 150: Fixture.send(sim, {"type": "move", "entity_ids": [sim.spawn(2, Vector2(5.5, 44.5), SCOUT)], "target": [44.5, 44.5], "player": 2})
		sim.step()
		trace = hash([trace, grid(sim, TA), grid(sim, TB), grid(sim, TC), sim.fog_cell_updates(), sim.tick_hash()]) & 0xFFFFFFFF
	var digest: String = StateHash.digest(sim.snapshot())
	runner.check(sim.fog_mismatches() == 0, "FOG46 the rebuild agrees on every tick's end state, got %d" % sim.fog_mismatches())
	runner.check(sim.snapshot().entities.size() < start, "FOG46 fixture: a unit died to fire, beyond the two removed and with two spawned")
	runner.check(trace == TRACE_FOG and digest == TRACE_DIGEST, "FOG46 the per-tick fog trace and final digest match the pins (they fold in tick_hash and the digest, so a re-pin is expected after an intended change to movement, combat or production): got %d and %s" % [trace, digest])
	return true
