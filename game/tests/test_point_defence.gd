@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fixture = preload("res://tests/combat_fixture.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Projectiles = preload("res://scripts/simulation/projectiles.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const ROCKET: int = 40000
const HEAVY_AT := Vector2(10.5, 15.5)

func cases() -> Array[Callable]:
	return [test_rocket_is_shot_down_in_flight, test_one_rocket_per_30_ticks_nearest_first, test_tie_goes_to_the_lowest_id, test_scan_reaches_4_8_but_fire_needs_2_5, test_rescan_every_15_ticks, test_rescan_2_ticks_after_a_lost_target, test_two_lasers_take_one_missile_each, test_squad_volley_loses_one_rocket_per_30_ticks, test_shells_are_never_lasered, test_allied_missiles_are_not_lasered, test_contained_unit_does_not_defend, test_lasered_missile_does_no_harm_and_gives_no_credit, test_laser_acts_before_the_landing, test_laser_that_dies_the_same_tick_still_fires, test_laser_state_in_snapshot_and_hash, test_ready_tick_changes_the_hash, test_battery_missile_is_shot_down, test_laser_hash_sequence_survives_a_removed_laser]

func _world() -> RefCounted:
	var sim = Fixture.world()
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	return sim

func _attack(sim, owner: int, kind: String, at: Vector2, target: int) -> int:
	var id: int = sim.spawn(owner, at, kind)
	Fixture.send(sim, {"type": "attack", "entity_ids": [id], "target_id": target, "player": owner})
	return id

func _still(owner: int, at: Vector2, fuel: int = 1000) -> Dictionary:
	return {"owner": owner, "weapon": "rocket", "launcher_id": 900, "target_id": 901, "position": [at.x, at.y], "end": [at.x, at.y + 8.0], "ticks_left": fuel, "radius": 0.2, "bends": false, "speed": 0.0, "accel": 0.0, "top_speed": 0.0}

func _hover(sim, owner: int, at: Vector2, fuel: int = 1000) -> void:
	Projectiles.add(sim, _still(owner, at, fuel))

func _rows(sim) -> Array:
	return sim.snapshot().get("projectiles", [])

func _missiles(sim) -> Array:
	return _rows(sim).filter(func(r: Dictionary) -> bool: return r.has("speed"))

func _events(sim, type: String) -> Array:
	return sim.snapshot().combat_events.filter(func(e: Dictionary) -> bool: return e.type == type)

func _combat(sim, id: int) -> Dictionary:
	return Fixture.object(sim, id).get("combat", {})

func _hp(sim, id: int) -> int:
	return Fixture.object(sim, id).get("hp", -1)

func _gap(a: Array, b: Vector2) -> float:
	return Vector2(a[0], a[1]).distance_to(b)

# Steps and collects what happens over the whole stretch, not just the last tick.
func _watch(sim, ticks: int, shooters: Array = []) -> Dictionary:
	var seen := {"shots": [], "impacts": 0, "deaths": 0}
	for step in ticks:
		sim.step()
		seen.shots.append_array(_events(sim, "intercept"))
		seen.impacts += _events(sim, "impact").filter(func(e: Dictionary) -> bool: return shooters.is_empty() or shooters.has(e.attacker_id)).size()
		seen.deaths += _events(sim, "death").size()
	return seen

func _run(sim, ticks: int) -> Array:
	return _watch(sim, ticks).shots

func _ticks_of(events: Array) -> Array:
	return events.map(func(e: Dictionary) -> int: return e.tick)

func _ids_of(events: Array) -> Array:
	return events.map(func(e: Dictionary) -> int: return e.projectile_id)

func test_rocket_is_shot_down_in_flight(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var trooper: int = _attack(sim, 2, "usa_rocket_infantry", Vector2(10.5, 10.5), heavy)
	var before: Array = []
	var gaps: Array = []
	var event: Dictionary = {}
	for step in 60:
		before = _missiles(sim)
		gaps.append(_gap(before[0].position, HEAVY_AT) if not before.is_empty() else INF)
		sim.step()
		if not _events(sim, "intercept").is_empty():
			event = _events(sim, "intercept")[0]
			break
	var row: Dictionary = before[0] if not before.is_empty() else {}
	runner.check(not event.is_empty() and event.tick > 0, "PD1 the rocket is shot down in flight, after the tick it launched, got %s" % [event])
	runner.check(event.get("defender_id") == heavy and event.get("attacker_id") == trooper and event.get("target_id") == heavy and event.get("projectile_id") == row.get("id"), "PD1 the event names the laser, the launcher, the rocket's target and the rocket, got %s" % [event])
	runner.check(event.get("at") == row.get("position") and gaps[-1] <= 2.5, "PD1 it dies where it flew, within 2.5 cells of the laser")
	runner.check(event.get("tick") == 15 and gaps[11] <= 2.5, "PD1 the scan at tick 0 saw nothing, the next at tick 15 found the rocket, already inside 2.5 cells since tick 11, got tick %s" % event.get("tick"))
	var rest: Dictionary = _watch(sim, 40, [trooper])
	runner.check(_missiles(sim).is_empty() and rest.impacts == 0 and _hp(sim, heavy) == 550000, "PD1 nothing bursts and the Heavy Tank is whole")
	return true

func test_one_rocket_per_30_ticks_nearest_first(runner) -> bool:
	var sim = _world()
	sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	_hover(sim, 2, HEAVY_AT + Vector2(0, 2.0))
	_hover(sim, 2, HEAVY_AT + Vector2(0, 1.0))
	_hover(sim, 2, HEAVY_AT + Vector2(0, 1.5))
	var shots: Array = _run(sim, 75)
	runner.check(_ids_of(shots) == [2, 3, 1] and _ticks_of(shots) == [0, 30, 60], "PD2 three rockets in reach: the nearest first, one per 30 ticks, got %s at %s" % [_ids_of(shots), _ticks_of(shots)])
	return true

func _tie_run(east_first: bool) -> Array:
	var sim = _world()
	sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var sides: Array = [Vector2(2, 0), Vector2(-2, 0)] if east_first else [Vector2(-2, 0), Vector2(2, 0)]
	for side: Vector2 in sides: _hover(sim, 2, HEAVY_AT + side)
	return _run(sim, 1)

func test_tie_goes_to_the_lowest_id(runner) -> bool:
	for east_first in [true, false]:
		var shots: Array = _tie_run(east_first)
		var expected_x: float = 12.5 if east_first else 8.5
		runner.check(shots.size() == 1 and shots[0].projectile_id == 1 and shots[0].at[0] == expected_x, "PD3 two rockets at the same distance: the lower id dies first (east first %s), got %s" % [east_first, shots])
	return true

func test_scan_reaches_4_8_but_fire_needs_2_5(runner) -> bool:
	for gap in [4.7, 5.0]:
		var sim = _world()
		var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
		_hover(sim, 2, HEAVY_AT + Vector2(0, gap))
		var shots: Array = _run(sim, 10)
		var tracked: Variant = _combat(sim, heavy).get("laser_target")
		runner.check(shots.is_empty() and (tracked == 1) == (gap < 4.8), "PD4 a rocket %.1f cells away is %s, and with the fire distance at 2.5 it is not shot, got %s %s" % [gap, "tracked" if gap < 4.8 else "unseen", tracked, shots])
	var sim = _world()
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var row: Dictionary = _still(2, HEAVY_AT + Vector2(0, -6.0))
	row.merge({"speed": 6.0, "top_speed": 6.0, "end": [HEAVY_AT.x, HEAVY_AT.y]}, true)
	Projectiles.add(sim, row)
	var gaps: Array = []
	var tracked_at: Array = []
	var fired: int = -1
	for step in 40:
		gaps.append(_gap(_rows(sim)[0].position, HEAVY_AT))
		sim.step()
		tracked_at.append(_combat(sim, heavy).get("laser_target"))
		if not _events(sim, "intercept").is_empty():
			fired = _events(sim, "intercept")[0].tick
			break
	runner.check(fired > 0 and gaps[fired] <= 2.5 and gaps[fired - 1] > 2.5, "PD4 a rocket flying in is shot the first tick it is within 2.5 cells, got tick %d" % fired)
	runner.check(tracked_at[14] == null and tracked_at[15] == 1, "PD4 it is first noticed by the scan at tick 15, not while 6 cells out, got %s" % [tracked_at.slice(13, 17)])
	return true

func test_rescan_every_15_ticks(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	_hover(sim, 2, HEAVY_AT + Vector2(0, 4.0))
	sim.step()
	runner.check(_combat(sim, heavy).get("laser_target") == 1 and _combat(sim, heavy).get("laser_scan_tick") == 15, "PD5 the first scan at tick 0 picks the rocket and sets the next for tick 15, got %s" % [_combat(sim, heavy)])
	for step in 2: sim.step()
	_hover(sim, 2, HEAVY_AT + Vector2(0, 3.0))
	while sim.tick() < 15: sim.step()
	runner.check(sim.tick() == 15 and _combat(sim, heavy).get("laser_target") == 1 and _combat(sim, heavy).get("laser_scan_tick") == 15, "PD5 a nearer rocket that arrives mid-cycle is not noticed before the scan, got %s" % [_combat(sim, heavy)])
	sim.step()
	runner.check(_combat(sim, heavy).get("laser_target") == 2 and _combat(sim, heavy).get("laser_scan_tick") == 30, "PD5 at tick 15 the scan switches to the nearer rocket and sets tick 30, got %s" % [_combat(sim, heavy)])
	return true

func test_rescan_2_ticks_after_a_lost_target(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	_hover(sim, 2, HEAVY_AT + Vector2(0, 4.0), 3)
	for step in 3: sim.step()
	runner.check(_combat(sim, heavy).get("laser_target") == 1 and _rows(sim).is_empty(), "PD6 fixture: the laser tracks a rocket that has just run out of fuel")
	_hover(sim, 2, HEAVY_AT + Vector2(0, 4.2))
	sim.step()
	runner.check(_combat(sim, heavy).get("laser_target") == null and _combat(sim, heavy).get("laser_scan_tick") == 5, "PD6 at tick 3 the laser finds the target gone and plans the next scan for tick 5, got %s" % [_combat(sim, heavy)])
	sim.step()
	runner.check(_combat(sim, heavy).get("laser_target") == null, "PD6 nothing is picked at tick 4")
	sim.step()
	runner.check(_combat(sim, heavy).get("laser_target") == 2 and _combat(sim, heavy).get("laser_scan_tick") == 20, "PD6 the scan at tick 5 picks the new rocket, got %s" % [_combat(sim, heavy)])
	var fired = _world()
	var laser: int = fired.spawn(1, HEAVY_AT, "usa_heavy_tank")
	_hover(fired, 2, HEAVY_AT + Vector2(0, 1.0))
	_hover(fired, 2, HEAVY_AT + Vector2(0, 1.5))
	var shots: Array = _run(fired, 3)
	runner.check(_ticks_of(shots) == [0] and _combat(fired, laser).get("laser_target") == 2 and _combat(fired, laser).get("laser_scan_tick") == 17, "PD6 after a shot the laser rescans 2 ticks later and then waits for its reload, got %s %s" % [_ticks_of(shots), _combat(fired, laser)])
	return true

func test_two_lasers_take_one_missile_each(runner) -> bool:
	var sim = _world()
	var low: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var high: int = sim.spawn(1, HEAVY_AT + Vector2(1.5, 0), "usa_heavy_tank")
	for gap in [1.0, 1.2, 1.4]: _hover(sim, 2, HEAVY_AT + Vector2(0, gap))
	var shots: Array = _run(sim, 1)
	runner.check(shots.size() == 2 and shots[0].defender_id == low and shots[1].defender_id == high and shots[0].projectile_id != shots[1].projectile_id and _rows(sim).size() == 1, "PD7 two lasers stop two rockets in one tick, the lower id first, each a different one, got %s" % [shots])
	return true

func test_squad_volley_loses_one_rocket_per_30_ticks(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(1, Vector2(10.5, 16.5), "usa_tank")
	sim.spawn(1, Vector2(12.5, 16.5), "usa_heavy_tank")
	var squad: Array = []
	for index in 5: squad.append(sim.spawn(2, Vector2(8.5 + index, 10.5), "usa_rocket_infantry"))
	Fixture.send(sim, {"type": "attack", "entity_ids": squad, "target_id": tank, "player": 2})
	var first: Dictionary = _watch(sim, 28, squad)
	runner.check(first.shots.size() == 1 and first.impacts == 4, "PD8 a five-rocket volley: one rocket is shot down, four burst, got %d shot and %d burst" % [first.shots.size(), first.impacts])
	var second: Dictionary = _watch(sim, 30, squad)
	var shots: Array = first.shots + second.shots
	runner.check(shots.size() == 2 and shots[1].tick - shots[0].tick >= 30 and second.impacts == 4, "PD8 the second volley loses one more, 30 or more ticks later, got ticks %s and %d bursts" % [_ticks_of(shots), second.impacts])
	runner.check(_hp(sim, tank) == 480000 - 8 * ROCKET, "PD8 the tank paid for the eight bursts, hp %d" % _hp(sim, tank))
	return true

func test_shells_are_never_lasered(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var row: Dictionary = _still(2, HEAVY_AT + Vector2(0, 1.0))
	for key in ["speed", "accel", "top_speed"]: row.erase(key)
	row.merge({"weapon": "cannon", "end": [HEAVY_AT.x, HEAVY_AT.y + 1.0]}, true)
	Projectiles.add(sim, row)
	var shots: Array = _run(sim, 40)
	runner.check(shots.is_empty() and _combat(sim, heavy).get("laser_target") == null and _rows(sim).size() == 1, "PD9 a shell next to the laser is neither tracked nor shot")
	var duel = _world()
	var target: int = duel.spawn(1, Vector2(10.5, 16.5), "usa_builder")
	duel.spawn(1, Vector2(12.5, 16.5), "usa_heavy_tank")
	_attack(duel, 2, "usa_tank", Vector2(10.5, 10.5), target)
	var seen: Dictionary = _watch(duel, 40)
	runner.check(seen.shots.is_empty() and seen.impacts >= 1 and _hp(duel, target) < 250000, "PD9 a Battle Tank's shell at a unit beside a Heavy Tank lands, got %s" % [seen])
	return true

func test_allied_missiles_are_not_lasered(runner) -> bool:
	var sim = Fixture.world()
	sim.add_player(1, 0, "human", 1)
	sim.add_player(2, 0, "human", 1)
	sim.add_player(3, 0, "human", 3)
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	_hover(sim, 1, HEAVY_AT + Vector2(0, 1.0))
	_hover(sim, 2, HEAVY_AT + Vector2(0, 1.5))
	_hover(sim, 3, HEAVY_AT + Vector2(0, 2.0))
	var shots: Array = _run(sim, 1)
	runner.check(shots.size() == 1 and shots[0].projectile_id == 3 and _combat(sim, heavy).get("laser_target") == null, "PD10 the laser's own and an ally's rocket are left alone, the enemy's farther one is shot, got %s" % [shots])
	return true

func test_contained_unit_does_not_defend(runner) -> bool:
	var row: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
	row.point_defence = Registry.kind("usa_heavy_tank").get("point_defence", {}).duplicate(true)
	Registry.add_test_kind("pd_infantry", row)
	var sim = _world()
	var open: int = sim.spawn(1, Vector2(5.5, 15.5), "pd_infantry")
	var car: int = sim.spawn(1, Vector2(20.5, 17.5), "usa_light_vehicle")
	var inside: int = sim.spawn(1, Vector2(22.5, 17.5), "pd_infantry")
	Fixture.send(sim, {"type": "enter", "entity_ids": [inside], "target_id": car})
	var boarded: bool = false
	for i in range(400):
		sim.step()
		boarded = Fixture.object(sim, inside).get("container_id", -1) == car
		if boarded: break
	_hover(sim, 2, Vector2(5.5, 17.0))
	_hover(sim, 2, Vector2(21.5, 19.0))
	var shots: Array = _run(sim, 20)
	var kept: Variant = _combat(sim, inside).get("laser_target")
	Registry.clear_test_kinds()
	runner.check(boarded, "PD11 the defender boarded the car")
	runner.check(shots.size() == 1 and shots[0].defender_id == open and _rows(sim).size() == 1 and kept == null, "PD11 the same defender outside shoots, inside the car it does not, got %s" % [shots])
	return true

func _victim_world(with_heavy: bool) -> Dictionary:
	var sim = _world()
	var victim: int = sim.spawn(1, Vector2(10.5, 16.5), "usa_tank")
	EconomyFixture.set_hp(sim, victim, 1)
	if with_heavy: sim.spawn(1, Vector2(12.5, 16.5), "usa_heavy_tank")
	var trooper: int = _attack(sim, 2, "frc_rocket_infantry", Vector2(10.5, 10.5), victim)
	return {"sim": sim, "victim": victim, "trooper": trooper}

func test_lasered_missile_does_no_harm_and_gives_no_credit(runner) -> bool:
	var control: Dictionary = _victim_world(false)
	var bare: Dictionary = _watch(control.sim, 40, [control.trooper])
	runner.check(Fixture.object(control.sim, control.victim).is_empty() and bare.impacts == 1 and control.sim.snapshot().get("crates", []).size() == 1, "PD12 control: without a laser the same rocket kills the tank and the salvager drops a crate")
	var guarded: Dictionary = _victim_world(true)
	var sim = guarded.sim
	var seen: Dictionary = _watch(sim, 40, [guarded.trooper])
	runner.check(seen.shots.size() == 1 and _hp(sim, guarded.victim) == 1 and seen.deaths == 0 and seen.impacts == 0, "PD12 a shot-down rocket does no damage and bursts nowhere, got %s" % [seen])
	runner.check(Fixture.object(sim, guarded.victim).combat.mode == "guard" and sim.snapshot().get("crates", []).is_empty(), "PD12 the victim is not provoked and no crate drops")
	return true

func _landing_world(with_heavy: bool) -> RefCounted:
	var sim = _world()
	var victim: int = sim.spawn(1, HEAVY_AT + Vector2(0, 1.0), "usa_builder")
	if with_heavy: sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var row: Dictionary = _still(2, HEAVY_AT + Vector2(0, 0.9))
	row.merge({"speed": 6.0, "top_speed": 6.0, "target_id": victim, "end": [HEAVY_AT.x, HEAVY_AT.y + 1.0]}, true)
	Projectiles.add(sim, row)
	sim.step()
	return sim

func test_laser_acts_before_the_landing(runner) -> bool:
	var bare = _landing_world(false)
	runner.check(_events(bare, "impact").size() == 1, "PD13 control: a rocket one tick from its aim point bursts this tick")
	var guarded = _landing_world(true)
	runner.check(_events(guarded, "intercept").size() == 1 and _events(guarded, "impact").is_empty() and _rows(guarded).is_empty(), "PD13 with a laser beside it, the rocket is shot first and never bursts")
	return true

func test_laser_that_dies_the_same_tick_still_fires(runner) -> bool:
	var sim = _world()
	var heavy: int = sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	EconomyFixture.set_hp(sim, heavy, 1)
	_hover(sim, 2, HEAVY_AT + Vector2(0, 1.0))
	_hover(sim, 2, HEAVY_AT + Vector2(0, 1.5))
	_attack(sim, 2, "usa_rifle_infantry", HEAVY_AT + Vector2(-3.0, 0), heavy)
	sim.step()
	runner.check(_events(sim, "intercept").size() == 1 and _events(sim, "death").size() == 1 and Fixture.object(sim, heavy).is_empty(), "PD14 a Heavy Tank shot dead this tick still shoots down its rocket this tick")
	var later: Array = _run(sim, 40)
	runner.check(later.is_empty() and _rows(sim).size() == 1, "PD14 and it shoots no more once dead")
	return true

# Both runs end at tick 4 with the same rocket, differing only in when the laser or the rocket appeared.
func _appearing(laser_at: int, rocket_at: int) -> RefCounted:
	var sim = _world()
	for tick in 4:
		if tick == laser_at: sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
		if tick == rocket_at: _hover(sim, 2, HEAVY_AT + Vector2(0, 4.0), 100 - tick)
		sim.step()
	return sim

func test_laser_state_in_snapshot_and_hash(runner) -> bool:
	var tracking = _appearing(0, 0)
	var laser: Dictionary = tracking.snapshot().entities.filter(func(u: Dictionary) -> bool: return u.kind == "usa_heavy_tank")[0]
	runner.check(laser.combat.get("laser_ready_tick") == 0 and laser.combat.get("laser_scan_tick") == 15 and laser.combat.get("laser_target") == 1, "PD15 ready tick, next scan tick and tracked rocket are in the snapshot, got %s" % [laser.combat])
	var fresh = _world()
	fresh.spawn(1, HEAVY_AT, "usa_heavy_tank")
	var rested: Dictionary = fresh.snapshot().entities[0].combat
	runner.check(rested.get("laser_scan_tick") == 0 and rested.get("laser_target") == null and rested.get("laser_ready_tick") == 0, "PD15 a rested laser reads 0, 0 and no target")
	var plain = _world()
	plain.spawn(1, Vector2(5.5, 5.5), "usa_tank")
	runner.check(not plain.snapshot().entities[0].combat.has("laser_scan_tick"), "PD15 a Battle Tank carries no laser state")
	var same = _appearing(0, 0)
	runner.check(tracking.tick_hash() == same.tick_hash() and StateHash.digest(tracking.snapshot()) == StateHash.digest(same.snapshot()), "PD15 the same run gives the same hash and digest")
	var untracking = _appearing(0, 1)
	runner.check(_rows(untracking) == _rows(tracking) and untracking.snapshot().entities == tracking.snapshot().entities.map(func(u: Dictionary) -> Dictionary: var copy: Dictionary = u.duplicate(true); copy.combat.laser_target = null; return copy), "PD15 fixture: the late rocket matches everywhere but the tracked target")
	runner.check(tracking.tick_hash() != untracking.tick_hash(), "PD15 the tracked rocket alone changes tick_hash")
	var later_scan = _appearing(1, 1)
	runner.check(_rows(later_scan) == _rows(tracking) and _combat(later_scan, 1).get("laser_scan_tick") == 16 and _combat(later_scan, 1).get("laser_target") == 1, "PD15 fixture: a laser that scanned one tick later tracks the same rocket with its next scan a tick later")
	runner.check(tracking.tick_hash() != later_scan.tick_hash(), "PD15 the next scan tick alone changes tick_hash")
	var fired = _world()
	fired.spawn(1, HEAVY_AT, "usa_heavy_tank")
	_hover(fired, 2, HEAVY_AT + Vector2(0, 1.0))
	fired.step()
	var idle = _world()
	idle.spawn(1, HEAVY_AT, "usa_heavy_tank")
	idle.step()
	runner.check(_combat(fired, 1).get("laser_ready_tick") == 30 and _combat(idle, 1).get("laser_ready_tick") == 0, "PD15 firing sets the ready tick in the snapshot")
	return true

# Both lasers shoot one rocket and end on the same scan tick; only the shot's tick, so the ready tick, differs.
func _shot_at(first_tick: int, until: int) -> RefCounted:
	var sim = _world()
	sim.spawn(1, HEAVY_AT, "usa_heavy_tank")
	for tick in until:
		if tick == first_tick: _hover(sim, 2, HEAVY_AT + Vector2(0, 1.0))
		sim.step()
	return sim

func test_ready_tick_changes_the_hash(runner) -> bool:
	var early = _shot_at(0, 20)
	var late = _shot_at(15, 20)
	var a: Dictionary = _combat(early, 1)
	var b: Dictionary = _combat(late, 1)
	runner.check(a.laser_ready_tick != b.laser_ready_tick and a.laser_scan_tick == b.laser_scan_tick and a.laser_target == b.laser_target and _rows(early) == _rows(late), "PD15 fixture: two shots 15 ticks apart leave the same scan tick and no rocket, got %s and %s" % [a, b])
	runner.check(early.tick_hash() != late.tick_hash(), "PD15 the ready tick alone changes tick_hash")
	return true

func test_battery_missile_is_shot_down(runner) -> bool:
	var sim = _world()
	EconomyFixture.add_completed(sim, 2, "usa_power_plant", Vector2i(1, 1))
	var battery: int = EconomyFixture.add_completed(sim, 2, "usa_defence", Vector2i(10, 10))
	var covered: int = sim.spawn(1, Vector2(10.5, 16.5), "usa_tank")
	var heavy: int = sim.spawn(1, Vector2(12.5, 16.5), "usa_heavy_tank")
	var shots: Array = _run(sim, 60)
	runner.check(shots.size() >= 1 and shots[0].attacker_id == battery and shots[0].defender_id == heavy and shots[0].target_id == covered and shots[0].tick > 0, "PD16 a Missile Battery's missile at a tank beside a Heavy Tank is shot down in flight, got %s" % [shots])
	return true

const LASER_RUN_HASHES := "bb9e4b95632ab79712d9bc9b3e50a1c04ebb1216252463a3ef229dc8d55256bd"
const LASER_RUN_FINAL_HASH := "12a84fd4c2ab9313"
const LASER_RUN_DIGEST := "6f225df95ed5fc26"

# Pinned before the laser ids were kept in a list; a laser removed mid-run must leave the hash words as the per-unit scan did.
func test_laser_hash_sequence_survives_a_removed_laser(runner) -> bool:
	var sim = _world()
	var lasers: Array[int] = []
	for column in 4:
		lasers.append(sim.spawn(1 + column % 2, Vector2(8.5 + 2.0 * column, 15.5), "usa_heavy_tank"))
		sim.spawn(1, Vector2(8.5 + 2.0 * column, 18.5), "usa_tank")
	var hashes: PackedStringArray = []
	for tick in 90:
		if tick % 10 == 0: _hover(sim, 1 + int(tick % 20 >= 10), Vector2(9.0 + tick % 7, 17.0), 40)
		if tick == 35: sim.remove_object(lasers[1])
		if tick == 50: lasers.append(sim.spawn(1, Vector2(16.5, 15.5), "usa_heavy_tank"))
		sim.step()
		hashes.append(sim.tick_hash())
	runner.check(sim.snapshot().entities.size() == 8 and Fixture.object(sim, lasers[1]).is_empty(), "PD17 fixture: one laser removed, one added, got %d units" % sim.snapshot().entities.size())
	runner.check("".join(hashes).sha256_text() == LASER_RUN_HASHES, "PD17 the per-tick hash sequence is unchanged, got %s" % "".join(hashes).sha256_text())
	runner.check(hashes[-1] == LASER_RUN_FINAL_HASH, "PD17 the final tick hash is unchanged, got %s" % hashes[-1])
	var digest: String = StateHash.digest(sim.snapshot())
	runner.check(digest == LASER_RUN_DIGEST, "PD17 the final digest is unchanged, got %s" % digest)
	return true
