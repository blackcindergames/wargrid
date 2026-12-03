@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fixture = preload("res://tests/combat_fixture.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Projectiles = preload("res://scripts/simulation/projectiles.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const TICKS_PER_SECOND: float = 30.0
const BEND_PER_TICK: float = 4.0 / 30.0

func cases() -> Array[Callable]:
	return [test_weapon_speed_rows, test_shell_launches_then_lands, test_instant_weapons_stay_instant, test_shell_bends_after_a_walker, test_shell_at_infantry_flies_straight, test_blast_hits_whatever_is_in_it, test_lost_target_bursts_at_last_point, test_retaliation_waits_for_impact, test_kill_credit_and_crate_wait_for_impact, test_shooter_dies_the_tick_it_fires, test_projectiles_change_the_hash, test_defence_missile_travels, test_missile_homes_on_a_moving_target, test_missile_accelerates_to_its_cap, test_battery_missile_accelerates_slowly_to_16, test_scattered_missile_flies_straight_and_bursts_on_arrival, test_missile_out_of_fuel_bursts_where_it_is, test_missile_with_a_lost_target_flies_on_and_bursts_there, test_heavy_tank_shell_flies_at_12, test_rocket_trooper_rocket_has_90_ticks_of_fuel, test_missile_rows, test_shells_off_the_map_stay_out_of_the_view, test_next_projectile_id_is_in_the_snapshot, test_owner_and_weapon_change_the_hash, test_target_there_means_the_target_is_a_victim, test_view_rows_follow_the_fog_and_trim_other_teams, test_landed_damage_is_credited_before_instant_damage, test_hash_words_each_matter, test_shell_at_the_left_edge_stays_out_of_the_view, test_shell_just_inside_the_right_edge_is_shown, test_spent_flight_lands, test_pickup_rocket_homes_on_infantry, test_missile_at_a_loaded_target_flies_to_the_last_point, test_missile_hits_a_building]

func _world() -> RefCounted:
	var sim = Fixture.world()
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	return sim

func _attack(sim, owner: int, kind: String, at: Vector2, target: int) -> int:
	var id: int = sim.spawn(owner, at, kind)
	Fixture.send(sim, {"type": "attack", "entity_ids": [id], "target_id": target, "player": owner})
	return id

func _rows(sim) -> Array:
	return sim.snapshot().get("projectiles", [])

func _events(sim, type: String) -> Array:
	return sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == type)

func _hp(sim, id: int) -> int:
	return Fixture.object(sim, id).get("hp", -1)

func _at(sim, id: int) -> Array:
	return Fixture.object(sim, id).position

func _gap(a: Array, b: Array) -> float:
	return Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1]))

func _flight(weapon: String, row: Dictionary) -> int:
	return ceili(_gap(row.position, row.end) / (Shared.WEAPONS[weapon].speed / TICKS_PER_SECOND)) + 1

func _steps_until_gone(sim, limit: int = 200) -> int:
	var steps: int = 0
	while not _rows(sim).is_empty() and steps < limit:
		sim.step()
		steps += 1
	return steps

func _steps_until_impact(sim, limit: int = 200) -> void:
	var steps: int = 0
	while _events(sim, "impact").is_empty() and steps < limit:
		sim.step()
		steps += 1

func test_weapon_speed_rows(runner) -> bool:
	var speeds := {"cannon": 16, "light_tank_gun": 16, "light_tank_gun_plus": 16, "twin_gun": 12, "pickup_cannon": 12, "scrap_gun": 12, "scrap_gun_1": 16, "scrap_gun_2": 20, "rocket": 6, "pickup_rocket": 6, "battery": 2}
	for weapon: String in speeds:
		runner.check(Shared.WEAPONS[weapon].get("speed", -1) == speeds[weapon], "PJ1 %s flies at %d cells/s" % [weapon, speeds[weapon]])
	for weapon in ["rifle", "militia_gun", "rotary_gun", "rotary_tower_gun", "scout_gun", "pickup_gun", "tunnel_gun", "sapper_charge"]:
		runner.check(not Shared.WEAPONS[weapon].has("speed"), "PJ1 %s stays instant" % weapon)
	return true

func test_shell_launches_then_lands(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_builder")
	var tank: int = _attack(sim, 1, "usa_tank", Vector2(10.5, 10.5), target)
	sim.step()
	var rows: Array = _rows(sim)
	runner.check(rows.size() == 1 and _events(sim, "shot").size() == 1 and _events(sim, "impact").is_empty(), "PJ2 one projectile and the launch shot, no impact yet")
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	runner.check(row.get("owner") == 1 and row.get("weapon") == "cannon" and row.get("launcher_id") == tank and row.get("target_id") == target, "PJ2 row names owner, weapon, launcher and target, got %s" % [row])
	runner.check(row.get("position") == _at(sim, tank) and row.get("end") == _at(sim, target), "PJ2 it starts on the launcher and ends on the target's centre")
	var flight: int = _flight("cannon", row)
	runner.check(row.get("ticks_left") == flight and flight > 10, "PJ2 flight is ceil(length / speed per tick) + 1 ticks, got %s expected %d" % [row.get("ticks_left"), flight])
	var fired_at: int = sim.tick() - 1
	var steps: int = 0
	while not _rows(sim).is_empty() and steps < 100:
		runner.check(_hp(sim, target) == 250000, "PJ2 no damage while the shell flies (step %d)" % steps)
		sim.step()
		steps += 1
	var landed: Array = _events(sim, "impact")
	runner.check(steps == flight and _hp(sim, target) == 190000, "PJ2 the shell lands after %d steps for 60000, got %d steps hp %d" % [flight, steps, _hp(sim, target)])
	runner.check(landed.size() == 1 and landed[0].tick == fired_at + flight and landed[0].attacker_id == tank and landed[0].target_id == target and landed[0].target_there, "PJ2 one impact event at the landing tick, got %s" % [landed])
	runner.check(landed.size() == 1 and landed[0].victims == [{"id": target, "damage": 60000}] and landed[0].point == _at(sim, target), "PJ2 the impact names its victims and point, got %s" % [landed])
	return true

func test_instant_weapons_stay_instant(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 13.0), "usa_builder")
	_attack(sim, 1, "usa_rifle_infantry", Vector2(10.5, 10.5), target)
	sim.step()
	runner.check(_rows(sim).is_empty() and _events(sim, "impact").is_empty() and _hp(sim, target) == 250000 - 1250, "PJ3 a rifle shot hurts at once and leaves no projectile, hp %d" % _hp(sim, target))
	return true

func test_shell_bends_after_a_walker(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_builder")
	_attack(sim, 1, "usa_tank", Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [16.5, 16.0], "player": 2})
	sim.step()
	var first_end: Array = _rows(sim)[0].end
	var previous: Array = first_end
	var worst_jump: float = 0.0
	var worst_miss: float = 0.0
	while not _rows(sim).is_empty():
		sim.step()
		if _rows(sim).is_empty(): break
		var end: Array = _rows(sim)[0].end
		worst_jump = maxf(worst_jump, _gap(previous, end))
		worst_miss = maxf(worst_miss, _gap(end, _at(sim, target)))
		previous = end
	runner.check(previous[0] > first_end[0] + 0.05, "PJ4 the end point followed the walker east, %s to %s" % [first_end, previous])
	runner.check(worst_jump <= BEND_PER_TICK + 1e-6 and worst_miss < 1e-3, "PJ4 it moves at most 4 cells/s and a slow walker is tracked exactly (jump %f, miss %f)" % [worst_jump, worst_miss])
	runner.check(_hp(sim, target) == 190000, "PJ4 the bent shell hits the moving tank, hp %d" % _hp(sim, target))
	return true

func test_shell_at_infantry_flies_straight(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
	_attack(sim, 1, "usa_tank", Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [18.5, 15.5], "player": 2})
	sim.step()
	var end: Array = _rows(sim)[0].end
	var rng: int = sim.snapshot().rng
	var start: Array = _at(sim, target)
	var steady: bool = true
	var drawn: bool = false
	while not _rows(sim).is_empty():
		sim.step()
		if _rows(sim).is_empty(): break
		steady = steady and _rows(sim)[0].end == end
		drawn = drawn or sim.snapshot().rng != rng
	runner.check(steady and _gap(start, _at(sim, target)) > 0.1, "PJ5 a scattered shell neither bends nor homes while the infantry walks off")
	runner.check(not drawn, "PJ5 no random draw in flight, the scatter is drawn when the shell fires")
	return true

func test_blast_hits_whatever_is_in_it(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.9, 16.0), "usa_builder")
	var beside: int = sim.spawn(2, Vector2(11.1, 16.0), "usa_rifle_infantry")
	var apart: int = sim.spawn(2, Vector2(10.5, 18.5), "usa_rifle_infantry")
	_attack(sim, 1, "usa_tank", Vector2(10.5, 10.5), target)
	sim.step()
	_steps_until_gone(sim)
	var landed: Array = _events(sim, "impact")
	var ids: Array = landed[0].victims.map(func(v: Dictionary) -> int: return v.id) if not landed.is_empty() else []
	runner.check(ids == [target, beside], "PJ6 the blast takes the target and the rifleman beside it, not the one 2.5 cells off, got %s" % [ids])
	runner.check(_hp(sim, beside) == 180000 - 6000 and _hp(sim, apart) == 180000 and _hp(sim, target) == 190000, "PJ6 each victim takes its own armour's damage")
	return true

func test_lost_target_bursts_at_last_point(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_builder")
	var bystander: int = sim.spawn(2, Vector2(10.5, 19.0), "usa_builder")
	_attack(sim, 1, "usa_tank", Vector2(10.5, 10.5), target)
	sim.step()
	sim.step()
	var end: Array = _rows(sim)[0].end
	sim.remove_object(target)
	sim.step()
	runner.check(_rows(sim).size() == 1 and _rows(sim)[0].end == end, "PJ7 the shell keeps its last known end point")
	_steps_until_gone(sim)
	var landed: Array = _events(sim, "impact")
	runner.check(landed.size() == 1 and landed[0].point == end and landed[0].victims.is_empty() and not landed[0].target_there, "PJ7 it bursts there with no victim and no target, got %s" % [landed])
	runner.check(_hp(sim, bystander) == 250000, "PJ7 the burst hurts nothing it does not touch")
	return true

func test_retaliation_waits_for_impact(runner) -> bool:
	for launcher_lives in [true, false]:
		var sim = _world()
		var victim: int = sim.spawn(1, Vector2(10.5, 16.5), "usa_tank")
		var trooper: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 9.2), victim)
		sim.step()
		var row: Dictionary = _rows(sim)[0] if not _rows(sim).is_empty() else {}
		runner.check(row.get("launcher_id") == trooper and Fixture.object(sim, victim).combat.mode == "guard", "PJ8 the launch alone does not wake the victim")
		if not launcher_lives: sim.remove_object(trooper)
		_steps_until_impact(sim)
		var mode: String = Fixture.object(sim, victim).combat.mode
		runner.check(_hp(sim, victim) == 480000 - 40000, "PJ8 the rocket lands (launcher alive %s), hp %d" % [launcher_lives, _hp(sim, victim)])
		runner.check(mode == ("retaliate" if launcher_lives else "guard"), "PJ8 retaliation starts at impact only while the launcher lives (alive %s), mode %s" % [launcher_lives, mode])
	return true

func _crates(sim) -> Array:
	return sim.snapshot().get("crates", [])

func test_kill_credit_and_crate_wait_for_impact(runner) -> bool:
	for last_launcher_lives in [true, false]:
		var sim = _world()
		var victim: int = sim.spawn(2, Vector2(10.5, 16.5), "usa_builder")
		var ids: Array = []
		for index in 5:
			ids.append(sim.spawn(1, Vector2(8.5 + index * 1.0, 10.5), "frc_heavy_tank"))
		Fixture.send(sim, {"type": "attack", "entity_ids": ids, "target_id": victim, "player": 1})
		sim.step()
		runner.check(_rows(sim).size() == 5 and _crates(sim).is_empty() and _hp(sim, victim) == 250000, "PJ9 five shells in the air, victim whole, no crate")
		if not last_launcher_lives: sim.remove_object(ids[4])
		var steps: int = _steps_until_gone(sim)
		runner.check(steps > 5 and Fixture.object(sim, victim).is_empty(), "PJ9 the volley kills the victim at the landing (steps %d)" % steps)
		runner.check(_crates(sim).size() == (1 if last_launcher_lives else 0), "PJ9 the crate drops when the lethal shell's launcher lives, not when it is gone (lives %s)" % last_launcher_lives)
	return true

func test_shooter_dies_the_tick_it_fires(runner) -> bool:
	var sim = _world()
	var doomed: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	EconomyFixture.set_hp(sim, doomed, 1)
	var killer: int = _attack(sim, 2, "frc_heavy_tank", Vector2(10.5, 18.4), doomed)
	sim.step()
	var flight: int = _rows(sim)[0].ticks_left
	while sim.tick() < flight: sim.step()
	var quarry: int = sim.spawn(2, Vector2(10.5, 6.5), "usa_builder")
	Fixture.send(sim, {"type": "attack", "entity_ids": [doomed], "target_id": quarry, "player": 1})
	sim.step()
	var rows: Array = _rows(sim)
	runner.check(Fixture.object(sim, doomed).is_empty() and _events(sim, "death").size() == 1, "PJ10 the tank dies on the tick it fires")
	runner.check(rows.size() == 1 and rows[0].launcher_id == doomed and rows[0].owner == 1, "PJ10 its shell is still launched, got %s" % [rows])
	_steps_until_gone(sim)
	var landed: Array = _events(sim, "impact")
	runner.check(_hp(sim, quarry) == 250000 - 60000 and landed.size() == 1 and landed[0].attacker_id == doomed, "PJ10 the dead tank's shell still lands, hp %d" % _hp(sim, quarry))
	runner.check(not Fixture.object(sim, killer).is_empty(), "PJ10 the killer is untouched")
	return true

func _twin_run(delay: int) -> RefCounted:
	var sim = _world()
	for index in delay: sim.step()
	sim.spawn(2, Vector2(10.5, 16.0), "usa_builder")
	sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	for index in 4 - delay: sim.step()
	return sim

func test_projectiles_change_the_hash(runner) -> bool:
	var early = _twin_run(0)
	var late = _twin_run(1)
	runner.check(_rows(early).size() == 1 and _rows(late).size() == 1 and early.tick() == late.tick(), "PJ11 fixture: both shells in the air at tick 4, one tick apart")
	var again = _twin_run(0)
	runner.check(early.tick_hash() == again.tick_hash() and StateHash.digest(early.snapshot()) == StateHash.digest(again.snapshot()), "PJ11 the same run gives the same hash and digest")
	runner.check(early.tick_hash() != late.tick_hash(), "PJ11 a shell one tick further along changes tick_hash with every unit untouched")
	runner.check(StateHash.digest(early.snapshot()) != StateHash.digest(late.snapshot()), "PJ11 and the snapshot digest")
	var quiet = _world()
	quiet.spawn(2, Vector2(10.5, 24.0), "usa_builder")
	quiet.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	for index in 4: quiet.step()
	runner.check(not quiet.snapshot().has("projectiles") and not quiet.view_state().has("projectiles") and early.view_state().has("projectiles"), "PJ11 a world with no shell has no projectiles key, in the snapshot or the view")
	return true

func test_defence_missile_travels(runner) -> bool:
	var sim = _world()
	sim.add_player(3, 0)
	EconomyFixture.add_completed(sim, 1, "usa_power_plant", Vector2i(1, 1))
	var defence: int = EconomyFixture.add_completed(sim, 1, "usa_defence", Vector2i(10, 10))
	var target: int = sim.spawn(2, Vector2(16.5, 10.5), "usa_builder")
	sim.step()
	var row: Dictionary = _rows(sim)[0] if not _rows(sim).is_empty() else {}
	runner.check(row.get("launcher_id") == defence and row.get("weapon") == "battery" and row.get("ticks_left") == 300 and row.get("speed") == 2.0, "PJ12 a battery missile is a projectile of the building with 300 ticks of fuel, got %s" % [row])
	runner.check(_hp(sim, target) == 250000 and _events(sim, "shot").size() == 1, "PJ12 the launch alone does no damage")
	var first_impact: int = -1
	for step in 80:
		sim.step()
		if first_impact == -1 and not _events(sim, "impact").is_empty(): first_impact = sim.tick() - 1
	runner.check(first_impact > 10 and _hp(sim, target) < 250000, "PJ12 the first missile lands after a flight, tick %d" % first_impact)
	return true

func test_missile_homes_on_a_moving_target(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_tank")
	_attack(sim, 1, "usa_rocket_infantry", Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [16.5, 16.0], "player": 2})
	sim.step()
	var row: Dictionary = _rows(sim)[0]
	var first_end: Array = row.end
	runner.check(row.weapon == "rocket" and row.ticks_left == 90 and row.speed == 6.0, "PJ13 a Rocket Trooper's rocket starts at 6 cells/s with its 90 ticks of fuel, got %s" % [row])
	var worst_miss: float = 0.0
	var rows: Array = _rows(sim)
	while not rows.is_empty():
		sim.step()
		rows = _rows(sim)
		if not rows.is_empty(): worst_miss = maxf(worst_miss, _gap(rows[0].end, _at(sim, target)))
	var landed: Array = _events(sim, "impact")
	runner.check(_at(sim, target)[0] > first_end[0] + 0.5 and worst_miss < 1e-9, "PJ13 the aim point follows the tank's centre every tick, off by %f" % worst_miss)
	runner.check(landed.size() == 1 and _gap(landed[0].point, _at(sim, target)) < 1e-9 and _hp(sim, target) == 480000 - 40000, "PJ13 the missile bursts on the tank and hurts it, got %s" % [landed])
	return true

func test_missile_accelerates_to_its_cap(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 17.2), "usa_builder")
	_attack(sim, 1, "usa_rocket_infantry", Vector2(10.5, 10.5), target)
	var rows: Array = []
	var speeds: Array = []
	var moved: Array = []
	var last: Array = []
	for step in 60:
		sim.step()
		rows = _rows(sim)
		if rows.is_empty(): break
		speeds.append(rows[0].speed)
		if not last.is_empty(): moved.append(_gap(last, rows[0].position))
		last = rows[0].position
	runner.check(speeds.size() > 6 and absf(speeds[0] - 6.0) < 1e-9 and absf(speeds[1] - 6.9) < 1e-9 and absf(speeds[3] - 8.7) < 1e-9, "PJ20 the rocket gains 27 cells/s per second from 6, got %s" % [speeds])
	runner.check(speeds.max() == 9.0 and speeds[speeds.size() - 1] == 9.0, "PJ20 and stops at 9 cells/s")
	var steady: bool = true
	for index in moved.size(): steady = steady and absf(moved[index] - speeds[index + 1] / TICKS_PER_SECOND) < 1e-5
	runner.check(steady, "PJ20 each tick it gains speed first and then flies the new speed / 30, moves %s" % [moved])
	return true

func test_battery_missile_accelerates_slowly_to_16(runner) -> bool:
	var sim = _world()
	sim.add_player(3, 0)
	EconomyFixture.add_completed(sim, 1, "usa_power_plant", Vector2i(1, 1))
	EconomyFixture.add_completed(sim, 1, "usa_defence", Vector2i(10, 10))
	sim.spawn(2, Vector2(19.0, 10.5), "usa_builder")
	var speeds: Array = []
	var positions: Array = []
	for step in 90:
		sim.step()
		if not _rows(sim).is_empty():
			speeds.append(_rows(sim)[0].speed)
			positions.append(_rows(sim)[0].position)
		if not _rows(sim).is_empty() and speeds.size() > 40: break
	runner.check(speeds.size() > 25 and absf(speeds[0] - 2.0) < 1e-9 and absf(speeds[1] - 2.6) < 1e-9, "PJ21 a battery missile leaves at 2 cells/s and gains 18 per second, got %s" % [speeds.slice(0, 4)])
	runner.check(speeds.max() == 16.0, "PJ21 up to 16 cells/s")
	runner.check(absf(_gap(positions[0], positions[1]) - 2.6 / TICKS_PER_SECOND) < 1e-5, "PJ21 the first flown tick covers the gained 2.6 cells/s, not the launch 2.0, got %f" % _gap(positions[0], positions[1]))
	return true

func test_scattered_missile_flies_straight_and_bursts_on_arrival(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 17.0), "usa_rifle_infantry")
	_attack(sim, 1, "usa_rocket_infantry", Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [18.5, 17.0], "player": 2})
	sim.step()
	var end: Array = _rows(sim)[0].end
	var rng: int = sim.snapshot().rng
	var steady: bool = true
	var drawn: bool = false
	var start: Array = _at(sim, target)
	while not _rows(sim).is_empty():
		sim.step()
		if _rows(sim).is_empty(): break
		steady = steady and _rows(sim)[0].end == end
		drawn = drawn or sim.snapshot().rng != rng
	var landed: Array = _events(sim, "impact")
	runner.check(steady and _gap(start, _at(sim, target)) > 0.3 and not drawn, "PJ22 a scattered rocket keeps its aim point while the infantry walks off, with no draw in flight")
	runner.check(landed.size() == 1 and landed[0].point == end, "PJ22 and it bursts there on arrival, got %s" % [landed])
	return true

func _fuel_kind(fuel: int) -> String:
	var row: Dictionary = Registry.kind("frc_rocket_infantry").duplicate(true)
	row.weapon_overrides = {"rocket": {"fuel": fuel}}
	Registry.add_test_kind("fuel_%d" % fuel, row)
	return "fuel_%d" % fuel

func _chase(kind: String) -> Dictionary:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 17.0), "frc_light_vehicle")
	var shooter: int = _attack(sim, 1, kind, Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [10.5, 30.5], "player": 2})
	sim.step()
	var launched: int = sim.tick() - 1
	_steps_until_impact(sim)
	return {"sim": sim, "target": target, "shooter": shooter, "launched": launched, "impact": _events(sim, "impact")}

func test_missile_out_of_fuel_bursts_where_it_is(runner) -> bool:
	var dry: Dictionary = _chase(_fuel_kind(20))
	var landed: Array = dry.impact
	var gone: bool = landed.size() == 1 and landed[0].tick == dry.launched + 20
	runner.check(gone and landed[0].victims.is_empty() and not landed[0].target_there, "PJ23 a missile with 20 ticks of fuel bursts empty at the 20th tick behind a fleeing pickup, got %s" % [landed])
	var travelled: float = _gap(landed[0].point, [10.5, 10.5]) if not landed.is_empty() else 0.0
	runner.check(travelled > 5.0 and travelled < 6.5 and _hp(dry.sim, dry.target) == 180000, "PJ23 it burst %f cells out (20 ticks of 6 to 9 cells/s) and the pickup is whole" % travelled)
	var fed: Dictionary = _chase("frc_rocket_infantry")
	runner.check(fed.impact.size() == 1 and _hp(fed.sim, fed.target) < 180000, "PJ23 control: with the stock 38 ticks the same chase hits")
	Registry.clear_test_kinds()
	return true

func test_missile_with_a_lost_target_flies_on_and_bursts_there(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 17.0), "usa_builder")
	var bystander: int = sim.spawn(2, Vector2(10.5, 20.0), "usa_builder")
	_attack(sim, 1, "usa_rocket_infantry", Vector2(10.5, 10.5), target)
	for step in 3: sim.step()
	var end: Array = _rows(sim)[0].end
	sim.remove_object(target)
	var steady: bool = true
	while not _rows(sim).is_empty():
		sim.step()
		if not _rows(sim).is_empty(): steady = steady and _rows(sim)[0].end == end
	var landed: Array = _events(sim, "impact")
	runner.check(steady and landed.size() == 1 and landed[0].point == end, "PJ24 the missile keeps flying to the last known centre and bursts there, got %s" % [landed])
	runner.check(landed.size() == 1 and landed[0].victims.is_empty() and not landed[0].target_there and _hp(sim, bystander) == 250000, "PJ24 with no victim and no target")
	return true

func test_heavy_tank_shell_flies_at_12(runner) -> bool:
	var ticks: Dictionary = {}
	for kind in ["usa_heavy_tank", "usa_tank"]:
		var sim = _world()
		var target: int = sim.spawn(2, Vector2(10.5, 16.5), "usa_builder")
		_attack(sim, 1, kind, Vector2(10.5, 10.5), target)
		sim.step()
		ticks[kind] = _rows(sim)[0].ticks_left
	var length: float = 6.0
	runner.check(ticks.usa_heavy_tank == ceili(length / (12.0 / TICKS_PER_SECOND)) + 1 and ticks.usa_tank == ceili(length / (16.0 / TICKS_PER_SECOND)) + 1, "PJ25 the Heavy Tank's cannon shell flies at 12 cells/s, the Battle Tank's at 16, got %s" % [ticks])
	return true

func test_rocket_trooper_rocket_has_90_ticks_of_fuel(runner) -> bool:
	var fuel: Dictionary = {}
	for kind in ["usa_rocket_infantry", "frc_rocket_infantry", "china_rocket_infantry"]:
		if Registry.kind(kind).is_empty(): continue
		var sim = _world()
		var target: int = sim.spawn(2, Vector2(10.5, 16.5), "usa_builder")
		_attack(sim, 1, kind, Vector2(10.5, 10.5), target)
		sim.step()
		fuel[kind] = _rows(sim)[0].ticks_left
	runner.check(fuel.get("usa_rocket_infantry") == 90 and fuel.get("frc_rocket_infantry") == 38 and fuel.get("china_rocket_infantry") == 38, "PJ26 the Rocket Trooper's rocket has 90 ticks of fuel, the stock rocket 38, got %s" % [fuel])
	return true

func test_missile_rows(runner) -> bool:
	var rows := {"rocket": [6, 27, 9, 38], "pickup_rocket": [6, 27, 9, 30], "battery": [2, 18, 16, 300]}
	for weapon: String in rows:
		var row: Dictionary = Shared.WEAPONS[weapon]
		runner.check([row.speed, row.accel, row.top_speed, row.fuel] == rows[weapon], "PJ27 %s: launch speed, acceleration, top speed, fuel" % weapon)
	return true

func _fogged() -> RefCounted:
	var sim = Simulation.new([], Vector2i(32, 32))
	for player in [1, 2, 3]: sim.add_player(player, 0)
	return sim

func _in_map(point: Array) -> bool:
	return point[0] >= 0.0 and point[1] >= 0.0 and point[0] < 32.0 and point[1] < 32.0

func test_shells_off_the_map_stay_out_of_the_view(runner) -> bool:
	var off_map: int = 0
	var shown: int = 0
	for x in [3.5, 6.5, 9.5]:
		var sim = _fogged()
		var target: int = sim.spawn(2, Vector2(x + 4.0, 31.72), "frc_builder")
		_attack(sim, 1, "usa_tank", Vector2(x, 31.4), target)
		for tick in 1500:
			sim.step()
			if _rows(sim).is_empty() and Fixture.object(sim, target).is_empty(): break
			for row in _rows(sim): off_map += 0 if _in_map(row.position) else 1
			for row in sim.view_state(2).get("projectiles", []): shown += 0 if _in_map(row.position) else 1
	runner.check(off_map > 0, "PJ14 fixture: a scattered shell ends outside the map")
	runner.check(shown == 0, "PJ14 the view shows no shell outside the map, got %d" % shown)
	return true

func test_next_projectile_id_is_in_the_snapshot(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_builder")
	runner.check(sim.snapshot().get("next_projectile_id") == 1, "PJ15 a fresh world starts ids at 1")
	_attack(sim, 1, "usa_tank", Vector2(10.5, 10.5), target)
	sim.step()
	_steps_until_gone(sim)
	runner.check(sim.snapshot().get("next_projectile_id") == 2 and not sim.snapshot().has("projectiles"), "PJ15 the counter outlives the shell, got %s" % [sim.snapshot().get("next_projectile_id")])
	return true

func _orphan_shell(owner: int, kind: String) -> RefCounted:
	var sim = _world()
	sim.add_player(3, 0)
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_builder")
	var shooter: int = _attack(sim, owner, kind, Vector2(10.5, 10.5), target)
	sim.step()
	sim.remove_object(shooter)
	return sim

func test_owner_and_weapon_change_the_hash(runner) -> bool:
	var base = _orphan_shell(1, "usa_tank")
	runner.check(_rows(base).size() == 1 and base.tick_hash() == _orphan_shell(1, "usa_tank").tick_hash(), "PJ16 fixture: one shell, repeatable hash")
	runner.check(base.tick_hash() != _orphan_shell(3, "usa_tank").tick_hash(), "PJ16 the shell's owner is hashed")
	runner.check(base.tick_hash() != _orphan_shell(1, "frc_tank").tick_hash(), "PJ16 the shell's weapon is hashed")
	return true

func test_target_there_means_the_target_is_a_victim(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_rifle_infantry")
	EconomyFixture.set_hp(sim, target, 100000000)
	for index in 4: _attack(sim, 1, "usa_tank", Vector2(8.5 + index, 10.5), target)
	var consistent: bool = true
	var missed: bool = false
	var struck: bool = false
	for step in 400:
		sim.step()
		for impact: Dictionary in _events(sim, "impact"):
			var among: bool = impact.victims.any(func(v: Dictionary) -> bool: return v.id == target)
			consistent = consistent and impact.target_there == among
			missed = missed or not among
			struck = struck or among
	runner.check(missed and struck, "PJ17 fixture: scattered shells both miss and strike a living target")
	runner.check(consistent, "PJ17 target_there is true exactly when the target is among the victims")
	return true

func test_view_rows_follow_the_fog_and_trim_other_teams(runner) -> bool:
	for near in [true, false]:
		var sim = _fogged()
		var target: int = sim.spawn(3, Vector2(10.5, 16.0), "usa_builder")
		_attack(sim, 2, "usa_tank", Vector2(10.5, 10.5), target)
		sim.spawn(1, Vector2(14.5, 13.0) if near else Vector2(30.5, 30.5), "usa_builder")
		sim.step()
		sim.step()
		var own: Array = sim.view_state(2).get("projectiles", [])
		var seen: Array = sim.view_state(1).get("projectiles", [])
		runner.check(own.size() == 1 and own[0].has("launcher_id") and own[0].has("end") and own[0].has("ticks_left"), "PJ18 the owner's team gets the full row, got %s" % [own])
		var keys: Array = seen[0].keys() if not seen.is_empty() else []
		keys.sort()
		runner.check(seen.size() == (1 if near else 0), "PJ18 another team sees a shell only over a lit cell (watcher near %s), got %d" % [near, seen.size()])
		runner.check(not near or keys == ["id", "owner", "position", "weapon"], "PJ18 and only its id, owner, weapon and position, got %s" % [keys])
	return true

func _crates_after_double_hit(shell_kind: String, rifle_kind: String) -> int:
	var sim = _world()
	var victim: int = sim.spawn(2, Vector2(10.5, 16.5), "usa_builder")
	_attack(sim, 1, shell_kind, Vector2(10.5, 10.5), victim)
	sim.step()
	while _rows(sim)[0].ticks_left > 1: sim.step()
	var rifle: int = _attack(sim, 1, rifle_kind, Vector2(10.5, 14.5), victim)
	EconomyFixture.set_hp(sim, victim, 1000)
	sim.step()
	var rifle_shots: int = _events(sim, "shot").filter(func(e: Dictionary) -> bool: return e.attacker_id == rifle).size()
	return _crates(sim).size() if rifle_shots == 1 and _events(sim, "impact").size() == 1 and Fixture.object(sim, victim).is_empty() else -1

func test_landed_damage_is_credited_before_instant_damage(runner) -> bool:
	runner.check(_crates_after_double_hit("frc_heavy_tank", "usa_rifle_infantry") == 1, "PJ19 a salvager's shell and a rifle kill the tank together: the shell is credited, the crate drops")
	runner.check(_crates_after_double_hit("usa_tank", "frc_rifle_infantry") == 0, "PJ19 a plain shell and a salvager's rifle: the shell is credited first, no crate")
	return true

func _shell_row() -> Dictionary:
	return {"owner": 1, "weapon": "cannon", "launcher_id": 900, "target_id": 901, "position": [10.5, 10.5], "end": [10.5, 16.5], "ticks_left": 10, "radius": 0.2, "bends": true}

func _missile_row() -> Dictionary:
	var row: Dictionary = _shell_row()
	row.merge({"weapon": "rocket", "speed": 6.0, "accel": 27.0, "top_speed": 9.0}, true)
	return row

func _hash_with(row: Dictionary) -> String:
	var sim = _world()
	Projectiles.add(sim, row)
	return sim.tick_hash()

func test_hash_words_each_matter(runner) -> bool:
	var shell: String = _hash_with(_shell_row())
	var missile: String = _hash_with(_missile_row())
	runner.check(shell == _hash_with(_shell_row()) and missile == _hash_with(_missile_row()) and shell != missile, "PJ16 fixture: equal rows hash equal")
	var bent: Dictionary = _shell_row()
	bent.bends = false
	runner.check(shell != _hash_with(bent), "PJ16 bends is hashed")
	var wide: Dictionary = _shell_row()
	wide.radius = 0.52
	runner.check(shell != _hash_with(wide), "PJ16 the blast radius is hashed")
	var fast: Dictionary = _missile_row()
	fast.speed = 6.5
	runner.check(missile != _hash_with(fast), "PJ16 a missile's speed is hashed")
	return true

func _watched(point: Array) -> Array:
	var sim = _fogged()
	sim.spawn(1, Vector2(31.5, 9.5), "usa_builder")
	sim.step()
	var row: Dictionary = _shell_row()
	row.owner = 2
	row.position = point
	Projectiles.add(sim, row)
	return sim.view_state(1).get("projectiles", [])

func test_shell_at_the_left_edge_stays_out_of_the_view(runner) -> bool:
	runner.check(_watched([31.5, 9.5]).size() == 1, "PJ14 control: a shell over the watcher's lit cell is shown")
	runner.check(_watched([-0.4, 10.5]).is_empty(), "PJ14 a shell left of the map whose wrapped fog index is the lit cell at the end of the row above is not shown")
	return true

func test_shell_just_inside_the_right_edge_is_shown(runner) -> bool:
	runner.check(_watched([31.9999999, 9.5]).size() == 1, "PJ14 a shell 1e-7 inside the right edge is on the map, even where a float32 rounds it to 32")
	return true

func test_spent_flight_lands(runner) -> bool:
	var sim = _world()
	var row: Dictionary = _shell_row()
	row.ticks_left = 0
	Projectiles.add(sim, row)
	sim.step()
	runner.check(_rows(sim).is_empty(), "PJ28 a shot with no ticks left lands instead of flying on with a negative count")
	var landed: Array = _events(sim, "impact")
	runner.check(landed.size() == 1 and landed[0].point == [10.5, 16.5], "PJ28 and it bursts at its end point, got %s" % [landed])
	return true

func _pickup_rocket_kind() -> String:
	var row: Dictionary = Registry.kind("frc_light_vehicle").duplicate(true)
	row.erase("weapon_tiers")
	row.weapon = "pickup_rocket"
	Registry.add_test_kind("pj_pickup_rocket", row)
	return "pj_pickup_rocket"

func test_pickup_rocket_homes_on_infantry(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 15.5), "usa_rifle_infantry")
	_attack(sim, 1, _pickup_rocket_kind(), Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [16.5, 15.5], "player": 2})
	var rng: int = sim.snapshot().rng
	sim.step()
	var row: Dictionary = _rows(sim)[0] if not _rows(sim).is_empty() else {}
	runner.check(row.get("weapon") == "pickup_rocket" and row.get("bends") == true and row.get("end") == _at(sim, target) and sim.snapshot().rng == rng, "PJ29 the Armed Pickup's rocket aims at the infantry's centre with no scatter draw, got %s" % [row])
	var worst_miss: float = 0.0
	while not _rows(sim).is_empty():
		sim.step()
		if not _rows(sim).is_empty(): worst_miss = maxf(worst_miss, _gap(_rows(sim)[0].end, _at(sim, target)))
	var landed: Array = _events(sim, "impact")
	runner.check(worst_miss < 1e-9 and landed.size() == 1 and landed[0].target_there, "PJ29 it follows the walking infantry's centre every tick and hits it, got %s" % [landed])
	Registry.clear_test_kinds()
	return true

func test_missile_at_a_loaded_target_flies_to_the_last_point(runner) -> bool:
	var sim = _world()
	var car: int = sim.spawn(2, Vector2(10.5, 15.5), "usa_light_vehicle")
	var target: int = sim.spawn(2, Vector2(11.5, 15.5), "usa_rifle_infantry")
	_attack(sim, 1, _pickup_rocket_kind(), Vector2(10.5, 10.5), target)
	for step in 4: sim.step()
	Fixture.send(sim, {"type": "enter", "entity_ids": [target], "target_id": car, "player": 2})
	var end: Array = _rows(sim)[0].end
	var loaded: bool = false
	var steady_after: bool = true
	while not _rows(sim).is_empty():
		sim.step()
		if _rows(sim).is_empty(): break
		if loaded: steady_after = steady_after and _rows(sim)[0].end == end
		elif Fixture.object(sim, target).has("container_id"):
			loaded = true
			end = _rows(sim)[0].end
			Fixture.send(sim, {"type": "move", "entity_ids": [car], "target": [3.5, 15.5], "player": 2})
	var landed: Array = _events(sim, "impact")
	runner.check(loaded and steady_after, "PJ30 fixture: the target boarded mid-flight and the aim point then stood still while the car drove off")
	runner.check(landed.size() == 1 and landed[0].point == end and not landed[0].target_there and not landed[0].victims.any(func(v: Dictionary) -> bool: return v.id == car), "PJ30 the missile bursts at the last point, not on the car, got %s" % [landed])
	Registry.clear_test_kinds()
	return true

func test_missile_hits_a_building(runner) -> bool:
	var sim = _world()
	var building: int = EconomyFixture.add_completed(sim, 2, "usa_barracks", Vector2i(10, 16))
	var before: int = _hp(sim, building)
	_attack(sim, 1, "usa_rocket_infantry", Vector2(11.5, 11.5), building)
	sim.step()
	var end: Array = _rows(sim)[0].end
	_steps_until_gone(sim)
	var landed: Array = _events(sim, "impact")
	runner.check(landed.size() == 1 and landed[0].target_there and landed[0].victims.any(func(v: Dictionary) -> bool: return v.id == building), "PJ31 the rocket bursts on the building and names it, got %s" % [landed])
	runner.check(_hp(sim, building) < before and end == [11.0, 17.0], "PJ31 and the building loses hit points, aim %s hp %d of %d" % [end, _hp(sim, building), before])
	return true
