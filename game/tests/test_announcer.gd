@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const Announcer = preload("res://scripts/presentation/announcer.gd")
const Director = preload("res://scripts/presentation/sound_director.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const SkirmishScene = preload("res://scenes/skirmish.tscn")

func cases() -> Array[Callable]:
	return [test_second_base_attack_within_30s_is_silent, test_building_lost_cooldown_30s, test_low_power_cooldown_120s, test_insufficient_funds_cooldown_30s, test_ready_lines_cooldown_5s, test_line_expires_after_5s, test_one_line_at_a_time_by_priority, test_waiting_line_not_queued_twice, test_triggers_from_snapshots, test_unit_ready_not_fired_by_spawns, test_rubble_is_not_base, test_unit_attack_is_not_base_attack, test_frc_never_low_power, test_announcer_follows_local_seat, test_match_end_lines, test_online_start_says_nothing, test_restart_starts_silent, test_restart_resets_tick_guard, test_match_end_drops_queued_lines, test_funds_line_from_results_and_rejections, test_submit_without_funds_announces, test_blocked_presses_click_each_voice_once, test_allied_base_hit_has_its_own_line, test_allied_line_cooldown, test_defences_count_holes_do_not, test_own_and_allied_hit_in_one_tick, test_last_attack_for_space, test_alert_text, test_alert_text_follows_priority, test_captions_carry_the_spoken_words, test_every_line_raises_its_caption, test_caption_gives_way_only_upward, test_hit_on_a_site_gone_from_both_views, test_ping_tone_through_announcer_cooldown]

func _starts(announcer, line: String, tick: int) -> bool:
	announcer.request(line, tick)
	return announcer.next(tick, false) == line

func test_second_base_attack_within_30s_is_silent(runner) -> bool:
	var announcer = Announcer.new()
	runner.check(_starts(announcer, "base_under_attack", 100), "AN1 first base attack starts")
	runner.check(not _starts(announcer, "base_under_attack", 999), "AN1 second base attack within 900 ticks started")
	runner.check(_starts(announcer, "base_under_attack", 1000), "AN1 base attack 900 ticks after the start is heard")
	return true

func test_building_lost_cooldown_30s(runner) -> bool:
	var announcer = Announcer.new()
	runner.check(_starts(announcer, "building_lost", 0), "AN2 first building_lost starts")
	runner.check(not _starts(announcer, "building_lost", 899), "AN2 building_lost at 899 ticks dropped")
	runner.check(_starts(announcer, "building_lost", 900), "AN2 building_lost at 900 ticks starts")
	return true

func test_low_power_cooldown_120s(runner) -> bool:
	var announcer = Announcer.new()
	runner.check(_starts(announcer, "low_power", 0), "AN3 first low_power starts")
	runner.check(not _starts(announcer, "low_power", 3599), "AN3 low_power at 3599 ticks dropped")
	runner.check(_starts(announcer, "low_power", 3600), "AN3 low_power at 3600 ticks starts")
	return true

# 3-8: the funds voice gets a 30 s cooldown so blocked presses on every key cannot repeat it.
func test_insufficient_funds_cooldown_30s(runner) -> bool:
	var announcer = Announcer.new()
	runner.check(_starts(announcer, "insufficient_funds", 0), "AN4 first insufficient_funds starts")
	runner.check(not _starts(announcer, "insufficient_funds", 899), "AN4 insufficient_funds at 899 ticks dropped")
	runner.check(_starts(announcer, "insufficient_funds", 900), "AN4 insufficient_funds at 900 ticks starts")
	return true

# F68: many factories finishing at once must not repeat the ready lines back to back.
func test_ready_lines_cooldown_5s(runner) -> bool:
	for line: String in ["unit_ready", "construction_complete"]:
		var announcer = Announcer.new()
		runner.check(_starts(announcer, line, 0), "AN4b first %s starts" % line)
		runner.check(not _starts(announcer, line, 149), "AN4b %s at 149 ticks dropped" % line)
		runner.check(_starts(announcer, line, 150), "AN4b %s at 150 ticks starts" % line)
	return true

func test_line_expires_after_5s(runner) -> bool:
	var announcer = Announcer.new()
	announcer.request("unit_ready", 0)
	runner.check(announcer.next(151, false) == "", "AN5 line requested at tick 0 expired at tick 151")
	announcer.request("unit_ready", 0)
	runner.check(announcer.next(150, false) == "unit_ready", "AN5 line still starts at tick 150")
	return true

func test_one_line_at_a_time_by_priority(runner) -> bool:
	var announcer = Announcer.new()
	for line in ["low_power", "insufficient_funds", "base_under_attack", "building_lost"]: announcer.request(line, 10)
	runner.check(announcer.next(10, true) == "", "AN6 nothing starts while busy")
	var order: Array = []
	for i in 4: order.append(announcer.next(10, false))
	runner.check(order == ["building_lost", "base_under_attack", "insufficient_funds", "low_power"], "AN6 order was %s" % [order])
	return true

func test_waiting_line_not_queued_twice(runner) -> bool:
	var announcer = Announcer.new()
	announcer.request("unit_ready", 0)
	announcer.request("unit_ready", 5)
	runner.check(announcer.next(5, false) == "unit_ready" and announcer.next(5, false) == "", "AN7 a waiting line is queued once")
	return true

func _unit(id: int, kind: String, owner: int) -> Dictionary:
	return {"id": id, "owner": owner, "kind": kind, "position": [5.0, 5.0], "combat": {"tier": 0}}

func _building(id: int, kind: String, owner: int, extra: Dictionary = {}) -> Dictionary:
	var row := {"id": id, "owner": owner, "kind": kind, "origin": [3.0, 3.0], "completed": true, "queue": []}
	row.merge(extra, true)
	return row

func _state(tick: int, entities: Array, buildings: Array, extra: Dictionary = {}) -> Dictionary:
	var row := {"tick": tick, "units": ViewRows.from_units(entities), "buildings": buildings, "players": [_player(1, 1), _player(2, 2)], "match": {"status": "ongoing", "winner": null}}
	row.merge(extra, true)
	return row

func _player(id: int, team: int, supply: int = 0, demand: int = 0) -> Dictionary:
	return {"id": id, "team": team, "power_supply": supply, "power_demand": demand}

func _typed(items: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	for item: Dictionary in items: typed.append(item)
	return typed

func _director(state: Dictionary, local: int = 1):
	var director = Director.new(local)
	director.update(state)
	return director

func _lines(director, tick: int) -> Array:
	var lines: Array = []
	for i in 12:
		var line: String = director.announcer.next(tick, false)
		if line.is_empty(): break
		lines.append(line)
	return lines

func _step(director, tick: int, events: Array, results: Array = []) -> void:
	director.collect_step(tick, _typed(events), _typed(results))

# A shell that lands on its target; the alert waits for it, not for the launch (P27).
func _hit(tick: int, attacker: int, target: int) -> Dictionary:
	return {"type": "impact", "tick": tick, "attacker_id": attacker, "target_id": target, "point": [0.0, 0.0], "victims": [{"id": target, "damage": 1}], "target_there": true}

func test_triggers_from_snapshots(runner) -> bool:
	var site := _building(7, "usa_barracks", 1, {"completed": false})
	var director = _director(_state(1, [], [site]))
	director.update(_state(2, [], [_building(7, "usa_barracks", 1)]))
	runner.check(_lines(director, 2) == ["construction_complete"], "AN8 completing own building gives construction_complete")
	var producer := _building(8, "usa_barracks", 1, {"queue": [{"id": 1, "kind": "usa_rifle_infantry", "work": 0}]})
	director = _director(_state(1, [], [producer]))
	director.update(_state(2, [_unit(30, "usa_rifle_infantry", 1)], [_building(8, "usa_barracks", 1)]))
	runner.check(_lines(director, 2) == ["unit_ready"], "AN8 finished queue head gives unit_ready")
	director = _director(_state(1, [], []))
	director.update(_state(2, [], [], {"players": [_player(1, 1, 1, 3), _player(2, 2)]}))
	runner.check(_lines(director, 2) == ["low_power"], "AN8 power demand over supply says low_power")
	director.update(_state(4000, [], [], {"players": [_player(1, 1, 1, 4), _player(2, 2)]}))
	runner.check(_lines(director, 4000).is_empty(), "AN8 staying in low power past the cooldown says nothing new")
	var swapped := [_player(1, 2), _player(2, 1)]
	director = _director(_state(1, [], [], {"players": swapped}))
	director.update(_state(2, [], [], {"players": swapped, "match": {"status": "won", "winner": 2}}))
	runner.check(_lines(director, 2) == ["victory"], "AN8 won with own team (2, seat 1) gives victory")
	director = _director(_state(1, [], [], {"players": swapped}))
	director.update(_state(2, [], [], {"players": swapped, "match": {"status": "won", "winner": 1}}))
	runner.check(_lines(director, 2) == ["defeat"], "AN8 won by the other team (1, seat 2) gives defeat")
	director = _director(_state(1, [], [_building(7, "usa_factory", 1)]))
	_step(director, 2, [{"type": "death", "tick": 2, "object_id": 7}])
	director.update(_state(2, [], []))
	runner.check(_lines(director, 2) == ["building_lost"], "AN8 own destroyed building gives building_lost")
	return true

func test_unit_ready_not_fired_by_spawns(runner) -> bool:
	for id in ["usa_supply_center", "usa_collector", "usa_barracks", "usa_rifle_infantry", "frc_barracks", "frc_rocket_infantry", "frc_defence", "frc_hole_1", "frc_builder"]:
		runner.check(not Registry.kind(id).is_empty(), "AN9 fixture kind %s exists" % id)
	var rifles := [{"id": 1, "kind": "usa_rifle_infantry", "work": 0}]
	var barracks := _building(8, "usa_barracks", 1, {"queue": rifles})
	var supply := _building(4, "usa_supply_center", 1, {"completed": false})
	var director = _director(_state(1, [], [supply, barracks]))
	director.update(_state(2, [_unit(31, "usa_collector", 1)], [_building(4, "usa_supply_center", 1), barracks]))
	runner.check(_lines(director, 2) == ["construction_complete"], "AN9 supply center and its collector give construction_complete only")
	var frc_barracks := _building(9, "frc_barracks", 1, {"queue": [{"id": 2, "kind": "frc_rocket_infantry", "work": 0}]})
	var hub := _building(5, "frc_defence", 1)
	director = _director(_state(1, [], [frc_barracks, hub]))
	director.update(_state(2, [_unit(32, "frc_rocket_infantry", 1), _unit(33, "frc_rocket_infantry", 1)], [frc_barracks, hub]))
	runner.check(_lines(director, 2).is_empty(), "AN9 tunnel hub spawns of the queued kind give no unit_ready")
	var hole := _building(6, "frc_hole_1", 1, {"rebuild": {}})
	var hq := _building(10, "frc_command_center", 1, {"queue": [{"id": 3, "kind": "frc_builder", "work": 0}]})
	director = _director(_state(1, [], [hole, hq]))
	director.update(_state(2, [_unit(34, "frc_builder", 1)], [hole, hq]))
	runner.check(_lines(director, 2).is_empty(), "AN9 hole worker of the queued kind gives no unit_ready")
	director = _director(_state(1, [], [barracks]))
	director.update(_state(2, [], [_building(8, "usa_barracks", 1)]))
	runner.check(_lines(director, 2).is_empty(), "AN9 cancelled queue entry gives no unit_ready")
	return true

func test_rubble_is_not_base(runner) -> bool:
	var hole := _building(5, "frc_hole_2", 1, {"rebuild": {}})
	var site := _building(6, "frc_barracks", 1, {"completed": false, "hole_id": 5})
	var director = _director(_state(1, [_unit(9, "usa_tank", 2)], [hole]))
	_step(director, 2, [_hit(2, 9, 5), {"type": "death", "tick": 2, "object_id": 5}])
	director.update(_state(2, [_unit(9, "usa_tank", 2)], []))
	runner.check(_lines(director, 2).is_empty(), "AN10 shot at and death of an own hole say nothing")
	director = _director(_state(1, [_unit(9, "usa_tank", 2)], [site]))
	_step(director, 2, [_hit(2, 9, 6)])
	director.update(_state(2, [_unit(9, "usa_tank", 2)], [site]))
	runner.check(_lines(director, 2) == ["base_under_attack"], "AN10 shot at an own construction site gives base_under_attack")
	return true

func test_unit_attack_is_not_base_attack(runner) -> bool:
	var state := _state(1, [_unit(1, "usa_tank", 1), _unit(9, "usa_tank", 2)], [])
	var director = _director(state)
	_step(director, 2, [_hit(2, 9, 1)])
	director.update(state)
	runner.check(_lines(director, 2).is_empty(), "AN11 a shot at an own unit says nothing")
	return true

func test_frc_never_low_power(runner) -> bool:
	for kind in Registry.buildings():
		if kind.begins_with("frc_"): runner.check(Definitions.building(kind).power >= 0, "AN12 %s draws no power" % kind)
	var director = _director(_state(1, [], []))
	director.update(_state(2, [], [], {"players": [_player(1, 1, 0, 0), _player(2, 2)]}))
	runner.check(_lines(director, 2).is_empty(), "AN12 zero demand says no low_power")
	return true

func test_announcer_follows_local_seat(runner) -> bool:
	var players := [_player(1, 1), _player(2, 2), _player(3, 2)]
	var state := _state(1, [], [_building(7, "usa_factory", 2), _building(8, "usa_factory", 3)], {"players": players})
	var director = _director(state, 3)
	_step(director, 2, [{"type": "death", "tick": 2, "object_id": 7}])
	director.update(_state(2, [], [_building(8, "usa_factory", 3)], {"players": players}))
	runner.check(_lines(director, 2).is_empty(), "AN13 an ally's lost building says nothing")
	_step(director, 3, [{"type": "death", "tick": 3, "object_id": 8}])
	director.update(_state(3, [], [], {"players": players}))
	runner.check(_lines(director, 3) == ["building_lost"], "AN13 own lost building gives building_lost")
	director.update(_state(4, [], [], {"players": players, "match": {"status": "won", "winner": 2}}))
	runner.check(_lines(director, 4) == ["victory"], "AN13 win by team 2 gives victory to seat 3 (id differs from team)")
	return true

func test_match_end_lines(runner) -> bool:
	var director = _director(_state(1, [], []))
	director.update(_state(2, [], [], {"match": {"status": "draw", "winner": null}}))
	runner.check(_lines(director, 2).is_empty(), "AN14 draw says nothing")
	director = _director(_state(1, [], []))
	director.update(_state(2, [], []))
	runner.check(_lines(director, 2).is_empty(), "AN14 a lockstep end with status ongoing says nothing")
	return true

func test_online_start_says_nothing(runner) -> bool:
	var setup := {"match": {"status": "setup", "winner": null}}
	var director = _director(_state(1, [], [_building(1, "usa_command_center", 1, {"completed": false})], setup))
	var requests: Array[Dictionary] = director.update(_state(2, [_unit(2, "usa_builder", 1)], [_building(1, "usa_command_center", 1), _building(9, "usa_barracks", 1)], {"players": [_player(1, 1, 1, 3), _player(2, 2)]}))
	runner.check(_lines(director, 2).is_empty(), "AN15 setup to ongoing with a builder, an HQ and low power says nothing")
	runner.check(requests.is_empty(), "AN15 setup to ongoing requests no sound, got %s" % [requests])
	return true

func _scene(runner):
	var skirmish = SkirmishScene.instantiate()
	runner.root.add_child(skirmish)
	skirmish.set_process(false)
	skirmish.set_physics_process(false)
	await runner.process_frame
	await runner.process_frame
	return skirmish

func _voice_line(skirmish) -> String:
	var stream: AudioStream = skirmish._sound._voice.stream
	return "" if stream == null else stream.resource_path.get_file().get_basename()

func _cues(skirmish) -> Array:
	return skirmish._sound.last_requests().map(func(request: Dictionary) -> String: return request.cue)

func test_restart_starts_silent(runner) -> bool:
	var state := _state(1, [], [])
	var director = _director(state)
	director.announcer.request("unit_ready", 1)
	director.reset()
	director.update(state)
	runner.check(_lines(director, 2).is_empty(), "AN16 reset drops queued lines")
	var skirmish = await _scene(runner)
	skirmish._sound.director.announcer.request("unit_ready", 0)
	skirmish._restart()
	skirmish._refresh()
	runner.check(not _cues(skirmish).has("placement"), "AN16 restart plus refresh requested %s" % [_cues(skirmish)])
	runner.check(_voice_line(skirmish).is_empty(), "AN16 restart dropped the queued unit_ready, voice was %s" % _voice_line(skirmish))
	skirmish.free()
	return true

func test_restart_resets_tick_guard(runner) -> bool:
	var skirmish = await _scene(runner)
	for i in 5: BaseScene.tick(skirmish)
	skirmish._refresh()
	skirmish._restart()
	for i in 2:
		BaseScene.tick(skirmish)
		skirmish._refresh()
	var consumed: Array = skirmish._sound.director.consumed_ticks()
	runner.check(not consumed.is_empty() and consumed.back() == 2, "AN17 early ticks of a restarted match are consumed, got %s" % [consumed])
	skirmish.free()
	return true

func test_match_end_drops_queued_lines(runner) -> bool:
	var director = _director(_state(1, [], [_building(7, "usa_factory", 1)]))
	_step(director, 2, [{"type": "death", "tick": 2, "object_id": 7}])
	director.update(_state(2, [], [], {"match": {"status": "won", "winner": 2}}))
	var lines: Array = _lines(director, 2)
	runner.check(lines == ["defeat"], "AN18 nothing queued plays after defeat, got %s" % [lines])
	runner.check(director.take_alert().is_empty(), "AN18 the last building's caption does not show over the result card")
	director = _director(_state(1, [], [_building(7, "usa_factory", 1)]))
	_step(director, 2, [{"type": "death", "tick": 2, "object_id": 7}])
	director.update(_state(2, [], [], {"match": {"status": "draw", "winner": null}}))
	runner.check(director.take_alert().is_empty(), "AN18 the last building's caption does not show over the draw card")
	director = _director(_state(1, [], []))
	director.rejected("funds")
	director.update(_state(2, [], [], {"match": {"status": "won", "winner": 2}}))
	runner.check(director.take_alert().is_empty(), "AN18 a funds refusal in the final frame shows no caption over the result card")
	return true

func test_funds_line_from_results_and_rejections(runner) -> bool:
	var failed := {"tick": 2, "player": 1, "sequence": 0, "ok": false, "error": "Insufficient credits"}
	var director = _director(_state(1, [], []))
	_step(director, 2, [], [failed])
	var requests: Array[Dictionary] = director.update(_state(2, [], []))
	var lines: Array = _lines(director, 2)
	runner.check(lines == ["insufficient_funds"] and requests.is_empty(), "AN19 own failed funds result gives the line and no beep, got %s %s" % [requests, lines])
	director = _director(_state(1, [], []))
	_step(director, 2, [], [failed.merged({"player": 2}, true)])
	director.update(_state(2, [], []))
	runner.check(_lines(director, 2).is_empty(), "AN19 another seat's funds result says nothing")
	director = _director(_state(1, [], []))
	director.rejected("funds")
	requests = director.update(_state(2, [], []))
	lines = _lines(director, 2)
	runner.check(lines == ["insufficient_funds"] and requests.is_empty(), "AN19 local funds rejection gives the line and no beep, got %s %s" % [requests, lines])
	return true

# 3-8: every credit-blocked press clicks short; the voice keeps its cooldown, counted from its start.
func test_blocked_presses_click_each_voice_once(runner) -> bool:
	var director = _director(_state(1, [], []))
	var heard: Array = []
	for tick: int in [10, 20, 909, 911]:
		director.rejected("disabled")
		var requests: Array[Dictionary] = director.update(_state(tick, [], []))
		heard.append([requests.map(func(request: Dictionary) -> String: return request.cue), _lines(director, tick)])
	runner.check(heard[0] == [["disabled"], ["insufficient_funds"]] and heard[1] == [["disabled"], []], "AN21 two presses 10 ticks apart: two clicks, one voice, got %s" % [heard.slice(0, 2)])
	runner.check(heard[2] == [["disabled"], []] and heard[3] == [["disabled"], ["insufficient_funds"]], "AN21 a press 901 ticks after the voice speaks again, one before it does not, got %s" % [heard.slice(2)])
	return true

func test_submit_without_funds_announces(runner) -> bool:
	var skirmish = await _scene(runner)
	skirmish.driver.pump.live()._players[1].credits = 0
	var hq: Dictionary = skirmish.driver.pump.live().snapshot().buildings.filter(func(building: Dictionary) -> bool: return building.owner == 1 and building.kind.ends_with("command_center"))[0]
	skirmish._submit({"type": "produce", "building_id": hq.id, "unit_kind": Registry.kind(hq.kind).produces[0]})
	BaseScene.tick(skirmish)
	runner.check(skirmish.hud.refusal == "Insufficient credits", "AN20 fixture: produce without credits fails with funds, got '%s'" % skirmish.hud.refusal)
	skirmish._refresh()
	runner.check(_voice_line(skirmish) == "insufficient_funds" and not _cues(skirmish).has("error"), "AN20 funds rejection says the line, voice %s cues %s" % [_voice_line(skirmish), _cues(skirmish)])
	skirmish.free()
	return true

const ALLY_PLAYERS := [{"id": 1, "team": 1, "power_supply": 0, "power_demand": 0}, {"id": 2, "team": 2, "power_supply": 0, "power_demand": 0}, {"id": 3, "team": 1, "power_supply": 0, "power_demand": 0}]

func _allied_state(tick: int, buildings: Array) -> Dictionary:
	return _state(tick, [_unit(9, "usa_tank", 2), _unit(10, "usa_tank", 1)], buildings, {"players": ALLY_PLAYERS})

func _own_and_ally() -> Array:
	return [_building(7, "usa_barracks", 1, {"origin": [10.0, 10.0]}), _building(8, "usa_barracks", 3, {"origin": [20.0, 20.0]}), _building(6, "usa_barracks", 2, {"origin": [30.0, 30.0]})]

func _hit_line(director, tick: int, target: int, buildings: Array = []) -> Array:
	_step(director, tick, [_hit(tick, 9, target)])
	director.update(_allied_state(tick, buildings if not buildings.is_empty() else _own_and_ally()))
	return _lines(director, tick)

func test_allied_base_hit_has_its_own_line(runner) -> bool:
	var director = _director(_allied_state(1, _own_and_ally()))
	runner.check(_hit_line(director, 2, 8) == ["allied_base_under_attack"], "AL1 a shot at an ally's building gives the allied line")
	runner.check(_hit_line(director, 3, 7) == ["base_under_attack"], "AL1 a shot at an own building keeps the old line")
	runner.check(_hit_line(_director(_allied_state(1, _own_and_ally())), 4, 6).is_empty(), "AL1 a shot at an enemy building says nothing, on a fresh director")
	runner.check(_hit_line(_director(_allied_state(1, _own_and_ally())), 5, 10).is_empty(), "AL1 a shot at an own unit says nothing, on a fresh director")
	for line: String in Announcer.PRIORITY: runner.check(load(Announcer.path(line)) is AudioStream, "AL1 %s has its wav" % line)
	runner.check(Announcer.PRIORITY.allied_base_under_attack == 6 and Announcer.COOLDOWN_TICKS.allied_base_under_attack == 900, "AL1 priority 6, cooldown 900 (Eva.ini)")
	return true

func test_allied_line_cooldown(runner) -> bool:
	var director = _director(_allied_state(1, _own_and_ally()))
	runner.check(_hit_line(director, 100, 8) == ["allied_base_under_attack"], "AL2 first allied hit is heard")
	runner.check(_hit_line(director, 999, 8).is_empty(), "AL2 an allied hit 899 ticks later is silent")
	runner.check(_hit_line(director, 1000, 8) == ["allied_base_under_attack"], "AL2 an allied hit 900 ticks later is heard")
	runner.check(_hit_line(director, 1001, 7) == ["base_under_attack"], "AL2 the own line has its own cooldown")
	return true

func test_defences_count_holes_do_not(runner) -> bool:
	var own_defence := _building(5, "frc_defence", 1)
	var ally_defence := _building(4, "frc_defence", 3)
	var ally_hole := _building(3, "frc_hole_1", 3, {"rebuild": {}})
	var buildings := [own_defence, ally_defence, ally_hole]
	var director = _director(_allied_state(1, buildings))
	runner.check(_hit_line(director, 2, 5, buildings) == ["base_under_attack"], "AL3 an own defence is a base (not counts_for_victory)")
	runner.check(_hit_line(director, 3, 4, buildings) == ["allied_base_under_attack"], "AL3 an allied defence is a base")
	var before: Variant = director.last_attack()
	director.take_alert()
	_step(director, 4, [_hit(4, 9, 3)])
	director.update(_allied_state(4, buildings))
	runner.check(_lines(director, 4).is_empty() and director.take_alert().is_empty() and director.last_attack() == before, "AL3 an allied rebuild hole says nothing and Space ignores it")
	return true

func test_own_and_allied_hit_in_one_tick(runner) -> bool:
	var director = _director(_allied_state(1, _own_and_ally()))
	_step(director, 2, [_hit(2, 9, 8), _hit(2, 9, 7)])
	director.update(_allied_state(2, _own_and_ally()))
	runner.check(_lines(director, 2) == ["base_under_attack", "allied_base_under_attack"], "AL4 own (7) is heard before allied (6)")
	return true

func test_last_attack_for_space(runner) -> bool:
	var director = _director(_allied_state(1, _own_and_ally()))
	runner.check(director.last_attack() == null, "AL5 nothing before the first event")
	_hit_line(director, 10, 8)
	runner.check(director.last_attack() == Vector2(21.0, 21.0), "AL5 an allied hit is the target when no own hit is known, got %s" % [director.last_attack()])
	_hit_line(director, 20, 7)
	_hit_line(director, 30, 8)
	runner.check(director.last_attack() == Vector2(11.0, 11.0), "AL5 an own hit younger than the voice cooldown beats a newer allied one, got %s" % [director.last_attack()])
	director.update(_allied_state(920, _own_and_ally()))
	runner.check(director.last_attack() == Vector2(21.0, 21.0), "AL5 once the own hit is 900 ticks old the newest wins, got %s" % [director.last_attack()])
	director.update(_allied_state(100000, []))
	runner.check(director.last_attack() == Vector2(21.0, 21.0), "AL5 any age, and the target may be dead, got %s" % [director.last_attack()])
	_hit_line(director, 100001, 7, [])
	runner.check(director.last_attack() == Vector2(11.0, 11.0), "AL5 a later own hit wins again, got %s" % [director.last_attack()])
	_step(director, 100002, [_hit(100002, 9, 8), _hit(100002, 9, 7)])
	director.update(_allied_state(100002, _own_and_ally()))
	runner.check(director.last_attack() == Vector2(11.0, 11.0), "AL5 both hit in one tick: own")
	director.reset()
	runner.check(director.last_attack() == null, "AL5 reset forgets the attack")
	return true

func test_alert_text(runner) -> bool:
	var director = _director(_allied_state(1, _own_and_ally()))
	runner.check(director.take_alert().is_empty(), "AL6 no alert before a hit")
	_hit_line(director, 2, 8)
	runner.check(director.take_alert().get("text", "") == "Allied base under attack" and director.take_alert().is_empty(), "AL6 an allied hit alerts once")
	_step(director, 3, [_hit(3, 9, 8), _hit(3, 9, 7)])
	director.update(_allied_state(3, _own_and_ally()))
	runner.check(director.take_alert().get("text", "") == "Base under attack", "AL6 own and allied in one tick show the own words")
	_step(director, 4, [_hit(4, 9, 7), _hit(4, 9, 8)])
	director.update(_allied_state(4, _own_and_ally()))
	runner.check(director.take_alert().get("text", "") == "Base under attack", "AL6 own then allied in one tick still show the own words")
	_hit_line(director, 5, 6)
	runner.check(director.take_alert().is_empty(), "AL6 an enemy building alerts nothing")
	return true

func test_alert_text_follows_priority(runner) -> bool:
	var together = _director(_allied_state(1, _own_and_ally()))
	_step(together, 2, [_hit(2, 9, 7)])
	_step(together, 3, [_hit(3, 9, 8)])
	together.update(_allied_state(3, _own_and_ally()))
	runner.check(together.take_alert().get("text", "") == "Base under attack", "AL7 own at 2, allied at 3, one refresh: the allied line (6) does not replace the own one (7)")
	var apart = _director(_allied_state(1, _own_and_ally()))
	runner.check(_hit_line(apart, 2, 7) == ["base_under_attack"] and apart.take_alert().get("text", "") == "Base under attack", "AL7 own at 2 alone: own words")
	_hit_line(apart, 3, 8)
	runner.check(apart.take_alert().get("text", "") == "Allied base under attack", "AL7 allied at 3 in the next refresh: allied words")
	var reversed = _director(_allied_state(1, _own_and_ally()))
	_step(reversed, 2, [_hit(2, 9, 8)])
	_step(reversed, 3, [_hit(3, 9, 7)])
	reversed.update(_allied_state(3, _own_and_ally()))
	runner.check(reversed.take_alert().get("text", "") == "Base under attack", "AL7 allied at 2, own at 3, one refresh: the newer own words")
	return true

# The pump copies the target's row onto the shot, so a site gone from both displayed views still counts.
func test_hit_on_a_site_gone_from_both_views(runner) -> bool:
	var site := _building(12, "usa_barracks", 1, {"origin": [10.0, 10.0], "completed": false, "hole_id": 4})
	var director = _director(_allied_state(1, []))
	var shot := _hit(2, 9, 12)
	shot.victims[0].building = site
	_step(director, 2, [shot])
	director.update(_allied_state(3, []))
	runner.check(_lines(director, 3) == ["base_under_attack"] and director.take_alert().get("text", "") == "Base under attack", "AL8 an own site hit and gone: voice and alert")
	runner.check(director.last_attack() == Vector2(11.0, 11.0), "AL8 Space goes to the site's centre, got %s" % [director.last_attack()])
	var ally := _building(13, "usa_barracks", 3, {"origin": [20.0, 20.0], "completed": false, "hole_id": 5})
	var other = _director(_allied_state(1, []))
	var allied_shot := _hit(2, 9, 13)
	allied_shot.victims[0].building = ally
	_step(other, 2, [allied_shot])
	other.update(_allied_state(3, []))
	runner.check(_lines(other, 3) == ["allied_base_under_attack"] and other.last_attack() == Vector2(21.0, 21.0), "AL8 an allied site hit and gone: allied line and centre")
	var hole := _building(14, "frc_hole_1", 1, {"rebuild": {}})
	var hole_shot := _hit(2, 9, 14)
	hole_shot.victims[0].building = hole
	var quiet = _director(_allied_state(1, []))
	_step(quiet, 2, [hole_shot])
	quiet.update(_allied_state(3, []))
	runner.check(_lines(quiet, 3).is_empty() and quiet.take_alert().is_empty() and quiet.last_attack() == null, "AL8 a rebuild hole, gone, says nothing")
	return true

func test_ping_tone_through_announcer_cooldown(runner) -> bool:
	var cooldown: int = Announcer.COOLDOWN_TICKS.get("ping", 0)
	var announcer = Announcer.new()
	runner.check(cooldown > 0, "PT1 the ping tone has a cooldown, got %d" % cooldown)
	runner.check(_starts(announcer, "ping", 100), "PT1 a team ping starts its tone")
	runner.check(not _starts(announcer, "ping", 100 + cooldown - 1), "PT1 a second ping inside the cooldown stays quiet")
	runner.check(_starts(announcer, "ping", 100 + cooldown), "PT1 a ping after the cooldown is heard")
	var both = Announcer.new()
	for line: String in ["ping", "allied_base_under_attack", "base_under_attack"]: both.request(line, 0)
	var order: Array = [both.next(0, false), both.next(1, false), both.next(2, false)]
	runner.check(order == ["base_under_attack", "allied_base_under_attack", "ping"], "PT1 the tone waits below both base alarms, got %s" % [order])
	runner.check(ResourceLoader.exists(Announcer.path("ping")), "PT1 the tone's wav ships at %s" % Announcer.path("ping"))
	return true

# The voice script: sound spike design spec section 4, Text column; the allied line in sound-spike.md (P2.3b).
const SPOKEN := {"base_under_attack": "Base under attack", "allied_base_under_attack": "Allied base under attack", "building_lost": "Structure lost", "unit_ready": "Unit ready", "construction_complete": "Construction complete", "insufficient_funds": "Not enough credits", "low_power": "Low power", "victory": "Victory", "defeat": "Defeat"}

func test_captions_carry_the_spoken_words(runner) -> bool:
	var voiced: Array = Array(ResourceLoader.list_directory("res://audio/voice")).filter(func(file: String) -> bool: return file.ends_with(".wav")).map(func(file: String) -> String: return file.get_basename())
	voiced.sort()
	var scripted: Array = SPOKEN.keys()
	scripted.sort()
	runner.check(voiced == scripted, "AC1 every voice file has a scripted line, got %s want %s" % [voiced, scripted])
	for line: String in SPOKEN:
		if line in ["victory", "defeat"]: runner.check(not Announcer.CAPTIONS.has(line), "AC1 %s has no caption: the result card shows the word" % line)
		else: runner.check(Announcer.CAPTIONS.get(line) == SPOKEN[line], "AC1 the %s caption says what the voice says, '%s', got '%s'" % [line, SPOKEN[line], Announcer.CAPTIONS.get(line)])
	runner.check(Announcer.CAPTIONS.get("ping") == "Teammate ping", "AC1 the ping tone reads Teammate ping")
	for line: String in Announcer.PRIORITY: runner.check(Announcer.CAPTIONS.has(line) or line in ["victory", "defeat"], "AC1 %s has a caption" % line)
	return true

static func _centre(kind: String, origin: Vector2) -> Vector2:
	return origin + Vector2(Registry.kind(kind).get("footprint", Vector2i.ONE)) / 2.0

func _caption_of(director) -> Array:
	var caption: Dictionary = director.take_alert()
	return [caption.get("text", ""), caption.get("spot")]

func test_every_line_raises_its_caption(runner) -> bool:
	var director = _director(_state(1, [], [_building(7, "usa_barracks", 1, {"completed": false})]))
	director.update(_state(2, [], [_building(7, "usa_barracks", 1)]))
	runner.check(_caption_of(director) == ["Construction complete · Barracks", _centre("usa_barracks", Vector2(3, 3))], "AC2 a finished building names itself and gives Space its centre")
	director = _director(_state(1, [], [_building(8, "usa_barracks", 1, {"queue": [{"id": 1, "kind": "usa_rifle_infantry", "work": 0}]})]))
	director.update(_state(2, [_unit(30, "usa_rifle_infantry", 1)], [_building(8, "usa_barracks", 1)]))
	runner.check(_caption_of(director) == ["Unit ready · Rifleman", null], "AC2 a finished unit names itself, no Space spot")
	director = _director(_state(1, [], []))
	director.update(_state(2, [], [], {"players": [_player(1, 1, 1, 3), _player(2, 2)]}))
	runner.check(_caption_of(director) == ["Low power", null], "AC2 low power, no Space spot")
	director = _director(_state(1, [], [_building(7, "usa_power_plant", 1)]))
	_step(director, 2, [{"type": "death", "tick": 2, "object_id": 7}])
	director.update(_state(2, [], []))
	runner.check(_caption_of(director) == ["Structure lost · Power Plant", _centre("usa_power_plant", Vector2(3, 3))], "AC2 a lost building names itself and keeps where it fell")
	director = _director(_state(1, [], []))
	_step(director, 2, [], [{"tick": 2, "player": 1, "sequence": 0, "ok": false, "error": Director.FUNDS_ERROR}])
	director.update(_state(2, [], []))
	runner.check(_caption_of(director) == ["Not enough credits", null], "AC2 a funds refusal, no Space spot")
	director = _director(_state(1, [], []))
	director.ping(Vector2(12, 14), 3)
	runner.check(_lines(director, 3) == ["ping"] and _caption_of(director) == ["Teammate ping", Vector2(12, 14)], "AC2 a teammate ping sounds and gives Space the spot")
	director = _director(_state(1, [], []))
	director.update(_state(2, [], [], {"match": {"status": "won", "winner": 1}}))
	runner.check(_lines(director, 2) == ["victory"] and director.take_alert().is_empty(), "AC2 victory speaks with no caption")
	return true

func test_caption_gives_way_only_upward(runner) -> bool:
	var director = _director(_allied_state(1, _own_and_ally()))
	_step(director, 2, [_hit(2, 9, 7), {"type": "death", "tick": 2, "object_id": 7}])
	director.update(_allied_state(2, _own_and_ally().slice(1)))
	runner.check(_caption_of(director)[0] == "Structure lost · Barracks", "AC3 a loss (8) replaces the attack (7) in the same refresh")
	_step(director, 3, [_hit(3, 9, 8)])
	director.update(_allied_state(3, _own_and_ally()))
	director.ping(Vector2(1, 1), 3)
	runner.check(_caption_of(director)[0] == "Allied base under attack", "AC3 an allied attack (6) holds against a ping (5) raised after it")
	var sites := [_building(7, "usa_barracks", 1, {"completed": false}), _building(5, "usa_power_plant", 1, {"completed": false, "origin": [8.0, 3.0]})]
	director = _director(_state(1, [], sites))
	director.update(_state(2, [], [_building(7, "usa_barracks", 1), _building(5, "usa_power_plant", 1, {"origin": [8.0, 3.0]})]))
	runner.check(_caption_of(director)[0] == "Construction complete · Power Plant", "AC3 two equal lines in one refresh: the later one stands")
	return true
