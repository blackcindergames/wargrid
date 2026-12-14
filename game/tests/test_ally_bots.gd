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
const ALERT_NAMES: String = "HUD/Hud/AlertLine/Row/Names"
const REASON: String = "HUD/ResultPanel/Center/Card/Box/Reason"
const TWO_V_TWO: Dictionary = {1: "usa", 2: "china", 3: "frc", 4: "usa"}
const SIX: Dictionary = {1: "china", 2: "china", 3: "china", 4: "china", 5: "china", 6: "china"}

func cases() -> Array[Callable]:
	return [test_allies_drawn_in_cool_hues, test_one_v_one_keeps_slot_colours, test_rows_grouped_by_side, test_enemy_units_lost_sums_the_other_team, test_start_line_in_the_match, test_out_line_while_an_ally_plays_on, test_defeated_player_sees_the_whole_map, test_ally_view_keeps_its_fog, test_rematch_after_defeat_keeps_fog, test_fog_key_shows_the_enemy_team, test_no_pings_offline, test_team_lines_and_panel_fit, test_enemy_bot_defeat_line_and_sound, test_defeat_line_once_across_a_catch_up, test_defeats_join_while_the_line_holds, test_defeat_line_beside_an_own_building_loss, test_no_defeat_tone_on_the_end_tick, test_team_defeat_reason_line, test_one_v_one_defeat_reason_line]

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
func _remove_seats(main, seats: Array) -> void:
	for _pass in 2:
		for seat: int in seats: SeatFixture.defeat(main.driver.pump.live(), seat)

func _defeat_seats(main, seats: Array) -> void:
	_remove_seats(main, seats)
	BaseScene.tick(main)

func _defeat_line(main) -> String:
	var names: RichTextLabel = main.get_node(ALERT_NAMES)
	return names.get_parsed_text() if main.get_node("HUD/Hud/AlertLine").visible and names.visible else ""

func _tones(main) -> int:
	return main._sound.last_requests().filter(func(request: Dictionary) -> bool: return request.cue == "defeated").size()

func _reason(main) -> String:
	var label: Label = main.get_node(REASON)
	return label.text if label.visible else ""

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

func _name_colour(main, id: int) -> String:
	return "[color=#%s]%s[/color]" % [View.owner_color(id, main._view.bright_owners()).to_html(false), main._row_name({"id": id})]

func test_enemy_bot_defeat_line_and_sound(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	main.hud.now_msec = func() -> int: return 0
	BaseScene.tick(main)
	_defeat_seats(main, [3])
	var want: String = main._row_name({"id": 3}) + " has been defeated"
	runner.check(want == "Bot 2 has been defeated" and _defeat_line(main) == want and _tones(main) == 1, "DL1 the enemy bot's defeat shows '%s' once with one tone, got '%s', %d tones" % [want, _defeat_line(main), _tones(main)])
	var names: RichTextLabel = main.get_node(ALERT_NAMES)
	runner.check(names.text.begins_with(_name_colour(main, 3)), "DL1 the name is drawn in its owner colour, got '%s'" % names.text)
	runner.check(names.get_theme_color("default_color") == main.hud.get_theme_color("text", &"Tokens"), "DL1 the rest of the line takes the feed's text colour")
	BaseScene.tick(main)
	runner.check(_defeat_line(main) == want and _tones(main) == 0, "DL1 a second refresh repeats neither, got '%s', %d tones" % [_defeat_line(main), _tones(main)])
	main.free()
	_restore(before)
	return true

func test_defeat_line_once_across_a_catch_up(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	main.hud.now_msec = func() -> int: return 0
	BaseScene.tick(main)
	var first: int = main.shown_state.tick
	for i in 2: main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	_remove_seats(main, [3])
	for i in 3: main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	main._drain_notes()
	runner.check(main.shown_state.tick - first == 5 and main.shown_state.match.status == "ongoing", "DL2 fixture: one drain over five ticks, the defeat on the third, got %d ticks" % (main.shown_state.tick - first))
	runner.check(_defeat_line(main) == main._row_name({"id": 3}) + " has been defeated" and _tones(main) == 1, "DL2 a defeat mid-drain shows one line and one tone, got '%s', %d tones" % [_defeat_line(main), _tones(main)])
	main.free()
	_restore(before)
	return true

func test_defeats_join_while_the_line_holds(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	var now: Array = [0]
	main.hud.now_msec = func() -> int: return now[0]
	BaseScene.tick(main)
	_defeat_seats(main, [3])
	for i in 30: BaseScene.tick(main)
	now[0] = 1000
	_defeat_seats(main, [2])
	var want: String = "%s and %s have been defeated" % [main._row_name({"id": 3}), main._row_name({"id": 2})]
	runner.check(_defeat_line(main) == want and _tones(main) == 1, "DL3 a defeat 30 ticks later joins the line: '%s', got '%s'" % [want, _defeat_line(main)])
	main.free()
	main = await _scene(runner, SIX, [1, 1, 1, 2, 2, 2] as Array[int], "ashfall")
	main.hud.now_msec = func() -> int: return now[0]
	BaseScene.tick(main)
	_defeat_seats(main, [1])
	runner.check(_defeat_line(main) == "You have been defeated", "DL3 your own line, got '%s'" % _defeat_line(main))
	now[0] = 6000
	main.hud._process(0.0)
	_defeat_seats(main, [4, 2])
	runner.check(_defeat_line(main) == "%s and %s have been defeated" % [main._row_name({"id": 2}), main._row_name({"id": 4})], "DL3 once the line is gone a new line starts, ascending within a tick, got '%s'" % _defeat_line(main))
	main.free()
	main = await _scene(runner, SIX, [1, 1, 1, 2, 2, 2] as Array[int], "ashfall")
	main.hud.now_msec = func() -> int: return now[0]
	BaseScene.tick(main)
	_defeat_seats(main, [4])
	_defeat_seats(main, [1, 2])
	want = "You, %s and %s have been defeated" % [main._row_name({"id": 4}), main._row_name({"id": 2})]
	runner.check(_defeat_line(main) == want, "DL3 three join, you first: '%s', got '%s'" % [want, _defeat_line(main)])
	main.free()
	_restore(before)
	return true

func test_defeat_line_beside_an_own_building_loss(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	main.hud.now_msec = func() -> int: return 0
	BaseScene.tick(main)
	_remove_seats(main, [3])
	main._sound.director._announce("building_lost", main.shown_state.tick, Vector2(3, 3), "usa_barracks")
	BaseScene.tick(main)
	runner.check(_defeat_line(main) == main._row_name({"id": 3}) + " has been defeated", "DL4 a Structure lost from the same refresh leaves the defeat line, got '%s' / '%s'" % [_defeat_line(main), BaseScene.hud_text(main)])
	main.free()
	_restore(before)
	return true

func test_no_defeat_tone_on_the_end_tick(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	main.hud.now_msec = func() -> int: return 0
	BaseScene.tick(main)
	_defeat_seats(main, [3, 4])
	runner.check(main.shown_state.match.status == "won" and _tones(main) == 0 and _defeat_line(main).is_empty(), "DL5 the end tick has no defeat tone or line, got %s, %d tones, '%s'" % [main.shown_state.match.status, _tones(main), _defeat_line(main)])
	main.free()
	_restore(before)
	return true

func test_team_defeat_reason_line(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [1, 2])
	runner.check(main.get_node("HUD/ResultPanel/Center/Card/Box/Outcome").text == "Defeat" and _reason(main) == "Your team lost its last base building", "DL6 a team's defeat names the team, got '%s'" % _reason(main))
	main.free()
	main = await _scene(runner, TWO_V_TWO, [1, 1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [3, 4])
	runner.check(main.get_node("HUD/ResultPanel/Center/Card/Box/Outcome").text == "Victory" and _reason(main).is_empty(), "DL6 no reason line under Victory, got '%s'" % _reason(main))
	main.free()
	_restore(before)
	return true

func test_one_v_one_defeat_reason_line(runner) -> bool:
	var before: Array = _statics()
	var main = await _scene(runner, {1: "usa", 2: "china"}, [1, 2] as Array[int], "dry_wells")
	BaseScene.tick(main)
	_defeat_seats(main, [1])
	runner.check(_reason(main) == "You lost your last base building", "DL7 a 1v1 defeat says you, got '%s'" % _reason(main))
	main.free()
	main = await _scene(runner, {1: "usa", 2: "china", 3: "frc"}, [1, 2, 2] as Array[int])
	BaseScene.tick(main)
	_defeat_seats(main, [1])
	runner.check(_reason(main) == "You lost your last base building", "DL7 alone against two bots says you too, got '%s'" % _reason(main))
	main.free()
	_restore(before)
	return true
