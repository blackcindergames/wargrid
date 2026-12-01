@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const Director = preload("res://scripts/presentation/sound_director.gd")
const UnitVoice = preload("res://scripts/presentation/unit_voice.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const FocusCards = preload("res://scripts/playtest/focus_cards.gd")
const SkirmishScene = preload("res://scenes/skirmish.tscn")
const OnlineTests = preload("res://tests/test_online_scene.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const Fixture = preload("res://tests/economy_fixture.gd")

const EXPECTED_ROLES := {"usa_builder": "worker", "usa_collector": "worker", "china_builder": "worker", "china_collector": "worker", "frc_builder": "worker", "usa_rifle_infantry": "infantry", "usa_rocket_infantry": "infantry", "frc_suicide_infantry": "infantry", "china_rifle_infantry": "infantry", "china_rocket_infantry": "infantry", "frc_rifle_infantry": "infantry", "frc_rocket_infantry": "infantry", "usa_light_vehicle": "vehicle", "usa_tank": "vehicle", "china_light_vehicle": "vehicle", "china_tank": "vehicle", "frc_light_vehicle": "vehicle", "frc_tank": "vehicle", "usa_heavy_tank": "vehicle", "china_heavy_tank": "vehicle", "frc_heavy_tank": "vehicle"}
const SILENT := ["stop", "set_rally", "produce", "cancel_build", "cancel_production", "defence_attack", "ping"]
const PREFIX := "res://audio/voice/units/"

func cases() -> Array[Callable]:
	return [test_order_roles_cover_every_unit, test_order_line_per_command, test_first_unit_with_a_line_speaks, test_order_voice_skips_while_busy, test_order_variant_is_presentation_random, test_order_lines_exist, test_offline_order_speaks, test_offline_rejected_order_only_errors, test_online_order_speaks_on_submit, test_headless_playback_off, test_valid_order_speaks_despite_older_rejection, test_restart_then_order_speaks, test_restart_stops_a_playing_unit_line, test_unit_line_blocks_orders_announcer_does_not, test_credit_blocked_presses]

func _unit(id: int, kind: String, owner: int) -> Dictionary:
	return {"id": id, "owner": owner, "kind": kind, "position": [float(id), 1.0], "combat": {"tier": 0}}

func _director(seed_value: int = 1) -> Director:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var director := Director.new(1, rng)
	var units: Array = [_unit(1, "usa_builder", 1), _unit(2, "usa_rifle_infantry", 1), _unit(3, "usa_tank", 1), _unit(4, "china_tank", 2), _unit(5, "frc_light_vehicle", 1)]
	director.update({"units": ViewRows.from_units(units), "buildings": [], "match": {"status": "ongoing"}})
	return director

func _order(type: String, ids: Array) -> Dictionary:
	return {"type": type, "entity_ids": ids}

func test_order_roles_cover_every_unit(runner) -> bool:
	var found: Array = Registry.units()
	var expected: Array = EXPECTED_ROLES.keys()
	found.sort()
	expected.sort()
	runner.check(found == expected, "OV1 every unit kind has a role row, got %s" % [found])
	for kind: String in EXPECTED_ROLES:
		runner.check(UnitVoice.role(kind) == EXPECTED_ROLES[kind], "OV1 %s speaks as %s, got %s" % [kind, EXPECTED_ROLES[kind], UnitVoice.role(kind)])
	return true

func test_order_line_per_command(runner) -> bool:
	var expected := {"move": "move", "enter": "move", "unload": "move", "attack": "attack", "attack_move": "attack", "gather": "work", "build": "work", "resume_build": "work"}
	runner.check(UnitVoice.ORDER_LINE == expected, "OV2 order lines are %s" % [UnitVoice.ORDER_LINE])
	var covered: Array = UnitVoice.ORDER_LINE.keys() + SILENT
	var types: Array = FocusCards.COMMAND_TYPES.duplicate()
	covered.sort()
	types.sort()
	runner.check(covered == types, "OV2 every command type is voiced or silent, got %s" % [covered])
	var director = _director()
	for type: String in SILENT:
		runner.check(director.order_voice(_order(type, [2]), false) == "", "OV2 %s stays silent" % type)
	return true

func test_first_unit_with_a_line_speaks(runner) -> bool:
	var director = _director()
	var spoken := [
		[_order("attack", [1, 2, 3]), "infantry_attack_"], [_order("gather", [2, 1]), "worker_work_"],
		[_order("move", [3, 1]), "vehicle_move_"], [_order("enter", [2]), "infantry_move_"],
		[{"type": "build", "builder_id": 1}, "worker_work_"], [{"type": "resume_build", "builder_id": 1}, "worker_work_"],
		[{"type": "unload", "target_id": 5}, "vehicle_move_"],
	]
	for row: Array in spoken:
		var voice: String = director.order_voice(row[0], false)
		runner.check(voice.begins_with(PREFIX + row[1]), "OV3 %s gives %s, got '%s'" % [row[0].type, row[1], voice])
	var silent := [_order("attack", [1]), _order("move", [4]), _order("move", [99]), {"type": "unload", "target_id": 99}]
	for payload: Dictionary in silent:
		runner.check(director.order_voice(payload, false) == "", "OV3 %s %s stays silent" % [payload.type, payload])
	return true

func test_order_voice_skips_while_busy(runner) -> bool:
	var busy = _director()
	runner.check(busy.order_voice(_order("move", [2]), true) == "", "OV4 busy order is skipped")
	var fresh = _director()
	runner.check(busy.order_voice(_order("move", [2]), false) != "", "OV4 order after a skip speaks")
	fresh.order_voice(_order("move", [2]), false)
	runner.check(_twenty(busy) == _twenty(fresh), "OV4 a skipped order spent a random number")
	return true

func _twenty(director) -> Array:
	var paths: Array = []
	for i in 20: paths.append(director.order_voice(_order("move", [2]), false))
	return paths

func test_order_variant_is_presentation_random(runner) -> bool:
	var first: Array = _twenty(_director())
	var allowed := [PREFIX + "infantry_move_1.wav", PREFIX + "infantry_move_2.wav"]
	for path: String in first: runner.check(path in allowed, "OV5 variant path %s is one of the two" % path)
	runner.check(allowed[0] in first and allowed[1] in first, "OV5 both variants occur in 20 calls")
	runner.check(first == _twenty(_director()), "OV5 same seed gives the same variants")
	return true

func _scene(runner):
	var skirmish = SkirmishScene.instantiate()
	runner.root.add_child(skirmish)
	skirmish.set_process(false)
	skirmish.set_physics_process(false)
	await runner.process_frame
	await runner.process_frame
	return skirmish

func _unit_line(main) -> String:
	var player = main._sound.get("_unit_voice")
	var stream: AudioStream = null if player == null else player.stream
	return "" if stream == null else stream.resource_path.get_file().get_basename()

func _cues(main) -> Array:
	return main._sound.last_requests().map(func(request: Dictionary) -> String: return request.cue)

func _builder(main, owner: int) -> int:
	var rows = main.driver.pump.live().view_state().units
	for i in rows.size():
		if rows.owner[i] == owner and rows.kinds[rows.kind[i]].ends_with("_builder"): return rows.id[i]
	return -1

func _own_center_origin(main) -> Array:
	var center: Dictionary = main.driver.pump.live().snapshot().buildings.filter(func(building: Dictionary) -> bool: return building.owner == 1 and building.kind.ends_with("command_center"))[0]
	return [center.origin[0], center.origin[1]]

func _move(main, unit: int) -> Dictionary:
	var at: Dictionary = main.driver.pump.live().snapshot().entities.filter(func(entity: Dictionary) -> bool: return entity.id == unit)[0]
	return {"type": "move", "entity_ids": [unit], "target": [at.position[0] + 6.0, at.position[1]]}

func test_order_lines_exist(runner) -> bool:
	var checked := 0
	for role: String in UnitVoice.LINES:
		for line: String in UnitVoice.LINES[role]:
			for n in range(1, UnitVoice.VARIANTS + 1):
				checked += 1
				runner.check(ResourceLoader.exists(UnitVoice.path(role, line, n)), "OV6 %s exists" % UnitVoice.path(role, line, n))
	runner.check(checked == 12, "OV6 twelve lines checked, got %d" % checked)
	return true

func test_offline_order_speaks(runner) -> bool:
	var skirmish = await _scene(runner)
	var tick: int = skirmish.driver.pump.live().tick()
	var builder: int = _builder(skirmish, 1)
	skirmish._submit(_move(skirmish, builder))
	runner.check(_unit_line(skirmish).begins_with("worker_move_"), "OV7 builder move says worker_move_, got '%s'" % _unit_line(skirmish))
	var unit_voice = skirmish._sound.get("_unit_voice")
	runner.check(unit_voice != null and unit_voice.bus == &"Voice" and unit_voice != skirmish._sound._voice, "OV7 unit voice is its own player on the Voice bus")
	runner.check(skirmish.driver.pump.live().tick() == tick, "OV7 the order left the tick alone, got %d" % (skirmish.driver.pump.live().tick() - tick))
	skirmish.free()
	return true

func test_offline_rejected_order_only_errors(runner) -> bool:
	var skirmish = await _scene(runner)
	var builder: int = _builder(skirmish, 1)
	var hq: Dictionary = skirmish.driver.pump.live().snapshot().buildings.filter(func(building: Dictionary) -> bool: return building.owner == 2 and building.kind.ends_with("command_center"))[0]
	skirmish._submit({"type": "attack", "entity_ids": [builder], "target_id": hq.id})
	runner.check(_unit_line(skirmish) == "", "OV8 a worker has no attack line, got '%s'" % _unit_line(skirmish))
	BaseScene.tick(skirmish)
	runner.check(skirmish.hud.refusal == "Attack requires armed units", "OV8 fixture: builder attack fails, got '%s'" % skirmish.hud.refusal)
	runner.check(_cues(skirmish).has("error"), "OV8 rejected order beeps one step later, got %s" % [_cues(skirmish)])
	skirmish._submit({"type": "build", "builder_id": builder, "building_kind": "usa_barracks", "origin": _own_center_origin(skirmish)})
	runner.check(_unit_line(skirmish).begins_with("worker_work_"), "OV8 a build speaks at submit, before its answer, got '%s'" % _unit_line(skirmish))
	BaseScene.tick(skirmish)
	runner.check(not skirmish.hud.refusal.is_empty() and _cues(skirmish).has("error"), "OV8 fixture: blocked build fails one step later, got '%s' %s" % [skirmish.hud.refusal, _cues(skirmish)])
	runner.check(_unit_line(skirmish).begins_with("worker_work_"), "OV8 the build line stays after the beep, got '%s'" % _unit_line(skirmish))
	skirmish.free()
	return true

func test_online_order_speaks_on_submit(runner) -> bool:
	var suite = OnlineTests.new()
	var online: Dictionary = await suite._online(runner, 1)
	var main = online.main
	suite._peer_packets(online.transport, 2, 4, 12)
	suite._run(main, 8)
	var builder: int = _builder(main, 1)
	runner.check(builder != -1, "OV9 fixture: seat 1 owns a builder")
	var tick: int = main.driver.pump.live().tick()
	main._submit(_move(main, builder))
	runner.check(_unit_line(main).begins_with("worker_move_"), "OV9 online order speaks at once, got '%s'" % _unit_line(main))
	online.lockstep._rejections.append({"tick": tick, "sequence": 0, "error": "No units left"})
	suite._run(main, 1)
	runner.check(_cues(main).has("error") and _unit_line(main).begins_with("worker_move_"), "OV9 later rejection beeps, line stays, got %s '%s'" % [_cues(main), _unit_line(main)])
	main.free()
	return true

func test_headless_playback_off(runner) -> bool:
	var skirmish = await _scene(runner)
	skirmish._submit(_move(skirmish, _builder(skirmish, 1)))
	var unit_voice = skirmish._sound.get("_unit_voice")
	runner.check(unit_voice != null and unit_voice.stream != null and not unit_voice.playing, "OV10 headless order loads the line without playing it")
	skirmish.free()
	return true

func test_valid_order_speaks_despite_older_rejection(runner) -> bool:
	var skirmish = await _scene(runner)
	var none: Array[Dictionary] = []
	var older: Array[Dictionary] = [{"tick": skirmish.driver.pump.live().tick(), "player": 1, "sequence": 99, "ok": false, "error": "No units left"}]
	skirmish._sound.collect_step(skirmish.driver.pump.live().tick(), none, older)
	skirmish.stepped_results.append_array(older)
	skirmish._submit(_move(skirmish, _builder(skirmish, 1)))
	runner.check(_unit_line(skirmish).begins_with("worker_move_"), "OV11 valid order speaks over an older rejection, got '%s'" % _unit_line(skirmish))
	skirmish._refresh()
	runner.check(_cues(skirmish).has("error"), "OV11 the older rejection still beeps, got %s" % [_cues(skirmish)])
	skirmish.free()
	return true

func test_restart_then_order_speaks(runner) -> bool:
	var skirmish = await _scene(runner)
	skirmish._restart()
	skirmish._submit(_move(skirmish, _builder(skirmish, 1)))
	runner.check(_unit_line(skirmish).begins_with("worker_move_"), "OV12 first order after restart speaks, got '%s'" % _unit_line(skirmish))
	skirmish.free()
	return true

func test_restart_stops_a_playing_unit_line(runner) -> bool:
	var skirmish = await _scene(runner)
	var unit_voice: AudioStreamPlayer = skirmish._sound._unit_voice
	unit_voice.stream = load(UnitVoice.path("infantry", "move", 1))
	unit_voice.play()
	runner.check(unit_voice.playing, "OV12 fixture: the unit line plays")
	skirmish._restart()
	runner.check(not unit_voice.playing, "OV12 Restart stops a playing unit line")
	skirmish._submit(_move(skirmish, _builder(skirmish, 1)))
	runner.check(_unit_line(skirmish).begins_with("worker_move_"), "OV12 first order after a mid-line Restart speaks, got '%s'" % _unit_line(skirmish))
	unit_voice.stop()
	skirmish.free()
	return true

func test_unit_line_blocks_orders_announcer_does_not(runner) -> bool:
	var skirmish = await _scene(runner)
	var unit_voice: AudioStreamPlayer = skirmish._sound._unit_voice
	var infantry_move: String = UnitVoice.path("infantry", "move", 1)
	unit_voice.stream = load(infantry_move)
	unit_voice.play()
	runner.check(unit_voice.playing, "OV13 fixture: the unit line plays")
	skirmish._submit(_move(skirmish, _builder(skirmish, 1)))
	runner.check(unit_voice.stream.resource_path == infantry_move, "OV13 an order during a unit line is skipped, got '%s'" % _unit_line(skirmish))
	unit_voice.stop()
	var announcer: AudioStreamPlayer = skirmish._sound._voice
	announcer.stream = load(infantry_move)
	announcer.play()
	runner.check(announcer.playing, "OV13 fixture: the announcer plays")
	skirmish._submit(_move(skirmish, _builder(skirmish, 1)))
	runner.check(_unit_line(skirmish).begins_with("worker_move_"), "OV13 a playing announcer does not block a unit line, got '%s'" % _unit_line(skirmish))
	announcer.stop()
	skirmish.free()
	return true

# 3-8 through the screen: credit-blocked key presses 10 ticks apart click short and show the line twice, the voice once; 901 ticks after the voice it speaks again.
func test_credit_blocked_presses(runner) -> bool:
	var skirmish = await _scene(runner)
	skirmish.driver.adopt(Fixture.make_world(0))
	skirmish._refresh()
	var builder: int = _builder(skirmish, 1)
	skirmish.orders.selected_ids.assign([builder])
	skirmish._refresh()
	var helper = BaseScene.new()
	helper.key(skirmish, HudModel.BUILD_KEY)
	var barracks: String = Registry.kind(_kind(skirmish, builder)).builds.filter(func(kind: String) -> bool: return HudModel.role(kind) == "barracks")[0]
	var line: String = "%d credits short" % Registry.kind(barracks).cost
	var view: Dictionary = skirmish.driver.current().view
	var start: int = view.tick
	var heard: Array = []
	for tick: int in [start, start + 10, start + 901]:
		skirmish.hud.clear_refusal()
		skirmish._sound._voice.stream = null
		helper.key(skirmish, HudModel.CELL_KEYS.barracks)
		var refused: String = skirmish.hud.refusal
		view.tick = tick
		skirmish._show(view)
		heard.append([refused, _cues(skirmish).count("disabled"), _voice(skirmish)])
	runner.check(skirmish.orders._placement_kind.is_empty() and skirmish.driver.queued().is_empty(), "OV14 no press arms or sends anything")
	runner.check(heard[0] == [line, 1, "insufficient_funds"] and heard[1] == [line, 1, ""], "OV14 two presses 10 ticks apart: two clicks, two lines, one voice, got %s" % [heard.slice(0, 2)])
	runner.check(heard[2] == [line, 1, "insufficient_funds"], "OV14 a press 901 ticks after the voice speaks again, got %s" % [heard[2]])
	skirmish.free()
	return true

func _kind(main, id: int) -> String:
	var rows = main.shown_state.units
	return rows.kinds[rows.kind[rows.index_of(id)]]

func _voice(main) -> String:
	var stream: AudioStream = main._sound._voice.stream
	return "" if stream == null else stream.resource_path.get_file().get_basename()
