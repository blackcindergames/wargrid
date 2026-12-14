@warning_ignore_start("untyped_declaration")
extends RefCounted

const Scene = preload("res://scenes/skirmish.tscn")
const SkirmishMain = preload("res://scripts/match/match_screen.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const OfflineDriver = preload("res://scripts/match/offline_driver.gd")
const ResultPanel = preload("res://scripts/match/result_panel.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const View = preload("res://scripts/presentation/world_view.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const SeatFixture = preload("res://tests/seat_fixture.gd")
const TABLE: String = "HUD/ResultPanel/Center/Card/Box/Table"
const LENGTH: String = "HUD/ResultPanel/Center/Card/Box/Length"
const TWO_V_TWO: Dictionary = {1: "usa", 2: "china", 3: "frc", 4: "usa"}

func cases() -> Array[Callable]:
	return [test_allies_drawn_in_cool_hues, test_one_v_one_keeps_slot_colours, test_rows_grouped_by_side, test_enemy_units_lost_sums_the_other_team, test_start_line_in_the_match, test_out_line_while_an_ally_plays_on, test_defeated_player_sees_the_whole_map, test_ally_view_keeps_its_fog, test_rematch_after_defeat_keeps_fog, test_fog_key_shows_the_enemy_team, test_no_pings_offline, test_team_lines_and_panel_fit]

func _statics() -> Array:
	return [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed, SkirmishMain.teams]

func _restore(before: Array) -> void:
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	SkirmishMain.teams = before[4]
	Palette.clear_team_colours()

func _scene(runner, factions: Dictionary, teams: Array[int], map_id: String = "broken_crown", parent: Node = null):
	SkirmishMain.factions = factions
	SkirmishMain.map_path = MatchSettings.map_path(map_id)
	SkirmishMain.match_seed = 7
	SkirmishMain.teams = teams
	SkirmishMain.starts = MatchSettings.starts(map_id, 7, teams)
	var main = Scene.instantiate()
	(parent if parent != null else runner.root).add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	main.get_node("HUD/Playtest/Checklist").hide()
	await runner.process_frame
	return main

func _cells(main) -> Array:
	var cells: Array = main.get_node(TABLE).get_children()
	var names: Array = []
	for at in range(0, cells.size(), 4): names.append(cells[at].text)
	return names

# An FRC building leaves a rebuild hole that keeps its owner in, so the holes go in a second pass.
func _defeat_seats(main, seats: Array) -> void:
	for _pass in 2:
		for seat: int in seats: SeatFixture.defeat(main.driver.pump.live(), seat)
	BaseScene.tick(main)

func test_allies_drawn_in_cool_hues(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	var got: Array = [1, 2, 3, 4].map(func(owner: int) -> String: return View.owner_color(owner).to_html(false))
	runner.check(got == ["628ffa", "4ad49b", "d6120c", "ec8600"], "AY6 you blue, your ally green, the enemies red and orange, got %s" % [got])
	main.change_scene = func(_path: String) -> void: pass
	main.get_node("HUD/ResultPanel").change_setup_pressed.emit()
	runner.check(not Palette.team_coloured(), "AY6 leaving clears the family colours")
	main.free()
	main = await _scene(runner, {1: "usa", 2: "china", 3: "frc"}, [1, 2, 2] as Array[int])
	runner.check(View.owner_color(2) == Color("d6120c") and View.owner_color(3) == Color("ec8600"), "AY6 two bots against you are both warm")
	main.free()
	_restore(before)
	return true

func test_one_v_one_keeps_slot_colours(runner) -> bool:
	var before: Array = _statics()
	Palette.set_relation_colours(1, [1, 1, 2] as Array[int])
	var main = await _scene(runner, {1: "usa", 2: "china"}, [1, 2] as Array[int], "dry_wells")
	runner.check(not Palette.team_coloured() and View.owner_color(2) == Palette.OWNER_BASE[1], "AY7 a 1v1 draws today's slot colours")
	main.free()
	_restore(before)
	return true

func test_rows_grouped_by_side(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [3, 4])
	var want: Array = ["", "Your team", "P1 USA (you)", "Bot 1 (China)", "Enemy bots", "Bot 2 (FRC)", "Bot 3 (USA)"]
	runner.check(main.get_node("HUD/ResultPanel/Center/Card/Box/Outcome").text == "Victory" and _cells(main) == want, "AY8 grouped rows, you first, the ally bot under Your team with its lobby name, got %s" % [_cells(main)])
	var colours: Array = main._result_rows(main.shown_state).filter(func(row: Dictionary) -> bool: return row.has("colour")).map(func(row: Dictionary) -> Color: return row.colour)
	runner.check(colours == [1, 2, 3, 4].map(func(owner: int) -> Color: return View.owner_color(owner)), "AY8 every row carries its owner colour, got %s" % [colours])
	main.free()
	main = await _scene(runner, {1: "usa", 2: "china", 3: "frc"}, [1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [2, 3])
	runner.check(_cells(main) == ["", "P1 USA (you)", "Bot 1 (China)", "Bot 2 (FRC)"], "AY8 without an ally the table keeps one row per player, got %s" % [_cells(main)])
	main.free()
	_restore(before)
	return true

# F61: the opposing team's summed units_lost; the ally's losses never count.
func test_enemy_units_lost_sums_the_other_team(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	var sim = SeatFixture.sim([1, 1, 2, 2] as Array[int])
	# Three tanks against one, so the lone tank's owner loses it: enemies 3 and 4, and the ally 2.
	for duel: Array in [[1, 3, 35.5], [1, 4, 50.5], [3, 2, 65.5]]:
		for k in 3: sim.spawn(duel[0], Vector2(duel[2], 44.5 + k), "usa_tank")
		sim.spawn(duel[1], Vector2(duel[2] + 3.0, 45.5), "usa_tank")
	main.driver.adopt(sim)
	for i in 900:
		var stats: Array = main.driver.pump.live().match_stats()
		if stats[1].units_lost > 0 and stats[2].units_lost > 0 and stats[3].units_lost > 0: break
		BaseScene.tick(main)
	var lost: Array = main.driver.pump.live().match_stats().map(func(row: Dictionary) -> int: return row.units_lost)
	runner.check(lost[1] > 0 and lost[2] > 0 and lost[3] > 0, "AY9 fixture: the ally and both enemies lost units, got %s" % [lost])
	_defeat_seats(main, [3, 4])
	var want: String = ResultPanel.length_text(main.shown_state.tick, 30) + ResultPanel.lost_text(lost[2] + lost[3])
	runner.check(main.get_node(LENGTH).text == want and want.ends_with("Enemy units lost %d" % (lost[2] + lost[3])), "AY9 the panel says '%s', got '%s'" % [want, main.get_node(LENGTH).text])
	main.free()
	_restore(before)
	return true

func test_start_line_in_the_match(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	runner.check(BaseScene.hud_text(main).contains("You and Bot 1 (China) vs Bot 2 (FRC), Bot 3 (USA)"), "AY10 the start line shows in the match, got %s" % BaseScene.hud_text(main))
	main._restart()
	BaseScene.tick(main)
	runner.check(BaseScene.hud_text(main).contains("You and Bot 1 (China) vs Bot 2 (FRC), Bot 3 (USA)"), "AY10 Play again shows it again")
	main.free()
	_restore(before)
	return true

func test_out_line_while_an_ally_plays_on(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [1])
	BaseScene.tick(main)
	runner.check(not main.get_node("HUD/ResultPanel").visible and BaseScene.hud_text(main).contains(OfflineDriver.OUT_LINE), "AY11 no result card; the match says your ally plays on, got %s" % BaseScene.hud_text(main))
	main.free()
	_restore(before)
	return true

func _hidden_enemies(main) -> Array:
	var view: Dictionary = main.driver.current().view
	var rows: Array = main.driver.pump.live().snapshot().entities.filter(func(row: Dictionary) -> bool: return row.owner in [3, 4] and view.units.index_of(row.id) == -1)
	return rows.map(func(row: Dictionary) -> int: return row.id)

func test_defeated_player_sees_the_whole_map(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	var hidden: Array = _hidden_enemies(main)
	runner.check(not hidden.is_empty() and main.driver.current().view.has("fog"), "AY15 fixture: the team's view has fog and hides an enemy unit")
	_defeat_seats(main, [1])
	BaseScene.tick(main)
	var view: Dictionary = main.driver.current().view
	runner.check(main.driver.view_team() == 0 and not view.has("fog"), "AY15 a defeated player's view is unfiltered, got team %d, fog %s" % [main.driver.view_team(), view.has("fog")])
	runner.check(not hidden.is_empty() and view.units.index_of(hidden[0]) != -1, "AY15 the enemy unit outside the team's sight is in the view")
	main.free()
	_restore(before)
	return true

func test_ally_view_keeps_its_fog(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [1])
	BaseScene.tick(main)
	var fog: Variant = main.driver.pump.live().bot_state(2).get("fog")
	runner.check(fog is PackedByteArray and (fog as PackedByteArray).has(0), "AY16 the ally bot still sees through the team's fog, with grey cells")
	main.free()
	_restore(before)
	return true

func test_rematch_after_defeat_keeps_fog(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [1])
	BaseScene.tick(main)
	main._restart()
	BaseScene.tick(main)
	runner.check(main.driver.view_team() == 1 and main.driver.current().view.has("fog"), "AY17 Play again shows the team's fog again, got team %d" % main.driver.view_team())
	_defeat_seats(main, [1])
	BaseScene.tick(main)
	runner.check(main.driver.view_team() == 0, "AY17 a defeat in the new match shows the whole map again, got team %d" % main.driver.view_team())
	main.free()
	_restore(before)
	return true

func test_fog_key_shows_the_enemy_team(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	main.fog_key(KEY_F7)
	runner.check(main.driver.view_team() == (2 if OS.is_debug_build() else 1), "AY12 F7 shows the enemy team's fog, not your ally's, got %d" % main.driver.view_team())
	main.free()
	_restore(before)
	return true

func test_no_pings_offline(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	runner.check(not main.can_ping() and not main.hud._ping.visible, "AY13 an offline ally match has no ping chip")
	main.free()
	_restore(before)
	return true

# The longest offline lines and a grouped six-row table fit every HUD size.
func test_team_lines_and_panel_fit(runner) -> bool:
	var before: Array = _statics()
	var china: Dictionary = {1: "china", 2: "china", 3: "china", 4: "china", 5: "china", 6: "china"}
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port := BaseScene.sized_port(runner, pair[0], size)
		var main = await _scene(runner, china, [1, 1, 1, 2, 2, 2] as Array[int], "ashfall", port)
		BaseScene.tick(main)
		await runner.process_frame
		_notice_fits(runner, main, "You, Bot 1 (China) and Bot 2 (China) vs Bot 3 (China), Bot 4 (China), Bot 5 (China)", "start at %s" % size)
		_defeat_seats(main, [1])
		await runner.process_frame
		_notice_fits(runner, main, OfflineDriver.OUT_LINE_ALLIES, "out at %s" % size)
		_defeat_seats(main, [4, 5, 6])
		await runner.process_frame
		await runner.process_frame
		var card: Rect2 = main.get_node("HUD/ResultPanel/Center/Card").get_global_rect()
		runner.check(_cells(main).size() == 9 and main.get_viewport().get_visible_rect().encloses(card), "AY14 nine table rows, card inside the view at %s, got %s" % [size, _cells(main)])
		for part: String in ["Outcome", "Length", "Table", "Buttons"]:
			runner.check(card.grow(-16.0).encloses(main.get_node("HUD/ResultPanel/Center/Card/Box/" + part).get_global_rect()), "AY14 %s inside the card at %s" % [part, size])
		runner.check(not main.get_node(TABLE).get_global_rect().intersects(main.get_node("HUD/ResultPanel/Center/Card/Box/Buttons").get_global_rect()), "AY14 buttons clear of the table at %s" % size)
		main.free()
		var seven: Dictionary = {1: "frc", 2: "frc", 3: "frc", 4: "frc", 5: "frc", 6: "frc", 7: "frc", 8: "frc"}
		main = await _scene(runner, seven, [1, 2, 2, 2, 2, 2, 2, 2] as Array[int], "ashfall", port)
		BaseScene.tick(main)
		await runner.process_frame
		_notice_fits(runner, main, "You vs " + ", ".join(PackedStringArray(range(1, 8).map(func(n: int) -> String: return "Bot %d (FRC)" % n))), "1v7 start at %s" % size)
		main.free()
		port.queue_free()
	_restore(before)
	return true

func _notice_fits(runner, main, line: String, label: String) -> void:
	var text: Label = main.get_node("HUD/Hud/Notice/Text")
	runner.check(main.get_node("HUD/Hud/Notice").is_visible_in_tree() and text.text == line, "AY14 %s: the notice reads '%s', got '%s'" % [label, line, text.text])
	var panels: Dictionary = BaseScene.hud_panels(main)
	var rect: Rect2 = panels.get("HUD/Hud/Notice", Rect2())
	runner.check(main.get_viewport().get_visible_rect().encloses(rect), "AY14 %s: the notice inside the view, rect %s" % [label, rect])
	for path: String in panels:
		if path != "HUD/Hud/Notice": runner.check(not rect.intersects(panels[path]), "AY14 %s: the notice clear of %s" % [label, path])
