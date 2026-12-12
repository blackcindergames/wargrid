@warning_ignore_start("untyped_declaration")
extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Fixture = preload("res://tests/combat_fixture.gd")
const Economy = preload("res://tests/economy_fixture.gd")

# One scan (30 ticks) after the 60-tick unreachable backoff; the most a guard-style fallback would need.
const RETURN_FIRE_WITHIN: int = 90
const WATCH_TICKS: int = 120

func cases() -> Array[Callable]:
	return [test_blocked_attack_return_fire, test_reachable_attack_control, test_unordered_unit_fires_back]

func _world(walled: bool) -> Simulation:
	var wall: Array[Vector2i] = []
	if walled:
		for y in range(32):
			wall.append(Vector2i(16, y))
	return Economy.reveal(Simulation.new(wall, Vector2i(32, 32)))

# Player 1's rifleman at (2.5, 10.5), player 2's far builder at (28.5, 10.5), player 2's rifleman 2.5 cells south of the first.
func _run(walled: bool, ordered: bool) -> Dictionary:
	var sim := _world(walled)
	var unit: int = sim.spawn(1, Vector2(2.5, 10.5), "usa_rifle_infantry")
	var far: int = sim.spawn(2, Vector2(28.5, 10.5), "usa_builder")
	var enemy: int = sim.spawn(2, Vector2(2.5, 13.0), "usa_rifle_infantry")
	var result := {"accepted": not ordered, "blocked": false, "enemy_first": -1, "fire_back": -1, "moved": 0.0, "gap": 0.0, "reach": Combat.reach_of("usa_rifle_infantry"), "hp_lost": 0}
	if ordered: result.accepted = Fixture.send(sim, {"type": "attack", "entity_ids": [unit], "target_id": far}).ok
	var start_x: float = Fixture.object(sim, unit).position[0]
	var hp: int = Fixture.object(sim, unit).hp
	var tick: int = 0
	while tick < 600 and (result.enemy_first == -1 or tick < result.enemy_first + WATCH_TICKS):
		sim.step()
		tick += 1
		var row: Dictionary = Fixture.object(sim, unit)
		if row.status == "blocked": result.blocked = true
		for event in sim.snapshot().combat_events:
			if event.type != "shot": continue
			if event.attacker_id == enemy and event.target_id == unit and result.enemy_first == -1:
				result.enemy_first = tick
				result.gap = Combat.edge_gap(row, Fixture.object(sim, enemy))
			if event.attacker_id == unit and event.target_id == enemy and result.enemy_first != -1 and result.fire_back == -1:
				result.fire_back = tick - result.enemy_first
	result.moved = Fixture.object(sim, unit).position[0] - start_x
	result.hp_lost = hp - Fixture.object(sim, unit).hp
	return result

func test_blocked_attack_return_fire(runner) -> bool:
	var got := _run(true, true)
	print("R1 blocked attack: ", got)
	runner.check(got.accepted, "R1 the attack order on the walled-off target is accepted")
	runner.check(got.blocked, "R1 the pursuit becomes blocked")
	runner.check(got.enemy_first != -1, "R1 the second enemy fires at the unit")
	runner.check(got.gap <= got.reach + 1e-6, "R1 the second enemy stands inside the unit's reach")
	runner.check(got.fire_back != -1 and got.fire_back <= RETURN_FIRE_WITHIN, "R1 the blocked unit returns fire within %d ticks of the enemy's first shot (got %d, -1 is none in %d)" % [RETURN_FIRE_WITHIN, got.fire_back, WATCH_TICKS])
	return true

func test_reachable_attack_control(runner) -> bool:
	var got := _run(false, true)
	print("R2 reachable control: ", got)
	runner.check(got.accepted, "R2 the attack order is accepted")
	runner.check(not got.blocked, "R2 a reachable target never blocks the pursuit")
	runner.check(got.moved > 1.0, "R2 the unit walks towards its ordered target")
	runner.check(got.enemy_first != -1, "R2 the second enemy fires at the unit")
	return true

func test_unordered_unit_fires_back(runner) -> bool:
	var got := _run(true, false)
	print("R3 unordered control: ", got)
	runner.check(got.enemy_first != -1, "R3 the second enemy fires at the unit")
	runner.check(got.fire_back != -1 and got.fire_back <= RETURN_FIRE_WITHIN, "R3 an unordered unit returns fire within %d ticks (got %d)" % [RETURN_FIRE_WITHIN, got.fire_back])
	return true
