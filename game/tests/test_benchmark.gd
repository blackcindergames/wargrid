@warning_ignore_start("untyped_declaration")
extends RefCounted

const Stats = preload("res://scripts/debug/timing_stats.gd")
const Workload = preload("res://scripts/debug/movement_workload.gd")
const CombatWorkload = preload("res://scripts/debug/combat_workload.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const TeamMatch = preload("res://scripts/debug/team_match.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const Economy = preload("res://tests/economy_fixture.gd")
const View = preload("res://scripts/presentation/world_view.gd")
const Probe = preload("res://scenes/movement_benchmark.tscn")

const MovementBenchmark = preload("res://scripts/debug/movement_benchmark.gd")
const Hud = preload("res://scripts/match/hud.gd")

class SlowDrainPump extends "res://scripts/match/sim_pump.gd":
	func drain() -> Array[Note]:
		OS.delay_msec(25)
		return super()

# A worker that has published nothing yet: posts are refused and nothing drains, so the shown view stays.
class HeldPump extends "res://scripts/match/sim_pump.gd":
	func post(_job: Job) -> bool: return false
	func drain() -> Array[Note]: return []

class FailedPump extends "res://scripts/match/sim_pump.gd":
	func failure() -> String: return "boom"

class SlowHud extends Hud:
	func update_hud(view: Dictionary, selection: Dictionary, view_player: int, seat: int) -> void:
		OS.delay_msec(25)
		super(view, selection, view_player, seat)

func cases() -> Array[Callable]:
	return [test_statistics, test_fixtures, test_progression, test_rendered_probe_ticks, test_snapshot_size_ceiling, test_combat_fixtures, test_transports_fixture, test_defences_fixture, test_skirmish3v3_fixture, test_combat_work_ceiling, test_volley_retaliation_work, test_horde_render_layout, test_horde_render_500_counts, test_workload_asserts_pure, test_settled_matches_snapshot_predicate, test_gate_values, test_draw_call_ceiling, test_cpu_frame_pairs_draw_with_its_tick, test_web_run_is_report_only, test_interpolation_arg, test_benchmark_runs_without_interpolation, test_units_reported_are_units_run, test_horde_camera_follows_army_when_zoomed, test_worst_tick, test_stats_mean, test_over_budget_line, test_late_game_layout, test_team2v2_workload, test_defeat_layout, test_team2v2_layout_selected, test_team2v2_layout_in_the_window, test_team2v2_failure, test_hud_flag_runs_one_layout, test_hud_layout_in_the_window, test_hud_update_sits_inside_the_timed_tick, test_window_mismatch_fails, test_rendered_arm, test_pumped_leg_matches_the_direct_leg, test_leg_waits_for_the_last_one, test_pump_sits_inside_the_timed_tick, test_leg_reaches_the_simulation_through_the_pump, test_stale_settled_view_waits, test_fog_stays_on_team2v2, test_first_failure_stands, test_fallback_pump_fails_at_once, test_failure_stops_the_layout, test_idle_frame_keeps_the_view, test_behind_simulation_fails, test_refused_posts_fail, test_guard_definitions, test_guard_gates, test_ashfall_line_carries_the_guards, test_guards_record_inside_the_timed_window]

func test_statistics(runner) -> bool:
	runner.check(Stats.summary(PackedFloat64Array()) == {"n": 0, "p50": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0}, "BM1 empty")
	runner.check(Stats.summary(PackedFloat64Array([7])) == {"n": 1, "p50": 7.0, "p95": 7.0, "p99": 7.0, "max": 7.0}, "BM1 single")
	var samples := PackedFloat64Array()
	for i in range(100, 0, -1):
		samples.append(i)
	var before := samples.duplicate()
	runner.check(Stats.summary(samples) == {"n": 100, "p50": 50.0, "p95": 95.0, "p99": 99.0, "max": 100.0}, "BM1 nearest rank")
	runner.check(samples == before, "BM1 input copied")
	return true

func test_fixtures(runner) -> bool:
	for layout in ["open", "dense"]:
		var sim: RefCounted = Workload.create(layout)
		var state: Dictionary = sim.snapshot()
		runner.check(state.entities.size() == 300 and state.map.size == [64, 64], "BM2 sized 300-unit " + layout)
		var starts: Dictionary = {}
		for unit in state.entities:
			starts[unit.position] = true
			runner.check(unit.position[0] >= 2.5 and unit.position[0] <= 21.5 and unit.position[1] >= 2.5 and unit.position[1] <= 16.5, "BM2 authored starts")
		runner.check(starts.size() == 300, "BM2 unique starts")
		var solids: Array[Vector2i] = []
		for cell in state.map.blocked_cells:
			solids.append(Vector2i(cell[0], cell[1]))
		var nav = Navigation.new(solids, Vector2i(64, 64))
		for y in range(64):
			for x in [26, 34, 42]:
				var blocked: bool = layout == "dense" and not (y >= 20 and y <= 27 or y >= 44 and y <= 51)
				runner.check(state.map.blocked_cells.has([x, y]) == blocked, "BM2 walls/gaps")
		runner.check(solids.size() == (144 if layout == "dense" else 0), "BM2 exact solid count")
		runner.check(nav.component_at(Vector2(11.5, 9.5)) == nav.component_at(Vector2(52.5, 48.5)), "BM2 anchors connected")
		Workload.issue_leg(sim, 0)
		var pending: Array = sim.snapshot().pending_commands
		runner.check(pending.size() == 1 and pending[0].entity_ids.size() == 300 and pending[0].target == [52.5, 48.5], "BM2 first leg group anchor")
	return true

func test_progression(runner) -> bool:
	return Economy.run_legacy_speed(runner, _test_progression)

func _test_progression(runner) -> bool:
	var sim = Simulation.new([], Vector2i(64, 64))
	sim.spawn(1, Vector2(51.5, 48.5))
	runner.check(not Workload.settled(sim), "BM3 idle not arrived")
	Workload.issue_leg(sim, 0)
	var before: Dictionary = sim.snapshot()
	Workload.issue_leg(sim, 1)
	runner.check(sim.snapshot() == before, "BM3 no early restart")
	for i in range(14):
		sim.step()
	runner.check(Workload.settled(sim), "BM3 arrival settles")
	Workload.issue_leg(sim, 1)
	var state: Dictionary = sim.snapshot()
	runner.check(state.pending_commands.size() == 1 and state.pending_commands[0].sequence == 1 and state.pending_commands[0].target == [11.5, 9.5], "BM3 alternating next leg")
	var wall: Array[Vector2i] = []
	for y in range(64): wall.append(Vector2i(30, y))
	sim.replace_blocked_cells(wall)
	sim.step()
	runner.check(sim.snapshot().entities[0].status == "blocked" and not Workload.settled(sim), "BM3 blocked is failure")
	return true

func test_rendered_probe_ticks(runner) -> bool:
	var probe = Probe.instantiate()
	runner.root.add_child(probe)
	await runner.physics_frame
	await runner.physics_frame
	runner.check(probe.get_node("HUD/Status").text.contains("tick"), "BM4 probe reaches view update")
	var arm: String = "worker" if OS.has_feature("threads") else "inline"
	runner.check(probe._lines[0].contains(" sim=" + arm) and probe._pump.mode() == arm, "FLIP the probe steps through a %s pump by default and names it in the header, got %s" % [arm, probe._pump.mode()])
	probe.free()
	runner.check(MovementBenchmark.SimPump.live_workers() == 0, "FLIP freeing the probe stops its worker")
	return true

func test_benchmark_runs_without_interpolation(runner) -> bool:
	var probe = Probe.instantiate()
	runner.root.add_child(probe)
	for i in 12: await runner.physics_frame
	var view = probe.get_node("WorldView")
	runner.check(not view._smooth and not view._interpolating(), "BM18 the benchmark view starts with interpolation off")
	runner.check(view._pose.is_empty() and view._moves.is_empty(), "BM18 no poses are tracked and no moves are blended")
	var builds: int = view.batch_builds
	for i in 5: view.advance_frame(Time.get_ticks_usec() + 10000)
	runner.check(view.batch_builds == builds, "BM18 advance_frame rebuilds nothing per frame")
	probe.free()
	return true

func test_snapshot_size_ceiling(runner) -> bool:
	return Economy.run_legacy_speed(runner, _test_snapshot_size_ceiling)

func _test_snapshot_size_ceiling(runner) -> bool:
	# Measured when the path queue has just drained (routes full). The snapshot is copied twice per tick; raise a ceiling only deliberately and add a performance-ledger row.
	var ceilings := {"open": 84119, "dense": 84983}
	for layout in ceilings:
		var sim: RefCounted = Workload.create(layout)
		Workload.issue_leg(sim, 0)
		sim.step()
		var steps: int = 1
		while not sim.snapshot().path_queue.is_empty() and steps < 300:
			sim.step()
			steps += 1
		runner.check(sim.snapshot().path_queue.is_empty(), "BM snapshot ceiling measured once the queue drained")
		var state: Dictionary = sim.snapshot()
		var busiest: int = 0
		for unit in state.entities:
			busiest = maxi(busiest, _nodes(unit))
		runner.check(_nodes(state) <= ceilings[layout], "BM5 snapshot node ceiling " + layout)
		runner.check(busiest <= 336, "BM5 per-unit node ceiling " + layout)
	return true

func _nodes(value: Variant) -> int:
	var count: int = 1
	if value is Dictionary:
		for key in value:
			count += 1 + _nodes(value[key])
	elif value is Array:
		for item in value:
			count += _nodes(item)
	return count

func test_combat_fixtures(runner) -> bool:
	for layout in ["open", "dense", "contact"]:
		var sim: RefCounted = CombatWorkload.create(layout)
		var state: Dictionary = sim.snapshot()
		var size: Array = state.map.size
		var kinds := {1: {"usa_rifle_infantry": 0, "usa_tank": 0}, 2: {"usa_rifle_infantry": 0, "usa_tank": 0}}
		var cells := {}
		for unit in state.entities:
			kinds[unit.owner][unit.kind] += 1
			cells[Vector2i(Vector2(unit.position[0], unit.position[1]).floor())] = true
			runner.check(unit.position[0] > 0.0 and unit.position[1] > 0.0 and unit.position[0] < size[0] and unit.position[1] < size[1], "BM5 inside the map " + layout)
		runner.check(state.entities.size() == 300 and cells.size() == 300, "BM5 300 unique cells " + layout)
		runner.check(kinds[1] == {"usa_rifle_infantry": 100, "usa_tank": 50} and kinds[2] == {"usa_rifle_infantry": 100, "usa_tank": 50}, "BM5 100/50 mix per side " + layout)
		runner.check(state.players.size() == 2 and CombatWorkload.create(layout).snapshot() == state, "BM5 players and deterministic creation " + layout)
		var first_shot: int = -1
		for tick in range(60):
			sim.step()
			if first_shot == -1 and not sim.snapshot().combat_events.is_empty(): first_shot = tick
		runner.check((first_shot != -1) == (layout == "contact"), "BM5 only contact fires inside 60 ticks: " + layout)
		if layout == "contact":
			var kinds_fired := {}
			var fresh: RefCounted = CombatWorkload.create("contact")
			for tick in range(60):
				fresh.step()
				for event in fresh.snapshot().combat_events:
					if event.type == "shot": kinds_fired[fresh.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.id == event.attacker_id)[0].kind] = true
			runner.check(kinds_fired.has("usa_rifle_infantry") and kinds_fired.has("usa_tank"), "BM5 contact exercises both rifles and cannons")
	return true

func test_transports_fixture(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("transports")
	var state: Dictionary = sim.snapshot()
	var riders: int = state.entities.filter(func(unit: Dictionary) -> bool: return unit.has("container_id")).size()
	var cars: int = state.entities.filter(func(unit: Dictionary) -> bool: return unit.kind == "usa_light_vehicle" and unit.get("passengers", []).size() == 5).size()
	runner.check(state.entities.size() == 220 and riders == 100 and cars == 20, "BM5 transports: 20 full cars against 100 riflemen")
	return true

func test_defences_fixture(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("defences")
	var state: Dictionary = sim.snapshot()
	runner.check(state.buildings.filter(func(building: Dictionary) -> bool: return building.kind == "usa_defence").size() == 12 and state.entities.size() == 100, "BM5 defences: 12 batteries against 100 riflemen")
	var shots: int = 0
	for tick in range(900):
		sim.step()
		shots += sim.snapshot().combat_events.filter(func(event: Dictionary) -> bool: return event.type == "shot" and event.attacker_id <= 20).size()
	runner.check(shots > 0, "BM5 defences fire once the attackers close in")
	return true

func test_skirmish3v3_fixture(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("skirmish3v3")
	var state: Dictionary = sim.snapshot()
	sim.step()
	var tanks := {1: 0, 2: 0}
	var idle := {1: 0, 2: 0}
	var cells := {}
	for unit in sim.snapshot().entities:
		if unit.kind == "usa_tank": tanks[unit.owner] += 1
		if unit.status == "idle": idle[unit.owner] += 1
		cells[Vector2i(Vector2(unit.position[0], unit.position[1]).floor())] = true
	runner.check(state.entities.size() == 210 and cells.size() == 210, "BM7 210 units on unique cells")
	runner.check(tanks == {1: 36, 2: 36} and idle == {1: 27, 2: 27}, "BM7 12 tanks and 9 idle units per lane and owner ")
	runner.check(CombatWorkload.create("skirmish3v3").snapshot() == state, "BM7 deterministic creation")
	return true

func test_combat_work_ceiling(runner) -> bool:
	# Machine-independent cost: target and distance checks per step in the 'contact' layout (tick 0 is the peak, every unit scans once). Raise only deliberately and add a performance-ledger row.
	var sim: RefCounted = CombatWorkload.create("contact")
	var peak: int = 0
	for tick in range(120):
		sim.step()
		peak = maxi(peak, sim.combat_work())
	runner.check(peak <= 18500 and peak > 16000, "BM6 combat work ceiling, got " + str(peak))
	return true

func test_volley_retaliation_work(runner) -> bool:
	# A full volley (about 150 shots) must not rescan every armed unit per shot; no unit is an idle guard here.
	var sim: RefCounted = CombatWorkload.create("contact")
	sim.step()
	var peak: int = 0
	var shots: int = 0
	for tick in range(120):
		sim.step()
		peak = maxi(peak, sim.combat_work())
		shots += sim.snapshot().combat_events.size()
	runner.check(shots > 100, "BM6b volleys happen in the window, got " + str(shots))
	runner.check(peak <= 1500, "BM6b joiner query work per tick after tick 0, got " + str(peak))
	return true

func test_horde_render_layout(runner) -> bool:
	var sim: Simulation = CombatWorkload.create("horde_render")
	var start: Dictionary = {}
	var china: int = 0
	for unit in sim.snapshot().entities:
		if unit.owner == 1:
			china += 1
			start[unit.id] = unit.position
	runner.check(china == 300, "BM9 300 China units")
	var view = View.new()
	var peak: int = 0
	var marked_ticks: int = 0
	for tick in range(900):
		sim.step()
		if tick >= 300:
			view.set_state(sim.snapshot(), [])
			var count: int = view.horde_count()
			peak = maxi(peak, count)
			marked_ticks += 1 if count > 0 else 0
	var moved: int = 0
	for unit in sim.snapshot().entities:
		if start.has(unit.id) and unit.position != start[unit.id]:
			moved += 1
	runner.check(moved > 100, "BM9 China units moved, got %d" % moved)
	runner.check(peak > 0, "BM9 horde marks drawn in the window")
	print("BM9 horde_render peak_marks=", peak, " marked_ticks=", marked_ticks, " moved=", moved)
	view.free()
	return true

func test_horde_render_500_counts(runner) -> bool:
	var sim: Simulation = CombatWorkload.create("horde_render_500")
	var entities: Array = sim.snapshot().entities
	var first: int = 0
	for unit in entities:
		first += 1 if unit.owner == 1 else 0
	runner.check(entities.size() == 500, "BM9b 500 units, got %d" % entities.size())
	runner.check(first == 400, "BM9b 400 owned by player 1, got %d" % first)
	return true

func test_workload_asserts_pure(runner) -> bool:
	# Release builds strip assert(), so a sim call inside one would silently not run.
	for path in ["res://scripts/debug/combat_workload.gd", "res://scripts/debug/movement_workload.gd"]:
		var impure: Array[String] = []
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("assert(") and "sim." in line:
				impure.append(line.strip_edges())
		runner.check(impure.is_empty(), "BM10 no sim call inside assert in " + path + " " + str(impure))
	return true

func test_settled_matches_snapshot_predicate(runner) -> bool:
	var mismatches: int = 0
	var flips: int = 0
	for layout in ["open", "dense"]:
		var sim = Workload.create(layout)
		var last: bool = false
		var leg: int = 0
		for tick in 1500:
			var state: Dictionary = sim.snapshot()
			var expected: bool = not state.entities.is_empty() and state.pending_commands.is_empty() and state.entities.all(func(unit: Dictionary) -> bool: return unit.status == "arrived")
			var actual: bool = Workload.settled(sim)
			mismatches += int(actual != expected)
			flips += int(actual != last)
			last = actual
			if tick == 0 or actual:
				Workload.issue_leg(sim, leg)
				leg += 1
			sim.step()
	runner.check(mismatches == 0 and flips >= 1, "BM6 settled equals the snapshot predicate on 3000 ticks (%d mismatches, %d flips)" % [mismatches, flips])
	return true

func test_gate_values(runner) -> bool:
	var movement = load("res://benchmarks/run_movement.gd")
	var combat = load("res://benchmarks/run_combat.gd")
	runner.check(Stats.BUDGET_P95_MS == 1.82 and Stats.BUDGET_P99_MS == 3.64, "BM11 movement and combat budget is enforced at 1.82 / 3.64")
	runner.check(not movement.get_script_constant_map().has("BUDGET_P95_MS") and not combat.get_script_constant_map().has("BUDGET_P95_MS"), "BM11 both scripts use the shared budget")
	runner.check(combat.STRESS_CEILING == {"open": [2.10, 2.59], "dense": [2.64, 3.95], "hordes300": [3.07, 4.05]}, "BM11 stress ceilings")
	runner.check(Stats.within({"p95": 1.82, "p99": 3.64}, 1.82, 3.64), "BM11 limits are inclusive")
	runner.check(not Stats.within({"p95": 1.83, "p99": 1.0}, 1.82, 3.64), "BM11 p95 over the limit fails")
	runner.check(not Stats.within({"p95": 1.0, "p99": 3.65}, 1.82, 3.64), "BM11 p99 over the limit fails")
	return true

func test_draw_call_ceiling(runner) -> bool:
	var bench = MovementBenchmark
	runner.check(bench.draw_call_failure("open", 50.0) == "", "BM12 open at ceiling passes")
	runner.check(bench.draw_call_failure("open", 51.0) != "", "BM12 open over ceiling fails")
	runner.check(bench.draw_call_failure("ashfall", 60.0) == "", "BM12 ashfall at ceiling passes")
	runner.check(bench.draw_call_failure("ashfall", 61.0) != "", "BM12 ashfall over ceiling fails")
	runner.check(bench.draw_call_failure("nope", 1.0) != "", "BM12 layout without ceiling fails loudly")
	runner.check(bench.draw_call_failure("hud_select", 30.0) == "", "BM12 hud_select at ceiling passes")
	runner.check(bench.draw_call_failure("hud_select", 31.0) != "", "BM12 hud_select over ceiling fails")
	return true

func test_cpu_frame_pairs_draw_with_its_tick(runner) -> bool:
	var bench = MovementBenchmark.new()
	bench._view = View.new()
	bench._script_usec = 2000
	bench._view.draw_usec = 500
	var first: float = bench._script_ms()
	runner.check(is_equal_approx(first, 0.5), "BM14 the first sample holds the draw of the frame before it, got %f" % first)
	bench._script_usec = 3000
	bench._view.draw_usec = 700
	var second: float = bench._script_ms()
	runner.check(is_equal_approx(second, 2.7), "BM14 the next sample adds that frame's tick to the next draw, got %f" % second)
	runner.check(bench._script_usec == 0 and bench._view.draw_usec == 0, "BM14 both counters restart")
	bench._view.free()
	bench.free()
	return true

func test_web_run_is_report_only(runner) -> bool:
	var bench = MovementBenchmark.new()
	bench._web = true
	runner.check(bench._report_only(), "BM15 the web run is report-only")
	bench.free()
	return true

func test_interpolation_arg(runner) -> bool:
	var bench = MovementBenchmark.new()
	runner.check(not bench._interpolation_from([]), "BM17 interpolation defaults off")
	runner.check(not bench._interpolation_from(["--interpolation=off"]), "BM17 off is off")
	runner.check(bench._interpolation_from(["--interpolation=on"]), "BM17 on is on")
	runner.check(not bench._report_only_from([]), "BM17 no args stays gated")
	runner.check(not bench._report_only_from(["--interpolation=off"]), "BM17 interpolation off stays gated")
	runner.check(bench._report_only_from(["--interpolation=on"]), "BM17 interpolation on is report-only")
	runner.check(bench._report_only_from(["--zoom=1.0"]), "BM17 other args stay report-only")
	bench.free()
	return true

func test_units_reported_are_units_run(runner) -> bool:
	runner.check(MovementBenchmark.units_run(500, ["open"] as Array[String]) == 300, "BM16 500 on the open layout still runs 300")
	runner.check(MovementBenchmark.units_run(500, ["horde"] as Array[String]) == 500, "BM16 500 on horde runs 500")
	runner.check(MovementBenchmark.units_run(300, ["horde"] as Array[String]) == 300, "BM16 default horde runs 300")
	return true

func test_horde_camera_follows_army_when_zoomed(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("horde_render")
	for i in range(300):
		sim.step()
	var entities: Array = sim.snapshot().entities
	var rows: RefCounted = sim.view_state().units
	var sum := Vector2.ZERO
	var count: int = 0
	for unit: Dictionary in entities:
		if unit.owner == 1:
			sum += Vector2(unit.position[0], unit.position[1])
			count += 1
	var centroid: Vector2 = sum / count
	var camera: Vector2 = MovementBenchmark.horde_camera(rows, 2.0)
	runner.check(camera.distance_to(Iso.world_to_plane(centroid)) < 1.0 * Iso.world_to_plane(Vector2(1, 0)).length(), "BM17 zoom 2 camera is within a cell of the owner-1 centroid, got %s vs %s" % [camera, Iso.world_to_plane(centroid)])
	runner.check(MovementBenchmark.horde_camera(rows, 0.5) == Iso.world_to_plane(Vector2(32, 32)), "BM17 zoom 0.5 keeps the fixed camera")
	return true

func test_worst_tick(runner) -> bool:
	runner.check(Stats.worst(PackedFloat64Array([1.0, 3.0, 3.0, 2.0])) == {"ms": 3.0, "index": 1}, "BM19 worst tick keeps the first index on ties")
	runner.check(Stats.worst(PackedFloat64Array()) == {"ms": 0.0, "index": -1}, "BM19 empty samples have no worst tick")
	runner.check(Stats.worst(PackedFloat64Array([5.0])) == {"ms": 5.0, "index": 0}, "BM19 single sample")
	return true

func test_stats_mean(runner) -> bool:
	runner.check(Stats.mean(PackedFloat64Array([1.0, 2.0, 6.0])) == 3.0, "BM21 mean of three samples")
	runner.check(Stats.mean(PackedFloat64Array()) == 0.0, "BM21 empty samples have mean 0")
	return true

func test_over_budget_line(runner) -> bool:
	runner.check(Stats.over_budget_line("open", {"p95": 1.82, "p99": 3.64}) == "", "BM20 at the budget prints nothing")
	runner.check(Stats.over_budget_line("open", {"p95": 2.0, "p99": 3.0}) == "OVER BUDGET open p95=2.000 p99=3.000 budget=1.82/3.64", "BM20 p95 over the budget")
	runner.check(Stats.over_budget_line("dense", {"p95": 1.0, "p99": 3.65}).begins_with("OVER BUDGET dense "), "BM20 p99 over the budget")
	return true

func test_late_game_layout(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("late_game_3v3")
	var view: Dictionary = sim.view_state()
	var teams := {}
	var factions := {}
	for player: Dictionary in view.players:
		teams[player.team] = teams.get(player.team, 0) + 1
		factions[player.faction] = factions.get(player.faction, 0) + 1
	runner.check(view.players.size() == 6 and teams == {1: 3, 2: 3} and factions == {"usa": 2, "china": 2, "frc": 2}, "BM22 six seats, two teams, usa china frc twice")
	var units := {}
	var completed := {}
	for unit: Dictionary in sim.snapshot().entities:
		if not unit.kind.ends_with("_builder"): units[unit.owner] = units.get(unit.owner, 0) + 1
	for building: Dictionary in sim.snapshot().buildings:
		if building.completed: completed[[building.owner, building.kind]] = true
	var buildings_ok: bool = true
	for entry: Dictionary in TeamMatch.SEATS:
		var wanted: Array[String] = ["barracks", "factory", "supply_center", "defence"]
		if entry.faction != "frc": wanted.append("power_plant")
		for suffix: String in wanted: buildings_ok = buildings_ok and completed.has([entry.seat, entry.faction + "_" + suffix])
		runner.check(units.get(entry.seat, 0) == 35, "BM22 seat %d starts with 35 army units" % entry.seat)
	runner.check(buildings_ok, "BM22 every seat has its completed base buildings")
	var rally_ok: bool = true
	for building: Dictionary in sim.snapshot().buildings:
		rally_ok = rally_ok and (building.has("rally") or not Registry.can_rally(building.kind))
	runner.check(rally_ok, "BM22 every rally-capable building has a rally point")
	var shots: int = 0
	for tick in range(60):
		TeamMatch.step(sim)
		shots += sim.combat_events().filter(func(event: Dictionary) -> bool: return event.type == "shot").size()
	runner.check(shots > 0, "BM22 shots land inside 60 ticks")
	return true

func test_defeat_layout(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("late_game_3v3_defeat")
	var defences := {}
	for building: Dictionary in sim.snapshot().buildings:
		if building.kind.ends_with("_defence"): defences[building.owner] = defences.get(building.owner, 0) + 1
	for seat: int in CombatWorkload.DEFEAT_SEATS:
		runner.check(defences.get(seat, 0) >= CombatWorkload.DEFEAT_BASE_DEFENCES, "BD1 seat %d has a 30-defence base, got %s" % [seat, defences])
	CombatWorkload.destroy_victory_buildings(sim, CombatWorkload.DEFEAT_SEATS)
	runner.check(sim.snapshot().match.get("defeated", []).is_empty(), "BD1 nobody is defeated before the next step")
	sim.step()
	var left: int = (sim.snapshot().entities + sim.snapshot().buildings).filter(func(object: Dictionary) -> bool: return CombatWorkload.DEFEAT_SEATS.has(object.owner)).size()
	runner.check(sim.snapshot().match.defeated == CombatWorkload.DEFEAT_SEATS, "BD1 both seats are defeated in the same step")
	runner.check(left == 0 and not sim.match_over(), "BD1 the defeated seats own nothing and their team-mate plays on")
	return true

func test_team2v2_workload(runner) -> bool:
	var sim: RefCounted = CombatWorkload.create("late_game_2v2")
	var view: Dictionary = sim.view_state()
	var teams := {}
	for player: Dictionary in view.players: teams[player.team] = teams.get(player.team, 0) + 1
	runner.check(view.players.size() == 4 and teams == {1: 2, 2: 2}, "BT1 four seats on two teams of two, got %s" % teams)
	runner.check(sim.snapshot().map.size == [194, 187], "BT1 the match is on Ashfall")
	var units := {}
	for unit: Dictionary in sim.snapshot().entities:
		if not unit.kind.ends_with("_builder"): units[unit.owner] = units.get(unit.owner, 0) + 1
	runner.check(units == {1: 35, 2: 35, 4: 35, 5: 35}, "BT1 seats 1, 2, 4 and 5 start with 35 army units each, got %s" % units)
	var shots: int = 0
	for tick in range(60):
		TeamMatch.step(sim, TeamMatch.SEATS_2V2)
		shots += sim.combat_events().filter(func(event: Dictionary) -> bool: return event.type == "shot").size()
	runner.check(shots > 0, "BT1 shots land inside 60 ticks")
	return true

func test_team2v2_layout_selected(runner) -> bool:
	var bench = MovementBenchmark.new()
	runner.check(bench._layouts_from(["--layout=team2v2"]) == ["team2v2"], "BT2 --layout=team2v2 runs it alone")
	runner.check(MovementBenchmark.passed_line(["open", "dense", "ashfall", "horde", "team2v2"] as Array[String]) == "RENDERED BENCHMARK PASSED 4", "BT2 the gated count leaves out team2v2, which has no budget")
	runner.check(MovementBenchmark.passed_line(["team2v2"] as Array[String]) == "", "BT2 team2v2 alone prints no gated line")
	bench.free()
	return true

func test_team2v2_layout_in_the_window(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["team2v2"] as Array[String]
	probe._quit_on_failure = false
	probe._arm = "inline"
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	runner.check(probe._pump.current().tick == 0, "BT3 fixture: the layout starts before any tick")
	probe._sample_started = Time.get_ticks_usec()
	probe._team_tick()
	probe._team_orders = 0
	for i in 319: probe._team_tick()
	runner.check(probe.last_failure == "", "BT3 the layout ticks without failing, got '%s'" % probe.last_failure)
	runner.check(probe.get_node("HUD/Status").text.begins_with("team2v2") and probe._tick_times.size() == 320, "BT3 every tick is timed")
	runner.check(probe._team_orders > 0, "BT3 the bots' first decisions, after the scripted tick-1 orders, are counted, got %d" % probe._team_orders)
	runner.check(probe.get_node("Camera2D").position == MovementBenchmark.team_camera(probe._pump.current().view.units), "BT3 the camera follows the units each tick")
	probe._team_orders = 0
	probe._finish_team()
	runner.check(probe.last_failure.contains("no orders"), "BT3 a window without bot orders fails, got '%s'" % probe.last_failure)
	probe.free()
	return true

func test_team2v2_failure(runner) -> bool:
	runner.check(MovementBenchmark.team_failure(3, 10, 2) == "", "BT4 orders, shots and both teams alive pass")
	runner.check(MovementBenchmark.team_failure(0, 10, 2).contains("no orders"), "BT4 no bot orders fail")
	runner.check(MovementBenchmark.team_failure(3, 0, 2).contains("no shots"), "BT4 no shots fail")
	runner.check(MovementBenchmark.team_failure(3, 10, 1).contains("team"), "BT4 a wiped-out team fails")
	return true

func test_hud_flag_runs_one_layout(runner) -> bool:
	var bench = MovementBenchmark.new()
	runner.check(bench._layouts_from(["--hud"]) == ["hud_select"], "BH1 --hud runs only hud_select")
	runner.check(bench._hud_from(["--hud"]) and not bench._hud_from([]), "BH1 the flag is read from the args")
	runner.check(not bench._report_only_from(["--hud"]) and not bench._report_only_from(["--hud", "--expect-window=2560x1080"]), "BH1 --hud alone, with or without --expect-window, is not report-only")
	runner.check(bench._report_only_from(["--hud", "--zoom=1.0"]), "BH1 --hud with another option is report-only")
	runner.check(bench._layouts_from([]) == ["open", "dense", "ashfall", "horde", "team2v2"], "BH1 without the flag the four standard layouts and team2v2")
	runner.check(bench._layouts_from(["--layout=dense"]) == ["dense"] and bench._layouts_from(["--units=500"]) == ["horde"], "BH1 the other options still pick their layouts")
	bench.free()
	return true

func test_hud_layout_in_the_window(runner) -> bool:
	var probe = Probe.instantiate()
	probe._hud_mode = true
	probe._sequence = ["hud_select"] as Array[String]
	probe._expected_window = DisplayServer.window_get_size()
	probe._quit_on_failure = false
	probe._arm = "inline"
	runner.root.add_child(probe)
	probe._sample_started = Time.get_ticks_usec()
	probe._orders.append(Workload.leg_command(probe._pump.current().view.units, 0))
	probe._view.set_show_destinations(true)
	for i in 12: await runner.physics_frame
	runner.check(probe._view.order_marks().size() > 0, "BH2 fixture: destination marks join the selection lines")
	runner.check(probe.last_failure == "", "BH2 the guard passes a drawn selection, got '%s'" % probe.last_failure)
	var header: String = probe.get_node("HUD/Hud/SelectionPanel/Box/Many/Header").text
	runner.check(header.begins_with("120 selected"), "BH2 the panel header names the selection, got '%s'" % header)
	var card: Control = probe.get_node_or_null("HUD/Economy/Card")
	var filled: Array = card.get_children().filter(func(cell: Control) -> bool: return cell.is_visible_in_tree() and not str(cell.get_meta("action", "")).is_empty()) if card != null else []
	runner.check(card != null and card.is_visible_in_tree() and not filled.is_empty(), "BH2 the 120 selected units show their command card, got %d filled cells" % filled.size())
	runner.check(probe._view.drawn_selection_lines == 120 * 16, "BH2 the view drew 16 line points per selected unit, got %d" % probe._view.drawn_selection_lines)
	runner.check(probe._sample_ticks > 0 and probe._hud_drawn_ticks > 0 and probe._hud_ids.size() == 120, "BH2 sampled ticks ran against a drawn frame")
	runner.check(probe._pump.current().view.match == null, "BH2 the match stays unstarted")
	var minimap: Control = probe.get_node("HUD/Hud/Minimap")
	runner.check(minimap.reason == "" and minimap.drawn_ids.size() > 0, "BH2 the minimap draws online, so the row counts its calls, got '%s'" % minimap.reason)
	probe.set_physics_process(false)
	probe._view.set_view(probe._pump.current().view, [] as Array[int])
	await runner.process_frame
	await runner.process_frame
	runner.check(probe._view.drawn_selection_lines == 0, "BH2 a view without the selection submits no lines")
	runner.check(MovementBenchmark.hud_failure(header, 0, 120, false) != "", "BH2 the guard fails when the lines are missing")
	runner.check(MovementBenchmark.hud_failure("0 selected", 1920, 120, false) != "", "BH2 the guard fails when the panel shows no selection")
	runner.check(MovementBenchmark.hud_failure(header, 1920, 120, true) != "", "BH2 the guard fails when a match started")
	probe._hud_drawn_ticks = 0
	probe._finish_hud()
	runner.check(probe.last_failure.contains("no selection lines"), "BH2 a run with no drawn frame fails, got '%s'" % probe.last_failure)
	probe.last_failure = ""
	probe._hud_ids = [] as Array[int]
	probe.set_physics_process(true)
	for i in 3: await runner.physics_frame
	runner.check(probe.last_failure.contains("not 0 selected"), "BH2 the tick fails when the panel header and the selection disagree, got '%s'" % probe.last_failure)
	runner.check(MovementBenchmark.hud_failure(header, 1920, 120, false) == "" and MovementBenchmark.hud_failure(header, -1, 120, false) == "", "BH2 the guard passes a drawn selection and a frame not yet drawn")
	probe.free()
	return true

func test_hud_update_sits_inside_the_timed_tick(runner) -> bool:
	var probe = Probe.instantiate()
	probe._hud_mode = true
	probe._sequence = ["hud_select"] as Array[String]
	probe._expected_window = DisplayServer.window_get_size()
	runner.root.add_child(probe)
	probe._hud.free()
	var slow := SlowHud.new()
	probe.get_node("HUD").add_child(slow)
	slow.setup(null)
	probe._hud = slow
	probe._sample_started = Time.get_ticks_usec()
	for i in 6: await runner.physics_frame
	runner.check(probe._tick_times.size() > 0 and Stats.summary(probe._tick_times).p50 >= 20.0, "BH2 a 25 ms update_hud shows in the sampled tick times")
	probe.free()
	return true

func test_window_mismatch_fails(runner) -> bool:
	var probe = Probe.instantiate()
	probe._hud_mode = true
	probe._sequence = ["hud_select"] as Array[String]
	probe._expected_window = Vector2i(2560, 1080)
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	runner.check(probe.last_failure.contains("2560x1080") and probe._hud == null, "BH3 _ready fails before building the layout, got '%s'" % probe.last_failure)
	probe.free()
	var bench = MovementBenchmark.new()
	var wide := Vector2i(2560, 1080)
	var small := Vector2i(1280, 720)
	var narrow: String = bench.window_failure(wide, small)
	runner.check(narrow.contains("2560x1080") and narrow.contains("1280x720"), "BH3 a smaller window than expected fails and names both: '%s'" % narrow)
	runner.check(bench.window_failure(small, wide) != "", "BH3 a larger window than expected fails too")
	runner.check(bench.window_failure(wide, wide) == "", "BH3 the expected size passes")
	runner.check(bench._expect_window_from([]) == small and bench._expect_window_from(["--hud", "--expect-window=2560x1080"]) == wide, "BH3 the expected size defaults to 1280x720 and reads --expect-window")
	bench.free()
	return true

func test_rendered_arm(runner) -> bool:
	runner.check(MovementBenchmark.arm_from([], true) == "worker", "FLIP the rendered benchmark defaults to the worker")
	runner.check(MovementBenchmark.arm_from(["--sim=inline"], true) == "inline", "FLIP --sim=inline is the comparison arm")
	runner.check(MovementBenchmark.arm_from(["--profile"], true) == "inline", "FLIP profiling zones are not thread-safe, so --profile runs inline")
	runner.check(MovementBenchmark.arm_from([], false) == "inline", "FLIP a build without threads runs inline")
	return true

func test_pumped_leg_matches_the_direct_leg(runner) -> bool:
	return Economy.run_legacy_speed(runner, _test_pumped_leg)

func _test_pumped_leg(runner) -> bool:
	var sim = Workload.create("open")
	var built: Dictionary = Workload.leg_command(sim.view_state().units, 0)
	Workload.issue_leg(sim, 0)
	var direct: Dictionary = sim.snapshot().pending_commands[0]
	runner.check(str(built.entity_ids) == str(direct.entity_ids) and built.target == direct.target and built.sequence == direct.sequence and built.type == direct.type and built.player == direct.player, "FLIP the leg built from the view is the direct leg, got %s" % [built.keys()])
	runner.check(not Workload.settled_view(Simulation.new([], Vector2i(64, 64)).view_state().units), "FLIP an empty view is not settled")
	var one = Simulation.new([], Vector2i(64, 64))
	one.spawn(1, Vector2(51.5, 48.5))
	runner.check(not Workload.settled_view(one.view_state().units), "FLIP an idle unit is not settled in the view")
	Workload.issue_leg(one, 0)
	one.step()
	runner.check(not Workload.settled_view(one.view_state().units), "FLIP a moving unit is not settled in the view")
	for i in range(13): one.step()
	runner.check(Workload.settled(one) and Workload.settled_view(one.view_state().units), "FLIP arrival settles in the view as in the simulation")
	return true

func test_leg_waits_for_the_last_one(runner) -> bool:
	runner.check(MovementBenchmark.leg_due(-1, false, false), "FLIP the first leg goes at once")
	runner.check(MovementBenchmark.leg_due(0, false, true) and not MovementBenchmark.leg_due(0, false, false), "FLIP a later leg waits for a settled view")
	runner.check(not MovementBenchmark.leg_due(0, true, true), "FLIP a view shown before the last leg's note does not start another leg")
	return true

func test_pump_sits_inside_the_timed_tick(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	probe._arm = "inline"
	runner.root.add_child(probe)
	probe._pump.stop()
	probe._pump = SlowDrainPump.new(Workload.create("open"), false)
	probe._pump.start()
	probe._sample_started = Time.get_ticks_usec()
	for i in 6: await runner.physics_frame
	runner.check(probe._tick_times.size() > 0 and Stats.summary(probe._tick_times).p50 >= 20.0, "FLIP a 25 ms drain shows in the sampled tick times")
	runner.check(probe._sample_ticks > 0 and probe._command_times.size() == 1, "FLIP the drained notes count as ticks and the first leg as a command tick")
	probe.free()
	return true

func test_leg_reaches_the_simulation_through_the_pump(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	probe._arm = "inline"
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	for i in 3: probe._physics_process(0.0)
	var idle: int = probe._pump.current().view.units.status.count(MovementBenchmark.ViewRows.STATUSES.find("idle"))
	runner.check(probe._leg == 0 and not probe._leg_in_flight and probe._leg_ticks == 3, "FLIP the first leg's note came back and its ticks count from it, got leg %d ticks %d" % [probe._leg, probe._leg_ticks])
	runner.check(idle == 0, "FLIP the leg reached every unit through the pump, got %d idle" % idle)
	runner.check(probe._queue_peak > 0, "FLIP the queue line counts the simulation's path queue through the pump, got peak %d" % probe._queue_peak)
	probe.free()
	return true

func _held_probe(runner):
	var sim = Simulation.new([], Vector2i(64, 64))
	sim.spawn(1, Vector2(51.5, 48.5))
	Workload.issue_leg(sim, 0)
	for i in range(200):
		if Workload.settled(sim): break
		sim.step()
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	probe._arm = "inline"
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	probe._pump.stop()
	probe._pump = HeldPump.new(sim, false)
	probe._pump.start()
	return probe

# A worker frame: the last leg is posted but its note has not come back, while the shown view already reads settled.
func test_stale_settled_view_waits(runner) -> bool:
	var probe = await _held_probe(runner)
	runner.check(Workload.settled_view(probe._pump.current().view.units), "FLIP fixture: the shown view reads settled")
	probe._leg = 0
	probe._leg_in_flight = true
	probe._sample_started = Time.get_ticks_usec()
	probe._physics_process(0.0)
	runner.check(probe._leg == 0, "FLIP a stale settled view starts no new leg while the last one is in flight, got leg %d" % probe._leg)
	runner.check(probe._tick_times.size() == 1 and probe._sample_ticks == 0, "FLIP a frame that drained no note counts no simulation tick, got %d" % probe._sample_ticks)
	probe._sampling_done = true
	probe._physics_process(0.0)
	runner.check(probe.last_failure == "", "FLIP the layout does not finish while its last leg is in flight, got '%s'" % probe.last_failure)
	probe.free()
	return true

func test_fog_stays_on_team2v2(runner) -> bool:
	for layout: String in ["open", "team2v2"]:
		var probe = Probe.instantiate()
		probe._sequence = [layout] as Array[String]
		probe._arm = "inline"
		probe._fog_team = 1
		runner.root.add_child(probe)
		probe.set_physics_process(false)
		runner.check(probe._pump.view_team == (1 if layout == "team2v2" else 0), "FLIP --fog fogs team2v2 only, %s got view team %d" % [layout, probe._pump.view_team])
		probe.free()
	return true

func test_first_failure_stands(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	probe._arm = "inline"
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	var sim = probe._pump.live()
	probe._pump.stop()
	probe._pump = FailedPump.new(sim, false)
	probe._pump.start()
	probe._leg = 0
	probe._leg_in_flight = true
	probe._leg_ticks = 5000
	probe._physics_process(0.0)
	runner.check(probe.last_failure.contains("boom"), "FLIP the pump's failure is the one reported, not a later check's, got '%s'" % probe.last_failure)
	probe.free()
	return true

func test_fallback_pump_fails_at_once(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	probe._arm = "inline"
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	probe._arm = "worker"
	probe._sample_started = Time.get_ticks_usec()
	probe._physics_process(0.0)
	runner.check(probe.last_failure.contains("ran the pump inline, not worker"), "FLIP a pump that is not the arm's fails on its first tick, got '%s'" % probe.last_failure)
	runner.check(probe._tick_times.is_empty() and probe._lines.size() == 1, "FLIP a failed tick samples and prints nothing, got %d ticks %d lines" % [probe._tick_times.size(), probe._lines.size()])
	probe.free()
	return true

func test_failure_stops_the_layout(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["open", "open"] as Array[String]
	probe._arm = "inline"
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	probe.last_failure = "boom"
	probe._next_layout()
	runner.check(probe._layout_index == 0 and probe._lines.size() == 1, "FLIP a failed run starts no next layout and prints no PASSED, got layout %d" % probe._layout_index)
	probe.free()
	return true

func _pumped_probe(runner, layout: String, pump_class):
	var probe = Probe.instantiate()
	probe._sequence = [layout] as Array[String]
	probe._arm = "inline"
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	var sim = probe._pump.live()
	probe._pump.stop()
	probe._pump = pump_class.new(sim, false)
	probe._pump.start()
	return probe

func test_idle_frame_keeps_the_view(runner) -> bool:
	for layout: String in ["open", "horde", "team2v2", "hud_select"]:
		var probe = _pumped_probe(runner, layout, HeldPump)
		var shown = probe._view._state
		probe._physics_process(0.0)
		runner.check(probe.last_failure == "" and is_same(probe._view._state, shown), "FLIP %s: a frame without a new tick redraws nothing, got '%s'" % [layout, probe.last_failure])
		probe.free()
	return true

func _sampled_probe(runner, ticks: int):
	var probe = _pumped_probe(runner, "open", HeldPump)
	probe._sample_usec = 1000000
	probe._sample_started = Time.get_ticks_usec() - 1100000
	probe._window_started = Time.get_ticks_usec()
	probe._last_frame = Time.get_ticks_usec()
	probe._sample_ticks = ticks
	return probe

func test_behind_simulation_fails(runner) -> bool:
	var probe = _sampled_probe(runner, 0)
	probe._process(0.0)
	runner.check(probe.last_failure.contains("fell behind") and not probe._sampling_done and probe._lines.size() == 1, "FLIP a sample window short of its ticks fails, got '%s'" % probe.last_failure)
	probe.free()
	probe = _sampled_probe(runner, 40)
	probe._process(0.0)
	runner.check(probe.last_failure == "" and probe._sampling_done, "FLIP a sample window with its ticks passes, got '%s'" % probe.last_failure)
	probe.free()
	return true

func test_refused_posts_fail(runner) -> bool:
	var probe = _sampled_probe(runner, 40)
	probe._pump._count_refusal()
	probe._process(0.0)
	runner.check(probe.last_failure.contains("refused 1 posts"), "FLIP a sample window with refused posts fails, got '%s'" % probe.last_failure)
	probe.free()
	return true

func test_guard_definitions(runner) -> bool:
	runner.check(is_equal_approx(MovementBenchmark.frame_cpu_ms(3.0, 2.6, 0.1), 0.5), "WG4 frame CPU is the interval minus the present span plus the render CPU")
	runner.check(is_equal_approx(MovementBenchmark.frame_cpu_ms(16.7, 16.7, 0.1), 0.1), "WG4 a frame spent entirely in the present costs only its render CPU")
	return true

func _summary(value: float, n: int = 10) -> Dictionary:
	return {"n": n, "p95": value, "p99": value}

func test_guard_gates(runner) -> bool:
	var g: Dictionary = MovementBenchmark.ASHFALL_GUARDS
	runner.check(g == {"tick_work_p95": 2.2, "job_p95": 1.85, "frame_cpu_p99": 2.25}, "WG2 the owner's budgets (user, 2026-12-09), got %s" % [g])
	var ok: Dictionary = _summary(1.0)
	runner.check(MovementBenchmark.guard_failure(_summary(g.tick_work_p95), _summary(g.job_p95), _summary(g.frame_cpu_p99)) == "", "WG2 the limits are inclusive")
	runner.check(MovementBenchmark.guard_failure(_summary(2.21), ok, ok).contains("G1"), "WG2 tick work over its limit fails the worker arm")
	runner.check(MovementBenchmark.guard_failure(ok, _summary(1.86), ok).contains("G2"), "WG2 a worker job over its limit fails")
	runner.check(MovementBenchmark.guard_failure(ok, ok, _summary(2.26)).contains("G4"), "WG2 frame CPU over its limit fails")
	runner.check(MovementBenchmark.guard_failure(ok, _summary(0.0, 0), ok).contains("G2"), "WG2 a worker run with no job samples fails instead of passing empty")
	runner.check(MovementBenchmark.guard_failure(_summary(0.0, 0), ok, ok).contains("G1"), "WG2 a run with no tick-work samples fails instead of passing empty")
	return true

func test_guards_record_inside_the_timed_window(runner) -> bool:
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	runner.root.add_child(probe)
	for i in 6: await runner.physics_frame
	runner.check(probe._tick_work.is_empty() and probe._frame_cpu.is_empty() and probe._job_times.is_empty(), "WG3 the warmup records no guard samples")
	var start: int = Time.get_ticks_usec()
	probe._sample_started = start
	probe._last_frame = start
	for i in 12: await runner.physics_frame
	runner.check(probe._tick_work.size() > 0 and probe._frame_cpu.size() > 0, "WG3 the sample window records tick work (%d) and frame CPU (%d)" % [probe._tick_work.size(), probe._frame_cpu.size()])
	runner.check(probe._tick_work.size() <= probe._tick_frame_times.size(), "WG3 tick work is taken on frames that drained a tick only")
	if probe._arm == "worker":
		runner.check(probe._job_times.size() > 0, "WG3 the worker arm records its jobs, got %d" % probe._job_times.size())
		runner.check(probe._job_times.size() <= probe._sample_ticks + 1, "WG3 the jobs are the sample window's, got %d jobs for %d ticks" % [probe._job_times.size(), probe._sample_ticks])
	else:
		runner.check(probe._job_times.is_empty(), "WG3 the inline arm has no worker jobs")
	probe._sampling_done = true
	var recorded: int = probe._tick_work.size()
	var jobs: int = probe._job_times.size()
	for i in 6: await runner.physics_frame
	runner.check(probe._tick_work.size() == recorded and probe._job_times.size() == jobs, "WG3 nothing is recorded after the window")
	probe.free()
	return true

func _ashfall_probe(runner, arm: String):
	var probe = Probe.instantiate()
	probe._sequence = ["open"] as Array[String]
	probe._arm = "inline"
	probe._quit_on_failure = false
	runner.root.add_child(probe)
	probe.set_physics_process(false)
	probe.set_process(false)
	probe._arm = arm
	probe._tick_work = PackedFloat64Array([3.0])
	probe._job_times = PackedFloat64Array([1.0]) if arm == "worker" else PackedFloat64Array()
	probe._frame_cpu = PackedFloat64Array([1.0])
	return probe

func test_ashfall_line_carries_the_guards(runner) -> bool:
	var probe = _ashfall_probe(runner, "worker")
	runner.check(not probe._report_ashfall() and probe.last_failure.contains("G1"), "WG5 an exceeded guard fails the worker run, got '%s'" % probe.last_failure)
	var line: String = probe._lines[-1]
	for field: String in ["g1_tick_work_p95_ms=3.0", "g2_job_p95_ms=1.0", "g4_frame_cpu_p99_ms=1.0", "guards=enforced", "drawable=", "viewport_texture=", "frame_p95_ms="]:
		runner.check(line.contains(field), "WG5 the ASHFALL line has %s, got '%s'" % [field, line])
	probe.free()
	probe = _ashfall_probe(runner, "inline")
	runner.check(probe._report_ashfall() and probe.last_failure == "", "WG5 the inline arm reports the same numbers and passes, got '%s'" % probe.last_failure)
	runner.check(probe._lines[-1].contains("g2_job_p95_ms=n/a") and probe._lines[-1].contains("guards=report-only") and probe._lines[-1].contains("g1_tick_work_p95_ms=3.0"), "WG5 inline prints G2 as n/a and the line as report-only")
	probe.free()
	probe = _ashfall_probe(runner, "worker")
	probe._web = true
	runner.check(probe._report_ashfall() and probe._lines[-1].contains("guards=report-only"), "WG5 a report-only run prints the guards and never fails")
	probe.free()
	return true
