@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fixture = preload("res://tests/combat_fixture.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const ROCKET: int = 40000
const CANNON: int = 60000

func cases() -> Array[Callable]:
	return [test_lone_heavy_cancels_then_waits_30_ticks, test_defended_target_geometry, test_only_missiles_are_cancelled, test_two_lasers_stop_two_rockets, test_lowest_id_laser_fires_and_event_names_it, test_allied_rocket_is_not_cancelled, test_contained_unit_does_not_defend, test_laser_state_in_snapshot_and_digest, test_laser_past_the_target_does_not_cover, test_cut_where_the_line_enters_laser_range, test_cut_with_laser_just_past_the_target, test_tangent_laser_gives_a_finite_cut, test_armed_pickup_rocket_tier_is_cancelled, test_battery_missile_is_cancelled]

func _world() -> RefCounted:
	var sim = Fixture.world()
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	return sim

func _attack(sim, owner: int, kind: String, at: Vector2, target: int) -> int:
	var id: int = sim.spawn(owner, at, kind)
	Fixture.send(sim, {"type": "attack", "entity_ids": [id], "target_id": target, "player": owner})
	return id

func _shot(sim, attacker: int) -> Dictionary:
	for event in sim.snapshot().combat_events:
		if event.type == "shot" and event.attacker_id == attacker: return event
	return {}

func _damage(sim, attacker: int) -> int:
	return _shot(sim, attacker).get("damage", -1)

func _hp(sim, id: int) -> int:
	for unit in sim.snapshot().entities:
		if unit.id == id: return unit.hp
	return -1

func _step_to(sim, tick: int) -> void:
	while sim.tick() < tick: sim.step()

func _laser_ready(sim, id: int) -> int:
	for unit in sim.snapshot().entities:
		if unit.id == id: return unit.combat.get("laser_ready_tick", -1)
	return -1

func test_lone_heavy_cancels_then_waits_30_ticks(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	var first: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 10.5), heavy)
	sim.step()
	var shot: Dictionary = _shot(sim, first)
	runner.check(shot.get("damage", -1) == 0 and _hp(sim, heavy) == 550000, "PD1 a rocket at a lone Heavy Tank is cancelled: no damage, the shot event stays")
	var second: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(12.5, 10.5), heavy)
	sim.step()
	runner.check(_damage(sim, second) == ROCKET and _hp(sim, heavy) == 550000 - ROCKET, "PD1 the next rocket one tick later hits")
	_step_to(sim, 29)
	var third: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(8.5, 10.5), heavy)
	sim.step()
	runner.check(_damage(sim, third) == ROCKET, "PD1 at tick 29 the laser is still waiting, the rocket hits")
	sim.step()
	runner.check(_damage(sim, first) == 0, "PD1 at tick 30 the laser is ready again and cancels the first trooper's second rocket")
	return true

func _cluster(sim, x: float, heavy_at: Variant, shooter_kind: String = "usa_rocket_infantry") -> Array:
	var target: int = sim.spawn(1, Vector2(x, 15.5), "usa_tank")
	if heavy_at != null: sim.spawn(1, Vector2(x, 15.5) + heavy_at, "usa_heavy_tank")
	return [_attack(sim, 2, shooter_kind, Vector2(x, 10.5), target), target]

func test_defended_target_geometry(runner) -> bool:
	var sim = _world()
	var near: Array = _cluster(sim, 3.5, Vector2(2, 0))
	var far: Array = _cluster(sim, 11.5, Vector2(0, 6))
	var off_line: Array = _cluster(sim, 19.5, Vector2(3, 0))
	var target: int = sim.spawn(1, Vector2(27.5, 16.5), "usa_tank")
	sim.spawn(1, Vector2(29.5, 11.5), "usa_heavy_tank")
	var scan: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(27.5, 10.5), target)
	sim.step()
	runner.check(_damage(sim, near[0]) == 0, "PD2 a Battle Tank 2 cells from a Heavy Tank is covered")
	runner.check(_damage(sim, far[0]) == ROCKET, "PD2 a target 6 cells from the Heavy Tank is not")
	runner.check(_damage(sim, off_line[0]) == ROCKET, "PD2 a shot line 3 cells from the Heavy Tank is not covered")
	runner.check(_damage(sim, scan) == ROCKET, "PD2 a Heavy Tank 2 cells from the shot line but 5.4 cells from the target (scan 4.8) does not cover it")
	return true

func test_only_missiles_are_cancelled(runner) -> bool:
	var sim = _world()
	var rocket: Array = _cluster(sim, 5.5, Vector2(2, 0))
	var cannon: Array = _cluster(sim, 15.5, Vector2(2, 0), "usa_tank")
	sim.step()
	runner.check(_damage(sim, rocket[0]) == 0, "PD3 control: the rocket beside a Heavy Tank is cancelled")
	runner.check(_damage(sim, cannon[0]) == CANNON, "PD3 a cannon shell beside it is not")
	return true

func test_two_lasers_stop_two_rockets(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_tank")
	var heavy_a: int = sim.spawn(1, Vector2(12.5, 15.5), "usa_heavy_tank")
	var heavy_b: int = sim.spawn(1, Vector2(8.5, 15.5), "usa_heavy_tank")
	var shooters: Array = []
	for x in [9.5, 10.5, 11.5]: shooters.append(_attack(sim, 2, "usa_rocket_infantry", Vector2(x, 10.5), tank))
	sim.step()
	var damage: Array = shooters.map(func(id: int) -> int: return _damage(sim, id))
	runner.check(damage == [0, 0, ROCKET], "PD4 two lasers stop two rockets in one tick, the third hits, got %s" % [damage])
	runner.check(_laser_ready(sim, heavy_a) == 30 and _laser_ready(sim, heavy_b) == 30, "PD4 both lasers wait")
	return true

func test_lowest_id_laser_fires_and_event_names_it(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_tank")
	var low: int = sim.spawn(1, Vector2(12.5, 15.5), "usa_heavy_tank")
	var high: int = sim.spawn(1, Vector2(8.5, 15.5), "usa_heavy_tank")
	var shooter: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 10.5), tank)
	sim.step()
	var events: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "intercept")
	runner.check(events.size() == 1 and events[0].defender_id == low and events[0].attacker_id == shooter and events[0].target_id == tank and events[0].tick == 0, "PD5 one intercept event names defender, attacker and target, got %s" % [events])
	var at: Array = events[0].at if not events.is_empty() else []
	runner.check(at.size() == 2 and absf(at[0] - 10.5) < 1e-9 and at[1] >= 10.5 and at[1] <= 15.5, "PD5 the event carries the point where the shot line enters the laser's range, got %s" % [at])
	runner.check(_laser_ready(sim, low) == 30 and _laser_ready(sim, high) == 0, "PD5 only the lowest-id ready laser waits")
	return true

func test_allied_rocket_is_not_cancelled(runner) -> bool:
	var sim = Fixture.world()
	sim.add_player(1, 0, "human", 1)
	sim.add_player(2, 0, "human", 1)
	sim.add_player(3, 0, "human", 3)
	sim.add_player(4, 0, "human", 4)
	var tank: int = sim.spawn(3, Vector2(10.5, 15.5), "usa_tank")
	sim.spawn(1, Vector2(12.5, 15.5), "usa_heavy_tank")
	var ally: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(9.5, 10.5), tank)
	var enemy: int = _attack(sim, 4, "usa_rocket_infantry", Vector2(11.5, 10.5), tank)
	sim.step()
	runner.check(_damage(sim, enemy) == 0, "PD6 control: the enemy's rocket is cancelled")
	runner.check(_damage(sim, ally) == ROCKET, "PD6 an allied rocket is not")
	return true

func test_contained_unit_does_not_defend(runner) -> bool:
	var row: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
	row.point_defence = Registry.kind("usa_heavy_tank").get("point_defence", {}).duplicate(true)
	Registry.add_test_kind("pd_infantry", row)
	var sim = _world()
	var open_tank: int = sim.spawn(1, Vector2(5.5, 15.5), "usa_tank")
	sim.spawn(1, Vector2(7.5, 15.5), "pd_infantry")
	var shut_tank: int = sim.spawn(1, Vector2(20.5, 15.5), "usa_tank")
	var car: int = sim.spawn(1, Vector2(20.5, 17.5), "usa_light_vehicle")
	var inside: int = sim.spawn(1, Vector2(22.5, 17.5), "pd_infantry")
	Fixture.send(sim, {"type": "enter", "entity_ids": [inside], "target_id": car})
	var boarded: bool = false
	for i in range(400):
		sim.step()
		boarded = sim.snapshot().entities.any(func(u: Dictionary) -> bool: return u.id == inside and u.get("container_id", -1) == car)
		if boarded: break
	var open: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(5.5, 10.5), open_tank)
	var shut: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(20.5, 10.5), shut_tank)
	sim.step()
	Registry.clear_test_kinds()
	runner.check(boarded, "PD7 the defender boarded the car")
	runner.check(_damage(sim, open) == 0, "PD7 control: the same defender outside cancels")
	runner.check(_damage(sim, shut) == ROCKET, "PD7 inside the car it does not")
	return true

func _run_to_cancel() -> RefCounted:
	var sim = _world()
	var heavy: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	_attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 10.5), heavy)
	sim.step()
	return sim

func test_laser_state_in_snapshot_and_digest(runner) -> bool:
	var first = _run_to_cancel()
	var second = _run_to_cancel()
	var state: Dictionary = first.snapshot()
	var heavy: Dictionary = state.entities.filter(func(u: Dictionary) -> bool: return u.kind == "usa_heavy_tank")[0]
	runner.check(heavy.combat.get("laser_ready_tick") == 30, "PD8 the cooldown is in the snapshot")
	runner.check(StateHash.digest(state) == StateHash.digest(second.snapshot()), "PD8 two runs give equal digests")
	second._entities[heavy.id].combat.laser_ready_tick = 31
	runner.check(StateHash.digest(state) != StateHash.digest(second.snapshot()), "PD8 two states differing only in the laser's ready tick give different digests")
	var fresh = _world()
	fresh.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	var rested: Dictionary = fresh.snapshot().entities[0]
	runner.check(rested.combat.get("laser_ready_tick") == 0 and rested.kind == "usa_heavy_tank", "PD8 a rested laser reads 0 and other kinds carry no key")
	var tank: Dictionary = _world().snapshot()
	var plain = _world()
	plain.spawn(1, Vector2(5.5, 5.5), "usa_tank")
	runner.check(not plain.snapshot().entities[0].combat.has("laser_ready_tick") and tank.entities.is_empty(), "PD8 a Battle Tank has no laser key")
	return true

func test_laser_past_the_target_does_not_cover(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(1, Vector2(10.5, 14.5), "usa_tank")
	sim.spawn(1, Vector2(10.5, 17.5), "usa_heavy_tank")
	var shooter: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 10.5), target)
	sim.step()
	runner.check(_damage(sim, shooter) == ROCKET, "PD10 a laser 3 cells past the target, on the line's extension but not on the shot, does not cancel it")
	return true

func test_cut_where_the_line_enters_laser_range(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	_attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 8.5), heavy)
	sim.step()
	var events: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "intercept")
	var at: Array = events[0].at if not events.is_empty() else []
	runner.check(at.size() == 2 and absf(at[0] - 10.5) < 1e-9 and absf(at[1] - 12.9) < 1e-9, "PD11 a rocket at the Heavy Tank itself is cut where its line enters the 2.6-cell laser range, got %s" % [at])
	return true

func test_cut_with_laser_just_past_the_target(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 13.5), "usa_tank")
	sim.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	_attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 8.5), tank)
	sim.step()
	var events: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "intercept")
	var at: Array = events[0].at if not events.is_empty() else []
	runner.check(at.size() == 2 and absf(at[0] - 10.5) < 1e-9 and absf(at[1] - 12.9) < 1e-9, "PD12 with the laser 2 cells behind the target the cut is still where the line enters its 2.6-cell range, got %s" % [at])
	return true

func test_tangent_laser_gives_a_finite_cut(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(24.25, 15.5), "usa_tank")
	sim.spawn(1, Vector2(26.0, 13.5), "usa_heavy_tank")
	_attack(sim, 2, "usa_rocket_infantry", Vector2(20.5, 10.5), tank)
	sim.step()
	var events: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "intercept")
	var at: Array = events[0].at if not events.is_empty() else []
	runner.check(at.size() == 2 and is_finite(at[0]) and is_finite(at[1]), "PD13 a shot line grazing the laser's range circle still gives a finite cut, got %s" % [at])
	return true

func test_armed_pickup_rocket_tier_is_cancelled(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, Vector2(10.5, 15.5), "usa_heavy_tank")
	var rocket: int = sim.spawn(2, Vector2(10.5, 10.5), "frc_light_vehicle")
	var cannon: int = sim.spawn(2, Vector2(14.5, 10.5), "frc_light_vehicle")
	sim._entities[rocket].combat.tier = 2
	sim._entities[cannon].combat.tier = 1
	for id in [rocket, cannon]: Fixture.send(sim, {"type": "attack", "entity_ids": [id], "target_id": heavy, "player": 2})
	sim.step()
	runner.check(_damage(sim, rocket) == 0, "PD14 a tier-2 Armed Pickup's rocket is cancelled by the Heavy Tank's laser")
	runner.check(_damage(sim, cannon) > 0, "PD14 control: the tier-1 cannon is not")
	return true

func test_battery_missile_is_cancelled(runner) -> bool:
	var sim = _world()
	EconomyFixture.add_completed(sim, 2, "usa_power_plant", Vector2i(1, 1))
	var battery: int = EconomyFixture.add_completed(sim, 2, "usa_defence", Vector2i(10, 10))
	var covered: int = sim.spawn(1, Vector2(10.5, 16.5), "usa_tank")
	var heavy: int = sim.spawn(1, Vector2(12.5, 16.5), "usa_heavy_tank")
	sim.step()
	var shots: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "shot" and e.attacker_id == battery)
	var cuts: Array = sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == "intercept" and e.attacker_id == battery)
	runner.check(shots.size() == 1 and shots[0].target_id == covered and shots[0].damage == 0 and _hp(sim, covered) == 480000 and cuts.size() == 1 and cuts[0].defender_id == heavy, "PD15 a Missile Battery's shot at a tank beside an enemy Heavy Tank is cancelled and the laser is named, got %s %s" % [shots, cuts])
	return true
