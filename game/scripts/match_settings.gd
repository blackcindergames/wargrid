extends RefCounted

const MapData = preload("res://scripts/simulation/map_data.gd")
const StartSpots = preload("res://scripts/simulation/start_spots.gd")
const Factions = preload("res://scripts/simulation/definitions/factions.gd")

# Listed smallest first (start count, then area): the launcher shows this order and defaults to the first.
const PLAY_MAPS := {"dry_wells": "Dry Wells", "broken_crown": "Broken Crown", "breakwater": "Breakwater", "flashpoint": "Flashpoint", "ashfall": "Ashfall"}
const TEST_MAP := "skirmish"
const NOT_IN_BUILD := "The host's map is not in your build"
const BAD_BOTS := "The host's bot setup is not valid"
const TOO_SMALL := "The host's map has too few starting places for this match"
const BAD_STARTS := "The host's start setup is not valid"
const BAD_PLAYERS := "The host's player setup is not valid"
const NO_PLAYER := "Protocol error: a start seat has no player"
const NO_ENEMY := "Protocol error: no bot plays against the humans"
# Picked when the match starts, so the lobby shows it as Random.
const RANDOM := "random"

static func map_path(id: String) -> String:
	return "res://data/maps/%s.json" % id

static func map_hash(path: String) -> String:
	# No .gitattributes, so a CRLF checkout must not make the hashes differ.
	return FileAccess.get_file_as_string(path).replace("\r", "").sha256_text()

static func for_map(id: String, bots: Array = []) -> Dictionary:
	var settings := {"map": id, "map_hash": map_hash(map_path(id))}
	if not bots.is_empty(): settings["bots"] = bots
	return settings

static func bot_players(settings: Dictionary) -> Array[int]:
	var players: Array[int] = []
	var rows: Variant = settings.get("bots", [])
	if rows is not Array: return players
	for row: Variant in rows:
		if row is Dictionary and typeof(row.get("player")) in [TYPE_INT, TYPE_FLOAT]: players.append(int(row.player))
	return players

# Offline bots may sit on either team (`bot_teams`, one per bot); without it every bot plays against the seats.
static func teams(seats: int, bot_count: int = 0, bot_teams: Array[int] = []) -> Array[int]:
	var result: Array[int] = []
	for seat in seats + bot_count: result.append(seat + 1 if bot_count == 0 else (1 if seat < seats else 2))
	if bot_teams.size() == bot_count:
		for i in bot_count: result[seats + i] = bot_teams[i]
	return result

# Human players by number, then the bots: `Skirmish.create` reads teams[player - 1]. A bot without a team is an enemy.
static func player_teams(seats: Array[int], bots: Array[int], bot_teams: Array[int] = []) -> Array[int]:
	var result: Array[int] = []
	for player in range(1, seats.size() + bots.size() + 1): result.append(player if bots.is_empty() else (1 if seats.has(player) else 2))
	for i in mini(bots.size(), bot_teams.size()): result[bots[i] - 1] = bot_teams[i]
	return result

# Online, the enemy bots number first, so a friend's slot made a bot renames none of them (user, 2026-12-14).
static func bot_order(bots: Array[int], bot_teams: Array[int]) -> Array[int]:
	var enemies: Array[int] = []
	var allies: Array[int] = []
	for i in bots.size(): (allies if bot_teams[i] == 1 else enemies).append(bots[i])
	enemies.append_array(allies)
	return enemies

# Validated settings only: one per bot row, 2 where the row names no team (rows from older builds).
static func bots_teams(settings: Dictionary) -> Array[int]:
	var result: Array[int] = []
	for row: Dictionary in settings.get("bots", []): result.append(int(row.get("team", 2)))
	return result

# The seats a room holds: those present plus the lowest free numbers up to its capacity, as the relay admits them.
static func reserved_seats(present: Array[int], capacity: int) -> Array[int]:
	var result: Array[int] = present.duplicate()
	var next: int = 1
	while result.size() < capacity:
		if not result.has(next): result.append(next)
		next += 1
	result.sort()
	return result

static func refusal(settings: Dictionary, seats: Array = [1, 2]) -> String:
	var id: Variant = settings.get("map")
	if not id is String or not _valid_id(id) or not FileAccess.file_exists(map_path(id)): return NOT_IN_BUILD
	var theirs: Variant = settings.get("map_hash")
	if not theirs is String or theirs != map_hash(map_path(id)): return "Your copy of %s differs from the host's" % PLAY_MAPS.get(id, id)
	# Key presence, not a null value: a crafted "bots": null would pass and break the start.
	var spots: Array = MapData.load(map_path(id)).starts.map(func(start: Dictionary) -> int: return int(start.seat))
	var reason: String = _bots_refusal(settings.bots, seats) if settings.has("bots") else ""
	if reason.is_empty() and settings.has("chosen"): reason = _starts_refusal(settings.chosen, seats + bot_numbers(seats, settings.get("bots", []).size()), spots)
	if reason.is_empty() and settings.has("players"): reason = _players_refusal(settings.players, seats)
	if not reason.is_empty(): return reason
	if seats.size() + settings.get("bots", []).size() > spots.size(): return TOO_SMALL
	return ""

# Not part of `refusal`: in the lobby, seats [1, 3] without a bot are a legal waiting state.
static func seat_without_player(seats: Array, settings: Dictionary) -> bool:
	var players: int = seats.size() + bot_players(settings).size()
	return seats.any(func(seat: int) -> bool: return seat > players)

# Not part of `refusal`: in the lobby, a converted slot's bot before any enemy bot is a legal waiting state.
static func no_enemy(settings: Dictionary) -> bool:
	return settings.has("bots") and not bots_teams(settings).has(2)

# Bots take the lowest numbers that are not seats.
static func bot_numbers(seats: Array, count: int) -> Array[int]:
	var result: Array[int] = []
	var next: int = 1
	while result.size() < count:
		if not seats.has(next): result.append(next)
		next += 1
	return result

static func _bots_refusal(rows: Variant, seats: Array) -> String:
	if rows is not Array or rows.is_empty(): return BAD_BOTS
	var free: Array[int] = bot_numbers(seats, rows.size())
	for i: int in rows.size():
		var row: Variant = rows[i]
		if row is not Dictionary or not Factions.FACTIONS.has(row.get("faction")): return BAD_BOTS
		var player: Variant = row.get("player")
		if typeof(player) not in [TYPE_INT, TYPE_FLOAT] or player != free[i]: return BAD_BOTS
		var team: Variant = row.get("team", 2)
		if typeof(team) not in [TYPE_INT, TYPE_FLOAT] or (team != 1 and team != 2): return BAD_BOTS
	return ""

# Display rows, one per human seat at most; a bad faction would crash the guest's row text.
static func _players_refusal(rows: Variant, seats: Array) -> String:
	if rows is not Array: return BAD_PLAYERS
	var players: Dictionary = {}
	for row: Variant in rows:
		if row is not Dictionary or not _taken(players, row.get("player"), seats): return BAD_PLAYERS
		var faction: Variant = row.get("faction")
		if faction is not String or not (Factions.FACTIONS.has(faction) or faction == RANDOM): return BAD_PLAYERS
	return ""

# Players and the host's bots choose; a start is chosen at most once.
static func _starts_refusal(chosen: Variant, allowed: Array, seats: Array) -> String:
	if chosen is not Array: return BAD_STARTS
	var used: Dictionary = {}
	var players: Dictionary = {}
	for row: Variant in chosen:
		if row is not Dictionary or not _taken(players, row.get("player"), allowed) or not _taken(used, row.get("start"), seats): return BAD_STARTS
	return ""

static func _taken(used: Dictionary, value: Variant, allowed: Array) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or value != floorf(value) or not allowed.has(int(value)) or used.has(int(value)): return false
	used[int(value)] = true
	return true

# Validated settings only: by player number, 0 where the rule places the player.
static func chosen_starts(settings: Dictionary, count: int) -> Array[int]:
	var result: Array[int] = []
	result.resize(count)
	result.fill(0)
	for row: Dictionary in settings.get("chosen", []):
		if int(row.player) <= count: result[int(row.player) - 1] = int(row.start)
	return result

# Seats, bots and teams ride along so a report replays without hand-typed flags.
static func report_fields(id: String, match_seed: int, chosen: Array[int], seats: Array[int] = [1, 2], bots: Array = [], team_ids: Array[int] = []) -> Dictionary:
	var bot_ids: Array[int] = []
	for row: Dictionary in bots: bot_ids.append(int(row.player))
	var by_player: Array[int] = team_ids if not team_ids.is_empty() else player_teams(seats, bot_ids)
	return {"map": id, "seed": match_seed, "starts": chosen, "seats": seats, "bots": bots, "teams": by_player}

# Settings may carry the chosen starts of players and bots; the rest follow the fill rule.
static func starts(id: String, match_seed: int, team_ids: Array[int] = [1, 2], settings: Dictionary = {}) -> Array[int]:
	# The test map keeps seat N on start N so pinned traces hold.
	if id == TEST_MAP: return []
	return StartSpots.assign(MapData.load(map_path(id)), match_seed, team_ids, chosen_starts(settings, team_ids.size()))

static func _valid_id(id: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^[a-z0-9_]{1,32}$")
	return pattern.search(id) != null
