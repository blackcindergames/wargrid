extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Lockstep = preload("res://scripts/net/lockstep.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const SimSettings = preload("res://scripts/presentation/sim_settings.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const ResultPanel = preload("res://scripts/match/result_panel.gd")
const FREEZE_NOTICE := "Match stopped"
const START_LINE_TICKS: int = 150
const OUT_LINE := "You are out. Your ally plays on: watch, or leave from the menu (Esc)."
const OUT_LINE_ALLIES := "You are out. Your allies play on: watch, or leave from the menu (Esc)."
const HASH_EVERY: int = 30
const BOT_LINES_EVERY: int = 30

var pump: SimPump
var bots: Array[int] = [2]
var digest_every: int = 0
# "old" or "new" (F8); each tick job carries it, never an order or a log line.
var movement_mode: String = "old"
var show_bots: bool = false:
	set(value):
		show_bots = value
		if not value: _bot_lines = PackedStringArray()
var first_note: SimPump.Note
var _player: int
# One team per seat, empty for today's layout: you on team 1, every bot on team 2.
var _team_ids: Array[int] = []
var _factions: Dictionary = {}
var _queue: Array[Dictionary] = []
var _flushed: Array[Dictionary] = []
var _answers: Array[Dictionary] = []
var _last: SimPump.Note
var _preview_request: Dictionary = {}
var _preview_answer: Dictionary = {}
var _check_request: Dictionary = {}
var _check_answer: Dictionary = {}
var _failure: String = ""
var _next_tick: int = 0
var _tick_hashes := PackedStringArray()
# shortcut: a second log beside the recorder's (about 942 B per command, STATUS F78); the single-log alternative is a pump that keeps no log offline either, as online since SB5b, with this copy as the only one.
var _kept: Array[Dictionary] = []
var _held: Array[Dictionary] = []
var _posted: int = 0
var _drained: int = 0
var _bot_lines := PackedStringArray()
# printerr, not push_error: the test runner fails the suite on ERROR lines.
var log_error: Callable = func(line: String) -> void: printerr(line)

func _init(player: int, team_ids: Array[int] = []) -> void:
	_player = player
	_team_ids = team_ids.duplicate()

func create(map_path: String, starts: Array[int], factions: Dictionary, _match_seed: int) -> void:
	_factions = factions
	var seated: Array[int] = []
	seated.assign(_seats().filter(func(seat: int) -> bool: return seat > 1))
	bots = seated
	if pump != null: pump.stop()
	adopt(Skirmish.create(true, "human", factions, map_path, starts, factions.size(), teams()))

func adopt(value: Simulation) -> void:
	if pump != null: pump.stop()
	value.set_hash_ring(false)
	pump = SimPump.new(value, SimSettings.request())
	pump.view_team = value.team_of(_player)
	first_note = pump.start()
	_last = first_note
	_next_tick = first_note.tick
	_tick_hashes = PackedStringArray()
	_kept = []
	_held = []
	_posted = 0
	_drained = 0
	_bot_lines = PackedStringArray()
	_queue = []
	_flushed = []
	_answers = []
	_preview_request = {}
	_preview_answer = {}
	_check_request = {}
	_check_answer = {}
	_failure = ""

func start() -> void:
	pass

func step() -> void:
	# A finished match would otherwise re-copy its last results every frame.
	if over() and _queue.is_empty() and _preview_request.is_empty(): return
	# Before the job is built: a full pump keeps the queue and the request for the next frame.
	if not pump.has_room(): return
	var job := SimPump.Job.new()
	job.commands = _queue
	job.bots = bots
	job.preview = _preview_request
	job.check = _check_request
	job.stamp_sequence = true
	job.movement_mode = movement_mode
	job.want_tick_hash = (_next_tick + 1) % HASH_EVERY == 0
	job.want_digest = digest_every > 0 and (_next_tick + 1) % digest_every == 0
	job.want_bot_lines = show_bots and (_next_tick + 1) % BOT_LINES_EVERY == 0
	if not pump.post(job):
		_read_failure()
		return
	_next_tick += 1
	_posted += 1
	_queue = []

func drain() -> Array[SimPump.Note]:
	var notes: Array[SimPump.Note] = pump.drain()
	# A stall produces no note, so the failure is read before the empty return.
	_read_failure()
	if notes.is_empty(): return notes
	# Flushed answers wait for the next job so a paused or idle drain does not hand them out early.
	_answers.append_array(_flushed)
	_flushed = []
	for note: SimPump.Note in notes:
		_answers.append_array(note.issued)
		if not note.preview.is_empty(): _preview_answer = note.preview
		if not note.check.is_empty() and not _check_request.is_empty(): _check_answer = note.check
		if show_bots and not note.bot_lines.is_empty(): _bot_lines = note.bot_lines
		_file_row(note)
		_keep(note)
	return notes

# What the recorder logged for this note, in its order: the accepted orders, then the bots'.
func _keep(note: SimPump.Note) -> void:
	_drained += 1
	_kept.append_array(_accepted(note.issued))
	_kept.append_array(note.bot_commands.duplicate(true))
	_release_held()

# A flush ran after every job posted so far, so it files once all of them have drained.
func _release_held() -> void:
	while not _held.is_empty() and _held[0].after <= _drained:
		_kept.append_array(_held.pop_front().commands)

func _accepted(issued: Array[Dictionary]) -> Array[Dictionary]:
	var accepted: Array[Dictionary] = []
	for entry: Dictionary in issued:
		if entry.ok: accepted.append(entry.command.duplicate(true))
	return accepted

# A post after the end leaves the tick standing; only a note whose tick moved is a row.
func _file_row(note: SimPump.Note) -> void:
	if not note.tick_hash.is_empty() and note.tick > _last.tick: _tick_hashes.append("%d\t%s" % [note.tick, note.tick_hash])
	_last = note

# The P22 dev key shows another team's fog; jobs posted from now on carry it.
func set_view_team(team: int) -> void:
	pump.view_team = team

func view_team() -> int:
	return pump.view_team

func bot_line() -> String:
	return "\n".join(_bot_lines)

func take_answers() -> Array[Dictionary]:
	var answers: Array[Dictionary] = _answers
	_answers = []
	return answers

func queued() -> Array[Dictionary]:
	return _queue

func flush() -> void:
	if _queue.is_empty() or not _failure.is_empty(): return
	var job := SimPump.Job.new()
	job.commands = _queue
	job.step = false
	job.stamp_sequence = true
	_queue = []
	var note: SimPump.Note = pump.query(job)
	if note == null:
		_queue = job.commands.duplicate()
		_read_failure()
		return
	_flushed.append_array(note.issued)
	_held.append({"after": _posted, "commands": _accepted(note.issued)})
	_release_held()

func current() -> SimPump.Slot:
	return pump.current()

func record() -> Dictionary:
	var played: Dictionary = pump.record()
	_read_failure()
	played.tick_hashes = _tick_hashes.duplicate()
	# A stalled worker may still write the recorder's log, so a failed pump's record takes the copy.
	if not _failure.is_empty(): played.commands = _kept.duplicate(true)
	return played

func failure() -> String:
	return _failure

func sim_mode() -> String:
	return pump.mode()

func _read_failure() -> void:
	var reason: String = pump.failure()
	if reason.is_empty() or not _failure.is_empty(): return
	_failure = reason
	log_error.call("SIM PUMP FAILED " + _failure)

func match_stats() -> Array[Dictionary]:
	return _last.stats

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

func submit(payload: Dictionary) -> Dictionary:
	var command: Dictionary = payload.duplicate(true)
	command.player = _player
	_queue.append(command)
	return {"ok": true, "error": ""}

# Only a match over two players names its sides; the simulation plays on while an ally holds a victory building.
func notice() -> String:
	if not _failure.is_empty(): return FREEZE_NOTICE
	var players: Array = current().view.players
	if players.size() <= 2: return ""
	if not _last.over and not _last.survivors.has(_player): return OUT_LINE if _allies_in() == 1 else OUT_LINE_ALLIES
	return start_line(players) if current().tick < first_note.tick + START_LINE_TICKS else ""

func start_line(players: Array) -> String:
	var mates := PackedStringArray()
	var enemies := PackedStringArray()
	for row: Dictionary in players:
		if row.id == _player: continue
		var name: String = ResultPanel.bot_name(bots.find(row.id) + 1, row.get("faction", ""))
		if allies().has(row.id): mates.append(name)
		else: enemies.append(name)
	return "%s vs %s" % [_side(mates), ", ".join(enemies)]

static func _side(mates: PackedStringArray) -> String:
	if mates.is_empty(): return "You"
	if mates.size() == 1: return "You and " + mates[0]
	return "You, %s and %s" % [", ".join(mates.slice(0, -1)), mates[-1]]

func _allies_in() -> int:
	return allies().filter(func(seat: int) -> bool: return _last.survivors.has(seat)).size()

func allies() -> Array[int]:
	var own: Array[int] = teams()
	var found: Array[int] = []
	for i in own.size():
		if i + 1 != _player and own[i] == own[_player - 1]: found.append(i + 1)
	return found

func pauses_sim() -> bool:
	return true

func closes_placement_on_click() -> bool:
	return false

func confirm_leave() -> bool:
	return false

func leave_heading() -> String:
	return ""

func leave_question() -> String:
	return ""

func quit_question() -> String:
	return ""

func rematch_pending() -> bool:
	return false

func friend_wants_rematch() -> bool:
	return false

func rematch_line() -> String:
	return ""

func can_play_again() -> bool:
	return true

func play_again() -> void:
	pass

func teammate() -> int:
	return 0

func can_ping() -> bool:
	return false

func take_pings() -> Array[Dictionary]:
	return []

func bot_players() -> Array[int]:
	return bots

func teams() -> Array[int]:
	return _team_ids.duplicate() if _team_ids.size() == bots.size() + 1 else MatchSettings.teams(1, bots.size())

func take_rematch() -> int:
	return -1

func can_restart() -> bool:
	return true

func over() -> bool:
	return _last.over

func leave() -> void:
	pass

# A stopped pump's completed notes still file their hash rows, so a leave keeps the last one; nothing else is read from them.
func stop() -> void:
	pump.stop()
	if not pump.failure().is_empty(): return
	for note: SimPump.Note in pump.drain():
		_file_row(note)
		_keep(note)

func detach() -> void:
	pass

func _seats() -> Array:
	var seats: Array = _factions.keys()
	seats.sort()
	return seats

func match_header() -> Dictionary:
	var factions: Array = _seats().map(func(seat: int) -> String: return _factions[seat])
	return {"mode": "offline", "factions": factions, "teams": teams(), "bots": []}

func match_log() -> Dictionary:
	var filed: Dictionary = record()
	var logged: Dictionary = match_header().merged({"commands": Lockstep.log_lines(filed.commands), "record": filed})
	if not _failure.is_empty(): logged.end = "sim pump failed: " + _failure
	return logged
