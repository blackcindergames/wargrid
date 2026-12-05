@warning_ignore_start("untyped_declaration")
extends RefCounted

# Pending suite: red until the artillery package builds minimum range. Run it with WARGRID_PENDING=1.
# Fixture: x_artillery flies the shared "battery" row (range 9, so firing reach 8.9 edge to edge) with a minimum
# range of 4 cells set through the kind's weapon_overrides, the channel kinds use today for their own speed and
# fuel. x_rooted is the same unit with speed 0, so it cannot back away and isolates the firing rule itself.
# x_dummy is an unarmed target that outlives every run.
const Fixture = preload("res://tests/combat_fixture.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")

const MIN_RANGE: float = 4.0
const MAX_REACH: float = 8.9
const EDGE_SLACK: float = 0.1 # Zero Hour's margin: fire from min less 0.1, back away to min plus 0.1
const START: Vector2 = Vector2(10.5, 16.5)
const FAR_CORNER: Vector2 = Vector2(1.5, 16.5)

func cases() -> Array[Callable]:
	return [test_mr_rooted_unit_never_fires_inside_minimum, test_mr_band_edges, test_mr_fires_inside_the_band, test_mr_attack_order_backs_away_then_fires, test_mr_back_away_stops_near_the_minimum, test_mr_back_away_keeps_the_order_and_the_spot, test_mr_cornered_unit_backs_out_sideways, test_mr_idle_skips_a_target_inside_minimum, test_mr_idle_prefers_the_far_target_over_the_near_one, test_mr_ai_idle_skips_a_target_inside_minimum, test_mr_attack_move_skips_a_target_inside_minimum, test_mr_stop_after_the_first_step_ends_the_back_away, test_mr_same_tick_attack_then_stop, test_mr_same_tick_stop_then_attack, test_mr_same_tick_attack_then_move, test_mr_same_tick_move_then_attack]

func _kinds() -> void:
	var row: Dictionary = Registry.kind("usa_tank").duplicate(true)
	row.weapon = "battery"
	row.weapon_overrides = {"battery": {"min_range": MIN_RANGE}}
	Registry.add_test_kind("x_artillery", row)
	var rooted: Dictionary = row.duplicate(true)
	rooted.speed = 0.0
	Registry.add_test_kind("x_rooted", rooted)
	var dummy: Dictionary = Registry.kind("usa_builder").duplicate(true)
	dummy.max_hp = 100000000
	Registry.add_test_kind("x_dummy", dummy)

func _world(controller: String = "human") -> RefCounted:
	_kinds()
	var sim = Fixture.world()
	sim.add_player(1, 0, controller)
	sim.add_player(2, 0)
	return sim

func _target_at(sim, from: Vector2, gap: float, direction: Vector2 = Vector2.RIGHT) -> int:
	var shooter_radius: float = CombatDefinitions.radius("x_artillery")
	var target_radius: float = CombatDefinitions.radius("x_dummy")
	return sim.spawn(2, from + direction * (shooter_radius + target_radius + gap), "x_dummy")

func _gap(sim, shooter: int, target: int) -> float:
	var a: Dictionary = Fixture.object(sim, shooter)
	var b: Dictionary = Fixture.object(sim, target)
	var distance: float = Vector2(a.position[0], a.position[1]).distance_to(Vector2(b.position[0], b.position[1]))
	return distance - CombatDefinitions.radius(a.kind) - CombatDefinitions.radius(b.kind)

func _order(sim, type: String, ids: Array, extra: Dictionary = {}) -> void:
	var payload: Dictionary = {"type": type, "entity_ids": ids, "player": 1}
	payload.merge(extra)
	Fixture.send(sim, payload)

func _attack(sim, shooter: int, target: int) -> void:
	_order(sim, "attack", [shooter], {"target_id": target})

# One entry per shot event of each step: {tick, gap}, the gap measured after the step that fired it (a moving unit never fires).
func _run(sim, shooter: int, steps: int) -> Array:
	var shots: Array = []
	for i in steps:
		sim.step()
		for event in sim.snapshot().combat_events:
			if event.type == "shot" and event.attacker_id == shooter:
				shots.append({"tick": sim.tick(), "gap": _gap(sim, shooter, event.target_id), "target": event.target_id})
	return shots

func _inside(shots: Array) -> Array:
	return shots.filter(func(shot: Dictionary) -> bool: return shot.gap < MIN_RANGE - EDGE_SLACK - 1e-3)

func _position(sim, id: int) -> Array:
	return Fixture.object(sim, id).position

func _cleanup() -> void:
	Registry.clear_test_kinds()

func test_mr_rooted_unit_never_fires_inside_minimum(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_rooted")
	var target: int = _target_at(sim, START, 2.0)
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 90)
	runner.check(shots.is_empty(), "MR1 a unit that cannot move never fires at a target 2 cells away, minimum 4; shots %s" % [shots])
	runner.check(Fixture.object(sim, target).hp == 100000000, "MR1 and the target is untouched, hp %d" % [Fixture.object(sim, target).hp])
	_cleanup()
	return true

func test_mr_band_edges(runner) -> bool:
	for row in [[MIN_RANGE - EDGE_SLACK - 0.05, false], [MIN_RANGE - EDGE_SLACK + 0.02, true], [MAX_REACH - 0.02, true], [MAX_REACH + 0.2, false]]:
		var sim = _world()
		var shooter: int = sim.spawn(1, START, "x_rooted")
		var target: int = _target_at(sim, START, row[0])
		_attack(sim, shooter, target)
		var shots: Array = _run(sim, shooter, 20)
		runner.check(not shots.is_empty() == row[1], "MR2 gap %.2f fires: %s, got %s" % [row[0], row[1], shots])
		_cleanup()
	return true

func test_mr_fires_inside_the_band(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 6.0)
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 20)
	runner.check(not shots.is_empty() and shots[0].tick == 1, "MR3 a target 6 cells away, inside minimum 4 and reach 8.9, is shot on the first step; shots %s" % [shots])
	runner.check(_position(sim, shooter) == [START.x, START.y], "MR3 and the shooter never moves to do it, at %s" % [_position(sim, shooter)])
	_cleanup()
	return true

func test_mr_attack_order_backs_away_then_fires(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	var start_gap: float = _gap(sim, shooter, target)
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 300)
	runner.check(not shots.is_empty(), "MR4 an attack order on a target 1.5 cells away ends in a shot within 300 ticks")
	runner.check(_inside(shots).is_empty(), "MR4 and no shot comes from inside the minimum; shots %s" % [shots])
	runner.check(shots.is_empty() or shots[0].tick > 1, "MR4 the first step fires nothing, the unit moves first")
	runner.check(_gap(sim, shooter, target) > start_gap + 1.0 and _position(sim, shooter)[0] < START.x, "MR4 it backed away from the target, gap %.2f from %.2f" % [_gap(sim, shooter, target), start_gap])
	_cleanup()
	return true

func test_mr_back_away_stops_near_the_minimum(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 300)
	var limit: float = MIN_RANGE + EDGE_SLACK + 1.5 # the nearest free cell is at most about a cell and a half past the edge
	runner.check(not shots.is_empty() and shots[0].gap >= MIN_RANGE - EDGE_SLACK - 1e-3 and shots[0].gap <= limit, "MR5 it stops at the nearest firing cell, past the minimum and not at full reach: first shot gap %s, limit %.1f" % [shots[0].gap if not shots.is_empty() else "none", limit])
	_cleanup()
	return true

func test_mr_back_away_keeps_the_order_and_the_spot(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	_attack(sim, shooter, target)
	sim.step()
	var combat: Dictionary = Fixture.object(sim, shooter).combat
	runner.check(combat.mode == "attack" and combat.target_id == target, "MR6 the order stays an attack on the target while it backs away, got %s" % [combat])
	var shots: Array = _run(sim, shooter, 300)
	var settled: Array = _position(sim, shooter)
	var more: Array = _run(sim, shooter, 120)
	runner.check(not shots.is_empty() and not more.is_empty() and _position(sim, shooter) == settled, "MR6 once it fires it stays where it fired from and keeps firing, %d then %d shots" % [shots.size(), more.size()])
	runner.check(_inside(more).is_empty() and Fixture.object(sim, shooter).combat.target_id == target, "MR6 and every later shot is outside the minimum")
	_cleanup()
	return true

func test_mr_cornered_unit_backs_out_sideways(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, FAR_CORNER, "x_artillery")
	var target: int = _target_at(sim, FAR_CORNER, 1.5)
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 400)
	runner.check(not shots.is_empty() and _inside(shots).is_empty(), "MR7 with the map edge behind it the unit still ends in a shot from outside the minimum; shots %s" % [shots])
	var at: Array = _position(sim, shooter)
	runner.check(absf(at[1] - FAR_CORNER.y) > 1.0, "MR7 it got out along the edge, not through it, at %s" % [at])
	_cleanup()
	return true

func test_mr_idle_skips_a_target_inside_minimum(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.0)
	var shots: Array = _run(sim, shooter, 90)
	var unit: Dictionary = Fixture.object(sim, shooter)
	runner.check(shots.is_empty() and unit.combat.target_id == null, "MR8 an idle unit does not take a target 1 cell away; shots %s target %s" % [shots, unit.combat.target_id])
	runner.check(unit.position == [START.x, START.y] and unit.destination == null, "MR8 and it neither moves nor backs away without an order, at %s" % [unit.position])
	var far = _world()
	var other: int = far.spawn(1, START, "x_artillery")
	var seen: int = _target_at(far, START, 6.0)
	var fired: Array = _run(far, other, 30)
	runner.check(not fired.is_empty() and fired[0].target == seen, "MR8 the same idle unit does take one 6 cells away; shots %s" % [fired])
	_cleanup()
	return true

func test_mr_idle_prefers_the_far_target_over_the_near_one(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var near: int = _target_at(sim, START, 1.0, Vector2.UP)
	var far: int = _target_at(sim, START, 6.0, Vector2.DOWN)
	var shots: Array = _run(sim, shooter, 60)
	var wrong: Array = shots.filter(func(shot: Dictionary) -> bool: return shot.target == near)
	runner.check(not shots.is_empty() and wrong.is_empty(), "MR9 with one enemy at 1 cell and one at 6, the idle unit shoots the far one only; shots %s" % [shots])
	_cleanup()
	return true

func test_mr_ai_idle_skips_a_target_inside_minimum(runner) -> bool:
	var sim = _world("ai")
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.0)
	var shots: Array = _run(sim, shooter, 90)
	var unit: Dictionary = Fixture.object(sim, shooter)
	runner.check(shots.is_empty() and unit.combat.target_id == null and unit.position == [START.x, START.y], "MR10 an AI-owned idle unit skips a target 1 cell away too, and does not walk; shots %s target %s at %s" % [shots, unit.combat.target_id, unit.position])
	_cleanup()
	return true

func test_mr_attack_move_skips_a_target_inside_minimum(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var near: int = _target_at(sim, START, 1.0, Vector2.UP)
	_order(sim, "attack_move", [shooter], {"target": [START.x, 28.5]})
	sim.step()
	runner.check(Fixture.object(sim, shooter).combat.target_id != near, "MR11 an attack-move scan does not take the target 1 cell away")
	var shots: Array = _run(sim, shooter, 200)
	runner.check(_inside(shots).is_empty(), "MR11 and nothing is fired from inside the minimum on the march; shots %s" % [_inside(shots)])
	_cleanup()
	return true

func test_mr_stop_after_the_first_step_ends_the_back_away(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	_attack(sim, shooter, target)
	sim.step()
	_order(sim, "stop", [shooter])
	var shots: Array = _run(sim, shooter, 30)
	var settled: Array = _position(sim, shooter)
	shots.append_array(_run(sim, shooter, 60))
	var unit: Dictionary = Fixture.object(sim, shooter)
	runner.check(shots.is_empty() and _position(sim, shooter) == settled, "MR12 a stop during the back-away leaves the unit where it halted and silent; shots %s" % [shots])
	runner.check(unit.combat.mode == "guard" and unit.combat.target_id == null and _gap(sim, shooter, target) < MIN_RANGE, "MR12 the order is gone and the target is still inside the minimum, so the idle unit holds fire, gap %.2f" % _gap(sim, shooter, target))
	_cleanup()
	return true

func test_mr_same_tick_attack_then_stop(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	_attack(sim, shooter, target)
	_order(sim, "stop", [shooter])
	var shots: Array = _run(sim, shooter, 90)
	var unit: Dictionary = Fixture.object(sim, shooter)
	runner.check(shots.is_empty() and unit.position == [START.x, START.y] and unit.combat.target_id == null, "MR13 attack then stop in one tick: no back-away, no shot; shots %s at %s" % [shots, unit.position])
	_cleanup()
	return true

func test_mr_same_tick_stop_then_attack(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	_order(sim, "stop", [shooter])
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 300)
	runner.check(not shots.is_empty() and _inside(shots).is_empty(), "MR14 stop then attack in one tick: the attack stands, backs away and fires from outside the minimum; shots %s" % [shots])
	_cleanup()
	return true

func test_mr_same_tick_attack_then_move(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 6.0)
	var spot := Vector2(START.x + 4.0, START.y)
	_attack(sim, shooter, target)
	_order(sim, "move", [shooter], {"target": [spot.x, spot.y]})
	var shots: Array = _run(sim, shooter, 240)
	var unit: Dictionary = Fixture.object(sim, shooter)
	runner.check(Vector2(unit.position[0], unit.position[1]).distance_to(spot) < 0.6, "MR15 attack then move in one tick: the move stands and the unit arrives, at %s" % [unit.position])
	runner.check(_inside(shots).is_empty() and unit.combat.mode == "guard", "MR15 the spot is 2 cells from the target, inside the minimum, so no shot comes from it and the unit idles; shots %s mode %s" % [_inside(shots), unit.combat.mode])
	_cleanup()
	return true

func test_mr_same_tick_move_then_attack(runner) -> bool:
	var sim = _world()
	var shooter: int = sim.spawn(1, START, "x_artillery")
	var target: int = _target_at(sim, START, 1.5)
	_order(sim, "move", [shooter], {"target": [START.x, START.y + 6.0]})
	_attack(sim, shooter, target)
	var shots: Array = _run(sim, shooter, 300)
	runner.check(not shots.is_empty() and _inside(shots).is_empty(), "MR16 move then attack in one tick: the attack stands, backs away and fires from outside the minimum; shots %s" % [shots])
	_cleanup()
	return true
