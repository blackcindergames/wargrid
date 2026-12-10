@warning_ignore_start("untyped_declaration")
extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Fixture = preload("res://tests/combat_fixture.gd")
const Groups = preload("res://tests/test_groups.gd")

func cases() -> Array[Callable]:
	return [test_chase_repaths_staggered, test_attack_chase, test_unreachable_attack, test_attack_move_resumes, test_attack_move_resume_keeps_slots, test_guard_retarget, test_pursuit_respects_reservations, test_new_attack_plans_immediately, test_unreachable_scan_target_dropped, test_boxed_in_unit_still_shoots, test_boxed_in_same_tick_orders, test_boxed_in_removals, test_walled_in_bot_lets_go, test_walled_in_attack_move_lets_go]

func _events(sim) -> Array:
	return sim.snapshot().combat_events

func _shots_by(events: Array, attacker: int) -> Array:
	var shots: Array = []
	for event in events:
		if event.type == "shot" and event.attacker_id == attacker:
			shots.append(event)
	return shots

func test_attack_chase(runner) -> bool:
	var sim = Fixture.world()
	var attacker: int = sim.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	var target: int = sim.spawn(2, Vector2(12.5, 2.5), "usa_builder")
	runner.check(Fixture.send(sim, {"type": "attack", "entity_ids": [attacker], "target_id": target}).ok, "A1 attack accepted")
	var first_shot: int = -1
	for tick in range(600):
		var before: Array = Fixture.object(sim, attacker).position
		sim.step()
		var after: Array = Fixture.object(sim, attacker).position
		var shots: Array = _shots_by(_events(sim), attacker)
		if not shots.is_empty():
			runner.check(before == after, "A1 never shoots on a tick it moved")
			first_shot = tick
			break
	runner.check(first_shot > 0, "A1 shoots only after closing the distance")
	var attacker_pos: Array = Fixture.object(sim, attacker).position
	var target_pos: Array = Fixture.object(sim, target).position
	runner.check(Combat.edge_gap(Fixture.object(sim, attacker), Fixture.object(sim, target)) <= 3.9 + 1e-6, "A1 fires from inside rifle range")
	runner.check(Vector2i(Vector2(attacker_pos[0], attacker_pos[1]).floor()) != Vector2i(Vector2(target_pos[0], target_pos[1]).floor()), "A1 never enters the target cell")
	var old_destination: Variant = Fixture.object(sim, attacker).destination
	runner.check(Fixture.send(sim, {"player": 2, "type": "move", "entity_ids": [target], "target": [12.5, 14.5]}).ok, "A1 target relocation accepted")
	var refreshed: int = -1
	for tick in range(40):
		sim.step()
		var destination: Variant = Fixture.object(sim, attacker).destination
		if destination != null and destination != old_destination:
			refreshed = tick
			break
	runner.check(refreshed != -1 and refreshed <= 22, "A1 pursuit refresh within 15 ticks of the target leaving reach (the target's 3-tick start and infantry ramp add 6)")
	var second: int = sim.spawn(1, Vector2(2.5, 3.5), "usa_rifle_infantry")
	runner.check(Fixture.send(sim, {"type": "attack", "entity_ids": [attacker, second], "target_id": target}).ok, "A1 two attackers")
	sim.step()
	var state: Dictionary = sim.snapshot()
	var seen := {}
	for id in state.path_queue:
		runner.check(not seen.has(id), "A1 no duplicate path queue entry")
		seen[id] = true
	var a: Variant = Fixture.object(sim, attacker).destination
	var b: Variant = Fixture.object(sim, second).destination
	runner.check(a == null or b == null or a != b, "A1 distinct pursuit destinations")
	var pair = Fixture.world()
	var left: int = pair.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	var right: int = pair.spawn(1, Vector2(2.5, 3.5), "usa_rifle_infantry")
	var far: int = pair.spawn(2, Vector2(20.5, 10.5), "usa_builder")
	Fixture.send(pair, {"type": "attack", "entity_ids": [left, right], "target_id": far})
	pair.step()
	var da: Variant = Fixture.object(pair, left).destination
	var db: Variant = Fixture.object(pair, right).destination
	runner.check(da != null and db != null and da != db, "A1 two fresh attackers get unique firing cells")
	return true

func test_unreachable_attack(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in range(32):
		wall.append(Vector2i(16, y))
	var sim = Simulation.new(wall, Vector2i(32, 32))
	var attacker: int = sim.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	var target: int = sim.spawn(2, Vector2(28.5, 2.5), "usa_builder")
	var full_hp: int = Fixture.object(sim, target).hp
	Fixture.send(sim, {"type": "attack", "entity_ids": [attacker], "target_id": target})
	var blocked_tick: int = -1
	var retry_tick: int = -1
	var enqueued_after_block: int = 0
	for tick in range(90):
		sim.step()
		var unit: Dictionary = Fixture.object(sim, attacker)
		if blocked_tick == -1 and unit.status == "blocked":
			blocked_tick = tick
			retry_tick = unit.combat.repath_tick
		elif blocked_tick != -1 and tick < retry_tick:
			if sim.snapshot().path_queue.has(attacker): enqueued_after_block += 1
			runner.check(sim.combat_work() <= 2, "A2 no replanning work during the retry interval")
	runner.check(blocked_tick != -1, "A2 unreachable target ends blocked")
	runner.check(enqueued_after_block == 0, "A2 no path request during the retry interval")
	runner.check(Fixture.object(sim, target).hp == full_hp, "A2 target untouched")
	var none: Array[Vector2i] = []
	runner.check(sim.replace_blocked_cells(none).ok, "A2 wall removed")
	var progressed: bool = false
	for tick in range(90):
		sim.step()
		var unit: Dictionary = Fixture.object(sim, attacker)
		if unit.status == "moving" or unit.status == "path_pending":
			progressed = true
			break
	runner.check(progressed, "A2 opening the wall lets the attack progress at the next retry")
	var many := Simulation.new([], Vector2i(32, 32))
	var counting := Groups.CountingNavigation.new([], Vector2i(32, 32))
	many._navigation = counting
	var victim: int = many.spawn(2, Vector2(28.5, 16.5), "usa_builder")
	var ids: Array = []
	for i in range(20):
		@warning_ignore("integer_division")
		ids.append(many.spawn(1, Vector2(2.5 + i % 5, 2.5 + i / 5), "usa_rifle_infantry"))
	Fixture.send(many, {"type": "attack", "entity_ids": ids, "target_id": victim})
	var most_searches: int = 0
	for tick in range(30):
		counting.sizes.clear()
		many.step()
		var sizes: Array[int] = counting.sizes
		most_searches = maxi(most_searches, sizes.size())
		var spent: int = 0
		for size in sizes: spent += size
		runner.check(sizes.is_empty() or spent - sizes.back() < Simulation.PATH_CELLS_PER_TICK, "A2 a tick starts no search after its route cells reach the budget")
	runner.check(most_searches > 8, "A2 a long queue is served by route cells, not capped at 8 searches a tick (most in one tick: %d)" % most_searches)
	var late: int = many.spawn(1, Vector2(1.5, 20.5), "usa_rifle_infantry")
	Fixture.send(many, {"type": "attack", "entity_ids": [late], "target_id": victim})
	many.step()
	Fixture.send(many, {"type": "stop", "entity_ids": [late]})
	many.step()
	runner.check(not many.snapshot().path_queue.has(late), "A2 stop removes a queued path")
	return true

func _run_to_first_shot(sim: RefCounted, attacker: int, limit: int) -> int:
	for tick in range(limit):
		sim.step()
		if not _shots_by(_events(sim), attacker).is_empty(): return tick
	return -1

func test_attack_move_resumes(runner) -> bool:
	var sim = Fixture.world()
	var attacker: int = sim.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	var enemy: int = sim.spawn(2, Vector2(9.5, 4.5), "usa_builder")
	runner.check(Fixture.send(sim, {"type": "attack_move", "entity_ids": [attacker], "target": [20.5, 2.5]}).ok, "M1 attack_move accepted")
	runner.check(_run_to_first_shot(sim, attacker, 400) > 0, "M1 in-range enemy interrupts the advance")
	var halted: Dictionary = Fixture.object(sim, attacker)
	runner.check(halted.status == "idle" and halted.destination == [20.5, 2.5] and halted.combat.mode == "attack_move" and halted.combat.goal == [20.5, 2.5], "M1 halted keeps the goal")
	runner.check(sim.remove_object(enemy).ok, "M1 enemy removed through public API")
	sim.step()
	runner.check(sim.allocation_calls() == 0, "M1 resume reuses the slot without allocation")
	var resumed: Dictionary = Fixture.object(sim, attacker)
	runner.check(resumed.combat.target_id == null and resumed.destination == [20.5, 2.5] and (resumed.status == "path_pending" or resumed.status == "moving"), "M1 resumes the original goal, not the enemy position")
	for tick in range(900):
		sim.step()
		if Fixture.object(sim, attacker).status == "arrived": break
	sim.step()
	var arrived: Dictionary = Fixture.object(sim, attacker)
	runner.check(arrived.position == [20.5, 2.5] and arrived.combat.mode == "guard" and arrived.combat.goal == null, "M1 goal arrival switches to guard")
	var plain = Fixture.world()
	var scout: int = plain.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	var scout_mate: int = plain.spawn(1, Vector2(2.5, 3.5), "usa_rifle_infantry")
	var move = Fixture.world()
	var walker: int = move.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	var walker_mate: int = move.spawn(1, Vector2(2.5, 3.5), "usa_rifle_infantry")
	Fixture.send(plain, {"type": "attack_move", "entity_ids": [scout, scout_mate], "target": [12.5, 8.5]})
	Fixture.send(move, {"type": "move", "entity_ids": [walker, walker_mate], "target": [12.5, 8.5]})
	plain.step()
	move.step()
	runner.check(Fixture.object(plain, scout).destination == Fixture.object(move, walker).destination and Fixture.object(plain, scout_mate).destination == Fixture.object(move, walker_mate).destination, "M1 quiet attack_move allocates like move")
	var pass_by = Fixture.world()
	var mover: int = pass_by.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	pass_by.spawn(2, Vector2(18.5, 5.5), "usa_builder")
	Fixture.send(pass_by, {"type": "move", "entity_ids": [mover], "target": [20.5, 2.5]})
	var arrival: int = -1
	var first_shot: int = -1
	for tick in range(900):
		pass_by.step()
		if arrival == -1 and Fixture.object(pass_by, mover).status == "arrived": arrival = tick
		if first_shot == -1 and not _shots_by(_events(pass_by), mover).is_empty(): first_shot = tick
		if first_shot != -1: break
	runner.check(arrival != -1 and first_shot > arrival, "M1 ordinary move never fires before arrival")
	var group = Fixture.world()
	var ids: Array = []
	for i in range(6):
		ids.append(group.spawn(1, Vector2(2.5, 2.5 + i), "usa_rifle_infantry"))
	var victim: int = group.spawn(2, Vector2(7.5, 4.5), "usa_builder")
	Fixture.send(group, {"type": "attack_move", "entity_ids": ids, "target": [24.5, 6.5]})
	var engaged: bool = false
	for tick in range(400):
		group.step()
		if not group.snapshot().combat_events.is_empty():
			engaged = true
			break
	runner.check(engaged, "M1 group engages")
	group.remove_object(victim)
	group.step()
	var destinations := {}
	for entity in group.snapshot().entities:
		if entity.destination != null: destinations[entity.destination] = true
	runner.check(destinations.size() == ids.size(), "M1 resumed group gets unique destinations")
	return true

func test_attack_move_resume_keeps_slots(runner) -> bool:
	var sim = Fixture.world()
	var enemy: int = sim.spawn(2, Vector2(8.5, 8.5), "usa_builder")
	var group_a: Array = []
	for at in [Vector2(6.5, 7.5), Vector2(6.5, 8.5), Vector2(6.5, 9.5), Vector2(10.5, 7.5), Vector2(10.5, 8.5), Vector2(10.5, 9.5)]:
		group_a.append(sim.spawn(1, at, "usa_rifle_infantry"))
	var group_b: Array = [sim.spawn(1, Vector2(8.5, 6.5), "usa_rifle_infantry"), sim.spawn(1, Vector2(8.5, 10.5), "usa_rifle_infantry")]
	Fixture.send(sim, {"type": "attack_move", "entity_ids": group_a, "target": [20.5, 8.5]})
	Fixture.send(sim, {"type": "attack_move", "entity_ids": group_b, "target": [2.5, 20.5]})
	sim.step()
	var halted: int = 0
	for entity in sim.snapshot().entities:
		if entity.owner == 1 and entity.status == "idle" and entity.combat.target_id == enemy: halted += 1
	runner.check(halted == 8, "B1 all eight halt on the same enemy")
	var kept := {}
	for entity in sim.snapshot().entities:
		if entity.owner == 1: kept[entity.id] = entity.destination
	var distinct := {}
	for destination in kept.values(): distinct[destination] = true
	runner.check(not kept.values().has(null) and distinct.size() == 8, "B1 halted units keep eight unique destinations")
	sim.remove_object(enemy)
	sim.step()
	runner.check(sim.allocation_calls() == 0, "B1 resume allocates nothing, got " + str(sim.allocation_calls()))
	for entity in sim.snapshot().entities:
		if entity.owner == 1: runner.check(entity.destination == kept[entity.id] and (entity.status == "path_pending" or entity.status == "moving"), "B1 unit resumes toward its unchanged slot")
	sim.step()
	runner.check(sim.allocation_calls() == 0, "B1 counter resets each step")
	return true

func test_guard_retarget(runner) -> bool:
	var sim = Fixture.world()
	sim.add_player(1, 0, "ai")
	var guard: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_rifle_infantry")
	var leaving: int = sim.spawn(2, Vector2(13.5, 10.5), "usa_builder")
	var staying: int = sim.spawn(2, Vector2(10.5, 13.9), "usa_builder")
	sim.step()
	runner.check(Fixture.object(sim, guard).combat.target_id == leaving, "G2 nearest enemy acquired first")
	sim._entities[leaving].position = [17.5, 10.5]
	var dropped_shots: bool = false
	sim.step()
	for event in _shots_by(_events(sim), guard): dropped_shots = dropped_shots or event.target_id == leaving
	runner.check(not dropped_shots, "G2 never fires at a kept target 7 cells away, beyond weapon range 4")
	runner.check(Fixture.object(sim, guard).combat.target_id == leaving, "G2 keeps the acquired target after it leaves the radius")
	runner.check(Fixture.object(sim, guard).combat.mode == "guard", "G2 guard stays in guard while chasing")
	return true

func test_pursuit_respects_reservations(runner) -> bool:
	var sim = Fixture.world()
	var reserver: int = sim.spawn(1, Vector2(16.5, 3.5), "usa_light_vehicle")
	sim.spawn(1, Vector2(17.5, 10.5), "usa_light_vehicle")
	var attacker: int = sim.spawn(1, Vector2(2.5, 10.5), "usa_rifle_infantry")
	var target: int = sim.spawn(2, Vector2(20.5, 10.5), "usa_builder")
	Fixture.send(sim, {"type": "move", "entity_ids": [reserver], "target": [16.5, 10.5]})
	Fixture.send(sim, {"type": "attack", "entity_ids": [attacker], "target_id": target})
	sim.step()
	runner.check(Fixture.object(sim, reserver).destination == [16.5, 10.5], "P2 nearest firing cell is reserved")
	runner.check(Fixture.object(sim, attacker).destination == [16.5, 9.5], "P2 skips reserved and occupied cells, ties by y")
	var release = Fixture.world()
	var first: int = release.spawn(1, Vector2(2.5, 10.5), "usa_rifle_infantry")
	var second: int = release.spawn(1, Vector2(1.5, 10.5), "usa_rifle_infantry")
	var moving: int = release.spawn(2, Vector2(20.5, 10.5), "usa_light_vehicle")
	Fixture.send(release, {"type": "attack", "entity_ids": [first], "target_id": moving})
	release.step()
	while release.tick() < Fixture.object(release, first).combat.repath_tick: release.step()
	runner.check(Fixture.object(release, first).destination == [16.5, 10.5], "P2 first attacker holds the old firing cell")
	release._entities[moving].position = [20.5, 0.5]
	var still: int = release.spawn(2, Vector2(20.5, 10.5), "usa_builder")
	runner.check(still > 0, "P2 stationary second target spawned")
	Fixture.send(release, {"type": "attack", "entity_ids": [second], "target_id": still})
	release.step()
	runner.check(Fixture.object(release, first).destination != [16.5, 10.5], "P2 first attacker re-picks for its moving target")
	runner.check(Fixture.object(release, second).destination == [16.5, 10.5], "P2 released cell is available later in the same tick")
	return true

func test_new_attack_plans_immediately(runner) -> bool:
	var sim = Fixture.world()
	var attacker: int = sim.spawn(1, Vector2(2.5, 10.5), "usa_rifle_infantry")
	var first: int = sim.spawn(2, Vector2(20.5, 10.5), "usa_builder")
	var second: int = sim.spawn(2, Vector2(2.5, 28.5), "usa_builder")
	Fixture.send(sim, {"type": "attack", "entity_ids": [attacker], "target_id": first})
	for tick in range(5): sim.step()
	runner.check(Fixture.object(sim, attacker).combat.repath_tick == Combat.REPATH_TICKS - attacker % Combat.REPATH_TICKS, "N1 chase refresh scheduled")
	Fixture.send(sim, {"type": "attack", "entity_ids": [attacker], "target_id": second})
	sim.step()
	var unit: Dictionary = Fixture.object(sim, attacker)
	runner.check(unit.destination != null and Vector2(unit.destination[0], unit.destination[1]).distance_to(Vector2(2.5, 28.5)) <= 4.0, "N1 new attack picks a firing cell on its first tick")
	runner.check(unit.combat.repath_tick == 5 + Combat.REPATH_TICKS - (5 + attacker) % Combat.REPATH_TICKS, "N1 new attack restarts the refresh interval")
	return true

func test_unreachable_scan_target_dropped(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in range(32):
		wall.append(Vector2i(3, y))
	var sim = Simulation.new(wall, Vector2i(32, 32))
	sim.add_player(1, 0, "ai")
	var walker: int = sim.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry")
	sim.spawn(2, Vector2(7.5, 2.5), "usa_builder")
	var goal := [2.5, 20.5]
	Fixture.send(sim, {"type": "attack_move", "entity_ids": [walker], "target": goal})
	var stuck: bool = false
	for tick in range(1500):
		sim.step()
		var unit: Dictionary = Fixture.object(sim, walker)
		stuck = stuck or (unit.status == "blocked" and unit.combat.target_id != null)
		if Vector2(unit.position[0], unit.position[1]).distance_to(Vector2(goal[0], goal[1])) < 1.0: break
	var end: Dictionary = Fixture.object(sim, walker)
	runner.check(not stuck, "U1 a scan target with no firing cell is dropped, not held while blocked")
	runner.check(Vector2(end.position[0], end.position[1]).distance_to(Vector2(goal[0], goal[1])) < 1.0, "U1 attack_move still reaches its goal past an unreachable enemy")
	return true

func _boxed_in(controller: String, foe_at: Vector2 = Vector2(12.0, 10.5), foe_kind: String = "usa_builder") -> Array:
	var walls: Array[Vector2i] = []
	for y in range(9, 12):
		for x in range(9, 12):
			if Vector2i(x, y) != Vector2i(10, 10): walls.append(Vector2i(x, y))
	var sim = Simulation.new(walls, Vector2i(32, 32))
	sim.add_player(1, 0, controller)
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var foe: int = sim.spawn(2, foe_at, foe_kind)
	Fixture.send(sim, {"type": "move", "entity_ids": [tank], "target": [25.5, 10.5]})
	sim.step()
	return [sim, tank, foe]

func _shot_within(sim, shooter: int, ticks: int) -> bool:
	for tick in range(ticks):
		sim.step()
		if not _shots_by(_events(sim), shooter).is_empty(): return true
	return false

func test_boxed_in_unit_still_shoots(runner) -> bool:
	var world: Array = _boxed_in("human")
	runner.check(Fixture.object(world[0], world[1]).status == "blocked", "P29 the walled-in tank ends its move blocked")
	runner.check(_shot_within(world[0], world[1], 120), "P29 a walled-in tank shoots an enemy 1.5 cells away")
	return true

func _damaged_within(sim, foe: int, ticks: int) -> bool:
	var before: int = Fixture.object(sim, foe).hp
	for tick in range(ticks):
		sim.step()
		if not sim._entities.has(foe) or Fixture.object(sim, foe).hp < before: return true
	return false

func test_boxed_in_same_tick_orders(runner) -> bool:
	var orders := {
		"move": {"type": "move", "target": [20.5, 20.5]},
		"stop": {"type": "stop"},
		"attack": {"type": "attack", "target": "foe"},
		"attack_move": {"type": "attack_move", "target": [20.5, 20.5]},
	}
	for name in orders:
		var world: Array = _boxed_in("human")
		var sim = world[0]
		var payload: Dictionary = orders[name].duplicate()
		payload.entity_ids = [world[1]]
		if str(payload.get("target")) == "foe":
			payload.target_id = world[2]
			payload.erase("target")
		runner.check(Fixture.send(sim, payload).ok, "P29 the %s order is accepted" % name)
		runner.check(_damaged_within(sim, world[2], 90), "P29 same tick as " + name + ": the boxed-in tank still hits the enemy in reach")
	return true

func test_boxed_in_removals(runner) -> bool:
	var world: Array = _boxed_in("human")
	var sim = world[0]
	sim.remove_object(world[2])
	sim.step()
	var unit: Dictionary = Fixture.object(sim, world[1])
	runner.check(unit.combat.target_id == null and unit.status == "blocked", "P29 the enemy removed: the tank keeps no target and stays blocked")
	var fresh: int = sim.spawn(2, Vector2(12.0, 10.5), "usa_builder")
	runner.check(_damaged_within(sim, fresh, 90), "P29 a boxed-in tank shoots the next enemy that walks up")
	var other: Array = _boxed_in("human")
	Fixture.send(other[0], {"type": "stop", "entity_ids": [other[1]]})
	other[0].remove_object(other[1])
	other[0].step()
	runner.check(not other[0]._entities.has(other[1]) and other[0]._chases.is_empty(), "P29 the tank removed the tick it is ordered to stop leaves no chase behind")
	return true

func test_walled_in_bot_lets_go(runner) -> bool:
	var world: Array = _boxed_in("ai", Vector2(17.9, 10.5))
	var sim = world[0]
	var acquired: bool = false
	var stuck: bool = false
	for tick in range(300):
		sim.step()
		var unit: Dictionary = Fixture.object(sim, world[1])
		acquired = acquired or unit.combat.repath_tick - sim.tick() > Combat.REPATH_TICKS
		stuck = stuck or (unit.status == "blocked" and unit.combat.target_id != null)
	runner.check(acquired, "P29 the bot tank behind its own wall picks the unreachable enemy up")
	runner.check(not stuck, "P29 the bot tank behind its own wall lets go of the enemy it cannot reach")
	return true

func test_walled_in_attack_move_lets_go(runner) -> bool:
	var world: Array = _boxed_in("human")
	var sim = world[0]
	Fixture.send(sim, {"type": "attack_move", "entity_ids": [world[1]], "target": [25.5, 10.5]})
	var far: int = sim.spawn(2, Vector2(19.5, 10.5), "usa_builder")
	var killed: bool = false
	var stuck: bool = false
	for tick in range(400):
		sim.step()
		var unit: Dictionary = Fixture.object(sim, world[1])
		killed = killed or not sim._entities.has(world[2])
		stuck = stuck or (killed and unit.status == "blocked" and unit.combat.target_id == far)
	runner.check(killed, "P29 the walled-in attack-move tank kills the enemy in reach")
	runner.check(not stuck, "P29 the walled-in attack-move tank lets go of the enemy it cannot reach")
	return true

func test_chase_repaths_staggered(runner) -> bool:
	var sim = Fixture.world()
	var ids: Array = []
	for i in range(20):
		@warning_ignore("integer_division")
		ids.append(sim.spawn(1, Vector2(1.5 + i % 5, 1.5 + i / 5), "usa_rifle_infantry"))
	var target: int = sim.spawn(2, Vector2(28.5, 10.5), "usa_builder")
	runner.check(Fixture.send(sim, {"type": "attack", "entity_ids": ids, "target_id": target}).ok, "RP1 attack accepted")
	sim.step()
	var last: Dictionary = {}
	for id in ids: last[id] = Fixture.object(sim, id).combat.repath_tick
	var replan_ticks: Dictionary = {}
	for tick in range(Combat.REPATH_TICKS * 2):
		sim.step()
		for id in ids:
			var now: int = Fixture.object(sim, id).combat.repath_tick
			if now != last[id] and tick >= Combat.REPATH_TICKS:
				replan_ticks[sim.tick()] = true
			last[id] = now
	runner.check(replan_ticks.size() >= 4, "RP1 chasers re-plan on at least 4 distinct ticks in one window, got %d" % replan_ticks.size())
	return true
