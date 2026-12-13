@warning_ignore_start("untyped_declaration")
extends RefCounted

const OfflineDriver = preload("res://scripts/match/offline_driver.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const Client = preload("res://scripts/net/headless_client.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const MapData = preload("res://scripts/simulation/map_data.gd")
const OnlineTests = preload("res://tests/test_online_scene.gd")
const Wire = preload("res://scripts/net/wire.gd")
const SeatFixture = preload("res://tests/seat_fixture.gd")
const ALLY_TEAMS: Array[int] = [1, 1, 2, 2]
const MAP := "broken_crown"
const FACTIONS := {1: "usa", 2: "china", 3: "frc", 4: "usa", 5: "china", 6: "frc"}
const ALLY_ATTACK_TICK: int = 300
const ALLY_WAVE_CAP: int = 7200

func cases() -> Array[Callable]:
	return [test_three_bots_seated, test_every_bot_plays, test_header_lists_every_seat, test_one_bot_header_unchanged, test_seats_follow_seat_numbers, test_replay_oracle_seats_every_faction, test_replay_oracle_one_bot_unchanged, test_replay_oracle_takes_recorded_starts, test_lobby_start_keeps_the_lobby_map, test_ally_bot_seated, test_ally_bot_never_targets_its_team, test_start_line_names_the_sides, test_out_line_while_an_ally_plays_on]

func _driver(bots: int):
	var factions := {}
	for seat in range(1, bots + 2): factions[seat] = FACTIONS[seat]
	var driver = OfflineDriver.new(1)
	driver.create(MatchSettings.map_path(MAP), MatchSettings.starts(MAP, 7, MatchSettings.teams(1, bots)), factions, 7)
	return driver

func _ally_driver(teams: Array[int] = ALLY_TEAMS):
	var factions := {}
	for seat in range(1, teams.size() + 1): factions[seat] = FACTIONS[seat]
	var driver = OfflineDriver.new(1, teams)
	driver.create(MatchSettings.map_path(MAP), MatchSettings.starts(MAP, 7, teams), factions, 7)
	return driver

# A full worker pump drops the step, so each tick waits for the worker before the next.
func _play(driver, ticks: int) -> void:
	for i in ticks:
		driver.step()
		while driver.pump.busy(): OS.delay_usec(200)
	driver.drain()

func test_three_bots_seated(runner) -> bool:
	var driver = _driver(3)
	var state: Dictionary = driver.pump.live().snapshot()
	var teams: Array = state.players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(state.match.players == [1, 2, 3, 4] and teams == [1, 2, 2, 2], "OB1 four seats on teams 1 2 2 2, got %s %s" % [state.match.players, teams])
	runner.check(driver.bot_players() == [2, 3, 4] and driver.teams() == [1, 2, 2, 2], "OB1 bots 2 3 4, got %s %s" % [driver.bot_players(), driver.teams()])
	driver.stop()
	return true

func test_every_bot_plays(runner) -> bool:
	var driver = _driver(3)
	_play(driver, 300)
	var seen: Array = []
	for command: Dictionary in driver.record().commands:
		if not seen.has(command.player): seen.append(command.player)
	seen.sort()
	runner.check(seen == [2, 3, 4], "OB2 bots 2, 3 and 4 each issue a command within 300 ticks, got %s" % [seen])
	driver.stop()
	return true

func test_header_lists_every_seat(runner) -> bool:
	var driver = _driver(3)
	var header: Dictionary = driver.match_header()
	runner.check(header.factions == ["usa", "china", "frc", "usa"] and header.teams == [1, 2, 2, 2], "OB3 header lists four factions and teams, got %s %s" % [header.factions, header.teams])
	driver.stop()
	return true

func test_one_bot_header_unchanged(runner) -> bool:
	var driver = _driver(1)
	var header: Dictionary = driver.match_header()
	runner.check(header == {"mode": "offline", "factions": ["usa", "china"], "teams": [1, 2], "bots": []} and driver.bot_players() == [2] and driver.teams() == [1, 2], "OB4 one bot keeps today's header, got %s" % [header])
	driver.stop()
	return true

func test_seats_follow_seat_numbers(runner) -> bool:
	var driver = OfflineDriver.new(1)
	driver.create(MatchSettings.map_path(MAP), MatchSettings.starts(MAP, 7, MatchSettings.teams(1, 2)), {3: "frc", 1: "usa", 2: "china"}, 7)
	var header: Dictionary = driver.match_header()
	runner.check(driver.bot_players() == [2, 3] and header.factions == ["usa", "china", "frc"], "OB5 seats and header follow seat numbers, not insertion order, got %s %s" % [driver.bot_players(), header.factions])
	driver.stop()
	return true

class OracleClient extends Client:
	func _exit() -> void:
		pass

func _oracle(map: String, factions: String, extra: Dictionary = {}):
	var log_path := "user://ob_replay-%d.log" % OS.get_process_id()
	FileAccess.open(log_path, FileAccess.WRITE).close()
	var client = OracleClient.new()
	client._args = {"map": map, "seed": "7", "replay-log": log_path, "oracle-ticks": "1", "factions": factions}.merged(extra)
	var error: String = client._faction_error()
	if error.is_empty(): client._replay_oracle()
	DirAccess.remove_absolute(log_path)
	return [client, error]

func test_replay_oracle_seats_every_faction(runner) -> bool:
	var got: Array = _oracle(MAP, "usa,china,frc,usa")
	var client = got[0]
	runner.check(got[1] == "", "OB6 four --factions entries are accepted, got '%s'" % got[1])
	var state: Dictionary = client._sim.snapshot() if client._sim != null else {"match": {"players": []}, "players": []}
	var teams: Array = state.players.map(func(player: Dictionary) -> int: return player.team)
	var factions: Array = state.players.map(func(player: Dictionary) -> String: return player.get("faction", ""))
	runner.check(state.match.players == [1, 2, 3, 4] and teams == [1, 2, 2, 2] and factions == ["usa", "china", "frc", "usa"], "OB6 a 1 vs 3 record replays on four seats, you against three bots, got %s %s %s" % [state.match.players, teams, factions])
	client.free()
	return true

func test_replay_oracle_one_bot_unchanged(runner) -> bool:
	var got: Array = _oracle("ashfall", "usa,china")
	var client = got[0]
	var before = Skirmish.create(true, "ai", {1: "usa", 2: "china"}, MatchSettings.map_path("ashfall"), MatchSettings.starts("ashfall", 7))
	before.step()
	runner.check(client._sim != null and StateHash.digest(client._sim.snapshot()) == StateHash.digest(before.snapshot()), "OB7 a 1v1 record replays exactly as before: two seats, teams 1 and 2")
	client.free()
	return true

func test_replay_oracle_takes_recorded_starts(runner) -> bool:
	var got: Array = _oracle(MAP, "usa,china,frc", {"starts": "4,2,1"})
	var client = got[0]
	var map: Dictionary = MapData.load(MatchSettings.map_path(MAP))
	var placed: bool = client._sim != null and [1, 2, 3].all(func(player: int) -> bool: return MapData.start_cell(client._sim.map_data(), player) == MapData.start_cell(map, [4, 2, 1][player - 1]))
	runner.check(placed, "OB8 --starts replays a record's picked starts, not the rule's")
	client._args["starts"] = "4,x"
	runner.check(not client._lobby_error().is_empty(), "OB8 a bad --starts is refused")
	client._args["starts"] = "4,2"
	runner.check(not client._lobby_error().is_empty(), "OB8 --starts must name one start per seat")
	client._args["starts"] = "4,,2,1"
	runner.check(not client._lobby_error().is_empty(), "OB8 an empty --starts entry is refused, not skipped")
	client.free()
	return true

func test_lobby_start_keeps_the_lobby_map(runner) -> bool:
	var client = OracleClient.new()
	client._args = {"map": "broken_crown", "lobby-maps": "ashfall", "start": "4"}
	client._transport = OnlineTests.FakeTransport.new()
	client._seat = 1
	client._present.assign([1, 2])
	client._joins = 1
	client._picked = {2: "usa"}
	client._try_start()
	var maps: Array = client._transport.sent.map(func(text: String) -> Variant: return Wire.decode(text).message.get("settings", {}).get("map"))
	runner.check(maps == ["ashfall", null], "OB9 the host's start pick goes out on its lobby map, not the --map it opened on, got %s" % [maps])
	client.free()
	return true

func test_ally_bot_seated(runner) -> bool:
	var driver = _ally_driver()
	var state: Dictionary = driver.pump.live().snapshot()
	var teams: Array = state.players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(teams == [1, 1, 2, 2] and driver.teams() == ALLY_TEAMS and driver.bot_players() == [2, 3, 4] and driver.allies() == [2], "AY2 you and bot 2 on team 1 against bots 3 and 4, got %s %s %s" % [teams, driver.bot_players(), driver.allies()])
	runner.check(driver.match_header().teams == [1, 1, 2, 2], "AY2 the header records the ally layout for the replay, got %s" % [driver.match_header().teams])
	driver.stop()
	return true

# Refuted by an ally bot that turns on its own team or never leaves base: its team's wave goes out, at team 2, and no order names a team 1 object.
func test_ally_bot_never_targets_its_team(runner) -> bool:
	_check_ally_waves(runner, "broken_crown", ALLY_TEAMS)
	_check_ally_waves(runner, "ashfall", [1, 1, 1, 2, 2, 2] as Array[int])
	return true

# The driver's own simulation, stepped here with an early first wave: the default one is due at tick 5400.
func _check_ally_waves(runner, map: String, teams: Array[int]) -> void:
	var factions := {}
	for seat in range(1, teams.size() + 1): factions[seat] = FACTIONS[seat]
	var driver = OfflineDriver.new(1, teams)
	driver.create(MatchSettings.map_path(map), MatchSettings.starts(map, 7, teams), factions, 7)
	driver.stop()
	var sim = driver.pump.live()
	var allies: Array = driver.allies()
	runner.check(not allies.is_empty(), "AY3 %s %s: the driver seats your allies, got none" % [map, teams])
	if allies.is_empty(): return
	var orders: Array = []
	var turned: Array = []
	var objective_team: int = 0
	while sim.tick() < ALLY_WAVE_CAP and (objective_team == 0 or orders.is_empty()):
		Skirmish.issue_opponents(sim, driver.bot_players(), ALLY_ATTACK_TICK)
		var state: Dictionary = sim.snapshot()
		for command: Dictionary in state.pending_commands:
			if not allies.has(command.player) or not command.type in ["attack", "attack_move"]: continue
			orders.append(command)
			if _team_of(state, teams, command.get("target_id")) == 1: turned.append(command)
		objective_team = _team_of(state, teams, Skirmish.team_memory(sim, 1).get("objective"))
		sim.step()
	runner.check(not orders.is_empty() and Skirmish.team_memory(sim, 1).get("wave", 0) >= 1, "AY3 %s %s: your allies' wave leaves base before tick %d, got %d orders by tick %d" % [map, teams, ALLY_WAVE_CAP, orders.size(), sim.tick()])
	runner.check(objective_team == 2 and turned.is_empty(), "AY3 %s %s: your team's wave objective is on team 2 and no ally order names your side, got objective team %d, turned %s" % [map, teams, objective_team, turned])

func _team_of(state: Dictionary, teams: Array[int], id: Variant) -> int:
	if id == null: return 0
	for row: Dictionary in state.entities + state.buildings:
		if row.id == id: return teams[row.owner - 1]
	return 0

func test_start_line_names_the_sides(runner) -> bool:
	var driver = _ally_driver()
	_play(driver, 1)
	runner.check(driver.notice() == "You and Bot 1 (China) vs Bot 2 (FRC), Bot 3 (USA)", "AY4 the start line names your ally and the bots against you, got '%s'" % driver.notice())
	_play(driver, OfflineDriver.START_LINE_TICKS)
	runner.check(driver.notice() == "", "AY4 the start line goes after %d ticks, got '%s'" % [OfflineDriver.START_LINE_TICKS, driver.notice()])
	driver.stop()
	driver = _ally_driver([1, 1, 1, 2] as Array[int])
	_play(driver, 1)
	runner.check(driver.notice() == "You, Bot 1 (China) and Bot 2 (FRC) vs Bot 3 (USA)", "AY4 two allies are both named, got '%s'" % driver.notice())
	driver.stop()
	driver = _driver(3)
	_play(driver, 1)
	runner.check(driver.notice() == "You vs Bot 1 (China), Bot 2 (FRC), Bot 3 (USA)", "AY4 without an ally the line names the bots, got '%s'" % driver.notice())
	driver.stop()
	driver = _driver(1)
	_play(driver, 1)
	runner.check(driver.notice() == "", "AY4 a 1v1 keeps its empty notice, got '%s'" % driver.notice())
	driver.stop()
	return true

# The simulation ends a match only when at most one team holds a victory building, so a defeated human watches the ally play on.
func test_out_line_while_an_ally_plays_on(runner) -> bool:
	var driver = _ally_driver()
	_play(driver, 2)
	SeatFixture.defeat(driver.pump.live(), 1)
	_play(driver, 2)
	var state: Dictionary = driver.pump.live().snapshot()
	runner.check(state.match.status == "ongoing" and not driver.over() and not driver.pump.live().survivors().has(1) and driver.pump.live().survivors().has(2), "AY5 the match plays on with you out and your ally in, got %s %s" % [state.match.status, driver.pump.live().survivors()])
	runner.check(driver.notice() == OfflineDriver.OUT_LINE, "AY5 the out line says your ally plays on, got '%s'" % driver.notice())
	driver.stop()
	driver = _ally_driver([1, 1, 1, 2] as Array[int])
	_play(driver, 2)
	SeatFixture.defeat(driver.pump.live(), 1)
	_play(driver, 2)
	runner.check(driver.notice() == OfflineDriver.OUT_LINE_ALLIES, "AY5 with two allies the line says they play on, got '%s'" % driver.notice())
	driver.stop()
	driver = _ally_driver([1, 1, 1, 2] as Array[int])
	_play(driver, 2)
	SeatFixture.defeat(driver.pump.live(), 2)
	SeatFixture.defeat(driver.pump.live(), 1)
	_play(driver, 2)
	runner.check(driver.notice() == OfflineDriver.OUT_LINE, "AY5 a defeated ally is not counted: one ally plays on, got '%s'" % driver.notice())
	driver.stop()
	return true
