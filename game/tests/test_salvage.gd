@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fixture = preload("res://tests/combat_fixture.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Salvage = preload("res://scripts/simulation/salvage.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const BotRules = preload("res://tests/test_bot_rules.gd")

func cases() -> Array[Callable]:
	return [test_weapon_tiers_share_range, test_crate_drop_rules, test_killer_is_first_lethal_shot, test_crate_expires, test_weapon_salvager_tiers,test_scrap_tank_cadence, test_money_salvagers, test_salvage_same_tick_cases, test_pickup_splash_vs_infantry, test_crate_drops_when_killer_dies_same_volley, test_crate_in_fog_not_in_view, test_taker_priority, test_salvage_event, test_fetch_and_return, test_fetch_range_and_eligibility, test_fetch_choices, test_fetch_cancelled_by_order, test_fetch_ends_when_crate_goes, test_fetch_yields_to_combat, test_fetch_after_moving, test_fetch_gives_up_on_unreachable_crate, test_retaliation_keeps_home, test_fetch_waits_for_calm, test_fetch_blocked_by_enemies, test_fetch_is_not_an_order, test_fetch_home_and_darkness, test_bot_salvager_beside_a_crate_is_not_recalled, test_bot_recall_rules_for_a_salvager_beside_a_crate, test_fetcher_shot_from_beyond_its_reach_retaliates, test_claim_of_an_unseen_unit_is_not_shown, test_unseen_claim_does_not_block_a_fetch, test_fetch_ends_when_the_top_tier_is_reached, test_team_wave_does_not_count_a_mate_that_is_salvaging, test_armed_pickup_rocket_tier_is_cancelled, test_blocked_chase_does_not_fail_the_crate]

# P22: a crate on a grey cell stays out of the team's view, or the fog would show where a vehicle died.
func test_crate_in_fog_not_in_view(runner) -> bool:
	var sim = EconomyFixture.check_fog(Simulation.new([], Vector2i(48, 48)))
	sim.add_player(1, 0, "human", 11)
	sim.add_player(2, 0, "human", 12)
	sim.spawn(1, Vector2(10.5, 10.5), "usa_builder")
	sim.step()
	sim._crates.append({"cell": [10, 11], "until": 500})
	sim._crates.append({"cell": [40, 40], "until": 500})
	var cells: Array = sim.view_state(11).get("crates", []).map(func(crate: Dictionary) -> Array: return crate.cell)
	runner.check(cells == [[10, 11]], "Sv7 the team's view lists only the crate on a lit cell, got %s" % [cells])
	runner.check(sim.view_state().crates.size() == 2 and not sim.view_state(12).has("crates"), "Sv7 the unfiltered view keeps both; a team that sees neither gets no crates key")
	return true

func _crate_cell(sim, cell: Array) -> void:
	sim._crates.append({"cell": cell, "until": sim.tick() + 900})

func _combat(sim, id: int) -> Dictionary:
	return sim.snapshot().entities.filter(func(row: Dictionary) -> bool: return row.id == id)[0].combat

func _goal(sim, id: int) -> Variant:
	return _combat(sim, id).goal

func _tier(sim, id: int) -> int:
	return _combat(sim, id).tier

# Spawns idle units so the next salvager gets an id 15 higher, scanning on the same tick as the first.
func _fill(sim, count: int) -> void:
	for index in count: sim.spawn(1, Vector2(25.5, 2.5 + index), "usa_rifle_infantry")

func _run_until(sim, limit: int, done: Callable) -> int:
	for tick in range(limit):
		if done.call(): return tick
		sim.step()
	return limit

func _at(sim, id: int, point: Vector2, within: float) -> bool:
	return Vector2(sim._entities[id].position[0], sim._entities[id].position[1]).distance_to(point) <= within

func _cells(sim) -> Array:
	return _crates(sim).map(func(c: Dictionary) -> Array: return c.cell)

# The tick whose step starts the fetch of a lone tank at (10.5, 10.5) for a crate on cell [12, 10].
func _launch_tick() -> int:
	var probe = _world()
	var tank: int = probe.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(probe, [12, 10])
	_run_until(probe, 130, func() -> bool: return _goal(probe, tank) != null)
	return probe.tick() - 1

func test_taker_priority(runner) -> bool:
	var sim = _world()
	sim.spawn(1, Vector2(10.5, 10.5), "frc_rifle_infantry")
	var tank: int = sim.spawn(1, Vector2(10.5, 11.0), "frc_tank")
	var before: int = _credits(sim, 1)
	_crate_cell(sim, [10, 10])
	sim.step()
	runner.check(_tier(sim, tank) == 1 and _credits(sim, 1) == before and _crates(sim).is_empty(), "Sv10 two salvagers touch a crate: the weapon salvager below its top tier takes it before a lower-id money salvager")
	var capped = _world()
	var money: int = capped.spawn(1, Vector2(10.5, 10.5), "frc_rifle_infantry")
	var full: int = capped.spawn(1, Vector2(10.5, 11.0), "frc_tank")
	capped._entities[full].combat.tier = 1
	var cash: int = _credits(capped, 1)
	_crate_cell(capped, [10, 10])
	capped.step()
	var winners: Array = capped.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "salvage").map(func(e: Dictionary) -> int: return e.unit_id)
	runner.check(_tier(capped, full) == 1 and _credits(capped, 1) > cash and _crates(capped).is_empty() and winners == [money], "Sv10 a salvager at its top tier gets no priority: the lowest id takes the crate, got %s" % [winners])
	var pair = _world()
	var first: int = pair.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	var second: int = pair.spawn(1, Vector2(10.5, 11.0), "frc_light_vehicle")
	_crate_cell(pair, [10, 10])
	pair.step()
	runner.check(_tier(pair, first) == 1 and _tier(pair, second) == 0, "Sv10 two upgradable salvagers: the lowest id takes it")
	return true

func test_salvage_event(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_at(sim, tank)
	sim.step()
	var events: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "salvage")
	runner.check(events == [{"type": "salvage", "tick": sim.tick() - 1, "unit_id": tank, "credits": 0}], "Sv11 a tier-up raises one salvage event with credits 0, got %s" % [events])
	var before: int = _credits(sim, 1)
	_crate_at(sim, tank)
	sim.step()
	events = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "salvage")
	runner.check(events.size() == 1 and events[0].credits == _credits(sim, 1) - before and events[0].credits >= 25, "Sv11 a payout raises one salvage event with the credits paid, got %s" % [events])
	return true

func test_fetch_and_return(runner) -> bool:
	var sim = _world()
	var home := Vector2(10.5, 10.5)
	var tank: int = sim.spawn(1, home, "frc_tank")
	_crate_cell(sim, [12, 10])
	var took: int = _run_until(sim, 400, func() -> bool: return _crates(sim).is_empty())
	runner.check(took > 0 and took < 400 and _tier(sim, tank) == 1, "Sv12 an idle tier-0 tank 2 cells from a crate fetches it and tiers up (ticks %d)" % took)
	runner.check(not _at(sim, tank, home, 0.6) and _goal(sim, tank) != null, "Sv12 after the pickup it is still out, heading home")
	_run_until(sim, 400, func() -> bool: return _goal(sim, tank) == null)
	runner.check(_at(sim, tank, home, 0.6) and sim._entities[tank].combat.mode == "guard", "Sv12 it ends back where it stood, guarding, got %s" % [sim._entities[tank].position])
	var edge = _world()
	var rim: int = edge.spawn(1, home, "frc_tank")
	_crate_cell(edge, [13, 10])
	_run_until(edge, 400, func() -> bool: return _crates(edge).is_empty())
	runner.check(_tier(edge, rim) == 1, "Sv12 a crate centre exactly 3.0 cells away is in reach")
	return true

func test_fetch_range_and_eligibility(runner) -> bool:
	var sim = _world()
	var far: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	var capped: int = sim.spawn(1, Vector2(20.5, 10.5), "frc_tank")
	sim._entities[capped].combat.tier = 1
	var money: int = sim.spawn(1, Vector2(10.5, 20.5), "frc_rifle_infantry")
	var laborer: int = sim.spawn(1, Vector2(20.5, 20.5), "frc_builder")
	var usa: int = sim.spawn(1, Vector2(5.5, 5.5), "usa_tank")
	var spots: Dictionary = {}
	for id: int in [far, capped, money, laborer, usa]: spots[id] = sim._entities[id].position.duplicate()
	for cell: Array in [[14, 10], [22, 10], [12, 20], [22, 20], [7, 5]]: _crate_cell(sim, cell)
	EconomyFixture.steps(sim, 120)
	runner.check(spots.keys().all(func(id: int) -> bool: return sim._entities[id].position == spots[id]) and _crates(sim).size() == 5, "Sv13 out of reach, top tier, money salvagers and non-salvagers never fetch")
	var hub = _world()
	var building: int = EconomyFixture.add_completed(hub, 1, "frc_defence", Vector2i(10, 10))
	var inside: int = hub.spawn(1, Vector2(10.5, 12.5), "frc_tank")
	Fixture.send(hub, {"type": "enter", "entity_ids": [inside], "target_id": building})
	_run_until(hub, 300, func() -> bool: return hub._entities[inside].has("container_id"))
	runner.check(hub._entities[inside].has("container_id"), "Sv13 the tank is inside the hub")
	var at: Array = hub._entities[inside].position.duplicate()
	_crate_cell(hub, [floori(at[0]) + 2, floori(at[1])])
	EconomyFixture.steps(hub, 120)
	runner.check(_crates(hub).size() == 1 and _tier(hub, inside) == 0 and hub._entities[inside].position == at, "Sv13 a unit inside a container never fetches")
	return true

func test_fetch_choices(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(sim, [10, 13])
	_crate_cell(sim, [12, 10])
	_run_until(sim, 400, func() -> bool: return _crates(sim).size() < 2)
	runner.check(_cells(sim) == [[10, 13]] and _tier(sim, tank) == 1, "Sv14 with several crates in reach it takes the nearest, not the first listed")
	var ties = _world()
	ties.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(ties, [12, 10])
	_crate_cell(ties, [10, 12])
	_run_until(ties, 400, func() -> bool: return _crates(ties).size() < 2)
	runner.check(_cells(ties) == [[12, 10]], "Sv14 equidistant crates: cell order puts [10, 12] first")
	var duel = _world()
	var older: int = duel.spawn(1, Vector2(8.0, 10.5), "frc_tank")
	_fill(duel, 14)
	var nearer: int = duel.spawn(1, Vector2(10.5, 12.5), "frc_light_vehicle")
	_crate_cell(duel, [10, 10])
	_run_until(duel, 90, func() -> bool: return _goal(duel, nearer) != null or _goal(duel, older) != null)
	runner.check(_goal(duel, nearer) != null and _goal(duel, older) == null, "Sv14 two candidates for one crate: only the nearer goes, though it has the higher id")
	var staggered = _world()
	var pair_a: int = staggered.spawn(1, Vector2(8.5, 10.5), "frc_tank")
	var pair_b: int = staggered.spawn(1, Vector2(10.5, 12.5), "frc_tank")
	_crate_cell(staggered, [10, 10])
	EconomyFixture.steps(staggered, 85)
	runner.check((_goal(staggered, pair_a) != null) != (_goal(staggered, pair_b) != null), "Sv14 a crate another unit is already fetching is not fetched twice")
	var even = _world()
	var low: int = even.spawn(1, Vector2(8.5, 10.5), "frc_tank")
	_fill(even, 14)
	var high: int = even.spawn(1, Vector2(10.5, 12.5), "frc_light_vehicle")
	_crate_cell(even, [10, 10])
	_run_until(even, 90, func() -> bool: return _goal(even, low) != null or _goal(even, high) != null)
	runner.check(_goal(even, low) != null and _goal(even, high) == null, "Sv14 equally near: the lowest id goes")
	return true

func test_fetch_cancelled_by_order(runner) -> bool:
	var late = _world()
	var tank: int = late.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(late, [12, 10])
	_run_until(late, 130, func() -> bool: return _goal(late, tank) != null)
	runner.check(_goal(late, tank) != null, "Sv15 the tank is out fetching")
	Fixture.send(late, {"type": "move", "entity_ids": [tank], "target": [6.5, 10.5]})
	late.step()
	runner.check(_goal(late, tank) == null and late._entities[tank].combat.crate == null and late._entities[tank].combat.mode == "move", "Sv15 a move order during the fetch ends it and clears the crate")
	_run_until(late, 300, func() -> bool: return late._entities[tank].status == "idle")
	runner.check(_at(late, tank, Vector2(6.5, 10.5), 0.6) and _cells(late) == [[12, 10]] and _tier(late, tank) == 0, "Sv15 the unit follows the order; the crate stays")
	var twin = _world()
	var twin_tank: int = twin.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(twin, [12, 10])
	EconomyFixture.steps(twin, _launch_tick())
	Fixture.send(twin, {"type": "move", "entity_ids": [twin_tank], "target": [6.5, 10.5]})
	twin.step()
	runner.check(_goal(twin, twin_tank) == null and twin._entities[twin_tank].combat.mode == "move", "Sv15 an order arriving on the tick the fetch would start wins: no fetch")
	return true

func test_fetch_ends_when_crate_goes(runner) -> bool:
	var home := Vector2(10.5, 10.5)
	var sim = _world()
	var tank: int = sim.spawn(1, home, "frc_tank")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 130, func() -> bool: return _goal(sim, tank) != null)
	runner.check(_goal(sim, tank) != null, "Sv16 the tank is out fetching")
	sim._crates.clear()
	_run_until(sim, 400, func() -> bool: return _goal(sim, tank) == null)
	runner.check(_at(sim, tank, home, 0.6) and _tier(sim, tank) == 0, "Sv16 a crate that expires mid-fetch: the unit returns home with no tier-up")
	var rival = _world()
	var chaser: int = rival.spawn(1, home, "frc_tank")
	var other: int = rival.spawn(1, Vector2(20.5, 20.5), "frc_rifle_infantry")
	_crate_cell(rival, [12, 10])
	_run_until(rival, 130, func() -> bool: return _goal(rival, chaser) != null)
	runner.check(_goal(rival, chaser) != null, "Sv16 the tank is out fetching")
	rival._entities[other].position = [12.5, 10.5]
	var cash: int = _credits(rival, 1)
	rival.step()
	runner.check(_crates(rival).is_empty() and _credits(rival, 1) > cash, "Sv16 another unit takes the crate under the fetcher")
	_run_until(rival, 400, func() -> bool: return _goal(rival, chaser) == null)
	runner.check(_at(rival, chaser, home, 0.6) and _tier(rival, chaser) == 0, "Sv16 the fetcher returns home")
	var same = _world()
	var tank_b: int = same.spawn(1, home, "frc_tank")
	var holder: int = same.spawn(1, Vector2(20.5, 20.5), "frc_rifle_infantry")
	_crate_cell(same, [12, 10])
	EconomyFixture.steps(same, _launch_tick())
	same._entities[holder].position = [12.5, 10.5]
	same.step()
	runner.check(_crates(same).is_empty() and _goal(same, tank_b) == null, "Sv16 a crate taken on the tick the fetch would start is not fetched")
	return true

func test_fetch_yields_to_combat(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 130, func() -> bool: return _goal(sim, tank) != null)
	runner.check(_goal(sim, tank) != null, "Sv17 the tank is out fetching")
	var foe: int = sim.spawn(2, Vector2(8.5, 10.5), "usa_rifle_infantry")
	_quiet(sim, foe)
	sim._entities[foe].hp = 100000000
	_run_until(sim, 30, func() -> bool: return sim._entities[tank].combat.target_id != null)
	runner.check(sim._entities[tank].combat.target_id == foe and _goal(sim, tank) == null, "Sv17 a combat target ends the fetch and the tank fights")
	runner.check(_cells(sim) == [[12, 10]], "Sv17 the crate stays")
	var stood: Array = sim._entities[tank].position.duplicate()
	EconomyFixture.steps(sim, 60)
	runner.check(sim._entities[tank].position == stood and _cells(sim) == [[12, 10]] and _tier(sim, tank) == 0, "Sv17 the tank halts where it stood: it neither drives on to the crate nor goes home, got %s" % [sim._entities[tank].position])
	return true

func test_fetch_after_moving(runner) -> bool:
	var sim = _world()
	var home := Vector2(10.5, 10.5)
	var tank: int = sim.spawn(1, Vector2(6.5, 10.5), "frc_heavy_tank")
	Fixture.send(sim, {"type": "move", "entity_ids": [tank], "target": [home.x, home.y]})
	_run_until(sim, 300, func() -> bool: return sim._entities[tank].status == "arrived")
	runner.check(sim._entities[tank].status == "arrived", "Sv18 the tank finished a move")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 400, func() -> bool: return _crates(sim).is_empty())
	runner.check(_tier(sim, tank) == 1, "Sv18 a unit that finished a move order fetches a crate")
	_run_until(sim, 400, func() -> bool: return _goal(sim, tank) == null)
	runner.check(sim._entities[tank].status == "arrived" and _at(sim, tank, home, 0.6), "Sv18 it is back home with the status arrived")
	_crate_cell(sim, [10, 12])
	_run_until(sim, 400, func() -> bool: return _crates(sim).is_empty())
	runner.check(_tier(sim, tank) == 2, "Sv18 back home it fetches a second crate")
	return true

func _starts(sim, id: int, ticks: int) -> int:
	var starts: int = 0
	var out: bool = false
	for tick in range(ticks):
		sim.step()
		var now: bool = _goal(sim, id) != null
		if now and not out: starts += 1
		out = now
	return starts

func test_fetch_gives_up_on_unreachable_crate(runner) -> bool:
	var walls: Array[Vector2i] = []
	for dx in range(-1, 2):
		for dy in range(-1, 2): walls.append(Vector2i(12 + dx, 10 + dy))
	var sim = EconomyFixture.reveal(Simulation.new(walls, Vector2i(32, 32)))
	sim.add_player(1, 1000)
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(sim, [12, 10])
	runner.check(_starts(sim, tank, 600) == 1 and _tier(sim, tank) == 0 and _cells(sim) == [[12, 10]], "Sv19 a crate the unit cannot touch is tried once in 600 ticks, not again every scan")
	var retry: int = _starts(sim, tank, 290)
	runner.check(retry == 1, "Sv19 after the 600-tick skip the unit tries it once more, got %d starts" % retry)
	var slow = _world()
	var rover: int = slow.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(slow, [12, 10])
	_run_until(slow, 130, func() -> bool: return _goal(slow, rover) != null)
	slow._entities[rover].combat.fetch_until = slow.tick()
	var gave_up: int = slow.tick()
	EconomyFixture.steps(slow, 1)
	runner.check(slow._entities[rover].combat.crate == null and _cells(slow) == [[12, 10]], "Sv19 a trip not done within 150 ticks is given up: the unit turns home")
	_run_until(slow, 300, func() -> bool: return _goal(slow, rover) == null)
	EconomyFixture.steps(slow, 500)
	runner.check(_tier(slow, rover) == 0 and _goal(slow, rover) == null and slow.tick() - gave_up < 600, "Sv19 the crate it gave up on is skipped for 600 ticks")
	_run_until(slow, 400, func() -> bool: return _crates(slow).is_empty())
	runner.check(_tier(slow, rover) == 1, "Sv19 after the skip it fetches the crate")
	return true

func test_retaliation_keeps_home(runner) -> bool:
	var sim = _world()
	var home := Vector2(10.5, 10.5)
	var tank: int = sim.spawn(1, home, "frc_tank")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 130, func() -> bool: return _goal(sim, tank) != null)
	var foe: int = sim.spawn(2, Vector2(8.5, 14.5), "usa_rifle_infantry")
	sim._entities[tank].status = "arrived"
	sim._entities[tank].position = [12.5, 10.5]
	Combat._join_retaliation(sim, sim._entities[tank], sim._entities[foe])
	var combat: Dictionary = sim._entities[tank].combat
	runner.check(combat.mode == "retaliate" and combat.goal == [home.x, home.y] and combat.crate == null, "Sv20 a fetcher drawn into a retaliation still returns to where it stood, not the crate spot, got %s" % [combat.goal])
	return true

func _world() -> RefCounted:
	var sim = Fixture.world()
	sim.add_player(1, 1000)
	sim.add_player(2, 1000)
	return sim

func _crates(sim) -> Array:
	return sim.snapshot().get("crates", [])

func _credits(sim, player: int) -> int:
	return sim.snapshot().players.filter(func(p: Dictionary) -> bool: return p.id == player)[0].credits

func _quiet(sim, id: int) -> void:
	sim._entities[id].combat = null

func _attack(sim, ids: Array, target: int) -> void:
	Fixture.send(sim, {"type": "attack", "entity_ids": ids, "target_id": target})

func _landings(sim, attacker: int) -> Array:
	return sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "impact" and e.attacker_id == attacker)

func _shots(sim, attacker: int) -> Array:
	return sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "shot" and e.attacker_id == attacker)

# Runs until the victim is gone; returns the crates left.
func _kill(killers: Array, victim_kind: String, victim_hp: int = 1) -> Array:
	var sim = _world()
	var ids: Array = []
	for index in killers.size():
		ids.append(sim.spawn(1, Vector2(10.5 + index, 10.5), killers[index]))
	var victim: int = sim.spawn(2, Vector2(10.5, 13.5), victim_kind)
	_quiet(sim, victim)
	sim._entities[victim].hp = victim_hp
	_attack(sim, ids, victim)
	for tick in range(40):
		sim.step()
		if not sim._entities.has(victim): break
	return [sim, victim, _crates(sim)]

func test_weapon_tiers_share_range(runner) -> bool:
	var tiered: Array = Registry.units().filter(func(kind: String) -> bool: return Registry.kind(kind).has("weapon_tiers"))
	runner.check(tiered.size() == 3, "Sv1 three kinds have weapon tiers")
	for kind: String in tiered:
		var row: Dictionary = Registry.kind(kind)
		var weapons: Array = row.weapon_tiers.map(func(name: String) -> Dictionary: return CombatDefinitions.weapon(name))
		runner.check(row.weapon_tiers[0] == row.weapon, "Sv1 %s tier 0 is its weapon" % kind)
		runner.check(weapons.all(func(w: Dictionary) -> bool: return w.range == weapons[0].range), "Sv1 %s tiers share one range" % kind)
	return true

func test_crate_drop_rules(runner) -> bool:
	var run: Array = _kill(["frc_rifle_infantry"], "usa_light_vehicle")
	runner.check(run[2].size() == 1 and run[2][0].cell == [10, 13], "Sv2 an insurgent's kill drops one crate at the wreck's cell, got " + str(run[2]))
	var deaths: Array = run[0].snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "death")
	var life: int = run[2][0].until - deaths[0].tick if not run[2].is_empty() and not deaths.is_empty() else 0
	runner.check(life >= 900 and life <= 1050, "Sv2 the crate lives 900 to 1050 ticks, got %d" % life)
	runner.check(_kill(["usa_rifle_infantry"], "usa_light_vehicle")[2].is_empty(), "Sv2 a non-salvager's kill drops none")
	runner.check(_kill(["frc_rifle_infantry"], "usa_rifle_infantry")[2].is_empty(), "Sv2 infantry victims drop none")
	var sim = _world()
	var shooter: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_rifle_infantry")
	var barracks: int = EconomyFixture.add_completed(sim, 2, "usa_barracks", Vector2i(10, 13))
	sim._buildings[barracks].hp = 1
	_attack(sim, [shooter], barracks)
	for tick in range(40): sim.step()
	runner.check(not sim._buildings.has(barracks) and _crates(sim).is_empty(), "Sv2 building victims drop none")
	for hostile in [true, false]:
		var splash = _world()
		splash.add_player(3, 0, "human", 1)
		var pickup: int = splash.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
		splash._entities[pickup].combat.tier = 1
		var target: int = splash.spawn(2, Vector2(10.5, 15.5), "usa_tank")
		_quiet(splash, target)
		var casualty: int = splash.spawn(2 if hostile else 3, Vector2(10.5, 17.0), "usa_light_vehicle")
		_quiet(splash, casualty)
		splash._entities[casualty].hp = 1
		_attack(splash, [pickup], target)
		for tick in range(40): splash.step()
		runner.check(not splash._entities.has(casualty) and _crates(splash).size() == (1 if hostile else 0), "Sv2 a splash kill drops a crate only when the victim is hostile (hostile %s)" % hostile)
	return true

func test_killer_is_first_lethal_shot(runner) -> bool:
	var rifle_first: Array = _kill(["usa_rifle_infantry", "frc_rifle_infantry"], "usa_light_vehicle", 2000)
	runner.check(rifle_first[2].is_empty(), "Sv3 the first shot kills, from a non-salvager: no crate")
	var salvager_first: Array = _kill(["frc_rifle_infantry", "usa_rifle_infantry"], "usa_light_vehicle", 2000)
	runner.check(salvager_first[2].size() == 1, "Sv3 the first shot kills, from a salvager: a crate")
	var second_lethal: Array = _kill(["usa_rifle_infantry", "frc_rifle_infantry"], "usa_light_vehicle", 4000)
	runner.check(second_lethal[2].size() == 1, "Sv3 the second shot reaches the HP: the salvager is the killer")
	var other: Array = _kill(["frc_rifle_infantry", "usa_rifle_infantry"], "usa_light_vehicle", 4000)
	runner.check(other[2].is_empty(), "Sv3 reversed, the non-salvager's second shot kills: no crate")
	return true

func test_crate_expires(runner) -> bool:
	var sim = _world()
	sim._crates.append({"cell": [5, 5], "until": 3})
	for tick in range(3):
		sim.step()
		runner.check(_crates(sim).size() == 1, "Sv4 crate present before its tick (step %d)" % tick)
	sim.step()
	runner.check(_crates(sim).is_empty() and not sim.snapshot().has("crates"), "Sv4 crate gone at until, key erased")
	return true

func _crate_at(sim, unit: int) -> void:
	var at: Array = sim._entities[unit].position
	sim._crates.append({"cell": [floori(at[0]), floori(at[1])], "until": sim.tick() + 500})

func _tier_run(runner, kind: String, expected: Array, label: String) -> void:
	var sim = _world()
	var salvager: int = sim.spawn(1, Vector2(10.5, 10.5), kind)
	var target: int = sim.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
	_quiet(sim, target)
	sim._entities[target].hp = 100000000
	_attack(sim, [salvager], target)
	var top: int = Registry.kind(kind).weapon_tiers.size() - 1
	for step in expected.size():
		_crate_at(sim, salvager)
		sim.step()
		runner.check(sim._entities[salvager].combat.tier == mini(step + 1, top) and _crates(sim).is_empty(), "%s crate %d: tier %d, crate consumed" % [label, step + 1, mini(step + 1, top)])
		sim._entities[salvager].combat.next_fire_tick = 0
		sim._entities[target].hp = 100000000
		sim.step()
		var shot: Array = _shots(sim, salvager)
		runner.check(shot.size() == 1 and shot[0].target_id == target and shot[0].damage == expected[step], "%s after crate %d the shot deals %d, got %s" % [label, step + 1, expected[step], str(shot.map(func(s: Dictionary) -> int: return s.damage))])

func test_weapon_salvager_tiers(runner) -> bool:
	var sim = _world()
	var pickup: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	var before: int = _credits(sim, 1)
	runner.check(sim._entities[pickup].combat.tier == 0, "Sv5 a pickup starts on tier 0")
	sim._entities[pickup].combat.next_fire_tick = 777
	for expected in [1, 2, 2]:
		_crate_at(sim, pickup)
		sim.step()
		runner.check(sim._entities[pickup].combat.tier == expected and sim._entities[pickup].combat.next_fire_tick == 777, "Sv5 pickup tier %d, next_fire_tick unchanged" % expected)
	var paid: int = _credits(sim, 1) - before
	runner.check(paid >= 25 and paid <= 75, "Sv5 the third crate pays 25-75, got %d" % paid)
	var tank = _world()
	var light: int = tank.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	var money: int = _credits(tank, 1)
	for expected in [1, 1]:
		_crate_at(tank, light)
		tank.step()
		runner.check(tank._entities[light].combat.tier == expected, "Sv5 light tank tier %d" % expected)
	runner.check(_credits(tank, 1) - money >= 25 and _credits(tank, 1) - money <= 75, "Sv5 the light tank's second crate pays (two tiers until ground batch A, user 2026-12-01)")
	var cannon = _world()
	var gun: int = cannon.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	var victim: int = cannon.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
	_quiet(cannon, victim)
	cannon._entities[victim].hp = 100000000
	cannon._entities[gun].combat.tier = 1
	_attack(cannon, [gun], victim)
	var ticks: Array = []
	for tick in range(70):
		cannon.step()
		for shot in _shots(cannon, gun):
			if shot.damage == 45000: ticks.append(shot.tick)
	runner.check(ticks.size() >= 2 and ticks[1] - ticks[0] == 30, "Sv5 tier 1 fires the cannon, 45000 every 30 ticks, got " + str(ticks))
	_tier_run(runner, "frc_light_vehicle", [45000, 50000, 50000], "Sv5 pickup")
	_tier_run(runner, "frc_tank", [2500, 2500], "Sv5 light tank")
	return true

func test_money_salvagers(runner) -> bool:
	var sim = _world()
	var insurgent: int = sim.spawn(1, Vector2(5.5, 5.5), "frc_rifle_infantry")
	var laborer: int = sim.spawn(1, Vector2(15.5, 15.5), "frc_builder")
	var usa: int = sim.spawn(1, Vector2(20.5, 20.5), "usa_rifle_infantry")
	_crate_at(sim, insurgent)
	_crate_at(sim, laborer)
	_crate_at(sim, usa)
	var before: int = _credits(sim, 1)
	sim.step()
	var paid: int = _credits(sim, 1) - before
	runner.check(paid >= 50 and paid <= 150, "Sv6 the insurgent and the laborer each took 25-75, got %d" % paid)
	runner.check(_crates(sim).size() == 1 and _crates(sim)[0].cell == [20, 20], "Sv6 a USA unit takes nothing: its crate stays")
	var reach = _world()
	var near: int = reach.spawn(1, Vector2(10.5, 11.7), "frc_rifle_infantry")
	reach._crates.append({"cell": [10, 10], "until": 500})
	reach.step()
	runner.check(_crates(reach).size() == 1, "Sv6 a salvager outside crate reach takes nothing")
	reach._entities[near].position = [10.5, 11.5]
	reach.step()
	runner.check(_crates(reach).is_empty(), "Sv6 inside reach it collects")
	var pair = _world()
	var low: int = pair.spawn(2, Vector2(10.5, 9.5), "frc_rifle_infantry")
	_quiet(pair, low)
	_quiet(pair, pair.spawn(1, Vector2(10.5, 11.5), "frc_rifle_infantry"))
	pair._crates.append({"cell": [10, 10], "until": 500})
	var one: int = _credits(pair, 1)
	var two: int = _credits(pair, 2)
	pair.step()
	runner.check(low == 1 and _credits(pair, 1) == one and _credits(pair, 2) - two >= 25 and _crates(pair).is_empty(), "Sv6 two in reach: the lowest id, even a hostile seat, takes it")
	var car = _world()
	var carrier: int = car.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rider: int = car.spawn(1, Vector2(10.5, 12.0), "frc_rifle_infantry")
	Fixture.send(car, {"type": "enter", "entity_ids": [rider], "target_id": carrier})
	car.step()
	var seated: int = _credits(car, 1)
	car._crates.append({"cell": [10, 10], "until": 500})
	car.step()
	runner.check(car._entities[rider].has("container_id") and _credits(car, 1) == seated and _crates(car).size() == 1, "Sv6 a passenger takes nothing")
	return true

func test_salvage_same_tick_cases(runner) -> bool:
	var boards = _world()
	var carrier: int = boards.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rider: int = boards.spawn(1, Vector2(10.5, 11.5), "frc_rifle_infantry")
	boards._crates.append({"cell": [10, 10], "until": 500})
	var cash: int = _credits(boards, 1)
	Fixture.send(boards, {"type": "enter", "entity_ids": [rider], "target_id": carrier})
	boards.step()
	runner.check(boards._entities[rider].has("container_id") and _credits(boards, 1) == cash and _crates(boards).size() == 1, "Sv7 boarding runs before the pickup: no crate taken")
	var expiry = _world()
	expiry.spawn(1, Vector2(10.5, 10.5), "frc_rifle_infantry")
	expiry._crates.append({"cell": [10, 10], "until": expiry.tick()})
	var purse: int = _credits(expiry, 1)
	expiry.step()
	runner.check(_credits(expiry, 1) == purse and _crates(expiry).is_empty(), "Sv7 expiry and pickup on one tick: the crate expires first")
	var killed = _world()
	var doomed: int = killed.spawn(1, Vector2(10.5, 10.5), "frc_rifle_infantry")
	killed._entities[doomed].hp = 1
	var shooter: int = killed.spawn(2, Vector2(10.5, 13.0), "usa_rifle_infantry")
	killed._crates.append({"cell": [10, 10], "until": 500})
	var pay: int = _credits(killed, 1)
	_attack(killed, [shooter], doomed)
	killed.step()
	runner.check(not killed._entities.has(doomed) and _credits(killed, 1) > pay, "Sv7 a salvager killed on its pickup tick still collects (pickup runs first)")
	return true

func test_pickup_splash_vs_infantry(runner) -> bool:
	var cannon = _world()
	var gun: int = cannon.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	cannon._entities[gun].combat.tier = 1
	var target: int = cannon.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
	var near: int = cannon.spawn(2, Vector2(10.5, 17.0), "usa_rifle_infantry")
	var far: int = cannon.spawn(2, Vector2(10.5, 19.0), "usa_rifle_infantry")
	for id in [target, near, far]: _quiet(cannon, id)
	_attack(cannon, [gun], target)
	var hit: int = 0
	for tick in range(60):
		for id in [target, near, far]: cannon._entities[id].hp = 120000
		cannon._entities[gun].combat.next_fire_tick = 0 if tick < 8 else 1000
		cannon.step()
		hit += _landings(cannon, gun).filter(func(i: Dictionary) -> bool: return i.victims.any(func(v: Dictionary) -> bool: return v.id == near)).size()
	runner.check(hit == 8, "Sv8 the cannon reaches an infantry neighbour 1.5 cells away on every shell, got %d of 8" % hit)
	var rocket = _world()
	var launcher: int = rocket.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	rocket._entities[launcher].combat.tier = 2
	var aim: int = rocket.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
	var beside: int = rocket.spawn(2, Vector2(10.5, 16.2), "usa_rifle_infantry")
	var apart: int = rocket.spawn(2, Vector2(10.5, 17.0), "usa_rifle_infantry")
	for id in [aim, beside, apart]: _quiet(rocket, id)
	_attack(rocket, [launcher], aim)
	var seed_before: int = rocket.snapshot().rng
	var landed: Array = []
	for tick in range(60):
		rocket.step()
		landed.append_array(_landings(rocket, launcher))
		if not landed.is_empty(): break
	var victims: Array = [] if landed.is_empty() else landed[0].victims.map(func(v: Dictionary) -> int: return v.id)
	runner.check(landed.size() == 1 and victims == [aim, beside], "Sv8 the rocket lands on the target's centre: the near neighbour is hit, the far one is not")
	runner.check(rocket.snapshot().rng == seed_before, "Sv8 the rocket draws no random number against infantry")
	return true

func test_crate_drops_when_killer_dies_same_volley(runner) -> bool:
	var sim = _world()
	var pickup: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	var foe: int = sim.spawn(2, Vector2(10.5, 13.5), "usa_light_vehicle")
	for id: int in [pickup, foe]: sim._entities[id].hp = 1
	_attack(sim, [pickup], foe)
	_attack(sim, [foe], pickup)
	for tick in range(40):
		sim.step()
		if not sim._entities.has(foe): break
	runner.check(not sim._entities.has(pickup) and not sim._entities.has(foe), "Sv9 both vehicles died on one tick")
	runner.check(_crates(sim).size() == 1, "Sv9 the lower-id killer died with its victim and the crate still drops: %s" % [_crates(sim)])
	return true

func test_scrap_tank_cadence(runner) -> bool:
	for row in [[0, [60, 60, 60]], [1, [45, 45, 45]], [2, [23, 3, 23]]]:
		var sim = _world()
		var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_heavy_tank")
		var target: int = sim.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
		_quiet(sim, target)
		sim._entities[target].hp = 100000000
		sim._entities[tank].combat.tier = row[0]
		_attack(sim, [tank], target)
		var ticks: Array = []
		for tick in range(200):
			sim.step()
			for shot in _shots(sim, tank): ticks.append(shot.tick)
		var gaps: Array = []
		for index in range(1, mini(ticks.size(), 4)): gaps.append(ticks[index] - ticks[index - 1])
		runner.check(gaps == row[1], "Sv8 Scrap Tank tier %d fires with gaps %s, got %s" % [row[0], row[1], gaps])
	return true

func test_fetch_waits_for_calm(runner) -> bool:
	var fresh = _world()
	var tank: int = fresh.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(fresh, [12, 10])
	var first: int = _run_until(fresh, 200, func() -> bool: return _goal(fresh, tank) != null)
	runner.check(first >= 60 and first < 200, "Sv21 a fetch starts no earlier than 60 ticks after the unit's last order, got tick %d" % first)
	var stopped = _world()
	var rover: int = stopped.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(stopped, [12, 10])
	EconomyFixture.steps(stopped, 50)
	Fixture.send(stopped, {"type": "stop", "entity_ids": [rover]})
	var again: int = _run_until(stopped, 300, func() -> bool: return _goal(stopped, rover) != null) + 50
	runner.check(again >= 110 and again < 200, "Sv21 an order restarts the wait: the first fetch comes 60 ticks after the order, got tick %d" % again)
	var fought = _world()
	var gunner: int = fought.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	var foe: int = fought.spawn(2, Vector2(5.5, 10.5), "usa_rifle_infantry")
	_quiet(fought, foe)
	fought._entities[foe].hp = 1
	_crate_cell(fought, [12, 10])
	var last_target: int = -1
	var started: int = -1
	for tick in range(300):
		fought.step()
		if not _shots(fought, gunner).is_empty(): last_target = tick
		if _goal(fought, gunner) != null and started == -1: started = tick
	runner.check(last_target >= 0 and started - last_target >= 60, "Sv21 a fetch starts 60 ticks after the unit last had a combat target (target at %d, fetch at %d)" % [last_target, started])
	var ordered = _world()
	var striker: int = ordered.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	var victim: int = ordered.spawn(2, Vector2(10.5, 1.5), "usa_rifle_infantry")
	_quiet(ordered, victim)
	ordered._entities[victim].hp = 4000
	_crate_cell(ordered, [12, 7])
	_attack(ordered, [striker], victim)
	var last_shot: int = -1
	var began: int = -1
	for tick in range(400):
		ordered.step()
		if not _shots(ordered, striker).is_empty(): last_shot = tick
		if _goal(ordered, striker) != null and began == -1: began = tick
	runner.check(last_shot >= 0 and began - last_shot >= 60, "Sv21 after an attack order ends, a fetch waits 60 ticks from the last combat (shot at %d, fetch at %d)" % [last_shot, began])
	return true

func test_fetch_blocked_by_enemies(runner) -> bool:
	var tries: Array = [["unit 5.0 from the crate centre", 5.0, "unit", true], ["unit 5.2 from the crate centre", 5.2, "unit", false], ["armed defence 5.0 away", 5.0, "defence", true], ["armed defence 6.0 away", 6.0, "defence", false]]
	for row in tries:
		var sim = _world()
		var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
		sim._entities[tank].hp = 1000000000
		sim._entities[tank].max_hp = 1000000000
		_crate_cell(sim, [13, 10])
		if row[2] == "unit":
			_quiet(sim, sim.spawn(2, Vector2(13.5 + row[1], 10.5), "usa_rifle_infantry"))
		else:
			var battery: int = EconomyFixture.add_completed(sim, 2, "usa_defence", Vector2i(13 + int(row[1]), 10))
			sim._buildings[battery].combat.next_fire_tick = 100000000
		var out: int = _run_until(sim, 200, func() -> bool: return _goal(sim, tank) != null)
		runner.check((out < 200) != row[3], "Sv22 an enemy %s %s the fetch" % [row[0], "stops" if row[3] else "does not stop"])
	var friend = _world()
	var tank_f: int = friend.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_quiet(friend, friend.spawn(1, Vector2(14.5, 10.5), "usa_rifle_infantry"))
	_crate_cell(friend, [13, 10])
	runner.check(_run_until(friend, 200, func() -> bool: return _goal(friend, tank_f) != null) < 200, "Sv22 a friendly unit beside the crate does not stop the fetch")
	return true

func test_fetch_is_not_an_order(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 130, func() -> bool: return _goal(sim, tank) != null)
	sim.step()
	var row: Dictionary = sim._entities[tank]
	runner.check(row.status == "moving" and row.order == null, "Sv23 a fetching unit is moving with no order, so no destination marker is drawn")
	var crates: Array = sim.view_state().crates
	runner.check(crates.size() == 1 and crates[0].get("claimed_by", 0) == 1, "Sv23 the view marks the crate as claimed by the unit's owner, got %s" % [crates])
	_run_until(sim, 400, func() -> bool: return _crates(sim).is_empty())
	sim.step()
	runner.check(not sim.view_state().has("crates"), "Sv23 a taken crate leaves the view")
	var idle = _world()
	_crate_cell(idle, [12, 10])
	runner.check(not idle.view_state().crates[0].has("claimed_by"), "Sv23 an unclaimed crate carries no claimed_by")
	return true

func test_fetch_home_and_darkness(runner) -> bool:
	var sim = _world()
	var home := Vector2(10.5, 10.5)
	var tank: int = sim.spawn(1, home, "frc_tank")
	_crate_cell(sim, [12, 10])
	_crate_cell(sim, [14, 12])
	_run_until(sim, 130, func() -> bool: return _crates(sim).size() == 1)
	_run_until(sim, 400, func() -> bool: return _goal(sim, tank) == null)
	EconomyFixture.steps(sim, 300)
	runner.check(_tier(sim, tank) == 1 and _cells(sim) == [[14, 12]] and _at(sim, tank, home, 0.6), "Sv24 a crate 3.5 cells from home (within 3 of the first crate) is not chained to")
	var dark = EconomyFixture.check_fog(Simulation.new([], Vector2i(48, 48)))
	dark.add_player(1, 0, "human", 11)
	dark.add_player(2, 0, "human", 12)
	var eye: int = dark.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	dark.step()
	_crate_cell(dark, [12, 10])
	var width: int = 48
	var out: bool = false
	for tick in range(150):
		dark._fog._seen_by(11).grid[10 * width + 12] = 0
		dark.step()
		if _goal(dark, eye) != null: out = true
	runner.check(not out, "Sv24 a crate on a cell the unit's team cannot see is not fetched")
	var back = _world()
	var rover: int = back.spawn(1, Vector2(12.5, 10.5), "frc_tank")
	while back.tick() < 60 or (back.tick() + rover) % 15 != 0: back.step()
	_crate_cell(back, [14, 12])
	back._entities[rover].combat.goal = [home.x, home.y]
	Salvage.step(back)
	runner.check(_goal(back, rover) == [home.x, home.y] and back._entities[rover].combat.crate == null, "Sv24 a unit that has arrived but still has its way home does not start another fetch from where it stands, got goal %s" % [_goal(back, rover)])
	return true

func _bot_orders(sim, id: int) -> Array:
	return sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == 2 and command.type == "move" and command.entity_ids.has(id))

func test_bot_salvager_beside_a_crate_is_not_recalled(runner) -> bool:
	var sim = Skirmish.create(true, "ai", {1: "usa", 2: "frc"})
	sim.spawn(2, Vector2(40.5, 10.5), "frc_light_vehicle")
	var tank: int = sim.spawn(2, Vector2(30.5, 10.5), "frc_tank")
	_crate_cell(sim, [32, 10])
	var recalled: bool = false
	var started: int = -1
	for tick in range(400):
		Skirmish.issue_opponent(sim, 2, 0)
		recalled = recalled or ((not _crates(sim).is_empty() or _goal(sim, tank) != null) and not _bot_orders(sim, tank).is_empty())
		sim.step()
		if _goal(sim, tank) != null and started == -1: started = tick
	runner.check(not recalled and started >= 60 and _tier(sim, tank) == 1 and _crates(sim).is_empty(), "Sv25 a bot's weapon salvager beside a fresh crate is not sent back to the rally, fetches it and tiers up (recalled %s, fetch at %d, tier %d)" % [recalled, started, _tier(sim, tank)])
	return true

# Ids of the units the bot sent a move order to while a crate still lay on the map.
func _recalled(sim, ids: Array, ticks: int) -> Array:
	var found: Array = []
	for tick in range(ticks):
		Skirmish.issue_opponent(sim, 2, 0)
		for id: int in ids:
			if not _crates(sim).is_empty() and not _bot_orders(sim, id).is_empty() and not found.has(id): found.append(id)
		sim.step()
	return found

func _bot_scene() -> RefCounted:
	var sim = Skirmish.create(true, "ai", {1: "usa", 2: "frc"})
	sim.spawn(2, Vector2(40.5, 20.5), "frc_light_vehicle")
	return sim

func test_bot_recall_rules_for_a_salvager_beside_a_crate(runner) -> bool:
	var far = _bot_scene()
	var tank: int = far.spawn(2, Vector2(30.5, 10.5), "frc_tank")
	_crate_cell(far, [34, 10])
	runner.check(_recalled(far, [tank], 150) == [tank], "Sv25 a bot's salvager 4 cells from a crate, beyond fetch reach, still goes to the rally")
	var shared = _bot_scene()
	var first: int = shared.spawn(2, Vector2(30.5, 10.5), "frc_tank")
	var second: int = shared.spawn(2, Vector2(33.5, 13.5), "frc_tank")
	_crate_cell(shared, [33, 10])
	var sent: Array = _recalled(shared, [first, second], 150)
	runner.check(sent.size() == 1, "Sv25 of two salvagers beside one crate only the one that does not drive to it goes back to the rally, got %s" % [sent])
	var full = _bot_scene()
	var maxed: int = full.spawn(2, Vector2(30.5, 10.5), "frc_tank")
	full._entities[maxed].combat.tier = 1
	_crate_cell(full, [32, 10])
	runner.check(_recalled(full, [maxed], 150) == [maxed], "Sv25 a salvager already at its top tier beside a crate goes back to the rally")
	return true

func test_fetcher_shot_from_beyond_its_reach_retaliates(runner) -> bool:
	var sim = _world()
	var home := Vector2(10.5, 10.5)
	var tank: int = sim.spawn(1, home, "frc_tank")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 130, func() -> bool: return _goal(sim, tank) != null)
	var foe: int = sim.spawn(2, Vector2(11.5, 17.9), "frc_rocket_infantry")
	var reach: float = Combat.reach_of("frc_tank")
	var shot: int = _run_until(sim, 60, func() -> bool: return not _shots(sim, foe).is_empty())
	_run_until(sim, 60, func() -> bool: return not _landings(sim, foe).is_empty())
	var combat: Dictionary = sim._entities[tank].combat
	runner.check(shot < 60 and sim._entities[tank].position[1] + reach < 17.9 - 0.4, "Sv26 setup: the foe hits the tank from beyond the tank's weapon reach")
	runner.check(combat.mode == "retaliate" and combat.target_id == foe and combat.goal == [home.x, home.y] and combat.crate == null, "Sv26 a fetcher shot from beyond its reach drops the trip and answers the shooter, keeping its home, got %s" % [combat])
	return true

func test_claim_of_an_unseen_unit_is_not_shown(runner) -> bool:
	var sim = EconomyFixture.check_fog(Simulation.new([], Vector2i(48, 48)))
	sim.add_player(1, 0, "human", 11)
	sim.add_player(2, 0, "human", 12)
	sim.spawn(1, Vector2(10.5, 10.5), "usa_builder")
	var rival: int = sim.spawn(2, Vector2(30.5, 10.5), "frc_tank")
	sim.step()
	_crate_cell(sim, [13, 10])
	var combat: Dictionary = sim._entities[rival].combat
	combat.goal = [30.5, 10.5]
	combat.crate = [13, 10]
	var unseen: Array = sim.view_state(11).get("crates", [])
	runner.check(sim.view_state(11).units.size() == 1 and unseen.size() == 1 and not unseen[0].has("claimed_by"), "Sv27 a crate the team sees, driven to by a unit it cannot see, carries no claimed_by, got %s" % [unseen])
	runner.check(sim.view_state().crates[0].get("claimed_by", 0) == 2 and sim.bot_state(1).crates[0].get("claimed_by", 0) == 0, "Sv27 the unfiltered view still names the claimant; the bot's view does not")
	sim.spawn(1, Vector2(28.5, 10.5), "usa_builder")
	sim.step()
	combat.goal = [30.5, 10.5]
	combat.crate = [13, 10]
	runner.check(sim.view_state(11).crates[0].get("claimed_by", 0) == 2 and sim.bot_state(1).crates[0].get("claimed_by", 0) == 2, "Sv27 once the team sees the unit, the crate shows claimed_by")
	var enemy_row: Dictionary = sim.bot_state(1).entities.filter(func(row: Dictionary) -> bool: return row.id == rival)[0]
	var own_row: Dictionary = sim.bot_state(2).entities.filter(func(row: Dictionary) -> bool: return row.id == rival)[0]
	runner.check(not enemy_row.combat.has("fetching") and not enemy_row.combat.has("tier_up") and own_row.combat.fetching and own_row.combat.tier_up, "Sv27 the bot's view carries fetch fields on its own team's units only")
	return true

func test_unseen_claim_does_not_block_a_fetch(runner) -> bool:
	var sim = EconomyFixture.check_fog(Simulation.new([], Vector2i(48, 48)))
	sim.add_player(1, 0, "human", 11)
	sim.add_player(2, 0, "human", 12)
	var own: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	var rival: int = sim.spawn(2, Vector2(30.5, 10.5), "frc_tank")
	sim.step()
	_crate_cell(sim, [12, 10])
	Salvage._send(sim, sim._entities[rival], Vector2i(12, 10))
	_run_until(sim, 140, func() -> bool: return _goal(sim, own) != null)
	runner.check(Salvage.fetching(sim._entities[rival]) and _goal(sim, own) != null, "Sv28 an enemy driving to a crate the team cannot see it drive to does not stop the team's own fetch: claims count within a team")
	return true

func test_fetch_ends_when_the_top_tier_is_reached(runner) -> bool:
	var home := Vector2(10.5, 10.5)
	var sim = _world()
	var tank: int = sim.spawn(1, home, "frc_tank")
	_crate_cell(sim, [12, 10])
	_run_until(sim, 130, func() -> bool: return _goal(sim, tank) != null)
	_crate_at(sim, tank)
	sim.step()
	sim.step()
	runner.check(_tier(sim, tank) == 1 and sim._entities[tank].combat.crate == null, "Sv17 a fetcher that tops out on the way drops its claim, got %s" % [sim._entities[tank].combat.crate])
	var cash: int = _credits(sim, 1)
	_run_until(sim, 400, func() -> bool: return _goal(sim, tank) == null)
	runner.check(_at(sim, tank, home, 0.6) and _cells(sim) == [[12, 10]] and _credits(sim, 1) == cash, "Sv17 it goes home and leaves the first crate for another")
	return true

func test_team_wave_does_not_count_a_mate_that_is_salvaging(runner) -> bool:
	var seat: int = BotRules.A
	var mate: int = BotRules.B
	var sim: RefCounted = BotRules.arena(BotRules.CROWN, [[1, 1], [2, 1], [seat, 2], [mate, 2, "frc"]])
	var tanks: Array = BotRules.stock(sim, mate, "frc_tank", 2)
	var ctx := {"sim": sim, "player": seat}
	var plain: Array = Skirmish._mates_ready(ctx, sim.bot_state(seat), [seat, mate])
	runner.check(plain.size() == 2, "Sv18 control: two idle Light Tanks at the rally count as the mate's ready units, got %s" % [plain])
	var at: Array = sim._entities[tanks[0]].position
	sim._crates.append({"cell": [floori(at[0]), floori(at[1])], "until": sim.tick() + 900})
	var busy: Array = Skirmish._mates_ready(ctx, sim.bot_state(seat), [seat, mate])
	runner.check(busy.is_empty(), "Sv18 a mate's unit beside a free crate it can tier up on is salvaging: the team wave neither counts nor takes it, got %s" % [busy])
	return true

func test_armed_pickup_rocket_tier_is_cancelled(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	var rocket: int = sim.spawn(2, Vector2(10.5, 10.5), "frc_light_vehicle")
	var cannon: int = sim.spawn(2, Vector2(14.5, 10.5), "frc_light_vehicle")
	sim._entities[rocket].combat.tier = 2
	sim._entities[cannon].combat.tier = 1
	_attack(sim, [rocket, cannon], heavy)
	var cuts: Array = []
	var landed: Array = []
	for tick in 40:
		sim.step()
		cuts.append_array(sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "intercept"))
		landed.append_array(sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "impact" and e.attacker_id == cannon))
	runner.check(cuts.size() == 1 and cuts[0].attacker_id == rocket and cuts[0].defender_id == heavy, "Sv19 a tier-2 Armed Pickup's rocket is shot down in flight by the Heavy Tank's laser, got %s" % [cuts])
	runner.check(landed.size() >= 1 and landed.all(func(e: Dictionary) -> bool: return e.victims.any(func(v: Dictionary) -> bool: return v.id == heavy)), "Sv19 control: the tier-1 cannon's own shells land on the Heavy Tank, got %s" % [landed])
	return true

func _ai_fetcher(walls: Array[Vector2i], crate: Array) -> Array:
	var sim = EconomyFixture.reveal(Simulation.new(walls, Vector2i(32, 32)))
	sim.add_player(1, 1000, "ai")
	sim.add_player(2, 1000)
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	_crate_cell(sim, crate)
	return [sim, tank]

func _room() -> Array[Vector2i]:
	var walls: Array[Vector2i] = []
	for x in range(9, 14):
		for y in range(9, 14):
			if x == 9 or x == 13 or y == 9 or y == 13: walls.append(Vector2i(x, y))
	return walls

func test_blocked_chase_does_not_fail_the_crate(runner) -> bool:
	var scene: Array = _ai_fetcher(_room(), [10, 12])
	var sim = scene[0]
	var tank: int = scene[1]
	_run_until(sim, 200, func() -> bool: return _goal(sim, tank) != null)
	runner.check(_goal(sim, tank) != null, "Sv29 premise: the pickup is out fetching")
	var foe: int = sim.spawn(2, Vector2(3.0, 11.5), "usa_rifle_infantry")
	_quiet(sim, foe)
	var gap: float = Combat.edge_gap(sim._entities[tank], sim._entities[foe])
	runner.check(gap > Combat.reach_of("frc_light_vehicle") and gap < Combat.scan_radius(sim, sim._entities[tank]), "Sv29 premise: the foe outside the room is inside the scan but outside the pickup's reach, gap %f" % gap)
	var scans: int = 0
	for tick in range(400):
		sim.step()
		scans += sim.scan_chases()
		if _crates(sim).is_empty(): break
	runner.check(scans > 0, "Sv29 premise: a scan sent the pickup after the foe during the trip, which the room blocks")
	runner.check(_combat(sim, tank).failed.is_empty(), "Sv29 the blocked chase does not mark the crate failed, got %s" % [_combat(sim, tank).failed])
	runner.check(_tier(sim, tank) == 1, "Sv29 the pickup keeps its trip and takes the crate")
	var walls: Array[Vector2i] = []
	for dx in range(-1, 2):
		for dy in range(-1, 2): walls.append(Vector2i(10 + dx, 12 + dy))
	var control: Array = _ai_fetcher(walls, [10, 12])
	EconomyFixture.steps(control[0], 300)
	runner.check(_combat(control[0], control[1]).failed.size() == 1 and _tier(control[0], control[1]) == 0, "Sv29 control: an unreachable crate still counts as a failed trip")
	return true
