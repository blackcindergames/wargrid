extends RefCounted

# The player wording table over the simulation's refusal texts (P2.3a2; design Appendix A, owner words 2026-12-10).

const Announcer = preload("res://scripts/presentation/announcer.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const OnlineDriver = preload("res://scripts/match/online_driver.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")

const IMPOSSIBLE := "Order not possible"
const FUNDS := "Insufficient credits"
const PREREQUISITE := "Missing completed prerequisite"
# Also the answer to walkable ground none of the ordered units can reach (owner, 2026-12-10).
const UNREACHABLE := "Target must be walkable and within map"
const FOUNDATION := "Missing owned foundation"
# A cancelled queue entry and a site, finished before the order ran (owner, 2026-12-10).
const FINISHED := "Already finished"

const WORDS := {
	"Production queue full": "Queue full",
	"Unit is inside a transport": "Unit is inside a transport",
	"Attack requires armed units": "No armed units selected",
	"Target out of range": "Out of range",
	"Target outside map": "Outside the map",
	UNREACHABLE: "Cannot move there",
	"Container is full": "No room inside",
	"Foundation is being rebuilt": "Already being rebuilt",
	"Source is empty": "Supply pile is empty",
	"Missing supply source": "Supply pile is empty",
	"Target not visible": "Cannot see that target",
	OnlineDriver.TOO_MANY_ORDERS: "Too many orders at once",
	"Choose homogeneous collector selection": "Select only collectors",
}

# Valid at the click, impossible on arrival: [the order's object, words once it is gone, words while it is still in view].
const OVERTAKEN := {
	"Missing entity or wrong owner": ["entity_ids", "", IMPOSSIBLE],
	"No units left": ["entity_ids", "", IMPOSSIBLE],
	"Invalid attack target": ["target_id", "", "Cannot attack that"],
	"Invalid owned defence": ["building_id", "", IMPOSSIBLE],
	"Cannot enter this container": ["target_id", "", "Cannot go in there"],
	"Cannot unload this container": ["target_id", "", "Cannot unload that"],
	"Missing producer": ["building_id", "", IMPOSSIBLE],
	"Invalid builder": ["builder_id", "", IMPOSSIBLE],
	"Invalid builder or building kind": ["builder_id", "", IMPOSSIBLE],
	FOUNDATION: ["building_id", "", IMPOSSIBLE],
	"Missing production entry": ["", FINISHED, ""],
	"Match ended": ["", "", ""],
}

const CANNOT_BE_CAUSED := ["Invalid tick, player or sequence", "Sequence must increase", "Unsupported command type", "Expected integer origin", "Expected nonempty entity array", "Invalid or duplicate entity ID", "Expected two target coordinates", "Target coordinates must be finite", "Target coordinates must be numbers", "Gather requires collectors", "Unit cannot be commanded", "Player has no economy", "Economic command unavailable", "Choose a faction first", "Match has not started", "Unknown faction", "Faction already chosen", "Producer cannot build that unit", "Invalid owned completed producer", "Invalid owned producer", "Invalid group_speed"]

static func covers(raw: String) -> bool:
	return WORDS.has(raw) or OVERTAKEN.has(raw) or _placement(raw) or raw in [FUNDS, PREREQUISITE] or _cannot_be_caused(raw)

# The words with no click facts: empty for a silent row, the text itself for one the table does not cover (local hints come worded).
static func line(raw: String) -> String:
	if WORDS.has(raw): return WORDS[raw]
	if OVERTAKEN.has(raw): return OVERTAKEN[raw][1]
	if _placement(raw): return HudModel.placement_reason(Construction.SITE_CAUSES.get(raw, raw))
	if raw == FUNDS: return Announcer.CAPTIONS.insufficient_funds
	if raw == PREREQUISITE or _cannot_be_caused(raw): return IMPOSSIBLE
	return raw

# Overtaken rows make no sound of their own at the due tick: only the view can say whether the order was overtaken.
static func overtaken(raw: String) -> bool:
	return OVERTAKEN.has(raw)

# A simulation refusal as the player hears and reads it: {line, neutral, sound}; an empty line is silent.
static func answer(raw: String, command: Dictionary, view: Dictionary) -> Dictionary:
	if OVERTAKEN.has(raw):
		var row: Array = OVERTAKEN[raw]
		if raw == FOUNDATION and HudModel.building(view, command.get("building_id", -1)).get("completed", false): return _said(FINISHED, true, "")
		if row[0].is_empty() or _gone(view, command, row[0]): return _said(row[1], true, "")
		return _said(row[2], false, "error")
	if raw == FUNDS: return _said(line(raw), false, "funds")
	if raw == PREREQUISITE: return _said(_needs(command, view), false, "error")
	return _said(line(raw), false, "error")

static func _said(words: String, neutral: bool, sound: String) -> Dictionary:
	return {"line": words, "neutral": neutral, "sound": sound}

static func _placement(raw: String) -> bool:
	return HudModel.PLACEMENT_REASONS.has(Construction.SITE_CAUSES.get(raw, raw))

static func _cannot_be_caused(raw: String) -> bool:
	return raw in CANNOT_BE_CAUSED or raw.begins_with("Missing field: ") or (raw.begins_with("Invalid ") and raw.count(" ") == 1) or raw.ends_with(" must be an integer")

# With no object in the command the view cannot show it gone, so the row keeps its words.
static func _gone(view: Dictionary, command: Dictionary, field: String) -> bool:
	if not command.has(field): return false
	var ids: Array = command[field] if command[field] is Array else [command[field]]
	return not ids.is_empty() and ids.all(func(id: Variant) -> bool: return view.units.index_of(id) == -1 and HudModel.building(view, id).is_empty())

static func _needs(command: Dictionary, view: Dictionary) -> String:
	var kind: String = command.get("building_kind", HudModel.building(view, command.get("building_id", -1)).get("kind", ""))
	var needs: String = Registry.kind(kind).get("prerequisite", "")
	return IMPOSSIBLE if needs.is_empty() else "Needs %s" % Registry.kind(needs).display_name
