extends RefCounted

const Combat = preload("res://scripts/simulation/combat.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")

const FETCH_RADIUS: float = 3.0
const FETCH_SCAN_TICKS: int = 15
const FETCH_CALM_TICKS: int = 60
const FETCH_DANGER_RADIUS: float = 5.0
const FETCH_TRIP_TICKS: int = 150
const FETCH_SKIP_TICKS: int = 600

# Zero Hour CreateCrateDie.cpp:69-229: a vehicle killed by a hostile salvager leaves a crate.
static func on_death(sim: Simulation, victim: Dictionary, killer: Dictionary) -> void:
	if Registry.kind(victim.kind).get("class", "") != "vehicle": return
	if killer.is_empty() or not Combat.hostile(sim, killer.owner, victim.owner) or not Registry.kind(killer.kind).has("salvage"): return
	var crate: Dictionary = Shared.SALVAGE_CRATE
	var cell := Vector2i(floori(victim.position[0]), floori(victim.position[1]))
	sim._crates.append({"cell": [cell.x, cell.y], "until": sim._tick + crate.min_ticks + sim.next_random() % (crate.max_ticks - crate.min_ticks + 1)})

# shortcut: crates x units per tick; grid it if the frc layout shows in the ledger.
static func step(sim: Simulation) -> void:
	if sim._crates.is_empty(): return
	sim._crates = sim._crates.filter(func(crate: Dictionary) -> bool: return crate.until > sim._tick)
	if sim._crates.is_empty(): return
	var salvagers: Array[int] = []
	for id: int in sim._entities:
		if Registry.kind(sim._entities[id].kind).has("salvage") and not sim._entities[id].has("container_id"): salvagers.append(id)
	salvagers.sort()
	var left: Array[Dictionary] = []
	for crate: Dictionary in sim._crates:
		var taker: int = _taker(sim, crate, salvagers)
		if taker == -1: left.append(crate)
		else: collect(sim, sim._entities[taker])
	sim._crates = left
	_start_fetches(sim, salvagers)

# A weapon salvager below its top tier wins a tie; otherwise the lowest id.
static func _taker(sim: Simulation, crate: Dictionary, salvagers: Array[int]) -> int:
	var point := Vector2(crate.cell[0] + 0.5, crate.cell[1] + 0.5)
	var taker: int = -1
	for id: int in salvagers:
		var unit: Dictionary = sim._entities[id]
		var reach: float = CombatDefinitions.radius(unit.kind) + Shared.SALVAGE_CRATE.radius + Combat.EDGE_EPS
		if Vector2(unit.position[0], unit.position[1]).distance_squared_to(point) > reach * reach: continue
		if can_tier_up(unit): return id
		if taker == -1: taker = id
	return taker

static func can_tier_up(unit: Dictionary) -> bool:
	var row: Dictionary = Registry.kind(unit.kind)
	return row.salvage == "weapon" and unit.combat.tier < row.weapon_tiers.size() - 1

# Zero Hour's 25 percent level branch is money here (no veterancy; design section 6).
static func collect(sim: Simulation, unit: Dictionary) -> void:
	var paid: int = 0
	if can_tier_up(unit):
		unit.combat.tier += 1
	else:
		var crate: Dictionary = Shared.SALVAGE_CRATE
		paid = crate.min_money + sim.next_random() % (crate.max_money - crate.min_money + 1)
		sim._players[unit.owner].credits += paid
	var tier: int = unit.combat.tier if Registry.kind(unit.kind).salvage == "weapon" else 0
	sim._combat_events.append({"type": "salvage", "tick": sim._tick, "unit_id": unit.id, "tier": tier, "credits": paid})

# A fetch trip: combat.goal is the spot to come back to, combat.crate the target cell until the pickup.
static func _start_fetches(sim: Simulation, salvagers: Array[int]) -> void:
	var claimed: Dictionary = _team_claims(sim, salvagers)
	var watched: Dictionary = {}
	var offers: Array[Dictionary] = []
	for id: int in salvagers:
		var unit: Dictionary = sim._entities[id]
		if (sim._tick + id) % FETCH_SCAN_TICKS == 0 and _can_fetch(sim, unit): _offer(sim, unit, claimed, watched, offers)
	offers.sort_custom(_offer_before)
	var sent: Dictionary = {}
	for offer in offers:
		var key := Vector3i(offer.team, offer.cell.x, offer.cell.y)
		if sent.has(offer.id) or claimed.has(key): continue
		sent[offer.id] = true
		claimed[key] = true
		_send(sim, sim._entities[offer.id], offer.cell)

# A team never waits on a claim it cannot see, so claims count within a team only.
static func _team_claims(sim: Simulation, salvagers: Array[int]) -> Dictionary:
	var claimed: Dictionary = {}
	for id: int in salvagers:
		var unit: Dictionary = sim._entities[id]
		if unit.combat != null and unit.combat.get("crate") != null and fetching(unit): claimed[Vector3i(sim.team_of(unit.owner), unit.combat.crate[0], unit.combat.crate[1])] = true
	return claimed

# Crate cell -> owner of the unit driving to it.
static func claims(sim: Simulation, salvagers: Array) -> Dictionary:
	var claimed: Dictionary = {}
	for id: int in salvagers:
		var unit: Dictionary = sim._entities[id]
		if unit.combat != null and unit.combat.has("crate") and unit.combat.crate != null and fetching(unit): claimed[Vector2i(unit.combat.crate[0], unit.combat.crate[1])] = unit.owner
	return claimed

# View rows only: each crate a unit is driving to carries the owner of that unit as claimed_by, when the team sees that unit.
static func mark_claims(sim: Simulation, crates: Array, team: int) -> Array:
	if crates.is_empty(): return crates
	var fetchers: Array = sim._entities.keys().filter(func(id: int) -> bool: return sim._entities[id].combat != null and sim._entities[id].combat.get("crate") != null and sim._shown(team, sim._entities[id]))
	var claimed: Dictionary = claims(sim, fetchers)
	for crate: Dictionary in crates:
		var cell := Vector2i(crate.cell[0], crate.cell[1])
		if claimed.has(cell): crate.claimed_by = claimed[cell]
	return crates

static func fetching(unit: Dictionary) -> bool:
	return unit.combat.mode == "guard" and unit.combat.goal != null

static func _can_fetch(sim: Simulation, unit: Dictionary) -> bool:
	if not can_tier_up(unit): return false
	var combat: Dictionary = unit.combat
	return combat.mode == "guard" and combat.goal == null and combat.target_id == null and unit.status != "moving" and unit.status != "path_pending" and sim._tick - combat.idle_since >= FETCH_CALM_TICKS

static func _offer(sim: Simulation, unit: Dictionary, claimed: Dictionary, watched: Dictionary, offers: Array[Dictionary]) -> void:
	var combat: Dictionary = unit.combat
	var team: int = sim.team_of(unit.owner)
	combat.failed = combat.failed.filter(func(skip: Array) -> bool: return skip[2] > sim._tick)
	for crate: Dictionary in sim._crates:
		var cell := Vector2i(crate.cell[0], crate.cell[1])
		var dx: float = unit.position[0] - (cell.x + 0.5)
		var dy: float = unit.position[1] - (cell.y + 0.5)
		var gap: float = dx * dx + dy * dy
		if gap > FETCH_RADIUS * FETCH_RADIUS or claimed.has(Vector3i(team, cell.x, cell.y)): continue
		if combat.failed.any(func(skip: Array) -> bool: return skip[0] == cell.x and skip[1] == cell.y): continue
		if team > 0 and not sim._fog.unit_lit(team, cell.x, cell.y): continue
		if _guarded(sim, unit.owner, team, cell, watched): continue
		offers.append({"gap": gap, "cell": cell, "id": unit.id, "team": team})

# An enemy unit or armed defence the team sees within FETCH_DANGER_RADIUS of the crate centre; asked once per team and crate each scan.
static func _guarded(sim: Simulation, owner: int, team: int, cell: Vector2i, watched: Dictionary) -> bool:
	var key := Vector3i(team, cell.x, cell.y)
	if not watched.has(key): watched[key] = _enemy_near(sim, owner, team, cell.x + 0.5, cell.y + 0.5)
	return watched[key]

static func _enemy_near(sim: Simulation, owner: int, team: int, x: float, y: float) -> bool:
	var limit: float = FETCH_DANGER_RADIUS * FETCH_DANGER_RADIUS
	for other: Dictionary in sim._entities.values():
		var dx: float = other.position[0] - x
		var dy: float = other.position[1] - y
		if dx * dx + dy * dy <= limit and Combat.hostile(sim, owner, other.owner) and sim._shown(team, other): return true
	for building: Dictionary in sim._buildings.values():
		if not building.completed or not building.has("combat") or not Combat.hostile(sim, owner, building.owner): continue
		var size: Vector2i = Definitions.building(building.kind).footprint
		var dx: float = building.origin[0] + size.x * 0.5 - x
		var dy: float = building.origin[1] + size.y * 0.5 - y
		if dx * dx + dy * dy <= limit and sim._shown(team, building): return true
	return false

static func _offer_before(a: Dictionary, b: Dictionary) -> bool:
	if a.gap != b.gap: return a.gap < b.gap
	if a.cell.x != b.cell.x: return a.cell.x < b.cell.x
	if a.cell.y != b.cell.y: return a.cell.y < b.cell.y
	return a.id < b.id

static func _send(sim: Simulation, unit: Dictionary, cell: Vector2i) -> void:
	unit.combat.goal = unit.position.duplicate()
	unit.combat.crate = [cell.x, cell.y]
	unit.combat.fetch_until = sim._tick + FETCH_TRIP_TICKS
	_head(sim, unit, [cell.x + 0.5, cell.y + 0.5])

# A fetch is not an order: it leaves no order for the HUD to mark.
static func _head(sim: Simulation, unit: Dictionary, point: Array) -> void:
	var members: Array[Dictionary] = [unit]
	sim._path_queue.erase(unit.id)
	sim._assign_move(members, point)
	unit.order = null

# Called from Combat.plan for a weapon salvager on guard, after its target scan.
static func plan_guard(sim: Simulation, unit: Dictionary) -> void:
	var combat: Dictionary = unit.combat
	if combat.target_id != null:
		combat.idle_since = sim._tick
		if combat.goal != null: _halt(sim, unit)
	elif combat.goal != null:
		_plan_trip(sim, unit)

# Combat wins: the unit stops where it stands and guards there.
static func _halt(sim: Simulation, unit: Dictionary) -> void:
	unit.combat.goal = null
	unit.combat.crate = null
	if not sim._chases.has(unit.id): sim._stop_unit(unit)

static func _plan_trip(sim: Simulation, unit: Dictionary) -> void:
	var combat: Dictionary = unit.combat
	var moving: bool = unit.status == "moving" or unit.status == "path_pending"
	if combat.crate != null:
		var crate: Dictionary = _crate_on(sim, combat.crate)
		var wanted: bool = can_tier_up(unit) and not crate.is_empty()
		if moving and wanted and sim._tick < combat.fetch_until: return
		if wanted: combat.failed.append([crate.cell[0], crate.cell[1], sim._tick + FETCH_SKIP_TICKS])
		combat.crate = null
		_head(sim, unit, combat.goal)
	elif not moving:
		combat.goal = null

static func _crate_on(sim: Simulation, cell: Array) -> Dictionary:
	for crate: Dictionary in sim._crates:
		if crate.cell == cell: return crate
	return {}
