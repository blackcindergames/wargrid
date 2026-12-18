extends RefCounted

const PROTOCOL: int = 4
const MAX_FRAME_BYTES: int = 65536
const MAX_SAFE_INT: float = 9007199254740992.0
# The relay's largest room; seat numbers index per-seat tables such as the player colours.
const MAX_SEATS: int = 8
const _INT_FIELDS := {
	"hello": ["protocol"], "welcome": ["seat"], "start": ["delay", "seed"], "tick": ["seat", "tick"],
	"ping": ["t"], "pong": ["t"], "left": ["seat", "after_tick"], "error": [], "over": [], "again": [],
	"joined": ["seat"], "settings": [], "start_request": [], "pick": [],
}
const _REQUIRED := {
	"hello": ["protocol", "build", "match"], "welcome": ["seat", "match"], "start": ["seats", "delay", "seed", "settings"],
	"tick": ["seat", "tick", "commands"], "ping": ["t"], "pong": ["t"], "left": ["seat", "after_tick"], "error": ["reason"],
	"over": [], "again": [], "joined": ["seat"], "settings": ["settings"], "start_request": [], "pick": ["pick"],
}
const _COMMAND_INTS := ["tick", "player", "sequence", "builder_id", "building_id", "production_id", "source_id", "target_id"]

static var _lane_pattern: RegEx = RegEx.create_from_string("^[0-9a-f]{8}\\z")
static var _hash_pattern: RegEx = RegEx.create_from_string("^[0-9a-f]{16}\\z")

static func encode(message: Dictionary) -> String:
	return JSON.stringify(message, "", true, true)

static func tick_message(seat: int, tick: int, commands: Array, hash_entry: Variant) -> Dictionary:
	var message := {"type": "tick", "seat": seat, "tick": tick, "commands": commands}
	if hash_entry != null: message["hash"] = hash_entry
	return message

static func decode(text: String) -> Dictionary:
	if text.to_utf8_buffer().size() > MAX_FRAME_BYTES: return _fail("frame too large")
	var json := JSON.new()
	if json.parse(text) != OK: return _fail("not json")
	var parsed: Variant = json.data
	if parsed is not Dictionary: return _fail("not an object")
	var message: Dictionary = parsed
	var type: Variant = message.get("type")
	if type is not String or not _REQUIRED.has(type): return _fail("unknown type")
	for key: Variant in _REQUIRED[type]:
		if not message.has(key): return _fail("missing " + key)
	for key: Variant in _INT_FIELDS[type]:
		if not _to_int(message, key): return _fail("non-integer " + key)
	if type == "pick" and message.pick is not Dictionary: return _fail("invalid pick")
	if (type == "again" or type == "pick") and message.has("seat") and not _to_int(message, "seat"): return _fail("non-integer seat")
	if type == "error" and message.reason is not String: return _fail("non-string reason")
	if type == "welcome" and (message.match is not String or message.seat < 1 or message.seat > MAX_SEATS): return _fail("invalid welcome")
	if (type == "welcome" or type == "hello" or type == "settings") and not _room_shape_ok(message): return _fail("invalid capacity")
	if type == "start" and not _ints_in(message, "seats"): return _fail("non-integer seats")
	if type == "start_request" and message.has("seats") and not (_ints_in(message, "seats") and _seats_ordered(message.seats)): return _fail("invalid seats")
	if (type == "start" or type == "hello" or type == "welcome" or type == "settings") and message.has("settings") and message.settings is not Dictionary: return _fail("invalid settings")
	if type == "over" and message.has("final") and not _valid_hash(message.final, true): return _fail("invalid final")
	if type == "tick" and not _tick_extras(message): return _fail("invalid tick message")
	return {"ok": true, "error": "", "message": message}

static func _room_shape_ok(message: Dictionary) -> bool:
	var capacity: int = MAX_SEATS
	if message.has("capacity"):
		if not _to_int(message, "capacity") or message.capacity < 2 or message.capacity > 3: return false
		capacity = message.capacity
	if message.get("type") != "welcome" or not message.has("seats"): return true
	if not _ints_in(message, "seats") or message.seats.size() > capacity: return false
	return _seats_ordered(message.seats) and message.seats.has(message.seat)

# A start names the host and the seat that plays it, on top of the ordering every seat list keeps.
static func start_seats_ok(seats: Array, local: int) -> bool:
	return _seats_ordered(seats) and seats.has(1) and seats.has(local)

static func _seats_ordered(seats: Array) -> bool:
	if seats.is_empty(): return false
	for i: int in seats.size():
		if seats[i] < 1 or seats[i] > MAX_SEATS or (i > 0 and seats[i] <= seats[i - 1]): return false
	return true

static func _fail(reason: String) -> Dictionary:
	return {"ok": false, "error": reason, "message": {}}

static func _to_int(container: Variant, key: Variant) -> bool:
	var value: Variant = container[key]
	if value is int: return true
	if value is not float or absf(value) > MAX_SAFE_INT or value != floorf(value): return false
	container[key] = int(value)
	return true

static func _ints_in(container: Dictionary, key: String) -> bool:
	var list: Variant = container[key]
	if list is not Array: return false
	for i: int in list.size():
		if not _to_int(list, i): return false
	return true

static func _tick_extras(message: Dictionary) -> bool:
	if message.commands is not Array: return false
	for command: Variant in message.commands:
		if command is not Dictionary or command.get("type") is not String: return false
		for key: Variant in _COMMAND_INTS:
			if command.has(key) and not _to_int(command, key): return false
		for key: String in ["entity_ids", "origin"]:
			if command.has(key) and not _ints_in(command, key): return false
	return not message.has("hash") or _valid_hash(message.hash, false)

static func _valid_hash(entry: Variant, ending: bool) -> bool:
	if entry is not Dictionary or not entry.has("tick") or not _to_int(entry, "tick"): return false
	if entry.get("value") is not String or not _hash_pattern.search(entry.value): return false
	if ending or entry.has("cmds"):
		if entry.get("cmds") is not String or not _hash_pattern.search(entry.cmds): return false
	if entry.has("lanes"):
		if entry.lanes is not Dictionary or entry.lanes.size() != 4: return false
		for key: String in ["units", "buildings", "players", "world"]:
			if entry.lanes.get(key) is not String or not _lane_pattern.search(entry.lanes[key]): return false
	return true
