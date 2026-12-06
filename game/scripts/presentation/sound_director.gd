extends RefCounted

const Cues = preload("res://scripts/presentation/sound_cues.gd")
const Announcer = preload("res://scripts/presentation/announcer.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const UnitVoice = preload("res://scripts/presentation/unit_voice.gd")
const Visual = preload("res://scripts/presentation/visual_director.gd")
const MAX_PENDING := 120
const MAX_CONSUMED := 64
const FUNDS_ERROR := "Insufficient credits"

var _local_player: int
var _rng: RandomNumberGenerator
var _pending: Array[Dictionary] = []
var _consumed: Array[int] = []
var _queued: Array[Dictionary] = []
var _last_collected: int = -1
var _previous: Dictionary = {}
var _rows: RefCounted = ViewRows.new()
var _previous_rows: RefCounted = ViewRows.new()
var _previous_status: String = ""
var _has_previous: bool = false
var _last_shot: Dictionary = {}
var _last_play: Dictionary = {}
var _funds_rejected: bool = false
var _was_low_power: bool = false
var _tick: int = 0
var _view: Dictionary = {}
var _own_hit: Dictionary = {}
var _allied_hit: Dictionary = {}
var _caption: Dictionary = {}
# Ids with a death in the step being consumed: only they may be read from the last view.
var _died: Dictionary = {}
var announcer := Announcer.new()

func _init(local_player: int, rng: RandomNumberGenerator = null) -> void:
	_local_player = local_player
	_rng = rng
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()

func collect_step(tick: int, events: Array[Dictionary], results: Array[Dictionary]) -> void:
	if tick <= _last_collected: return
	_last_collected = tick
	_pending.append({"tick": tick, "events": events.duplicate(true), "results": results.duplicate(true)})
	if _pending.size() > MAX_PENDING: _pending.pop_front()

func collected_ticks() -> Array[int]:
	var ticks: Array[int] = []
	for step: Dictionary in _pending: ticks.append(step.tick)
	return ticks

func consumed_ticks() -> Array[int]:
	return _consumed

func pending_step(index: int) -> Dictionary:
	return _pending[index]

# A local refusal's sound: "error" beeps, "funds" asks for the voice, "disabled" clicks short and asks for it (3-8).
func rejected(sound: String) -> void:
	if sound in ["error", "disabled"]: _queued.append(ui_request(sound))
	if sound in ["funds", "disabled"]: _funds_rejected = true

# Simulation refusals keep their raw words until P2.3a2, so their sound is read off them.
static func refusal_sound(error: String) -> String:
	return "funds" if error == FUNDS_ERROR else "error"

func update(state: Dictionary) -> Array[Dictionary]:
	var requests: Array[Dictionary] = _queued.duplicate()
	_queued.clear()
	var current: Dictionary = _records(state)
	var teams: Dictionary = _teams(state)
	_tick = state.get("tick", 0)
	_view = state
	_rows = state.units
	var match_state: Variant = state.get("match")
	var status: String = match_state.status if match_state is Dictionary else ""
	if _has_previous:
		for step: Dictionary in _pending:
			_consume(step, current, teams, requests)
			_consumed.append(step.tick)
		if _consumed.size() > MAX_CONSUMED: _consumed = _consumed.slice(-MAX_CONSUMED)
		_placements(current, status, requests)
		_triggers(state, current, status)
	if _funds_rejected: _announce("insufficient_funds", _tick)
	_funds_rejected = false
	# No caption over the result card.
	if status in ["won", "draw"]: _caption = {}
	_was_low_power = _low_power(state)
	_pending.clear()
	for id: Variant in _last_shot.keys():
		if not current.has(id) and _rows.index_of(id) == -1:
			_last_shot.erase(id)
			_last_play.erase(id)
	_previous = current
	_previous_rows = _rows
	_previous_status = status
	_has_previous = true
	return requests

func order_voice(payload: Dictionary, busy: bool) -> String:
	var line: String = UnitVoice.ORDER_LINE.get(payload.get("type"), "")
	if busy or line.is_empty(): return ""
	for id: int in UnitVoice.speakers(payload):
		var i: int = _rows.index_of(id)
		if i == -1 or _rows.owner[i] != _local_player: continue
		var role: String = UnitVoice.role(_rows.kinds[_rows.kind[i]])
		if line in UnitVoice.LINES[role]: return UnitVoice.path(role, line, _rng.randi_range(1, UnitVoice.VARIANTS))
	return ""

func reset() -> void:
	_pending.clear()
	_queued.clear()
	_consumed.clear()
	_last_shot.clear()
	_last_play.clear()
	_own_hit = {}
	_allied_hit = {}
	_caption = {}
	_tick = 0
	_view = {}
	announcer.clear()
	_funds_rejected = false
	_was_low_power = false
	_previous = {}
	_previous_rows = ViewRows.new()
	_rows = ViewRows.new()
	_previous_status = ""
	_has_previous = false
	_last_collected = -1

func _records(state: Dictionary) -> Dictionary:
	var records: Dictionary = {}
	for building: Dictionary in state.get("buildings", []):
		if not building.get("ghost", false): records[building.id] = _building_record(building)
	return records

static func _building_record(building: Dictionary) -> Dictionary:
	var footprint: Vector2i = Registry.kind(building.kind).get("footprint", Vector2i.ONE)
	return {"kind": building.kind, "owner": building.owner, "position": Vector2(building.origin[0], building.origin[1]) + Vector2(footprint) / 2.0, "tier": 0, "building": true, "completed": building.get("completed", true), "hole": building.has("rebuild"), "site": building.has("hole_id"), "queue": building.get("queue", [])}

func _lookup(id: int, current: Dictionary) -> Dictionary:
	if current.has(id): return current[id]
	var unit: Dictionary = _unit_record(_rows, id)
	if not unit.is_empty(): return unit
	# An object that left the view without dying went into fog (P22).
	if not _died.has(id): return {}
	if _previous.has(id): return _previous[id]
	return _unit_record(_previous_rows, id)

# The kind is read through the rows' own table: its indices differ between ticks.
func _unit_record(rows: RefCounted, id: int) -> Dictionary:
	var i: int = rows.index_of(id)
	if i == -1: return {}
	return {"kind": rows.kinds[rows.kind[i]], "owner": rows.owner[i], "position": Vector2(rows.x[i], rows.y[i]), "tier": rows.tier[i], "building": false, "completed": true, "hole": false, "site": false, "queue": []}

func _consume(step: Dictionary, current: Dictionary, teams: Dictionary, requests: Array[Dictionary]) -> void:
	_died = {}
	for event: Dictionary in step.events:
		if event.type == "death": _died[event.object_id] = true
	for event: Dictionary in step.events:
		if event.type == "shot": _shot(event, current, teams, requests)
		elif event.type == "impact": _impact(event, current, teams, requests)
		elif event.type == "death": _death(event, current, requests)
		elif event.type == "intercept": _intercept(event, current, requests)
		elif event.type == "salvage": _salvage(event, current, requests)
	for result: Dictionary in step.results:
		if result.player != _local_player or result.ok: continue
		if result.error == FUNDS_ERROR: _announce("insufficient_funds", result.tick)
		else: requests.append(ui_request("error"))

# Any building that is not a rebuild hole, defences included (not `counts_for_victory`); an ally is on the local team.
func _base_hit(record: Dictionary, teams: Dictionary, allied: bool) -> bool:
	if record.is_empty() or not record.building or record.hole: return false
	if not allied: return record.owner == _local_player
	return record.owner != _local_player and teams.has(record.owner) and teams.get(record.owner) == teams.get(_local_player)

func _own_base(id: int, current: Dictionary) -> bool:
	return _base_hit(_lookup(id, current), {}, false)

# The pump copies the target's row onto the shot: a site can be placed, hit and gone between two displayed views.
func _base_attack(event: Dictionary, current: Dictionary, teams: Dictionary) -> void:
	_alert_for(_building_record(event.target_building) if event.has("target_building") else _lookup(event.target_id, current), event.tick, teams)

func _alert_for(target: Dictionary, tick: int, teams: Dictionary) -> void:
	var own: bool = _base_hit(target, teams, false)
	if not own and not _base_hit(target, teams, true): return
	var hit := {"tick": tick, "position": target.position}
	if own: _own_hit = hit
	else: _allied_hit = hit
	_announce("base_under_attack" if own else "allied_base_under_attack", tick, target.position)

# Where Space jumps: the own base while its voice is still fresh, else the newest hit, any age; null before the first.
func last_attack() -> Variant:
	if not _own_hit.is_empty() and _tick - _own_hit.tick < Announcer.COOLDOWN_TICKS.base_under_attack: return _own_hit.position
	var newest: Dictionary = _own_hit if _allied_hit.is_empty() or (not _own_hit.is_empty() and _own_hit.tick >= _allied_hit.tick) else _allied_hit
	return newest.get("position")

# The caption for the top-left feed since the last take: {line, text, priority, spot}, spot null when Space has nowhere to go.
func take_alert() -> Dictionary:
	var caption: Dictionary = _caption
	_caption = {}
	return caption

# A teammate's ping, so its tone gets a caption and Space a spot.
func ping(target: Vector2, tick: int) -> void:
	_announce("ping", tick, target)

# Within one refresh a caption gives way only to an equal or higher priority, as the feed does across refreshes.
func _announce(line: String, tick: int, spot: Variant = null, kind: String = "") -> void:
	announcer.request(line, tick)
	var priority: int = Announcer.PRIORITY[line]
	if not _caption.is_empty() and priority < _caption.priority: return
	var text: String = Announcer.CAPTIONS[line]
	if not kind.is_empty(): text += " · " + Registry.kind(kind).display_name
	_caption = {"line": line, "text": text, "priority": priority, "spot": spot}

# A travelling shot's impact sound and base alert wait for its `impact`; a hidden shooter's lands there too (P22 spec, Presentation).
func _shot(event: Dictionary, current: Dictionary, teams: Dictionary, requests: Array[Dictionary]) -> void:
	var attacker: Dictionary = _lookup(event.attacker_id, current)
	var weapon: String = "" if attacker.is_empty() else Cues.weapon_id(attacker.kind, attacker.tier)
	var travels: bool = Cues.travels(weapon, event)
	if not travels: _base_attack(event, current, teams)
	if event.splash or attacker.is_empty(): return
	var cue: String = Cues.shot_cue(weapon, Cues.faction(attacker.kind))
	var definition: Dictionary = Shared.WEAPONS.get(weapon, {})
	var last: int = _last_shot.get(event.attacker_id, -1000000)
	_last_shot[event.attacker_id] = event.tick
	if cue.is_empty(): return
	var new_burst: bool = event.tick - last > definition.delay_ticks + 1
	var held: bool = event.tick - _last_play.get(event.attacker_id, -1000000) < Cues.hold_ticks(cue)
	# shortcut: a hold starts even when the player drops the voice (cap, distance), so a shooter can stay silent up to one hold; feed slots back if that is heard.
	if (new_burst or not Cues.CUES[cue].get("burst", false)) and not held:
		_last_play[event.attacker_id] = event.tick
		requests.append(_world(cue, attacker.position))
	var target: Dictionary = _lookup(event.target_id, current)
	if not travels and event.get("impact", true) and not definition.affects.is_empty() and not target.is_empty(): requests.append(_world("impact", target.position))

# The boom sounds wherever the shot burst, if the player sees that spot; every building in the blast alerts unless its owner fired (Zero Hour Object.cpp:1970).
func _impact(event: Dictionary, current: Dictionary, teams: Dictionary, requests: Array[Dictionary]) -> void:
	var shooter: int = _lookup(event.attacker_id, current).get("owner", -1)
	for hit: Dictionary in event.victims:
		var struck: Dictionary = _building_record(hit.building) if hit.has("building") else _lookup(hit.id, current)
		if struck.get("owner", shooter) != shooter: _alert_for(struck, event.tick, teams)
	var point := Vector2(event.point[0], event.point[1])
	if Visual.lit(_view, point): requests.append(_world("impact", point))

func _intercept(event: Dictionary, current: Dictionary, requests: Array[Dictionary]) -> void:
	var defender: Dictionary = _lookup(event.defender_id, current)
	if not defender.is_empty(): requests.append(_world("laser", defender.position))

# Zero Hour plays its salvage sounds to the owning player only (sound type "player").
func _salvage(event: Dictionary, current: Dictionary, requests: Array[Dictionary]) -> void:
	var unit: Dictionary = _lookup(event.unit_id, current)
	if not unit.is_empty() and unit.owner == _local_player: requests.append(_world("salvage" if event.credits == 0 else "salvage_credits", unit.position))

func _death(event: Dictionary, current: Dictionary, requests: Array[Dictionary]) -> void:
	var dead: Dictionary = _lookup(event.object_id, current)
	if dead.is_empty(): return
	if _own_base(event.object_id, current): _announce("building_lost", event.tick, dead.position, dead.kind)
	var cue: String = Cues.death_cue(dead.kind, dead.building)
	var request: Dictionary = _world(cue, dead.position)
	if dead.building: request.sound = Cues.building_sound(dead.kind)
	var jitter: float = Cues.CUES[cue].jitter
	if jitter > 0.0: request.pitch = 1.0 + _rng.randf_range(-jitter, jitter)
	requests.append(request)

func _placements(current: Dictionary, status: String, requests: Array[Dictionary]) -> void:
	if status != "ongoing" or _previous_status != "ongoing": return
	for id: Variant in current:
		var record: Dictionary = current[id]
		if record.building and record.owner == _local_player and not record.hole and not record.site and not _previous.has(id):
			requests.append(ui_request("placement"))

func _world(cue: String, position: Vector2) -> Dictionary:
	return {"cue": cue, "sound": Cues.sound(cue), "pitch": Cues.pitch(cue), "position": position}

func ui_request(cue: String) -> Dictionary:
	return {"cue": cue, "sound": Cues.sound(cue), "pitch": Cues.pitch(cue), "position": null}

func _teams(state: Dictionary) -> Dictionary:
	var teams: Dictionary = {}
	for row: Dictionary in state.get("players", []): teams[row.id] = row.team
	return teams

func _low_power(state: Dictionary) -> bool:
	for row: Dictionary in state.get("players", []):
		if row.id == _local_player: return row.power_demand > row.power_supply
	return false

func _triggers(state: Dictionary, current: Dictionary, status: String) -> void:
	if status != "ongoing" and not (status == "won" and _previous_status == "ongoing"): return
	var tick: int = state.get("tick", 0)
	if status == "won":
		announcer.clear()
		announcer.request("victory" if state.match.winner == _teams(state).get(_local_player) else "defeat", tick)
		return
	if _previous_status != "ongoing": return
	if _low_power(state) and not _was_low_power: _announce("low_power", tick)
	for id: Variant in current:
		var record: Dictionary = current[id]
		if not record.building or record.owner != _local_player or not _previous.has(id): continue
		var before: Dictionary = _previous[id]
		if record.completed and not before.completed: _announce("construction_complete", tick, record.position, record.kind)
		var ready: String = _ready_kind(before, record)
		if not ready.is_empty(): _announce("unit_ready", tick, null, ready)

func _ready_kind(before: Dictionary, record: Dictionary) -> String:
	if before.queue.is_empty(): return ""
	var head: Dictionary = before.queue[0]
	for entry: Dictionary in record.queue:
		if entry.id == head.id: return ""
	for i: int in _rows.size():
		if _rows.owner[i] == _local_player and _rows.kinds[_rows.kind[i]] == head.kind and _previous_rows.index_of(_rows.id[i]) == -1: return head.kind
	return ""
