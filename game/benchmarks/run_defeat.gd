extends SceneTree

const CombatWorkload = preload("res://scripts/debug/combat_workload.gd")
const TeamMatch = preload("res://scripts/debug/team_match.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Stats = preload("res://scripts/debug/timing_stats.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")

const LAYOUT: String = "late_game_3v3_defeat"
const WARMUP: int = 300
const SAMPLES: int = 1800
const DEFEAT_TICK: int = WARMUP + 900

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	quit(0 if _play() else 1)

func _play() -> bool:
	var sim: Simulation = CombatWorkload.create(LAYOUT)
	var seats: Array[int] = []
	for entry: Dictionary in TeamMatch.SEATS: seats.append(entry.seat)
	var samples := PackedFloat64Array()
	var before: Array = []
	var after: Array = []
	var owned_before: int = 0
	for tick in range(WARMUP + SAMPLES):
		if tick == DEFEAT_TICK:
			CombatWorkload.destroy_victory_buildings(sim, CombatWorkload.DEFEAT_SEATS)
			owned_before = _owned(sim, CombatWorkload.DEFEAT_SEATS)
			before = sim.snapshot().match.get("defeated", []).duplicate()
		Skirmish.issue_opponents(sim, seats)
		var started: int = Time.get_ticks_usec()
		sim.step()
		var elapsed: float = (Time.get_ticks_usec() - started) / 1000.0
		if tick == DEFEAT_TICK: after = sim.snapshot().match.get("defeated", []).duplicate()
		if tick >= WARMUP: samples.append(elapsed)
	_print_report(sim, samples, owned_before)
	return _valid(sim, before, after)

func _owned(sim: Simulation, seats: Array[int]) -> int:
	var state: Dictionary = sim.snapshot()
	return (state.entities + state.buildings).filter(func(object: Dictionary) -> bool: return seats.has(object.owner)).size()

func _print_report(sim: Simulation, samples: PackedFloat64Array, owned_before: int) -> void:
	var defeat_index: int = DEFEAT_TICK - WARMUP
	var normal := samples.duplicate()
	normal.remove_at(defeat_index)
	var stats: Dictionary = Stats.summary(samples)
	var normal_stats: Dictionary = Stats.summary(normal)
	print("DEFEAT 3v3 tick_ms=", JSON.stringify(stats), " tick_ms_without_defeat=", JSON.stringify(normal_stats))
	print("DEFEAT TICK tick=%d ms=%.3f normal_p50_ms=%.3f ratio=%.1f owned_before=%d owned_after=%d" % [DEFEAT_TICK, samples[defeat_index], normal_stats.p50, samples[defeat_index] / normal_stats.p50, owned_before, _owned(sim, CombatWorkload.DEFEAT_SEATS)])
	print(Stats.worst_tick_line("defeat", LAYOUT, samples, WARMUP))
	var line: String = Stats.over_budget_line(LAYOUT, stats)
	if not line.is_empty(): print(line)

func _valid(sim: Simulation, before: Array, after: Array) -> bool:
	var ok: bool = before.is_empty() and after == CombatWorkload.DEFEAT_SEATS and not sim.match_over()
	if not ok:
		push_error("Defeat workload invalid: defeated before %s, at the tick %s, match over %s" % [before, after, sim.match_over()])
		return false
	print("DEFEAT BENCHMARK DONE")
	return true
