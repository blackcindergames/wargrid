@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const Scene = preload("res://scenes/skirmish.tscn")
const CommandRecorder = preload("res://scripts/playtest/command_recorder.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Client = preload("res://scripts/net/headless_client.gd")
const Lockstep = preload("res://scripts/net/lockstep.gd")
const Wire = preload("res://scripts/net/wire.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const SkirmishMain = preload("res://scripts/match/match_screen.gd")
const PlaytestSettings = preload("res://scripts/playtest/playtest_settings.gd")

const STEPS: int = 600
const MOVE_STEP: int = 30

class OracleClient extends Client:
	func _exit() -> void:
		pass

func cases() -> Array[Callable]:
	return [test_recorder_logs_accepted_commands, test_bot_through_recorder_keeps_memory, test_log_lines_format, test_offline_scene_replays_to_same_digest, test_replay_names_first_differing_row, test_offline_record_tick_hashes, test_restart_starts_new_record, test_oracle_factions_arg, test_old_record_replays_as_ai, test_oracle_controller_arg, test_oracle_bots_arg, test_offline_record_names_teams, test_oracle_state_rows, test_oracle_ring_log, test_ally_match_replays, test_oracle_teams_arg, test_oracle_seats_arg, test_oracle_sparse_seats_arg, test_oracle_roster_covers_every_player, test_oracle_online_teams_follow_the_roster, test_oracle_converted_ally_teams_are_accepted]

func _stop(sim, sequence: int, tick: int = 0) -> Dictionary:
	var builder: int = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.owner == 1)[0].id
	return {"type": "stop", "entity_ids": [builder], "tick": tick, "player": 1, "sequence": sequence}

func test_recorder_logs_accepted_commands(runner) -> bool:
	var sim = Skirmish.create(true, "ai", {1: "usa", 2: "china"})
	var recorder = CommandRecorder.new(sim)
	runner.check(recorder.issue_command(_stop(sim, 0)).ok, "RP1 a valid stop is accepted")
	runner.check(recorder.commands().size() == 1, "RP1 the accepted command is recorded")
	runner.check(not recorder.issue_command(_stop(sim, 0)).ok, "RP1 the same sequence is rejected")
	runner.check(recorder.commands().size() == 1, "RP1 a rejected command is not recorded")
	runner.check(is_same(recorder.simulation(), sim), "RP1 simulation() is the wrapped simulation")
	runner.check(recorder.tick() == 0 and recorder.snapshot() == sim.snapshot() and recorder.map_data() == sim.map_data(), "RP1 reads pass through")
	return true

func test_bot_through_recorder_keeps_memory(runner) -> bool:
	var sim = Skirmish.create(true, "ai", {1: "usa", 2: "china"})
	var recorder = CommandRecorder.new(sim)
	Skirmish.decide(recorder, 2, 0)
	runner.check(sim.has_meta(Skirmish.BOT_META), "RP2 the bot keeps its memory on the real simulation")
	var commands: Array[Dictionary] = recorder.commands()
	runner.check(not commands.is_empty() and commands.all(func(command: Dictionary) -> bool: return command.player == 2), "RP2 only player 2 commands are recorded, got %d" % commands.size())
	return true

func test_log_lines_format(runner) -> bool:
	var rows: Array[Dictionary] = [
		{"type": "stop", "tick": 3, "player": 1, "sequence": 0, "entity_ids": [1]},
		{"type": "stop", "tick": 3, "player": 2, "sequence": 0, "entity_ids": [3]},
		{"type": "stop", "tick": 5, "player": 1, "sequence": 1, "entity_ids": [1]}]
	var lines: PackedStringArray = Lockstep.log_lines(rows)
	runner.check(lines.size() == 2, "RP3 one line per tick, got %d" % lines.size())
	var decoded: Dictionary = Wire.decode(lines[0])
	runner.check(decoded.ok and decoded.message.seat == 0 and decoded.message.tick == 3, "RP3 first line is tick 3, seat 0")
	runner.check(decoded.ok and decoded.message.commands.size() == 2 and decoded.message.commands[0].player == 1 and decoded.message.commands[1].player == 2, "RP3 both commands in order")
	return true

func _step_main(main, steps: int, on_step: Callable = Callable()) -> void:
	for i in steps:
		if on_step.is_valid(): on_step.call(i)
		BaseScene.tick(main)

func _scene(runner, factions: Dictionary, map_id: String, seed_value: int, teams: Array[int] = []):
	SkirmishMain.factions = factions
	SkirmishMain.map_path = MatchSettings.map_path(map_id)
	SkirmishMain.match_seed = seed_value
	SkirmishMain.teams = teams
	SkirmishMain.starts = MatchSettings.starts(map_id, seed_value, teams) if not teams.is_empty() else MatchSettings.starts(map_id, seed_value)
	var main = Scene.instantiate()
	runner.root.add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	await runner.process_frame
	return main

func _send_move(i: int, main) -> void:
	if i != MOVE_STEP: return
	var builder: Dictionary = main.driver.pump.live().snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.owner == 1)[0]
	var size: Array = main.driver.pump.live().snapshot().map.size
	var target := Vector2(size[0] / 2.0, size[1] / 2.0)
	if Vector2(builder.position[0], builder.position[1]).distance_to(target) < 10.0: target = Vector2(2.5, 2.5)
	main.orders.selected_ids.assign([builder.id])
	main._submit({"type": "move", "entity_ids": [builder.id], "target": [target.x, target.y]})

func _replay(lines: PackedStringArray, args: Dictionary):
	var log_path := "user://rp-replay-%d.log" % OS.get_process_id()
	var file := FileAccess.open(log_path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	var client = OracleClient.new()
	var full := {"replay-log": log_path}
	full.merge(args)
	client._args = full
	client._replay_oracle()
	DirAccess.remove_absolute(log_path)
	return client

func test_offline_record_tick_hashes(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var main = await _scene(runner, {1: "frc", 2: "china"}, "dry_wells", 7)
	_step_main(main, 20)
	var early = main.playtest_match().get("tick_hashes", null)
	runner.check(early != null and early.is_empty(), "TH3 a match recorded before tick 30 has an empty tick_hashes list, got %s" % [early])
	_step_main(main, 75)
	var rows = main.playtest_match().get("tick_hashes", null)
	runner.check(rows != null and rows.size() == 3, "TH3 a match at tick 95 has three tick_hashes rows, got %s" % [rows])
	if rows != null and rows.size() == 3:
		var pattern := RegEx.create_from_string("^\\d+\t[0-9a-f]{16}$")
		runner.check(Array(rows).map(func(row: String) -> String: return row.get_slice("\t", 0)) == ["30", "60", "90"], "TH3 the rows are at ticks 30, 60, 90, got %s" % [rows])
		runner.check(Array(rows).all(func(row: String) -> bool: return pattern.search(row) != null), "TH3 every row is '<tick>\\t<16 hex>', got %s" % [rows])
	main.free()
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	return true

func test_offline_scene_replays_to_same_digest(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var main = await _scene(runner, {1: "frc", 2: "china"}, "dry_wells", 7)
	_step_main(main, STEPS, _send_move.bind(main))
	var record: Dictionary = main.playtest_match()
	runner.check(record.mode == "offline" and record.map == "dry_wells" and record.seed == 7, "RP4 record names mode, map and seed")
	runner.check(record.factions == ["frc", "china"] and record.seat == 1, "RP4 record names factions and seat")
	runner.check(record.get("controller") == "human", "RP4 record names the second seat's controller, got %s" % [record.get("controller")])
	runner.check(record.build == PlaytestSettings.build_id(), "RP4 record names its build, got %s" % record.get("build"))
	runner.check(record.end_tick == STEPS, "RP4 end tick is %d, got %d" % [STEPS, record.end_tick])
	runner.check(record.end_digest == StateHash.digest(main.driver.pump.live().snapshot()), "RP4 end digest is the live digest")
	var lines: PackedStringArray = record.commands
	var players: Dictionary = {}
	for line in lines:
		for command in Wire.decode(line).message.commands: players[command.player] = true
	runner.check(players.has(1) and players.has(2), "RP4 lines hold commands of both players, got %s" % str(players.keys()))
	var args := {"map": "dry_wells", "seed": "7", "factions": "frc,china", "controller": "human", "oracle-ticks": str(STEPS)}
	var client = _replay(lines, args)
	runner.check(client._sim.tick() == STEPS, "RP4 the oracle reaches tick %d" % STEPS)
	runner.check(StateHash.digest(client._sim.snapshot()) == record.end_digest, "RP4 the oracle replays to the recorded digest")
	client.free()
	var without := PackedStringArray()
	for line in lines:
		var message: Dictionary = Wire.decode(line).message
		var kept: Array = message.commands.filter(func(command: Dictionary) -> bool: return not (command.player == 1 and command.type == "move"))
		if not kept.is_empty(): without.append(Wire.encode(Wire.tick_message(0, message.tick, kept, null)))
	client = _replay(without, args)
	runner.check(StateHash.digest(client._sim.snapshot()) != record.end_digest, "RP4 a dropped command line changes the digest")
	client.free()
	main.free()
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	return true

func _ring_rows(lines: PackedStringArray, args: Dictionary) -> PackedStringArray:
	var path := "user://rp-hash-ring-%d.tsv" % OS.get_process_id()
	var client = _replay(lines, args.merged({"ring-log": path}))
	var rows: PackedStringArray = FileAccess.get_file_as_string(path).split("\n", false)
	DirAccess.remove_absolute(path)
	client.free()
	return rows

func _compare_output(recorded: PackedStringArray, ring: PackedStringArray) -> Array:
	var files: Array[String] = []
	for rows: PackedStringArray in [recorded, ring]:
		var path := ProjectSettings.globalize_path("user://rp-compare-%d-%d.tsv" % [OS.get_process_id(), files.size()])
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("".join(Array(rows).map(func(row: String) -> String: return row + "\n")))
		file.close()
		files.append(path)
	var output: Array = []
	var root := OS.get_environment("WARGRID_VECTORS").path_join("../..") if OS.has_environment("WARGRID_VECTORS") else ProjectSettings.globalize_path("res://").path_join("..")
	var script := root.path_join("tools/playtest_session.py")
	var python := OS.get_environment("PYTHON") if OS.has_environment("PYTHON") else "python3"
	var code := OS.execute(python, [script, "--compare-hashes", files[0], files[1]], output)
	for path in files: DirAccess.remove_absolute(path)
	return [code, "".join(output).strip_edges()]

func test_replay_names_first_differing_row(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var main = await _scene(runner, {1: "frc", 2: "china"}, "dry_wells", 7)
	_step_main(main, STEPS, _send_move.bind(main))
	var record: Dictionary = main.playtest_match()
	var lines: PackedStringArray = record.commands
	var args := {"map": "dry_wells", "seed": "7", "factions": "frc,china", "controller": "human", "oracle-ticks": str(STEPS)}
	var ring := _ring_rows(lines, args)
	var by_tick: Dictionary = {}
	for row in ring: by_tick[row.get_slice("\t", 0)] = row
	var recorded: PackedStringArray = record.tick_hashes
	runner.check(recorded.size() == roundi(STEPS / 30.0) and Array(recorded).all(func(row: String) -> bool: return by_tick.get(row.get_slice("\t", 0), "") == row), "RH5 every recorded row is in the replay's ring rows, got %d recorded" % recorded.size())
	var same := _compare_output(recorded, ring)
	runner.check(same == [0, ""], "RH5 the compare accepts the replay of the same commands, got %s" % [same])
	var without := PackedStringArray()
	for line in lines:
		var message: Dictionary = Wire.decode(line).message
		var kept: Array = message.commands.filter(func(command: Dictionary) -> bool: return not (command.player == 1 and command.type == "move"))
		if not kept.is_empty(): without.append(Wire.encode(Wire.tick_message(0, message.tick, kept, null)))
	var mutated := _ring_rows(without, args)
	var first := 0
	for i in mini(ring.size(), mutated.size()):
		if ring[i] != mutated[i]:
			first = i + 1
			break
	runner.check(first > MOVE_STEP, "RH5 the dropped move first changes a ring row after tick %d, got tick %d" % [MOVE_STEP, first])
	var expected := "first differing row at tick %d, last equal row at tick %d" % [ceili(first / 30.0) * 30, ceili(first / 30.0) * 30 - 30]
	var differs := _compare_output(recorded, mutated)
	runner.check(differs == [1, expected], "RH5 the compare names '%s', got %s" % [expected, differs])
	main.free()
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	return true

func test_restart_starts_new_record(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var main = await _scene(runner, {1: "usa", 2: "china"}, "dry_wells", 3)
	_step_main(main, 30, _send_move.bind(main))
	runner.check(main.playtest_match().end_tick == 30, "RP5 30 steps recorded before the restart")
	main._restart()
	var record: Dictionary = main.playtest_match()
	runner.check(record.commands.is_empty() and record.end_tick == 0, "RP5 a restart starts an empty record at tick 0")
	main.free()
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	return true

func test_oracle_factions_arg(runner) -> bool:
	var client = _replay(PackedStringArray(), {"factions": "frc,china", "oracle-ticks": "1"})
	var state: Dictionary = client._sim.snapshot()
	runner.check(state.match.status == "ongoing", "RP6 --factions starts the match, got %s" % state.match.status)
	runner.check(state.players.map(func(player: Dictionary) -> String: return player.faction) == ["frc", "china"], "RP6 --factions sets both factions")
	client.free()
	client = _replay(PackedStringArray(), {"oracle-ticks": "1"})
	runner.check(client._sim.snapshot().match.status != "ongoing", "RP6 without --factions the match waits for faction choices")
	client.free()
	client = OracleClient.new()
	client._args = {"factions": "frc,nope"}
	runner.check(client._faction_error() != "", "RP6 an unknown --factions entry is refused")
	client._args = {"factions": "frc,china"}
	runner.check(client._faction_error() == "", "RP6 known --factions entries pass")
	client.free()
	return true

func test_old_record_replays_as_ai(runner) -> bool:
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://benchmarks/p2_playtest_match.json"))
	runner.check(not record.has("controller"), "RP9 the fixture is a record without a controller")
	var args := {"map": record.map, "seed": str(int(record.seed)), "factions": ",".join(record.factions), "oracle-ticks": "1"}
	var client = _replay(PackedStringArray(), args)
	runner.check(client._sim.snapshot().players.map(func(player: Dictionary) -> String: return player.controller) == ["human", "ai"], "RP9 a record without a controller replays with an ai second seat")
	client.free()
	return true

func test_oracle_controller_arg(runner) -> bool:
	var client = _replay(PackedStringArray(), {"factions": "frc,china", "controller": "human", "oracle-ticks": "1"})
	runner.check(client._sim.snapshot().players.map(func(player: Dictionary) -> String: return player.controller) == ["human", "human"], "RP10 --controller human makes the second seat human")
	client.free()
	client = OracleClient.new()
	for value: String in ["human", "ai"]:
		client._args = {"controller": value}
		runner.check(client._controller_error() == "", "RP10 --controller %s passes" % value)
	client._args = {"controller": "bot"}
	runner.check(client._controller_error().contains("'bot'"), "RP10 an unknown --controller is refused and named, got '%s'" % client._controller_error())
	client.free()
	return true

func test_offline_record_names_teams(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var main = await _scene(runner, {1: "frc", 2: "china"}, "dry_wells", 7)
	_step_main(main, 5)
	var record: Dictionary = main.playtest_match()
	runner.check(record.get("teams") == [1, 2] and record.get("bots") == [], "RP12 an offline record names its teams and no bots, got %s %s" % [record.get("teams"), record.get("bots")])
	main.free()
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	return true

func test_oracle_bots_arg(runner) -> bool:
	var client = _replay(PackedStringArray(), {"map": "broken_crown", "seed": "7", "bots": "3:china,4:frc", "oracle-ticks": "1"})
	var players: Array = client._sim.snapshot().players
	runner.check(players.size() == 4 and players.map(func(player: Dictionary) -> int: return player.team) == [1, 1, 2, 2], "RP11 --bots adds two bot players on team 2, got %s" % [players.map(func(player: Dictionary) -> int: return player.team)])
	runner.check(players.size() == 4 and players[2].faction == "china" and players[3].faction == "frc", "RP11 --bots presets the bot factions")
	runner.check(players.size() == 4 and players.all(func(player: Dictionary) -> bool: return player.controller == "human"), "RP11 every seat of a team oracle is human")
	runner.check(client._sim.snapshot().match.status != "ongoing", "RP11 the match waits for the two seats' faction choices")
	client.free()
	client = OracleClient.new()
	client._args = {"bots": "3:china,4:frc"}
	runner.check(client._bots_error() == "", "RP11 well-formed --bots passes")
	for bad: String in ["3:nope,4:frc", "3china", "3:china,", "x:china", "0:china", "-3:china", "1:china", "2:china", "3:china,3:frc", "4:china", "4:china,3:frc"]:
		client._args = {"bots": bad}
		runner.check(client._bots_error() != "", "RP11 --bots '%s' is refused" % bad)
	client._args = {"bots": "3:china", "factions": "frc,china"}
	runner.check(client._bots_error() != "", "RP11 --bots with --factions is refused")
	client.free()
	return true

func test_oracle_state_rows(runner) -> bool:
	var dir := "user://rp-state-%d" % OS.get_process_id()
	var client = _replay(PackedStringArray(), {"state-ticks": "0,30,31", "oracle-ticks": "31", "snapshot-dir": dir})
	runner.check(client.state_rows.size() == 3, "RP7 three state rows, got %d" % client.state_rows.size())
	runner.check(client.state_rows.size() == 3 and client.state_rows[0].begins_with("ORACLE STATE 0 ") and client.state_rows[1].begins_with("ORACLE STATE 30 ") and client.state_rows[2].begins_with("ORACLE STATE 31 "), "RP7 rows name their ticks, the end tick included")
	var path := "%s/tick-30.json" % dir
	runner.check(FileAccess.file_exists(path), "RP7 the snapshot file exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	runner.check(parsed is Dictionary and int(parsed.tick) == 30, "RP7 the snapshot file is tick 30")
	var summary: Variant = JSON.parse_string(Client.state_summary(client._sim.snapshot()))
	runner.check(summary is Dictionary and summary.has("match") and summary.has("players") and summary.has("units") and summary.has("buildings"), "RP7 summary has match, players, units, buildings")
	for file_name in ["tick-0.json", "tick-30.json", "tick-31.json"]: DirAccess.remove_absolute("%s/%s" % [dir, file_name])
	DirAccess.remove_absolute(dir)
	client.free()
	return true

func test_oracle_ring_log(runner) -> bool:
	var path := "user://rp-ring-%d.tsv" % OS.get_process_id()
	var client = _replay(PackedStringArray(), {"ring-log": path, "oracle-ticks": "5"})
	var rows: PackedStringArray = FileAccess.get_file_as_string(path).split("\n", false)
	runner.check(rows.size() == 5, "RP8 one ring row per tick, got %d" % rows.size())
	runner.check(rows.size() == 5 and rows[0].begins_with("1\t") and rows[4] == client._sim.hash_ring()[-1], "RP8 rows run from tick 1 to the live ring's last row")
	DirAccess.remove_absolute(path)
	client.free()
	return true

# The owner's ally matches must replay: the record's teams reach the oracle through --teams.
func test_ally_match_replays(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed, SkirmishMain.teams]
	var main = await _scene(runner, {1: "usa", 2: "china", 3: "frc", 4: "usa"}, "broken_crown", 7, [1, 1, 2, 2] as Array[int])
	_step_main(main, STEPS, _send_move.bind(main))
	var record: Dictionary = main.playtest_match()
	runner.check(record.teams == [1, 1, 2, 2] and record.starts == SkirmishMain.starts, "RP13 the record names the ally layout and its starts, got %s %s" % [record.teams, record.starts])
	var args := {"map": "broken_crown", "seed": "7", "factions": ",".join(record.factions), "teams": ",".join(record.teams.map(str)), "starts": ",".join(record.starts.map(str)), "controller": "human", "oracle-ticks": str(STEPS)}
	var client = _replay(record.commands, args)
	runner.check(client._sim.snapshot().players.map(func(player: Dictionary) -> int: return player.team) == [1, 1, 2, 2], "RP13 the oracle seats the ally on your team")
	runner.check(StateHash.digest(client._sim.snapshot()) == record.end_digest, "RP13 the ally match replays to the recorded digest")
	client.free()
	args.erase("teams")
	client = _replay(record.commands, args)
	runner.check(StateHash.digest(client._sim.snapshot()) != record.end_digest, "RP13 without --teams the replay differs, so the teams matter")
	client.free()
	main.free()
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	SkirmishMain.teams = before[4]
	return true

func test_oracle_teams_arg(runner) -> bool:
	var client = OracleClient.new()
	client._args = {"factions": "usa,china,frc", "teams": "1,1,2"}
	runner.check(client._teams_error() == "", "RP14 one team per seat passes")
	for bad: Dictionary in [{"factions": "usa,china", "teams": "1,1,2"}, {"factions": "usa,china", "teams": "1,x"}, {"factions": "usa,china", "teams": "1,0"}, {"teams": "1,1"}]:
		client._args = bad
		runner.check(client._teams_error() != "", "RP14 --teams is refused for %s" % [bad])
	client.free()
	return true

func test_oracle_seats_arg(runner) -> bool:
	var client = _replay(PackedStringArray(), {"map": "ashfall", "seed": "7", "seats": "3", "bots": "4:china,5:frc,6:usa", "oracle-ticks": "1"})
	var players: Array = client._sim.snapshot().players
	runner.check(players.map(func(player: Dictionary) -> int: return player.team) == [1, 1, 1, 2, 2, 2], "RP15 --seats 3 puts three humans on team 1, got %s" % [players.map(func(player: Dictionary) -> int: return player.team)])
	runner.check(players.size() == 6 and players[3].faction == "china" and players[5].faction == "usa", "RP15 --seats 3 presets the bots 4 to 6")
	client.free()
	client = OracleClient.new()
	client._args = {"seats": "3", "bots": "4:china,5:frc"}
	runner.check(client._bots_error() == "" and client._lobby_error() == "", "RP15 bots follow the seats")
	for bad: String in ["3:china", "5:china", "4:china,6:frc"]:
		client._args = {"seats": "3", "bots": bad}
		runner.check(client._bots_error() != "", "RP15 --seats 3 refuses --bots '%s'" % bad)
	client._args = {"seats": "3", "bots": "4:china", "starts": "1,2,3"}
	runner.check(client._lobby_error() != "", "RP15 --starts counts the seats: three seats and a bot need four")
	client._args = {"seats": "3", "bots": "4:china", "starts": "1,2,3,4"}
	runner.check(client._lobby_error() == "", "RP15 four starts fit three seats and a bot")
	client.free()
	return true

func test_oracle_sparse_seats_arg(runner) -> bool:
	var client = _replay(PackedStringArray(), {"map": "broken_crown", "seed": "7", "seats": "1,3", "bots": "2:china,4:frc", "oracle-ticks": "1"})
	var players: Array = client._sim.snapshot().players
	var teams: Array = players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(teams == [1, 2, 1, 2] and players[1].faction == "china" and players[3].faction == "frc", "RP16 seats 1,3 with bots 2 and 4: human, bot, human, bot, got %s" % [teams])
	client.free()
	client = OracleClient.new()
	client._args = {"seats": "1,3", "bots": "2:china,4:frc", "starts": "1,2,3,4"}
	runner.check(client._bots_error() == "" and client._lobby_error() == "", "RP16 bots take the numbers that are not seats")
	for bad: String in ["3:china", "5:china,2:frc", "4:china", "2:china,5:frc"]:
		client._args = {"seats": "1,3", "bots": bad}
		runner.check(client._bots_error() != "", "RP16 seats 1,3 refuse --bots '%s'" % bad)
	for bad: String in ["3,1", "1,1", "1,x", "0,3", "1,", ""]:
		client._args = {"seats": bad}
		runner.check(client._lobby_error() != "", "RP16 --seats '%s' is refused" % bad)
	client._args = {"seats": "1,3", "bots": "2:china,4:frc", "starts": "1,2,3"}
	runner.check(client._lobby_error() != "", "RP16 --starts counts the seats and the bots")
	client.free()
	return true

func test_oracle_roster_covers_every_player(runner) -> bool:
	var client = OracleClient.new()
	for good: Dictionary in [{}, {"seats": "3"}, {"seats": "8"}, {"seats": "1,3", "bots": "2:china"}, {"seats": "2", "bots": "3:china,4:frc"}]:
		client._args = good
		runner.check(client._bots_error() == "" and client._lobby_error() == "", "RP17 the roster %s is whole" % [good])
	for bad: Dictionary in [{"seats": "1,3"}, {"seats": "1,4", "bots": "2:china"}, {"seats": "2,3"}, {"seats": "9"}, {"seats": "1,9", "bots": "2:china"}, {"seats": "3", "bots": "4:china,5:china,6:china,7:china,8:china,9:china"}]:
		client._args = bad
		runner.check(client._bots_error() != "" or client._lobby_error() != "", "RP17 the roster %s leaves a seat nobody plays or is too big" % [bad])
	client._args = {"seats": "5000000"}
	runner.check(client._seat_list().size() <= Wire.MAX_SEATS and client._lobby_error() != "", "RP17 a huge seat count is capped before it expands, got %d seats" % client._seat_list().size())
	client._args = {"seats": "5000000", "bots": "1:china"}
	runner.check(client._bots_error() != "" and client._seat_list().size() <= Wire.MAX_SEATS, "RP17 --bots does not expand a huge seat count")
	client.free()
	return true

func test_oracle_online_teams_follow_the_roster(runner) -> bool:
	var client = OracleClient.new()
	client._args = {"seats": "1,3", "bots": "2:china,4:frc", "teams": "1,2,1,2"}
	runner.check(client._teams_error() == "", "RP18 the teams a sparse record names pass")
	client._args = {"seats": "3", "bots": "4:china,5:frc,6:usa", "teams": "1,1,1,2,2,2"}
	runner.check(client._teams_error() == "", "RP18 the teams of a trio with bots pass")
	client._args = {"teams": "1,2"}
	runner.check(client._teams_error() == "", "RP18 two humans without bots are on teams 1 and 2")
	for bad: Dictionary in [{"seats": "3", "bots": "4:china,5:frc,6:usa", "teams": "1,1,2,2,2,2"}, {"teams": "1,1"}, {"seats": "3", "bots": "4:china", "teams": "1,1,1"}, {"seats": "1,3", "bots": "2:china,4:frc", "teams": "1,1,1,3"}, {"seats": "1,3", "bots": "2:china,4:frc", "teams": "1,1,1"}, {"seats": "1,3", "bots": "2:china,4:frc", "teams": "1,2,2,2"}, {"seats": "1,3", "bots": "2:china,4:frc", "teams": "1,1,1,1"}, {"seats": "1,3", "bots": "2:china,4:frc", "teams": "1,1a,1,2"}]:
		client._args = bad
		runner.check(client._teams_error() != "", "RP18 a conflicting team list is refused for %s" % [bad])
	client.free()
	return true

func test_oracle_converted_ally_teams_are_accepted(runner) -> bool:
	var client = OracleClient.new()
	client._args = {"map": "broken_crown", "seed": "7", "seats": "1,3", "bots": "2:china,4:frc", "teams": "1,1,1,2"}
	runner.check(client._teams_error() == "", "RP19 a converted ally bot on team 1 beside an enemy bot is accepted")
	var teams: Array = client._oracle_sim().snapshot().players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(teams == [1, 1, 1, 2], "RP19 the oracle seats bot 2 on your team, got %s" % [teams])
	client.free()
	return true
