extends RefCounted

const Supply = preload("res://scripts/simulation/supply_collection.gd")
const Production = preload("res://scripts/simulation/production.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Projectiles = preload("res://scripts/simulation/projectiles.gd")
const Containers = preload("res://scripts/simulation/containers.gd")
const RebuildHoles = preload("res://scripts/simulation/rebuild_holes.gd")
const Horde = preload("res://scripts/simulation/horde.gd")
const Salvage = preload("res://scripts/simulation/salvage.gd")
const Locomotion = preload("res://scripts/simulation/locomotion.gd")
const Allocation = preload("res://scripts/simulation/destination_allocation.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const RouteStraightener = preload("res://scripts/simulation/route_straightener.gd")
const Profiler = preload("res://scripts/debug/profiler.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Fog = preload("res://scripts/simulation/fog.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const HASH_RING_SIZE: int = 64
# Route cells stand in for searched cells, which AStarGrid2D does not report; sized so a 300-unit order drains in under twice the 8-request time.
const PATH_CELLS_PER_TICK: int = 384
const START_DELAY_TICKS: int = 2
# Zero Hour UnlookPersistDuration, 5 s at 30 ticks/s.
const FOG_PERSIST_TICKS: int = 150
# Online a click on the last picture showing a unit runs input delay + 2 ticks after the sighting, plus one tick of slack.
const FOG_ORDER_GRACE_TICKS: int = 7
const NOT_VISIBLE: String = "Target not visible"
# OpenRA Mobile.cs NearestMoveableCell searches 1 to 10 cells out.
const BLOCKED_TARGET_RADIUS: int = 10
var _navigation: RefCounted
var _fog: Fog
# Tests only: the full rebuild each tick costs a scan of every cell.
var _check_fog: bool = false
var _fog_next_id: int = 0
# Objects whose cell, viewer status or existence changed since the last vision pass.
var _fog_dirty: Dictionary = {}

var _players: Dictionary = {}
# Display only, outside the snapshot and the hash ring like bot memory.
var _match_stats: Dictionary = {}
var _buildings: Dictionary = {}
var _sources: Dictionary = {}
var _terrain_cells: Array[Vector2i] = []
var _terrain_cache: Array = []
var _terrain_cached: bool = false
var _view_maps: Dictionary = {}
var _command_results: Array[Dictionary] = []
var _next_production_id: int = 1
var _tick: int = 0
var _next_entity_id: int = 1
var _entities: Dictionary = {}
var _laser_ids: Array[int] = []
var _pending: Array[Dictionary] = []
var _path_queue: Array[int] = []
var _last_sequences: Dictionary = {}
var _combat_events: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _next_projectile_id: int = 1
var _match: Variant = null
var _combat_work: int = 0
var _defence_scans: int = 0
var _horde_checks: int = 0
var _chases: Dictionary = {}
var _scan_chases: int = 0
var _retaliations: int = 0
var _allocation_calls: int = 0
var _path_cells: int = 0
# Cell -> ground positions plus destinations there; open only while Combat.object_removed sends retaliators home.
var _reserved: Dictionary = {}
var _reserving: bool = false
# Tests only: the check pays the full scan the map saves.
var _check_reservations: bool = false
var _reservation_checks: int = 0
var _reservation_mismatches: int = 0
var _reservation_opens: int = 0
var _reserved_allocations: int = 0
var _navigation_builds: int = 0
var _navigation_version: int = 0
var _defeating: bool = false
var _defeat_repathed: bool = false
var _defeat_entity_id: int = 0
var _defeat_positions: Dictionary = {}
var _standing_grid: Dictionary = {}
var _units_removed: bool = false
var _crates: Array[Dictionary] = []
var _navigation_local: int = 0
var _map: Dictionary = {}
const RNG_SEED: int = 0x2545F491
var _rng: int = RNG_SEED
var _hash_ring := PackedInt64Array()
var _ring_on: bool = true

func _init(blocked_cells: Array[Vector2i] = [], size: Vector2i = Navigation.SIZE) -> void:
	_hash_ring.resize(HASH_RING_SIZE)
	_navigation = Navigation.new(blocked_cells, size)
	_fog = Fog.new(size, FOG_PERSIST_TICKS, FOG_ORDER_GRACE_TICKS)
	for cell: Variant in _navigation.snapshot().blocked_cells:
		_terrain_cells.append(Vector2i(cell[0],cell[1]))

func next_random() -> int:
	var x: int = _rng
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= x >> 17
	x ^= (x << 5) & 0xFFFFFFFF
	_rng = x
	return x

func map_data() -> Dictionary:
	return _map

func add_player(player: int, credits: int, controller: String = "human", team: int = 0) -> Dictionary:
	if controller != "human" and controller != "ai": return {"ok": false, "error": "Invalid controller"}
	if player <= 0 or credits < 0 or _players.has(player) or team < 0:
		return {"ok": false, "error": "Invalid or duplicate player"}
	_players[player] = {"id":player,"credits":credits,"controller":controller,"team":team if team > 0 else player}
	_match_stats[player] = {"units_built": 0, "units_lost": 0, "buildings_lost": 0}
	_fog.team(team_of(player))
	return {"ok":true,"error":""}

func match_stats() -> Array[Dictionary]:
	var ids: Array = _match_stats.keys()
	ids.sort()
	var rows: Array[Dictionary] = []
	for id: int in ids:
		var row: Dictionary = {"player": id}
		row.merge(_match_stats[id])
		rows.append(row)
	return rows

func _count_built(owner: int, count: int) -> void:
	if _match_stats.has(owner): _match_stats[owner].units_built += count

# Called before remove_object, while the object is still in its table.
func _count_death(id: int) -> void:
	if _entities.has(id):
		if _match_stats.has(_entities[id].owner): _match_stats[_entities[id].owner].units_lost += 1
	elif _buildings.has(id):
		var building: Dictionary = _buildings[id]
		if building.completed and not building.has("rebuild") and _match_stats.has(building.owner): _match_stats[building.owner].buildings_lost += 1

func team_of(player: int) -> int:
	return _players[player].team if _players.has(player) else 0

func spawn(owner: int, position: Vector2, kind: String = "", occupied: Variant = null) -> int:
	if kind.is_empty(): kind = Registry.DEFAULT_SPAWN
	if Definitions.unit(kind).is_empty() or owner <= 0 or not _in_bounds(position) or (not Registry.air_kinds.has(kind) and not _navigation.is_walkable(position)):
		return -1
	var cell := Vector2i(position.floor())
	if not Registry.air_kinds.has(kind) and (occupied if occupied != null else occupied_cells()).has(cell): return -1
	var id: int = _next_entity_id
	_entities[id] = {"id": id, "owner": owner, "position": [position.x, position.y], "order": null, "status": "idle", "route": [], "destination": null, "kind":kind,"hp":CombatDefinitions.profile(kind).max_hp,"max_hp":CombatDefinitions.profile(kind).max_hp,"combat":CombatDefinitions.initial_combat(kind),"speed":0.0,"move_after":0,"heading":[1.0,0.0],"construction_id":null,"collection": {"enabled":false,"preferred_source_id":null,"target_id":null,"phase":"idle","remaining_ticks":0,"retry_tick":0,"cargo":0} if not Registry.collects(kind).is_empty() else null}
	_next_entity_id += 1
	if _entities[id].combat != null and _entities[id].combat.has("laser_scan_tick"): _laser_ids.append(id)
	if Registry.kind(kind).has("horde") and _entities[id].combat != null:
		_entities[id].combat.horde = 0
		_entities[id].combat.horde_tick = Horde.first_check(self,kind)
	return id

func occupied_cells() -> Dictionary:
	var cells: Dictionary = {}
	for unit: Dictionary in _entities.values():
		if Registry.air_kinds.has(unit.kind) or unit.has("container_id"): continue
		cells[_cell(unit.position)] = true
		if unit.destination != null: cells[_cell(unit.destination)] = true
	return cells

func start_match(players: Array[int]) -> Dictionary:
	return _begin_match(players, "ongoing")

func begin_setup(players: Array[int]) -> Dictionary:
	return _begin_match(players, "setup")

func _begin_match(players: Array[int], status: String) -> Dictionary:
	var ids: Array[int] = players.duplicate()
	ids.sort()
	if _match != null or ids.size() < 2 or ids.size() > 8 or ids[0] <= 0: return {"ok":false,"error":"Invalid match players"}
	var teams: Dictionary = {}
	for i in ids.size():
		if i > 0 and ids[i] == ids[i - 1]: return {"ok":false,"error":"Invalid match players"}
		if not _players.has(ids[i]) or (status == "ongoing" and not _survives(ids[i])): return {"ok":false,"error":"Player cannot start a match"}
		teams[team_of(ids[i])] = true
	if teams.size() < 2: return {"ok":false,"error":"Invalid match players"}
	_match = {"players":ids,"status":status,"winner":null,"ended_tick":null}
	return {"ok":true,"error":""}

func setup_seat(player: int, faction: String) -> void:
	var definition: Dictionary = Registry.faction(faction)
	var start: Dictionary = _map_start(player)
	_players[player].faction = faction
	spawn(player, Vector2(start.cell[0], start.cell[1]) + Vector2(0.5, 0.5), definition.start_unit)
	var origin: Array = start.slots[Registry.kind(definition.start_building).slot]
	var id: int = _next_entity_id
	_next_entity_id += 1
	var hp: int = CombatDefinitions.profile(definition.start_building).max_hp
	_buildings[id] = {"id":id,"owner":player,"kind":definition.start_building,"hp":hp,"max_hp":hp,"origin":[int(origin[0]),int(origin[1])],"completed":true,"work":0,"paid_cost":0,"builder_id":null,"approach":null,"queue":[],"active_collector_id":null}
	if Registry.can_rally(definition.start_building): _buildings[id].rally = Production.default_rally(self,definition.start_building,Vector2i(int(origin[0]),int(origin[1])))
	_replace_union(_union_cells())

func _map_start(player: int) -> Dictionary:
	for start: Dictionary in _map.starts:
		if int(start.seat) == player: return start
	return {}

func _survives(player: int) -> bool:
	for building: Dictionary in _buildings.values():
		if building.owner == player and Registry.kind(building.kind).counts_for_victory: return true
	return false

func _evaluate_match() -> void:
	for player: int in _match.players:
		if not _is_defeated(player) and not _survives(player): _defeat(player)
	var alive: Dictionary = {}
	for player: int in _match.players:
		if not _is_defeated(player): alive[team_of(player)] = true
	if alive.size() > 1: return
	_match.status = "draw" if alive.is_empty() else "won"
	_match.winner = alive.keys()[0] if alive.size() == 1 else null
	_match.ended_tick = _tick

func _is_defeated(player: int) -> bool:
	return _match != null and _match.get("defeated", []).has(player)

# Zero Hour kills what a defeated player still owns (Player.cpp:2075) and zeroes its money (:2102); the kills are not scored.
func _defeat(player: int) -> void:
	_defeating = true
	_defeat_repathed = false
	assert(_note_defeat_start())
	if not _match.has("defeated"): _match.defeated = []
	_match.defeated.append(player)
	var riders: Array[int] = []
	var tunnelled: Array[int] = []
	var others: Array[int] = []
	for id: int in _entities:
		if _entities[id].owner != player: continue
		if not _entities[id].has("container_id"): others.append(id)
		else: (riders if _entities.has(_entities[id].container_id) else tunnelled).append(id)
	var buildings: Array[int] = []
	for id: int in _buildings:
		if _buildings[id].owner == player: buildings.append(id)
	for ids: Array[int] in [riders, tunnelled, others, buildings]:
		ids.sort()
		for id: int in ids:
			if not _entities.has(id) and not _buildings.has(id): continue
			_combat_events.append({"type": "death", "tick": _tick, "object_id": id})
			remove_object(id)
	_projectiles = _projectiles.filter(func(row: Dictionary) -> bool: return row.owner != player)
	_players[player].credits = 0
	_defeating = false
	assert(_defeat_repath_held())

func match_over() -> bool:
	return _match != null and _match.status in ["won","draw"]

func survivors() -> Array[int]:
	var found: Array[int] = []
	if _match == null: return found
	# Nobody is defeated before the match starts.
	if _match.status == "setup":
		found.assign(_match.players)
		return found
	for player: int in _match.players:
		if not _is_defeated(player) and _survives(player): found.append(player)
	return found

func check_command(command: Dictionary) -> String:
	return "Match ended" if match_over() else _validate(command)

func issue_command(command: Dictionary) -> Dictionary:
	var error: String = check_command(command)
	if not error.is_empty():
		return {"ok":false,"error":error}
	var normalized := {"tick":command.tick,"player":command.player,"sequence":command.sequence,"type":command.type}
	for key: Variant in _payload_fields(command.type):
		normalized[key] = command[key].duplicate(true) if command[key] is Array else command[key]
	if normalized.has("target"):
		normalized.target = [float(command.target[0]),float(command.target[1])]
	if command.get("group_speed",false): normalized.group_speed = true
	_pending.append(normalized)
	_last_sequences[command.player] = command.sequence
	return {"ok":true,"error":""}

func _payload_fields(type: String) -> Array:
	match type:
		"move": return ["entity_ids","target"]
		"stop": return ["entity_ids"]
		"build": return ["builder_id","building_kind","origin"]
		"resume_build": return ["builder_id","building_id"]
		"cancel_build": return ["building_id"]
		"produce": return ["building_id","unit_kind"]
		"cancel_production": return ["building_id","production_id"]
		"set_rally": return ["building_id","target"]
		"choose_faction": return ["faction"]
		"gather": return ["entity_ids","source_id"]
		"attack": return ["entity_ids","target_id"]
		"attack_move": return ["entity_ids","target"]
		"enter": return ["entity_ids","target_id"]
		"unload": return ["target_id"]
		"defence_attack": return ["building_id","target_id"]
		"ping": return ["target"]
	return []

func _validate(command: Dictionary, due: bool = false) -> String:
	for key: String in ["tick","player","sequence","type"]:
		if not command.has(key): return "Missing field: " + key
	for key: String in ["tick","player","sequence"]:
		if typeof(command[key]) != TYPE_INT: return key + " must be an integer"
	if (not due and command.tick < _tick) or command.player <= 0 or command.sequence < 0:
		return "Invalid tick, player or sequence"
	if not due and command.sequence <= _last_sequences.get(command.player,-1): return "Sequence must increase"
	if typeof(command.type) != TYPE_STRING or _payload_fields(command.type).is_empty(): return "Unsupported command type"
	if command.has("group_speed") and (typeof(command.group_speed) != TYPE_BOOL or not command.type in ["move","attack","attack_move"]): return "Invalid group_speed"
	var setup_error: String = _setup_error(command)
	if not setup_error.is_empty(): return setup_error
	var fields: Array = _payload_fields(command.type)
	for key: Variant in fields:
		if not command.has(key): return "Missing field: " + key
	for key: String in ["builder_id","building_id","production_id","source_id","target_id"]:
		if fields.has(key) and (typeof(command[key]) != TYPE_INT or command[key] <= 0): return "Invalid " + key
	for key: String in ["building_kind","unit_kind"]:
		if fields.has(key) and typeof(command[key]) != TYPE_STRING: return "Invalid " + key
	if fields.has("origin"):
		if not command.origin is Array or command.origin.size() != 2: return "Expected integer origin"
		for coordinate: Variant in command.origin:
			if typeof(coordinate) != TYPE_INT: return "Expected integer origin"
	var live: Array = []
	if fields.has("entity_ids"):
		if not command.entity_ids is Array or command.entity_ids.is_empty(): return "Expected nonempty entity array"
		var seen: Dictionary = {}
		for id: Variant in command.entity_ids:
			if typeof(id) != TYPE_INT or id <= 0 or seen.has(id): return "Invalid or duplicate entity ID"
			seen[id] = true
		var found: Variant = _live_ids(command.player,command.entity_ids)
		if found is String: return found
		live = found
		if live.is_empty(): return "No units left" if due else "Missing entity or wrong owner"
		var usable: Array = _commandable(live)
		if usable.is_empty(): return "Unit cannot be commanded" if live.any(func(id: int) -> bool: return _entities[id].has("hole_id")) else "Unit is inside a transport"
		live = usable
	if command.type in ["move","ping"]: return _validate_target(command,due,live)
	if command.type in ["stop","choose_faction"]: return ""
	if command.type == "enter": return Containers.enter_error(self,command,live)
	if command.type == "unload": return Containers.unload_error(self,command)
	if command.type == "defence_attack": return Combat.defence_attack_error(self,command)
	if command.type in ["attack","attack_move"]:
		if command.type == "attack_move": return _validate_target(command,due,live)
		if _armed(live).is_empty(): return "Attack requires armed units"
		var outcome: String = order_visibility(command.player,command.target_id)
		if outcome == "hidden" and team_of(command.player) > 0: return NOT_VISIBLE
		return "" if outcome == "ghost" or Combat.valid_target(self,command.player,command.target_id) else "Invalid attack target"
	if not _players.has(command.player): return "Player has no economy"
	# Due builds are checked once by Construction.place, which reuses that preview grid.
	if command.type == "build": return "" if due else preview_build(command.player,command.builder_id,command.building_kind,Vector2i(command.origin[0],command.origin[1])).error
	if command.type == "resume_build":
		if not _entities.has(command.builder_id) or _entities[command.builder_id].owner != command.player or not Registry.is_builder(_entities[command.builder_id].kind) or _entities[command.builder_id].has("hole_id"): return "Invalid builder"
		if _entities[command.builder_id].has("container_id"): return "Unit is inside a transport"
	if command.type in ["resume_build","cancel_build"]:
		if not _buildings.has(command.building_id) or _buildings[command.building_id].owner != command.player or _buildings[command.building_id].completed: return "Missing owned foundation"
		if command.type == "resume_build":
			if RebuildHoles.being_rebuilt(self,_buildings[command.building_id]): return "Foundation is being rebuilt"
			return Construction.resume(self,command).error
		return ""
	if command.type == "set_rally":
		if not _buildings.has(command.building_id): return "Missing producer"
		var producer: Dictionary = _buildings[command.building_id]
		if producer.owner != command.player or not Registry.can_rally(producer.kind): return "Invalid owned producer"
		return _validate_target(command,due,live)
	if command.type in ["produce","cancel_production"]:
		if not _buildings.has(command.building_id): return "Missing producer"
		var building: Dictionary = _buildings[command.building_id]
		if building.owner != command.player or not building.completed: return "Invalid owned completed producer"
		if command.type == "cancel_production":
			for entry: Variant in building.queue:
				if entry.id == command.production_id: return ""
			return "Missing production entry"
		var definition: Dictionary = Definitions.unit(command.unit_kind)
		if definition.is_empty() or not Registry.kind(building.kind).get("produces", []).has(command.unit_kind): return "Producer cannot build that unit"
		if not _has_prerequisite(command.player,Definitions.building(building.kind).prerequisite): return "Missing completed prerequisite"
		if building.queue.size() >= 9: return "Production queue full"
		if _players[command.player].credits < definition.cost: return "Insufficient credits"
		return ""
	if command.type == "gather":
		if not _sources.has(command.source_id): return "Missing supply source"
		for id: Variant in live:
			if Registry.collects(_entities[id].kind).is_empty(): return "Gather requires collectors"
			if _sources[command.source_id].boxes == 0 and _entities[id].collection.cargo == 0: return "Source is empty"
		return ""
	return "Economic command unavailable"

func _start_when_chosen() -> void:
	if _match != null and _match.status == "setup" and _match.players.all(func(player: int) -> bool: return _players[player].has("faction")):
		_match.status = "ongoing"

func _setup_error(command: Dictionary) -> String:
	var chosen: bool = _players.get(command.player, {}).has("faction")
	if command.type != "choose_faction":
		if _match == null or _match.status != "setup" or not _players.has(command.player): return ""
		return "Match has not started" if chosen else "Choose a faction first"
	if not command.has("faction") or typeof(command.faction) != TYPE_STRING or Registry.faction(command.faction).is_empty(): return "Unknown faction"
	return "Faction already chosen" if chosen or _match == null or _match.status != "setup" else ""

func _validate_target(command: Dictionary, due: bool, ids: Array) -> String:
	if not command.target is Array or command.target.size() != 2: return "Expected two target coordinates"
	for coordinate: Variant in command.target:
		if typeof(coordinate) != TYPE_INT and typeof(coordinate) != TYPE_FLOAT: return "Target coordinates must be numbers"
		if not is_finite(float(coordinate)): return "Target coordinates must be finite"
	var target := Vector2(command.target[0],command.target[1])
	if not _in_bounds(target): return "Target outside map"
	if not due and not ids.is_empty() and not _navigation.is_walkable(target) and _has_ground_unit(ids) and _snap_cell(command.target,ids) == null:
		return "Target must be walkable and within map"
	return ""

func _has_ground_unit(ids: Array) -> bool:
	return ids.any(func(id: Variant) -> bool: return _entities.has(id) and not Registry.air_kinds.has(_entities[id].kind))

func _snap_target(command: Dictionary, members: Array[Dictionary]) -> void:
	if _navigation.is_walkable(Vector2(command.target[0],command.target[1])): return
	var ids: Array = members.map(func(unit: Dictionary) -> int: return unit.id)
	var cell: Variant = _snap_cell(command.target,ids)
	if cell != null: command.target = [cell.x + 0.5,cell.y + 0.5]

# Nearest free cell the ordered ground units can walk to: the component most of them stand in, ties to the lowest unit id.
func _snap_cell(target: Array, ids: Array) -> Variant:
	var ground: Array = ids.filter(func(id: Variant) -> bool: return _entities.has(id) and not Registry.air_kinds.has(_entities[id].kind))
	ground.sort()
	var component_of: Dictionary = {}
	var counts: Dictionary = {}
	for id: int in ground:
		var component: int = _navigation.component_at(Vector2(_entities[id].position[0],_entities[id].position[1]))
		if component < 0: continue
		component_of[id] = component
		counts[component] = counts.get(component,0) + 1
	if counts.is_empty(): return null
	var most: int = counts.values().max()
	var chosen: int = component_of.values().filter(func(component: int) -> bool: return counts[component] == most)[0]
	var sum := Vector2i.ZERO
	for id: int in component_of:
		if component_of[id] == chosen: sum += _cell(_entities[id].position)
	return _navigation.nearest_open_cell(_cell(target),BLOCKED_TARGET_RADIUS,chosen,sum,counts[chosen])

func _live_ids(player: int, ids: Array) -> Variant:
	var live: Array = []
	for id: Variant in ids:
		if not _entities.has(id): continue
		if _entities[id].owner != player: return "Missing entity or wrong owner"
		live.append(id)
	return live

func _commandable(ids: Array) -> Array:
	return ids.filter(func(id: int) -> bool: return not _entities[id].has("hole_id") and not _entities[id].has("container_id"))

func _armed(ids: Array) -> Array:
	return ids.filter(func(id: int) -> bool: return _entities[id].combat != null)

func _command_before(a: Dictionary, b: Dictionary) -> bool:
	for key: String in ["tick", "player", "sequence"]:
		if a[key] != b[key]:
			return a[key] < b[key]
	return false

func _cell(point: Array) -> Vector2i:
	return Vector2i(Vector2(point[0], point[1]).floor())

func _unavailable_cells(members: Array[Dictionary]) -> Array[Vector2i]:
	var ids: Dictionary = {}
	for unit in members:
		ids[unit.id] = true
	var unavailable: Dictionary = {}
	for unit: Dictionary in _entities.values():
		if Registry.air_kinds.has(unit.kind) or unit.has("container_id"): continue
		if not ids.has(unit.id):
			unavailable[_cell(unit.position)] = true
		if unit.destination != null:
			unavailable[_cell(unit.destination)] = true
	var cells: Array[Vector2i] = []
	cells.assign(unavailable.keys())
	return cells

func _begin_reservations() -> void:
	_reservation_opens += 1
	_reserved = {}
	for unit: Dictionary in _entities.values():
		_reserve(unit, "position", 1)
		_reserve(unit, "destination", 1)
	_reserving = true

func _end_reservations() -> void:
	_reserving = false
	_reserved = {}

func _reserve(unit: Dictionary, key: String, delta: int) -> void:
	if Registry.air_kinds.has(unit.kind) or unit.has("container_id") or unit[key] == null: return
	var cell := _cell(unit[key])
	var count: int = _reserved.get(cell, 0) + delta
	if count == 0: _reserved.erase(cell)
	else: _reserved[cell] = count

func _cross_check(ground: Array[Dictionary]) -> void:
	var cells: Array[Vector2i] = _unavailable_cells(ground)
	_reservation_checks += 1
	if cells.size() != _reserved.size() or not cells.all(func(cell: Vector2i) -> bool: return _reserved.has(cell)): _reservation_mismatches += 1

func _apply_orders() -> void:
	_pending.sort_custom(_command_before)
	var future: Array[Dictionary] = []
	var due: Array[Dictionary] = []
	var final: Dictionary = {}
	for command in _pending:
		if command.tick != _tick:
			future.append(command)
			continue
		var error: String = _validate(command,true)
		if error.is_empty():
			match command.type:
				"build":
					var placed: Dictionary = Construction.place(self,command)
					error = placed.error
					if placed.ok:
						command.building_id = placed.building_id
						_buildings[placed.building_id].rally = Production.default_rally(self,command.building_kind,Vector2i(command.origin[0],command.origin[1]))
						command.goal = placed.approach
				"resume_build": command.goal = Construction.resume(self,command).approach
				"cancel_build": Construction.cancel(self,command.building_id)
				"produce": Production.enqueue(self,command.building_id,command.unit_kind)
				"cancel_production": Production.cancel(self,command.building_id,command.production_id)
				"set_rally": _buildings[command.building_id].rally = command.target.duplicate()
				"choose_faction": setup_seat(command.player,command.faction)
				"unload": Containers.unload(self,command.target_id)
				"defence_attack": _buildings[command.building_id].combat.target_id = command.target_id
		if command.type != "move":
			_command_results.append({"tick":_tick,"player":command.player,"sequence":command.sequence,"ok":error.is_empty(),"error":error})
		if not error.is_empty(): continue
		if command.has("entity_ids"):
			command.entity_ids = _commandable(_live_ids(command.player,command.entity_ids))
			if command.type == "attack":
				command.entity_ids = _armed(command.entity_ids)
				_ghost_to_move(command)
		if command.type in ["build","resume_build"]:
			command.entity_ids = [command.builder_id]
		if not command.has("entity_ids"): continue
		due.append(command)
		for id: Variant in command.entity_ids: final[id] = command
	_pending = future
	_start_when_chosen()
	for id: Variant in final.keys():
		var intent: Dictionary = final[id]
		if intent.type in ["build","resume_build"] and not _buildings.has(intent.building_id): final.erase(id)
	for id: Variant in final:
		_entities[id].erase("group_speed")
		_detach_task(_entities[id])
		_entities[id].destination = null
		_path_queue.erase(id)
	for command in due:
		var members: Array[Dictionary] = []
		var ids: Array = command.entity_ids.duplicate()
		ids.sort()
		for id: Variant in ids:
			if final.get(id) == command:
				members.append(_entities[id])
		if members.is_empty(): continue
		if command.type in ["build","resume_build"]:
			if _buildings.has(command.building_id): _attach_builder(members[0],command.building_id,command.goal)
			continue
		if command.type == "gather":
			for unit in members:
				_stop_unit(unit)
				unit.collection.enabled = true
				unit.collection.preferred_source_id = command.source_id
				unit.collection.phase = "seeking"
				unit.collection.retry_tick = _tick
			continue
		if command.type == "stop":
			for unit in members:
				_stop_unit(unit)
				_set_intent(unit,"guard")
				if unit.combat != null: unit.combat.repath_tick = _tick + Combat.REPATH_TICKS - (_tick + unit.id) % Combat.REPATH_TICKS
			continue
		if command.type == "enter":
			for unit in members: Containers.head_for(self,unit,Containers.carrier(self,command.target_id))
			continue
		if command.type == "attack":
			if not Combat.valid_target(self,command.player,command.target_id): continue
			if command.has("group_speed"): _cap_group(members)
			for unit in members:
				_stop_unit(unit)
				_set_intent(unit,"attack",command.target_id)
			continue
		if command.type in ["move","attack_move"]: _snap_target(command,members)
		if command.has("group_speed"): _cap_group(members)
		_assign_move(members, command.target)
		var attack_move: bool = command.type == "attack_move"
		for unit in members: _set_intent(unit,"attack_move" if attack_move else "move",null,command.target if attack_move else null)

# Recoil's Ctrl-move: taken once, over the units this order commands at its tick.
func _cap_group(members: Array[Dictionary]) -> void:
	var slowest: float = INF
	for unit in members: slowest = minf(slowest, Definitions.unit(unit.kind).speed)
	for unit in members: unit.group_speed = slowest

func _assign_move(members: Array[Dictionary], target: Array) -> void:
	var point := Vector2(target[0], target[1])
	var ground: Array[Dictionary] = []
	for unit in members:
		if not Registry.air_kinds.has(unit.kind): ground.append(unit)
	_allocation_calls += 1
	var goals: Dictionary
	if _reserving:
		_reserved_allocations += 1
		var zone: int = Profiler.begin()
		for unit in ground: _reserve(unit, "position", -1)
		if _check_reservations: _cross_check(ground)
		goals = Allocation.assign_excluding(_navigation, ground, point, _reserved)
		for unit in ground:
			_reserve(unit, "position", 1)
			_reserve(unit, "destination", -1)
		Profiler.end(&"allocation.reserved", zone)
	else:
		var zone: int = Profiler.begin()
		var unavailable: Array[Vector2i] = _unavailable_cells(ground)
		Profiler.end(&"assign_move.unavailable", zone)
		zone = Profiler.begin()
		goals = Allocation.assign(_navigation, ground, point, unavailable)
		Profiler.end(&"allocation.assign", zone)
	assert(not _defeating or _goals_in_own_component(ground, goals), "an allocated goal lies outside its unit's component")
	for unit in members:
		unit.route = []
		if Registry.air_kinds.has(unit.kind):
			unit.order = {"type":"move","target":target.duplicate()}
			unit.destination = target.duplicate()
			unit.route = [_frozen(target.duplicate())]
			unit.status = "moving"
			continue
		if goals[unit.id] == null:
			unit.order = null
			unit.status = "blocked"
		else:
			var goal: Vector2 = goals[unit.id]
			unit.order = {"type": "move", "target": target.duplicate()}
			unit.destination = [goal.x, goal.y]
			unit.status = "path_pending"
			_path_queue.append(unit.id)
	if _reserving:
		for unit in ground: _reserve(unit, "destination", 1)

func _set_intent(unit: Dictionary, mode: String, target_id: Variant = null, goal: Variant = null) -> void:
	if unit.combat == null: return
	_chases.erase(unit.id)
	unit.combat.mode = mode
	unit.combat.target_id = target_id
	unit.combat.goal = goal.duplicate() if goal != null else null
	if unit.combat.has("crate"):
		unit.combat.crate = null
		unit.combat.idle_since = _tick
	unit.combat.repath_tick = _tick
	unit.combat.retarget = false

func _stop_unit(unit: Dictionary) -> void:
	unit.order = null
	unit.destination = null
	unit.route = []
	unit.status = "idle"
	_path_queue.erase(unit.id)

func _service_paths() -> void:
	_path_cells = 0
	while _path_cells < PATH_CELLS_PER_TICK and not _path_queue.is_empty():
		var id: int = _path_queue.pop_front()
		var zone: int = Profiler.begin()
		_path_cells += _assign_route(_entities[id])
		Profiler.end(&"route", zone)

func combat_work() -> int:
	return _combat_work

func defence_scans() -> int:
	return _defence_scans

func horde_checks() -> int:
	return _horde_checks

func scan_chases() -> int:
	return _scan_chases

func retaliations() -> int:
	return _retaliations

func navigation_builds() -> int:
	return _navigation_builds

func navigation_local_updates() -> int:
	return _navigation_local

func tick() -> int:
	return _tick

func last_sequence(player: int) -> int:
	return _last_sequences.get(player, -1)

# Read-only view; cleared in place by the next step.
func combat_events() -> Array[Dictionary]:
	return _combat_events

# Read-only view; cleared in place by the next step.
func command_results() -> Array[Dictionary]:
	return _command_results

func allocation_calls() -> int:
	return _allocation_calls

func path_cells() -> int:
	return _path_cells

func reserved_allocations() -> int:
	return _reserved_allocations

func step() -> void:
	if match_over(): return
	var total: int = Profiler.begin()
	_command_results.clear()
	_combat_events.clear()
	_combat_work = 0
	_defence_scans = 0
	_horde_checks = 0
	_scan_chases = 0
	_retaliations = 0
	_allocation_calls = 0
	_reserved_allocations = 0
	_units_removed = false
	_fog.clear_writes()
	_light_new()
	var zone: int = Profiler.begin()
	_apply_orders()
	Profiler.end(&"step.apply_orders", zone)
	zone = Profiler.begin()
	var ids: Array[int] = []
	ids.assign(_entities.keys())
	ids.sort()
	var armed: Array[int] = []
	var lasers: Array[int] = []
	# A copy, so a laser produced later this tick first scans next tick, as before F92.
	lasers.assign(_laser_ids)
	for id in ids:
		var combat: Variant = _entities[id].combat
		if combat == null: continue
		armed.append(id)
	Profiler.end(&"step.ids", zone)
	zone = Profiler.begin()
	Combat.plan(self,armed)
	Profiler.end(&"step.combat_plan", zone)
	zone = Profiler.begin()
	var rates: Dictionary = {}
	for player: Dictionary in _player_snapshots(): rates[player.id] = player.work_rate
	Profiler.end(&"step.rates", zone)
	zone = Profiler.begin()
	Construction.step(self,rates)
	RebuildHoles.step(self)
	if _units_removed:
		ids.assign(ids.filter(func(id: int) -> bool: return _entities.has(id)))
		armed.assign(armed.filter(func(id: int) -> bool: return _entities.has(id)))
	Profiler.end(&"step.construction", zone)
	zone = Profiler.begin()
	Production.step(self,rates)
	Profiler.end(&"step.production", zone)
	zone = Profiler.begin()
	Supply.step(self,ids)
	Profiler.end(&"step.supply", zone)
	zone = Profiler.begin()
	_service_paths()
	Profiler.end(&"step.service_paths", zone)
	zone = Profiler.begin()
	var before: Dictionary = {}
	for id in armed: before[id] = _entities[id].position
	var part: int = Profiler.begin()
	for id in ids:
		var unit: Dictionary = _entities[id]
		if unit.status == "moving": _advance(unit)
		elif unit.status != "path_pending": unit.speed = 0.0
	Profiler.end(&"advance.move", part)
	part = Profiler.begin()
	Containers.step(self)
	Profiler.end(&"advance.containers", part)
	part = Profiler.begin()
	Horde.step(self,armed)
	Profiler.end(&"advance.horde", part)
	part = Profiler.begin()
	Salvage.step(self)
	Profiler.end(&"advance.salvage", part)
	var moved: Array[int] = []
	for id in armed:
		if _entities[id].position != before[id] and not _entities[id].has("container_id"): moved.append(id)
	Profiler.end(&"step.advance", zone)
	zone = Profiler.begin()
	Combat.fire(self,armed,moved,lasers)
	Combat.fire_defences(self)
	Profiler.end(&"step.combat_fire", zone)
	zone = Profiler.begin()
	if _match != null and _match.status == "ongoing": _evaluate_match()
	Profiler.end(&"step.evaluate_match", zone)
	zone = Profiler.begin()
	_vision_pass()
	Profiler.end(&"step.fog", zone)
	_tick += 1
	zone = Profiler.begin()
	if _ring_on: _hash_ring[_tick % HASH_RING_SIZE] = _tick_hash()
	Profiler.end(&"step.hash_ring", zone)
	Profiler.end(&"step", total)

# Live state, never the snapshot; floats by raw bits so a change below core_check's 1/1024 shows at its tick.
func _tick_hash() -> int:
	var words := PackedInt64Array()
	words.resize(2 + 3 * _entities.size())
	words[0] = _tick
	words[1] = _rng
	var floats := PackedFloat64Array()
	floats.resize(2 * _entities.size())
	var w := 2
	var f := 0
	for unit: Dictionary in _entities.values():
		var at: Array = unit.position
		words[w] = unit.id
		words[w + 1] = unit.owner
		words[w + 2] = unit.hp
		floats[f] = at[0] + 0.0
		floats[f + 1] = at[1] + 0.0
		w += 3
		f += 2
	for id in _laser_ids:
		var combat: Dictionary = _entities[id].combat
		words.append_array([combat.laser_ready_tick, combat.laser_scan_tick, -1 if combat.laser_target == null else combat.laser_target])
	for building: Dictionary in _buildings.values():
		words.append(building.id)
		words.append(building.hp)
		words.append(building.get("work", 0))
		var queue: Array = building.get("queue", [])
		words.append(queue[0].work if not queue.is_empty() else -1)
	for source: Dictionary in _sources.values():
		words.append(source.id)
		words.append(source.boxes)
	for player: Dictionary in _players.values():
		words.append(player.id)
		words.append(player.credits)
	var weapons: Array = CombatDefinitions.weapon_names() if not _projectiles.is_empty() else []
	for row: Dictionary in _projectiles:
		for word: int in [row.id, row.owner, row.launcher_id, row.target_id, row.ticks_left, weapons.find(row.weapon), 1 if row.bends else 0]: words.append(word)
		for value: float in [row.position[0], row.position[1], row.end[0], row.end[1], row.radius, row.get("speed", 0.0)]: floats.append(value + 0.0)
	return (hash(words) << 32) | hash(floats.to_byte_array().to_int64_array())

# Off in offline matches: the ring costs a full entity walk per tick; offline rows come every 30 ticks from tick_hash().
func set_hash_ring(enabled: bool) -> void:
	_ring_on = enabled

func hash_ring() -> PackedStringArray:
	var rows := PackedStringArray()
	if not _ring_on: return rows
	for t in range(maxi(1, _tick - HASH_RING_SIZE + 1), _tick + 1):
		var h: int = _hash_ring[t % HASH_RING_SIZE]
		rows.append("%d\t%s" % [t, _hash_text(h)])
	return rows

func tick_hash() -> String:
	return _hash_text(_tick_hash())

func _hash_text(h: int) -> String:
	return "%08x%08x" % [(h >> 32) & StateHash.MASK, h & StateHash.MASK]

func _assign_route(unit: Dictionary) -> int:
	var from := Vector2(unit.position[0], unit.position[1])
	var to := Vector2(unit.destination[0], unit.destination[1])
	unit.route = []
	var points: Array[Vector2] = _navigation.route(from, to)
	for point: Vector2 in points:
		unit.route.append(_frozen([point.x, point.y]))
	if unit.route.size() > 1 and _behind(from, unit.route[0], unit.route[1]): unit.route.pop_front()
	if unit.route.size() > 1: unit.route = RouteStraightener.straighten(_navigation, unit.position[0], unit.position[1], unit.route, CombatDefinitions.radius(unit.kind))
	unit.status = "blocked" if unit.route.is_empty() else "moving"
	if unit.status == "moving" and unit.speed == 0.0: unit.move_after = _tick + START_DELAY_TICKS
	if unit.status == "blocked":
		unit.order = null
		unit.destination = null
	# A search that finds nothing may have searched its whole region, so nothing else starts this tick.
	return points.size() if not points.is_empty() else PATH_CELLS_PER_TICK

func _behind(from: Vector2, first: Array, second: Array) -> bool:
	return (first[0] - from.x) * (second[0] - first[0]) + (first[1] - from.y) * (second[1] - first[1]) < 0.0

# Snapshots share route arrays, so waypoints are read-only and the route is replaced, never edited, once it is shared.
static func _frozen(waypoint: Array) -> Array:
	waypoint.make_read_only()
	return waypoint

func _entity_copy(unit: Dictionary) -> Dictionary:
	var copy: Dictionary = unit.duplicate()
	for key: Variant in copy:
		if key != "route" and (copy[key] is Array or copy[key] is Dictionary): copy[key] = copy[key].duplicate(true)
	if not unit.route.is_read_only(): unit.route.make_read_only()
	return copy

func _advance(unit: Dictionary) -> void:
	var remaining: float = Locomotion.step(unit, Definitions.unit(unit.kind), _tick)
	var position: Array = unit.position
	var x: float = position[0]
	var y: float = position[1]
	var route: Array = unit.route
	while not route.is_empty():
		var waypoint: Array = route[0]
		var wx: float = waypoint[0]
		var wy: float = waypoint[1]
		var dx: float = wx - x
		var dy: float = wy - y
		var distance: float = sqrt(dx * dx + dy * dy)
		if distance <= remaining + 1e-5:
			x = wx
			y = wy
			remaining = maxf(0.0, remaining - distance)
			route = route.slice(1)
			unit.route = route
		else:
			x += dx / distance * remaining
			y += dy / distance * remaining
			break
	if floori(x) != floori(position[0]) or floori(y) != floori(position[1]): _fog_dirty[unit.id] = true
	unit.position = [x, y]
	if route.is_empty():
		if not Containers.entering(unit): unit.order = null
		unit.speed = 0.0
		unit.status = "arrived"

func snapshot() -> Dictionary:
	var zone: int = Profiler.begin()
	var result: Dictionary = _snapshot()
	Profiler.end(&"snapshot", zone)
	return result

func view_state(team: int = -1) -> Dictionary:
	if team > 0: _light_new()
	var zone: int = Profiler.begin()
	var part: int = Profiler.begin()
	var units: RefCounted = _view_rows(team)
	Profiler.end(&"view.rows", part)
	part = Profiler.begin()
	var buildings: Array = _shown_buildings(team)
	Profiler.end(&"view.buildings", part)
	var result: Dictionary = {"tick": _tick, "map": _view_map(team, buildings), "players": _player_snapshots(true), "buildings": buildings, "sources": _sorted_copies(_sources) if team <= 0 else _fog.pile_rows(team, _sources), "command_results": _command_results.duplicate(true), "match": _match.duplicate(true) if _match != null else null, "units": units}
	var crates: Array = _seen_crates(team)
	if not crates.is_empty(): result.crates = crates
	var shots: Array[Dictionary] = Projectiles.view_rows(self, team)
	if not shots.is_empty(): result.projectiles = shots
	if team > 0: result.fog = _fog.mask(team)
	Profiler.end(&"view_state", zone)
	return result

func _seen_crates(team: int) -> Array:
	var lit: Array = _crates.filter(func(crate: Dictionary) -> bool: return team <= 0 or _fog.unit_lit(team, crate.cell[0], crate.cell[1]))
	return Salvage.mark_claims(self, lit.duplicate(true), team)

# Terrain, source and shown-building blocks only: the full snapshot would draw a never-seen enemy base through the fog.
func _view_map(team: int, buildings: Array) -> Dictionary:
	var full: Dictionary = _navigation.snapshot()
	if team <= 0: return full
	var shown: Array[Vector2i] = []
	for row: Dictionary in buildings: shown.append_array(Construction.cells(row.kind,Vector2i(row.origin[0],row.origin[1])))
	var cached: Dictionary = _view_maps.get(team,{})
	if not cached.is_empty() and is_same(cached.full,full) and cached.shown == shown: return cached.map
	var hidden: Dictionary = {}
	for building: Dictionary in _buildings.values():
		if _shown(team,building): continue
		for cell: Vector2i in Construction.cells(building.kind,Vector2i(building.origin[0],building.origin[1])): hidden[cell] = true
	for cell: Vector2i in shown: hidden.erase(cell)
	var pairs: Array = []
	for pair: Array in full.blocked_cells:
		if not hidden.has(Vector2i(pair[0],pair[1])): pairs.append(pair)
	var remembered: Array[Vector2i] = []
	for row: Dictionary in buildings:
		if row.has("ghost") and not _buildings.has(row.id): remembered.append_array(Construction.cells(row.kind,Vector2i(row.origin[0],row.origin[1])))
	if not remembered.is_empty(): pairs = _with_cells(pairs,remembered)
	pairs.make_read_only()
	var map: Dictionary = {"size": full.size, "blocked_cells": pairs}
	map.make_read_only()
	_view_maps[team] = {"full": full, "shown": shown, "map": map}
	return map

# A destroyed building's remembered cells are free in the full map; rare, so merged by sorting.
func _with_cells(pairs: Array, cells: Array[Vector2i]) -> Array:
	var all: Array[Vector2i] = []
	for pair: Array in pairs: all.append(Vector2i(pair[0],pair[1]))
	all.append_array(cells)
	all.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var merged: Array = []
	for cell: Vector2i in all:
		if not merged.is_empty() and merged.back()[0] == cell.x and merged.back()[1] == cell.y: continue
		var pair: Array = [cell.x,cell.y]
		pair.make_read_only()
		merged.append(pair)
	return merged

func _view_rows(team: int) -> RefCounted:
	var ids: Array = _entities.keys()
	ids.sort()
	var units: Array = []
	for id: Variant in ids:
		if _shown(team, _entities[id]): units.append(_entities[id])
	var zone: int = Profiler.begin()
	var rows: RefCounted = ViewRows.from_units(units)
	Profiler.end(&"view_rows", zone)
	return rows

func _sequence_rows() -> Array:
	var sequences: Array = []
	var players: Array = _last_sequences.keys()
	players.sort()
	for player: Variant in players:
		sequences.append({"player": player, "sequence": _last_sequences[player]})
	return sequences

# Only what the bots read: a full snapshot per staggered seat would add about 0.1 ms to the mean tick (simulation review §5.8).
func bot_state(player: int = -1) -> Dictionary:
	var zone: int = Profiler.begin()
	var team: int = team_of(player)
	if team > 0: _light_new()
	var ids: Array = _entities.keys()
	ids.sort()
	var entities: Array = []
	for id: Variant in ids:
		var unit: Dictionary = _entities[id]
		if not _shown(team, unit): continue
		var row := {"id": unit.id, "owner": unit.owner, "kind": unit.kind, "position": unit.position.duplicate(), "hp": int(unit.hp), "combat": null}
		if unit.combat != null:
			row.combat = {"mode": unit.combat.mode, "target_id": unit.combat.target_id}
			if team <= 0 or team_of(unit.owner) == team: row.combat.merge({"fetching": Salvage.fetching(unit), "tier_up": unit.combat.has("crate") and Salvage.can_tier_up(unit)})
		if unit.has("hole_id"): row.hole_id = unit.hole_id
		if unit.has("container_id"): row.container_id = unit.container_id
		entities.append(row)
	var result := {"tick": _tick, "entities": entities, "buildings": _shown_buildings(team), "players": _sorted_copies(_players), "last_sequences": _sequence_rows() if team <= 0 else _sequence_rows().filter(func(row: Dictionary) -> bool: return row.player == player)}
	var crates: Array = _seen_crates(team)
	if not crates.is_empty(): result.crates = crates
	if team > 0 and not _fog.revealed: result.fog = _fog.mask(team)
	Profiler.end(&"bot_state", zone)
	return result

func fog_grid(team: int) -> PackedInt32Array:
	return _fog.fog_grid(team)

func fog_cell_updates() -> int:
	return _fog.writes()

func fog_mismatches() -> int:
	return _fog.mismatches()

func ghosts(team: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.assign(_fog.ghost_rows(team))
	return rows

func visibility(player: int, object_id: int) -> String:
	_light_new()
	return _visibility(team_of(player), object_id, false)

# Like visibility, but an enemy unit seen within FOG_ORDER_GRACE_TICKS still counts: the click came from a picture a few ticks old.
func order_visibility(player: int, object_id: int) -> String:
	_light_new()
	return _visibility(team_of(player), object_id, true)

func _visibility(team: int, id: int, graced: bool) -> String:
	if _fog.revealed: return "visible"
	var target: Dictionary = Combat.record(self,id)
	if target.is_empty(): return "ghost" if _fog.has_ghost(team,id) else "hidden"
	if team == 0 or team_of(target.owner) == team: return "visible"
	if _fog.sees(team,target) or (graced and not target.has("origin") and not target.has("container_id") and _fog.seen_within_grace(team,id,_tick)): return "visible"
	return "ghost" if _fog.has_ghost(team,id) else "hidden"

# Own and allied objects, and enemies the team sees; a team of 0 (no player) sees everything.
func _shown(team: int, target: Dictionary) -> bool:
	return team <= 0 or team_of(target.owner) == team or _fog.sees(team,target)

func _shown_buildings(team: int) -> Array:
	if team <= 0: return _sorted_copies(_buildings)
	var ghosts_by_id: Dictionary = {}
	for row: Dictionary in _fog.ghost_rows(team): ghosts_by_id[row.id] = row
	var ids: Array = _buildings.keys()
	for id: int in ghosts_by_id:
		if not _buildings.has(id): ids.append(id)
	ids.sort()
	var rows: Array = []
	for id: int in ids:
		if _buildings.has(id) and _shown(team,_buildings[id]):
			rows.append(_buildings[id].duplicate(true))
		elif ghosts_by_id.has(id):
			ghosts_by_id[id].ghost = true
			rows.append(ghosts_by_id[id])
	return rows

func _ghost_to_move(command: Dictionary) -> void:
	if Combat.valid_target(self,command.player,command.target_id): return
	var ghost: Dictionary = _fog.ghost(team_of(command.player),command.target_id)
	if ghost.is_empty(): return
	var goal: Vector2 = _ghost_goal(ghost)
	command.type = "move"
	command.target = [goal.x,goal.y]

# The footprint centre, or the walkable cell nearest to it when a live building (a worked rebuild hole) still blocks the footprint.
func _ghost_goal(ghost: Dictionary) -> Vector2:
	var size: Vector2i = Definitions.building(ghost.kind).footprint
	var origin := Vector2(ghost.origin[0],ghost.origin[1])
	var centre: Vector2 = origin + Vector2(size) * 0.5
	if _navigation.is_walkable(centre): return centre
	var best: Vector2 = centre
	var best_gap: float = INF
	for dy in range(-1,size.y + 1):
		for dx in range(-1,size.x + 1):
			var point: Vector2 = origin + Vector2(dx + 0.5,dy + 0.5)
			if _navigation.is_walkable(point) and point.distance_squared_to(centre) < best_gap:
				best = point
				best_gap = point.distance_squared_to(centre)
	return best

func _building_centre(building: Dictionary) -> Vector2i:
	var footprint: Vector2i = Definitions.building(building.kind).footprint
	@warning_ignore("integer_division")
	return Vector2i(building.origin[0] + footprint.x / 2,building.origin[1] + footprint.y / 2)

# Objects added outside a step (a fixture, a setup) light their cells before the first query or step that needs them; only counters change, nothing hashed.
# Only objects made since the last vision pass look: the others keep the vision of the end of the last tick.
func _light_new() -> void:
	if _next_entity_id == _fog_next_id: return
	_fog.begin(_tick)
	for id in range(_fog_next_id, _next_entity_id):
		_fog_dirty[id] = true
		_look_at(id)
	_fog_next_id = _next_entity_id

# Only objects marked dirty look again (Zero Hour re-looks on a partition cell change too); Fog.verify rebuilds from every viewer.
func _vision_pass() -> void:
	_fog.begin(_tick)
	for id in range(_fog_next_id, _next_entity_id): _fog_dirty[id] = true
	_fog_next_id = _next_entity_id
	for id: int in _fog_dirty: _look_at(id)
	_fog.finish()
	_fog.track(self,_tick,_fog_dirty)
	_fog_dirty.clear()
	if _check_fog: _fog.verify(self)

func _look_at(id: int) -> void:
	var unit: Dictionary = _entities.get(id, {})
	var building: Dictionary = _buildings.get(id, {})
	if not unit.is_empty() and team_of(unit.owner) > 0 and not unit.has("container_id"):
		_fog.look(id,team_of(unit.owner),unit.kind,floori(unit.position[0]),floori(unit.position[1]))
	elif not building.is_empty() and team_of(building.owner) > 0 and building.completed:
		var centre: Vector2i = _building_centre(building)
		_fog.look(id,team_of(building.owner),building.kind,centre.x,centre.y)
	else:
		_fog.drop(id)

func _each_viewer(visit: Callable) -> void:
	for unit: Dictionary in _entities.values():
		var team: int = team_of(unit.owner)
		if team > 0 and not unit.has("container_id"): visit.call(unit.id,team,unit.kind,floori(unit.position[0]),floori(unit.position[1]))
	for building: Dictionary in _buildings.values():
		var team: int = team_of(building.owner)
		if team > 0 and building.completed:
			var centre: Vector2i = _building_centre(building)
			visit.call(building.id,team,building.kind,centre.x,centre.y)

func _snapshot() -> Dictionary:
	var entities: Array = []
	var ids: Array = _entities.keys()
	ids.sort()
	for id: Variant in ids:
		entities.append(_entity_copy(_entities[id]))
	var pending: Array = _pending.duplicate(true)
	pending.sort_custom(_command_before)
	var result: Dictionary = {"tick": _tick, "next_entity_id": _next_entity_id, "entities": entities,
		"pending_commands": pending, "last_sequences": _sequence_rows(), "map": _navigation.snapshot(), "path_queue": _path_queue.duplicate(), "players":_player_snapshots(true),"buildings":_sorted_copies(_buildings),"sources":_sorted_copies(_sources),"terrain_cells":_terrain_snapshot(),"next_production_id":_next_production_id,"next_projectile_id":_next_projectile_id,"command_results":_command_results.duplicate(true),"combat_events":_combat_events.duplicate(true),"match":_match.duplicate(true) if _match != null else null,"rng":_rng,"fog":_fog.snapshot()}
	if not _crates.is_empty(): result.crates = _crates.duplicate(true)
	if not _projectiles.is_empty(): result.projectiles = Projectiles.snapshot(self)
	if not _chases.is_empty(): result.chases = _chase_snapshots()
	return result

func _chase_snapshots() -> Array:
	var ids: Array = _chases.keys()
	ids.sort()
	var out: Array = []
	for id: Variant in ids:
		var resume: Variant = _chases[id]
		out.append({"id": id, "resume": resume.duplicate() if resume != null else null})
	return out

func replace_blocked_cells(cells: Array[Vector2i]) -> Dictionary:
	var size: Array = _navigation.snapshot().size
	var bounds := Rect2i(0,0,size[0],size[1])
	var objects: Dictionary = {}
	for cell in _union_cells():
		if not _terrain_cells.has(cell): objects[cell] = true
	for cell in cells:
		if not bounds.has_point(cell): return {"ok":false,"error":"Obstacle outside map"}
		if objects.has(cell): return {"ok":false,"error":"Obstacle overlaps building or source"}
		for unit: Dictionary in _entities.values():
			if not Registry.air_kinds.has(unit.kind) and not unit.has("container_id") and _cell(unit.position) == cell: return {"ok":false,"error":"Obstacle would cover a unit"}
	var unique: Dictionary = {}
	for cell in cells: unique[cell] = true
	_terrain_cells.assign(unique.keys())
	_terrain_cells.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	_terrain_cached = false
	return _replace_union(_union_cells())

func _replace_union(cells: Array[Vector2i], prebuilt: RefCounted = null) -> Dictionary:
	if prebuilt != null:
		var map: Dictionary = _navigation.snapshot()
		_navigation = prebuilt
		return _navigation_replaced(_navigation.snapshot() != map)
	return _navigation_replaced(_count_update(_navigation.replace_blocked_cells(cells)))

func _count_update(how: String) -> bool:
	if how == "full": _navigation_builds += 1
	elif how == "local": _navigation_local += 1
	return how != "none"

# The map snapshot is a function of the blocked cells alone, so "none" means nothing moved.
func _navigation_replaced(changed: bool) -> Dictionary:
	if not changed:
		return {"ok": true, "error": ""}
	_navigation_version += 1
	_standing_grid = {}
	# Later changes in one defeat only open the grid, so the first repath's verdicts stand and only the queue order is redone.
	if _defeating and _defeat_repathed:
		assert(_next_entity_id == _defeat_entity_id, "a defeat created an object, so its grid may have closed")
		_path_queue.sort()
	else:
		_defeat_repathed = _defeating
		_repath_moving_units()
	return {"ok": true, "error": ""}

func _repath_moving_units() -> void:
	_path_queue.clear()
	var ids: Array = _entities.keys()
	ids.sort()
	for id: Variant in ids:
		var unit: Dictionary = _entities[id]
		if Registry.air_kinds.has(unit.kind): continue
		if unit.status != "moving" and unit.status != "path_pending":
			continue
		unit.route = []
		var destination := Vector2(unit.destination[0], unit.destination[1])
		var position := Vector2(unit.position[0], unit.position[1])
		if not _navigation.is_walkable(destination) or _navigation.component_at(position) != _navigation.component_at(destination):
			unit.order = null
			unit.destination = null
			unit.speed = 0.0
			unit.status = "blocked"
		else:
			unit.status = "path_pending"
			_path_queue.append(id)

func _note_defeat_start() -> bool:
	_defeat_entity_id = _next_entity_id
	_defeat_positions = {}
	for id: int in _entities: _defeat_positions[id] = _entities[id].position.duplicate()
	return true

func _queued_still_reachable() -> bool:
	for id: int in _path_queue:
		var unit: Dictionary = _entities[id]
		var position := Vector2(unit.position[0], unit.position[1])
		var destination := Vector2(unit.destination[0], unit.destination[1])
		if unit.status != "path_pending" or not _navigation.is_walkable(destination) or _navigation.component_at(position) != _navigation.component_at(destination): return false
	return true

func _goals_in_own_component(ground: Array[Dictionary], goals: Dictionary) -> bool:
	for unit in ground:
		var goal: Variant = goals[unit.id]
		if goal != null and _navigation.component_at(goal) != _navigation.component_at(Vector2(unit.position[0], unit.position[1])): return false
	return true

# Moving ground units stood still, and after a repath exactly the path_pending ones are queued, all still reachable.
func _defeat_repath_held() -> bool:
	var pending: Array[int] = []
	for id: int in _entities:
		var unit: Dictionary = _entities[id]
		if Registry.air_kinds.has(unit.kind) or (unit.status != "moving" and unit.status != "path_pending"): continue
		if unit.position != _defeat_positions.get(id): return false
		pending.append(id)
	return not _defeat_repathed or (_queued_still_reachable() and pending.size() == _path_queue.size() and pending.all(func(id: int) -> bool: return _path_queue.has(id) and _entities[id].status == "path_pending"))

func _sorted_copies(records: Dictionary) -> Array:
	var result: Array = []
	var ids: Array = records.keys()
	ids.sort()
	for id: Variant in ids:
		result.append(records[id].duplicate(true))
	return result

func _player_snapshots(with_alive: bool = false) -> Array:
	var result: Array = _sorted_copies(_players)
	for player: Variant in result:
		player.power_supply = 0
		player.power_demand = 0
		for building: Dictionary in _buildings.values():
			if building.owner != player.id or not building.completed: continue
			var power: int = Definitions.building(building.kind).power
			if power > 0: player.power_supply += power
			else: player.power_demand -= power
		player.work_rate = Definitions.work_rate(player.power_supply,player.power_demand)
		if with_alive: player.alive = not _is_defeated(player.id) and _survives(player.id)
	return result

func _terrain_snapshot() -> Array:
	if not _terrain_cached:
		var result: Array = []
		for cell in _terrain_cells:
			var pair: Array = [cell.x,cell.y]
			pair.make_read_only()
			result.append(pair)
		result.make_read_only()
		_terrain_cache = result
		_terrain_cached = true
	return _terrain_cache

func _in_bounds(point: Vector2) -> bool:
	var size: Array = _navigation.snapshot().size
	return point.is_finite() and point.x >= 0 and point.y >= 0 and point.x < size[0] and point.y < size[1]

# Only the drivers' standing ghost passes standing, so _validate and place never see the cached grid.
func preview_build(player: int, builder_id: int, kind: String, origin: Vector2i, standing: bool = false) -> Dictionary:
	var key: Array = [_navigation_version, kind, origin]
	var cached: RefCounted = _standing_grid.grid if standing and _standing_grid.get("key") == key else null
	var result: Dictionary = Construction.preview(self,player,builder_id,kind,origin,cached)
	if standing:
		var site: Dictionary = result if result.error != Construction.NO_CREDITS else Construction.preview(self,player,builder_id,kind,origin,cached,false)
		if site.get("navigation") != null: _standing_grid = {"key": key, "grid": site.navigation}
		Construction.explain(self,player,kind,origin,site,result)
	result.erase("navigation")
	return result

func remove_object(id: int) -> Dictionary:
	_fog_dirty[id] = true
	if _entities.has(id):
		RebuildHoles.unit_removed(self,_entities[id])
		_units_removed = true
		Containers.object_removed(self,id)
		_detach_task(_entities[id])
		_path_queue.erase(id)
		_entities.erase(id)
		_laser_ids.erase(id)
		_chases.erase(id)
		Combat.object_removed(self,id)
	elif _buildings.has(id):
		Containers.building_removed(self,_buildings[id])
		RebuildHoles.building_removed(self,_buildings[id])
		_remove_building(id)
	elif _sources.has(id):
		Supply.object_removed(self,id)
		_sources.erase(id)
		Construction.rebuild_navigation(self)
	else:
		return {"ok":false,"error":"Unknown object"}
	return {"ok":true,"error":""}

func _has_prerequisite(player: int, kind: String) -> bool:
	if kind.is_empty(): return true
	for building: Dictionary in _buildings.values():
		if building.owner == player and building.kind == kind and building.completed: return true
	return false

func _union_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = _terrain_cells.duplicate()
	for building: Dictionary in _buildings.values():
		cells.append_array(Construction.cells(building.kind,Vector2i(building.origin[0],building.origin[1])))
	for source: Dictionary in _sources.values():
		cells.append_array(Construction.block(Registry.source_footprint(source),Vector2i(source.origin[0],source.origin[1])))
	return cells

func _detach_task(unit: Dictionary) -> void:
	if unit.collection != null:
		Supply.release(self,unit.id)
		unit.collection.enabled = false
		unit.collection.phase = "idle"
	if unit.construction_id != null and _buildings.has(unit.construction_id):
		var building: Dictionary = _buildings[unit.construction_id]
		if building.builder_id == unit.id:
			building.builder_id = null
			building.approach = null
	unit.construction_id = null

func _attach_builder(unit: Dictionary, id: int, goal: Array) -> void:
	var building: Dictionary = _buildings[id]
	Production.refund_all(self,id)
	if building.builder_id != null and _entities.has(building.builder_id):
		var previous: Dictionary = _entities[building.builder_id]
		if previous.construction_id == id:
			_detach_task(previous)
			_stop_unit(previous)
	building.builder_id = unit.id
	building.approach = goal.duplicate()
	unit.construction_id = id
	unit.destination = goal.duplicate()
	unit.order = {"type":"move","target":goal.duplicate()}
	unit.route = []
	unit.status = "path_pending"
	_path_queue.append(unit.id)

func _remove_building(id: int) -> void:
	Supply.object_removed(self,id)
	var building: Dictionary = _buildings[id]
	Production.refund_all(self,id)
	if building.builder_id != null and _entities.has(building.builder_id):
		var builder: Dictionary = _entities[building.builder_id]
		if builder.construction_id == id:
			_detach_task(builder)
			_stop_unit(builder)
	_buildings.erase(id)
	Combat.object_removed(self,id)
	_unblock_footprint(building)

# A footprint no other building shares is the only thing the union loses.
func _unblock_footprint(building: Dictionary) -> void:
	var rect: Rect2i = _footprint_rect(building)
	for other: Dictionary in _buildings.values():
		if _footprint_rect(other).intersects(rect):
			Construction.rebuild_navigation(self)
			return
	var cells: Array[Vector2i] = Construction.cells(building.kind,rect.position)
	assert(cells.all(func(cell: Vector2i) -> bool: return not _terrain_cells.has(cell)) and _sources.values().all(func(source: Dictionary) -> bool: return not Construction.block(Registry.source_footprint(source),Vector2i(source.origin[0],source.origin[1])).any(cells.has)), "a removed building's cells are shared with terrain or a source")
	_navigation_replaced(_count_update(_navigation.unblock_rect(cells)))

func _footprint_rect(building: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(building.origin[0],building.origin[1]),Definitions.building(building.kind).footprint)

# shortcut: the free unit is lost when every exit cell is occupied; upgrade if a playtest shows it.
func _spawn_on_complete(building: Dictionary) -> void:
	for kind: String in Registry.kind(building.kind).spawns_on_complete: Production.spawn_unit(self,building,kind,null)

func add_supply_source(origin: Vector2i, boxes: int, footprint: Vector2i = Registry.SOURCE_FOOTPRINT, delete_when_empty: bool = false) -> int:
	if boxes < 0 or footprint.x < 1 or footprint.y < 1: return -1
	if not Construction.footprint_error(self,Construction.block(footprint,origin)).is_empty(): return -1
	var id: int = _next_entity_id
	_next_entity_id += 1
	var source: Dictionary = {"id":id,"origin":[origin.x,origin.y],"boxes":boxes,"active_collector_id":null}
	if footprint != Registry.SOURCE_FOOTPRINT: source.footprint = [footprint.x,footprint.y]
	if delete_when_empty: source.delete_when_empty = true
	_sources[id] = source
	Construction.rebuild_navigation(self)
	return id
