@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fixture = preload("res://tests/combat_fixture.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const TICKS_PER_SECOND: float = 30.0
const BEND_PER_TICK: float = 4.0 / 30.0

func cases() -> Array[Callable]:
	return [test_weapon_speed_rows, test_shell_launches_then_lands, test_instant_weapons_stay_instant, test_shell_bends_after_a_walker, test_shell_at_infantry_flies_straight, test_blast_hits_whatever_is_in_it, test_lost_target_bursts_at_last_point, test_retaliation_waits_for_impact, test_kill_credit_and_crate_wait_for_impact, test_shooter_dies_the_tick_it_fires, test_projectiles_change_the_hash, test_defence_missile_travels, test_missile_flies_straight]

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
	var speeds := {"cannon": 16, "light_tank_gun": 16, "light_tank_gun_plus": 16, "twin_gun": 12, "pickup_cannon": 12, "scrap_gun": 12, "scrap_gun_1": 16, "scrap_gun_2": 20, "rocket": 6, "pickup_rocket": 6, "battery": 6}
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
	runner.check(row.get("launcher_id") == defence and row.get("weapon") == "battery" and row.get("ticks_left") == _flight("battery", row), "PJ12 a battery missile is a projectile of the building, got %s" % [row])
	runner.check(_hp(sim, target) == 250000 and _events(sim, "shot").size() == 1, "PJ12 the launch alone does no damage")
	var first_impact: int = -1
	for step in 80:
		sim.step()
		if first_impact == -1 and not _events(sim, "impact").is_empty(): first_impact = sim.tick() - 1
	runner.check(first_impact == row.get("ticks_left", -1) and _hp(sim, target) < 250000, "PJ12 the first missile lands after its flight, tick %d" % first_impact)
	return true

func test_missile_flies_straight(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 16.0), "usa_tank")
	_attack(sim, 1, "usa_rocket_infantry", Vector2(10.5, 10.5), target)
	Fixture.send(sim, {"type": "move", "entity_ids": [target], "target": [16.5, 16.0], "player": 2})
	sim.step()
	var row: Dictionary = _rows(sim)[0]
	runner.check(row.weapon == "rocket" and row.ticks_left == _flight("rocket", row) and row.ticks_left > 20, "PJ13 a rocket crosses at 6 cells/s, got %s" % [row])
	var steady: bool = true
	while not _rows(sim).is_empty():
		sim.step()
		if not _rows(sim).is_empty(): steady = steady and _rows(sim)[0].end == row.end
	runner.check(steady, "PJ13 for now a rocket does not bend")
	return true
