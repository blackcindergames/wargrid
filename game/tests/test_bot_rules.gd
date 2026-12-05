@warning_ignore_start("untyped_declaration")
extends RefCounted

const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Economy = preload("res://tests/economy_fixture.gd")
const MapData = preload("res://scripts/simulation/map_data.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")

const RALLY := Vector2(43.5, 14.5)
const SEAT: int = 2
const CROWN := "res://data/maps/broken_crown.json"
const ASHFALL := "res://data/maps/ashfall.json"
const A: int = 3
const B: int = 4
const DUE: int = 1000

func cases() -> Array[Callable]:
	return [test_bot_collector_quota_per_supply_centre, test_bot_seat_idle_unit_ignores_enemy_beyond_reach, test_no_enemy_building_attack_before_first_wave, test_wave_gaps_90_then_60, test_wave_leaves_when_ready_cost_reaches_target, test_wave_size_counts_unit_cost_not_count, test_unit_cost_is_build_list_mean, test_wave_take_alternates_vehicles_and_infantry, test_wave_take_goes_on_with_the_other_kind_when_one_runs_out, test_wave_stops_at_exact_target, test_wave_capped_by_cost_rest_guards_home, test_wave_zero_takes_at_most_16, test_wave_leaves_at_wait_cap, test_nothing_ready_at_wait_cap_leaves_with_first_ready, test_late_arrival_waits_for_next_wave, test_wave_targets_grow_then_hold_at_32, test_attack_tick_gates_gather, test_released_by_timer_size_wait_cap, test_bot_without_building_launches_no_wave, test_team_bots_leave_within_one_round, test_team_wave_takes_from_every_live_bot, test_team_target_sums_cost_of_live_bots, test_teammate_without_first_decision_not_counted, test_team_waves_share_objective, test_defeated_enemy_with_defence_is_no_victim, test_team_waves_alternate_human_target, test_three_enemies_least_recent_first, test_objective_repicked_once_for_team, test_detouring_wave_returns_to_team_objective, test_lone_bot_is_team_of_one, test_dead_teammate_does_not_hold_clock, test_last_live_joiner_takes_up_to_left, test_rally_units_sent_to_defend_skip_the_join, test_team_forms_on_either_side_of_due, test_released_by_is_first_team_decision, test_dead_teammate_decision_keeps_released_by_timer, test_stale_joiner_does_not_join_the_old_wave, test_repick_skips_a_defeated_players_defence, test_team_share_covers_what_mates_cannot, test_team_share_with_three_bots_does_not_hang_on_joiner_order, test_unhit_wave_ignores_enemy_unit_in_defence_radius, test_hit_wave_takes_best_scored_armed_enemy_within_reach, test_detour_scores_units_and_buildings_together, test_unarmed_enemy_is_never_a_detour, test_detour_is_measured_from_the_hit_units, test_unit_death_counts_as_a_hit, test_hit_without_candidate_carries_on, test_detour_ends_when_target_dies, test_detour_ends_after_calm_without_a_hit, test_detour_is_kept_while_hits_continue, test_objective_dies_during_detour, test_detour_target_dies_the_tick_it_is_chosen, test_two_waves_hit_at_once_detour_separately, test_kiter_is_let_go_then_taken_after_let_go_ticks, test_defence_near_objective_raises_target, test_defence_on_route_raises_target, test_defence_raises_target_by_def_units_times_unit_cost, test_wave_zero_not_raised_by_defence, test_softer_objective_when_target_unmet, test_no_soft_objective_goes_anyway, test_unfinished_defence_not_counted, test_defence_completing_in_the_judging_tick_counts_at_the_next_decision, test_team_waves_follow_the_softer_objective, test_detour_returns_to_the_softer_objective, test_defence_at_exactly_def_reach_counts, test_softer_takes_best_score_not_first_or_nearest, test_retarget_follows_br5_order_not_id, test_route_points_every_8_cells, test_defence_route_starts_at_team_mean_rally, test_br7_data_share_and_lapse, test_br7_hold_starts_at_wave_one, test_br7_barracks_spends_only_the_rest, test_br7_hold_ends_at_the_share, test_br7_hold_lapses_after_hold_lapse_without_income, test_br7_hold_kept_while_income_rises, test_br7_lowest_factory_id_buys, test_br7_rebuild_hold_while_builder_lives, test_br7_rebuild_hold_only_while_short_of_the_price, test_br7_factory_refused_for_another_reason_does_not_hold, test_br7_lapse_clock_sees_income_after_a_buy, test_heavy_building_waits_for_wave_zero, test_lone_bot_first_tank_as_before_heavies, test_factory_class_buys_heavy_every_third, test_factory_waits_for_heavy_pick, test_lone_bot_buys_heavies_after_its_building, test_br8_wave_marches_at_its_slowest_speed, test_br8_detour_goes_uncapped_and_the_return_is_capped, test_bot_line_shows_each_field, test_bot_line_after_launch_counts_exactly, test_bot_line_late_and_gone, test_bot_line_leaves_state_and_memory, test_bot_line_counts_ready_against_guarded_target, test_fight_back_detour_turns_on_a_shooter_after_the_switch_cap, test_fight_back_second_shooter_within_the_cap_keeps_the_target, test_fight_back_shooter_beats_a_nearer_enemy_that_cannot_reach, test_fight_back_shooter_in_fog_is_never_named, test_fight_back_attacker_beats_a_better_scored_enemy_that_is_not_targeting_the_wave, test_fight_back_defence_beats_a_unit_among_attackers, test_fight_back_remembered_hub_is_never_named, test_fight_back_at_the_cap_an_attacker_beats_a_better_scored_armed_enemy, test_fight_back_an_attacker_beyond_detour_reach_is_never_named, test_fight_back_picking_the_objective_again_is_not_a_switch, test_fight_back_the_cap_holds_after_a_calm_detour_ended, test_let_go_chaser_out_of_reach_stops_while_a_longer_range_unit_keeps_firing, test_let_go_without_a_gun_over_the_target_the_chase_goes_on, test_let_go_a_gun_over_the_target_that_shoots_the_chasers_does_not_count, test_let_go_defender_stops_where_the_intruder_walks_past_a_tunnel_hub, test_let_go_a_target_that_holds_still_under_its_hub_is_fought, test_let_go_an_unfinished_hub_covers_nothing, test_let_go_a_third_players_hub_covers_nothing, test_let_go_the_decision_after_returns_the_whole_wave_to_its_objective, test_let_go_target_is_not_taken_again_inside_the_let_go_window, test_let_go_recalled_defenders_do_not_hold_back_the_wave, test_let_go_defender_follows_an_intruder_that_walks_past_nothing, test_let_go_a_remembered_hub_does_not_cover_the_intruder, test_leash_defenders_walk_home_once_the_intruder_is_beyond_the_defence_radius, test_leash_a_wave_that_falls_due_during_the_chase_gets_the_walked_home_units, test_leash_a_target_pacing_across_the_defence_line_is_killed_and_the_wave_leaves, test_leash_a_chaser_whose_target_left_its_sight_walks_home, test_mix_anti_infantry_kinds_come_from_the_weapon_data, test_mix_wave_takes_anti_infantry_first_while_infantry_is_over_half, test_mix_memory_lasts_5400_ticks_after_the_last_sighting, test_mix_foes_that_walk_into_fog_keep_counting, test_mix_foes_that_are_gone_from_a_spot_in_view_are_dropped_at_the_next_decision, test_mix_waits_for_an_army_worth_four_mean_units, test_mix_unseen_infantry_is_not_counted, test_mix_infantry_share_is_by_cost_and_must_pass_half, test_mix_builders_and_collectors_are_no_army, test_mix_two_of_three_buys_are_anti_infantry_and_the_heavy_keeps_its_turn, test_mix_turns_are_counted_per_building, test_mix_wave_zero_keeps_cost_order_and_later_waves_go_anti_infantry_first, test_mix_a_joiner_takes_anti_infantry_first_after_wave_zero, test_mix_a_buy_that_fails_for_credits_does_not_advance_the_turn, test_mix_enemy_passengers_are_no_army, test_sapper_is_the_frc_barracks_third_kind_and_comes_in_turn, test_sapper_is_bought_only_while_an_enemy_vehicle_is_remembered, test_sapper_comes_at_most_every_third_buy_and_catches_nothing_up, test_sapper_rides_a_wave_but_stays_out_of_its_size_and_the_means, test_sapper_stays_out_of_the_teammates_ready_value, test_sapper_goes_at_every_vehicle_and_the_buildings_it_can_wreck, test_sapper_pay_is_what_the_blast_kills, test_sapper_does_not_count_its_own_side_in_the_blast, test_sapper_skips_a_lone_soldier_and_a_rebuild_hole, test_sapper_is_never_sent_at_a_rebuild_hole_even_beside_soldiers, test_sapper_pay_rule_is_at_twice_its_cost, test_sapper_target_must_be_a_vehicle_or_a_building, test_sapper_counts_the_blast_from_its_firing_position, test_sapper_goes_where_the_blast_pays_most, test_sapper_targets_only_within_a_wave_or_the_defence_radius, test_sapper_never_chooses_a_target_it_cannot_see, test_sapper_is_not_sent_to_defend, test_sapper_is_not_recalled_from_a_target_that_walks_off_under_a_tower, test_sapper_one_per_target_counting_those_on_their_way, test_sapper_on_its_way_is_not_ordered_again, test_sapper_is_walked_back_when_its_target_leaves_the_strike_area, test_sapper_left_in_the_field_walks_back_to_the_rally, test_a_sapper_idle_at_the_rally_joins_the_wave_that_launches_as_a_rider, test_a_sapper_not_at_the_rally_does_not_join, test_a_rider_receives_none_of_the_waves_orders_not_even_a_detour, test_a_rider_strikes_a_paying_vehicle_near_its_wave_and_never_a_lone_soldier, test_a_rider_whose_target_leaves_the_strike_area_follows_its_wave_again, test_a_rider_is_released_and_walks_back_when_its_wave_ends, test_a_rider_is_ordered_again_only_when_the_wave_has_moved_over_two_cells, test_a_sapper_trained_after_the_launch_stays_out_of_a_far_wave_but_defends_home, test_a_stopped_wave_member_is_not_taken_to_defend_home, test_fight_back_an_unfinished_defence_is_never_a_detour, test_let_go_a_search_wave_regroups_the_chasers_that_kept_firing, test_leash_a_defender_walking_home_is_sent_at_an_enemy_that_follows_inside_the_defence_radius, test_leash_a_defender_recalled_this_decision_walks_before_it_is_sent_again]

func _world() -> RefCounted:
	var sim = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000)
	sim.add_player(SEAT, 0)
	sim.spawn(SEAT, Vector2(46.5, 28.5), "usa_builder")
	Economy.add_completed(sim, SEAT, "usa_command_center", Vector2i(40, 26))
	Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	return Economy.reveal(sim)

func _ready(sim: RefCounted, kind: String, count: int) -> Array:
	return _around(sim, SEAT, RALLY, kind, count)

static func _around(sim: RefCounted, seat: int, centre: Vector2, kind: String, count: int) -> Array:
	var ids: Array = []
	for i in range(63):
		if ids.size() == count: break
		var id: int = sim.spawn(seat, centre + Vector2(i % 9 - 4, floori(i / 9.0) - 4), kind)
		if id >= 0: ids.append(id)
	return ids

static func stock(sim: RefCounted, seat: int, kind: String, count: int) -> Array:
	return _around(sim, seat, Vector2(MapData.start_cell(sim.map_data(), seat)) + Vector2(0.5, 0.5), kind, count)

# Seats are [seat, team] or [seat, team, faction]; every seat starts with its headquarters and no credits.
static func arena(map_path: String, seats: Array) -> RefCounted:
	var rows: Array[Dictionary] = []
	var ids: Array[int] = []
	for entry: Array in seats:
		rows.append({"seat": entry[0], "team": entry[1], "controller": "human", "faction": entry[2] if entry.size() > 2 else "usa", "credits": 0})
		ids.append(entry[0])
	var sim: RefCounted = MapData.create(MapData.load(map_path), rows)
	sim.start_match(ids)
	return Economy.reveal(sim)

func _crown() -> RefCounted:
	var sim: RefCounted = arena(CROWN, [[1, 1], [2, 1], [A, 2], [B, 2]])
	Economy.add_completed(sim, 1, "usa_barracks", Vector2i(20, 18))
	Economy.add_completed(sim, 2, "usa_barracks", Vector2i(94, 18))
	return sim

func _log() -> Dictionary:
	return {"seen": {}, "launches": []}

# A launch is an attack order that names a unit no earlier order named; launched units are removed so they never fight.
func _play(sim: RefCounted, rec: Dictionary, until: int, attack_tick: int = Skirmish.FIRST_WAVE_TICK) -> void:
	while sim.tick() < until:
		Skirmish.issue_opponent(sim, SEAT, attack_tick)
		var gone: Array = []
		if Skirmish.decides(sim.tick(), SEAT):
			for command in sim.snapshot().pending_commands:
				var fresh: Array = command.entity_ids.filter(func(id: int) -> bool: return not rec.seen.has(id)) if command.player == SEAT and command.type == "attack" else []
				if fresh.is_empty(): continue
				var ids: Array = command.entity_ids.duplicate()
				ids.sort()
				rec.launches.append({"tick": sim.tick(), "ids": ids})
				for id in ids: rec.seen[id] = true
				gone.append_array(ids)
		sim.step()
		for id in gone: sim.remove_object(id)

func _memory(sim: RefCounted) -> Dictionary:
	return Skirmish.team_memory(sim, SEAT)

func _first_decision_from(tick: int, seat: int = SEAT) -> int:
	return Skirmish.next_decision(tick - 1, seat)

func _attacking(sim: RefCounted, ids: Array) -> Array:
	var found: Array = []
	for unit in sim.snapshot().entities:
		if ids.has(unit.id) and unit.combat.mode == "attack": found.append(unit.id)
	return found

func _moving(sim: RefCounted) -> bool:
	return sim.snapshot().pending_commands.any(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "move")

func _collectors_after(faction: String, kind: String, ticks: int) -> int:
	var sim: RefCounted = Skirmish.create(true, "ai", {1: "usa", 2: faction})
	for tick in range(ticks):
		Skirmish.issue_opponent(sim, 2)
		sim.step()
	return sim.snapshot().entities.filter(func(u: Dictionary) -> bool: return u.owner == 2 and u.kind == kind).size()

func test_bot_collector_quota_per_supply_centre(runner) -> bool:
	runner.check(Registry.faction("usa").bot_collectors_per_supply_center == 3 and Registry.faction("china").bot_collectors_per_supply_center == 4 and Registry.faction("frc").bot_collectors_per_supply_center == 6, "BR1 quota per supply centre is USA 3, China 4, FRC 6")
	var usa: int = _collectors_after("usa", "usa_collector", 5400)
	runner.check(usa == 3, "BR1 a USA bot with one supply centre runs three collectors, got %d" % usa)
	var china: int = _collectors_after("china", "china_collector", 5400)
	runner.check(china == 4, "BR1 a China bot with one supply centre runs four collectors, got %d" % china)
	return true

func test_bot_seat_idle_unit_ignores_enemy_beyond_reach(runner) -> bool:
	var sim: RefCounted = Skirmish.create(true)
	var seat: Dictionary = sim.snapshot().players[1]
	runner.check(seat.controller == "human", "UR1 the default second seat runs human unit rules, got %s" % seat.controller)
	var guard: int = sim.spawn(2, Vector2(20.5, 10.5), "usa_rifle_infantry")
	var prey: int = sim.spawn(1, Vector2(25.5, 10.5), "usa_builder")
	runner.check(guard >= 0 and prey >= 0, "UR1 both units spawn")
	sim.step()
	var unit: Dictionary = sim.snapshot().entities.filter(func(entity: Dictionary) -> bool: return entity.id == guard)[0]
	runner.check(unit.combat.target_id == null, "UR1 an idle guard of the bot seat ignores an enemy 5 cells away, beyond its weapon reach, got target %s" % [unit.combat.target_id])
	var near_sim: RefCounted = Skirmish.create(true)
	var near_guard: int = near_sim.spawn(2, Vector2(20.5, 10.5), "usa_rifle_infantry")
	var near_prey: int = near_sim.spawn(1, Vector2(23.5, 10.5), "usa_builder")
	near_sim.step()
	var near_unit: Dictionary = near_sim.snapshot().entities.filter(func(entity: Dictionary) -> bool: return entity.id == near_guard)[0]
	runner.check(near_unit.combat.target_id == near_prey, "UR1 an idle guard of the bot seat takes an enemy 3 cells away, inside its weapon reach, got target %s" % [near_unit.combat.target_id])
	return true

func test_no_enemy_building_attack_before_first_wave(runner) -> bool:
	var sim = _world()
	_ready(sim, "usa_tank", 5)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.FIRST_WAVE_TICK)
	runner.check(rec.launches.is_empty(), "BR2 no attack order before tick %d, got %s" % [Skirmish.FIRST_WAVE_TICK, rec.launches])
	_play(sim, rec, Skirmish.FIRST_WAVE_TICK + Skirmish.DECISION_TICKS)
	runner.check(rec.launches.size() == 1 and rec.launches[0].tick == _first_decision_from(Skirmish.FIRST_WAVE_TICK), "BR2 wave 0 leaves at the first decision from FIRST_WAVE_TICK once the ready cost reaches the target, got %s" % [rec.launches.map(func(row: Dictionary) -> int: return row.tick)])
	return true

func test_wave_gaps_90_then_60(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	_ready(sim, "usa_tank", 20)
	var restocked: int = 0
	while rec.launches.size() < 5 and sim.tick() < 20000:
		_play(sim, rec, sim.tick() + Skirmish.DECISION_TICKS)
		if rec.launches.size() > restocked:
			restocked = rec.launches.size()
			_ready(sim, "usa_tank", rec.launches[-1].ids.size())
	var ticks: Array = rec.launches.map(func(row: Dictionary) -> int: return row.tick)
	var gaps: Array = []
	for i in range(1, ticks.size()): gaps.append(ticks[i] - ticks[i - 1])
	runner.check(ticks.size() == 5 and ticks[0] == _first_decision_from(Skirmish.FIRST_WAVE_TICK), "BR2 five waves left, the first at the first decision from FIRST_WAVE_TICK, got %s" % [ticks])
	runner.check(gaps == [2700, 2700, 1800, 1800], "BR2 waves 0 and 1 are followed by 2700 ticks, later waves by 1800, got %s" % [gaps])
	return true

func test_wave_leaves_when_ready_cost_reaches_target(runner) -> bool:
	var sim = _world()
	_ready(sim, "usa_tank", 4)
	var rec: Dictionary = _log()
	_play(sim, rec, 300, 0)
	runner.check(rec.launches.is_empty(), "BR3 four tanks (3600) stay below the 4248 target")
	_ready(sim, "usa_tank", 1)
	_play(sim, rec, 600, 0)
	runner.check(rec.launches.size() == 1 and rec.launches[0].tick == _first_decision_from(300) and rec.launches[0].ids.size() == 5, "BR3 the wave leaves at the next decision once a fifth tank lifts the ready cost to 4500, got %s" % [rec.launches])
	return true

func test_wave_size_counts_unit_cost_not_count(runner) -> bool:
	var rifles = _world()
	_ready(rifles, "usa_rifle_infantry", 18)
	var rifle_log: Dictionary = _log()
	_play(rifles, rifle_log, Skirmish.WAVE_WAIT - Skirmish.DECISION_TICKS, 0)
	runner.check(rifle_log.launches.is_empty(), "BR3 eighteen riflemen (4050) stay below the 4248 target")
	var tanks = _world()
	_ready(tanks, "usa_tank", 5)
	var tank_log: Dictionary = _log()
	_play(tanks, tank_log, Skirmish.DECISION_TICKS, 0)
	runner.check(tank_log.launches.size() == 1, "BR3 five tanks (4500) reach the target at the first decision")
	var short = _world()
	_ready(short, "china_rifle_infantry", 28)
	var short_log: Dictionary = _log()
	_play(short, short_log, Skirmish.WAVE_WAIT - Skirmish.DECISION_TICKS, 0)
	runner.check(short_log.launches.is_empty(), "BR3 twenty-eight Militia count 150 each (4200), below 4248")
	var full = _world()
	_ready(full, "china_rifle_infantry", 29)
	var full_log: Dictionary = _log()
	_play(full, full_log, Skirmish.DECISION_TICKS, 0)
	runner.check(full_log.launches.size() == 1, "BR3 twenty-nine Militia (4350) reach the target")
	return true

func test_unit_cost_is_build_list_mean(runner) -> bool:
	runner.check(Skirmish.faction_unit_cost("usa") == 531 and Skirmish.faction_unit_cost("china") == 512 and Skirmish.faction_unit_cost("frc") == 387, "BR3 unit cost is USA 531, China 512, FRC 387, got %d, %d, %d" % [Skirmish.faction_unit_cost("usa"), Skirmish.faction_unit_cost("china"), Skirmish.faction_unit_cost("frc")])
	for faction: String in ["usa", "china", "frc"]:
		var kinds: Array = []
		for producer: String in Registry.faction(faction).units_for:
			if not Registry.faction(faction).bot_after_first_wave.has(producer): kinds.append_array(Registry.faction(faction).units_for[producer].filter(func(kind: String) -> bool: return kind != "frc_suicide_infantry"))
		var sum: int = 0
		for kind: String in kinds: sum += floori(Registry.kind(kind).cost / float(Registry.kind(kind).get("quantity", 1)))
		runner.check(Skirmish.faction_unit_cost(faction) == floori(sum / float(kinds.size())) and not kinds.has(faction + "_heavy_tank"), "BR3 %s unit cost is the integer mean over its units_for kinds, leaving out the buildings that wait for wave 0 (the heavy) and the Sapper" % faction)
	runner.check(Skirmish.unit_cost("china_rifle_infantry") == 150 and Skirmish.unit_cost("usa_tank") == 900, "BR3 a Militia order of two costs 150 per unit, a tank 900")
	return true

func test_wave_take_alternates_vehicles_and_infantry(runner) -> bool:
	var sim = _world()
	var rifles: Array = _ready(sim, "usa_rifle_infantry", 5)
	var tanks: Array = _ready(sim, "usa_tank", 6)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.DECISION_TICKS, 0)
	var expected: Array = tanks.slice(0, 4) + rifles.slice(0, 3)
	expected.sort()
	runner.check(rec.launches.size() == 1 and rec.launches[0].ids == expected, "BR3 the take alternates vehicle and infantry, most expensive and lowest id first within each: tank, rifleman, tank, rifleman, tank, rifleman, tank (4275 first reaches 4248), got %s, expected %s" % [rec.launches, expected])
	return true

func test_wave_take_goes_on_with_the_other_kind_when_one_runs_out(runner) -> bool:
	var sim = _world()
	var rifles: Array = _ready(sim, "usa_rifle_infantry", 2)
	var tanks: Array = _ready(sim, "usa_tank", 6)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.DECISION_TICKS, 0)
	var expected: Array = tanks.slice(0, 5) + rifles
	expected.sort()
	runner.check(rec.launches.size() == 1 and rec.launches[0].ids == expected, "BR3 once the infantry runs out the take goes on with vehicles: tank, rifleman, tank, rifleman, tank, tank, tank (4950 first reaches 4248), got %s, expected %s" % [rec.launches, expected])
	return true

func test_wave_stops_at_exact_target(runner) -> bool:
	var row: Dictionary = Registry.kind("usa_tank").duplicate(true)
	row.cost = 531
	Registry.add_test_kind("test_exact_unit", row)
	var sim = _world()
	var units: Array = _ready(sim, "test_exact_unit", 9)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.DECISION_TICKS, 0)
	var exact = _world()
	_ready(exact, "test_exact_unit", 8)
	var exact_rec: Dictionary = _log()
	_play(exact, exact_rec, Skirmish.DECISION_TICKS, 0)
	Registry.clear_test_kinds()
	runner.check(rec.launches.size() == 1 and rec.launches[0].ids == units.slice(0, 8), "BR3 the wave stops at the unit that first reaches the 4248 target, the ninth stays, got %s" % [rec.launches])
	runner.check(exact_rec.launches.size() == 1, "BR3 ready units worth exactly the target leave at once")
	return true

func test_wave_capped_by_cost_rest_guards_home(runner) -> bool:
	var sim = _world()
	var tanks: Array = _ready(sim, "usa_tank", 10)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 1 and rec.launches[0].ids == tanks.slice(0, 5), "BR3 five tanks (4500) first reach 4248, got %s" % [rec.launches])
	runner.check(_attacking(sim, tanks.slice(5)).is_empty(), "BR3 the other five tanks guard home")
	_ready(sim, "usa_tank", 3)
	var due: int = _memory(sim).get("due", Skirmish.FIRST_WAVE_TICK)
	_play(sim, rec, due + Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 2 and rec.launches[1].tick == due and tanks.slice(5).all(func(id: int) -> bool: return rec.launches[1].ids.has(id)), "BR3 the five home tanks leave with wave 1 (6372), got %s" % [rec.launches])
	return true

func test_wave_zero_takes_at_most_16(runner) -> bool:
	var sim = _world()
	var rifles: Array = _ready(sim, "usa_rifle_infantry", 30)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 1 and rec.launches[0].ids == rifles.slice(0, 16), "BR3 wave 0 takes 16 riflemen although 19 would reach the target, got %d" % [rec.launches[0].ids.size() if not rec.launches.is_empty() else -1])
	_ready(sim, "usa_rifle_infantry", 30)
	_play(sim, rec, rec.launches[0].tick + 2700 + Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 2 and rec.launches[1].ids.size() == 29, "BR3 wave 1 has no unit cap: 29 riflemen reach 6372, got %s" % [rec.launches.map(func(row: Dictionary) -> int: return row.ids.size())])
	return true

func test_wave_leaves_at_wait_cap(runner) -> bool:
	var sim = _world()
	var rifles: Array = _ready(sim, "usa_rifle_infantry", 7)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.WAVE_WAIT, 0)
	runner.check(rec.launches.is_empty(), "BR3 seven riflemen (1575) wait while the target is unmet")
	_play(sim, rec, Skirmish.WAVE_WAIT + Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 1 and rec.launches[0].tick == _first_decision_from(Skirmish.WAVE_WAIT) and rec.launches[0].ids == rifles, "BR3 at 1800 ticks after due the wave leaves with what is ready, got %s" % [rec.launches])
	return true

func test_nothing_ready_at_wait_cap_leaves_with_first_ready(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	_play(sim, rec, 2500, 0)
	var rifle: Array = _ready(sim, "usa_rifle_infantry", 1)
	_play(sim, rec, 2600, 0)
	runner.check(rec.launches.size() == 1 and rec.launches[0].tick == _first_decision_from(2500) and rec.launches[0].ids == rifle, "BR2 with nothing ready at the cap the first ready unit leaves at the next decision, got %s" % [rec.launches])
	return true

func test_late_arrival_waits_for_next_wave(runner) -> bool:
	var sim = _world()
	_ready(sim, "usa_tank", 5)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.DECISION_TICKS, 0)
	var late: Array = _ready(sim, "usa_tank", 1)
	var due: int = _memory(sim).get("due", Skirmish.FIRST_WAVE_TICK)
	_play(sim, rec, due - Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 1 and _attacking(sim, late).is_empty(), "BR2 a unit that arrives after wave 0 left waits for the next wave")
	_ready(sim, "usa_tank", 7)
	_play(sim, rec, due + Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 2 and rec.launches[1].tick == due and rec.launches[1].ids.has(late[0]), "BR2 the late unit leaves with wave 1 at its due tick, got %s" % [rec.launches])
	return true

func test_wave_targets_grow_then_hold_at_32(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var sizes: Array = []
	for wave in range(8):
		var target: int = Skirmish.WAVE_SIZES[mini(wave, Skirmish.WAVE_SIZES.size() - 1)] * 531
		var below: int = ceili(target / 900.0) - 1
		_ready(sim, "usa_tank", below)
		var due: int = _memory(sim).get("due", Skirmish.FIRST_WAVE_TICK)
		_play(sim, rec, due + 60)
		runner.check(rec.launches.size() == wave, "BR3 wave %d does not leave with %d tanks (%d), target %d" % [wave, below, below * 900, target])
		_ready(sim, "usa_tank", 1)
		_play(sim, rec, due + 2 * Skirmish.DECISION_TICKS + 60)
		sizes.append(rec.launches[-1].ids.size() if rec.launches.size() > wave else -1)
	runner.check(sizes == [5, 8, 10, 12, 15, 17, 19, 19], "BR3 wave sizes grow 8, 12, 16, 20, 24, 28, 32 then hold at 32 (tanks), got %s" % [sizes])
	return true

func test_attack_tick_gates_gather(runner) -> bool:
	var sim = _world()
	var stray: int = sim.spawn(SEAT, Vector2(30.5, 10.5), "usa_tank")
	_ready(sim, "usa_tank", 5)
	var rec: Dictionary = _log()
	var moved_early: bool = false
	while sim.tick() < 3000:
		Skirmish.issue_opponent(sim, SEAT, 3000)
		moved_early = moved_early or (Skirmish.decides(sim.tick(), SEAT) and _moving(sim))
		sim.step()
	runner.check(not moved_early and rec.launches.is_empty(), "BR2 a caller's attack tick of 3000 holds back rally moves and waves until then")
	_play(sim, rec, 3100, 3000)
	runner.check(rec.launches.size() == 1 and rec.launches[0].tick == _first_decision_from(3000) and not rec.launches[0].ids.has(stray), "BR2 the first wave leaves at the first decision from the caller's tick with the units already at the rally, got %s" % [rec.launches])
	return true

func test_released_by_timer_size_wait_cap(runner) -> bool:
	var timer = _world()
	_ready(timer, "usa_tank", 5)
	_play(timer, _log(), 100, 0)
	runner.check(_memory(timer).get("released_by", "") == "timer", "BR4 target met at the first decision from due is released by timer, got %s" % [_memory(timer).get("released_by", "")])
	var size = _world()
	_ready(size, "usa_tank", 3)
	var size_log: Dictionary = _log()
	_play(size, size_log, 300, 0)
	_ready(size, "usa_tank", 2)
	_play(size, size_log, 400, 0)
	runner.check(_memory(size).get("released_by", "") == "size", "BR4 target met later, before the wait cap, is released by size, got %s" % [_memory(size).get("released_by", "")])
	var capped = _world()
	_ready(capped, "usa_tank", 2)
	_play(capped, _log(), Skirmish.WAVE_WAIT + 100, 0)
	runner.check(_memory(capped).get("released_by", "") == "wait_cap", "BR4 a wave left short at the wait cap is released by wait_cap, got %s" % [_memory(capped).get("released_by", "")])
	return true

func test_bot_without_building_launches_no_wave(runner) -> bool:
	var sim = _world()
	_ready(sim, "usa_tank", 5)
	for building in sim.snapshot().buildings:
		if building.owner == SEAT: sim.remove_object(building.id)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.WAVE_WAIT + 100, 0)
	runner.check(rec.launches.is_empty(), "BR4 a seat with no victory building is not a live bot and launches no wave")
	return true

# Every attack order a bot sends on its decision tick; a launch is one that names a unit no earlier order named.
func _team_play(sim: RefCounted, rec: Dictionary, until: int, seats: Array[int], attack_tick: int = DUE, remove: bool = true) -> void:
	if not rec.has("orders"): rec.orders = []
	while sim.tick() < until:
		Skirmish.issue_opponents(sim, seats, attack_tick)
		var gone: Array = []
		for command in sim.snapshot().pending_commands:
			if command.type != "attack" or not seats.has(command.player) or not Skirmish.decides(sim.tick(), command.player): continue
			var ids: Array = command.entity_ids.duplicate()
			ids.sort()
			var order := {"tick": sim.tick(), "player": command.player, "target": command.target_id, "ids": ids, "group": command.get("group_speed", false)}
			rec.orders.append(order)
			if ids.all(func(id: int) -> bool: return rec.seen.has(id)): continue
			for id in ids: rec.seen[id] = true
			rec.launches.append(order)
			gone.append_array(ids)
		sim.step()
		if remove:
			for id in gone: sim.remove_object(id)

func _both(sim: RefCounted, rec: Dictionary, until: int, remove: bool = true) -> void:
	_team_play(sim, rec, until, [A, B], DUE, remove)

func _owner_of(sim: RefCounted, building: Variant) -> int:
	for entry in sim.snapshot().buildings:
		if entry.id == building: return entry.owner
	return -1

func _of(rec: Dictionary, player: int) -> Array:
	return rec.launches.filter(func(row: Dictionary) -> bool: return row.player == player)

func test_team_bots_leave_within_one_round(runner) -> bool:
	var sim = _crown()
	var four: Array = stock(sim, A, "usa_tank", 4)
	var six: Array = stock(sim, B, "usa_tank", 6)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 2 * Skirmish.DECISION_TICKS)
	var first: int = _first_decision_from(DUE, A)
	var ticks: Array = rec.launches.map(func(row: Dictionary) -> int: return row.tick)
	runner.check(rec.launches.size() == 2 and ticks.all(func(tick: int) -> bool: return tick >= first and tick < first + Skirmish.DECISION_TICKS), "BR4 both bots leave inside one round from the first decision after due although seat 3 alone is below the share, got %s" % [rec.launches.map(func(row: Dictionary) -> String: return "%d:%d" % [row.player, row.tick])])
	runner.check(four.size() == 4 and six.size() == 6 and _of(rec, A).size() == 1 and _of(rec, B).size() == 1, "BR4 each bot sends one order, got %d and %d" % [_of(rec, A).size(), _of(rec, B).size()])
	return true

func test_team_wave_takes_from_every_live_bot(runner) -> bool:
	var sim = _crown()
	var few: Array = stock(sim, A, "usa_tank", 3)
	var many: Array = stock(sim, B, "usa_tank", 8)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 2 * Skirmish.DECISION_TICKS)
	runner.check(_of(rec, A).size() == 1 and _of(rec, A)[0].ids == few, "BR4 the launching bot sends all three of its tanks, got %s" % [_of(rec, A)])
	runner.check(_of(rec, B).size() == 1 and _of(rec, B)[0].ids == many.slice(0, 7), "BR4 the joiner takes up to what is left of the target (8496 less 2700): seven tanks, not its half share of five, got %s" % [_of(rec, B)])
	var rich = _crown()
	var a_tanks: Array = stock(rich, A, "usa_tank", 12)
	var b_tanks: Array = stock(rich, B, "usa_tank", 12)
	var rich_rec: Dictionary = _log()
	_both(rich, rich_rec, DUE + 2 * Skirmish.DECISION_TICKS)
	runner.check(_of(rich_rec, A).size() == 1 and _of(rich_rec, A)[0].ids == a_tanks.slice(0, 5) and _of(rich_rec, B).size() == 1 and _of(rich_rec, B)[0].ids == b_tanks.slice(0, 5), "BR4 two bots that each hold more than half the target send five tanks each, got %s" % [rich_rec.launches])
	return true

func test_team_target_sums_cost_of_live_bots(runner) -> bool:
	var sim: RefCounted = arena(CROWN, [[1, 1], [2, 1], [A, 2, "usa"], [B, 2, "china"]])
	stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 4)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 100)
	runner.check(rec.launches.is_empty(), "BR3 nine tanks (8100) stay below the team target 8 x 2 x 521 = 8336, got %s" % [rec.launches])
	stock(sim, B, "usa_tank", 1)
	_both(sim, rec, DUE + 200)
	var total: int = 0
	for row in rec.launches: total += row.ids.size()
	runner.check(rec.launches.size() == 2 and total == 10 and rec.launches[0].tick >= DUE + 100, "BR3 the tenth tank (9000) releases the team wave, got %s" % [rec.launches])
	return true

func test_teammate_without_first_decision_not_counted(runner) -> bool:
	var sim = _crown()
	var lead: Array = stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 12)
	var rec: Dictionary = _log()
	_team_play(sim, rec, DUE + 100, [A])
	runner.check(rec.launches.size() == 1 and rec.launches[0].ids == lead, "BR4 a seat that has not decided is not live: seat 3 alone meets a target of 4248, got %s" % [rec.launches])
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(objective != null and objective == rec.launches[0].target, "BR5 the launch wrote the team objective %s" % [objective])
	_both(sim, rec, DUE + 200)
	runner.check(_of(rec, B).is_empty(), "BR4 the late seat is no joiner of a wave already formed, got %s" % [_of(rec, B)])
	return true

func test_team_waves_share_objective(runner) -> bool:
	var sim = _crown()
	stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 100)
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(rec.launches.size() == 2 and rec.launches[0].target == rec.launches[1].target and rec.launches[0].target == objective, "BR5 both waves target the one team objective, got %s, objective %s" % [rec.launches.map(func(row: Dictionary) -> Variant: return row.target), objective])
	runner.check(_owner_of(sim, objective) == 1, "BR5 the objective is a building of the lowest-id enemy when none was attacked, got owner %d" % _owner_of(sim, objective))
	return true

func test_defeated_enemy_with_defence_is_no_victim(runner) -> bool:
	var sim = _crown()
	var origin := Vector2i(-1, -1)
	for entry in sim.snapshot().buildings:
		if entry.owner != 1: continue
		if entry.kind == "usa_command_center": origin = Vector2i(entry.origin[0], entry.origin[1])
		sim.remove_object(entry.id)
	var battery: int = Economy.add_completed(sim, 1, "usa_defence", origin)
	stock(sim, A, "usa_tank", 5)
	var rec: Dictionary = _log()
	_team_play(sim, rec, DUE + 100, [A])
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(battery >= 0 and rec.launches.size() == 1 and _owner_of(sim, objective) == 2, "BR5 a player left with only a defence is not live; the wave goes to live player 2, got objective %s owner %d" % [objective, _owner_of(sim, objective)])
	return true

func test_team_waves_alternate_human_target(runner) -> bool:
	var sim = _crown()
	var rec: Dictionary = _log()
	var owners: Array = []
	for wave in range(3):
		stock(sim, A, "usa_tank", 10)
		stock(sim, B, "usa_tank", 10)
		_both(sim, rec, Skirmish.team_memory(sim, 2).get("due", DUE) + 2 * Skirmish.DECISION_TICKS)
		owners.append(_owner_of(sim, Skirmish.team_memory(sim, 2).objective))
	runner.check(owners == [1, 2, 1], "BR5 waves go to the enemy attacked least recently: 1, 2, 1, got %s" % [owners])
	return true

func test_three_enemies_least_recent_first(runner) -> bool:
	var sim: RefCounted = arena(ASHFALL, [[1, 1], [2, 1], [8, 1], [4, 2], [5, 3], [6, 4]])
	var rec: Dictionary = _log()
	var owners: Array = []
	for wave in range(4):
		for seat in [1, 2, 8]: stock(sim, seat, "usa_tank", 10)
		var due: int = Skirmish.team_memory(sim, 1).get("due", DUE)
		_team_play(sim, rec, due + 3 * Skirmish.DECISION_TICKS + 10, [1, 2, 8])
		owners.append(_owner_of(sim, Skirmish.team_memory(sim, 1).objective))
	runner.check(owners == [4, 5, 6, 4], "BR5 three enemy players are attacked least recent first, ties lowest id: 4, 5, 6, 4, got %s" % [owners])
	return true

func test_objective_repicked_once_for_team(runner) -> bool:
	var sim = _crown()
	stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	_both(sim, rec, _first_decision_from(DUE, A) + 1, false)
	var old: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(old != null and rec.launches.size() == 1, "BR5 seat 3 formed the wave and wrote the objective, got %s, %s" % [old, rec.launches])
	if old != null: sim.remove_object(old)
	_both(sim, rec, DUE + 100, false)
	var fresh: Variant = Skirmish.team_memory(sim, 2).objective
	var later: Array = rec.orders.filter(func(row: Dictionary) -> bool: return row.tick > _first_decision_from(DUE, A))
	runner.check(fresh != null and fresh != old and later.size() >= 2 and later.all(func(row: Dictionary) -> bool: return row.target == fresh), "BR5 the first bot to notice stores one new objective and every wave follows it, got %s, objective %s" % [later.map(func(row: Dictionary) -> Variant: return row.target), fresh])
	return true

func test_detouring_wave_returns_to_team_objective(runner) -> bool:
	var sim = _crown()
	stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 100, false)
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	var at: int = Skirmish.next_decision(sim.tick(), A)
	_both(sim, rec, at, false)
	var lead: Dictionary = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.owner == A and unit.kind == "usa_tank")[0]
	var intruder: int = -1
	for step in [Vector2(0, -3), Vector2(0, 3), Vector2(-3, 0), Vector2(3, 0)]:
		if intruder < 0: intruder = sim.spawn(1, Vector2(lead.position[0], lead.position[1]) + step, "usa_rifle_infantry")
	_both(sim, rec, at + Skirmish.DECISION_TICKS + 1, false)
	var detour: Array = rec.orders.filter(func(row: Dictionary) -> bool: return row.tick == at + Skirmish.DECISION_TICKS and row.player == A)
	runner.check(intruder >= 0 and detour.size() == 1 and detour[0].target == intruder, "BR5 a wave whose unit the intruder hurt turns on it, got %s" % [detour])
	runner.check(Skirmish.team_memory(sim, 2).objective == objective, "BR5 the detour never writes the team objective")
	sim.remove_object(intruder)
	_both(sim, rec, at + 2 * Skirmish.DECISION_TICKS + 1, false)
	var back: Array = rec.orders.filter(func(row: Dictionary) -> bool: return row.tick == at + 2 * Skirmish.DECISION_TICKS and row.player == A)
	runner.check(back.size() == 1 and back[0].target == objective, "BR5 when the unit is gone the wave returns to the team objective, got %s, objective %s" % [back, objective])
	return true

func test_lone_bot_is_team_of_one(runner) -> bool:
	var sim = _world()
	_ready(sim, "usa_tank", 5)
	var rec: Dictionary = _log()
	_play(sim, rec, 100, 0)
	var memory: Dictionary = _memory(sim)
	runner.check(rec.launches.size() == 1 and memory.joiners == [] and memory.left_cost == 0, "BR4 a lone bot launches by itself and leaves no joiner, got %s" % [memory])
	runner.check(memory.objective != null and _owner_of(sim, memory.objective) == 1 and memory.attacked_at.get(1, -1) == rec.launches[0].tick, "BR5 a lone bot writes its objective and the attacked tick of that enemy, got %s" % [memory])
	return true

func test_dead_teammate_does_not_hold_clock(runner) -> bool:
	var sim = _crown()
	for entry in sim.snapshot().buildings:
		if entry.owner == B and entry.kind == "usa_command_center": sim.remove_object(entry.id)
	var lone: Array = stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 12)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 100)
	runner.check(rec.launches.size() == 1 and rec.launches[0].player == A and rec.launches[0].ids == lone and rec.launches[0].tick == _first_decision_from(DUE, A), "BR4 a defeated teammate neither holds the clock nor raises the target: seat 3 leaves at the first decision with five tanks, got %s" % [rec.launches])
	runner.check(Skirmish.team_memory(sim, 2).joiners == [] and Skirmish.team_memory(sim, 2).objective != null, "BR4 no joiner is waited for, got %s" % [Skirmish.team_memory(sim, 2)])
	return true

func test_last_live_joiner_takes_up_to_left(runner) -> bool:
	var sim: RefCounted = arena(ASHFALL, [[1, 1], [2, 1], [8, 1], [4, 2]])
	stock(sim, 1, "usa_tank", 5)
	stock(sim, 2, "usa_tank", 5)
	var last: Array = stock(sim, 8, "usa_tank", 12)
	var rec: Dictionary = _log()
	var first: int = _first_decision_from(DUE, 1)
	_team_play(sim, rec, first + 1, [1, 2, 8])
	for entry in sim.snapshot().buildings:
		if entry.owner == 2 and entry.kind == "usa_command_center": sim.remove_object(entry.id)
	_team_play(sim, rec, DUE + 100, [1, 2, 8])
	var rows: Array = rec.launches.filter(func(row: Dictionary) -> bool: return row.player == 8)
	runner.check(rec.launches[0].player == 1 and rec.launches[0].tick == first and rows.size() == 1 and rows[0].ids == last.slice(0, 10), "BR4 seat 2 is defeated before it joins, so seat 8 is the last live joiner and takes up to the 8244 left: ten tanks, got %s" % [rec.launches.map(func(row: Dictionary) -> String: return "%d:%d:%d" % [row.player, row.tick, row.ids.size()])])
	return true

func test_rally_units_sent_to_defend_skip_the_join(runner) -> bool:
	var sim = _crown()
	stock(sim, A, "usa_tank", 4)
	var home: Array = stock(sim, B, "usa_tank", 6)
	var rec: Dictionary = _log()
	_both(sim, rec, _first_decision_from(DUE, A) + 1, false)
	var intruder: int = sim.spawn(1, Vector2(18.5, 79.5), "usa_rifle_infantry")
	_both(sim, rec, DUE + 100, false)
	var from_b: Array = rec.orders.filter(func(row: Dictionary) -> bool: return row.player == B)
	runner.check(intruder >= 0 and not from_b.is_empty() and from_b.all(func(row: Dictionary) -> bool: return row.target == intruder) and Skirmish.team_memory(sim, 2).joiners == [], "BR4 units that go to _defend at the join are skipped, the wave leaves short, got %s" % [from_b])
	runner.check(home.size() == 6 and Skirmish.team_memory(sim, 2).objective != null, "BR5 seat 3's launch still wrote the objective")
	return true

func test_team_forms_on_either_side_of_due(runner) -> bool:
	for due in [_first_decision_from(DUE, A), _first_decision_from(DUE, A) + 1]:
		var sim = _crown()
		stock(sim, A, "usa_tank", 5)
		stock(sim, B, "usa_tank", 5)
		var rec: Dictionary = _log()
		_team_play(sim, rec, due + 2 * Skirmish.DECISION_TICKS, [A, B], due)
		var ticks: Array = rec.launches.map(func(row: Dictionary) -> int: return row.tick)
		var forming: int = A if due == _first_decision_from(DUE, A) else B
		runner.check(rec.launches.size() == 2 and rec.launches[0].player == forming and ticks[1] - ticks[0] <= Skirmish.DECISION_TICKS - 1 and rec.launches[0].target == rec.launches[1].target, "BR4 due %d: seat %d forms, the other joins at its next decision with the same objective, got %s" % [due, forming, rec.launches])
	return true

func test_released_by_is_first_team_decision(runner) -> bool:
	var sim = _crown()
	stock(sim, A, "usa_tank", 5)
	var rec: Dictionary = _log()
	var due: int = _first_decision_from(DUE, A) - 3
	_team_play(sim, rec, _first_decision_from(DUE, A) + 1, [A, B], due)
	stock(sim, B, "usa_tank", 5)
	_team_play(sim, rec, due + 100, [A, B], due)
	runner.check(rec.launches.size() == 2 and Skirmish.team_memory(sim, 2).released_by == "size", "BR4 target met by seat 4 after seat 3 already decided past due is released by size, got %s" % [Skirmish.team_memory(sim, 2).released_by])
	var timer = _crown()
	stock(timer, A, "usa_tank", 5)
	stock(timer, B, "usa_tank", 5)
	_team_play(timer, _log(), DUE + 100, [A, B])
	runner.check(Skirmish.team_memory(timer, 2).released_by == "timer", "BR4 target met at the first team decision from due is released by timer, got %s" % [Skirmish.team_memory(timer, 2).released_by])
	return true

func _remove_headquarters(sim: RefCounted, seat: int) -> Vector2i:
	for entry in sim.snapshot().buildings:
		if entry.owner != seat or entry.kind != "usa_command_center": continue
		sim.remove_object(entry.id)
		return Vector2i(entry.origin[0], entry.origin[1])
	return Vector2i(-1, -1)

func test_dead_teammate_decision_keeps_released_by_timer(runner) -> bool:
	var sim = _crown()
	_remove_headquarters(sim, A)
	stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 2 * Skirmish.DECISION_TICKS)
	runner.check(_first_decision_from(DUE, A) < _first_decision_from(DUE, B) and rec.launches.size() == 1 and rec.launches[0].player == B and rec.launches[0].tick == _first_decision_from(DUE, B), "BR4 premise: defeated seat 3 decides past due before seat 4 forms at its first decision, got %s" % [rec.launches])
	runner.check(Skirmish.team_memory(sim, 2).released_by == "timer", "BR4 a defeated teammate's decision is no team decision: the wave met at the live seat's first decision from due is released by timer, got %s" % [Skirmish.team_memory(sim, 2).released_by])
	return true

func test_stale_joiner_does_not_join_the_old_wave(runner) -> bool:
	var sim = _crown()
	stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	var first: int = _first_decision_from(DUE, A)
	_both(sim, rec, first + 1)
	runner.check(rec.launches.size() == 1 and Skirmish.team_memory(sim, 2).joiners == [B], "BR4 premise: seat 3 formed the wave and seat 4 is its joiner, got %s" % [Skirmish.team_memory(sim, 2)])
	var origin: Vector2i = _remove_headquarters(sim, B)
	_both(sim, rec, _first_decision_from(first, B) + 1)
	Economy.add_completed(sim, B, "usa_command_center", origin)
	_both(sim, rec, first + 4 * Skirmish.DECISION_TICKS)
	runner.check(_of(rec, B).is_empty() and Skirmish.team_memory(sim, 2).joiners == [], "BR4 a joiner that was defeated at its decision leaves the joiners and, rebuilt before the next due, does not join the old wave, got %s, joiners %s" % [_of(rec, B), Skirmish.team_memory(sim, 2).joiners])
	return true

func test_repick_skips_a_defeated_players_defence(runner) -> bool:
	var sim = _crown()
	for entry in sim.snapshot().buildings:
		if entry.owner == 1: sim.remove_object(entry.id)
	var tanks: Array = stock(sim, A, "usa_tank", 5)
	var rec: Dictionary = _log()
	_team_play(sim, rec, _first_decision_from(DUE, A) + 1, [A], DUE, false)
	var old: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(old != null and _owner_of(sim, old) == 2, "BR5 premise: the wave goes to live player 2, got %s" % [old])
	if old != null: sim.remove_object(old)
	var battery: int = _dark_battery(sim, _mean(sim, tanks) + Vector2(4, 0))
	_team_play(sim, rec, _first_decision_from(DUE, A) + Skirmish.DECISION_TICKS + 1, [A], DUE, false)
	var fresh: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(battery >= 0 and fresh != null and fresh != battery and _owner_of(sim, fresh) == 2, "BR5 the re-pick scores only the buildings of live victims: not defeated player 1's battery beside the wave, got %s (battery %d)" % [fresh, battery])
	return true

func _team_wave_one(a_tanks: int, b_tanks: int) -> Array:
	var sim = _crown()
	stock(sim, A, "usa_tank", 5)
	stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + 100)
	stock(sim, A, "usa_tank", a_tanks)
	stock(sim, B, "usa_tank", b_tanks)
	var due: int = Skirmish.team_memory(sim, 2).due
	_both(sim, rec, due + 2 * Skirmish.DECISION_TICKS)
	return rec.launches.filter(func(row: Dictionary) -> bool: return row.tick >= due).map(func(row: Dictionary) -> int: return row.ids.size())

func test_team_share_covers_what_mates_cannot(runner) -> bool:
	var target: int = Skirmish.WAVE_SIZES[1] * 2 * Skirmish.faction_unit_cost("usa")
	var many_first: Array = _team_wave_one(12, 3)
	runner.check(many_first == [12, 3], "BR4 wave 1: the launcher with twelve tanks takes up to the %d target less its mate's 2,700, so with the mate's three the wave reaches the target, got %s" % [target, many_first])
	var few_first: Array = _team_wave_one(3, 12)
	runner.check(few_first == [3, 12], "BR4 the reverse order gives the same fifteen tanks, got %s" % [few_first])
	var sim = _crown()
	stock(sim, A, "usa_rifle_infantry", 14)
	stock(sim, B, "usa_rifle_infantry", 2)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + Skirmish.WAVE_WAIT + 2 * Skirmish.DECISION_TICKS)
	var sizes: Array = rec.launches.map(func(row: Dictionary) -> int: return row.ids.size())
	runner.check(sizes == [14, 2], "BR4 wave 0's unit limit covers what the mate's two ready riflemen cannot: fourteen and two, sixteen in all, got %s" % [sizes])
	return true

# Seat 1 launches, then seats 2 and 8 join in that order; returns each wave-1 launch as seat:tanks.
func _trio_wave_one(tanks: Array) -> Array:
	var sim: RefCounted = arena(ASHFALL, [[1, 1], [2, 1], [8, 1], [4, 2], [5, 2], [6, 2]])
	for seat in [1, 2, 8]: stock(sim, seat, "usa_tank", 5)
	var rec: Dictionary = _log()
	_team_play(sim, rec, DUE + 100, [1, 2, 8])
	for i in range(3): stock(sim, [1, 2, 8][i], "usa_tank", tanks[i])
	var due: int = Skirmish.team_memory(sim, 1).due
	_team_play(sim, rec, due + 3 * Skirmish.DECISION_TICKS, [1, 2, 8])
	return rec.launches.filter(func(row: Dictionary) -> bool: return row.tick >= due).map(func(row: Dictionary) -> String: return "%d:%d" % [row.player, row.ids.size()])

func test_team_share_with_three_bots_does_not_hang_on_joiner_order(runner) -> bool:
	var target: int = Skirmish.WAVE_SIZES[1] * 3 * Skirmish.faction_unit_cost("usa")
	var many_first: Array = _trio_wave_one([10, 20, 1])
	runner.check(many_first == ["1:8", "2:13", "8:1"], "BR4 three bots, wave 1 (target %d): the first joiner also takes what the last joiner's one tank cannot cover, so the wave reaches the target with 22 tanks, got %s" % [target, many_first])
	var few_first: Array = _trio_wave_one([10, 1, 20])
	runner.check(few_first == ["1:8", "2:1", "8:13"], "BR4 the swapped joiner order gives the same 22 tanks, got %s" % [few_first])
	var sim: RefCounted = arena(ASHFALL, [[1, 1], [2, 1], [8, 1], [4, 2], [5, 2], [6, 2]])
	for row in [[1, 2], [2, 12], [8, 2]]: stock(sim, row[0], "usa_rifle_infantry", row[1])
	var rec: Dictionary = _log()
	_team_play(sim, rec, DUE + Skirmish.WAVE_WAIT + 3 * Skirmish.DECISION_TICKS, [1, 2, 8])
	var sizes: Array = rec.launches.map(func(row: Dictionary) -> String: return "%d:%d" % [row.player, row.ids.size()])
	runner.check(sizes == ["1:2", "2:12", "8:2"], "BR4 wave 0's unit limit for the first joiner covers what the last joiner's two riflemen cannot: sixteen in all, got %s" % [sizes])
	return true

func _unit(sim: RefCounted, id: int) -> Dictionary:
	for unit in sim.snapshot().entities:
		if unit.id == id: return unit
	return {}

func _hp(sim: RefCounted, ids: Array) -> int:
	var sum: int = 0
	for unit in sim.snapshot().entities:
		if ids.has(unit.id): sum += unit.hp
	return sum

func _where(sim: RefCounted, id: int) -> Vector2:
	var unit: Dictionary = _unit(sim, id)
	return Vector2(unit.position[0], unit.position[1])

func _mean(sim: RefCounted, ids: Array) -> Vector2:
	var sum := Vector2.ZERO
	for id in ids: sum += _where(sim, id)
	return sum / ids.size()

func _run_to(sim: RefCounted, rec: Dictionary, tick: int, seats: Array[int] = [SEAT]) -> void:
	_team_play(sim, rec, tick + 1, seats, 0 if seats == [SEAT] else DUE, false)

func _orders_at(rec: Dictionary, tick: int, player: int = SEAT) -> Array:
	return rec.orders.filter(func(row: Dictionary) -> bool: return row.tick == tick and row.player == player)

func _orders_after(rec: Dictionary, tick: int, player: int = SEAT) -> Array:
	return rec.orders.filter(func(row: Dictionary) -> bool: return row.tick > tick and row.player == player)

# A lone bot's five tanks, launched at its first decision and walking; the log holds the launch.
func _marching(sim: RefCounted, rec: Dictionary) -> Array:
	var ids: Array = _ready(sim, "usa_tank", 5)
	while rec.launches.is_empty() and sim.tick() < 200: _run_to(sim, rec, sim.tick())
	return ids

func _shooter_beside(sim: RefCounted, id: int) -> int:
	var at: Vector2 = _where(sim, id)
	for step in [Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(2, 0)]:
		var shooter: int = sim.spawn(1, at + step, "usa_rifle_infantry")
		if shooter >= 0:
			Economy.send(sim, {"type": "attack", "entity_ids": [shooter], "target_id": id})
			return shooter
	return -1

# A rifleman beside the first tank of each group shoots until it is hurt, then vanishes; returns where each hurt tank stands.
func _wound(sim: RefCounted, groups: Array) -> Array:
	var shooters: Array = groups.map(func(ids: Array) -> int: return _shooter_beside(sim, ids[0]))
	var healthy: Array = groups.map(func(ids: Array) -> int: return _hp(sim, ids))
	for tick in range(25):
		if range(groups.size()).all(func(i: int) -> bool: return _hp(sim, groups[i]) < healthy[i]): break
		sim.step()
	for shooter in shooters: sim.remove_object(shooter)
	return groups.map(func(ids: Array) -> Vector2: return _where(sim, ids[0]))

func _foe(sim: RefCounted, kind: String, at: Vector2) -> int:
	return sim.spawn(1, at, kind)

func _dark_battery(sim: RefCounted, at: Vector2) -> int:
	return Economy.add_completed(sim, 1, "usa_defence", Vector2i(floori(at.x), ceili(at.y)))

# A launched wave, hurt once, with a battery without power eight cells south of the hurt tank; runs to the decision that sees the hit.
func _detour_set(sim: RefCounted, rec: Dictionary, to_decision: bool = true) -> Dictionary:
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var battery: int = _dark_battery(sim, hurt + Vector2(0, 8.5))
	var first: int = launch.tick + Skirmish.DECISION_TICKS
	_run_to(sim, rec, first if to_decision else first - 1)
	return {"ids": ids, "battery": battery, "first": first, "objective": launch.target, "hurt": hurt}

func _gone(sim: RefCounted, id: int) -> bool:
	return Economy.object(sim, id).is_empty()

func _full_hp(ids: Array) -> int:
	return ids.size() * 480000

func test_unhit_wave_ignores_enemy_unit_in_defence_radius(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var foe: int = _foe(sim, "usa_rifle_infantry", _where(sim, ids[2]) + Vector2(0, 9))
	_run_to(sim, rec, launch.tick + 4 * Skirmish.DECISION_TICKS)
	runner.check(foe >= 0 and _hp(sim, ids) == _full_hp(ids), "BR5 premise: the armed enemy 9 cells away never hurt the wave")
	runner.check(_orders_after(rec, launch.tick).is_empty(), "BR5 a wave that is not hit ignores an armed enemy unit inside DEFENCE_RADIUS, got %s" % [_orders_after(rec, launch.tick)])
	runner.check(Skirmish.team_memory(sim, SEAT).objective == launch.target, "BR5 the wave keeps the team objective")
	return true

func test_hit_wave_takes_best_scored_armed_enemy_within_reach(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var builder: int = _foe(sim, "usa_builder", hurt + Vector2(0, 2))
	var rifle: int = _foe(sim, "usa_rifle_infantry", hurt + Vector2(0, 8))
	var tank: int = _foe(sim, "usa_tank", hurt + Vector2(3, 8))
	var far: int = _dark_battery(sim, hurt + Vector2(0, 10.5))
	_run_to(sim, rec, launch.tick + Skirmish.DECISION_TICKS)
	var order: Array = _orders_at(rec, launch.tick + Skirmish.DECISION_TICKS)
	runner.check(builder >= 0 and rifle >= 0 and tank >= 0 and far >= 0, "BR5 premise: the four enemies spawn")
	runner.check(order.size() == 1 and order[0].target == tank and order[0].ids == ids, "BR5 a hit wave takes the best-scored armed enemy within DETOUR_REACH of its hit unit: the tank (26), not the unarmed builder, the rifleman (25) or the battery 10.5 cells off (27), got %s" % [order])
	runner.check(Skirmish.team_memory(sim, SEAT).objective == launch.target, "BR5 the detour never writes the team objective")
	return true

func test_detour_scores_units_and_buildings_together(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var tank: int = _foe(sim, "usa_tank", hurt + Vector2(0, 2))
	var battery: int = _dark_battery(sim, hurt + Vector2(0, 8.5))
	_run_to(sim, rec, launch.tick + Skirmish.DECISION_TICKS)
	var order: Array = _orders_at(rec, launch.tick + Skirmish.DECISION_TICKS)
	runner.check(tank >= 0 and battery >= 0, "BR5 premise: the tank and the battery spawn")
	runner.check(order.size() == 1 and order[0].target == tank and order[0].ids == ids, "BR5 the detour scores units and buildings together: the tank 2 cells off (28) beats the battery 8 cells off (27), got %s" % [order])
	return true

func test_unarmed_enemy_is_never_a_detour(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var builder: int = _foe(sim, "usa_builder", hurt + Vector2(0, 3))
	_run_to(sim, rec, launch.tick + 2 * Skirmish.DECISION_TICKS)
	runner.check(builder >= 0 and _orders_after(rec, launch.tick).is_empty(), "BR5 a hit wave never detours onto an unarmed unit, got %s" % [_orders_after(rec, launch.tick)])
	return true

func test_detour_is_measured_from_the_hit_units(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var foe: int = _foe(sim, "usa_rifle_infantry", hurt + Vector2(-9, 0))
	var spot: Vector2 = _where(sim, foe)
	runner.check(foe >= 0 and _mean(sim, ids).distance_to(spot) > Skirmish.DETOUR_REACH and hurt.distance_to(spot) < Skirmish.DETOUR_REACH, "BR5 premise: the enemy is within reach of the hit tank and beyond reach of the wave centre")
	_run_to(sim, rec, launch.tick + Skirmish.DECISION_TICKS)
	var order: Array = _orders_at(rec, launch.tick + Skirmish.DECISION_TICKS)
	runner.check(order.size() == 1 and order[0].target == foe, "BR5 the detour reach is measured from the centre of the hit units, got %s" % [order])
	return true

func _death_orders(kill: bool) -> Array:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var foe: int = _foe(sim, "usa_rifle_infantry", _where(sim, ids[2]) + Vector2(0, 8))
	if kill: sim.remove_object(ids[4])
	_run_to(sim, rec, launch.tick + Skirmish.DECISION_TICKS)
	return [foe, _orders_at(rec, launch.tick + Skirmish.DECISION_TICKS)]

func test_unit_death_counts_as_a_hit(runner) -> bool:
	var calm: Array = _death_orders(false)
	runner.check(calm[0] >= 0 and calm[1].is_empty(), "BR5 without a loss the wave ignores the armed enemy 8 cells off, got %s" % [calm[1]])
	var loss: Array = _death_orders(true)
	runner.check(loss[1].size() == 1 and loss[1][0].target == loss[0], "BR5 a wave that lost a unit is hit: it takes the armed enemy within reach of its centre, got %s" % [loss[1]])
	return true

func test_hit_without_candidate_carries_on(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var builder: int = _foe(sim, "usa_builder", hurt + Vector2(0, 3))
	var rifle: int = _foe(sim, "usa_rifle_infantry", hurt + Vector2(0, 12))
	_run_to(sim, rec, launch.tick + 2 * Skirmish.DECISION_TICKS)
	runner.check(builder >= 0 and rifle >= 0 and _orders_after(rec, launch.tick).is_empty(), "BR5 a hit wave with no armed enemy within reach carries on to the objective, got %s" % [_orders_after(rec, launch.tick)])
	return true

func test_detour_ends_when_target_dies(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec)
	var detour: Array = _orders_at(rec, scene.first)
	runner.check(detour.size() == 1 and detour[0].target == scene.battery and detour[0].ids == scene.ids, "BR5 the hit wave takes the armed battery, got %s" % [detour])
	sim.remove_object(scene.battery)
	_run_to(sim, rec, scene.first + Skirmish.DECISION_TICKS)
	var back: Array = _orders_at(rec, scene.first + Skirmish.DECISION_TICKS)
	runner.check(back.size() == 1 and back[0].target == scene.objective and back[0].ids == scene.ids, "BR5 the detour ends when its target dies: the wave returns to the team objective, got %s" % [back])
	return true

func test_detour_ends_after_calm_without_a_hit(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec)
	_run_to(sim, rec, scene.first + Skirmish.DETOUR_CALM - Skirmish.DECISION_TICKS)
	runner.check(_orders_after(rec, scene.first).is_empty() and not _gone(sim, scene.battery), "BR5 the detour holds for DETOUR_CALM ticks while its target lives, got %s" % [_orders_after(rec, scene.first)])
	_run_to(sim, rec, scene.first + Skirmish.DETOUR_CALM)
	var back: Array = _orders_at(rec, scene.first + Skirmish.DETOUR_CALM)
	runner.check(not _gone(sim, scene.battery) and back.size() == 1 and back[0].target == scene.objective and back[0].ids == scene.ids, "BR5 the wave returns to the team objective after DETOUR_CALM ticks without a hit, got %s" % [back])
	return true

func test_detour_is_kept_while_hits_continue(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec)
	var hurt: Vector2 = _wound(sim, [scene.ids])[0]
	var better: int = _dark_battery(sim, hurt + Vector2(-7.5, 0))
	_run_to(sim, rec, scene.first + Skirmish.DECISION_TICKS)
	_run_to(sim, rec, scene.first + Skirmish.DECISION_TICKS + Skirmish.DETOUR_CALM - Skirmish.DECISION_TICKS)
	runner.check(better >= 0 and _orders_after(rec, scene.first).is_empty(), "BR5 a second hit keeps the detour on its target even beside a better-scored one, got %s" % [_orders_after(rec, scene.first)])
	_run_to(sim, rec, scene.first + Skirmish.DECISION_TICKS + Skirmish.DETOUR_CALM)
	var back: Array = _orders_at(rec, scene.first + Skirmish.DECISION_TICKS + Skirmish.DETOUR_CALM)
	runner.check(back.size() == 1 and back[0].target == scene.objective, "BR5 DETOUR_CALM counts from the last hit, got %s" % [back])
	return true

func test_objective_dies_during_detour(runner) -> bool:
	var sim = _world()
	Economy.add_completed(sim, 1, "usa_barracks", Vector2i(4, 10))
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec)
	var other: int = -1
	for entry in sim.snapshot().buildings:
		if entry.owner == 1 and entry.id != scene.objective and entry.id != scene.battery: other = entry.id
	sim.remove_object(scene.objective)
	_run_to(sim, rec, scene.first + Skirmish.DECISION_TICKS)
	runner.check(other >= 0 and _orders_after(rec, scene.first).is_empty(), "BR5 the detour goes on while the objective dies, got %s" % [_orders_after(rec, scene.first)])
	sim.remove_object(scene.battery)
	_run_to(sim, rec, scene.first + 2 * Skirmish.DECISION_TICKS)
	var back: Array = _orders_at(rec, scene.first + 2 * Skirmish.DECISION_TICKS)
	runner.check(back.size() == 1 and back[0].target == other and Skirmish.team_memory(sim, SEAT).objective == other, "BR5 the wave returns to the team's re-picked objective, got %s, objective %s" % [back, Skirmish.team_memory(sim, SEAT).objective])
	return true

func test_detour_target_dies_the_tick_it_is_chosen(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec, false)
	Skirmish.issue_opponents(sim, [SEAT], 0)
	var chosen: Array = sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "attack" and command.target_id == scene.battery)
	runner.check(chosen.size() == 1, "BR5 premise: the hit wave took the battery this tick, got %s" % [chosen])
	sim.remove_object(scene.battery)
	sim.step()
	_run_to(sim, rec, scene.first + Skirmish.DECISION_TICKS)
	var targets: Array = _attacking(sim, scene.ids).map(func(id: int) -> Variant: return _unit(sim, id).combat.target_id)
	runner.check(targets.size() == scene.ids.size() and targets.all(func(target: Variant) -> bool: return target == scene.objective), "BR5 a detour target that dies as it is chosen leaves the wave on the team objective, got %s" % [targets])
	return true

func test_two_waves_hit_at_once_detour_separately(runner) -> bool:
	var sim = _crown()
	var a_ids: Array = stock(sim, A, "usa_tank", 5)
	var b_ids: Array = stock(sim, B, "usa_tank", 5)
	var rec: Dictionary = _log()
	_both(sim, rec, _first_decision_from(DUE, A) + 2, false)
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	var first: int = rec.launches[0].tick + Skirmish.DECISION_TICKS
	var hurt: Array = _wound(sim, [a_ids, b_ids])
	var a_foe: int = _foe(sim, "usa_rifle_infantry", hurt[0] + Vector2(0, 8))
	var b_foe: int = _foe(sim, "usa_rifle_infantry", hurt[1] + Vector2(0, 8))
	_foe(sim, "usa_builder", hurt[0] + Vector2(0, 2))
	_foe(sim, "usa_builder", hurt[1] + Vector2(0, 2))
	_both(sim, rec, first + 2, false)
	var a_order: Array = _orders_at(rec, first, A)
	var b_order: Array = _orders_at(rec, first + 1, B)
	runner.check(rec.launches.size() == 2 and a_foe >= 0 and b_foe >= 0 and a_order.size() == 1 and a_order[0].target == a_foe and b_order.size() == 1 and b_order[0].target == b_foe, "BR5 two waves of one team hit in the same round each detour onto the armed enemy near their own hit unit, not the nearer builder, got %s and %s" % [a_order, b_order])
	runner.check(Skirmish.team_memory(sim, 2).objective == objective, "BR5 neither detour writes the team objective")
	sim.remove_object(a_foe)
	sim.remove_object(b_foe)
	_both(sim, rec, first + Skirmish.DECISION_TICKS + 2, false)
	var a_back: Array = _orders_at(rec, first + Skirmish.DECISION_TICKS, A)
	var b_back: Array = _orders_at(rec, first + Skirmish.DECISION_TICKS + 1, B)
	runner.check(a_back.size() == 1 and a_back[0].target == objective and b_back.size() == 1 and b_back[0].target == objective, "BR5 both waves return to the team objective, got %s and %s" % [a_back, b_back])
	return true

# The car keeps 8 cells south of the wave's first tank, out of both weapons' reach, until the given tick.
func _shadow(sim: RefCounted, rec: Dictionary, car: int, ids: Array, until: int) -> void:
	while sim.tick() < until:
		var at: Vector2 = _where(sim, ids[0])
		Economy.send(sim, {"type": "move", "entity_ids": [car], "target": [at.x, at.y + 8.0]})
		_run_to(sim, rec, mini(sim.tick() + Skirmish.DECISION_TICKS - 1, until))

func test_kiter_is_let_go_then_taken_after_let_go_ticks(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var car: int = _foe(sim, "usa_light_vehicle", hurt + Vector2(0, 7.8))
	Economy.send(sim, {"type": "move", "entity_ids": [car], "target": [hurt.x, 30.0]})
	var first: int = launch.tick + Skirmish.DECISION_TICKS
	_run_to(sim, rec, first)
	runner.check(car >= 0 and _orders_at(rec, first).size() == 1 and _orders_at(rec, first)[0].target == car, "BR5 the hit wave takes the armed scout car 8 cells off, got %s" % [_orders_at(rec, first)])
	while _orders_after(rec, first).is_empty() and sim.tick() < first + 300: _run_to(sim, rec, sim.tick())
	var back: Array = _orders_after(rec, first)
	var stamp: int = back[0].tick if not back.is_empty() else -1
	runner.check(back.size() == 1 and back[0].target == launch.target, "BR5 the scout car outruns the wave, is farther than DETOUR_REACH from every unit and is let go: the wave returns to the objective, got %s" % [back])
	var seen: Array = []
	for gap in [Skirmish.LET_GO_TICKS - Skirmish.DECISION_TICKS, Skirmish.LET_GO_TICKS]:
		var decision: int = stamp + gap
		_shadow(sim, rec, car, ids, decision - 15)
		var before: int = _hp(sim, ids)
		_wound(sim, [ids])
		_run_to(sim, rec, decision)
		seen.append([_hp(sim, ids) < before, _where(sim, car).distance_to(_where(sim, ids[0])) <= Skirmish.DETOUR_REACH, _orders_at(rec, decision)])
	runner.check(seen[0][0] and seen[0][1] and seen[0][2].is_empty(), "BR5 a hit %d ticks after the let go does not take the car again, got %s" % [Skirmish.LET_GO_TICKS - Skirmish.DECISION_TICKS, seen[0]])
	runner.check(seen[1][0] and seen[1][1] and seen[1][2].size() == 1 and seen[1][2][0].target == car, "BR5 a hit LET_GO_TICKS after the let go takes the car again, got %s" % [seen[1]])
	return true

const GUARDS: int = 3
const SOFT: int = 4
const NEAR_OBJECTIVE := Vector2i(3, 12)
const ON_ROUTE := Vector2i(20, 8)
const NEAR_BOTH := Vector2i(9, 6)
const NEAR_SOFT := Vector2i(3, 20)

# Enemies of the bot: player 1 (headquarters at 4,4), player 3 (batteries only, no victory building) and with `soft` player 4 (headquarters at 4,24).
func _guarded(batteries: Array, soft: bool = true) -> RefCounted:
	var sim = _world()
	sim.add_player(GUARDS, 5000)
	if soft:
		sim.add_player(SOFT, 0)
		Economy.add_completed(sim, SOFT, "usa_command_center", Vector2i(4, 24))
	for cell: Vector2i in batteries: Economy.add_completed(sim, GUARDS, "usa_defence", cell)
	return sim

func _objective_owner(sim: RefCounted) -> int:
	return _owner_of(sim, _memory(sim).get("objective"))

# Wave 0 leaves with five tanks; `tanks` then wait at the rally for wave 1, played until `span` ticks after its due tick.
func _second_wave(sim: RefCounted, tanks: int, span: int) -> Dictionary:
	var rec: Dictionary = _log()
	_ready(sim, "usa_tank", 5)
	_play(sim, rec, Skirmish.FIRST_WAVE_TICK + 2 * Skirmish.DECISION_TICKS)
	_ready(sim, "usa_tank", tanks)
	rec.due = _memory(sim).due
	_play(sim, rec, rec.due + span)
	return rec

func _wave_one_left(batteries: Array, tanks: int) -> bool:
	return _second_wave(_guarded(batteries, false), tanks, 2 * Skirmish.DECISION_TICKS).launches.size() == 2

# Tank counts just below and at wave 1's target with `guards` counted defences.
func _tanks_around(guards: int) -> Array:
	var needed: int = ceili((Skirmish.WAVE_SIZES[1] + Skirmish.DEF_UNITS * guards) * 531 / 900.0)
	return [needed - 1, needed]

func _wave_zero_at_cap(sim: RefCounted) -> Dictionary:
	var rec: Dictionary = _log()
	_ready(sim, "usa_tank", 3)
	_play(sim, rec, Skirmish.WAVE_WAIT + 2 * Skirmish.DECISION_TICKS, 0)
	return rec

func test_defence_near_objective_raises_target(runner) -> bool:
	var tanks: Array = _tanks_around(1)
	runner.check(not _wave_one_left([NEAR_OBJECTIVE], tanks[0]), "BR6 a battery 6.7 cells from the objective raises wave 1's target by DEF_UNITS units: %d tanks wait" % tanks[0])
	runner.check(_wave_one_left([NEAR_OBJECTIVE], tanks[1]), "BR6 %d tanks reach the raised target" % tanks[1])
	return true

func test_defence_on_route_raises_target(runner) -> bool:
	var tanks: Array = _tanks_around(1)
	runner.check(not _wave_one_left([ON_ROUTE], tanks[0]), "BR6 a battery beside the line from the rally to the objective raises wave 1's target: %d tanks wait" % tanks[0])
	runner.check(_wave_one_left([ON_ROUTE], tanks[1]), "BR6 %d tanks reach the raised target" % tanks[1])
	return true

func test_defence_raises_target_by_def_units_times_unit_cost(runner) -> bool:
	var once: Array = _tanks_around(1)
	runner.check(_wave_one_left([NEAR_BOTH], once[1]), "BR6 a battery near both the objective and the line counts once, %d tanks suffice" % once[1])
	var twice: Array = _tanks_around(2)
	runner.check(not _wave_one_left([NEAR_OBJECTIVE, ON_ROUTE], twice[0]), "BR6 two counted batteries raise the target by 2 x DEF_UNITS x 531: %d tanks wait" % twice[0])
	runner.check(_wave_one_left([NEAR_OBJECTIVE, ON_ROUTE], twice[1]), "BR6 %d tanks reach it" % twice[1])
	return true

func test_wave_zero_not_raised_by_defence(runner) -> bool:
	var sim = _guarded([NEAR_OBJECTIVE])
	var rec: Dictionary = _log()
	_ready(sim, "usa_tank", 5)
	_play(sim, rec, Skirmish.FIRST_WAVE_TICK + 2 * Skirmish.DECISION_TICKS)
	runner.check(rec.launches.size() == 1 and rec.launches[0].tick == _first_decision_from(Skirmish.FIRST_WAVE_TICK), "BR6 wave 0 is not raised: five tanks leave at the first decision from FIRST_WAVE_TICK, got %s" % [rec.launches])
	runner.check(_objective_owner(sim) == 1, "BR6 a wave 0 that meets its target keeps the objective, got owner %d" % _objective_owner(sim))
	var capped = _guarded([NEAR_OBJECTIVE])
	var capped_rec: Dictionary = _wave_zero_at_cap(capped)
	runner.check(capped_rec.launches.size() == 1 and _objective_owner(capped) == SOFT, "BR6 a wave 0 left short at the wait cap is retargeted to the soft player, got owner %d" % _objective_owner(capped))
	runner.check(_memory(capped).attacked_at.keys() == [SOFT], "BR6 the retargeted player is the one marked attacked, got %s" % [_memory(capped).attacked_at.keys()])
	return true

func test_softer_objective_when_target_unmet(runner) -> bool:
	var sim = _guarded([NEAR_SOFT])
	var rec: Dictionary = _second_wave(sim, 9, Skirmish.WAVE_WAIT - Skirmish.DECISION_TICKS)
	runner.check(rec.launches.size() == 1, "BR6 nine tanks (8100) wait below the raised target 8496 until the wait cap, got %d launches" % rec.launches.size())
	_play(sim, rec, rec.due + Skirmish.WAVE_WAIT + 2 * Skirmish.DECISION_TICKS)
	runner.check(rec.launches.size() == 2 and rec.launches[1].tick == _first_decision_from(rec.due + Skirmish.WAVE_WAIT) and rec.launches[1].ids.size() == 9, "BR6 at the wait cap the wave leaves with its nine tanks, got %s" % [rec.launches])
	runner.check(_objective_owner(sim) == 1 and _memory(sim).released_by == "wait_cap", "BR6 wave 1's objective is player 4's guarded headquarters; it goes to the undefended building of player 1, got owner %d, %s" % [_objective_owner(sim), _memory(sim).released_by])
	var own = _guarded([Vector2i(22, 22)], false)
	Economy.add_completed(own, 1, "usa_barracks", Vector2i(22, 26))
	own.add_player(SOFT, 0)
	Economy.add_completed(own, SOFT, "usa_command_center", Vector2i(30, 2))
	_wave_zero_at_cap(own)
	var kind: String = Economy.object(own, _memory(own).objective).get("kind", "")
	runner.check(_objective_owner(own) == 1 and kind == "usa_command_center", "BR6 the objective's player comes first: its undefended headquarters beats a better scored enemy headquarters, got owner %d %s" % [_objective_owner(own), kind])
	var order = _guarded([NEAR_OBJECTIVE])
	order.add_player(5, 0)
	Economy.add_completed(order, 5, "usa_command_center", Vector2i(30, 2))
	_wave_zero_at_cap(order)
	runner.check(_objective_owner(order) == SOFT, "BR6 then BR5's player order (lowest id on a tie), not the best score, got owner %d" % _objective_owner(order))
	var skip = _guarded([NEAR_OBJECTIVE, NEAR_SOFT])
	skip.add_player(5, 0)
	Economy.add_completed(skip, 5, "usa_command_center", Vector2i(30, 2))
	_wave_zero_at_cap(skip)
	runner.check(_objective_owner(skip) == 5, "BR6 a player whose only buildings have a counted defence is skipped, got owner %d" % _objective_owner(skip))
	return true

func test_no_soft_objective_goes_anyway(runner) -> bool:
	var sim = _guarded([NEAR_OBJECTIVE, NEAR_SOFT])
	var rec: Dictionary = _second_wave(sim, 9, Skirmish.WAVE_WAIT - Skirmish.DECISION_TICKS)
	runner.check(rec.launches.size() == 1, "BR6 nine tanks wait below the raised target, got %d launches" % rec.launches.size())
	_play(sim, rec, rec.due + Skirmish.WAVE_WAIT + 2 * Skirmish.DECISION_TICKS)
	runner.check(rec.launches.size() == 2 and rec.launches[1].tick == _first_decision_from(rec.due + Skirmish.WAVE_WAIT) and _objective_owner(sim) == SOFT, "BR6 with a counted defence at every enemy building the wave goes to the first objective at the wait cap, got %s, owner %d" % [rec.launches, _objective_owner(sim)])
	return true

func _battery_world() -> RefCounted:
	var sim = _guarded([], false)
	Economy.add_completed(sim, GUARDS, "usa_power_plant", Vector2i(1, 29))
	return sim

func _start_battery(sim: RefCounted, cell: Vector2i) -> int:
	var builder: int = sim.spawn(GUARDS, Vector2(cell) + Vector2(0.5, 2.5), "usa_builder")
	Economy.send(sim, {"type": "build", "player": GUARDS, "builder_id": builder, "building_kind": "usa_defence", "origin": [cell.x, cell.y]})
	return builder

func _battery_row(sim: RefCounted) -> Dictionary:
	for entry in sim.snapshot().buildings:
		if entry.owner == GUARDS and entry.kind == "usa_defence": return entry
	return {}

func test_unfinished_defence_not_counted(runner) -> bool:
	var sim = _battery_world()
	var builder: int = _start_battery(sim, NEAR_OBJECTIVE)
	for tick in range(20): sim.step()
	sim.remove_object(builder)
	runner.check(not _battery_row(sim).is_empty() and not _battery_row(sim).completed, "BR6 premise: a battery stands unfinished near the objective")
	_wave_zero_at_cap(sim)
	runner.check(_objective_owner(sim) == 1, "BR6 an unfinished battery counts for nothing: the wave keeps the objective, got owner %d" % _objective_owner(sim))
	var done = _battery_world()
	Economy.add_completed(done, GUARDS, "usa_defence", NEAR_OBJECTIVE)
	_wave_zero_at_cap(done)
	runner.check(_objective_owner(done) == GUARDS, "BR6 the same battery finished counts: the wave is retargeted, got owner %d" % _objective_owner(done))
	return true

func _completion_tick() -> int:
	var sim = _battery_world()
	_start_battery(sim, NEAR_OBJECTIVE)
	for tick in range(1500):
		sim.step()
		if _battery_row(sim).get("completed", false): return sim.tick()
	return -1

func _cap_decision_with_battery_done_at(done_tick: int, work: int) -> Dictionary:
	var sim = _battery_world()
	_ready(sim, "usa_tank", 3)
	var rec: Dictionary = _log()
	_team_play(sim, rec, done_tick - work, [SEAT], 0)
	_start_battery(sim, NEAR_OBJECTIVE)
	var cap: int = _first_decision_from(Skirmish.WAVE_WAIT)
	_team_play(sim, rec, cap, [SEAT], 0)
	var before: bool = _battery_row(sim).get("completed", false)
	_team_play(sim, rec, cap + 2 * Skirmish.DECISION_TICKS, [SEAT], 0)
	return {"sim": sim, "rec": rec, "done_before": before, "cap": cap}

func test_defence_completing_in_the_judging_tick_counts_at_the_next_decision(runner) -> bool:
	var work: int = _completion_tick()
	var cap: int = _first_decision_from(Skirmish.WAVE_WAIT)
	var late: Dictionary = _cap_decision_with_battery_done_at(cap + 1, work)
	runner.check(work > 0 and not late.done_before and _battery_row(late.sim).completed, "BR6 premise: the battery completes in the step of the wait-cap decision at %d" % cap)
	runner.check(late.rec.launches.size() == 1 and late.rec.launches[0].tick == cap and _objective_owner(late.sim) == 1, "BR6 a defence completing in the judging tick does not count: the wave keeps the objective, got %s, owner %d" % [late.rec.launches, _objective_owner(late.sim)])
	var early: Dictionary = _cap_decision_with_battery_done_at(cap, work)
	runner.check(early.done_before, "BR6 premise: the battery is complete one tick earlier")
	runner.check(early.rec.launches.size() == 1 and early.rec.launches[0].tick == cap and _objective_owner(early.sim) == GUARDS, "BR6 a defence done before the judging step counts: the wave is retargeted, got %s, owner %d" % [early.rec.launches, _objective_owner(early.sim)])
	return true

func test_team_waves_follow_the_softer_objective(runner) -> bool:
	var sim = _crown()
	Economy.add_completed(sim, 2, "usa_defence", Vector2i(20, 22))
	stock(sim, A, "usa_tank", 3)
	stock(sim, B, "usa_tank", 3)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + Skirmish.WAVE_WAIT + 100)
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	var targets: Array = rec.launches.map(func(row: Dictionary) -> Variant: return row.target)
	runner.check(rec.launches.size() == 2 and targets[0] == targets[1] and targets[0] == objective, "BR6 both bots' waves go to the one retargeted team objective, got %s, objective %s" % [targets, objective])
	runner.check(_owner_of(sim, objective) == 2, "BR6 the guarded buildings of player 1 are passed over for player 2, got owner %d" % _owner_of(sim, objective))
	return true

func test_detour_returns_to_the_softer_objective(runner) -> bool:
	var sim = _guarded([NEAR_OBJECTIVE])
	var rec: Dictionary = _log()
	var ids: Array = _ready(sim, "usa_tank", 3)
	_run_to(sim, rec, Skirmish.WAVE_WAIT + Skirmish.DECISION_TICKS)
	var softer: Variant = _memory(sim).objective
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var battery: int = _dark_battery(sim, hurt + Vector2(0, 8.5))
	var first: int = rec.launches[0].tick + Skirmish.DECISION_TICKS
	_run_to(sim, rec, first)
	runner.check(softer != null and _owner_of(sim, softer) == SOFT and _orders_at(rec, first).any(func(row: Dictionary) -> bool: return row.target == battery), "BR6 premise: the wave left for player 4's headquarters and turned on the battery that hurt it, got %s" % [_orders_at(rec, first)])
	sim.remove_object(battery)
	_run_to(sim, rec, first + Skirmish.DECISION_TICKS)
	var back: Array = _orders_at(rec, first + Skirmish.DECISION_TICKS)
	runner.check(back.size() == 1 and back[0].target == softer and _memory(sim).objective == softer, "BR6 after the detour the wave returns to the team objective it was retargeted to, got %s, objective %s" % [back, softer])
	return true

func test_defence_at_exactly_def_reach_counts(runner) -> bool:
	var owners: Array = []
	for cell in [Vector2i(5, 13), Vector2i(5, 14)]:
		var sim = _guarded([cell])
		for entry in sim.snapshot().buildings:
			if entry.owner == 1: sim.remove_object(entry.id)
		Economy.add_completed(sim, 1, "usa_barracks", Vector2i(4, 4))
		_wave_zero_at_cap(sim)
		owners.append(_objective_owner(sim))
	runner.check(owners == [SOFT, 1], "BR6 a battery exactly DEF_REACH from the objective's centre counts, one cell farther does not, got owners %s" % [owners])
	return true

func test_softer_takes_best_score_not_first_or_nearest(runner) -> bool:
	var sim = _guarded([], false)
	var nearer: int = Economy.add_completed(sim, 1, "usa_command_center", Vector2i(28, 12))
	var better: int = Economy.add_completed(sim, 1, "usa_barracks", Vector2i(29, 22))
	Economy.add_completed(sim, 1, "usa_defence", Vector2i(46, 0))
	_wave_zero_at_cap(sim)
	var objective: Variant = _memory(sim).objective
	runner.check(nearer >= 0 and better > nearer and objective == better and Economy.object(sim, objective).kind == "usa_barracks", "BR6 the retarget scores the open buildings: a barracks 14.6 cells off (24) beats a nearer headquarters 12.5 cells off (23) and the lowest-id one, got %s" % [objective])
	return true

func test_retarget_follows_br5_order_not_id(runner) -> bool:
	var sim = _guarded([NEAR_OBJECTIVE])
	sim.add_player(5, 0)
	var fresh: int = Economy.add_completed(sim, 5, "usa_command_center", Vector2i(30, 2))
	var rec: Dictionary = _wave_zero_at_cap(sim)
	runner.check(_objective_owner(sim) == SOFT, "BR6 premise: wave 0 is retargeted to player 4, which is then the most recently attacked, got owner %d" % _objective_owner(sim))
	_ready(sim, "usa_tank", 1)
	_play(sim, rec, _memory(sim).due + Skirmish.WAVE_WAIT + 2 * Skirmish.DECISION_TICKS, 0)
	runner.check(rec.launches.size() == 2 and _memory(sim).objective == fresh, "BR6 wave 1's retarget follows BR5's order: never-attacked player 5 before player 4, got %s, objective owner %d" % [rec.launches, _objective_owner(sim)])
	return true

func test_route_points_every_8_cells(runner) -> bool:
	var tanks: Array = _tanks_around(1)
	runner.check(not _wave_one_left([Vector2i(18, 14)], tanks[0]), "BR6 a battery near the route point 24 cells from the rally (more than DEF_REACH from the 16 and 32 points) raises wave 1's target: %d tanks wait" % tanks[0])
	return true

func test_defence_route_starts_at_team_mean_rally(runner) -> bool:
	var sim = _crown()
	var battery: int = Economy.add_completed(sim, 2, "usa_defence", Vector2i(20, 33))
	stock(sim, A, "usa_tank", 3)
	stock(sim, B, "usa_tank", 3)
	var rec: Dictionary = _log()
	_both(sim, rec, DUE + Skirmish.WAVE_WAIT + 100)
	var objective: Variant = Skirmish.team_memory(sim, 2).objective
	runner.check(battery >= 0 and _owner_of(sim, objective) == 2 and Economy.object(sim, objective).kind == "usa_barracks", "BR6 a battery on the line from the team's mean rally, off the line from the forming bot's own rally, guards player 1: the wave goes to player 2's barracks, got %s owner %d" % [objective, _owner_of(sim, objective)])
	return true

const MATE: int = 4

# Seat 2 and its teammate 4 on Broken Crown; the teammate has launched wave 0 unless wave_zero, so seat 2 decides in wave 1.
func _br7(credits: int, kinds: Array, riflemen: int, wave_zero: bool = false) -> RefCounted:
	var rows: Array[Dictionary] = []
	for entry: Array in [[1, 1, 0], [SEAT, 2, credits], [MATE, 2, 0]]:
		rows.append({"seat": entry[0], "team": entry[1], "controller": "human", "credits": entry[2], "defer": true})
	var sim: RefCounted = Economy.reveal(MapData.create(MapData.load(CROWN), rows))
	sim.start_match([1, SEAT, MATE] as Array[int])
	Economy.add_completed(sim, 1, "usa_barracks", MapData.slot(sim.map_data(), 1, "usa_barracks"))
	Economy.add_completed(sim, MATE, "usa_barracks", MapData.slot(sim.map_data(), MATE, "usa_barracks"))
	var shift := 0
	for kind: String in kinds:
		var origin: Vector2i = MapData.slot(sim.map_data(), SEAT, kind)
		if kind == "usa_factory": origin += Vector2i(0, 4 * shift)
		if kind == "usa_factory": shift += 1
		var building: int = Economy.add_completed(sim, SEAT, kind, origin)
		# The fixture's buildings carry no rally point; trained units need one.
		var rally: Vector2 = Vector2(MapData.start_cell(sim.map_data(), SEAT)) + Vector2(0.5, 3.5)
		sim.issue_command({"type": "set_rally", "building_id": building, "target": [rally.x, rally.y], "tick": 0, "player": SEAT, "sequence": sim.last_sequence(SEAT) + 1})
	_around(sim, SEAT, Vector2(MapData.start_cell(sim.map_data(), SEAT)) + Vector2(6.5, 0.5), "usa_rifle_infantry", riflemen)
	if not wave_zero:
		stock(sim, MATE, "usa_rifle_infantry", 1)
		Skirmish.decide(sim, MATE, -Skirmish.WAVE_WAIT) # at the wait cap, so one rifleman leaves as wave 0
	return sim

func _produced(sim: RefCounted) -> Array:
	return sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "produce")

func _decide_br7(sim: RefCounted) -> Array:
	Skirmish.decide(sim, SEAT, 0 if Skirmish.team_memory(sim, 2).get("wave", 0) > 0 else 99999)
	return _produced(sim).map(func(command: Dictionary) -> String: return command.unit_kind)

const BASE := ["usa_power_plant", "usa_supply_center", "usa_barracks", "usa_factory"]

func test_br7_data_share_and_lapse(runner) -> bool:
	for faction: String in ["usa", "china", "frc"]:
		runner.check(Registry.faction(faction).get("bot_vehicle_share", -1) == 70, "BR7 %s's target vehicle share of army value is 70 %%" % faction)
	runner.check(Skirmish.HOLD_LAPSE == 1800, "BR7 HOLD_LAPSE is 1,800 ticks")
	return true

func test_br7_hold_starts_at_wave_one(runner) -> bool:
	var early: RefCounted = _br7(500, BASE, 2, true)
	runner.check(_decide_br7(early) == ["usa_rocket_infantry"], "BR7 in wave 0 the barracks buys as before while the factory cannot pay for its pick, got %s" % [_produced(early)])
	var later: RefCounted = _br7(500, BASE, 2)
	runner.check(Skirmish.team_memory(later, 2).wave == 1, "BR7 fixture: the team is past wave 0")
	runner.check(_decide_br7(later).is_empty(), "BR7 from wave 1 an idle factory short of its pick holds the credits: nothing is bought, got %s" % [_produced(later)])
	return true

func test_br7_barracks_spends_only_the_rest(runner) -> bool:
	var sim: RefCounted = _br7(1200, BASE, 2)
	stock(sim, SEAT, "usa_collector", 3)
	runner.check(_decide_br7(sim) == ["usa_tank", "usa_rocket_infantry"], "BR7 the factory buys its pick first and the barracks spends the 300 left, got %s" % [_produced(sim)])
	return true

func test_br7_hold_ends_at_the_share(runner) -> bool:
	var met: RefCounted = _br7(500, BASE, 4)
	_around(met, SEAT, Vector2(MapData.start_cell(met.map_data(), SEAT)) + Vector2(-6.5, 0.5), "usa_light_vehicle", 3)
	stock(met, SEAT, "usa_collector", 3)
	runner.check(_decide_br7(met) == ["usa_rocket_infantry"], "BR7 vehicles worth exactly 70 %% of army value (2,100 of 3,000; collectors are no army) end the hold: the barracks buys, got %s" % [_produced(met)])
	var short: RefCounted = _br7(500, BASE, 5)
	_around(short, SEAT, Vector2(MapData.start_cell(short.map_data(), SEAT)) + Vector2(-6.5, 0.5), "usa_light_vehicle", 3)
	stock(short, SEAT, "usa_builder", 1)
	runner.check(_decide_br7(short).is_empty(), "BR7 2,100 of 3,225 is below 70 %% in integer credits (a builder is no vehicle): the hold stands, got %s" % [_produced(short)])
	return true

# Decision ticks of seat 2 at which it ordered production, up to the tick limit.
func _buys(sim: RefCounted, until: int) -> Array:
	var ticks: Array = []
	while sim.tick() < until:
		if Skirmish.decides(sim.tick(), SEAT) and not _decide_br7(sim).is_empty(): ticks.append(sim.tick())
		sim.step()
	return ticks

func test_br7_hold_lapses_after_hold_lapse_without_income(runner) -> bool:
	var sim: RefCounted = _br7(800, BASE, 2)
	var first: int = Skirmish.next_decision(-1, SEAT)
	var ticks: Array = _buys(sim, first + 2 * Skirmish.HOLD_LAPSE + 60)
	runner.check(ticks == [first + Skirmish.HOLD_LAPSE, first + 2 * Skirmish.HOLD_LAPSE + 30], "BR7 without income the hold lapses HOLD_LAPSE ticks after the first held decision, the barracks buys once, and the hold starts again for another HOLD_LAPSE, got %s from %d" % [ticks, first])
	return true

func test_br7_hold_kept_while_income_rises(runner) -> bool:
	var sim: RefCounted = _br7(500, ["usa_power_plant", "usa_supply_center", "usa_barracks"], 2)
	stock(sim, SEAT, "usa_builder", 1)
	var collectors: Array = stock(sim, SEAT, "usa_collector", 1)
	var depot: Vector2 = Vector2(MapData.start_cell(sim.map_data(), SEAT))
	var sources: Array = sim.snapshot().sources
	sources.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return depot.distance_squared_to(Vector2(a.origin[0], a.origin[1])) < depot.distance_squared_to(Vector2(b.origin[0], b.origin[1])))
	sim.issue_command({"type": "gather", "entity_ids": collectors, "source_id": sources[0].id, "tick": 0, "player": SEAT, "sequence": sim.last_sequence(SEAT) + 1})
	var placed: int = -1
	var trained: int = -1
	while sim.tick() < 9000 and placed < 0:
		if Skirmish.decides(sim.tick(), SEAT):
			Skirmish.decide(sim, SEAT, 0)
			for command: Dictionary in sim.snapshot().pending_commands:
				if command.player != SEAT: continue
				if command.type == "build" and command.building_kind == "usa_factory": placed = sim.tick()
				if command.type == "produce" and trained < 0 and not Registry.collects(command.unit_kind).size(): trained = sim.tick()
		sim.step()
	runner.check(placed > Skirmish.HOLD_LAPSE and (trained < 0 or trained > placed), "BR7 while credits keep rising for longer than HOLD_LAPSE the rebuild hold does not lapse: the factory is placed (tick %d) before the barracks trains (tick %d)" % [placed, trained])
	return true

func test_br7_lowest_factory_id_buys(runner) -> bool:
	var sim: RefCounted = _br7(1400, BASE + ["usa_factory"], 2)
	stock(sim, SEAT, "usa_collector", 3)
	var factories: Array = sim.snapshot().buildings.filter(func(building: Dictionary) -> bool: return building.owner == SEAT and building.kind == "usa_factory").map(func(building: Dictionary) -> int: return building.id)
	_decide_br7(sim)
	var orders: Array = _produced(sim)
	runner.check(factories.size() == 2 and orders.size() == 1 and orders[0].building_id == factories.min(), "BR7 of two idle factories the lowest building id buys; the other, short of its pick, holds the 500 left from the barracks, factories %s, got %s" % [factories, orders])
	return true

func test_br7_rebuild_hold_while_builder_lives(runner) -> bool:
	var base := ["usa_power_plant", "usa_supply_center", "usa_barracks"]
	var sim: RefCounted = _br7(1500, base, 2)
	stock(sim, SEAT, "usa_builder", 1)
	stock(sim, SEAT, "usa_collector", 3)
	runner.check(_decide_br7(sim).is_empty(), "BR7 with the builder alive and the factory the first missing building, the barracks holds the credits, got %s" % [_produced(sim)])
	var no_builder: RefCounted = _br7(1500, base, 2)
	stock(no_builder, SEAT, "usa_collector", 3)
	runner.check(_decide_br7(no_builder) == ["usa_rocket_infantry"], "BR7 without a builder there is no rebuild hold, got %s" % [_produced(no_builder)])
	var earlier: RefCounted = _br7(1100, ["usa_power_plant", "usa_barracks"], 2)
	stock(earlier, SEAT, "usa_builder", 1)
	runner.check(_decide_br7(earlier) == ["usa_rocket_infantry"], "BR7 with an earlier building missing (supply centre) there is no rebuild hold, got %s" % [_produced(earlier)])
	return true

func test_br7_rebuild_hold_only_while_short_of_the_price(runner) -> bool:
	var sim: RefCounted = _br7(2500, ["usa_power_plant", "usa_supply_center", "usa_barracks"], 2)
	stock(sim, SEAT, "usa_builder", 1)
	stock(sim, SEAT, "usa_collector", 3)
	var slot: Vector2i = MapData.slot(sim.map_data(), SEAT, "usa_factory")
	var blocker: int = sim.spawn(SEAT, Vector2(slot) + Vector2(1.5, 1.5), "usa_rifle_infantry")
	var kinds: Array = _decide_br7(sim)
	var built: Array = sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "build")
	runner.check(blocker >= 0 and built.is_empty(), "BR7 premise: a unit on the factory slot refuses the rebuild, got %s" % [built])
	runner.check(kinds == ["usa_rocket_infantry"], "BR7 with 2,500 credits, above the factory's 2,000, price is not what stops the rebuild: no hold, the barracks buys, got %s" % [_produced(sim)])
	return true

func test_br7_factory_refused_for_another_reason_does_not_hold(runner) -> bool:
	var sim: RefCounted = _br7(1100, ["usa_power_plant", "usa_barracks", "usa_factory"], 2)
	runner.check(_decide_br7(sim) == ["usa_rocket_infantry"], "BR7 a factory refused for its missing supply centre with 1,100 credits, above the tank's 900, holds nothing: the barracks buys, got %s" % [_produced(sim)])
	return true

func _queue_head(sim: RefCounted, kind: String) -> Dictionary:
	for building: Dictionary in sim.snapshot().buildings:
		if building.owner == SEAT and building.kind == kind and not building.queue.is_empty(): return {"building_id": building.id, "production_id": building.queue[0].id}
	return {}

func test_br7_lapse_clock_sees_income_after_a_buy(runner) -> bool:
	var sim: RefCounted = _br7(1500, ["usa_power_plant", "usa_supply_center", "usa_barracks"], 2)
	stock(sim, SEAT, "usa_builder", 1)
	stock(sim, SEAT, "usa_collector", 2)
	var first: int = Skirmish.next_decision(-1, SEAT)
	while sim.tick() < first: sim.step()
	var bought: Array = _decide_br7(sim)
	sim.step()
	var order: Dictionary = _queue_head(sim, "usa_supply_center")
	stock(sim, SEAT, "usa_collector", 1)
	var cancel: Dictionary = sim.issue_command({"type": "cancel_production", "building_id": order.get("building_id", -1), "production_id": order.get("production_id", -1), "tick": sim.tick(), "player": SEAT, "sequence": sim.last_sequence(SEAT) + 1})
	sim.step()
	runner.check(bought == ["usa_collector"] and cancel.ok and _credits(sim) == 1500, "BR7 premise: the first held decision buys a collector and its refund brings back 1,200 credits, got %s, %s, %d" % [bought, cancel, _credits(sim)])
	var trained: int = -1
	while sim.tick() < first + Skirmish.HOLD_LAPSE + 2 * Skirmish.DECISION_TICKS and trained < 0:
		if Skirmish.decides(sim.tick(), SEAT) and _decide_br7(sim).has("usa_rocket_infantry"): trained = sim.tick()
		sim.step()
	runner.check(trained == first + Skirmish.HOLD_LAPSE + Skirmish.DECISION_TICKS, "BR7 income equal to the collector's price is still income: the lapse clock restarts at the next held decision and the barracks buys at tick %d, got %d" % [first + Skirmish.HOLD_LAPSE + Skirmish.DECISION_TICKS, trained])
	return true

const HEAVY_BASE := ["usa_power_plant", "usa_supply_center", "usa_barracks", "usa_factory", "usa_heavy_factory"]
const LINE_FIRST_TANK_TICK: int = 2402
const HEAVY_RUN_TICKS: int = 18000
const HEAVY_WAIT_TICKS: int = 1800

func _builds(sim: RefCounted) -> Array:
	return sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "build").map(func(command: Dictionary) -> String: return command.building_kind)

func test_heavy_building_waits_for_wave_zero(runner) -> bool:
	var early: RefCounted = _br7(5000, BASE, 2, true)
	stock(early, SEAT, "usa_builder", 1)
	_decide_br7(early)
	runner.check(_builds(early).is_empty(), "BR9 before the team's wave 0 has launched the bot does not start the heavy building, though its builder is idle and it holds 5,000, got %s" % [_builds(early)])
	var later: RefCounted = _br7(5000, BASE, 2)
	stock(later, SEAT, "usa_builder", 1)
	_decide_br7(later)
	runner.check(_builds(later) == ["usa_heavy_factory"], "BR9 once wave 0 has launched the heavy building is the next build, got %s" % [_builds(later)])
	return true

func test_lone_bot_first_tank_as_before_heavies(runner) -> bool:
	var sim = Skirmish.create()
	var first: int = -1
	while first < 0 and sim.tick() < Skirmish.FIRST_WAVE_TICK:
		Skirmish.issue_opponent(sim)
		sim.step()
		if sim.snapshot().entities.any(func(unit: Dictionary) -> bool: return unit.owner == SEAT and unit.kind == "usa_tank"): first = sim.tick()
	runner.check(first == LINE_FIRST_TANK_TICK, "BR9 a lone USA bot's first tank stands at tick %d, as before the heavy building existed, got %d" % [LINE_FIRST_TANK_TICK, first])
	return true

func test_factory_class_buys_heavy_every_third(runner) -> bool:
	var sim: RefCounted = _br7(20000, HEAVY_BASE, 2)
	stock(sim, SEAT, "usa_collector", 3)
	var bought: Array = []
	while sim.tick() < 4000 and bought.size() < 6:
		if Skirmish.decides(sim.tick(), SEAT): bought.append_array(_decide_br7(sim).filter(func(kind: String) -> bool: return Registry.kind(kind).get("class", "") == "vehicle"))
		sim.step()
	runner.check(bought.slice(0, 6) == ["usa_heavy_tank", "usa_tank", "usa_light_vehicle", "usa_heavy_tank", "usa_tank", "usa_light_vehicle"], "BR9 once the heavy building stands the heavy is due first, then two line vehicles (least owned) per heavy, the building not due waiting, got %s" % [bought])
	return true

# A lone USA bot against an idle seat; its waves are removed at launch (_play) so the idle seat survives. Vehicles are listed in the order they first stand.
func test_lone_bot_buys_heavies_after_its_building(runner) -> bool:
	var sim = Skirmish.create()
	var rec: Dictionary = _log()
	var placed: int = -1
	var done: int = -1
	var seen := {}
	var vehicles: Array = []
	while sim.tick() < HEAVY_RUN_TICKS and not sim.match_over():
		_play(sim, rec, sim.tick() + Skirmish.DECISION_TICKS)
		var snap: Dictionary = sim.snapshot()
		for building: Dictionary in snap.buildings:
			if building.owner != SEAT or building.kind != "usa_heavy_factory": continue
			if placed < 0: placed = sim.tick()
			if done < 0 and building.completed: done = sim.tick()
		for unit: Dictionary in snap.entities:
			if unit.owner != SEAT or seen.has(unit.id) or Registry.kind(unit.kind).get("class", "") != "vehicle" or Registry.is_builder(unit.kind) or not Registry.collects(unit.kind).is_empty(): continue
			seen[unit.id] = true
			vehicles.append([sim.tick(), unit.kind])
	var launched: int = rec.launches[0].tick if not rec.launches.is_empty() else -1
	var after: Array = vehicles.filter(func(entry: Array) -> bool: return entry[0] > done).map(func(entry: Array) -> String: return entry[1])
	runner.check(sim.tick() >= HEAVY_RUN_TICKS and launched > 0 and placed > launched and done > placed, "BR9 the heavy building is placed after wave 0 left (tick %d) and finished, got placed %d, done %d, run to %d" % [launched, placed, done, sim.tick()])
	var first: Array = vehicles.filter(func(entry: Array) -> bool: return entry[1] == "usa_heavy_tank")
	runner.check(not first.is_empty() and first[0][0] - done <= HEAVY_WAIT_TICKS, "BR9 the first heavy stands within %d ticks of its building, got %s, building done at %d" % [HEAVY_WAIT_TICKS, first.slice(0, 1), done])
	runner.check(after.size() >= 6 and absi(after.count("usa_heavy_tank") * 3 - after.size()) <= 2, "BR9 from then on about one vehicle in three is a heavy, got %s" % [after])
	return true

func test_factory_waits_for_heavy_pick(runner) -> bool:
	var sim: RefCounted = _br7(1000, HEAVY_BASE, 4)
	stock(sim, SEAT, "usa_collector", 3)
	stock(sim, SEAT, "usa_tank", 1)
	stock(sim, SEAT, "usa_light_vehicle", 1)
	runner.check(_decide_br7(sim).is_empty(), "BR9 with the heavy the pick and 1,000 credits, short of its 1,100 but enough for a tank, nothing is bought: the bot saves for the heavy, got %s" % [_produced(sim)])
	return true

# Four scouts (2.4 cells/s) and riflemen (0.8) launched as one wave; the scouts pull ahead.
func _split(sim: RefCounted, rec: Dictionary) -> Array:
	_ready(sim, "usa_light_vehicle", 4)
	_ready(sim, "usa_rifle_infantry", 12)
	while rec.launches.is_empty() and sim.tick() < 200: _run_to(sim, rec, sim.tick())
	return rec.launches[0].ids

func _kind_of(sim: RefCounted, ids: Array, kind: String) -> Array:
	return ids.filter(func(id: int) -> bool: return _unit(sim, id).get("kind", "") == kind)

func _pace_max(sim: RefCounted, rec: Dictionary, ids: Array, ticks: int) -> float:
	var fastest: float = 0.0
	for _tick in range(ticks):
		var before: Array = ids.map(func(id: int) -> Vector2: return _where(sim, id))
		_run_to(sim, rec, sim.tick())
		for i in range(ids.size()): fastest = maxf(fastest, before[i].distance_to(_where(sim, ids[i])) * 30.0)
	return fastest

func test_br8_wave_marches_at_its_slowest_speed(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _split(sim, rec)
	var scouts: Array = _kind_of(sim, ids, "usa_light_vehicle")
	var slowest: float = Registry.kind("usa_rifle_infantry").speed
	runner.check(rec.launches[0].group and ids.all(func(id: int) -> bool: return _unit(sim, id).get("group_speed") == slowest), "BR8 a wave leaves with the group-speed order: every unit's cap is its slowest member's speed %s, got %s" % [slowest, rec.launches[0]])
	var pace: float = _pace_max(sim, rec, scouts, 300)
	runner.check(pace > 0.0 and pace <= slowest + 1e-3, "BR8 the wave's scouts march at the riflemen's pace, got %s" % pace)
	runner.check(_orders_after(rec, rec.launches[0].tick).filter(func(row: Dictionary) -> bool: return row.ids.any(func(id: int) -> bool: return ids.has(id))).is_empty(), "BR8 the bot sends a marching wave no further order, got %s" % [_orders_after(rec, rec.launches[0].tick)])
	var team = _crown()
	stock(team, A, "usa_tank", 3)
	stock(team, B, "usa_tank", 8)
	var team_rec: Dictionary = _log()
	_both(team, team_rec, DUE + 2 * Skirmish.DECISION_TICKS)
	runner.check(team_rec.launches.size() == 2 and team_rec.launches.all(func(row: Dictionary) -> bool: return row.group), "BR8 the launcher's and the joiner's parts of a team wave both carry the group-speed order, got %s" % [team_rec.launches])
	return true

func test_br8_detour_goes_uncapped_and_the_return_is_capped(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec)
	var detour: Array = _orders_at(rec, scene.first)
	runner.check(detour.size() == 1 and detour[0].target == scene.battery and not detour[0].group, "BR8 a detour order carries no group-speed flag, got %s" % [detour])
	runner.check(scene.ids.all(func(id: int) -> bool: return not _unit(sim, id).has("group_speed")), "BR8 a detouring unit has no cap")
	_run_to(sim, rec, scene.first + Skirmish.DETOUR_CALM)
	var back: Array = _orders_at(rec, scene.first + Skirmish.DETOUR_CALM)
	runner.check(back.size() == 1 and back[0].target == scene.objective and back[0].group, "BR8 the order back to the objective carries the group-speed flag, got %s" % [back])
	return true

const ARMY_KINDS := ["usa_rifle_infantry", "usa_rocket_infantry", "usa_tank", "usa_light_vehicle"]
const PRODUCER_CODES := {"usa_barracks": "B", "usa_factory": "F"}

func _lone_bot(tanks: int, riflemen: int = 0) -> RefCounted:
	var sim: RefCounted = Economy.reveal(Skirmish.create(true, "ai", {1: "usa", 2: "usa"}))
	stock(sim, SEAT, "usa_tank", tanks)
	stock(sim, SEAT, "usa_rifle_infantry", riflemen)
	return sim

func _army(sim: RefCounted) -> Array:
	return sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.owner == SEAT and ARMY_KINDS.has(unit.kind))

func _credits(sim: RefCounted) -> int:
	for entry: Dictionary in sim.snapshot().players:
		if entry.id == SEAT: return entry.credits
	return -1

# One entry per finished army producer, by id: its code and the head of its queue, "-" when idle.
func _producer_entries(sim: RefCounted) -> Array:
	var entries: Array = []
	for building: Dictionary in sim.snapshot().buildings:
		if building.owner != SEAT or not building.completed or not PRODUCER_CODES.has(building.kind): continue
		entries.append("%s:%s" % [PRODUCER_CODES[building.kind], Registry.kind(building.queue[0].kind).display_name if not building.queue.is_empty() else "-"])
	return entries

func _decide_to(sim: RefCounted, tick: int) -> void:
	while sim.tick() < tick:
		Skirmish.issue_opponent(sim, SEAT)
		sim.step()

func _grouped(value: int) -> String:
	return "%d,%03d" % [floori(value / 1000.0), value % 1000] if value >= 1000 else str(value)

func _bot_line(sim: RefCounted) -> String:
	var lines: PackedStringArray = Skirmish.debug_lines(sim, [SEAT])
	return lines[0] if lines.size() == 1 else ""

func _objective_row(sim: RefCounted) -> Dictionary:
	for row: Dictionary in sim.bot_state().buildings:
		if row.id == _memory(sim).objective: return row
	return {}

func test_bot_line_shows_each_field(runner) -> bool:
	var sim: RefCounted = _lone_bot(12)
	_decide_to(sim, 65)
	var plain: int = Skirmish.WAVE_SIZES[0] * Skirmish.faction_unit_cost("usa")
	var expected: String = "Bot 2 usa | W0 in 178s | ready 10,800/%s | home 0i/12v | $%s | - | ->none" % [_grouped(plain), _grouped(_credits(sim))]
	runner.check(_bot_line(sim) == expected, "BL1 before the first wave the line reads '%s' (5335 ticks to due round up to 178 s, no army producer yet, no objective), got '%s'" % [expected, _bot_line(sim)])
	return true

func test_bot_line_after_launch_counts_exactly(runner) -> bool:
	var sim: RefCounted = _lone_bot(12, 6)
	var stocked: Array = _army(sim).map(func(unit: Dictionary) -> int: return unit.id)
	var rec: Dictionary = _log()
	_play(sim, rec, Skirmish.FIRST_WAVE_TICK - 5)
	for unit: Dictionary in _army(sim):
		if not stocked.has(unit.id): sim.remove_object(unit.id)
	_play(sim, rec, Skirmish.FIRST_WAVE_TICK + 2 * Skirmish.DECISION_TICKS)
	while _producer_entries(sim).all(func(entry: String) -> bool: return entry.ends_with(":-")) and sim.tick() < Skirmish.FIRST_WAVE_TICK + 6000:
		_play(sim, rec, sim.tick() + Skirmish.DECISION_TICKS)
	var home: Array = _army(sim)
	var vehicles: int = home.filter(func(unit: Dictionary) -> bool: return Registry.kind(unit.kind).get("class", "") == "vehicle").size()
	var ready: int = 0
	for unit: Dictionary in home: ready += Skirmish.unit_cost(unit.kind)
	var due: int = _memory(sim).due
	runner.check((due - sim.tick()) % Skirmish.TICKS_PER_SECOND != 0, "BL1 the timer check needs a tick that is not a whole second from due")
	var heads: Array = _producer_entries(sim).filter(func(entry: String) -> bool: return not entry.ends_with(":-"))
	runner.check(rec.launches.size() == 1 and heads.size() == 1, "BL1 setup: wave 0 left once and one army producer holds a queue, got %s and %s" % [rec.launches.size(), heads])
	var goal: Dictionary = _objective_row(sim)
	var expected: String = "Bot 2 usa | W1 in %ds | ready %s/%s | home %di/%dv | $%s | %s | ->%s#%d" % [ceili((due - sim.tick()) / 30.0), _grouped(ready), _grouped(12 * Skirmish.faction_unit_cost("usa")), home.size() - vehicles, vehicles, _grouped(_credits(sim)), " ".join(_producer_entries(sim)), Registry.kind(goal.kind).display_name, goal.id]
	runner.check(_bot_line(sim) == expected, "BL1 after the launch the line reads '%s', got '%s'" % [expected, _bot_line(sim)])
	return true

func test_bot_line_late_and_gone(runner) -> bool:
	var sim: RefCounted = _lone_bot(0)
	_decide_to(sim, 65)
	# team_memory returns a copy; a past due or a vanished objective needs the live clock.
	var clock: Dictionary = sim.get_meta(Skirmish.BOT_TEAM_META)[SEAT]
	clock.due = sim.tick() - 100
	runner.check(_bot_line(sim).contains(" | W0 late 3/60s | "), "BL1 100 ticks past due reads 'late 3/60s', got '%s'" % _bot_line(sim))
	clock.due = sim.tick() - 2200
	runner.check(_bot_line(sim).contains(" | W0 late 73/60s | "), "BL1 the late counter keeps rising past the 60 s wait cap, got '%s'" % _bot_line(sim))
	clock.objective = 424242
	runner.check(_bot_line(sim).ends_with(" | ->#424242 gone"), "BL1 an objective that no longer exists reads 'gone', got '%s'" % _bot_line(sim))
	return true

func test_bot_line_leaves_state_and_memory(runner) -> bool:
	var fresh: RefCounted = Skirmish.create(true, "ai", {1: "usa", 2: "usa"})
	runner.check(Skirmish.debug_lines(fresh, [SEAT]).is_empty() and not fresh.has_meta(Skirmish.BOT_META) and not fresh.has_meta(Skirmish.BOT_TEAM_META), "BL2 a simulation no bot has decided in gives no line and no memory")
	var sim: RefCounted = _lone_bot(12)
	_decide_to(sim, Skirmish.FIRST_WAVE_TICK + 2 * Skirmish.DECISION_TICKS)
	var digest: String = StateHash.digest(sim.snapshot())
	var memory: String = var_to_str(sim.get_meta(Skirmish.BOT_META)) + var_to_str(sim.get_meta(Skirmish.BOT_TEAM_META))
	var lines: PackedStringArray = Skirmish.debug_lines(sim, [1, SEAT, 7])
	runner.check(lines.size() == 1 and lines[0].begins_with("Bot 2 "), "BL2 only the bot seat gets a line, got %s" % [lines])
	runner.check(StateHash.digest(sim.snapshot()) == digest, "BL2 reading the line leaves the digest alone")
	runner.check(var_to_str(sim.get_meta(Skirmish.BOT_META)) + var_to_str(sim.get_meta(Skirmish.BOT_TEAM_META)) == memory, "BL2 reading the line leaves both bot memories alone")
	return true

func test_bot_line_counts_ready_against_guarded_target(runner) -> bool:
	var plain: RefCounted = _guarded([], false)
	_second_wave(plain, 0, 0)
	var guarded: RefCounted = _guarded([NEAR_OBJECTIVE], false)
	_second_wave(guarded, 0, 0)
	var mean: int = Skirmish.faction_unit_cost("usa")
	var without: int = Skirmish.WAVE_SIZES[1] * mean
	var raised: int = without + Skirmish.DEF_UNITS * mean
	runner.check(_bot_line(plain).contains("/%s | " % _grouped(without)), "BL3 no defence: wave 1 shows the plain target %d, got '%s'" % [without, _bot_line(plain)])
	runner.check(_bot_line(guarded).contains("/%s | " % _grouped(raised)), "BL3 one finished defence on the way raises the shown target by DEF_UNITS x unit cost to %d, got '%s'" % [raised, _bot_line(guarded)])
	return true

# P25 step 1, fight back: a hurt wave turns on the enemies that can shoot it.
const SWITCH_CAP: int = 300
const HUB := "frc_defence"

func _hub(sim: RefCounted, at: Vector2) -> int:
	return Economy.add_completed(sim, 1, HUB, Vector2i(floori(at.x), floori(at.y)))

# Steps through the decision at `until` with the held objects at full hit points; returns how many shots the hubs fired.
func _hold(sim: RefCounted, rec: Dictionary, until: int, held: Array, hubs: Array) -> int:
	var shots: int = 0
	while sim.tick() <= until:
		for id: int in held: Economy.set_hp(sim, id, Registry.kind(Economy.object(sim, id).kind).max_hp)
		_run_to(sim, rec, sim.tick())
		for event: Dictionary in sim.combat_events():
			if event.type == "shot" and hubs.has(event.attacker_id): shots += 1
	return shots

# Distance from the cell centre of a building to the nearest and the farthest of the units.
func _spread(sim: RefCounted, ids: Array, building: int) -> Vector2:
	var origin: Array = Economy.object(sim, building).origin
	var at := Vector2(origin[0] + 0.5, origin[1] + 0.5)
	var gaps: Array = ids.map(func(id: int) -> float: return _where(sim, id).distance_to(at))
	return Vector2(gaps.min(), gaps.max())

# Distance the detour score counts: to a unit, or to the nearest cell of a building.
func _gap(sim: RefCounted, at: Vector2, id: int) -> float:
	return sqrt(Combat.distance_squared(at, Economy.object(sim, id)))

# A hurt wave detouring onto an enemy tank that stands `reach` cells off (8 unless a test needs it farther, so no other enemy covers it) and is kept alive.
func _held_detour(sim: RefCounted, rec: Dictionary, reach: float = 8.0) -> Dictionary:
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var tank: int = _foe(sim, "usa_tank", hurt + Vector2(0, reach))
	var first: int = launch.tick + Skirmish.DECISION_TICKS
	_hold(sim, rec, first, [tank], [])
	return {"ids": ids, "tank": tank, "first": first, "on_tank": _orders_at(rec, first)}

func _on_the_tank(runner, scene: Dictionary, tag: String) -> void:
	runner.check(scene.on_tank.size() == 1 and scene.on_tank[0].target == scene.tank, "%s premise: the hurt wave detours onto the enemy tank, got %s" % [tag, scene.on_tank])

func test_fight_back_detour_turns_on_a_shooter_after_the_switch_cap(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _held_detour(sim, rec)
	runner.check(sim.snapshot().players.all(func(row: Dictionary) -> bool: return row.controller == "human"), "P25a premise: both seats run human unit rules")
	_on_the_tank(runner, scene, "P25a")
	var hub: int = _hub(sim, _mean(sim, scene.ids) + Vector2(0, -2))
	var cap_ends: int = scene.first + SWITCH_CAP
	var shots: int = _hold(sim, rec, cap_ends, [scene.tank, hub], [hub])
	var order: Array = _orders_at(rec, cap_ends)
	runner.check(shots > 0 and not _gone(sim, scene.tank), "P25a premise: the Tunnel Hub shoots the wave and the tank lives, got %d shots" % shots)
	runner.check(_orders_after(rec, scene.first).filter(func(row: Dictionary) -> bool: return row.tick < cap_ends).is_empty(), "P25a the wave stays on the tank until the switch cap ends, got %s" % [_orders_after(rec, scene.first)])
	runner.check(order.size() == 1 and order[0].target == hub and order[0].ids == scene.ids, "P25a at the first decision %d ticks after the detour began a hit wave turns on the Tunnel Hub that shoots it, got %s" % [SWITCH_CAP, order])
	return true

func test_fight_back_second_shooter_within_the_cap_keeps_the_target(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _held_detour(sim, rec)
	var first_hub: int = _hub(sim, _mean(sim, scene.ids) + Vector2(6, -2))
	var switch_at: int = scene.first + SWITCH_CAP
	_hold(sim, rec, switch_at, [scene.tank, first_hub], [first_hub])
	var switched: Array = _orders_at(rec, switch_at)
	runner.check(switched.size() == 1 and switched[0].target == first_hub, "P25b premise: the wave switched to the first Tunnel Hub, got %s" % [switched])
	var centre: Vector2 = _mean(sim, scene.ids)
	var second: int = _hub(sim, centre + Vector2(0, -2))
	runner.check(_gap(sim, centre, second) < 4.0 and _gap(sim, centre, first_hub) >= 4.0, "P25b premise: from the wave's centre the second hub is in a nearer score band (under 4 cells) than the first (4 or more), got %.2f and %.2f" % [_gap(sim, centre, second), _gap(sim, centre, first_hub)])
	var shots: int = _hold(sim, rec, switch_at + SWITCH_CAP - Skirmish.DECISION_TICKS, [scene.tank, first_hub, second], [second])
	runner.check(shots > 0, "P25b premise: the second Tunnel Hub shoots the wave, got %d shots" % shots)
	runner.check(_orders_after(rec, switch_at).is_empty(), "P25b a second, better-scored shooter's hit within %d ticks of the switch leaves the order on the current target, got %s" % [SWITCH_CAP, _orders_after(rec, switch_at)])
	var next_cap: int = switch_at + SWITCH_CAP
	_hold(sim, rec, next_cap, [scene.tank, first_hub, second], [second])
	var again: Array = _orders_at(rec, next_cap)
	runner.check(again.size() == 1 and again[0].target == second and again[0].ids == scene.ids, "P25b at the next cap the wave switches to the second hub, got %s" % [again])
	return true

func test_fight_back_an_unfinished_defence_is_never_a_detour(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	Economy.add_completed(sim, 1, "usa_power_plant", Vector2i(1, 29))
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var cell := Vector2i((_where(sim, ids[0]) + Vector2(0, 6)).floor())
	var builder: int = sim.spawn(1, Vector2(cell) + Vector2(0.5, 1.5), "usa_builder")
	var started: Dictionary = Economy.send(sim, {"type": "build", "player": 1, "builder_id": builder, "building_kind": "usa_defence", "origin": [cell.x, cell.y]})
	_run_to(sim, rec, launch.tick + 2 * Skirmish.DECISION_TICKS - 1)
	sim.remove_object(builder)
	var site: Array = sim.snapshot().buildings.filter(func(row: Dictionary) -> bool: return row.kind == "usa_defence")
	runner.check(started.ok and site.size() == 1 and not site[0].completed, "P25u premise: the enemy has an unfinished Missile Battery at %s, got %s %s" % [cell, started, site])
	if site.size() != 1: return true
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var wounded: int = sim.tick()
	runner.check(_gap(sim, hurt, site[0].id) <= Skirmish.DETOUR_REACH and Combat.edge_gap(_unit(sim, ids[0]), site[0]) <= Combat.reach_of("usa_defence"), "P25u premise: the site is within reach of the hurt tank and within DETOUR_REACH of it, got gap %.2f" % _gap(sim, hurt, site[0].id))
	_run_to(sim, rec, wounded + 2 * Skirmish.DECISION_TICKS)
	var orders: Array = _orders_after(rec, wounded).filter(func(row: Dictionary) -> bool: return row.ids == ids)
	runner.check(orders.is_empty(), "P25u a hit wave does not turn on a defence that is still a building site, got %s for the site %d" % [orders, site[0].id])
	return true

# A battery without power cannot fire; the bot sees only that it is armed and what its weapon reaches.
func test_fight_back_shooter_beats_a_nearer_enemy_that_cannot_reach(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var hurt: Vector2 = _wound(sim, [ids])[0]
	var near: int = _foe(sim, "usa_light_vehicle", hurt + Vector2(0, -7.6))
	var shooter: int = Economy.add_completed(sim, 1, "usa_defence", Vector2i(floori(hurt.x), floori(hurt.y + 10.4)))
	var first: int = launch.tick + Skirmish.DECISION_TICKS
	_run_to(sim, rec, first)
	var from_near: float = _where(sim, ids[0]).distance_to(_where(sim, near))
	var from_shooter: float = _spread(sim, [ids[0]], shooter).x
	runner.check(near >= 0 and shooter >= 0 and from_near > 7.3 and from_near < 8.2 and from_shooter > 9.7 and from_shooter < 10.3, "P25c premise: the scout car stands 7.3 to 8.2 cells off the hurt tank (its weapon reaches 6), the battery 9.7 to 10.3 (in reach only edge to edge), got %.2f and %.2f" % [from_near, from_shooter])
	var at: Vector2 = _where(sim, ids[0])
	runner.check(_gap(sim, at, near) >= 4.0 and _gap(sim, at, near) < 8.0 and _gap(sim, at, shooter) >= 8.0 and _gap(sim, at, shooter) < 12.0 and near < shooter, "P25c premise: today's score ties car (28 - 1) and battery (29 - 2) at 27 and the car wins on its lower id, so the test is red for the rule, got %.2f and %.2f" % [_gap(sim, at, near), _gap(sim, at, shooter)])
	var order: Array = _orders_at(rec, first)
	runner.check(order.size() == 1 and order[0].target == shooter and order[0].ids == ids, "P25c a hit wave takes the armed enemy whose weapon reaches the hurt unit, not the nearer scout car whose weapon reaches none, got %s" % [order])
	return true

# Under fog: a hurt wave of `kind` units, a Tunnel Hub shooting it from the north, a scout car the bot team sees from the south.
func _fogged_hit(kind: String) -> Dictionary:
	var sim: RefCounted = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000, "human", 11)
	sim.add_player(SEAT, 0, "human", 12)
	sim.spawn(SEAT, Vector2(46.5, 28.5), "usa_builder")
	sim.spawn(SEAT, Vector2(8.5, 8.5), "usa_builder")
	Economy.add_completed(sim, SEAT, "usa_command_center", Vector2i(40, 26))
	Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	var rec: Dictionary = _log()
	var ids: Array = _ready(sim, kind, 5)
	while rec.launches.is_empty() and sim.tick() < 200: _run_to(sim, rec, sim.tick())
	var hub: int = _hub(sim, Vector2(41.5, 4.5))
	var car: int = _foe(sim, "usa_light_vehicle", Vector2(43.5, 18.5))
	var first: int = rec.launches[0].tick + Skirmish.DECISION_TICKS
	var shots: int = _hold(sim, rec, first + 2 * Skirmish.DECISION_TICKS, [], [hub])
	var seen: Array = sim.bot_state(SEAT).buildings.map(func(row: Dictionary) -> int: return row.id)
	return {"hub": hub, "car": car, "shots": shots, "hub_seen": seen.has(hub), "orders": _orders_after(rec, rec.launches[0].tick).map(func(row: Dictionary) -> int: return row.target), "ids": ids}

func test_fight_back_shooter_in_fog_is_never_named(runner) -> bool:
	var clear: Dictionary = _fogged_hit("usa_tank")
	runner.check(clear.shots > 0 and clear.hub_seen and clear.orders.has(clear.hub), "P25d control: a Tunnel Hub the bot team sees, shooting its wave, is named, got %s" % [clear])
	var row: Dictionary = Registry.kind("usa_tank").duplicate(true)
	row.sight = 2
	row.erase("vision")
	Registry.add_test_kind("x_blind_tank", row)
	var blind: Dictionary = _fogged_hit("x_blind_tank")
	Registry.clear_test_kinds()
	runner.check(blind.shots > 0 and not blind.hub_seen, "P25d premise: the Tunnel Hub shoots the wave and stays outside bot_state, got %s" % [blind])
	runner.check(blind.orders.has(blind.car) and not blind.orders.has(blind.hub), "P25d a shooter outside bot_state is never named; the wave takes the scout car it sees, got %s" % [blind])
	return true

func _aims_at(sim: RefCounted, id: int, ids: Array) -> bool:
	var state: Dictionary = sim.bot_state(SEAT)
	for row: Dictionary in state.entities + state.buildings:
		if row.id == id: return row.get("combat") != null and ids.has(row.combat.target_id)
	return false

func _hurt_wave(sim: RefCounted, rec: Dictionary) -> Dictionary:
	var ids: Array = _marching(sim, rec)
	var hurt: Vector2 = _wound(sim, [ids])[0]
	return {"ids": ids, "hurt": hurt, "first": rec.launches[0].tick + Skirmish.DECISION_TICKS}

func _strike(sim: RefCounted, id: int, target: int) -> void:
	Economy.send(sim, {"type": "attack", "entity_ids": [id], "target_id": target})

func test_fight_back_attacker_beats_a_better_scored_enemy_that_is_not_targeting_the_wave(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _hurt_wave(sim, rec)
	var decoy: int = _dark_battery(sim, scene.hurt + Vector2(0, -2.5))
	var attacker: int = _foe(sim, "usa_tank", scene.hurt + Vector2(0, 6))
	_strike(sim, attacker, scene.ids[0])
	_hold(sim, rec, scene.first - 1, [attacker], [])
	var at: Vector2 = _where(sim, scene.ids[0])
	runner.check(_aims_at(sim, attacker, scene.ids) and not _aims_at(sim, decoy, scene.ids), "P25e premise: the tank aims at the wave and the dark battery does not")
	runner.check(_gap(sim, at, decoy) < 4.0 and _gap(sim, at, attacker) >= 4.0 and _gap(sim, at, attacker) < 8.0, "P25e premise: today's score favours the battery (29) over the tank (27), got %.2f and %.2f" % [_gap(sim, at, decoy), _gap(sim, at, attacker)])
	_hold(sim, rec, scene.first, [attacker], [])
	var order: Array = _orders_at(rec, scene.first)
	runner.check(order.size() == 1 and order[0].target == attacker and order[0].ids == scene.ids, "P25e a hit wave takes the enemy that aims at it, not a better-scored enemy that does not, got %s" % [order])
	return true

func test_fight_back_defence_beats_a_unit_among_attackers(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _hurt_wave(sim, rec)
	var unit: int = _foe(sim, "usa_tank", scene.hurt + Vector2(-2, 0))
	_strike(sim, unit, scene.ids[0])
	var hub: int = _hub(sim, scene.hurt + Vector2(0, -5.5))
	Economy.send(sim, {"type": "defence_attack", "building_id": hub, "target_id": scene.ids[0]})
	var shots: int = _hold(sim, rec, scene.first - 1, [unit], [hub])
	var at: Vector2 = _where(sim, scene.ids[0])
	runner.check(_aims_at(sim, unit, scene.ids) and _aims_at(sim, hub, scene.ids) and shots > 0, "P25f premise: the tank and the Tunnel Hub both aim at the wave, got %d hub shots" % shots)
	runner.check(_gap(sim, at, unit) < 4.0 and _gap(sim, at, hub) >= 4.0 and _gap(sim, at, hub) < 8.0 and unit < hub, "P25f premise: today's score ties the tank (28) and the hub (29 - 1) and the tank wins on its lower id, got %.2f and %.2f" % [_gap(sim, at, unit), _gap(sim, at, hub)])
	_hold(sim, rec, scene.first, [unit], [hub])
	var order: Array = _orders_at(rec, scene.first)
	runner.check(order.size() == 1 and order[0].target == hub and order[0].ids == scene.ids, "P25f among attackers a defence ranks before a unit, got %s" % [order])
	return true

# The scene of P25d with a hub the bot team saw once and lost: a ghost row that shoots a halted wave, and a dark battery
# the bot sees (a builder stays beside it) that reaches the wave but scores worse than the hub from the hurt units.
func _ghost_hit() -> Dictionary:
	var sim: RefCounted = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000, "human", 11)
	sim.add_player(SEAT, 0, "human", 12)
	sim.spawn(SEAT, Vector2(46.5, 28.5), "usa_builder")
	sim.spawn(SEAT, Vector2(8.5, 8.5), "usa_builder")
	Economy.add_completed(sim, SEAT, "usa_command_center", Vector2i(40, 26))
	var objective: int = Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	var row: Dictionary = Registry.kind("usa_tank").duplicate(true)
	row.sight = 2
	row.erase("vision")
	Registry.add_test_kind("x_blind_tank", row)
	var rec: Dictionary = _log()
	var ids: Array = _ready(sim, "x_blind_tank", 5)
	while rec.launches.is_empty() and sim.tick() < 400: _run_to(sim, rec, sim.tick())
	var halt: Vector2 = _mean(sim, ids)
	Economy.send(sim, {"player": SEAT, "type": "move", "entity_ids": ids, "target": [halt.x, halt.y]})
	var hub: int = _hub(sim, halt + Vector2(0, -5.5))
	var spotter: int = sim.spawn(SEAT, Vector2(floorf(halt.x) + 0.5, halt.y - 8.5), "usa_builder")
	var battery: int = _dark_battery(sim, halt + Vector2(0, 9.5))
	sim.spawn(SEAT, Vector2(floorf(halt.x) + 0.5, halt.y + 12.5), "usa_builder")
	for i in range(3): sim.step()
	sim.remove_object(spotter)
	for i in range(160): sim.step()
	var next: int = sim.tick() + 5
	while not Skirmish.decides(next, SEAT): next += 1
	var shots: int = _hold(sim, rec, next - 1, [], [hub])
	var rows: Array = sim.bot_state(SEAT).buildings
	var hub_row: Array = rows.filter(func(entry: Dictionary) -> bool: return entry.id == hub)
	var battery_row: Array = rows.filter(func(entry: Dictionary) -> bool: return entry.id == battery)
	var hurt: Array = ids.filter(func(id: int) -> bool: return _unit(sim, id).hp < Registry.kind("usa_tank").max_hp)
	var at: Vector2 = _mean(sim, hurt)
	var reaches: bool = hurt.any(func(id: int) -> bool: return Combat.edge_gap(_unit(sim, id), Economy.object(sim, battery)) <= Combat.reach_of("usa_defence"))
	var scene: Dictionary = {"hub": hub, "battery": battery, "objective": objective, "launched": rec.launches[0].target, "shots": shots, "ghost": hub_row.size() == 1 and hub_row[0].get("ghost", false), "seen": battery_row.size() == 1 and not battery_row[0].has("ghost"), "aimed": _aims_at(sim, battery, ids), "reaches": reaches, "hub_gap": _gap(sim, at, hub), "battery_gap": _gap(sim, at, battery), "hurt": hurt.size(), "ids": ids}
	_hold(sim, rec, next, [], [hub])
	Registry.clear_test_kinds()
	scene.names = _orders_at(rec, next).map(func(order: Dictionary) -> int: return order.target)
	return scene

func test_fight_back_remembered_hub_is_never_named(runner) -> bool:
	var scene: Dictionary = _ghost_hit()
	runner.check(scene.ghost and scene.shots > 0 and scene.hurt > 0 and scene.launched == scene.objective, "P25g premise: the hub is a ghost row in bot_state and shoots the wave, and the wave left for the enemy headquarters, got %s" % [scene])
	runner.check(scene.seen and not scene.aimed and scene.reaches and scene.hub_gap >= 4.0 and scene.hub_gap < 8.0 and scene.battery_gap >= 8.0 and scene.battery_gap < 12.0, "P25g premise: the bot sees a dark battery that reaches a hurt unit and scores below the hub (27 against 28), got %s" % [scene])
	runner.check(not scene.names.has(scene.hub) and scene.names == [scene.battery], "P25g a remembered hub is never an attacker or a shooter; the wave takes the visible battery that reaches it, got %s" % [scene])
	return true

func test_fight_back_at_the_cap_an_attacker_beats_a_better_scored_armed_enemy(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _held_detour(sim, rec, 9.5)
	_on_the_tank(runner, scene, "P25h")
	var centre: Vector2 = _mean(sim, scene.ids)
	var decoy: int = _dark_battery(sim, centre + Vector2(-2.0, -2.0))
	var hub: int = _hub(sim, centre + Vector2(-7.0, 0))
	var cap_ends: int = scene.first + SWITCH_CAP
	var shots: int = _hold(sim, rec, cap_ends - Skirmish.DECISION_TICKS - 1, [scene.tank, hub], [hub])
	var before: Dictionary = {}
	for id: int in scene.ids: before[id] = _unit(sim, id).hp
	shots += _hold(sim, rec, cap_ends - 1, [scene.tank, hub], [hub])
	var hurt: Array = scene.ids.filter(func(id: int) -> bool: return _unit(sim, id).hp < before[id])
	var at: Vector2 = _mean(sim, hurt) if not hurt.is_empty() else Vector2.INF
	runner.check(shots > 0 and not hurt.is_empty() and _aims_at(sim, hub, scene.ids) and not _aims_at(sim, decoy, scene.ids), "P25h premise: the hub shoots and aims at the wave, hurting a unit in the last decision interval, the dark battery does not, got %d shots, %d hurt" % [shots, hurt.size()])
	runner.check(_gap(sim, at, decoy) < 4.0 and _gap(sim, at, hub) >= 4.0 and not _gone(sim, scene.tank), "P25h premise: from the hurt units the battery is in a nearer score band than the hub, got %.2f and %.2f" % [_gap(sim, at, decoy), _gap(sim, at, hub)])
	_hold(sim, rec, cap_ends, [scene.tank, hub], [hub])
	var order: Array = _orders_at(rec, cap_ends)
	runner.check(order.size() == 1 and order[0].target == hub and order[0].ids == scene.ids, "P25h at the cap the re-pick takes the attacker, not the better-scored armed enemy that does not aim at the wave, got %s" % [order])
	return true

func test_fight_back_an_attacker_beyond_detour_reach_is_never_named(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _hurt_wave(sim, rec)
	var far: int = _foe(sim, "usa_tank", scene.hurt + Vector2(0, 12.4))
	_strike(sim, far, scene.ids[0])
	_hold(sim, rec, scene.first - 1, [far], [])
	var gaps: Array = scene.ids.map(func(id: int) -> float: return _where(sim, id).distance_to(_where(sim, far)))
	runner.check(_aims_at(sim, far, scene.ids) and gaps.min() > Skirmish.DETOUR_REACH, "P25o premise: the tank aims at the wave from beyond %s cells, got %s" % [Skirmish.DETOUR_REACH, gaps])
	_hold(sim, rec, scene.first, [far], [])
	var hub: int = _hub(sim, _mean(sim, scene.ids) + Vector2(0, -2))
	var shots: int = _hold(sim, rec, scene.first + 2 * Skirmish.DECISION_TICKS, [far, hub], [hub])
	var named: Array = _orders_after(rec, scene.first - 1).filter(func(row: Dictionary) -> bool: return row.tick < scene.first + SWITCH_CAP).map(func(row: Dictionary) -> int: return row.target)
	runner.check(shots > 0, "P25o premise: the Tunnel Hub shoots the wave, got %d shots" % shots)
	runner.check(not named.has(far) and named.has(hub), "P25o an attacker beyond DETOUR_REACH is never named, and the Tunnel Hub that shoots the wave is within %d ticks, got %s" % [SWITCH_CAP, _orders_after(rec, scene.first - 1)])
	return true

# The objective is a Tunnel Hub that shoots the wave; a second hub nearer the hurt units turns up within the switch cap.
func test_fight_back_picking_the_objective_again_is_not_a_switch(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var objective: int = _hub(sim, RALLY + Vector2(-25, 0))
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	var shots: int = 0
	while shots == 0 and sim.tick() < launch.tick + 900: shots = _hold(sim, rec, sim.tick() + 9, [objective], [objective])
	runner.check(launch.target == objective and shots > 0 and _aims_at(sim, objective, ids), "P25p premise: the wave's objective is the Tunnel Hub and it shoots the wave, got target %s, %d shots" % [launch.target, shots])
	var first_hit: int = sim.tick()
	var turn: int = first_hit
	while not Skirmish.decides(turn, SEAT): turn += 1
	_hold(sim, rec, turn, [objective], [objective])
	var hurt: Array = ids.filter(func(id: int) -> bool: return _unit(sim, id).hp < Registry.kind("usa_tank").max_hp)
	var at: Vector2 = _mean(sim, hurt)
	var second: int = _hub(sim, at + Vector2(0, -2.5))
	var shots_2: int = _hold(sim, rec, turn + 2 * Skirmish.DECISION_TICKS, [objective, second], [second])
	runner.check(shots_2 > 0 and _gap(sim, at, second) < 4.0 and _gap(sim, at, objective) >= 4.0 and sim.tick() < first_hit + SWITCH_CAP, "P25p premise: the second hub shoots the wave from a nearer score band than the objective, inside %d ticks of the first hit, got %.2f and %.2f at tick %d" % [SWITCH_CAP, _gap(sim, at, second), _gap(sim, at, objective), sim.tick() - first_hit])
	var named: Array = _orders_after(rec, launch.tick).map(func(row: Dictionary) -> int: return row.target)
	runner.check(named == [second], "P25p keeping the objective as the target is no switch: the wave turns on the second hub, got %s" % [_orders_after(rec, launch.tick)])
	return true

func test_fight_back_the_cap_holds_after_a_calm_detour_ended(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _detour_set(sim, rec)
	var calm: int = scene.first + Skirmish.DETOUR_CALM
	_run_to(sim, rec, calm)
	var back: Array = _orders_at(rec, calm)
	runner.check(not _gone(sim, scene.battery) and back.size() == 1 and back[0].target == scene.objective, "P25q premise: the detour onto the dark battery ends in calm and the wave returns to its objective, got %s" % [back])
	var halt: Vector2 = _mean(sim, scene.ids)
	Economy.send(sim, {"player": SEAT, "type": "move", "entity_ids": scene.ids, "target": [halt.x, halt.y]})
	var hub: int = _hub(sim, halt + Vector2(0, -2))
	var cap_ends: int = scene.first + SWITCH_CAP
	var shots: int = _hold(sim, rec, cap_ends - 1, [hub], [hub])
	runner.check(shots > 0, "P25q premise: the Tunnel Hub shoots the wave inside the cap, got %d shots" % shots)
	runner.check(_orders_after(rec, calm).is_empty(), "P25q a hit inside %d ticks of the switch picks no detour although the last one ended, got %s" % [SWITCH_CAP, _orders_after(rec, calm)])
	_hold(sim, rec, cap_ends, [hub], [hub])
	var turned: Array = _orders_at(rec, cap_ends)
	runner.check(turned.size() == 1 and turned[0].target == hub and turned[0].ids == scene.ids, "P25q at the cap the wave turns on the Tunnel Hub, got %s" % [turned])
	return true

# P25 step 2, let go: a chase ends where the chased target stands under the guns of an enemy that does not shoot the chasers.
func _spawn_at(sim: RefCounted, kind: String, offsets: Array) -> Array:
	return offsets.map(func(offset: Vector2) -> int: return sim.spawn(SEAT, RALLY + offset, kind))

func _gap_of(sim: RefCounted, id: int, target: int) -> float:
	return Combat.edge_gap(_unit(sim, id), Economy.object(sim, target))

# Five tanks and two rocket troopers (weapons reach 5.9 and 6.9) launched together; the first tank is hurt, an enemy tank
# stands 6.5 cells north of the troopers; with `hub_at` a Tunnel Hub appears at that offset from it after the first decision,
# and the tank walks `walk` cells north from there on.
func _chased_mix(sim: RefCounted, rec: Dictionary, hub_at: Variant, walk: float = 1.5) -> Dictionary:
	var tanks: Array = _spawn_at(sim, "usa_tank", [Vector2(-4, 1), Vector2(-3, 1), Vector2(-2, 1), Vector2(-1, 1), Vector2(0, 1)])
	var rockets: Array = _spawn_at(sim, "usa_rocket_infantry", [Vector2(-4, -1), Vector2(-3, -1)])
	while rec.launches.is_empty() and sim.tick() < 200: _run_to(sim, rec, sim.tick())
	var ids: Array = tanks + rockets
	ids.sort()
	_wound(sim, [tanks])
	var target: int = _foe(sim, "usa_tank", _where(sim, rockets[0]) + Vector2(0, -6.5))
	var first: int = rec.launches[0].tick + Skirmish.DECISION_TICKS
	_hold(sim, rec, first, [target], [])
	var hub: int = _hub(sim, _where(sim, target) + hub_at) if hub_at != null else -1
	if walk > 0.0: Economy.send(sim, {"type": "move", "entity_ids": [target], "target": [_where(sim, target).x, _where(sim, target).y - walk]})
	var held: Array = [target, hub] if hub_at != null else [target]
	return {"ids": ids, "tanks": tanks, "rockets": rockets, "target": target, "hub": hub, "first": first, "held": held, "objective": rec.launches[0].target}

func _chasing(sim: RefCounted, ids: Array, target: int) -> Array:
	return ids.filter(func(id: int) -> bool: return _unit(sim, id).combat.mode == "attack" and _unit(sim, id).combat.target_id == target)

func test_let_go_chaser_out_of_reach_stops_while_a_longer_range_unit_keeps_firing(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _chased_mix(sim, rec, Vector2(0, -5.0))
	var on_target: Array = _orders_at(rec, scene.first)
	runner.check(on_target.size() == 1 and on_target[0].target == scene.target and on_target[0].ids == scene.ids, "P25i premise: the hurt wave detours onto the enemy tank, got %s" % [on_target])
	var next: int = scene.first + Skirmish.DECISION_TICKS
	_hold(sim, rec, next - 1, scene.held, [])
	var short: Array = scene.tanks.map(func(id: int) -> float: return _gap_of(sim, id, scene.target))
	var long: Array = scene.rockets.map(func(id: int) -> float: return _gap_of(sim, id, scene.target))
	var cover: float = Combat.edge_gap(Economy.object(sim, scene.target), Economy.object(sim, scene.hub))
	runner.check(short.all(func(gap: float) -> bool: return gap > Combat.reach_of("usa_tank")) and long.all(func(gap: float) -> bool: return gap <= Combat.reach_of("usa_rocket_infantry")) and cover <= Combat.reach_of(HUB), "P25i premise: the tanks stand beyond their reach of the target, the troopers within theirs, the hub covers the target, got %s, %s, %.2f" % [short, long, cover])
	runner.check(not _aims_at(sim, scene.hub, scene.ids) and scene.ids.all(func(id: int) -> bool: return _gap_of(sim, id, scene.hub) > Combat.reach_of(HUB)), "P25i premise: the hub does not aim at the wave and cannot reach it")
	_hold(sim, rec, next, scene.held, [])
	runner.check(_chasing(sim, scene.tanks, scene.target).is_empty() and scene.tanks.all(func(id: int) -> bool: return _unit(sim, id).combat.mode == "guard"), "P25i the tanks that cannot hit the target stop chasing it and hold, got %s" % [scene.tanks.map(func(id: int) -> String: return str(_unit(sim, id).combat.mode))])
	runner.check(_chasing(sim, scene.rockets, scene.target).size() == scene.rockets.size(), "P25i the troopers that reach the target keep firing at it")
	runner.check(_orders_at(rec, next).is_empty(), "P25i the wave sends no order in the decision that lets go, got %s" % [_orders_at(rec, next)])
	_hold(sim, rec, next + Skirmish.DECISION_TICKS, scene.held, [])
	var back: Array = _orders_at(rec, next + Skirmish.DECISION_TICKS)
	runner.check(back.size() == 1 and back[0].target == scene.objective and back[0].ids == scene.ids, "P25i at the next decision the whole wave returns to its objective, got %s" % [back])
	return true

# Every order of the seat that names one of `ids`, from here to `until`; `held` objects are kept at full hit points.
func _wave_orders(sim: RefCounted, ids: Array, until: int, held: Array) -> Array:
	var rows: Array = []
	while sim.tick() <= until:
		for id: int in held: Economy.set_hp(sim, id, Registry.kind(Economy.object(sim, id).kind).max_hp)
		Skirmish.issue_opponent(sim, SEAT, 0)
		if Skirmish.decides(sim.tick(), SEAT):
			for command: Dictionary in sim.snapshot().pending_commands:
				if command.player == SEAT and command.has("entity_ids") and command.entity_ids.any(func(id: int) -> bool: return ids.has(id)): rows.append({"tick": sim.tick(), "type": command.type, "ids": command.entity_ids.duplicate()})
		sim.step()
	return rows

func test_let_go_a_search_wave_regroups_the_chasers_that_kept_firing(runner) -> bool:
	var sim: RefCounted = _sap_sim(false)
	var tanks: Array = _spawn_at(sim, "usa_tank", [Vector2(-4, 1), Vector2(-3, 1), Vector2(-2, 1), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(2, 1)])
	var rockets: Array = _spawn_at(sim, "usa_rocket_infantry", [Vector2(-4, -1), Vector2(-3, -1)])
	var ids: Array = tanks + rockets
	var launched: Array = _wave_orders(sim, ids, 90, [])
	var search: Array = launched.filter(func(row: Dictionary) -> bool: return row.type == "attack_move")
	runner.check(not search.is_empty(), "P25z premise: the fogged bot sends its wave to search, got %s" % [launched])
	var wave: Array = search[0].ids.duplicate()
	var wave_tanks: Array = wave.filter(func(id: int) -> bool: return tanks.has(id))
	_wound(sim, [wave_tanks])
	var target: int = _foe(sim, "usa_tank", _where(sim, rockets[0]) + Vector2(-6.5, 0))
	var first: int = sim.tick() + Skirmish.DECISION_TICKS
	var held: Array = [target]
	var on_target: Array = _wave_orders(sim, wave, first, held).filter(func(row: Dictionary) -> bool: return row.type == "attack")
	held.append(_foe(sim, "usa_tank", _where(sim, target) + Vector2(-7.5, 0)))
	Economy.send(sim, {"type": "move", "entity_ids": [target], "target": [_where(sim, target).x - 1.5, _where(sim, target).y]})
	var rows: Array = _wave_orders(sim, wave, first + 3 * Skirmish.DECISION_TICKS, held)
	var stops: Array = rows.filter(func(row: Dictionary) -> bool: return row.type == "stop")
	runner.check(not on_target.is_empty() and not stops.is_empty() and rockets.any(func(id: int) -> bool: return not stops[0].ids.has(id)), "P25z premise: the wave chases the tank under a second tank's guns, then its tanks stop and a trooper goes on firing, got %s and %s" % [on_target, rows])
	var again: Array = rows.filter(func(row: Dictionary) -> bool: return row.type == "attack_move" and not stops.is_empty() and row.tick > stops[0].tick)
	runner.check(not again.is_empty() and again[0].ids.size() == wave.size(), "P25z a search wave that let a target go sends the whole wave on its search, the trooper still firing at the let-go target included, got %s in %s" % [again, rows])
	return true

# Three defenders chase a builder out to LEASH_FAR and are walked home; `follower_at` then gets a second builder (already when the chase starts if `early`), and the attack orders that name it come back.
func _leashed_then_followed(follower_at: Vector2, early: bool = false) -> Dictionary:
	var sim = _world()
	var defenders: Array = [0, 1, 2].map(func(i: int) -> int: return sim.spawn(SEAT, Vector2(44.5 + i, 19.5), "usa_tank"))
	var intruder: int = _foe(sim, "usa_builder", Vector2(35.5, 24.5))
	var follower: int = -1
	var recalled: int = -1
	var sends: Array = []
	var walking: bool = false
	while sim.tick() < 1500:
		Economy.set_hp(sim, intruder, Registry.kind("usa_builder").max_hp)
		Skirmish.issue_opponent(sim, SEAT, 1000000)
		if Skirmish.decides(sim.tick(), SEAT):
			for command: Dictionary in sim.snapshot().pending_commands:
				if command.player != SEAT or not command.entity_ids.any(func(id: int) -> bool: return defenders.has(id)): continue
				if command.type == "move" and recalled < 0:
					recalled = sim.tick()
					if follower < 0: follower = _foe(sim, "usa_builder", follower_at)
				if command.type == "attack" and command.target_id == follower: sends.append({"tick": sim.tick(), "ids": command.entity_ids.duplicate()})
		if not walking and _unit(sim, defenders[0]).combat.target_id == intruder:
			walking = true
			if early: follower = _foe(sim, "usa_builder", follower_at)
			Economy.send(sim, {"type": "move", "entity_ids": [intruder], "target": [LEASH_FAR.x, LEASH_FAR.y]})
		sim.step()
	return {"recalled": recalled, "sends": sends, "defenders": defenders}

func test_leash_a_defender_walking_home_is_sent_at_an_enemy_that_follows_inside_the_defence_radius(runner) -> bool:
	var inside: Dictionary = _leashed_then_followed(Vector2(33.5, 24.5))
	runner.check(inside.recalled >= 0, "P25h premise: the defenders are walked home, got tick %d" % inside.recalled)
	runner.check(not inside.sends.is_empty() and inside.sends[0].tick <= inside.recalled + 2 * Skirmish.DECISION_TICKS and inside.sends[0].ids.size() == 3, "P25h a defender on its way home is sent at an enemy inside the defence radius within a decision or two, as an idle one would be, got %s after the recall at %d" % [inside.sends, inside.recalled])
	var outside: Dictionary = _leashed_then_followed(Vector2(24.5, 24.5))
	runner.check(outside.recalled >= 0 and outside.sends.is_empty(), "P25h control: an enemy outside the defence radius leaves the walk home alone, got %s" % [outside.sends])
	return true

func test_leash_a_defender_recalled_this_decision_walks_before_it_is_sent_again(runner) -> bool:
	var early: Dictionary = _leashed_then_followed(Vector2(33.5, 24.5), true)
	runner.check(early.recalled >= 0 and not early.sends.is_empty() and early.sends[0].tick > early.recalled, "P25h a defender walked home this decision is sent at the enemy already inside the defence radius only at a later decision, got %s after the recall at %d" % [early.sends, early.recalled])
	return true

func test_let_go_without_a_gun_over_the_target_the_chase_goes_on(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _chased_mix(sim, rec, null)
	var next: int = scene.first + Skirmish.DECISION_TICKS
	_hold(sim, rec, next - 1, scene.held, [])
	runner.check(scene.tanks.all(func(id: int) -> bool: return _gap_of(sim, id, scene.target) > Combat.reach_of("usa_tank")), "P25j premise: the tanks stand beyond their reach of the target")
	_hold(sim, rec, next + Skirmish.DECISION_TICKS, scene.held, [])
	runner.check(_chasing(sim, scene.ids, scene.target).size() == scene.ids.size() and _orders_after(rec, scene.first).is_empty(), "P25j with no other enemy over the target every unit goes on chasing it, got %s" % [_orders_after(rec, scene.first)])
	return true

func test_let_go_a_gun_over_the_target_that_shoots_the_chasers_does_not_count(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _chased_mix(sim, rec, Vector2(0, 3.5))
	var next: int = scene.first + Skirmish.DECISION_TICKS
	var shots: int = _hold(sim, rec, next - 1, scene.held + scene.ids, [scene.hub])
	var cover: float = Combat.edge_gap(Economy.object(sim, scene.target), Economy.object(sim, scene.hub))
	runner.check(shots > 0 and _aims_at(sim, scene.hub, scene.ids) and cover <= Combat.reach_of(HUB), "P25k premise: the hub covers the target and shoots the wave, got %d shots, cover %.2f" % [shots, cover])
	runner.check(scene.tanks.all(func(id: int) -> bool: return _gap_of(sim, id, scene.target) > Combat.reach_of("usa_tank")), "P25k premise: the tanks stand beyond their reach of the target")
	_hold(sim, rec, next, scene.held + scene.ids, [scene.hub])
	runner.check(_chasing(sim, scene.ids, scene.target).size() == scene.ids.size() and _orders_at(rec, next).is_empty(), "P25k an enemy that already shoots the chasers is not a reason to let go, got %s" % [_chasing(sim, scene.ids, scene.target)])
	return true

# A Tunnel Hub foundation of `owner`, started by a real build order and left unfinished when its builder is removed.
func _hub_site(sim: RefCounted, owner: int, cell: Vector2i) -> int:
	Economy.add_completed(sim, owner, "frc_barracks", Vector2i(1, 29))
	var builder: int = sim.spawn(owner, Vector2(cell) + Vector2(0.5, 1.5), "frc_builder")
	Economy.send(sim, {"type": "build", "player": owner, "builder_id": builder, "building_kind": HUB, "origin": [cell.x, cell.y]})
	var sites: Array = []
	while sites.is_empty() and sim.tick() < 400:
		sim.step()
		sites = sim.snapshot().buildings.filter(func(row: Dictionary) -> bool: return row.kind == HUB and row.owner == owner and not row.completed)
	sim.remove_object(builder)
	return sites[0].id if not sites.is_empty() else -1

# The scene of P25i with the Tunnel Hub built by `owner` and, with `unfinished`, still under construction; the tank walks on.
func _covered_chase(sim: RefCounted, rec: Dictionary, owner: int, unfinished: bool, walk: float = 1.5) -> Dictionary:
	var scene: Dictionary = _chased_mix(sim, rec, null, walk)
	var at: Vector2 = _where(sim, scene.target) + Vector2(0, -5.0)
	if unfinished: scene.hub = _hub_site(sim, owner, Vector2i(floori(at.x), floori(at.y)))
	else: scene.hub = Economy.add_completed(sim, owner, HUB, Vector2i(floori(at.x), floori(at.y)))
	scene.held = [scene.target]
	return scene

func _holds_the_chase(runner, scene: Dictionary, sim: RefCounted, rec: Dictionary, tag: String, why: String) -> void:
	var next: int = scene.first + Skirmish.DECISION_TICKS
	_hold(sim, rec, next - 1, scene.held, [])
	var cover: float = Combat.edge_gap(Economy.object(sim, scene.target), Economy.object(sim, scene.hub))
	runner.check(scene.tanks.all(func(id: int) -> bool: return _gap_of(sim, id, scene.target) > Combat.reach_of("usa_tank")) and cover <= Combat.reach_of(HUB) and not _aims_at(sim, scene.hub, scene.ids), "%s premise: the tanks stand beyond their reach of the target, the hub is in reach of it and does not shoot the wave, got %.2f" % [tag, cover])
	_hold(sim, rec, next, scene.held, [])
	runner.check(_chasing(sim, scene.ids, scene.target).size() == scene.ids.size() and _orders_after(rec, scene.first).is_empty(), "%s %s, got %s" % [tag, why, _orders_after(rec, scene.first)])

func test_let_go_a_target_that_holds_still_under_its_hub_is_fought(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _chased_mix(sim, rec, Vector2(0, -5.0), 0.0)
	_holds_the_chase(runner, scene, sim, rec, "P25s", "a target that holds still beside an idle hub is no fleeing one: the whole wave keeps fighting it")
	return true

func test_let_go_an_unfinished_hub_covers_nothing(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _covered_chase(sim, rec, 1, true)
	runner.check(scene.hub >= 0 and not Economy.object(sim, scene.hub).completed, "P25v premise: the hub is a foundation started by a build order")
	_holds_the_chase(runner, scene, sim, rec, "P25v", "a Tunnel Hub under construction does not cover the fleeing target")
	return true

func test_let_go_a_third_players_hub_covers_nothing(runner) -> bool:
	var sim = _world()
	sim.add_player(3, 0)
	var rec: Dictionary = _log()
	var scene: Dictionary = _covered_chase(sim, rec, 3, false)
	_holds_the_chase(runner, scene, sim, rec, "P25w", "a hub of a third player does not protect the fleeing target of another team")
	return true

func test_let_go_the_decision_after_returns_the_whole_wave_to_its_objective(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _chased_mix(sim, rec, Vector2(0, -5.0))
	var next: int = scene.first + Skirmish.DECISION_TICKS
	_hold(sim, rec, next, scene.held, [])
	runner.check(_chasing(sim, scene.tanks, scene.target).is_empty() and _orders_at(rec, next).is_empty(), "P25t premise: the tanks are let go at the decision at %d" % next)
	var rifle: int = _shooter_beside(sim, scene.tanks[0])
	_hold(sim, rec, next + Skirmish.DECISION_TICKS - 1, scene.held + [rifle], [])
	sim.remove_object(scene.target)
	var modes: Array = scene.ids.map(func(id: int) -> String: return str(_unit(sim, id).combat.mode))
	_hold(sim, rec, next + Skirmish.DECISION_TICKS, [scene.hub, rifle], [])
	var back: Array = _orders_at(rec, next + Skirmish.DECISION_TICKS)
	runner.check(modes.count("retaliate") > 0 and _unit(sim, rifle).hp > 0, "P25t premise: a bystander's fire sets some of the stopped units retaliating when the target goes, got %s" % [modes])
	runner.check(back.size() == 1 and back[0].target == scene.objective and back[0].ids == scene.ids, "P25t the target is gone at the next decision and still every wave unit, retaliating or not, gets the objective order, got %s" % [back])
	return true

func test_let_go_target_is_not_taken_again_inside_the_let_go_window(runner) -> bool:
	var sim = _world()
	var rec: Dictionary = _log()
	var scene: Dictionary = _chased_mix(sim, rec, Vector2(0, -5.0))
	var next: int = scene.first + Skirmish.DECISION_TICKS
	_hold(sim, rec, next + Skirmish.DECISION_TICKS, scene.held, [])
	var hit: int = scene.first + SWITCH_CAP
	_shadow(sim, rec, scene.target, scene.ids, hit - 15)
	var seen: Array = []
	for decision: int in [hit, hit + Skirmish.DECISION_TICKS]:
		_shadow(sim, rec, scene.target, scene.ids, decision - 15)
		var before: int = _hp(sim, scene.ids)
		_wound(sim, [scene.ids])
		_run_to(sim, rec, decision)
		seen.append([_hp(sim, scene.ids) < before, _where(sim, scene.target).distance_to(_where(sim, scene.ids[0])) <= Skirmish.DETOUR_REACH, _orders_at(rec, decision)])
	runner.check(hit > scene.first + SWITCH_CAP - 1 and hit < next + Skirmish.LET_GO_TICKS, "P25u premise: the hit comes past the switch cap and inside the let-go window")
	runner.check(seen[0][0] and seen[0][1] and seen[0][2].is_empty(), "P25u a hit past the switch cap but inside %d ticks of the let-go does not take the target again, got %s" % [Skirmish.LET_GO_TICKS, seen[0]])
	runner.check(seen[1][0] and seen[1][1] and seen[1][2].size() == 1 and seen[1][2][0].target == scene.target, "P25u control: a hit once the window has passed takes it, got %s" % [seen[1]])
	return true

# Idle bot tanks at the base (the first is the one the rows follow) are sent after an unarmed intruder 9 cells west of them, kept alive;
# it then walks 4 cells farther west, past a Tunnel Hub at `hub_at` if any. The rally lies east of the base, away from both.
# One row per bot decision, taken before it; `orders` holds every order the seat sent, with the tick of its decision.
func _intruder_walks_off(hub_at: Variant, ticks: int = 300, tanks: int = 1, attack_tick: int = 1000000, walk_to: Vector2 = Vector2(31.5, 24.5)) -> Dictionary:
	var sim = _world()
	var defenders: Array = range(tanks).map(func(i: int) -> int: return sim.spawn(SEAT, Vector2(44.5 + [0, 1, 2, -1, -2][i], 19.5), "usa_tank"))
	var intruder: int = _foe(sim, "usa_builder", Vector2(35.5, 24.5))
	var hub: int = _hub(sim, hub_at) if hub_at != null else -1
	var rows: Array = []
	var orders: Array = []
	var walking: bool = false
	while sim.tick() < ticks:
		Economy.set_hp(sim, intruder, Registry.kind("usa_builder").max_hp)
		Skirmish.issue_opponent(sim, SEAT, attack_tick)
		var unit: Dictionary = _unit(sim, defenders[0])
		if Skirmish.decides(sim.tick(), SEAT):
			rows.append({"tick": sim.tick(), "mode": unit.combat.mode, "target": unit.combat.target_id, "intruder": intruder, "at": _where(sim, defenders[0]), "gap": _gap_of(sim, defenders[0], intruder), "hub_gap": _gap_of(sim, defenders[0], hub) if hub >= 0 else INF, "cover": Combat.edge_gap(_unit(sim, intruder), Economy.object(sim, hub)) if hub >= 0 else INF, "home_gap": _home_gap(sim, intruder)})
			for command: Dictionary in sim.snapshot().pending_commands:
				if command.player == SEAT: orders.append({"tick": sim.tick(), "type": command.type, "target": command.get("target_id"), "to": command.get("target"), "ids": command.entity_ids})
		if not walking and unit.combat.mode == "attack" and unit.combat.target_id == intruder:
			walking = true
			Economy.send(sim, {"type": "move", "entity_ids": [intruder], "target": [walk_to.x, walk_to.y]})
		sim.step()
	return {"rows": rows, "orders": orders, "intruder": intruder, "hub": hub, "defenders": defenders}

func _home_gap(sim: RefCounted, id: int) -> float:
	var at := Vector2(_where(sim, id))
	var gaps: Array = sim.bot_state(SEAT).buildings.filter(func(row: Dictionary) -> bool: return row.owner == SEAT).map(func(row: Dictionary) -> float: return sqrt(Combat.distance_squared(at, row)))
	return gaps.min()

func _let_go_row(rows: Array) -> int:
	for i in range(rows.size()):
		if rows[i].target == rows[i].intruder and rows[i].cover <= Combat.reach_of(HUB) and rows[i].gap > Combat.reach_of("usa_tank"): return i
	return -1

func _recalls(orders: Array) -> Array:
	return orders.filter(func(order: Dictionary) -> bool: return order.type == "move")

func _sends_after(orders: Array, intruder: int, tick: int) -> Array:
	return orders.filter(func(order: Dictionary) -> bool: return order.type == "attack" and order.target == intruder and order.tick > tick)

func test_let_go_defender_stops_where_the_intruder_walks_past_a_tunnel_hub(runner) -> bool:
	var run: Dictionary = _intruder_walks_off(Vector2(25.5, 24.5), 700)
	var rows: Array = run.rows
	var at: int = _let_go_row(rows)
	runner.check(rows.any(func(row: Dictionary) -> bool: return row.target == row.intruder) and at >= 0 and at + 1 < rows.size(), "P25l premise: the defender is sent after the intruder and, still chasing it, is out of its own reach when the intruder stands under the hub, got %s" % [rows])
	runner.check(at >= 0 and at + 1 < rows.size() and rows[at + 1].target == null and rows[at + 1].mode == "move", "P25l the defender gives up the chase at the next decision and walks back like an idle unit, got %s" % [rows.slice(maxi(at, 0), at + 2)])
	var recall: int = rows[at].tick if at >= 0 else -1
	var window: Array = rows.filter(func(row: Dictionary) -> bool: return row.tick > recall and row.tick < recall + Skirmish.LET_GO_TICKS)
	runner.check(at >= 0 and window.size() > 3 and window[-1].hub_gap > window[0].hub_gap and window[-1].gap > window[0].gap and window[0].at.distance_to(Vector2(43.5, 14.5)) > window[-1].at.distance_to(Vector2(43.5, 14.5)), "P25l the walk back goes to the rally, away from the intruder and the hub, got %s" % [window.map(func(row: Dictionary) -> String: return "%d %.1f %.1f" % [row.tick, row.gap, row.hub_gap])])
	runner.check(window.any(func(row: Dictionary) -> bool: return row.mode == "guard"), "P25l premise: the defender is back at the rally and idle inside %d ticks of the recall, got %s" % [Skirmish.LET_GO_TICKS, window.map(func(row: Dictionary) -> String: return "%d %s" % [row.tick, row.mode])])
	runner.check(at >= 0 and window.all(func(row: Dictionary) -> bool: return row.target == null) and _sends_after(run.orders, run.intruder, recall).filter(func(order: Dictionary) -> bool: return order.tick < recall + Skirmish.LET_GO_TICKS).is_empty(), "P25l the intruder lingers in the defence radius and the defender is not sent onto it again within %d ticks of the recall, got %s" % [Skirmish.LET_GO_TICKS, run.orders.filter(func(order: Dictionary) -> bool: return order.tick >= recall)])
	return true

func test_let_go_recalled_defenders_do_not_hold_back_the_wave(runner) -> bool:
	var run: Dictionary = _intruder_walks_off(Vector2(25.5, 24.5), 700, 5, 0)
	var recalls: Array = _recalls(run.orders)
	var recall: int = recalls[0].tick if not recalls.is_empty() else -1
	var launch: Array = run.orders.filter(func(order: Dictionary) -> bool: return order.type == "attack" and order.target != run.intruder)
	runner.check(not recalls.is_empty() and recalls[0].ids.size() == 5, "P25r premise: all five defenders are recalled together, got %s" % [recalls])
	runner.check(not launch.is_empty() and launch[0].tick > recall and launch[0].tick < recall + Skirmish.LET_GO_TICKS, "P25r while the recalled intruder is skipped the idle tanks are no defenders and a wave forms from them within %d ticks of the recall, got %s" % [Skirmish.LET_GO_TICKS, run.orders.map(func(order: Dictionary) -> String: return "%d %s %s" % [order.tick, order.type, order.target])])
	return true

func test_let_go_defender_follows_an_intruder_that_walks_past_nothing(runner) -> bool:
	var rows: Array = _intruder_walks_off(null).rows
	runner.check(rows.slice(2).all(func(row: Dictionary) -> bool: return row.target == row.intruder and row.mode == "attack"), "P25m with no enemy over the intruder the defender chases it on, got %s" % [rows])
	return true

# A fogged map: an idle bot tank at its base, an unarmed intruder 9 cells north of it that walks 4 cells farther north, and a Tunnel Hub beyond,
# seen by a bot builder beside it (`seen`) or only remembered; one row per bot decision, with the hub's row in bot_state.
func _fogged_defence(seen: bool) -> Array:
	var sim: RefCounted = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000, "human", 11)
	sim.add_player(SEAT, 0, "human", 12)
	Economy.add_completed(sim, SEAT, "usa_command_center", Vector2i(40, 26))
	Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	Economy.add_completed(sim, SEAT, "usa_barracks", Vector2i(46, 18))
	var defender: int = sim.spawn(SEAT, Vector2(44.5, 25.5), "usa_tank")
	var hub: int = _hub(sim, Vector2(44.5, 8.5))
	var spotter: int = sim.spawn(SEAT, Vector2(46.5, 13.5), "usa_builder")
	for i in range(3): sim.step()
	if not seen: sim.remove_object(spotter)
	for i in range(160): sim.step()
	var intruder: int = _foe(sim, "usa_builder", Vector2(44.5, 16.5))
	Economy.send(sim, {"type": "move", "entity_ids": [intruder], "target": [44.5, 12.5]})
	var rows: Array = []
	var end: int = sim.tick() + 150
	while sim.tick() < end:
		Economy.set_hp(sim, intruder, Registry.kind("usa_builder").max_hp)
		Skirmish.issue_opponent(sim, SEAT, 1000000)
		if Skirmish.decides(sim.tick(), SEAT):
			var unit: Dictionary = _unit(sim, defender)
			var row: Array = sim.bot_state(SEAT).buildings.filter(func(entry: Dictionary) -> bool: return entry.id == hub)
			rows.append({"tick": sim.tick(), "mode": unit.combat.mode, "target": unit.combat.target_id, "intruder": intruder, "gap": _gap_of(sim, defender, intruder), "cover": Combat.edge_gap(_unit(sim, intruder), Economy.object(sim, hub)), "hub_row": row.size() == 1, "ghost": row.size() == 1 and row[0].get("ghost", false)})
		sim.step()
	return rows

func test_let_go_a_remembered_hub_does_not_cover_the_intruder(runner) -> bool:
	var clear: Array = _fogged_defence(true)
	var at: int = _let_go_row(clear)
	runner.check(at >= 0 and at + 1 < clear.size() and clear.all(func(row: Dictionary) -> bool: return row.hub_row and not row.ghost), "P25n premise: with a builder beside it the bot sees the hub and, chasing the intruder, is out of its own reach of it, got %s" % [clear])
	runner.check(at >= 0 and at + 1 < clear.size() and clear[at + 1].target == null, "P25n control: a hub the bot sees lets the defender go, got %s" % [clear])
	var dark: Array = _fogged_defence(false)
	runner.check(dark.all(func(row: Dictionary) -> bool: return row.hub_row and row.ghost) and dark.any(func(row: Dictionary) -> bool: return row.mode == "attack" and row.gap > Combat.reach_of("usa_tank") and row.cover <= Combat.reach_of(HUB)), "P25n premise: the hub is a remembered row and the intruder stands within its reach, out of the defender's, got %s" % [dark])
	runner.check(dark.slice(2).all(func(row: Dictionary) -> bool: return row.target == row.intruder and row.mode == "attack"), "P25n a remembered hub never covers: the defender chases on, got %s" % [dark])
	return true

const LEASH_FAR := Vector2(20.5, 24.5)

func test_leash_defenders_walk_home_once_the_intruder_is_beyond_the_defence_radius(runner) -> bool:
	var far: Dictionary = _intruder_walks_off(null, 900, 3, 1000000, LEASH_FAR)
	var rows: Array = far.rows
	var out: Array = rows.filter(func(row: Dictionary) -> bool: return row.home_gap > Skirmish.RELEASE_RADIUS)
	var first: Dictionary = out[0] if not out.is_empty() else {"tick": -1}
	var homes: Array = _recalls(far.orders)
	runner.check(rows.any(func(row: Dictionary) -> bool: return row.target == row.intruder and row.home_gap <= Skirmish.DEFENCE_RADIUS) and not out.is_empty(), "P25 leash premise: the defenders chase an intruder that then walks more than %s cells from every building, got %s" % [Skirmish.RELEASE_RADIUS, rows.map(func(row: Dictionary) -> String: return "%d %s %.1f" % [row.tick, row.target, row.home_gap])])
	runner.check(homes.size() == 1 and homes[0].tick == first.tick and homes[0].ids.size() == 3, "P25 leash all three chasers walk home at the first decision after the intruder passes the release ring (tick %d), got %s" % [first.tick, homes])
	var rally: Array = _move_targets(far)
	runner.check(rally == [[RALLY.x, RALLY.y]], "P25 leash the walk goes to the rally _recall uses, got %s" % [rally])
	runner.check(_sends_after(far.orders, far.intruder, first.tick).is_empty() and rows.filter(func(row: Dictionary) -> bool: return row.tick > first.tick).all(func(row: Dictionary) -> bool: return row.target != row.intruder), "P25 leash the defenders are not sent after the intruder again while it stays outside, got %s" % [far.orders])
	var near: Dictionary = _intruder_walks_off(null, 600, 3)
	runner.check(near.rows.slice(2).all(func(row: Dictionary) -> bool: return row.target == row.intruder and row.home_gap <= Skirmish.DEFENCE_RADIUS) and _recalls(near.orders).is_empty(), "P25 leash control: an intruder that stays inside the radius is chased on, got %s" % [near.orders])
	return true

func _move_targets(run: Dictionary) -> Array:
	return run.orders.filter(func(order: Dictionary) -> bool: return order.type == "move").map(func(order: Dictionary) -> Array: return order.get("to", []))

func test_leash_a_wave_that_falls_due_during_the_chase_gets_the_walked_home_units(runner) -> bool:
	var run: Dictionary = _intruder_walks_off(null, 1800, 5, 0, LEASH_FAR)
	var homes: Array = _recalls(run.orders)
	var launch: Array = run.orders.filter(func(order: Dictionary) -> bool: return order.type == "attack" and order.target != run.intruder)
	runner.check(homes.size() == 1 and homes[0].ids.size() == 5, "P25 leash premise: the five chasers are walked home together, got %s" % [homes])
	runner.check(not launch.is_empty() and not homes.is_empty() and launch[0].tick > homes[0].tick and launch[0].ids.size() == 5, "P25 leash the wave that was due leaves with all five once they are home and idle, got %s" % [run.orders.map(func(order: Dictionary) -> String: return "%d %s %s %d" % [order.tick, order.type, order.target, order.ids.size()])])
	return true

# The reviewer's pacer: an enemy Scout Car that crosses the 10-cell line every 90 ticks must not pin five idle tanks until the wave's wait cap.
func test_leash_a_target_pacing_across_the_defence_line_is_killed_and_the_wave_leaves(runner) -> bool:
	var sim = _world()
	for i in range(5): sim.spawn(SEAT, Vector2(44.5 + [0, 1, 2, -1, -2][i], 19.5), "usa_tank")
	var car: int = _foe(sim, "usa_light_vehicle", Vector2(31.0, 24.5))
	var due: int = 1200
	var killed: int = -1
	var left: int = -1
	var gaps: Array = []
	while sim.tick() < due + Skirmish.WAVE_WAIT + 300 and left < 0:
		if sim.tick() % 90 == 0 and killed < 0: Economy.send(sim, {"type": "move", "entity_ids": [car], "target": [31.0 if (sim.tick() / 90) % 2 == 0 else 29.0, 24.5]})
		if killed < 0: gaps.append(_home_gap(sim, car))
		Skirmish.issue_opponent(sim, SEAT, due)
		if Skirmish.decides(sim.tick(), SEAT) and sim.snapshot().pending_commands.any(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "attack" and command.target_id != car): left = sim.tick()
		sim.step()
		if killed < 0 and _unit(sim, car).is_empty(): killed = sim.tick()
	var gap: Array = [gaps.min(), gaps.max()]
	runner.check(gap[0] < Skirmish.DEFENCE_RADIUS and gap[1] > Skirmish.DEFENCE_RADIUS and gap[1] < Skirmish.RELEASE_RADIUS, "P25 pacer premise: the car crosses the %s-cell defence line and stays inside the release ring, got %s" % [Skirmish.DEFENCE_RADIUS, gap])
	runner.check(killed >= 0 and killed < due, "P25 pacer the five tanks kill the car before the wave is due, killed at %d" % killed)
	runner.check(left >= due and left < due + Skirmish.WAVE_WAIT - 600, "P25 pacer the wave leaves well before its wait cap (%d), left at %d" % [due + Skirmish.WAVE_WAIT, left])
	return true

# Fog: an idle tank at the base is sent after an unarmed runner that goes north faster than it can follow and leaves its sight, still inside the release ring.
func _vanishing_car() -> Array:
	var sim: RefCounted = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000, "human", 11)
	sim.add_player(SEAT, 0, "human", 12)
	Economy.add_completed(sim, SEAT, "usa_command_center", Vector2i(40, 26))
	Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	Economy.add_completed(sim, SEAT, "usa_barracks", Vector2i(46, 18))
	var runner_kind: Dictionary = Registry.kind("usa_builder").duplicate(true)
	runner_kind.speed = 3.0
	Registry.add_test_kind("x_runner", runner_kind)
	Economy.add_completed(sim, 1, "usa_barracks", Vector2i(20, 2))
	var spotter: int = sim.spawn(SEAT, Vector2(21.5, 8.5), "usa_builder")
	for i in range(3): sim.step()
	sim.remove_object(spotter)
	var tank: int = sim.spawn(SEAT, Vector2(44.5, 22.5), "usa_tank")
	var car: int = _foe(sim, "x_runner", Vector2(44.5, 11.5))
	var rows: Array = []
	var running: bool = false
	var end: int = sim.tick() + 600
	while sim.tick() < end:
		Economy.set_hp(sim, car, Registry.kind("usa_builder").max_hp)
		Skirmish.issue_opponent(sim, SEAT, 1000000)
		var chaser: Dictionary = _unit(sim, tank)
		if Skirmish.decides(sim.tick(), SEAT):
			var moves: Array = sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "move" and command.entity_ids.has(tank))
			rows.append({"tick": sim.tick(), "mode": chaser.combat.mode, "target": chaser.combat.target_id, "car": car, "seen": sim.bot_state(SEAT).entities.any(func(unit: Dictionary) -> bool: return unit.id == car), "home_gap": _home_gap(sim, car), "moves": moves.size()})

		if not running and chaser.combat.mode == "attack" and chaser.combat.target_id == car:
			running = true
			Economy.send(sim, {"type": "move", "entity_ids": [car], "target": [44.5, 2.5]})
		sim.step()
	Registry.clear_test_kinds()
	return rows

func test_leash_a_chaser_whose_target_left_its_sight_walks_home(runner) -> bool:
	var rows: Array = _vanishing_car()
	var lost: int = rows.find_custom(func(row: Dictionary) -> bool: return row.target == row.car and not row.seen)
	runner.check(lost >= 0 and rows[lost].home_gap < Skirmish.RELEASE_RADIUS, "P25 unseen premise: the chaser still holds its order on a runner the bot cannot see, inside the release ring, got %s" % [rows])
	runner.check(lost >= 0 and lost + 1 < rows.size() and rows[lost + 1].target == null and rows[lost + 1].mode == "move", "P25 unseen at the next decision the chaser is walking home, got %s" % [rows.slice(maxi(lost, 0), lost + 2)])
	runner.check(lost >= 0 and lost + 1 < rows.size() and rows.slice(lost + 1).all(func(row: Dictionary) -> bool: return row.target != row.car or row.seen), "P25 unseen the chaser is not sent after the car unless it is seen again, got %s" % [rows.slice(lost)])
	return true

# P25 step 3, mix shift: the bot counts the army it has seen and, while infantry is over half of it by cost, buys and sends anti-infantry units first.
const MIX_ANTI: Array[String] = ["china_rifle_infantry", "china_tank", "frc_light_vehicle", "frc_rifle_infantry", "usa_light_vehicle", "usa_rifle_infantry"]
const MIX_STOCK: Array[String] = ["usa_rifle_infantry", "usa_rocket_infantry", "usa_tank", "usa_light_vehicle"]
const MIX_FOES := Vector2(9.5, 8.5)

func _mix_count_anti(kinds: Array) -> int:
	return kinds.filter(func(kind: String) -> bool: return MIX_ANTI.has(kind)).size()

func test_mix_anti_infantry_kinds_come_from_the_weapon_data(runner) -> bool:
	var found: Array = []
	for faction: String in ["usa", "china", "frc"]:
		for kinds: Array in Registry.faction(faction).units_for.values():
			found.append_array(kinds.filter(Skirmish.anti_infantry))
	found.sort()
	runner.check(found == MIX_ANTI, "P25 mix the anti-infantry kinds derived from the weapons are Riflemen and Scout Cars (usa), Militia and Rotary Gun Tanks (china), Insurgents and Armed Pickups (frc), got %s" % [found])
	var gun: Dictionary = Registry.kind("usa_tank").duplicate(true)
	gun.weapon = "rifle"
	Registry.add_test_kind("x_rifle_tank", gun)
	var cannon: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
	cannon.weapon = "cannon"
	Registry.add_test_kind("x_cannon_rifleman", cannon)
	var blast: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
	blast.weapon = "sapper_charge"
	Registry.add_test_kind("x_blast_rifleman", blast)
	var verdicts: Array = [Skirmish.anti_infantry("x_rifle_tank"), Skirmish.anti_infantry("x_cannon_rifleman"), Skirmish.anti_infantry("x_blast_rifleman")]
	Registry.clear_test_kinds()
	runner.check(verdicts == [true, false, false], "P25 mix the verdict follows the weapon, not the kind's name or class, and a blast that hurts tanks as much as men is no anti-infantry weapon, got %s" % [verdicts])
	return true

# One bot seat with ready units at its rally and the foes' kinds and counts standing at `foe_at`. In fog a second builder is the only eye on them.
func _mix_sim(foes: Array, revealed: bool, foe_at: Vector2, stock_of: Dictionary) -> Dictionary:
	var sim: RefCounted = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000, "human", 11)
	sim.add_player(SEAT, 0, "human", 12)
	sim.spawn(SEAT, Vector2(46.5, 28.5), "usa_builder")
	Economy.add_completed(sim, SEAT, "usa_command_center", Vector2i(40, 26))
	Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	var viewer: int = -1
	if revealed: Economy.reveal(sim)
	else: viewer = sim.spawn(SEAT, MIX_FOES, "usa_builder")
	var kind_of := {}
	for kind: String in stock_of:
		for id: int in _ready(sim, kind, stock_of[kind]): kind_of[id] = kind
	var foe_ids: Array = []
	for foe: Array in foes:
		foe_ids.append_array(_around(sim, 1, foe_at, foe[0], foe[1]))
	return {"sim": sim, "kind_of": kind_of, "foe_ids": foe_ids, "viewer": viewer}

func _mix_stock(count: int = 8) -> Dictionary:
	var stock_of := {}
	for kind: String in MIX_STOCK: stock_of[kind] = count
	return stock_of

# Wave 0 leaves at once and what stays behind is removed; the same stock is put back at tick `due` and the second wave's kinds are returned (it leaves at tick 2702 or `due`, whichever is later). The foes vanish in view at tick `vanish`; in fog the bot's only viewer is lost at tick `blind`, which leaves the foes standing unseen.
func _mix_roster(foes: Array, due: int = 0, vanish: int = -1, revealed: bool = true, foe_at: Vector2 = MIX_FOES, blind: int = -1, stock_of: Dictionary = {}, prep: Callable = Callable()) -> Array:
	var counts: Dictionary = _mix_stock() if stock_of.is_empty() else stock_of
	var world: Dictionary = _mix_sim(foes, revealed, foe_at, counts)
	var sim: RefCounted = world.sim
	var rec: Dictionary = _log()
	var restocked: bool = false
	var leftovers_gone: bool = false
	if prep.is_valid(): prep.call(world)
	var stop: int = maxi(due, sim.tick() + 2702) + 120
	while rec.launches.size() < 2 and sim.tick() < stop:
		if sim.tick() == vanish:
			for id: int in world.foe_ids: sim.remove_object(id)
		if sim.tick() == blind: sim.remove_object(world.viewer)
		if not rec.launches.is_empty() and not leftovers_gone:
			leftovers_gone = true
			for id: int in world.kind_of:
				if not rec.seen.has(id): sim.remove_object(id)
		if not restocked and not rec.launches.is_empty() and sim.tick() >= due:
			restocked = true
			for kind: String in counts:
				for id: int in _ready(sim, kind, counts[kind]): world.kind_of[id] = kind
		_play(sim, rec, sim.tick() + 1, 0)
	return [] if rec.launches.size() < 2 else rec.launches[1].ids.map(func(id: int) -> String: return world.kind_of[id])

# Ten Riflemen that cannot shoot, so the viewer that watches them lives; the caller clears the test kinds.
func _mix_unarmed_foes() -> Array:
	var row: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
	row.weapon = ""
	Registry.add_test_kind("x_mix_foe", row)
	return [["x_mix_foe", 10]]

# The last decision tick at which the seat still saw a foe once its viewer was lost at `blind`.
func _mix_last_sight(foes: Array, blind: int) -> int:
	var world: Dictionary = _mix_sim(foes, false, MIX_FOES, _mix_stock())
	var sim: RefCounted = world.sim
	var last: int = -1
	while sim.tick() < blind + 600:
		if sim.tick() == blind: sim.remove_object(world.viewer)
		if Skirmish.decides(sim.tick(), SEAT) and sim.bot_state(SEAT).entities.any(func(unit: Dictionary) -> bool: return world.foe_ids.has(unit.id)): last = sim.tick()
		sim.step()
	return last

func test_mix_wave_takes_anti_infantry_first_while_infantry_is_over_half(runner) -> bool:
	var control: Array = _mix_roster([])
	runner.check(control.size() == 11 and _mix_count_anti(control) == 0 and control.count("usa_tank") == 6, "P25 mix premise: with no foe seen wave 1 takes the dearest first, 6 tanks and 5 Rocket Troopers, got %s" % [control])
	var shifted: Array = _mix_roster([["usa_rifle_infantry", 10]])
	runner.check(shifted.count("usa_light_vehicle") == 7 and shifted.count("usa_rifle_infantry") == 7 and shifted.size() == 14, "P25 mix seen infantry: wave 1 takes anti-infantry first, still alternating vehicle and infantry (7 Scout Cars, 7 Riflemen reach 6,475), got %s" % [shifted])
	return true

func test_mix_memory_lasts_5400_ticks_after_the_last_sighting(runner) -> bool:
	runner.check(Skirmish.SEEN_TICKS == 5400, "P25 mix a seen unit counts for 5,400 ticks (3 minutes), got %d" % [Skirmish.SEEN_TICKS])
	var foes: Array = _mix_unarmed_foes()
	for blind: int in [3, 2972]:
		var last: int = _mix_last_sight(foes, blind)
		var held: Array = _mix_roster(foes, last + 5370, -1, false, MIX_FOES, blind)
		var lapsed: Array = _mix_roster(foes, last + 5400, -1, false, MIX_FOES, blind)
		runner.check(last >= blind and _mix_count_anti(held) == held.size() and not held.is_empty(), "P25 mix foes last seen at tick %d (the viewer lost at %d) still count at the decision 5,370 ticks later, got %s" % [last, blind, held])
		runner.check(_mix_count_anti(lapsed) == 0 and not lapsed.is_empty(), "P25 mix and no longer 5,400 ticks after they were last seen, got %s" % [lapsed])
	Registry.clear_test_kinds()
	return true

func test_mix_foes_that_walk_into_fog_keep_counting(runner) -> bool:
	var foes: Array = _mix_unarmed_foes()
	var last: int = _mix_last_sight(foes, 100)
	var gone: Array = _mix_roster(foes, 0, -1, false, MIX_FOES, 100)
	Registry.clear_test_kinds()
	runner.check(last >= 100 and last < 400 and not gone.is_empty() and _mix_count_anti(gone) == gone.size(), "P25 mix foes the bot lost to fog (last seen at tick %d) still count at the decision at tick 2702, got %s" % [last, gone])
	return true

func test_mix_foes_that_are_gone_from_a_spot_in_view_are_dropped_at_the_next_decision(runner) -> bool:
	for revealed: bool in [true, false]:
		var foes: Array = _mix_unarmed_foes()
		var kept: Array = _mix_roster(foes, 0, -1, revealed)
		var dropped: Array = _mix_roster(foes, 0, 2700, revealed)
		Registry.clear_test_kinds()
		runner.check(not kept.is_empty() and _mix_count_anti(kept) == kept.size(), "P25 mix control (revealed %s): foes still standing in view keep the shift on, got %s" % [revealed, kept])
		runner.check(not dropped.is_empty() and _mix_count_anti(dropped) == 0, "P25 mix (revealed %s) foes killed in view at tick 2700 are dropped at the decision at tick 2702, got %s" % [revealed, dropped])
	return true

func test_mix_waits_for_an_army_worth_four_mean_units(runner) -> bool:
	var floor_cost: int = 4 * Skirmish.faction_unit_cost("usa")
	for entry: Array in [["x_floor_under", floor_cost - 1], ["x_floor_at", floor_cost]]:
		var row: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
		row.cost = entry[1]
		Registry.add_test_kind(entry[0], row)
	var under: Array = _mix_roster([["x_floor_under", 1]])
	var at: Array = _mix_roster([["x_floor_at", 1]])
	Registry.clear_test_kinds()
	runner.check(not under.is_empty() and _mix_count_anti(under) == 0, "P25 mix one foe just under 4 x 531 = 2,124 does not turn the shift on, got %s" % [under])
	runner.check(not at.is_empty() and _mix_count_anti(at) == at.size(), "P25 mix one foe worth exactly 2,124 does, got %s" % [at])
	var nine: Array = _mix_roster([["usa_rifle_infantry", 9]])
	var ten: Array = _mix_roster([["usa_rifle_infantry", 10]])
	runner.check(_mix_count_anti(nine) == 0 and _mix_count_anti(ten) == ten.size() and not nine.is_empty() and not ten.is_empty(), "P25 mix nine Riflemen (2,025) stay under the floor, ten (2,250) are over it, got %s and %s" % [nine, ten])
	return true

func test_mix_unseen_infantry_is_not_counted(runner) -> bool:
	var seen: Array = _mix_roster([["usa_rifle_infantry", 10]], 0, -1, false)
	runner.check(_mix_count_anti(seen) == seen.size() and not seen.is_empty(), "P25 mix control: infantry in the bot's sight counts under fog, got %s" % [seen])
	var hidden: Array = _mix_roster([["usa_rifle_infantry", 10]], 0, -1, false, Vector2(4.5, 26.5))
	runner.check(not hidden.is_empty() and _mix_count_anti(hidden) == 0, "P25 mix infantry the bot never saw does not count, got %s" % [hidden])
	return true

func test_mix_infantry_share_is_by_cost_and_must_pass_half(runner) -> bool:
	var half: Array = _mix_roster([["usa_rifle_infantry", 8], ["usa_tank", 2]])
	var over: Array = _mix_roster([["usa_rifle_infantry", 9], ["usa_tank", 2]])
	runner.check(not half.is_empty() and _mix_count_anti(half) == 0, "P25 mix infantry exactly half of the seen cost (1,800 of 3,600) is not more than half, got %s" % [half])
	runner.check(not over.is_empty() and _mix_count_anti(over) == over.size(), "P25 mix infantry just over half (2,025 of 3,825) turns the shift on, got %s" % [over])
	var many: Array = _mix_roster([["usa_rifle_infantry", 12], ["usa_tank", 4]])
	runner.check(not many.is_empty() and _mix_count_anti(many) == 0, "P25 mix the share is cost, not head count: 12 of 16 units but 2,700 of 6,300, got %s" % [many])
	return true

func test_mix_builders_and_collectors_are_no_army(runner) -> bool:
	var roster: Array = _mix_roster([["usa_rifle_infantry", 10], ["usa_builder", 2], ["usa_collector", 2]])
	runner.check(not roster.is_empty() and _mix_count_anti(roster) == roster.size(), "P25 mix two Bulldozers and two Supply Helicopters (4,400) do not dilute the seen army: ten Riflemen are all of it, got %s" % [roster])
	return true

# Everything the seat bought, per building id, over `ticks` decisions' worth of game time; seat 1 stands `foes` of `kind`.
func _mix_buys(base: Array, foes: Array, ticks: int, wave_zero: bool = false) -> Dictionary:
	var sim: RefCounted = _br7(20000, base, 0, wave_zero)
	stock(sim, SEAT, "usa_collector", 3)
	for foe: Array in foes: stock(sim, 1, foe[0], foe[1])
	var bought := {}
	while sim.tick() < ticks:
		if Skirmish.decides(sim.tick(), SEAT):
			_decide_br7(sim)
			for command: Dictionary in _produced(sim): bought.get_or_add(command.building_id, []).append(command.unit_kind)
		sim.step()
	var of_kind := {}
	for building: Dictionary in sim.snapshot().buildings:
		if building.owner == SEAT: of_kind[building.kind] = building.id
	return {"bought": bought, "of_kind": of_kind}

func _mix_row(run: Dictionary, building: String, count: int = 6) -> Array:
	return run.bought.get(run.of_kind.get(building, -1), []).slice(0, count)

func test_mix_two_of_three_buys_are_anti_infantry_and_the_heavy_keeps_its_turn(runner) -> bool:
	var control: Dictionary = _mix_buys(HEAVY_BASE, [], 4000)
	var shifted: Dictionary = _mix_buys(HEAVY_BASE, [["usa_rifle_infantry", 10]], 4000)
	runner.check(_mix_row(control, "usa_barracks") == ["usa_rifle_infantry", "usa_rocket_infantry", "usa_rifle_infantry", "usa_rocket_infantry", "usa_rifle_infantry", "usa_rocket_infantry"], "P25 mix control: with no infantry seen the barracks buys its least-owned kind in turn, got %s" % [_mix_row(control, "usa_barracks")])
	runner.check(_mix_row(shifted, "usa_barracks") == ["usa_rifle_infantry", "usa_rifle_infantry", "usa_rocket_infantry", "usa_rifle_infantry", "usa_rifle_infantry", "usa_rocket_infantry"], "P25 mix while infantry is over half, two barracks buys in three are anti-infantry, got %s" % [_mix_row(shifted, "usa_barracks")])
	runner.check(_mix_row(shifted, "usa_factory", 4) == ["usa_light_vehicle", "usa_light_vehicle", "usa_tank", "usa_light_vehicle"], "P25 mix the line factory follows the same two in three, got %s" % [_mix_row(shifted, "usa_factory", 4)])
	runner.check(_mix_row(shifted, "usa_heavy_factory", 3) == ["usa_heavy_tank", "usa_heavy_tank", "usa_heavy_tank"], "P25 mix the heavy factory buys only heavies, whatever the turn, got %s" % [_mix_row(shifted, "usa_heavy_factory", 3)])
	return true

func test_mix_turns_are_counted_per_building(runner) -> bool:
	var base := ["usa_power_plant", "usa_supply_center", "usa_barracks"]
	var sim: RefCounted = _br7(20000, base, 0, true)
	stock(sim, SEAT, "usa_collector", 3)
	stock(sim, 1, "usa_rifle_infantry", 10)
	var first: int = sim.snapshot().buildings.filter(func(building: Dictionary) -> bool: return building.owner == SEAT and building.kind == "usa_barracks")[0].id
	var second: int = Economy.add_completed(sim, SEAT, "usa_barracks", MapData.slot(sim.map_data(), SEAT, "usa_barracks") + Vector2i(-4, 0))
	var rally: Vector2 = Vector2(MapData.start_cell(sim.map_data(), SEAT)) + Vector2(0.5, 3.5)
	sim.issue_command({"type": "set_rally", "building_id": second, "target": [rally.x, rally.y], "tick": 0, "player": SEAT, "sequence": sim.last_sequence(SEAT) + 1})
	var bought := {}
	while sim.tick() < 2000:
		if Skirmish.decides(sim.tick(), SEAT):
			_decide_br7(sim)
			for command: Dictionary in _produced(sim): bought.get_or_add(command.building_id, []).append(command.unit_kind)
		sim.step()
	var expected: Array = ["usa_rifle_infantry", "usa_rifle_infantry", "usa_rocket_infantry"]
	runner.check(bought.get(first, []).slice(0, 3) == expected and bought.get(second, []).slice(0, 3) == expected, "P25 mix each barracks counts its own buys: both go anti, anti, other, got %s" % [bought])
	return true

func _mix_stock_in(sim: RefCounted, seat: int, counts: Dictionary, kind_of: Dictionary) -> void:
	for kind: String in counts:
		for id: int in stock(sim, seat, kind, counts[kind]): kind_of[id] = kind

func _mix_kinds(row: Dictionary, kind_of: Dictionary) -> Array:
	return row.ids.map(func(id: int) -> String: return kind_of[id])

# Seat A of a two-seat team against ten Riflemen (or none): wave 0 and wave 1 from the same stock, B holds nothing.
func _mix_cap_run(foes: bool) -> Array:
	var sim: RefCounted = _crown()
	if foes: stock(sim, 1, "usa_rifle_infantry", 10)
	var kind_of := {}
	var rec: Dictionary = _log()
	var counts := {"usa_tank": 6, "usa_light_vehicle": 6, "usa_rocket_infantry": 6, "usa_rifle_infantry": 20}
	_mix_stock_in(sim, A, counts, kind_of)
	_both(sim, rec, DUE + 2 * Skirmish.DECISION_TICKS)
	if _of(rec, A).is_empty(): return []
	var first: int = _of(rec, A)[0].tick
	_mix_stock_in(sim, A, counts, kind_of)
	_both(sim, rec, first + 2700 + 2 * Skirmish.DECISION_TICKS)
	return [] if _of(rec, A).size() < 2 else [_mix_kinds(_of(rec, A)[0], kind_of), _mix_kinds(_of(rec, A)[1], kind_of)]

func test_mix_wave_zero_keeps_cost_order_and_later_waves_go_anti_infantry_first(runner) -> bool:
	var control: Array = _mix_cap_run(false)
	var shifted: Array = _mix_cap_run(true)
	runner.check(control.size() == 2 and shifted.size() == 2, "P25 mix premise: both runs launch two waves, got %s and %s" % [control.size(), shifted.size()])
	if control.size() < 2 or shifted.size() < 2: return true
	var target: int = Skirmish.WAVE_SIZES[0] * 2 * Skirmish.faction_unit_cost("usa")
	var cost: int = control[0].map(Skirmish.unit_cost).reduce(func(sum: int, value: int) -> int: return sum + value, 0)
	runner.check(control[0].size() <= 16 and cost >= target, "P25 mix premise: within the 16-unit cap the cost order reaches the team target %d, got %d over %d units" % [target, cost, control[0].size()])
	runner.check(shifted[0] == control[0], "P25 mix wave 0 keeps the cost order whatever the bot has seen (anti-infantry first would stop at the cap short of the target), got %s" % [shifted[0]])
	runner.check(_mix_count_anti(shifted[1]) > _mix_count_anti(control[1]) and shifted[1].count("usa_light_vehicle") > control[1].count("usa_light_vehicle"), "P25 mix wave 1 takes anti-infantry first, got %s against %s without foes" % [shifted[1], control[1]])
	return true

# B joins A's wave 0 and then wave 1; returns the kinds B sends in each.
func _mix_joiner_run(foes: bool) -> Array:
	var sim: RefCounted = _crown()
	if foes: stock(sim, 1, "usa_rifle_infantry", 10)
	var kind_of := {}
	var rec: Dictionary = _log()
	var mixed := {"usa_light_vehicle": 4, "usa_tank": 4, "usa_rifle_infantry": 4, "usa_rocket_infantry": 4}
	_mix_stock_in(sim, A, {"usa_tank": 10}, kind_of)
	_mix_stock_in(sim, B, mixed, kind_of)
	_both(sim, rec, DUE + 3 * Skirmish.DECISION_TICKS)
	if _of(rec, A).is_empty() or _of(rec, B).is_empty(): return []
	for id: int in kind_of:
		if not rec.seen.has(id): sim.remove_object(id)
	_mix_stock_in(sim, A, {"usa_tank": 20}, kind_of)
	_mix_stock_in(sim, B, mixed, kind_of)
	_both(sim, rec, _of(rec, A)[0].tick + 2700 + 3 * Skirmish.DECISION_TICKS)
	return [] if _of(rec, B).size() < 2 else [_mix_kinds(_of(rec, B)[0], kind_of), _mix_kinds(_of(rec, B)[1], kind_of)]

func test_mix_a_joiner_takes_anti_infantry_first_after_wave_zero(runner) -> bool:
	var control: Array = _mix_joiner_run(false)
	var shifted: Array = _mix_joiner_run(true)
	runner.check(control.size() == 2 and shifted.size() == 2, "P25 mix premise: B joins A's wave 0 and wave 1 in both runs, got %s and %s" % [control, shifted])
	if control.size() < 2 or shifted.size() < 2: return true
	runner.check(shifted[0] == control[0] and _mix_count_anti(control[0]) < control[0].size(), "P25 mix a joiner of wave 0 keeps the cost order, got %s" % [shifted[0]])
	runner.check(shifted[1].count("usa_light_vehicle") == 4 and shifted[1].count("usa_rifle_infantry") == 4 and control[1].count("usa_light_vehicle") < 4, "P25 mix a joiner of wave 1 sends all its Scout Cars and Riflemen before its tanks and Rocket Troopers, got %s against %s" % [shifted[1], control[1]])
	return true

func test_mix_a_buy_that_fails_for_credits_does_not_advance_the_turn(runner) -> bool:
	var sim: RefCounted = _br7(1400, ["usa_power_plant", "usa_supply_center", "usa_barracks"], 0, true)
	stock(sim, SEAT, "usa_collector", 2)
	stock(sim, 1, "usa_rifle_infantry", 10)
	var first: int = Skirmish.next_decision(-1, SEAT)
	while sim.tick() < first: sim.step()
	var bought: Array = _decide_br7(sim)
	var barracks_tries: int = 1
	while sim.tick() < first + Skirmish.DECISION_TICKS:
		sim.step()
		if Skirmish.decides(sim.tick(), SEAT):
			bought.append_array(_decide_br7(sim))
			barracks_tries += 1
	var order: Dictionary = _queue_head(sim, "usa_supply_center")
	stock(sim, SEAT, "usa_collector", 1)
	var cancel: Dictionary = sim.issue_command({"type": "cancel_production", "building_id": order.get("building_id", -1), "production_id": order.get("production_id", -1), "tick": sim.tick(), "player": SEAT, "sequence": sim.last_sequence(SEAT) + 1})
	runner.check(bought == ["usa_collector"] and barracks_tries == 2 and cancel.ok, "P25 mix premise: the collector eats the credits so the barracks fails two decisions in a row, then the refund pays, got %s, %d, %s" % [bought, barracks_tries, cancel])
	var next: Array = []
	while next.is_empty() and sim.tick() < first + 6 * Skirmish.DECISION_TICKS:
		sim.step()
		if Skirmish.decides(sim.tick(), SEAT): next = _decide_br7(sim)
	runner.check(next == ["usa_rifle_infantry"], "P25 mix failed buys do not count: the first paid barracks buy is turn zero, an anti-infantry Rifleman, got %s" % [next])
	return true

func test_mix_enemy_passengers_are_no_army(runner) -> bool:
	var seen := {"premise": false}
	var load_up: Callable = func(world: Dictionary) -> void:
		for i in range(10): Economy.load_unit(runner, world.sim, world.foe_ids[2 + i], world.foe_ids[floori(i / 5.0)])
		seen.premise = world.sim.bot_state(SEAT).entities.filter(func(unit: Dictionary) -> bool: return unit.has("container_id")).size() == 10
	var roster: Array = _mix_roster([["usa_light_vehicle", 2], ["usa_rifle_infantry", 10]], 0, -1, true, MIX_FOES, -1, {}, load_up)
	runner.check(seen.premise, "P25 mix premise: with the fog off the seat's state lists the ten loaded Riflemen as rows with a container")
	runner.check(not roster.is_empty() and _mix_count_anti(roster) == 0, "P25 mix Riflemen riding in two enemy Scout Cars are no seen army (the cars alone are 1,400, under the floor), got %s" % [roster])
	return true

# P25 step 4, Sapper: the frc bot trains Sappers, keeps them out of its waves and sends one only where its blast pays at least twice its cost.
const SAPPER := "frc_suicide_infantry"
const SAP_HOME := Vector2(36.5, 24.5)
const SAP_FOE := Vector2(36.5, 18.5)
const SAP_PAIR := Vector2(36.5, 20.5)

func _frc_sim() -> RefCounted:
	return Economy.reveal(Skirmish.create(true, "human", {1: "usa", 2: "frc"}))

# The seat's first barracks buys, one decision at a time, with `foes` ([kind, count]) standing at the other seat's start from the beginning or from `arrive_after` buys on; they are removed once `gone_after` buys are made.
func _frc_buys(foes: Array, gone_after: int = -1, arrive_after: int = -1, count: int = 6) -> Array:
	var sim: RefCounted = _frc_sim()
	var barracks: int = Economy.add_completed(sim, SEAT, "frc_barracks", Skirmish.origin("frc_barracks", SEAT))
	var rally: Vector2 = Vector2(MapData.start_cell(sim.map_data(), SEAT)) + Vector2(0.5, 3.5)
	sim.issue_command({"type": "set_rally", "building_id": barracks, "target": [rally.x, rally.y], "tick": 0, "player": SEAT, "sequence": sim.last_sequence(SEAT) + 1})
	var standing: Array = []
	if arrive_after < 0:
		for foe: Array in foes: standing.append_array(stock(sim, 1, foe[0], foe[1]))
	var bought: Array = []
	while sim.tick() < 3000 + 600 * count and bought.size() < count:
		if bought.size() == arrive_after and standing.is_empty():
			for foe: Array in foes: standing.append_array(stock(sim, 1, foe[0], foe[1]))
		if bought.size() == gone_after:
			for id: int in standing: sim.remove_object(id)
			standing = []
		if Skirmish.decides(sim.tick(), SEAT):
			Skirmish.decide(sim, SEAT, 99999)
			for command: Dictionary in sim.snapshot().pending_commands:
				if command.player == SEAT and command.type == "produce" and command.building_id == barracks: bought.append(command.unit_kind)
		sim.step()
	return bought

func test_sapper_is_the_frc_barracks_third_kind_and_comes_in_turn(runner) -> bool:
	var kinds: Array = Registry.faction("frc").units_for.frc_barracks
	runner.check(kinds == ["frc_rifle_infantry", "frc_rocket_infantry", SAPPER] and not Skirmish.anti_infantry(SAPPER), "P25s the frc barracks' bot list ends with the Sapper, which is not an anti-infantry kind by the weapon data, got %s" % [kinds])
	var turns: Array = [Skirmish.unit_for("frc", "frc_barracks", []), Skirmish.unit_for("frc", "frc_barracks", [kinds[0]]), Skirmish.unit_for("frc", "frc_barracks", [kinds[0], kinds[1]]), Skirmish.unit_for("frc", "frc_barracks", kinds)]
	runner.check(turns == [kinds[0], kinds[1], SAPPER, kinds[0]], "P25s the least-owned turn reaches the Sapper third, got %s" % [turns])
	var tank: Array = _frc_buys([["usa_tank", 1]])
	runner.check(tank == [kinds[0], kinds[1], SAPPER, kinds[0], kinds[1], SAPPER], "P25s with an enemy vehicle seen the barracks buys Insurgent, Rocket Fighter, Sapper in turn, got %s" % [tank])
	var both: Array = _frc_buys([["usa_rifle_infantry", 10], ["usa_tank", 1]])
	runner.check(both == [kinds[0], kinds[0], kinds[1], kinds[0], kinds[0], SAPPER], "P25s against an infantry army with a vehicle seen the Sapper falls in the other-kinds pool: two Insurgents, then the least-owned of Rocket Fighter and Sapper, got %s" % [both])
	return true

func test_sapper_is_bought_only_while_an_enemy_vehicle_is_remembered(runner) -> bool:
	var kinds: Array = Registry.faction("frc").units_for.frc_barracks
	var rifle: String = kinds[0]
	var rocket: String = kinds[1]
	var none: Array = _frc_buys([])
	runner.check(none == [rifle, rocket, rifle, rocket, rifle, rocket], "P25s with no enemy vehicle seen the barracks skips its Sapper turn and buys the next kind in turn, got %s" % [none])
	var soldiers: Array = _frc_buys([["usa_rifle_infantry", 10]])
	runner.check(soldiers == [rifle, rifle, rocket, rifle, rifle, rocket], "P25s ten seen Riflemen shift the mix but bring no Sapper, got %s" % [soldiers])
	var builder: Array = _frc_buys([["usa_builder", 2], ["china_collector", 2]])
	runner.check(builder == none, "P25s a seen Bulldozer or Supply Truck (a collector of vehicle class) is no army vehicle, got %s" % [builder])
	var gone: Array = _frc_buys([["usa_tank", 1]], 4)
	runner.check(gone == [rifle, rocket, SAPPER, rifle, rocket, rifle], "P25s a vehicle that left the spot in view is forgotten at the next decision, and the Sapper turn is skipped again, got %s" % [gone])
	return true

func test_sapper_comes_at_most_every_third_buy_and_catches_nothing_up(runner) -> bool:
	var kinds: Array = Registry.faction("frc").units_for.frc_barracks
	var late: Array = _frc_buys([["usa_tank", 1]], -1, 8, 15)
	var sappers: Array = []
	for i in range(late.size()):
		if late[i] == SAPPER: sappers.append(i)
	runner.check(late.size() == 15 and late.slice(0, 8).count(SAPPER) == 0, "P25s premise: fifteen buys, none of the first eight a Sapper while no vehicle is remembered, got %s" % [late])
	runner.check(not sappers.is_empty() and sappers.all(func(at: int) -> bool: return at >= 8 and at % 3 == 2), "P25s the Sapper takes only every third buy once the tank appears, not the turns it missed, got %s at %s" % [late, sappers])
	runner.check(sappers.size() == 3 and late.slice(8).count(SAPPER) == 3 and kinds.has(SAPPER), "P25s one Sapper in three buys after the tank appears, got %s" % [late])
	return true

# Wave 0 of a lone frc bot: `tanks` Light Tanks and `sappers` Sappers ready at the rally; what leaves at the first decisions.
func _frc_wave(tanks: int, sappers: int) -> Dictionary:
	var sim: RefCounted = _frc_sim()
	var armour: Array = stock(sim, SEAT, "frc_tank", tanks)
	var charges: Array = stock(sim, SEAT, SAPPER, sappers)
	var rec: Dictionary = _log()
	_play(sim, rec, 100, 0)
	return {"launches": rec.launches, "tanks": armour, "sappers": charges}

func test_sapper_rides_a_wave_but_stays_out_of_its_size_and_the_means(runner) -> bool:
	var data: Array = ["frc_rifle_infantry", "frc_rocket_infantry", "frc_light_vehicle", "frc_tank"].map(func(kind: String) -> int: return Skirmish.unit_cost(kind))
	runner.check(Skirmish.faction_unit_cost("frc") == 387 and data == [150, 300, 500, 600], "P25s the frc opening mean stays 387 with the Sapper on the barracks list, got %d" % Skirmish.faction_unit_cost("frc"))
	var short: Dictionary = _frc_wave(4, 4)
	runner.check(short.tanks.size() == 4 and short.sappers.size() == 4 and short.launches.is_empty(), "P25s four Light Tanks and four ready Sappers (3,200) do not reach the 3,096 target: Sappers add no ready cost, got %s" % [short.launches])
	var enough: Dictionary = _frc_wave(6, 4)
	runner.check(enough.launches.size() == 1 and enough.launches[0].ids == enough.tanks, "P25s six Light Tanks leave as wave 0 and no Sapper is in the wave's order, got %s" % [enough.launches])
	var riding: Dictionary = _ride(RALLY)
	var follows: Array = _follows(riding)
	runner.check(not follows.is_empty() and riding.launch >= 0 and riding.orders.all(func(row: Dictionary) -> bool: return not (row.ids.has(riding.sapper) and row.ids.size() > 1)), "P25s the Sapper rides the wave on a move order of its own, in no order of the wave's, got %s" % [riding.orders])
	return true

# Seat 2's lone bot: five Tanks and a Sapper (when `with_sapper`) standing at `sapper_at`, `foes` of seat 1 where listed, run to the launch and `decisions` decisions beyond.
func _ride(sapper_at: Vector2, foes: Array = [], decisions: int = 3, with_sapper: bool = true) -> Dictionary:
	var sim: RefCounted = _sap_sim()
	var tanks: Array = _ready(sim, "usa_tank", 5)
	var run := {"sim": sim, "tanks": tanks, "sapper": sim.spawn(SEAT, sapper_at, SAPPER) if with_sapper else -1, "foes": _sap_foes(sim, foes), "orders": [], "launch": -1}
	while run.launch < 0 and sim.tick() < 300: _ride_for(run, 1)
	_ride_for(run, decisions * Skirmish.DECISION_TICKS)
	return run

func _ride_for(run: Dictionary, ticks: int) -> void:
	var until: int = run.sim.tick() + ticks
	while run.sim.tick() < until:
		Skirmish.issue_opponent(run.sim, SEAT, 0)
		if Skirmish.decides(run.sim.tick(), SEAT): _ride_note(run)
		run.sim.step()

func _ride_note(run: Dictionary) -> void:
	var live: Array = run.tanks.filter(func(id: int) -> bool: return not _unit(run.sim, id).is_empty())
	for command: Dictionary in run.sim.snapshot().pending_commands:
		if command.player != SEAT or not command.has("entity_ids"): continue
		if run.launch < 0 and command.type == "attack" and command.entity_ids.has(run.tanks[0]): run.launch = run.sim.tick()
		run.orders.append({"tick": run.sim.tick(), "type": command.type, "ids": command.entity_ids.duplicate(), "target": command.get("target"), "target_id": command.get("target_id"), "mean": _mean(run.sim, live) if not live.is_empty() else null})

func _orders_of(run: Dictionary) -> Array:
	return run.orders.filter(func(row: Dictionary) -> bool: return row.ids.has(run.sapper))

# The Sapper's moves toward where the wave stands (anything but the way home).
func _follows(run: Dictionary) -> Array:
	return _orders_of(run).filter(func(row: Dictionary) -> bool: return row.type == "move" and row.ids == [run.sapper] and row.mean != null and Vector2(row.target[0], row.target[1]).distance_to(row.mean) < 0.01)

func test_a_sapper_idle_at_the_rally_joins_the_wave_that_launches_as_a_rider(runner) -> bool:
	var with: Dictionary = _ride(RALLY)
	var without: Dictionary = _ride(RALLY, [], 3, false)
	var launch: Array = with.orders.filter(func(row: Dictionary) -> bool: return row.type == "attack" and row.ids.has(with.tanks[0]))
	runner.check(with.launch >= 0 and with.launch == without.launch and launch.size() == 1 and launch[0].ids.size() == 5 and not launch[0].ids.has(with.sapper), "P25r a Sapper at the rally changes neither the tick nor the order of the launch, got %s against %s" % [with.launch, without.launch])
	var follows: Array = _follows(with)
	runner.check(not follows.is_empty() and follows[0].tick > with.launch, "P25r the Sapper idle at the rally rides: it is sent to the mean position of the wave after the launch, got %s" % [_orders_of(with)])
	return true

func test_a_sapper_not_at_the_rally_does_not_join(runner) -> bool:
	var walking: Dictionary = _ride(SAP_HOME)
	runner.check(walking.launch >= 0 and not _orders_of(walking).is_empty() and _follows(walking).is_empty(), "P25r a Sapper walking to the rally when the wave leaves does not ride, got %s" % [_orders_of(walking)])
	var striking: Dictionary = _ride(SAP_HOME, [["usa_builder", SAP_FOE]])
	var strikes: Array = _orders_of(striking).filter(func(row: Dictionary) -> bool: return row.type == "attack")
	runner.check(strikes.size() == 1 and _follows(striking).is_empty(), "P25r a Sapper already on its way to a strike does not ride, got %s" % [_orders_of(striking)])
	return true

func test_a_rider_receives_none_of_the_waves_orders_not_even_a_detour(runner) -> bool:
	var sim: RefCounted = _world()
	var sapper: int = sim.spawn(SEAT, RALLY, SAPPER)
	var rec: Dictionary = _log()
	var run: Dictionary = _detour_set(sim, rec)
	_run_to(sim, rec, run.first + 3 * Skirmish.DECISION_TICKS)
	var named: Array = rec.orders.filter(func(row: Dictionary) -> bool: return row.ids.has(sapper))
	var detours: Array = rec.orders.filter(func(row: Dictionary) -> bool: return row.tick >= run.first and row.target == run.battery and row.ids.size() > 1)
	runner.check(not detours.is_empty() and rec.orders.size() > 1, "P25r premise: the wave is sent on a detour at the hurt tank, got %s" % [rec.orders])
	runner.check(named.all(func(row: Dictionary) -> bool: return row.ids == [sapper]), "P25r no order of the wave, the detour included, names the rider, got %s" % [named])
	return true

func test_a_rider_strikes_a_paying_vehicle_near_its_wave_and_never_a_lone_soldier(runner) -> bool:
	var spot := Vector2(RALLY.x, RALLY.y - 13.0)
	var vehicle: Dictionary = _ride(RALLY, [["usa_builder", spot]])
	var strikes: Array = _orders_of(vehicle).filter(func(row: Dictionary) -> bool: return row.type == "attack")
	runner.check(strikes.size() == 1 and strikes[0].ids == [vehicle.sapper] and strikes[0].target_id == vehicle.foes[0] and strikes[0].tick > vehicle.launch, "P25r a rider strikes a vehicle within reach of its wave, got %s" % [_orders_of(vehicle)])
	var soldier: Dictionary = _ride(RALLY, [["usa_rifle_infantry", spot]])
	runner.check(soldier.launch >= 0 and _orders_of(soldier).all(func(row: Dictionary) -> bool: return row.type != "attack"), "P25r a rider is never sent at a lone soldier, got %s" % [_orders_of(soldier)])
	return true

func test_a_rider_whose_target_leaves_the_strike_area_follows_its_wave_again(runner) -> bool:
	var run: Dictionary = _ride(RALLY, [["usa_builder", Vector2(RALLY.x, RALLY.y - 13.0)]], 1)
	var foe: int = run.foes[0]
	runner.check(_orders_of(run).any(func(row: Dictionary) -> bool: return row.type == "attack" and row.target_id == foe), "P25r premise: the rider is sent at the builder, got %s" % [_orders_of(run)])
	var before: int = run.orders.size()
	Economy.send(run.sim, {"type": "move", "entity_ids": [foe], "target": [RALLY.x + 3.0, 0.5]})
	_ride_for(run, 12 * Skirmish.DECISION_TICKS)
	var after: Array = run.orders.slice(before).filter(func(row: Dictionary) -> bool: return row.ids.has(run.sapper))
	runner.check(not after.is_empty() and after.all(func(row: Dictionary) -> bool: return row.target != [RALLY.x, RALLY.y]) and not _follows(run).is_empty(), "P25r a rider whose target ran out of the strike area goes back to its wave, not home, got %s" % [after])
	return true

func test_a_rider_is_released_and_walks_back_when_its_wave_ends(runner) -> bool:
	var run: Dictionary = _ride(RALLY, [], 16)
	var far: float = _where(run.sim, run.sapper).distance_to(RALLY)
	for id: int in run.tanks: run.sim.remove_object(id)
	var before: int = run.orders.size()
	_ride_for(run, 5 * Skirmish.DECISION_TICKS)
	var after: Array = run.orders.slice(before).filter(func(row: Dictionary) -> bool: return row.ids.has(run.sapper))
	runner.check(far > Skirmish.RALLY_RADIUS and not after.is_empty() and after[0].type == "move" and after[0].target == [RALLY.x, RALLY.y], "P25r a rider whose wave is gone walks back to the rally, got %s at %.1f cells out" % [after, far])
	return true

func test_a_rider_is_ordered_again_only_when_the_wave_has_moved_over_two_cells(runner) -> bool:
	var run: Dictionary = _ride(RALLY, [], 10)
	var follows: Array = _follows(run)
	var apart: bool = true
	for i in range(1, follows.size()): apart = apart and Vector2(follows[i].target[0], follows[i].target[1]).distance_to(Vector2(follows[i - 1].target[0], follows[i - 1].target[1])) > 2.0
	runner.check(follows.size() >= 2 and follows.size() < 10 and apart, "P25r a rider is sent to the wave's mean only once it is over two cells from the last one, got %d orders in 10 decisions: %s" % [follows.size(), follows])
	return true

func test_sapper_stays_out_of_the_teammates_ready_value(runner) -> bool:
	var launches: Array = []
	for kind: String in [SAPPER, "frc_light_vehicle"]:
		var sim: RefCounted = arena(CROWN, [[1, 1], [2, 1], [A, 2, "frc"], [B, 2, "frc"]])
		stock(sim, A, "usa_tank", 6)
		var mates: Array = stock(sim, B, kind, 4)
		var rec: Dictionary = _log()
		_both(sim, rec, DUE + 100)
		launches.append(rec.launches.size() if mates.size() == 4 else -1)
	runner.check(Skirmish.faction_unit_cost("frc") * 16 == 6192 and launches[0] == 0, "P25s six tanks (5,400) plus a mate's four idle Sappers (800) stay below the team target 6,192, launches %s" % [launches])
	runner.check(launches[1] >= 1, "P25s control: six tanks plus a mate's four Armed Pickups (2,000) reach the target and launch, launches %s" % [launches])
	return true

# Seat 2 (usa HQ at 40,26) with a revealed map, or a fogged one whose headquarters sees almost nothing.
func _sap_sim(revealed: bool = true, hq: String = "usa_command_center") -> RefCounted:
	var sim: RefCounted = Simulation.new([], Vector2i(48, 32))
	sim.add_player(1, 10000, "human", 11)
	sim.add_player(SEAT, 0, "human", 12)
	Economy.add_completed(sim, SEAT, hq, Vector2i(40, 26))
	Economy.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	return Economy.reveal(sim) if revealed else sim

# Units are spawned at the position; buildings stand with their origin on its cell.
func _sap_foes(sim: RefCounted, foes: Array, owner: int = 1) -> Array:
	var ids: Array = []
	for foe: Array in foes:
		if Registry.kind(foe[0]).has("class"): ids.append(sim.spawn(owner, foe[1], foe[0]))
		else: ids.append(Economy.add_completed(sim, owner, foe[0], Vector2i(floori(foe[1].x), floori(foe[1].y))))
	return ids

# One decision of seat 2; the target its idle Sapper is sent at, or null.
func _sap_pick(sim: RefCounted, sapper: int) -> Variant:
	Skirmish.decide(sim, SEAT, 99999)
	for command: Dictionary in sim.snapshot().pending_commands:
		if command.player == SEAT and command.type == "attack" and command.entity_ids.has(sapper): return command.target_id
	return null

# The index of the foe the Sapper is sent at (SENT for the first), HELD when it is sent nowhere, -1 when the scene did not build.
# `hurt` maps a foe index to its hit points; `own` lists units and buildings of the bot's own seat.
func _sap_verdict(foes: Array, sapper_at: Vector2 = SAP_HOME, hurt: Dictionary = {}, own: Array = []) -> int:
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, sapper_at, SAPPER)
	var ids: Array = _sap_foes(sim, foes)
	var mine: Array = _sap_foes(sim, own, SEAT)
	if sapper < 0 or ids.any(func(id: int) -> bool: return id < 0) or mine.any(func(id: int) -> bool: return id < 0): return -1
	for index: int in hurt: Economy.set_hp(sim, ids[index], hurt[index])
	var pick: Variant = _sap_pick(sim, sapper)
	return HELD if pick == null else (ids.find(pick) if ids.has(pick) else -3)

const SENT := 0
const HELD := -2

# A test vehicle with a Rifleman's body, so only its class and price differ.
func _x_car(name: String, cost: int) -> String:
	var row: Dictionary = Registry.kind("usa_rifle_infantry").duplicate(true)
	row.class = "vehicle"
	row.cost = cost
	Registry.add_test_kind(name, row)
	return name

# The target first, then `count` soldiers of `kind` at the next spots.
func _sap_group(target: String, kind: String, count: int) -> Array:
	var spots: Array[Vector2] = [SAP_PAIR, Vector2(35.6, 19.5)]
	return [[target, SAP_FOE]] + spots.slice(0, count).map(func(at: Vector2) -> Array: return [kind, at])

func test_sapper_goes_at_every_vehicle_and_the_buildings_it_can_wreck(runner) -> bool:
	var found: Array = []
	for kind: String in ["usa_tank", "usa_light_vehicle", "usa_builder", "frc_light_vehicle", "china_heavy_tank"]: found.append(_sap_verdict([[kind, SAP_FOE]]))
	runner.check(found == [SENT, SENT, SENT, SENT, SENT], "P25s a lone Battle Tank, Scout Car, Bulldozer, Armed Pickup or Twin-Gun Tank is killed by one blast, so it is worth the Sapper, got %s" % [found])
	var misses: Array = []
	for faction: String in ["usa", "china", "frc"]:
		for units: Array in Registry.faction(faction).units_for.values():
			for kind: String in units:
				if Registry.kind(kind).get("class", "") == "vehicle" and _sap_verdict([[kind, SAP_FOE]]) != SENT: misses.append(kind)
	runner.check(misses.is_empty(), "P25s every bot vehicle of every faction is worth the Sapper alone, missed %s" % [misses])
	var buildings: Array = []
	for kind: String in ["usa_command_center", "usa_barracks", "frc_barracks", "frc_supply_center"]: buildings.append(_sap_verdict([[kind, Vector2(36, 17)]]))
	runner.check(buildings == [HELD, HELD, HELD, HELD], "P25s at full hit points a Headquarters (160 of 2,000), a Barracks (300 of 600 and 250 of 500) and a Supply Cache (375 of 1,500) pay under twice the Sapper, got %s" % [buildings])
	var wrecked: Array = []
	for kind: String in ["usa_factory", "usa_power_plant", "frc_defence"]: wrecked.append(_sap_verdict([[kind, Vector2(36, 17)]]))
	runner.check(wrecked == [SENT, SENT, SENT], "P25s a Vehicle Factory (500), a Power Plant (500) and a Tunnel Hub (exactly 400) pay at least twice the Sapper at full hit points, got %s" % [wrecked])
	return true

func test_sapper_pay_is_what_the_blast_kills(runner) -> bool:
	var weak: Array = [_sap_verdict([["usa_barracks", Vector2(36, 17)]], SAP_HOME, {0: 100000}), _sap_verdict([["usa_command_center", Vector2(36, 17)]], SAP_HOME, {0: 1000000}), _sap_verdict([["usa_barracks", Vector2(36, 17)]], SAP_HOME, {0: 800000})]
	runner.check(weak == [SENT, SENT, HELD], "P25s a Barracks at 100,000 hit points (the blast kills it, 600) and a Headquarters at 1,000,000 (the blast does 400,000 of it, 800) pay, a Barracks at 800,000 (375 of 600) does not, got %s" % [weak])
	var pick: int = _sap_verdict([["usa_factory", Vector2(30, 17)], ["usa_tank", Vector2(36.5, 19.5)]])
	runner.check(pick == 1, "P25s a Battle Tank (900, killed) wins over a 2,000 Vehicle Factory the blast only dents (500), got %s" % [pick])
	return true

func test_sapper_does_not_count_its_own_side_in_the_blast(runner) -> bool:
	var firing: Vector2 = Vector2(36.2, 20.3)
	var alone: int = _sap_verdict([["usa_light_vehicle", SAP_FOE]])
	var beside: int = _sap_verdict([["usa_light_vehicle", SAP_FOE]], SAP_HOME, {}, [["usa_rifle_infantry", firing], ["usa_rifle_infantry", Vector2(36.9, 19.9)]])
	var building: int = _sap_verdict([["usa_light_vehicle", SAP_FOE]], SAP_HOME, {}, [["usa_power_plant", Vector2(36, 20)]])
	var charge: int = _sap_verdict([["usa_light_vehicle", SAP_FOE]], SAP_HOME, {}, [[SAPPER, firing]])
	var far: int = _sap_verdict([["usa_light_vehicle", SAP_FOE]], SAP_HOME, {}, [["usa_rifle_infantry", Vector2(36.5, 22.5)], ["usa_rifle_infantry", Vector2(35.5, 22.5)]])
	runner.check(alone == SENT, "P25s control: a Scout Car (700) alone is worth the Sapper, got %s" % [alone])
	runner.check(beside == HELD, "P25s the same car beside two of the bot's own Riflemen (700 less 450) is refused, got %s" % [beside])
	runner.check(building == HELD, "P25s the same car beside the bot's own Power Plant (700 less 500) is refused, got %s" % [building])
	runner.check(charge == SENT, "P25s the bot's own Sapper beside the car is spared by the blast and costs nothing, got %s" % [charge])
	runner.check(far == SENT, "P25s two own Riflemen outside the blast ring cost nothing, got %s" % [far])
	return true

func test_sapper_skips_a_lone_soldier_and_a_rebuild_hole(runner) -> bool:
	var found: Array = []
	for kind: String in ["usa_rifle_infantry", "usa_rocket_infantry", "china_rifle_infantry", "frc_rifle_infantry", "frc_builder"]: found.append(_sap_verdict([[kind, SAP_FOE]]))
	runner.check(found == [HELD, HELD, HELD, HELD, HELD], "P25s a lone Rifleman, Rocket Trooper, Militia, Insurgent or Laborer is not worth the Sapper, got %s" % [found])
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	var barracks: int = Economy.add_completed(sim, 1, "frc_barracks", Vector2i(36, 17))
	sim.remove_object(barracks)
	var holes: Array = sim.bot_state(SEAT).buildings.filter(func(row: Dictionary) -> bool: return row.has("rebuild") and not row.has("ghost"))
	runner.check(holes.size() == 1 and Skirmish.unit_cost(holes[0].kind) < 2 * Skirmish.unit_cost(SAPPER), "P25s premise: the destroyed Barracks left one visible rebuild hole that costs less than twice the Sapper, got %s" % [holes])
	runner.check(_sap_pick(sim, sapper) == null, "P25s a rebuild hole is not worth the Sapper")
	return true

func test_sapper_is_never_sent_at_a_rebuild_hole_even_beside_soldiers(runner) -> bool:
	var spots: Array[Vector2] = [Vector2(36.8, 19.9), Vector2(37.2, 19.9)]
	var control: int = _sap_verdict([[_x_car("x_car", 100), Vector2(37.0, 18.0)], ["usa_rifle_infantry", spots[0]], ["usa_rifle_infantry", spots[1]]])
	Registry.clear_test_kinds()
	runner.check(control == SENT, "P25s premise: a cheap vehicle with two Riflemen at its edge pays twice the Sapper, got %s" % [control])
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	sim.remove_object(Economy.add_completed(sim, 1, "frc_barracks", Vector2i(36, 17)))
	for at: Vector2 in spots: _foe(sim, "usa_rifle_infantry", at)
	var holes: Array = sim.bot_state(SEAT).buildings.filter(func(row: Dictionary) -> bool: return row.has("rebuild") and not row.has("ghost"))
	runner.check(holes.size() == 1 and sim.bot_state(SEAT).entities.filter(func(unit: Dictionary) -> bool: return unit.kind == "usa_rifle_infantry").size() == 2, "P25s premise: one visible rebuild hole and two enemy Riflemen beside it, got %s" % [holes])
	runner.check(_sap_pick(sim, sapper) == null, "P25s a rebuild hole is never the target, whatever stands beside it")
	return true

func test_sapper_pay_rule_is_at_twice_its_cost(runner) -> bool:
	var found: Array = [_sap_verdict([[_x_car("x_even", 400), SAP_FOE]]), _sap_verdict([[_x_car("x_short", 399), SAP_FOE]])]
	runner.check(found == [SENT, HELD], "P25s a vehicle of 400 (exactly twice the Sapper's cost) pays, one of 399 does not, got %s" % [found])
	var car: String = _x_car("x_car", 200)
	var kinds: Array = []
	for row: Array in [["usa_rifle_infantry", 0], ["usa_rifle_infantry", 1], ["china_rifle_infantry", 1], ["china_rifle_infantry", 2], ["frc_rifle_infantry", 1], ["frc_rifle_infantry", 2]]: kinds.append(_sap_verdict(_sap_group(car, row[0], row[1])))
	Registry.clear_test_kinds()
	runner.check(kinds == [HELD, SENT, HELD, SENT, HELD, SENT], "P25s a 200 car alone fails, with one Rifleman (225) it passes, with one Militia (150) it fails and with two it passes, with one Insurgent (150) it fails and with two it passes, got %s" % [kinds])
	return true

func test_sapper_target_must_be_a_vehicle_or_a_building(runner) -> bool:
	var car: String = _x_car("x_car", 200)
	var soldiers: int = _sap_verdict(_sap_group("usa_rifle_infantry", "usa_rifle_infantry", 1))
	var beside: int = _sap_verdict(_sap_group(car, "usa_rifle_infantry", 1))
	var alone: int = _sap_verdict(_sap_group(car, "usa_rifle_infantry", 0))
	var crowd: int = _sap_verdict(_sap_group("usa_rifle_infantry", "usa_rifle_infantry", 2))
	Registry.clear_test_kinds()
	runner.check(alone == HELD and beside == SENT, "P25s premise: a 200 car is refused alone and sent at when a Rifleman (225) stands in its blast, got %s and %s" % [alone, beside])
	runner.check(soldiers == HELD and crowd == HELD, "P25s two or three Riflemen together (450, 675) pay twice the Sapper but are no target, got %s and %s" % [soldiers, crowd])
	var wreck: int = _sap_verdict([["usa_factory", Vector2(36, 17)], ["usa_rifle_infantry", SAP_PAIR]])
	runner.check(wreck == SENT, "P25s a building that pays still passes with soldiers beside it, got %s" % [wreck])
	return true

func test_sapper_counts_the_blast_from_its_firing_position(runner) -> bool:
	var car: String = _x_car("x_car", 200)
	var near: int = _sap_verdict([[car, SAP_FOE], ["usa_rifle_infantry", Vector2(36.5, 20.55)]])
	var outside: int = _sap_verdict([[car, SAP_FOE], ["usa_rifle_infantry", Vector2(36.5, 20.62)]])
	var beside: int = _sap_verdict([[car, SAP_FOE], ["usa_rifle_infantry", Vector2(37.4, 18.5)]])
	Registry.clear_test_kinds()
	runner.check(near == SENT, "P25s the Sapper stops 1.08 cells short of the car and its blast reaches a Rifleman 0.97 cells beyond that point (2.05 from the target), got %s" % [near])
	runner.check(outside == HELD, "P25s a Rifleman 1.04 cells from that point is just outside the ring (0.72 plus its 0.28 radius), got %s" % [outside])
	runner.check(beside == HELD, "P25s a Rifleman 0.9 cells beside the target would sit in a blast centred on the target, but is 1.4 cells from the firing position, so it does not count, got %s" % [beside])
	return true

func test_sapper_goes_where_the_blast_pays_most(runner) -> bool:
	var found: int = _sap_verdict([["usa_light_vehicle", Vector2(33.5, 19.5)], ["usa_tank", Vector2(39.5, 19.5)]])
	runner.check(found == 1, "P25s of a Scout Car (700) and a Battle Tank (900) the Sapper takes the Battle Tank although the car has the lower id, got index %s" % [found])
	return true

func test_sapper_targets_only_within_a_wave_or_the_defence_radius(runner) -> bool:
	var inside: int = _sap_verdict([["usa_tank", Vector2(40.5, 16.5)]])
	var outside: int = _sap_verdict([["usa_tank", Vector2(40.5, 15.5)]])
	runner.check(inside == SENT and outside == HELD, "P25s a tank 9.5 cells from the Headquarters is sent at, one 10.5 cells away is not, got %s and %s" % [inside, outside])
	var edge: Array = [_sap_verdict([["usa_factory", Vector2(30, 17)]]), _sap_verdict([["usa_factory", Vector2(28, 17)]])]
	runner.check(edge == [SENT, HELD], "P25s a Vehicle Factory is measured by its nearest cell as a unit is: 9.2 cells from the Headquarters is sent at (its centre is 11.3), 10.8 is not, got %s" % [edge])
	var near: Array = _sap_wave_scene(8.0)
	runner.check(near.is_empty(), "P25s a Sapper that rides no wave is not sent at a Bulldozer 8 cells from a wave unit, got %s" % [near])
	return true

# A wave marched `decisions` decisions, then a Bulldozer `gap` cells west of its first tank and a Sapper trained at home; the Sapper's orders at the next decision and how far the Bulldozer stands from the Headquarters.
func _sap_late_scene(decisions: int, gap: float) -> Dictionary:
	var sim: RefCounted = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: int = rec.launches[0].tick
	_run_to(sim, rec, launch + decisions * Skirmish.DECISION_TICKS)
	var foe: int = _foe(sim, "usa_builder", _where(sim, ids[0]) - Vector2(gap, 0))
	var sapper: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	var next: int = launch + (decisions + 1) * Skirmish.DECISION_TICKS
	_run_to(sim, rec, next)
	return {"orders": _orders_at(rec, next).filter(func(order: Dictionary) -> bool: return order.ids == [sapper]), "away": _where(sim, foe).distance_to(Vector2(41.5, 27.5)), "foe": foe}

func test_a_stopped_wave_member_is_not_taken_to_defend_home(runner) -> bool:
	var sim: RefCounted = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var launch: Dictionary = rec.launches[0]
	Economy.send(sim, {"type": "stop", "entity_ids": [ids[0]], "player": SEAT})
	var intruder: int = _foe(sim, "usa_builder", SAP_FOE)
	sim.step()
	runner.check(intruder >= 0 and _unit(sim, ids[0]).combat.mode == "guard" and _unit(sim, ids[0]).combat.target_id == null, "P25w premise: the stopped tank idles with an intruder inside the defence radius, got %s" % [_unit(sim, ids[0]).combat])
	_run_to(sim, rec, launch.tick + 2 * Skirmish.DECISION_TICKS)
	var named: Array = _orders_after(rec, launch.tick).filter(func(row: Dictionary) -> bool: return row.ids.has(ids[0]))
	runner.check(not named.is_empty() and named.all(func(row: Dictionary) -> bool: return row.target == launch.target), "P25w an idle member of a live wave is sent back at its wave's objective, never at the intruder, got %s" % [named])
	return true

func test_a_sapper_trained_after_the_launch_stays_out_of_a_far_wave_but_defends_home(runner) -> bool:
	var far: Dictionary = _sap_late_scene(8, 6.0)
	runner.check(far.away > 20.0 and far.orders.is_empty(), "P25s a Sapper trained after the launch is not sent at a Bulldozer beside a wave %.0f cells from home, got %s" % [far.away, far.orders])
	var home: int = _sap_verdict([["usa_builder", Vector2(40.5, 16.5)]])
	runner.check(home == SENT, "P25s control: a Bulldozer inside the defence radius is struck, got %s" % [home])
	return true

# A launched wave of five tanks, a Bulldozer `gap` cells west of the westernmost, and an idle Sapper at home: the Sapper's orders at the next decision.
func _sap_wave_scene(gap: float) -> Array:
	var sim: RefCounted = _world()
	var rec: Dictionary = _log()
	var ids: Array = _marching(sim, rec)
	var first: int = rec.launches[0].tick + Skirmish.DECISION_TICKS
	var west: Vector2 = _where(sim, ids[0])
	var foe: int = _foe(sim, "usa_builder", west - Vector2(gap, 0))
	var sapper: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	_run_to(sim, rec, first)
	return _orders_at(rec, first).filter(func(order: Dictionary) -> bool: return order.ids == [sapper]).map(func(order: Dictionary) -> Dictionary: return {"target": order.target, "foe": foe})

# The Sapper at (36.5, 27.5) beside a headquarters that sees 1 cell: a Bulldozer at (38.5, 17.5) or a Vehicle Factory at (38, 14), lit by a spotter Bulldozer
# at (35.5, 22.5) that is `kept` or removed after three ticks; returns the pick and whether the bot's state lists the foe, and as a remembered row.
func _sap_dim(foe: String, kept: bool) -> Dictionary:
	var row: Dictionary = Registry.kind("usa_command_center").duplicate(true)
	row.sight = 1.0
	row.erase("vision")
	Registry.add_test_kind("x_dim_hq", row)
	var sim: RefCounted = _sap_sim(false, "x_dim_hq")
	var sapper: int = sim.spawn(SEAT, Vector2(36.5, 27.5), SAPPER)
	var target: int = _sap_foes(sim, [[foe, Vector2(38.5, 17.5) if Registry.kind(foe).has("class") else Vector2(38, 14)]])[0]
	var spotter: int = sim.spawn(SEAT, Vector2(35.5, 22.5), "usa_builder")
	for i in range(3): sim.step()
	if not kept: sim.remove_object(spotter)
	for i in range(160): sim.step()
	var rows: Array = sim.bot_state(SEAT).buildings + sim.bot_state(SEAT).entities
	var listed: Array = rows.filter(func(entry: Dictionary) -> bool: return entry.id == target)
	var result := {"listed": listed.size() == 1, "ghost": listed.size() == 1 and listed[0].get("ghost", false), "pick": _sap_pick(sim, sapper), "target": target}
	Registry.clear_test_kinds()
	return result

func test_sapper_never_chooses_a_target_it_cannot_see(runner) -> bool:
	var lit: Dictionary = _sap_dim("usa_builder", true)
	runner.check(lit.listed and lit.pick == lit.target, "P25s control: a Bulldozer the bot sees is sent at, got %s" % [lit])
	var dark: Dictionary = _sap_dim("usa_builder", false)
	runner.check(not dark.listed and dark.pick == null, "P25s a Bulldozer outside the bot's sight is never named, got %s" % [dark])
	var seen: Dictionary = _sap_dim("usa_factory", true)
	runner.check(seen.listed and not seen.ghost and seen.pick == seen.target, "P25s control: a Vehicle Factory the bot sees is sent at, got %s" % [seen])
	var ghost: Dictionary = _sap_dim("usa_factory", false)
	runner.check(ghost.listed and ghost.ghost and ghost.pick == null, "P25s a remembered Vehicle Factory (a ghost row) is never named, got %s" % [ghost])
	return true

func test_sapper_is_not_sent_to_defend(runner) -> bool:
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	var tank: int = sim.spawn(SEAT, Vector2(44.5, 24.5), "usa_tank")
	var intruder: int = _foe(sim, "usa_rifle_infantry", SAP_FOE)
	Skirmish.decide(sim, SEAT, 99999)
	var orders: Array = sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.type == "attack")
	runner.check(orders.size() == 1 and orders[0].entity_ids == [tank] and orders[0].target_id == intruder, "P25s a lone Rifleman inside the defence radius is met by the idle tank, got %s" % [orders])
	runner.check(not orders.any(func(command: Dictionary) -> bool: return command.entity_ids.has(sapper)), "P25s the idle Sapper is not sent to defend")
	return true

func test_sapper_is_not_recalled_from_a_target_that_walks_off_under_a_tower(runner) -> bool:
	var sim: RefCounted = _sap_sim()
	Economy.add_completed(sim, SEAT, "usa_barracks", Vector2i(44, 10))
	var sapper: int = sim.spawn(SEAT, Vector2(38.5, 24.5), SAPPER)
	var car: int = _foe(sim, "usa_light_vehicle", Vector2(38.5, 15.5))
	var hub: int = _hub(sim, Vector2(38.5, 8.5))
	Economy.send(sim, {"type": "attack", "entity_ids": [sapper], "target_id": car, "player": SEAT})
	var rows: Array = []
	var recalled: Array = []
	var last: Vector2 = Vector2.INF
	while sim.tick() < 200:
		Skirmish.issue_opponent(sim, SEAT, 1000000)
		if Skirmish.decides(sim.tick(), SEAT):
			var chaser: Dictionary = _unit(sim, sapper)
			var at: Vector2 = _where(sim, car)
			rows.append({"tick": sim.tick(), "mode": chaser.combat.mode, "target": chaser.combat.target_id, "fled": at.distance_to(last) if last != Vector2.INF else 0.0, "cover": _gap_of(sim, car, hub), "gap": _gap_of(sim, sapper, car)})
			last = at
			if rows.size() == 1: Economy.send(sim, {"type": "move", "entity_ids": [car], "target": [41.5, 1.5]})
			for command: Dictionary in sim.snapshot().pending_commands:
				if command.player == SEAT and command.type == "move" and command.entity_ids.has(sapper): recalled.append(sim.tick())
		sim.step()
	var flees: Array = rows.filter(func(row: Dictionary) -> bool: return row.mode == "attack" and row.target == car and row.fled > Skirmish.FLEE_STEP and row.cover <= Combat.reach_of(HUB) and row.gap > Combat.reach_of(SAPPER))
	runner.check(not flees.is_empty(), "P25s premise: the Sapper chases a Scout Car that walks away under a Tunnel Hub, out of the Sapper's reach, got %s" % [rows])
	runner.check(recalled.is_empty(), "P25s the Sapper is not walked back while its target flees under the tower, recalled at %s" % [recalled])
	return true

# One decision of seat 2, then one step; the orders the seat gave to `ids`.
func _sap_orders(sim: RefCounted, ids: Array) -> Array:
	Skirmish.decide(sim, SEAT, 99999)
	var orders: Array = sim.snapshot().pending_commands.filter(func(command: Dictionary) -> bool: return command.player == SEAT and command.has("entity_ids") and command.entity_ids.any(func(id: int) -> bool: return ids.has(id)))
	sim.step()
	return orders

func _attacks(orders: Array) -> Array:
	return orders.filter(func(order: Dictionary) -> bool: return order.type == "attack")

func test_sapper_one_per_target_counting_those_on_their_way(runner) -> bool:
	var sim: RefCounted = _sap_sim()
	var first: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	var second: int = sim.spawn(SEAT, SAP_HOME + Vector2(1, 0), SAPPER)
	var tank: int = _foe(sim, "usa_tank", SAP_FOE)
	var sent: Array = _attacks(_sap_orders(sim, [first, second]))
	runner.check(sent.size() == 1 and sent[0].target_id == tank and sent[0].entity_ids.size() == 1, "P25s two idle Sappers and one tank give one order, got %s" % [sent])
	var late: int = sim.spawn(SEAT, SAP_HOME + Vector2(-1, 0), SAPPER)
	var again: Array = _attacks(_sap_orders(sim, [first, second, late]))
	runner.check(_unit(sim, sent[0].entity_ids[0]).combat.target_id == tank and again.is_empty(), "P25s a third Sapper is not sent at a tank another one is already on its way to, got %s" % [again])
	var pair: RefCounted = _sap_sim()
	var near: int = pair.spawn(SEAT, SAP_HOME, SAPPER)
	var other: int = pair.spawn(SEAT, SAP_HOME + Vector2(1, 0), SAPPER)
	var tanks: Array = _sap_foes(pair, [["usa_tank", SAP_FOE], ["usa_tank", Vector2(33.5, 19.5)]])
	var split: Array = _attacks(_sap_orders(pair, [near, other])).map(func(order: Dictionary) -> int: return order.target_id)
	split.sort()
	runner.check(split == tanks, "P25s two Sappers and two tanks give each tank one Sapper, got %s for %s" % [split, tanks])
	return true

func test_sapper_on_its_way_is_not_ordered_again(runner) -> bool:
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, SAP_HOME, SAPPER)
	var car: int = _foe(sim, "usa_light_vehicle", Vector2(33.5, 19.5))
	var first: Array = _attacks(_sap_orders(sim, [sapper]))
	var tank: int = _foe(sim, "usa_tank", SAP_FOE)
	var second: Array = _attacks(_sap_orders(sim, [sapper]))
	runner.check(first.size() == 1 and first[0].target_id == car and _unit(sim, sapper).combat.target_id == car, "P25s premise: the lone Scout Car sends the Sapper, got %s" % [first])
	runner.check(tank >= 0 and second.is_empty() and _unit(sim, sapper).combat.target_id == car, "P25s a Sapper on its way keeps its target when a better one appears, got %s" % [second])
	return true

# The Sapper's orders over `ticks` of decisions while the car it was sent at flees to the far corner, or `stays` where it is.
func _sap_flight(flees: bool, ticks: int) -> Dictionary:
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, Vector2(38.5, 24.5), SAPPER)
	var car: int = _foe(sim, "usa_light_vehicle", Vector2(38.5, 17.5))
	var sent: Array = _attacks(_sap_orders(sim, [sapper]))
	if flees: Economy.send(sim, {"type": "move", "entity_ids": [car], "target": [38.5, 1.5]})
	var moves: Array = []
	var car_y: float = INF
	while sim.tick() < ticks:
		if Skirmish.decides(sim.tick(), SEAT):
			var rows: Array = _sap_orders(sim, [sapper]).filter(func(order: Dictionary) -> bool: return order.type == "move")
			if not rows.is_empty() and moves.is_empty(): car_y = _where(sim, car).y
			moves.append_array(rows)
		else:
			sim.step()
	return {"sent": sent.size() == 1 and sent[0].target_id == car, "moves": moves, "car_y": car_y, "alive": not _unit(sim, sapper).is_empty()}

func test_sapper_is_walked_back_when_its_target_leaves_the_strike_area(runner) -> bool:
	var fled: Dictionary = _sap_flight(true, 300)
	var held: Dictionary = _sap_flight(false, 150)
	runner.check(fled.sent and held.sent, "P25s premise: the Sapper is sent at the Scout Car, got %s and %s" % [fled.sent, held.sent])
	runner.check(not fled.moves.is_empty() and fled.moves[0].target == [RALLY.x, RALLY.y] and fled.car_y < 16.0, "P25s a Sapper whose car ran more than 10 cells from the base is walked back to the rally, got %s" % [fled])
	runner.check(held.moves.is_empty(), "P25s control: a Sapper whose car stays in the strike area is not walked back, got %s" % [held.moves])
	return true

func test_sapper_left_in_the_field_walks_back_to_the_rally(runner) -> bool:
	var sim: RefCounted = _sap_sim()
	var sapper: int = sim.spawn(SEAT, Vector2(38.5, 24.5), SAPPER)
	var home: int = sim.spawn(SEAT, RALLY + Vector2(1, 0), SAPPER)
	var car: int = _foe(sim, "usa_light_vehicle", Vector2(38.5, 17.5))
	var sent: Array = _attacks(_sap_orders(sim, [sapper]))
	runner.check(sent.size() == 1 and sent[0].target_id == car, "P25s premise: the Sapper in the field is sent at the car, got %s" % [sent])
	sim.remove_object(car)
	sim.step()
	var back: Array = _sap_orders(sim, [sapper, home])
	runner.check(back.size() == 1 and back[0].type == "move" and back[0].entity_ids == [sapper] and back[0].target == [RALLY.x, RALLY.y], "P25s after its target died the Sapper walks back and the one at the rally stays, got %s" % [back])
	return true

