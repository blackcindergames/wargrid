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

const WORDS_PATH := "res://scripts/match/refusal_words.gd"
const COMMAND_SOURCES := ["res://scripts/simulation/simulation.gd", "res://scripts/simulation/construction.gd", "res://scripts/simulation/combat.gd", "res://scripts/simulation/containers.gd"]
# Setup and tooling errors: no command answers with them (design, Completeness test).
const SETUP_TEXTS := ["Invalid match players", "Player cannot start a match", "Invalid controller", "Invalid or duplicate player", "Obstacle outside map", "Obstacle overlaps building or source", "Obstacle would cover a unit", "Unknown object"]
const LOCAL_TEXTS := ["Choose homogeneous collector selection"]

func cases() -> Array[Callable]:
	return [test_every_command_refusal_has_a_row, test_refusal_line_speaks_the_table, test_impossible_order_reads_one_line, test_order_overtaken_by_death_is_silent, test_entry_gone_reads_neutral, test_refused_send_never_acknowledges, test_unreachable_move_is_answered, test_due_time_overtaken_is_silent, test_gone_target_is_silent_present_one_is_not, test_unreachable_line_takes_back_the_chevrons, test_impossible_order_beeps_and_is_recorded, test_finished_site_reads_neutral, test_stale_move_answer_leaves_a_newer_order_alone, test_air_unit_makes_the_group_reachable, test_reachable_moves_get_no_line, test_local_overtaken_text_is_worded]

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
