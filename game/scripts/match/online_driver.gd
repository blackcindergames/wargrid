extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Lockstep = preload("res://scripts/net/lockstep.gd")
const Wire = preload("res://scripts/net/wire.gd")
const TimingStats = preload("res://scripts/debug/timing_stats.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const SimSettings = preload("res://scripts/presentation/sim_settings.gd")
const ResultPanel = preload("res://scripts/match/result_panel.gd")
const CATCH_UP_STEPS: int = 2
const MAX_CATCH_UP_CREDIT: int = 4
static var desync_dir: String = "user://desync"
static var latency_file: String = "user://netplay-latency.txt"
const TOO_MANY_ORDERS: String = "Too many orders at once; wait a moment"
const START_LINE_TICKS: int = 150
const HOST_LEFT: String = "The host left. The match is over."
const RELAY_LOST: String = "Connection to relay lost"

var pump: SimPump
var first_note: SimPump.Note
var _last: SimPump.Note
var web: bool = OS.has_feature("web")
var download: Callable = JavaScriptBridge.download_buffer
var _transport: RefCounted
var _lockstep: RefCounted
var _own_faction: String
var _map_path: String = ""
var _starts: Array[int] = []
var _bot_rows: Array[Dictionary] = []
var _seed: int = 0
var _report_path: String = ""
var _finished: bool = false
var _left: bool = false
# Not the pump's flag: a pump stopped behind the driver's back must still end the match at the refused post.
var _stopped: bool = false
var _credit: int = 0
var _rejections_seen: int = 0
var _log_seen: int = 0
var _answers: Array[Dictionary] = []
var _pings: Array[Dictionary] = []
var _preview_request: Dictionary = {}
var _preview_answer: Dictionary = {}
var _check_request: Dictionary = {}
var _check_answer: Dictionary = {}
var _seat: int
var _team_ids: Array[int] = []
var _phase: String = "playing"
var _pressed: Dictionary = {}
var _rematch_seed: int = -1
var _taken: Array[int] = []
var _next_tick: int = 0
var _start_tick: int = -1
var _failure_ended: bool = false

func _init(transport: RefCounted, lockstep: RefCounted, faction: String, seat: int, team_ids: Array[int] = []) -> void:
	_transport = transport
	_own_faction = faction
	_seat = seat
	_team_ids = team_ids.duplicate()
	_own(lockstep)

func _own(lockstep: RefCounted) -> void:
	_lockstep = lockstep
	_lockstep.session_handler = _on_session

func _on_session(message: Dictionary) -> bool:
	if message.type == "again" and message.get("seat", _seat) != _seat:
		_pressed[int(message.seat)] = true
		return true
	if message.type != "start" or _phase != "again": return false
	_own(Lockstep.for_start(_seat, message))
	_rematch_seed = message.seed
	_phase = "playing"
	return true

func create(map_path: String, starts: Array[int], factions: Dictionary, match_seed: int) -> void:
	_finished = false
	_pressed.clear()
	_rejections_seen = 0
	_log_seen = 0
	_credit = 0
	if pump != null: pump.stop()
	var bot_factions: Dictionary = note_setup(map_path, starts, factions, match_seed)
	adopt(Skirmish.create(true, "human", bot_factions, map_path, starts, _lockstep.seat_ids().size() + _lockstep.bots().size(), teams()))

# What a desync report names; a caller that builds its own simulation and adopts it records the setup here.
func note_setup(map_path: String, starts: Array[int], factions: Dictionary, match_seed: int) -> Dictionary:
	_map_path = map_path
	_starts = starts
	_seed = match_seed
	var bot_factions := {}
	for bot: int in _lockstep.bots():
		if factions.has(bot): bot_factions[bot] = factions[bot]
	_bot_rows.assign(_lockstep.bots().map(func(bot: int) -> Dictionary: return {"player": bot, "faction": bot_factions.get(bot, "")}))
	return bot_factions

func adopt(value: Simulation) -> void:
	if pump != null: pump.stop()
	_stopped = false
	pump = SimPump.new(value, SimSettings.request(), false)
	pump.view_team = value.team_of(_seat)
	first_note = pump.start(true)
	_last = first_note
	_next_tick = first_note.tick
	_taken = []
	_start_tick = -1
	_failure_ended = false
	_answers = []
	_pings = []
	_preview_request = {}
	_preview_answer = {}
	_check_request = {}
	_check_answer = {}

func start() -> void:
	_lockstep.send = _transport.send_text
	_lockstep.submit({"type": "choose_faction", "faction": _own_faction})
	if _end_on_failure(): return
	_lockstep.start(first_note.snapshot, first_note.digest)
	first_note.snapshot = {}

func stop() -> void:
	_stopped = true
	_stop_pump()

# A stopped pump's completed notes still reach the log, so a saved record's log and end digest meet.
func _stop_pump() -> void:
	pump.stop()
	if not pump.failure().is_empty(): return
	for note: SimPump.Note in pump.drain():
		var tick: int = _paired_tick(note)
		if tick < 0: continue
		_lockstep.record(tick, note.issued)
		_last = note

func detach() -> void:
	if _lockstep != null: _lockstep.send = Callable()

func leave() -> void:
	_left = true
	_finished = true
	_phase = "done"
	_lockstep.set_relay_lost()
	_transport.close()

func step() -> void:
	for text: Variant in _transport.poll(): _lockstep.receive(text)
	if not _finished and _transport.refused(): _lockstep.set_send_refused()
	if not _finished and (_transport.closed() or _transport.silent(Time.get_ticks_usec())): _lockstep.set_relay_lost()
	_credit = mini(_credit + 1, MAX_CATCH_UP_CREDIT)
	for i in CATCH_UP_STEPS:
		if _credit < 1 or _last.over or _stopped or not pump.failure().is_empty(): break
		# Before take: a full pump leaves the tick's packets in the lockstep for the next frame.
		if not pump.has_room(): break
		var commands: Variant = _lockstep.take(_next_tick, not _taken.is_empty(), _last.survivors if _last.tick == _next_tick else null)
		if commands == null: break
		_credit -= 1
		# The tick's packets are already consumed, so a refused job cannot be retried.
		if not pump.post(_tick_job(commands)):
			if not _end_on_failure(): _lockstep.set_protocol_error("sim pump refused tick %d" % _next_tick)
			break
		_taken.append(_next_tick)
		_next_tick += 1
	if _phase == "playing" and _lockstep.received_any(): _transport.patient = false

# The lockstep keeps its first end; the transport closes in the frame the failure is seen.
func _end_on_failure() -> bool:
	var reason: String = pump.failure()
	if reason.is_empty(): return false
	if not _failure_ended:
		_failure_ended = true
		_lockstep.set_protocol_error("sim pump failed: " + reason)
		_transport.close()
	return true

func _tick_job(commands: Array[Dictionary]) -> SimPump.Job:
	var job := SimPump.Job.new()
	job.commands = commands
	job.bots.assign(_lockstep.allowed(_seat).filter(func(player: int) -> bool: return player != _seat))
	job.plan_bots = true
	job.preview = _preview_request
	job.check = _check_request
	job.want_digest = _lockstep.wants_snapshot(_next_tick + 1)
	return job

# The last drained note's preview answer wins, as the screen shows the last tick.
func drain() -> Array[SimPump.Note]:
	var notes: Array[SimPump.Note] = pump.drain()
	for note: SimPump.Note in notes:
		if not note.preview.is_empty(): _preview_answer = note.preview
		if not note.check.is_empty() and not _check_request.is_empty(): _check_answer = note.check
		_finish_job(note)
		_last = note
	_end_on_failure()
	_pings.append_array(_new_pings(notes))
	if _start_tick < 0 and not teammates().is_empty() and current().view.players.all(func(player: Dictionary) -> bool: return player.has("faction")): _start_tick = current().tick
	_answers.append_array(_new_answers())
	_settle()
	return notes

func _paired_tick(note: SimPump.Note) -> int:
	if _taken.is_empty():
		# A same-tick note is a publish (tests); one that advanced has no taken tick to explain it.
		if note.tick > _last.tick: _lockstep.set_protocol_error("note at tick %d with nothing taken" % note.tick)
		return -1
	var tick: int = _taken.pop_front()
	# Taken past the end: the sim did not move.
	if note.over and note.tick <= tick: return -1
	if note.tick != tick + 1:
		# Pairing is by post order; a foreign job in between would record and send the wrong tick.
		_lockstep.set_protocol_error("note at tick %d for taken tick %d" % [note.tick, tick])
		return -1
	return tick

func _finish_job(note: SimPump.Note) -> void:
	var tick: int = _paired_tick(note)
	if tick < 0: return
	_lockstep.record(tick, note.issued)
	for command: Dictionary in note.bot_commands: _lockstep.submit(command, command.player)
	_lockstep.finish_tick(note.tick, note.snapshot if not note.digest.is_empty() else null, note.digest)

func _settle() -> void:
	if not _finished and (_last.over or _ended()): _finish()
	if (_phase == "over" or _phase == "again") and _room_gone(): _close_room()

func take_answers() -> Array[Dictionary]:
	var answers: Array[Dictionary] = _answers
	_answers = []
	return answers

func current() -> SimPump.Slot:
	return pump.current()

func record() -> Dictionary:
	return pump.record()

func match_stats() -> Array[Dictionary]:
	return _last.stats

func _ended() -> bool:
	return _lockstep.status().begins_with("ended")

func _room_gone() -> bool:
	return _transport.closed() or _transport.silent(Time.get_ticks_usec()) or _lockstep.left_seat() != 0 or _ended()

func _close_room() -> void:
	if not _ended() and _lockstep.left_seat() == 0: _lockstep.set_relay_lost()
	_transport.close()
	_phase = "done"

func request_preview(request: Dictionary) -> void:
	_preview_request = request
	if request.is_empty(): _preview_answer = {}

func preview_answer() -> Dictionary:
	return _preview_answer

# The cursor's order, checked with every tick job; the answer keeps the last checked one.
func request_check(command: Dictionary) -> void:
	_check_request = command
	if command.is_empty(): _check_answer = {}

func check_answer() -> Dictionary:
	return _check_answer

func _new_answers() -> Array[Dictionary]:
	var errors: Dictionary = {}
	var rejections: Array = _lockstep.rejections()
	for i in range(_rejections_seen, rejections.size()): errors[rejections[i].sequence] = rejections[i].error
	_rejections_seen = rejections.size()
	var answers: Array[Dictionary] = []
	var played: Array = _lockstep.command_log()
	for i in range(_log_seen, played.size()):
		var command: Dictionary = played[i]
		if command.player != _seat or command.type == "choose_faction": continue
		answers.append({"command": command, "ok": not errors.has(command.sequence), "error": errors.get(command.sequence, "")})
		errors.erase(command.sequence)
	_log_seen = played.size()
	# Injected rejections (tests, a refused faction choice) have no logged command of ours.
	for sequence: Variant in errors: answers.append({"command": {}, "ok": false, "error": errors[sequence]})
	return answers

# Accepted team pings: the result rows say which were applied, the command log holds their targets (plan T2-8); read before _new_answers moves the cursor.
func _new_pings(notes: Array[SimPump.Note]) -> Array[Dictionary]:
	var applied: Dictionary = {}
	for note: SimPump.Note in notes:
		for result: Dictionary in note.results:
			if result.ok: applied[[result.player, result.sequence]] = true
	var pings: Array[Dictionary] = []
	var heard: Array[int] = teammates()
	heard.append(_seat)
	var played: Array = _lockstep.command_log()
	for i in range(_log_seen, played.size()):
		var command: Dictionary = played[i]
		if command.type == "ping" and heard.has(command.player) and applied.has([command.player, command.sequence]):
			pings.append({"player": command.player, "target": Vector2(command.target[0], command.target[1]), "tick": command.tick})
	return pings

func set_view_team(team: int) -> void:
	pump.view_team = team

func view_team() -> int:
	return pump.view_team

# Not teammates() itself: the leave lines and result rows still name a teammate who left.
func can_ping() -> bool:
	return not _teammates_here().is_empty()

func take_pings() -> Array[Dictionary]:
	var pings: Array[Dictionary] = _pings
	_pings = []
	return pings

func submit(payload: Dictionary) -> Dictionary:
	if _lockstep.submit(payload): return {"ok": true, "error": ""}
	# The screen reads refusals from take_answers, not from this return.
	_answers.append({"command": payload, "ok": false, "error": TOO_MANY_ORDERS})
	return {"ok": false, "error": TOO_MANY_ORDERS}

func pauses_sim() -> bool:
	return false

func closes_placement_on_click() -> bool:
	return true

func confirm_leave() -> bool:
	return true

func can_restart() -> bool:
	return false

func leave_heading() -> String:
	if _lockstep.opponent_left(): return "Victory"
	return ResultPanel.MATCH_ENDED if not teammates().is_empty() and _lockstep.status() == "ended_left" and not _lockstep.left_before_start() else ""

func leave_question() -> String:
	return _team_question("Leave the match?", "Leaving")

func quit_question() -> String:
	return _team_question("Quit the game?", "Quitting")

func _team_question(ask: String, doing: String) -> String:
	var friends: Array[int] = teammates()
	if friends.is_empty(): return ""
	var here: Array[int] = _teammates_here()
	if here.is_empty(): return ask + (" Your friend already left." if friends.size() == 1 else " Your friends already left.")
	var several: bool = _several_friends()
	var who: String = "friends" if several else "friend"
	var out: bool = not _last.survivors.has(_seat)
	var ally_bots: int = _ally_bots_in()
	var bots_only: bool = out and ally_bots > 0 and _humans_in().is_empty()
	if _lockstep.allowed(_seat).size() > 1: return ask + (" The match ends for everyone still watching." if bots_only else " %s ends the match for your %s." % [doing, who])
	if bots_only: return ask + (" Your ally bots play on against the bots." if ally_bots > 1 else " Your ally bot plays on against the bots.")
	return ask + (" Your %s %s on against the bots." % [who, "play" if several else "plays"] if out else " The match ends for your %s too." % who)

func rematch_pending() -> bool:
	return _phase == "again"

func friend_wants_rematch() -> bool:
	var present: Array[int] = _others().filter(func(seat: int) -> bool: return not _lockstep.has_left(seat))
	return not present.is_empty() and present.all(func(seat: int) -> bool: return _pressed.has(seat))

func rematch_line() -> String:
	var left: int = _lockstep.left_seat()
	if left != 0: return _left_line(left)
	if _phase == "done": return "The room closed"
	if _lockstep.seat_ids().size() > 2: return _pressed_line()
	if friend_wants_rematch(): return "Your friend wants a rematch"
	return "Waiting for your friend…" if _phase == "again" else ""

func _left_line(left: int) -> String:
	if left == 1 and not teammates().is_empty() and leave_heading() == ResultPanel.MATCH_ENDED: return HOST_LEFT
	if _lockstep.seat_ids().size() > 2 and not _ended() and _last.over and _lockstep.left_tick(left) >= _last.tick: return "%s left · Play again needs every player" % ResultPanel.player_name(left, "")
	return "%s left the match" % ResultPanel.player_name(left, _faction(left))

func _pressed_line() -> String:
	var others: Array[int] = _others()
	var pressed: Array[int] = others.filter(func(seat: int) -> bool: return _pressed.has(seat))
	var waiting: Array[int] = others.filter(func(seat: int) -> bool: return not _pressed.has(seat))
	if _pressed.has(_seat):
		if waiting.is_empty(): return ""
		if pressed.is_empty(): return "Waiting for %s…" % _join(_names(waiting))
		return "%s pressed Play again · waiting for %s" % [_join(_names(pressed)), _join(_names(waiting))]
	if pressed.is_empty(): return ""
	return "%s pressed Play again · waiting for %s" % [_join(_names(pressed)), _join(["you"] + _names(waiting))]

func _others() -> Array[int]:
	return _lockstep.seat_ids().filter(func(seat: int) -> bool: return seat != _seat)

func _names(seats: Array[int]) -> Array:
	return seats.map(func(seat: int) -> String: return ResultPanel.player_name(seat, ""))

static func _join(items: Array) -> String:
	if items.size() == 1: return items[0]
	return "%s and %s" % [", ".join(PackedStringArray(items.slice(0, -1))), items.back()]

func can_play_again() -> bool:
	return _phase == "over"

func play_again() -> void:
	if _phase != "over": return
	_transport.send_text(Wire.encode({"type": "again"}))
	_pressed[_seat] = true
	_phase = "again"

func teammates() -> Array[int]:
	var found: Array[int] = []
	if _lockstep.bots().is_empty(): return found
	for seat: int in _lockstep.seat_ids():
		if seat != _seat: found.append(seat)
	return found

func _teammates_here() -> Array[int]:
	return teammates().filter(func(seat: int) -> bool: return not _lockstep.has_left(seat))

# Plural by the friends still in the match; all connected friends when every one is out.
func _several_friends() -> bool:
	var here: Array[int] = _teammates_here()
	var playing: Array[int] = here.filter(func(seat: int) -> bool: return _last.survivors.has(seat))
	return (playing if not playing.is_empty() else here).size() > 1

func _ally_bots_in() -> int:
	var by_player: Array[int] = teams()
	return bot_players().filter(func(bot: int) -> bool: return by_player[bot - 1] == by_player[_seat - 1] and _last.survivors.has(bot)).size()

func bot_players() -> Array[int]:
	return _lockstep.bots()

# Numbered as the lobby numbers them.
func named_bots() -> Array[int]:
	var by_player: Array[int] = teams()
	var bots: Array[int] = bot_players()
	var bot_teams: Array[int] = []
	for bot: int in bots: bot_teams.append(by_player[bot - 1])
	return MatchSettings.bot_order(bots, bot_teams)

func teams() -> Array[int]:
	if not _team_ids.is_empty(): return _team_ids.duplicate()
	return MatchSettings.teams(_lockstep.seat_ids().size(), _lockstep.bots().size())

func take_rematch() -> int:
	var match_seed: int = _rematch_seed
	_rematch_seed = -1
	if _stopped or match_seed < 0: return -1
	if _room_gone():
		_close_room()
		return -1
	return match_seed

func over() -> bool:
	return _finished

func sim_mode() -> String:
	return pump.mode()

func failure() -> String:
	return pump.failure()

func match_header() -> Dictionary:
	var players: Array = current().view.players
	var bots: Array = players.filter(func(player: Dictionary) -> bool: return bot_players().has(player.id)).map(func(player: Dictionary) -> Dictionary: return {"player": player.id, "faction": player.get("faction", "")})
	return {"mode": "online", "factions": players.map(func(player: Dictionary) -> String: return player.get("faction", "")), "teams": teams(), "bots": bots, "seats": _lockstep.seat_ids()}

func match_log() -> Dictionary:
	return match_header().merged({"commands": Lockstep.log_lines(_lockstep.command_log()), "end": (_lockstep.status() + " " + _lockstep.end_reason()).strip_edges()})

func _finish() -> void:
	_finished = true
	if _ended(): _stop_pump()
	if _lockstep.status() == "ended_desync": _report_path = _write_report()
	_write_latency()
	if not _ended():
		_transport.patient = true
		var end: Dictionary = record()
		_transport.send_text(_lockstep.over_message(end.tick, end.digest))
		_phase = "over"
		return
	_transport.close()
	_phase = "done"

func _write_report() -> String:
	var report: Dictionary = _report()
	var file_name: String = "desync-seat%d.json" % report.seat
	if web:
		download.call(JSON.stringify(report, "", true, true).to_utf8_buffer(), file_name, "application/json")
		return file_name
	DirAccess.make_dir_recursive_absolute(desync_dir)
	var path: String = "%s/%s" % [desync_dir, file_name]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return ""
	file.store_string(JSON.stringify(report, "", true, true))
	file.close()
	return ProjectSettings.globalize_path(path)

func _report() -> Dictionary:
	var job := SimPump.Job.new()
	job.step = false
	job.want_ring = true
	var report: Dictionary = _lockstep.desync_report()
	var ring_note: SimPump.Note = pump.query(job)
	report.hash_ring = ring_note.ring if ring_note != null else []
	report.merge(MatchSettings.report_fields(_map_path.get_file().get_basename(), _seed, _starts, _lockstep.seat_ids(), _bot_rows, teams()))
	report["sim"] = sim_mode()
	return report

func net_line() -> String:
	var latency: Dictionary = TimingStats.summary(_ms(_lockstep.latency_samples()))
	var rtt: Dictionary = TimingStats.summary(_ms(_transport.rtt_samples()))
	return "Cmd latency p95 %.0f ms | RTT p95 %.0f ms" % [latency.p95, rtt.p95]

func _write_latency() -> void:
	var line: String = latency_line()
	print(line)
	var file := FileAccess.open(latency_file, FileAccess.WRITE)
	if file == null: return
	file.store_string(line + "\n")
	file.close()

func latency_line() -> String:
	var latency: Dictionary = TimingStats.summary(_ms(_lockstep.latency_samples()))
	var rtt: Dictionary = TimingStats.summary(_ms(_transport.rtt_samples()))
	return "NETPLAY LATENCY command n=%d p50=%.1f ms p95=%.1f ms | RTT n=%d p95=%.1f ms" % [latency.n, latency.p50, latency.p95, rtt.n, rtt.p95]

func _ms(microseconds: PackedInt64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for value in microseconds: out.append(float(value) / 1000.0)
	return out

# After the start a leave's line is the result panel's, so it shows once.
func notice() -> String:
	if _left: return "" # leave() ends the lockstep through set_relay_lost, which is no relay loss
	match _lockstep.status():
		"waiting":
			if _lockstep.waiting_for().is_empty(): return ""
			return _waiting_line()
		"ended_left": return _left_before_start_line()
		"ended_relay": return RELAY_LOST if _lockstep.end_reason() == "connection to relay lost" else "Relay: " + _lockstep.end_reason()
		"ended_send": return RELAY_LOST
		"ended_desync": return ("Desync — report downloaded as %s" if web else "Desync — report saved to %s") % _report_path
		"ended_protocol": return "Match stopped: game error. Please report it."
	if teammates().is_empty(): return ""
	var out: bool = not _last.over and not _last.survivors.has(_seat)
	var plural: bool = _several_friends()
	var ally_bots: int = _ally_bots_in()
	if out and ally_bots > 0 and _humans_in().is_empty(): return "You are out. Your %s: watch the whole map, or leave from the menu (Esc)." % ("ally bots play on" if ally_bots > 1 else "ally bot plays on")
	if out and _lockstep.allowed(_seat).size() == 1: return "You are out. Your %s: watch the whole map, or leave from the menu (Esc)." % ("teammates play on" if plural else "teammate plays on")
	# The host runs the bots and the room, so its leave ends the match for the humans still playing (user, 2026-12-14).
	if out and not _humans_in().is_empty(): return "You are out. Your %s: watch the whole map, and stay, since leaving ends the match for everyone." % ("teammates play on" if plural else "teammate plays on")
	return _start_line()

# Other human seats still connected and not defeated.
func _humans_in() -> Array[int]:
	return _others().filter(func(seat: int) -> bool: return not _lockstep.has_left(seat) and _last.survivors.has(seat))

func _waiting_line() -> String:
	var waiting: Array[int] = _lockstep.waiting_for()
	if teammates().is_empty(): return "Waiting for player %d" % waiting[0]
	return "Waiting for your teammate…" if _lockstep.seat_ids().size() == 2 else "Waiting for %s…" % _join(_names(waiting))

func _left_before_start_line() -> String:
	if not _lockstep.left_before_start(): return ""
	var tail: String = " before the start (a different map or version, or their game tab was hidden)"
	return ("%s left" % ResultPanel.player_name(_lockstep.left_seat(), "") if not teammates().is_empty() else "Opponent left") + tail

func _start_line() -> String:
	if _start_tick < 0 or current().tick >= _start_tick + START_LINE_TICKS: return ""
	var bots: Array[int] = bot_players()
	var by_player: Array[int] = teams()
	var named: Array[int] = named_bots()
	var name := func(bot: int) -> String: return ResultPanel.bot_name(named.find(bot) + 1, _faction(bot))
	var ally := func(bot: int) -> bool: return by_player[bot - 1] == by_player[_seat - 1]
	var friends: Array = teammates().map(func(seat: int) -> String: return ResultPanel.player_name(seat, _faction(seat)))
	var enemies := PackedStringArray(bots.filter(func(bot: int) -> bool: return not ally.call(bot)).map(name))
	return "%s vs %s" % [_join(["You"] + friends + bots.filter(ally).map(name)), ", ".join(enemies)]

func _faction(player: int) -> String:
	for row: Dictionary in current().view.players:
		if row.id == player: return row.get("faction", "")
	return ""
