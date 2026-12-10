@warning_ignore_start("untyped_declaration")
extends RefCounted

# P2.3a2 first slice (one page 2026-12-10); RW10 to RW12 pin the owner answers of 2026-12-10.
# Words and sounds are the owner's: every line is read from the table, never written here.

const BaseScene = preload("res://tests/test_base_scene.gd")
const Base = preload("res://scenes/skirmish.tscn")
const Fixture = preload("res://tests/economy_fixture.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const OnlineDriver = preload("res://scripts/match/online_driver.gd")
const OnlineTests = preload("res://tests/test_online_scene.gd")
const Wire = preload("res://scripts/net/wire.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")

const WORDS_PATH := "res://scripts/match/refusal_words.gd"
const COMMAND_SOURCES := ["res://scripts/simulation/simulation.gd", "res://scripts/simulation/construction.gd", "res://scripts/simulation/combat.gd", "res://scripts/simulation/containers.gd"]
# Setup and tooling errors: no command answers with them (design, Completeness test).
const SETUP_TEXTS := ["Invalid match players", "Player cannot start a match", "Invalid controller", "Invalid or duplicate player", "Obstacle outside map", "Obstacle overlaps building or source", "Obstacle would cover a unit", "Unknown object"]
const LOCAL_TEXTS := ["Choose homogeneous collector selection"]

func cases() -> Array[Callable]:
	return [test_every_command_refusal_has_a_row, test_refusal_line_speaks_the_table, test_impossible_order_reads_one_line, test_order_overtaken_by_death_is_silent, test_entry_gone_reads_neutral, test_refused_send_never_acknowledges, test_unreachable_move_is_answered, test_due_time_overtaken_is_silent, test_gone_target_is_silent_present_one_is_not, test_unreachable_line_takes_back_the_chevrons, test_impossible_order_beeps_and_is_recorded, test_finished_site_reads_neutral, test_stale_move_answer_leaves_a_newer_order_alone, test_air_unit_makes_the_group_reachable, test_reachable_moves_get_no_line, test_local_overtaken_text_is_worded, test_missing_pile_beeps_like_an_empty_one, test_refused_move_takes_back_its_chevrons, test_placement_prerequisite_names_the_building, test_lost_answer_keeps_the_unreachable_check, test_repaint_leaves_due_results_to_the_fresh_view, test_unit_inside_a_transport_is_not_counted, test_refused_build_with_its_builder_in_view_beeps_once, test_unreachable_online_for_a_moving_unit]

func _words(runner) -> Variant:
	var exists: bool = ResourceLoader.exists(WORDS_PATH)
	runner.check(exists, "RW the wording table exists at " + WORDS_PATH)
	return load(WORDS_PATH) if exists else null

func _scene(runner, sim):
	var main = Base.instantiate()
	runner.root.add_child(main)
	main.driver.adopt(sim)
	main._reset_camera()
	main._refresh()
	main.set_physics_process(false)
	main.set_process(false)
	await runner.process_frame
	return main

func _line(main) -> Label:
	return main.get_node("HUD/Hud/RefusalLine/Row/Text")

func _line_shown(main) -> bool:
	return main.get_node("HUD/Hud/RefusalLine").is_visible_in_tree()

func _square_shown(main) -> bool:
	return main.get_node("HUD/Hud/RefusalLine/Row/Square").is_visible_in_tree()

func _cues(main) -> Array:
	return main._sound.last_requests().map(func(request: Dictionary) -> String: return request.cue)

func _unit_line(main) -> String:
	var player = main._sound.get("_unit_voice")
	var stream: AudioStream = null if player == null else player.stream
	return "" if stream == null else stream.resource_path.get_file().get_basename()

# Ticks and keeps every sound request, since `last_requests` holds only the latest update.
func _tick(main, count: int) -> Array:
	var cues: Array = []
	for i in count:
		BaseScene.tick(main)
		cues.append_array(_cues(main))
	return cues

func _scanned_texts() -> Array:
	var literal := RegEx.create_from_string("\"([A-Z][^\"]*)\"")
	var found: Array = []
	for path: String in COMMAND_SOURCES:
		for match_result: RegExMatch in literal.search_all(FileAccess.get_file_as_string(path)):
			var text: String = match_result.get_string(1)
			if not found.has(text) and not SETUP_TEXTS.has(text): found.append(text)
	return found

func test_every_command_refusal_has_a_row(runner) -> bool:
	var texts: Array = _scanned_texts()
	# Exports ship compiled scripts without source; the editor suites run the scan.
	if OS.has_feature("template") and texts.is_empty():
		runner.check(ResourceLoader.exists(COMMAND_SOURCES[0]), "RW1 an export ships the command sources compiled, without the text this scan reads")
		return true
	runner.check(texts.size() >= 50, "RW1 fixture: the scan finds the command refusals, got %d" % texts.size())
	var words = _words(runner)
	if words == null: return true
	for text: String in texts + [OnlineDriver.TOO_MANY_ORDERS] + LOCAL_TEXTS:
		runner.check(words.covers(text), "RW1 '%s' has a row in the wording table" % text)
	runner.check(not words.covers("Invalid order for a later rule"), "RW1 only the formatted 'Invalid <key>' shape is covered by its prefix, so a new 'Invalid ...' text needs its own row")
	return true

func test_refusal_line_speaks_the_table(runner) -> bool:
	var sim = Fixture.make_world()
	sim.add_player(2, 0)
	var enemy: int = sim.spawn(2, Vector2(12.5, 12.5), "usa_tank")
	var main = await _scene(runner, sim)
	main._submit({"type": "attack", "entity_ids": [1], "target_id": enemy})
	var cues: Array = _tick(main, 1)
	var raw := "Attack requires armed units"
	runner.check(main.hud.refusal == raw, "RW2 fixture: a builder's attack is refused and the raw text kept, got '%s'" % main.hud.refusal)
	runner.check(_line_shown(main) and _square_shown(main) and cues.has("error"), "RW2 a player-causable refusal shows the warn line and beeps, got %s %s %s" % [_line_shown(main), _square_shown(main), cues])
	var words = _words(runner)
	if words != null: runner.check(_line(main).text == words.line(raw), "RW2 the line shows the table's words, got '%s'" % _line(main).text)
	main.free()
	return true

func test_impossible_order_reads_one_line(runner) -> bool:
	var main = await _scene(runner, Fixture.make_world())
	main._submit({"type": "stop", "entity_ids": []})
	_tick(main, 1)
	var raw := "Expected nonempty entity array"
	runner.check(main.hud.refusal == raw, "RW3 fixture: an empty stop is refused and the raw text kept, got '%s'" % main.hud.refusal)
	var words = _words(runner)
	if words == null:
		main.free()
		return true
	# One line for every order a player cannot cause (user, 2026-11-17), so two such texts share it.
	runner.check(words.line(raw) == words.line("Unsupported command type") and words.line(raw) != raw, "RW3 impossible orders share one line that is not the raw text, got '%s' and '%s'" % [words.line(raw), words.line("Unsupported command type")])
	runner.check(_line_shown(main) and _line(main).text == words.line(raw), "RW3 the line shows it, got '%s'" % _line(main).text)
	main.free()
	return true

func test_order_overtaken_by_death_is_silent(runner) -> bool:
	var sim = Fixture.make_world()
	var tank: int = sim.spawn(1, Vector2(8.5, 8.5), "usa_tank")
	var main = await _scene(runner, sim)
	main._submit({"type": "move", "entity_ids": [tank], "target": [20.5, 8.5]})
	main.driver.pump.live().remove_object(tank)
	var cues: Array = _tick(main, 2)
	runner.check(Fixture.object(main.driver.pump.live(), tank).is_empty(), "RW4 fixture: the ordered tank is gone before its order runs")
	runner.check(not _line_shown(main) and not cues.has("error"), "RW4 an order whose units died in flight shows no line and plays no beep, got '%s' %s" % [_line(main).text if _line_shown(main) else "", cues])
	main.free()
	return true

func test_entry_gone_reads_neutral(runner) -> bool:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(12, 12))
	var main = await _scene(runner, sim)
	main._submit({"type": "cancel_production", "building_id": factory, "production_id": 999})
	var cues: Array = _tick(main, 1)
	var raw := "Missing production entry"
	runner.check(main.hud.refusal == raw, "RW5 fixture: cancelling an entry no longer queued is refused and the raw text kept, got '%s'" % main.hud.refusal)
	runner.check(_line_shown(main) and not _square_shown(main) and not cues.has("error"), "RW5 an entry gone from the queue gets the neutral line: no warn square, no beep, got %s %s %s" % [_line_shown(main), _square_shown(main), cues])
	var words = _words(runner)
	if words != null: runner.check(_line(main).text == words.line(raw), "RW5 the neutral line shows the table's words, got '%s'" % _line(main).text)
	main.free()
	return true

# N-cap rider (#86): a send the full outbox refuses is never acknowledged, beeps once, and the next order still goes out.
func test_refused_send_never_acknowledges(runner) -> bool:
	var suite = OnlineTests.new()
	var online: Dictionary = await suite._online(runner, 1)
	var main = online.main
	suite._peer_packets(online.transport, 2, 4, 12)
	suite._run(main, 8)
	var unit: int = -1
	for entity: Dictionary in main.driver.pump.live().snapshot().entities:
		if entity.owner == 1:
			unit = entity.id
			break
	runner.check(unit != -1 and main._view.hints().is_empty() and _unit_line(main) == "", "RW6 fixture: seat 1 owns a unit, no hint and no voice yet")
	runner.check(main._sound.get("_unit_voice") is AudioStreamPlayer, "RW6 fixture: the screen's unit voice player exists, so an empty line means silence")
	online.lockstep._queue_bytes = Wire.MAX_FRAME_BYTES
	main._submit({"type": "move", "entity_ids": [unit], "target": [12.5, 12.5]})
	runner.check(main._view.hints().is_empty(), "RW6 a send the outbox refuses draws no move chevrons, got %d hints" % main._view.hints().size())
	runner.check(_unit_line(main) == "", "RW6 a send the outbox refuses plays no unit voice, got '%s'" % _unit_line(main))
	var cues: Array = _tick(main, 1)
	runner.check(cues.count("error") == 1 and _line_shown(main), "RW6 the refused send beeps once and shows the line, got %s %s" % [cues, _line_shown(main)])
	var words = _words(runner)
	if words != null: runner.check(_line(main).text == words.line(OnlineDriver.TOO_MANY_ORDERS), "RW6 the line shows the table's words, got '%s'" % _line(main).text)
	online.lockstep._queue_bytes = 0
	var before: int = online.transport.sent.size()
	main._submit({"type": "move", "entity_ids": [unit], "target": [14.5, 12.5]})
	_tick(main, 2)
	var moves: int = 0
	for text: String in online.transport.sent.slice(before):
		var message: Dictionary = Wire.decode(text).message
		for command: Dictionary in message.get("commands", []):
			if command.type == "move": moves += 1
	runner.check(moves == 1, "RW6 the next order with room goes out once, got %d" % moves)
	main.free()
	return true

# P35 PX rider (2026-12-09): a click no unit can reach must not end in silence.
func test_unreachable_move_is_answered(runner) -> bool:
	var walls: Array[Vector2i] = []
	for y in range(9, 12):
		for x in range(9, 12):
			if Vector2i(x, y) != Vector2i(10, 10): walls.append(Vector2i(x, y))
	var sim = Simulation.new(walls, Vector2i(32, 32))
	sim.add_player(1, 10000)
	Fixture.reveal(sim)
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var main = await _scene(runner, sim)
	main.orders.selected_ids.assign([tank])
	main._submit({"type": "move", "entity_ids": [tank], "target": [20.5, 20.5]})
	var answered: bool = false
	for i in 15:
		_tick(main, 1)
		answered = answered or _line_shown(main)
	var at: Array = Fixture.object(main.driver.pump.live(), tank).position
	runner.check(Vector2i(int(at[0]), int(at[1])) == Vector2i(10, 10), "RW7 fixture: the walled-in tank cannot leave its cell, got %s" % [at])
	runner.check(answered and not _line(main).text.is_empty(), "RW7 a move no ordered unit can reach shows a refusal line within 15 ticks")
	main.free()
	return true

# The due-time beep comes from the sound director, not `refuse`, so a silent row must silence it there too.
func test_due_time_overtaken_is_silent(runner) -> bool:
	var sim = Fixture.make_world()
	sim.add_player(2, 0)
	var tank: int = sim.spawn(1, Vector2(8.5, 8.5), "usa_tank")
	var enemy: int = sim.spawn(2, Vector2(14.5, 8.5), "usa_tank")
	var main = await _scene(runner, sim)
	main._submit({"type": "attack", "entity_ids": [tank], "target_id": enemy})
	main.driver.flush()
	main.driver.pump.live().remove_object(tank)
	var cues: Array = _tick(main, 1)
	var due: Array = main.driver.pump.live().snapshot().command_results.map(func(result: Dictionary) -> Array: return [result.player, result.ok, result.error])
	runner.check(due.has([1, false, "No units left"]), "RW8 fixture: the attack accepted at issue fails at its due tick, got %s" % [due])
	cues.append_array(_tick(main, 1))
	runner.check(not _line_shown(main) and not cues.has("error"), "RW8 an order whose units died between issue and due tick shows no line and plays no beep, got '%s' %s" % [_line(main).text if _line_shown(main) else "", cues])
	main.free()
	return true

# Overtaken texts are silent only when the order's object is gone from the newest view (design, Refusals).
func test_gone_target_is_silent_present_one_is_not(runner) -> bool:
	var sim = Fixture.make_world()
	sim.add_player(2, 0)
	var tank: int = sim.spawn(1, Vector2(8.5, 8.5), "usa_tank")
	var enemy: int = sim.spawn(2, Vector2(14.5, 8.5), "usa_tank")
	var own: int = sim.spawn(1, Vector2(8.5, 12.5), "usa_tank")
	var main = await _scene(runner, sim)
	main._submit({"type": "attack", "entity_ids": [tank], "target_id": enemy})
	main.driver.pump.live().remove_object(enemy)
	var cues: Array = _tick(main, 1)
	runner.check(Fixture.object(main.driver.pump.live(), enemy).is_empty(), "RW9 fixture: the target is gone before its order runs")
	runner.check(not _line_shown(main) and not cues.has("error"), "RW9 an attack whose target is gone shows no line and plays no beep, got '%s' %s" % [_line(main).text if _line_shown(main) else "", cues])
	main._submit({"type": "attack", "entity_ids": [tank], "target_id": own})
	cues = _tick(main, 1)
	runner.check(main.hud.refusal == "Invalid attack target", "RW9 fixture: an attack on an own tank is refused with the same text, got '%s'" % main.hud.refusal)
	runner.check(_line_shown(main) and _square_shown(main) and cues.has("error"), "RW9 the same text with its target still in view shows the warn line and beeps, got %s %s %s" % [_line_shown(main), _square_shown(main), cues])
	main.free()
	return true

# Owner answer: the unreachable line clears the live chevrons and the quiet mark, with the beep.
func test_unreachable_line_takes_back_the_chevrons(runner) -> bool:
	var walls: Array[Vector2i] = []
	for y in range(9, 12):
		for x in range(9, 12):
			if Vector2i(x, y) != Vector2i(10, 10): walls.append(Vector2i(x, y))
	var sim = Simulation.new(walls, Vector2i(32, 32))
	sim.add_player(1, 10000)
	Fixture.reveal(sim)
	var tank: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var main = await _scene(runner, sim)
	main._view.mark_clock_usec = 1
	main.orders.selected_ids.assign([tank])
	main._submit({"type": "move", "entity_ids": [tank], "target": [20.5, 20.5]})
	runner.check(main._view.hints().size() == 1, "RW10 fixture: the move click draws its chevrons, which a still clock keeps live")
	var cues: Array = []
	for i in 15:
		cues.append_array(_tick(main, 1))
		if _line_shown(main): break
	var words = _words(runner)
	if words != null: runner.check(_line_shown(main) and _line(main).text == words.line(words.UNREACHABLE), "RW10 the line reads the table's unreachable words, got '%s'" % _line(main).text)
	runner.check(main._view.hints().is_empty(), "RW10 the line takes back the live chevrons, got %d" % main._view.hints().size())
	runner.check(cues.count("error") == 1, "RW10 the line beeps once, got %s" % [cues])
	if words != null:
		var kept: Array = main.playtest_match().get("refusals", [])
		runner.check(not kept.is_empty() and kept.back().raw == words.UNREACHABLE, "RW10 the match record keeps the unreachable answer, got %s" % [kept])
	main.free()
	return true

# Owner answer: "Order not possible" beeps; the raw text goes to the playtest record.
func test_impossible_order_beeps_and_is_recorded(runner) -> bool:
	var main = await _scene(runner, Fixture.make_world())
	main._submit({"type": "stop", "entity_ids": []})
	var cues: Array = _tick(main, 1)
	runner.check(_line_shown(main) and _square_shown(main) and cues.has("error"), "RW11 an order a player cannot cause shows the warn line and beeps, got %s %s %s" % [_line_shown(main), _square_shown(main), cues])
	var kept: Array = main.playtest_match().get("refusals", [])
	runner.check(not kept.is_empty() and kept.back().raw == "Expected nonempty entity array", "RW11 the match record keeps the raw text, got %s" % [kept])
	main.free()
	return true

func test_finished_site_reads_neutral(runner) -> bool:
	var sim = Fixture.make_world()
	var plant: int = Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(12, 12))
	var main = await _scene(runner, sim)
	main._submit({"type": "cancel_build", "building_id": plant})
	var cues: Array = _tick(main, 1)
	runner.check(main.hud.refusal == "Missing owned foundation", "RW12 fixture: cancelling a finished site is refused, got '%s'" % main.hud.refusal)
	runner.check(_line_shown(main) and not _square_shown(main) and not cues.has("error"), "RW12 a site finished before its cancel ran reads neutral, got %s %s %s" % [_line_shown(main), _square_shown(main), cues])
	var words = _words(runner)
	if words != null: runner.check(_line(main).text == words.line("Missing production entry"), "RW12 a finished site and a finished queue entry read alike (owner, 2026-12-10), got '%s' and '%s'" % [_line(main).text, words.line("Missing production entry")])
	main.free()
	return true

# A tank walled into one cell, so no ground path leaves it, beside open ground.
func _walled_scene(runner) -> Array:
	var walls: Array[Vector2i] = []
	for y in range(9, 12):
		for x in range(9, 12):
			if Vector2i(x, y) != Vector2i(10, 10): walls.append(Vector2i(x, y))
	var sim = Simulation.new(walls, Vector2i(32, 32))
	sim.add_player(1, 10000)
	Fixture.reveal(sim)
	var walled: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var free: int = sim.spawn(1, Vector2(20.5, 10.5), "usa_tank")
	var heli: int = sim.spawn(1, Vector2(20.5, 12.5), "usa_collector")
	var main = await _scene(runner, sim)
	main._view.mark_clock_usec = 1
	return [main, walled, free, heli]

func _answered_within(main, ticks: int) -> bool:
	for i in ticks:
		_tick(main, 1)
		if _line_shown(main): return true
	return false

# Review P1: online an unreachable move's answer can land after a newer click; it must not answer, nor take the newer chevrons.
func test_stale_move_answer_leaves_a_newer_order_alone(runner) -> bool:
	var scene: Array = await _walled_scene(runner)
	var main = scene[0]
	main._submit({"type": "move", "entity_ids": [scene[1]], "target": [20.5, 20.5]})
	main.driver.flush()
	main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	main._submit({"type": "move", "entity_ids": [scene[2]], "target": [24.5, 20.5]})
	main._drain_notes()
	var at: Array = Fixture.object(main.driver.pump.live(), scene[1]).position
	runner.check(main.driver.current().tick > 0 and Vector2i(int(at[0]), int(at[1])) == Vector2i(10, 10), "RW13 fixture: the first move has run and its tank stays walled in")
	runner.check(not _line_shown(main) and main._view.hints().size() == 1, "RW13 the first move's late answer, after a newer click, shows no line and keeps the new chevrons, got '%s' %d hints" % [_line(main).text if _line_shown(main) else "", main._view.hints().size()])
	runner.check(not _answered_within(main, 15), "RW13 the newer move, which its tank can reach, gets no line either")
	main.free()
	return true

# Owner answer: a partly reachable group gets no line; a flying unit reaches any point.
func test_air_unit_makes_the_group_reachable(runner) -> bool:
	var scene: Array = await _walled_scene(runner)
	var main = scene[0]
	main._submit({"type": "move", "entity_ids": [scene[1], scene[3]], "target": [20.5, 20.5]})
	runner.check(not _answered_within(main, 15), "RW14 a walled tank moved with a helicopter gets no line")
	main.free()
	return true

func test_reachable_moves_get_no_line(runner) -> bool:
	var scene: Array = await _walled_scene(runner)
	var main = scene[0]
	main._submit({"type": "move", "entity_ids": [scene[1], scene[2]], "target": [20.5, 20.5]})
	runner.check(not _answered_within(main, 15), "RW15 a group only partly walled in gets no line")
	main._submit({"type": "move", "entity_ids": [scene[2]], "target": [24.5, 20.5]})
	runner.check(not _answered_within(main, 15), "RW15 a plainly reachable move gets no line")
	main.free()
	return true

# Review: a local caller passing an overtaken text (a refused placement preview) must not show developer words.
func test_local_overtaken_text_is_worded(runner) -> bool:
	var main = await _scene(runner, Fixture.make_world())
	main.refuse("Invalid builder or building kind")
	var words = _words(runner)
	if words != null: runner.check(_line_shown(main) and _square_shown(main) and _line(main).text == words.IMPOSSIBLE, "RW16 a local refusal with an overtaken text reads the cannot-be-caused line, got '%s'" % _line(main).text)
	main.free()
	return true

# Owner answer (2026-12-10): a pile gone reads as an empty one, coral with the beep.
func test_missing_pile_beeps_like_an_empty_one(runner) -> bool:
	var sim = Fixture.make_world()
	var heli: int = sim.spawn(1, Vector2(12.5, 12.5), "usa_collector")
	var main = await _scene(runner, sim)
	main._submit({"type": "gather", "entity_ids": [heli], "source_id": 999999})
	var cues: Array = _tick(main, 1)
	runner.check(main.hud.refusal == "Missing supply source", "RW17 fixture: a gather on a pile gone is refused, got '%s'" % main.hud.refusal)
	var words = _words(runner)
	if words != null: runner.check(_line_shown(main) and _square_shown(main) and cues.has("error") and _line(main).text == words.line("Source is empty"), "RW17 the warn line reads as an empty pile and beeps, got '%s' %s %s" % [_line(main).text, _square_shown(main), cues])
	main.free()
	return true

# Deeper into blocked ground than the simulation's snap reaches, so the move is refused at issue.
func test_refused_move_takes_back_its_chevrons(runner) -> bool:
	var block: Array[Vector2i] = []
	for y in range(12, 37):
		for x in range(12, 37): block.append(Vector2i(x, y))
	var sim = Simulation.new(block, Vector2i(48, 48))
	sim.add_player(1, 10000)
	Fixture.reveal(sim)
	var tank: int = sim.spawn(1, Vector2(4.5, 4.5), "usa_tank")
	var main = await _scene(runner, sim)
	main._view.mark_clock_usec = 1
	main._submit({"type": "move", "entity_ids": [tank], "target": [24.5, 24.5]})
	runner.check(main._view.hints().size() == 1, "RW18 fixture: the click on a wall draws its chevrons")
	_tick(main, 1)
	runner.check(main.hud.refusal == "Target must be walkable and within map", "RW18 fixture: the move is refused at issue, got '%s'" % main.hud.refusal)
	runner.check(_line_shown(main) and main._view.hints().is_empty(), "RW18 the refusal takes back the order's chevrons, got %d hints" % main._view.hints().size())
	main.free()
	return true

# The click on a refused spot says what a refusal from the simulation would: the missing building by name.
func test_placement_prerequisite_names_the_building(runner) -> bool:
	var helper = BaseScene.new()
	var main = await _scene(runner, Fixture.make_world())
	main.orders.selected_ids.assign([1])
	main._refresh()
	main.orders._enter_placement("usa_supply_center")
	var spot: Vector2 = Iso.world_to_plane(Vector2(12.25, 12.25))
	helper.hover(main, spot)
	_tick(main, 2)
	runner.check(main.orders._answer.get("error") == "Missing completed prerequisite", "RW19 fixture: the preview refuses for the missing Power Plant, got %s" % [main.orders._answer.get("error")])
	helper.pointer(main, spot, MOUSE_BUTTON_LEFT, false)
	var words = _words(runner)
	if words != null:
		var said: String = words.answer("Missing completed prerequisite", {"building_kind": "usa_supply_center"}, main.shown_state).line
		runner.check(said != words.IMPOSSIBLE and _line_shown(main) and _line(main).text == said, "RW19 the click names the missing building, got '%s', want '%s'" % [_line(main).text, said])
		main.orders.show_preview(main.orders._answer.merged({"site_error": "Missing completed prerequisite"}))
		main.hud.clear_refusal()
		runner.check(_line(main).text == said, "RW19 the hover says the same, got '%s'" % _line(main).text)
	main.free()
	return true

# An order that never got its answer must not turn the unreachable answer off for the rest of the match.
func test_lost_answer_keeps_the_unreachable_check(runner) -> bool:
	var scene: Array = await _walled_scene(runner)
	var main = scene[0]
	main._unanswered += 1
	main._submit({"type": "move", "entity_ids": [scene[1]], "target": [20.5, 20.5]})
	runner.check(_answered_within(main, 15), "RW20 with one answer lost earlier, an unreachable move is still answered")
	main.free()
	return true

# A repaint between a drain and its fresh view must not judge the drained results against the old view.
func test_repaint_leaves_due_results_to_the_fresh_view(runner) -> bool:
	var sim = Fixture.make_world()
	sim.add_player(2, 0)
	var tank: int = sim.spawn(1, Vector2(8.5, 8.5), "usa_tank")
	var enemy: int = sim.spawn(2, Vector2(14.5, 8.5), "usa_tank")
	var main = await _scene(runner, sim)
	var tick: int = main.shown_state.tick
	main._in_flight[7] = {"type": "attack", "entity_ids": [tank], "target_id": enemy, "tick": tick, "sequence": 7}
	main.stepped_results.append({"tick": tick + 1, "player": 1, "sequence": 7, "ok": false, "error": "No units left"})
	main.driver.pump.live().remove_object(tank)
	main._reshow()
	runner.check(not _line_shown(main), "RW21 a repaint over the old view leaves the drained result alone, got '%s'" % _line(main).text)
	BaseScene.publish(main)
	runner.check(not _line_shown(main) and not main._in_flight.has(7), "RW21 the fresh view judges it: units gone, silent, got '%s'" % (_line(main).text if _line_shown(main) else ""))
	main.free()
	return true

func test_unit_inside_a_transport_is_not_counted(runner) -> bool:
	var row: Dictionary = Registry.kind("usa_light_vehicle").duplicate(true)
	row.contains = {"slots": 5, "accepts": ["infantry"], "passengers_fire": true, "passenger_damage_percent": 100}
	Registry.add_test_kind("rw_car", row)
	var scene: Array = await _walled_scene(runner)
	var main = scene[0]
	var sim = main.driver.pump.live()
	var car: int = sim.spawn(1, Vector2(24.5, 24.5), "rw_car")
	var rider: int = sim.spawn(1, Vector2(25.5, 24.5), "usa_rifle_infantry")
	Fixture.send(sim, {"type": "enter", "entity_ids": [rider], "target_id": car})
	for i in 200:
		if Fixture.object(sim, rider).get("container_id", 0) == car: break
		sim.step()
	runner.check(Fixture.object(sim, rider).get("container_id", 0) == car, "RW22 fixture: the rider is inside the car")
	main._refresh()
	main._submit({"type": "move", "entity_ids": [scene[1], rider], "target": [20.5, 20.5]})
	runner.check(_answered_within(main, 15), "RW22 a unit inside a transport does not make an unreachable move reachable")
	main.free()
	return true

# Review: a refused build whose builder is still in view beeps through the refusal, so a Builder lost after it stays quiet.
func test_refused_build_with_its_builder_in_view_beeps_once(runner) -> bool:
	var main = await _scene(runner, Fixture.make_world())
	main.orders._awaiting_build = "usa_power_plant"
	main.orders.answered({"command": {"type": "build", "builder_id": 1, "building_kind": "usa_power_plant", "origin": [8, 4]}, "ok": false, "error": "Invalid builder or building kind"})
	runner.check(main.orders._build_refused, "RW23 the refusal beeped (its builder is in view), so a Builder lost in the next view stays quiet")
	main.free()
	return true

# The one page's owed online case: the order runs after the moving unit has left its cell.
func test_unreachable_online_for_a_moving_unit(runner) -> bool:
	var suite = OnlineTests.new()
	var online: Dictionary = await suite._online(runner, 1)
	var main = online.main
	suite._peer_packets(online.transport, 2, 4, 80)
	suite._run(main, 8)
	var unit: Dictionary = {}
	for entity: Dictionary in main.driver.pump.live().snapshot().entities:
		if entity.owner == 1 and not Registry.air_kinds.has(entity.kind):
			unit = entity
			break
	var at := Vector2(unit.position[0], unit.position[1])
	var pocket := Vector2i(at.floor()) + Vector2i(8, 0)
	var ring: Array[Vector2i] = []
	for y in range(pocket.y - 1, pocket.y + 2):
		for x in range(pocket.x - 1, pocket.x + 2):
			if Vector2i(x, y) != pocket: ring.append(Vector2i(x, y))
	main.driver.pump.live().replace_blocked_cells(ring)
	main._submit({"type": "move", "entity_ids": [unit.id], "target": [at.x, at.y + 6.0]})
	suite._run(main, 20)
	var moving: Dictionary = Fixture.object(main.driver.pump.live(), unit.id)
	runner.check(moving.status == "moving", "RW24 fixture: the unit is on its way, got %s" % moving.status)
	main._submit({"type": "move", "entity_ids": [unit.id], "target": [pocket.x + 0.5, pocket.y + 0.5]})
	var answered: bool = false
	for i in 20:
		suite._run(main, 1)
		answered = answered or _line_shown(main)
	var gone: Array = Fixture.object(main.driver.pump.live(), unit.id).position
	runner.check(Vector2(gone[0], gone[1]).distance_to(at) > 0.1, "RW24 fixture: the unit had left its start cell")
	runner.check(answered and _line(main).text == load(WORDS_PATH).line(load(WORDS_PATH).UNREACHABLE), "RW24 online, a click into a walled pocket is answered after the unit left its cell")
	main.free()
	return true
