extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Salvage = preload("res://scripts/simulation/salvage.gd")
const Profiler = preload("res://scripts/debug/profiler.gd")
const MapData = preload("res://scripts/simulation/map_data.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")

const START_CREDITS: int = 10000
const DECISION_TICKS: int = 30
const TICKS_PER_SECOND: int = 30
const DEFENCE_RADIUS: float = 10.0
const RELEASE_RADIUS: float = 16.0
const FIRST_WAVE_TICK: int = 5400
const WAVE_GAPS: Array[int] = [2700, 2700, 1800]
const WAVE_WAIT: int = 1800
const WAVE_SIZES: Array[int] = [8, 12, 16, 20, 24, 28, 32]
const WAVE0_UNITS: int = 16
const DEF_UNITS: int = 4
const DEF_REACH: float = 8.0
const ROUTE_STEP: float = 8.0
const DEFENCE_STRIDE: int = 7
const RALLY_RADIUS: float = 6.0
const DISTANCE_STEP: float = 4.0
const DETOUR_REACH: float = 10.0
const DETOUR_CALM: int = 90
const LET_GO_TICKS: int = 300
const SWITCH_CAP: int = 300
const FLEE_STEP: float = 0.5
const HOLD_LAPSE: int = 1800
const SEEN_TICKS: int = 5400
const ANTI_TURNS: int = 3
const SAPPER_TURNS: int = 3
const RIDER_SLACK: float = 2.0
const SHIFT_FLOOR_UNITS: int = 4
const BOT_META := &"skirmish_bot"
const BOT_TEAM_META := &"skirmish_bot_team"
const MAP_PATH := "res://data/maps/skirmish.json"

static var _skirmish_map: Dictionary = {}

# Cost per unit: a quantity order (Militia) pays for several units at once.
static func unit_cost(kind: String) -> int:
	var row: Dictionary = Registry.kind(kind)
	@warning_ignore("integer_division")
	return int(row.get("cost", 0)) / int(row.get("quantity", 1))

# Integer mean over what the opening can build, never scaled: leaving out the heavy keeps every wave target as before the heavies, and the Sapper, which never joins a wave.
static func faction_unit_cost(faction_id: String) -> int:
	var kinds: Array = []
	var producers: Dictionary = Registry.faction(faction_id).units_for
	for producer: String in producers:
		if not Registry.faction(faction_id).bot_after_first_wave.has(producer): kinds.append_array(producers[producer].filter(func(kind: String) -> bool: return not _is_sapper(kind)))
	@warning_ignore("integer_division")
	return _cost_sum(kinds) / kinds.size()

static func team_memory(seat_or_sim: RefCounted, team: int) -> Dictionary:
	return _real(seat_or_sim).get_meta(BOT_TEAM_META, {}).get(team, {}).duplicate(true)

static func default_faction() -> String:
	return Registry.Factions.DEFAULT_FACTION

static func build_order(faction: String) -> Array:
	return Registry.faction(faction).build_order

# Full damage to human armour and less to tank armour, read off the weapon.
static func anti_infantry(kind: String) -> bool:
	var damage_type: String = CombatDefinitions.weapon(CombatDefinitions.profile(kind).get("weapon", "")).get("damage_type", "")
	return CombatDefinitions.armor_percent("human", damage_type) == 100 and CombatDefinitions.armor_percent("tank", damage_type) < 100

static func unit_for(faction: String, producer: String, owned: Array = []) -> String:
	return _least_owned(Registry.faction(faction).units_for.get(producer, []), owned)

static func _least_owned(units: Array, owned: Array) -> String:
	var pick: String = ""
	for kind: String in units:
		if pick.is_empty() or owned.count(kind) < owned.count(pick): pick = kind
	return pick

static func origin(kind: String, player: int) -> Vector2i:
	return MapData.slot(_default_map(), player, kind)

static func freeze_map() -> void:
	_default_map().make_read_only()

static func map_frozen() -> bool:
	return _skirmish_map.is_read_only()

static func _default_map() -> Dictionary:
	if _skirmish_map.is_empty(): _skirmish_map = MapData.load(MAP_PATH)
	return _skirmish_map

static func _slot(sim: RefCounted, kind: String, player: int) -> Vector2i:
	var map: Dictionary = sim.map_data()
	return MapData.slot(map if not map.is_empty() else _default_map(), player, kind)

static func create(with_match: bool = true, second_controller: String = "human", factions: Dictionary = Registry.Factions.DEFAULT_SKIRMISH, map_path: String = MAP_PATH, starts: Array[int] = [], seat_count: int = 2, teams: Array[int] = []) -> Simulation:
	var ids: Array[int] = []
	var seats: Array[Dictionary] = []
	for seat in range(1, seat_count + 1):
		ids.append(seat)
		seats.append({"seat": seat, "team": teams[seat - 1] if not teams.is_empty() else seat, "controller": "human" if seat == 1 else second_controller, "credits": START_CREDITS})
	for seat in seats:
		if factions.has(seat.seat): seat.faction = factions[seat.seat]
		seat.defer = not factions.has(seat.seat)
	var map: Dictionary = _default_map() if map_path == MAP_PATH else MapData.load(map_path)
	if not starts.is_empty():
		map = MapData.with_starts(map, starts)
		if map.is_empty(): push_error("Chosen starts not on map: " + str(starts))
	var sim: Simulation = MapData.create(map, seats)
	if not with_match: return sim
	if seats.any(func(seat: Dictionary) -> bool: return seat.defer): sim.begin_setup(ids)
	else: sim.start_match(ids)
	return sim

static func issue_opponent(sim: RefCounted, player: int = 2, attack_tick: int = FIRST_WAVE_TICK) -> void:
	issue_opponents(sim, [player], attack_tick)

static func issue_opponents(sim: RefCounted, players: Array[int], attack_tick: int = FIRST_WAVE_TICK) -> void:
	for player in players:
		if not decides(sim.tick(), player): continue
		var zone: int = Profiler.begin()
		decide(sim, player, attack_tick)
		Profiler.end(&"opponent.decide", zone)

# Seat k decides on ticks k, k + 30, ...: six seats on one tick made the team match's worst tick.
static func decides(tick: int, player: int) -> bool:
	return tick % DECISION_TICKS == player % DECISION_TICKS

static func next_decision(tick: int, player: int) -> int:
	return tick + 1 + posmod(player - tick - 1, DECISION_TICKS)

static func decide(sim: RefCounted, player: int, attack_tick: int = FIRST_WAVE_TICK) -> void:
	_decide(sim, player, attack_tick, _real(sim).bot_state(player))

# A seat wrapper or command recorder is rebuilt every decision; memory and state live on the simulation.
static func _real(seat_or_sim: RefCounted) -> RefCounted:
	return seat_or_sim.simulation() if seat_or_sim.has_method("simulation") else seat_or_sim

static func _context(sim: RefCounted, player: int, state: Dictionary) -> Dictionary:
	var sequence: int = -1
	for entry: Variant in state.last_sequences:
		if entry.player == player: sequence = entry.sequence
	var credits: int = 0
	for entry: Dictionary in state.players:
		if entry.id == player: credits = entry.credits
	var teams := {}
	for entry: Dictionary in state.players: teams[entry.id] = entry.team
	return {"sim": sim, "player": player, "tick": state.tick, "sequence": sequence, "credits": credits, "start_credits": credits, "teams": teams}

static func _decide(sim: RefCounted, player: int, attack_tick: int, state: Dictionary) -> void:
	var ctx: Dictionary = _context(sim, player, state)
	_bot(sim, player)
	var wave_clock: Dictionary = _team_entry(sim, ctx.teams.get(player, player), attack_tick)
	_observe(ctx, state, wave_clock)
	_remember(ctx, state, _bot(sim, player))
	var buildings: Array = state.buildings.filter(func(building: Dictionary) -> bool: return building.owner == player)
	var faction: String = _faction(state, player)
	ctx.faction = faction
	_build(ctx, state, buildings, faction, wave_clock.wave > 0)
	_produce(ctx, state, buildings, faction, wave_clock)
	var defending: Dictionary = _defend(ctx, state, buildings)
	_sap(ctx, state, buildings)
	_scout(ctx, state, _bot(sim, player), wave_clock, defending)
	if wave_clock.wave > 0 or state.tick >= wave_clock.due: _attack(ctx, state, defending, wave_clock)
	# Only a live seat's decision is a team decision for released_by.
	if buildings.any(func(building: Dictionary) -> bool: return Registry.kind(building.kind).counts_for_victory): wave_clock.prev = state.tick

static func _send(ctx: Dictionary, payload: Dictionary) -> bool:
	payload.tick = ctx.tick
	payload.player = ctx.player
	payload.sequence = ctx.sequence + 1
	if not ctx.sim.issue_command(payload).ok: return false
	ctx.sequence += 1
	return true

static func _build(ctx: Dictionary, state: Dictionary, buildings: Array, faction: String, late: bool) -> void:
	var builder: int = -1
	for unit: Dictionary in state.entities:
		if unit.owner == ctx.player and Registry.is_builder(unit.kind) and not unit.has("hole_id"):
			builder = unit.id
			break
	if builder == -1: return
	for building: Variant in buildings:
		if building.completed or building.has("hole_id"): continue
		if building.builder_id == null: _send(ctx, {"type": "resume_build", "builder_id": builder, "building_id": building.id})
		return
	var kind: String = _first_missing(buildings, faction, late)
	if kind.is_empty(): return
	var cost: int = Definitions.building(kind).cost
	var site: Vector2i = _slot(ctx.sim, kind, ctx.player)
	if ctx.credits < cost: return
	if not _site_lit(ctx, state, kind, site):
		var goal: Vector2 = build_spot(_map_of(ctx.sim), kind, site, _row(state.entities, builder).position)
		_send(ctx, {"type": "move", "entity_ids": [builder], "target": [goal.x, goal.y]})
		return
	if _send(ctx, {"type": "build", "builder_id": builder, "building_kind": kind, "origin": [site.x, site.y]}): ctx.credits -= cost

# A build is placed only on lit ground (P22), so the builder walks to a fogged site first, to a cell beside it: one inside would block the site.
static func build_spot(map: Dictionary, kind: String, site: Vector2i, position: Array) -> Vector2:
	var from := Vector2(position[0], position[1])
	var best := Vector2.INF
	for cell: Vector2i in Construction.perimeter(kind, site):
		if not _open(map, cell): continue
		var centre := Vector2(cell) + Vector2(0.5, 0.5)
		if best == Vector2.INF or centre.distance_squared_to(from) < best.distance_squared_to(from): best = centre
	return best if best != Vector2.INF else Vector2(site) + Vector2(0.5, 0.5)

static func _open(map: Dictionary, cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < map.cells.size() and cell.x >= 0 and cell.x < map.cells[cell.y].length() and map.cells[cell.y][cell.x] == "."

static func _site_lit(ctx: Dictionary, state: Dictionary, kind: String, site: Vector2i) -> bool:
	if not state.has("fog"): return true
	var width: int = int(_map_of(ctx.sim).size[0])
	for cell: Vector2i in Construction.cells(kind, site):
		if state.fog[cell.y * width + cell.x] != 1: return false
	return true

static func _first_missing(buildings: Array, faction: String, late: bool) -> String:
	for kind: String in build_order(faction):
		if not late and Registry.faction(faction).bot_after_first_wave.has(kind): continue
		if not buildings.any(func(building: Dictionary) -> bool: return building.kind == kind or building.get("rebuild", {}).get("kind") == kind): return kind
	return ""

static func _produce(ctx: Dictionary, state: Dictionary, buildings: Array, faction: String, clock: Dictionary) -> void:
	var mine: Array = state.entities.filter(func(unit: Dictionary) -> bool: return unit.owner == ctx.player and not unit.has("hole_id"))
	var replace_builder: bool = not mine.any(func(unit: Dictionary) -> bool: return Registry.is_builder(unit.kind))
	var has_builder: bool = not replace_builder
	var rest: Array = []
	var start_unit: String = Registry.faction(faction).start_unit
	var per_depot: int = Registry.faction(faction).bot_collectors_per_supply_center
	var depots: int = buildings.filter(func(building: Dictionary) -> bool: return building.completed and not building.has("hole_id") and Registry.kind(building.kind).receives_supply).size()
	var owned: Array = mine.map(func(unit: Dictionary) -> String: return unit.kind)
	var queued: Array = []
	for building: Variant in buildings: queued.append_array(building.queue.map(func(entry: Dictionary) -> String: return entry.kind))
	for building: Variant in buildings:
		if not building.completed or not building.queue.is_empty(): continue
		var row: Dictionary = Registry.kind(building.kind)
		var kind: String = _unit_pick(ctx, building, buildings, owned)
		var collector: String = _collector_kind(row)
		if row.produces.has(start_unit) and replace_builder: kind = start_unit
		elif not collector.is_empty() and owned.count(collector) + queued.count(collector) < per_depot * depots: kind = collector
		elif clock.wave > 0:
			rest.append(building)
			continue
		if kind.is_empty(): continue
		_buy(ctx, building, kind, owned)
		if kind == start_unit: replace_builder = false
	if clock.wave > 0: _spend_rest(ctx, rest, buildings, faction, owned, queued, has_builder)

static func _buy(ctx: Dictionary, building: Dictionary, kind: String, owned: Array) -> bool:
	var cost: int = Definitions.unit(kind).cost
	if ctx.credits < cost or not _send(ctx, {"type": "produce", "building_id": building.id, "unit_kind": kind}): return false
	ctx.credits -= cost
	owned.append(kind)
	var faction: Dictionary = Registry.faction(ctx.faction)
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	var buys: Dictionary = bot.get_or_add("buys", {})
	buys[building.id] = buys.get(building.id, 0) + 1
	if faction.bot_after_first_wave.has(building.kind): bot.line_before_heavy = faction.bot_line_per_heavy
	elif _is_factory(ctx.faction, building.kind): bot.line_before_heavy = bot.get("line_before_heavy", 0) - 1
	return true

# BR7, from wave 1: an idle factory short of its pick's price holds the credits while vehicles are short of the faction's share of army value, and a lost factory is saved for while the builder lives and its price is not met; a hold lapses for one decision after HOLD_LAPSE ticks without income.
static func _spend_rest(ctx: Dictionary, rest: Array, buildings: Array, faction: String, owned: Array, queued: Array, has_builder: bool) -> void:
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	var share: int = Registry.faction(faction).bot_vehicle_share
	var army: int = 0
	var vehicles: int = 0
	# A queued order is worth its full price: a quantity order yields several units.
	var priced: Array = owned.map(func(kind: String) -> Array: return [kind, unit_cost(kind)]) + queued.map(func(kind: String) -> Array: return [kind, Definitions.unit(kind).cost])
	for entry: Array in priced:
		if not _is_army(entry[0]): continue
		army += entry[1]
		if _is_vehicle(entry[0]): vehicles += entry[1]
	var missing: String = _first_missing(buildings, faction, true)
	var held: bool = has_builder and _is_factory(faction, missing) and ctx.credits < Definitions.building(missing).cost
	var bought := {}
	for building: Dictionary in rest:
		if held or vehicles * 100 >= share * army: break
		if not _is_factory(faction, building.kind): continue
		var pick: String = _unit_pick(ctx, building, buildings, owned)
		if pick.is_empty(): continue
		if not _buy(ctx, building, pick, owned):
			if ctx.credits >= Definitions.unit(pick).cost: continue
			held = true
			break
		army += Definitions.unit(pick).cost
		vehicles += Definitions.unit(pick).cost
		bought[building.id] = true
	if held and not _lapses(bot, ctx): return
	bot.erase("hold_since")
	bot.erase("hold_credits")
	for building: Dictionary in rest:
		if bought.has(building.id): continue
		var kind: String = _unit_pick(ctx, building, buildings, owned)
		if not kind.is_empty(): _buy(ctx, building, kind, owned)

# The lapse clock restarts whenever credits rose since the last held decision; stored after this decision's buys, so a buy never hides income.
static func _lapses(bot: Dictionary, ctx: Dictionary) -> bool:
	if ctx.start_credits > bot.get("hold_credits", -1): bot.hold_since = ctx.tick
	bot.hold_credits = ctx.credits
	return ctx.tick - bot.hold_since >= HOLD_LAPSE

static func _is_army(kind: String) -> bool:
	return not Registry.is_builder(kind) and Registry.collects(kind).is_empty()

static func _is_sapper(kind: String) -> bool:
	return CombatDefinitions.weapon(CombatDefinitions.profile(kind).get("weapon", "")).get("suicide", false)

static func _is_vehicle(kind: String) -> bool:
	return Registry.kind(kind).get("class", "") == "vehicle"

static func _is_factory(faction: String, kind: String) -> bool:
	return Registry.faction(faction).units_for.get(kind, []).any(_is_vehicle)

# Decision 15-3: once the heavy building stands, every bot_line_per_heavy line vehicles are followed by a heavy, and the factory not due waits.
static func _unit_pick(ctx: Dictionary, building: Dictionary, buildings: Array, owned: Array) -> String:
	var faction: String = ctx.faction
	var producer: String = building.kind
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	var late: Array = Registry.faction(faction).bot_after_first_wave
	var heavy_up: bool = buildings.any(func(building: Dictionary) -> bool: return late.has(building.kind) and building.completed and not building.has("hole_id") and _is_factory(faction, building.kind))
	if heavy_up and _is_factory(faction, producer) and late.has(producer) != (bot.get("line_before_heavy", 0) <= 0): return ""
	return _least_owned(_turn_kinds(ctx, building, bot), owned)

# Two turns in three go to the producer's anti-infantry kinds while the seen army is mostly infantry; a producer with none (or only those) keeps all its kinds.
# A Sapper may take every third buy of a building and only while an enemy vehicle is remembered; a skipped turn is not paid back.
static func _turn_kinds(ctx: Dictionary, building: Dictionary, bot: Dictionary) -> Array:
	var bought: int = bot.get("buys", {}).get(building.id, 0)
	var sapper_turn: bool = ctx.vehicle_seen and bought % SAPPER_TURNS == SAPPER_TURNS - 1
	var units: Array = Registry.faction(ctx.faction).units_for.get(building.kind, []).filter(func(kind: String) -> bool: return sapper_turn or not _is_sapper(kind))
	if not ctx.infantry_army: return units
	var anti_turn: bool = bought % ANTI_TURNS != ANTI_TURNS - 1
	var turn: Array = units.filter(func(kind: String) -> bool: return anti_infantry(kind) == anti_turn)
	return turn if not turn.is_empty() else units

# Enemy army units the bot has had in sight, by id: each counts for SEEN_TICKS after its last sighting, and is dropped sooner once the bot sees its last spot without it.
static func _remember(ctx: Dictionary, state: Dictionary, bot: Dictionary) -> void:
	var seen: Dictionary = bot.get_or_add("seen_army", {})
	var in_sight := {}
	var army := {}
	for unit: Dictionary in state.entities:
		if not _hostile(ctx, unit.owner) or unit.has("container_id"): continue
		var kind: String = unit.kind
		if not army.has(kind): army[kind] = _is_army(kind)
		if not army[kind]: continue
		in_sight[unit.id] = true
		var row: Variant = seen.get(unit.id)
		if row == null: seen[unit.id] = {"kind": kind, "tick": ctx.tick, "cell": Vector2i(floori(unit.position[0]), floori(unit.position[1]))}
		else:
			row.kind = kind
			row.tick = ctx.tick
			row.cell = Vector2i(floori(unit.position[0]), floori(unit.position[1]))
	var infantry: int = 0
	var total: int = 0
	var vehicle_seen: bool = false
	var costs := {}
	for id: int in seen.keys():
		var row: Dictionary = seen[id]
		if ctx.tick - row.tick >= SEEN_TICKS or (not in_sight.has(id) and _cell_lit(ctx, state, row.cell)):
			seen.erase(id)
			continue
		var kind: String = row.kind
		if not costs.has(kind): costs[kind] = [unit_cost(kind), Registry.kind(kind).get("class", "")]
		total += costs[kind][0]
		if costs[kind][1] == "infantry": infantry += costs[kind][0]
		elif costs[kind][1] == "vehicle": vehicle_seen = true
	ctx.vehicle_seen = vehicle_seen
	ctx.infantry_army = infantry * 2 > total and total >= SHIFT_FLOOR_UNITS * faction_unit_cost(_faction(state, ctx.player))

static func _cell_lit(ctx: Dictionary, state: Dictionary, cell: Vector2i) -> bool:
	return not state.has("fog") or state.fog[cell.y * int(_map_of(ctx.sim).size[0]) + cell.x] == 1

static func _collector_kind(row: Dictionary) -> String:
	if not row.receives_supply: return ""
	for kind: String in row.produces:
		if not Registry.collects(kind).is_empty(): return kind
	return ""

static func _faction(state: Dictionary, player: int) -> String:
	for entry: Dictionary in state.players:
		if entry.id == player: return entry.get("faction", Registry.Factions.DEFAULT_FACTION)
	return Registry.Factions.DEFAULT_FACTION

static func _enemies(ctx: Dictionary, state: Dictionary) -> Array:
	var enemies: Array = state.entities.filter(func(unit: Dictionary) -> bool: return _hostile(ctx, unit.owner) and not Registry.air_kinds.has(unit.kind) and not unit.has("container_id"))
	enemies.append_array(state.buildings.filter(func(building: Dictionary) -> bool: return _hostile(ctx, building.owner) and not Combat.masked(building)))
	return enemies

static func _own_units(ctx: Dictionary, state: Dictionary) -> Dictionary:
	var mine := {}
	for unit: Dictionary in state.entities:
		if unit.owner == ctx.player: mine[unit.id] = unit
	return mine

static func _attack(ctx: Dictionary, state: Dictionary, skip: Dictionary, clock: Dictionary) -> void:
	var enemies: Array = _enemies(ctx, state)
	var mine: Dictionary = _own_units(ctx, state)
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	_drive_waves(ctx, state, bot, mine, enemies, skip, clock)
	_gather(ctx, state, bot, mine, enemies, skip, clock)

static func _memory(seat_or_sim: RefCounted, key: StringName) -> Dictionary:
	var sim: RefCounted = _real(seat_or_sim)
	if not sim.has_meta(key): sim.set_meta(key, {})
	return sim.get_meta(key)

# Creating the entry is what makes a seat a live bot, so it happens before any gate.
static func _bot(seat_or_sim: RefCounted, player: int) -> Dictionary:
	return _memory(seat_or_sim, BOT_META).get_or_add(player, {"waves": [], "chase": {}, "recalled": {}, "homing": {}})

# left_units is -1 after wave 0: only the first wave has a unit cap.
static func _team_entry(seat_or_sim: RefCounted, team: int, first_due: int) -> Dictionary:
	return _memory(seat_or_sim, BOT_TEAM_META).get_or_add(team, {"wave": 0, "due": first_due, "prev": -1, "released_by": "", "launched_at": -1, "objective": null, "attacked_at": {}, "left_cost": 0, "left_units": 0, "joiners": [], "checked": {}, "enemy_cell": null, "pile_lit": {}, "scout": null, "scout_wave": -1, "scout_goal": null})

static func _drive_waves(ctx: Dictionary, state: Dictionary, bot: Dictionary, mine: Dictionary, enemies: Array, skip: Dictionary, clock: Dictionary) -> void:
	var live: Array = []
	for wave: Dictionary in bot.waves:
		var hurt: Variant = _hurt(wave, mine)
		wave.ids = wave.ids.filter(func(id: int) -> bool: return mine.has(id))
		if wave.ids.is_empty(): continue
		var centre: Vector2 = _centre(wave.ids, mine)
		if hurt != null: wave.hit_at = ctx.tick
		if _let_go(ctx, wave, mine, enemies, skip, clock):
			live.append(wave)
			continue
		var regroup: bool = wave.regroup
		wave.regroup = false
		_end_detour(wave, mine, enemies, ctx.tick)
		if hurt != null: _repick(wave, centre, hurt, mine, enemies, ctx.tick)
		wave.chase = _positions([wave.detour], enemies)
		var hits: Array = enemies.filter(func(enemy: Dictionary) -> bool: return enemy.id == wave.target)
		var switched: bool = false
		if wave.detour != null or hits.is_empty() or wave.diverted:
			var target: Variant = wave.detour if wave.detour != null else _follow(clock, centre, enemies, state.has("fog"))
			wave.diverted = wave.detour != null
			if target == null:
				if _search(ctx, state, clock, wave, centre, mine, skip, regroup): live.append(wave)
				continue
			switched = (not hits.is_empty() or wave.target == null) and target != wave.target
			wave.target = target
		live.append(wave)
		var pool: Array = wave.ids.filter(func(id: int) -> bool: return not skip.has(id) and (switched or regroup or _idle(mine[id])))
		# BR8: marches at the slowest unit's speed; a detour fights at full speed.
		var order := {"type": "attack", "entity_ids": pool, "target_id": wave.target}
		if wave.detour == null: order.group_speed = true
		if not pool.is_empty(): _send(ctx, order)
	bot.waves = live

static func _new_wave(ids: Array, target: Variant, mine: Dictionary) -> Dictionary:
	return {"ids": ids, "target": target, "detour": null, "diverted": false, "hit_at": -1, "switched_at": -SWITCH_CAP, "let_go": {}, "chase": {}, "regroup": false, "hp": _hp_of(ids, mine), "riders": {}}

# The Sappers idle at the rally when a wave leaves ride along; value is the point a rider was last sent to follow, null when it has none.
static func _boarding(ctx: Dictionary, bot: Dictionary, mine: Dictionary) -> Dictionary:
	var rally: Vector2 = _rally(ctx.sim, ctx.player)
	var riding: Dictionary = _riding(bot)
	var boarding := {}
	for id: int in mine:
		if _is_sapper(mine[id].kind) and _idle(mine[id]) and not riding.has(id) and _at_rally(mine[id].position, rally): boarding[id] = null
	return boarding

static func _riding(bot: Dictionary) -> Dictionary:
	var riding := {}
	for wave: Dictionary in bot.waves:
		for id: int in wave.riders: riding[id] = wave
	return riding

static func _hp_of(ids: Array, mine: Dictionary) -> Dictionary:
	var hp := {}
	for id: int in ids: hp[id] = mine[id].hp
	return hp

static func _hurt(wave: Dictionary, mine: Dictionary) -> Variant:
	var before: Dictionary = wave.hp
	var hurt: Array = before.keys().filter(func(id: int) -> bool: return mine.has(id) and mine[id].hp < before[id])
	var died: bool = before.keys().any(func(id: int) -> bool: return not mine.has(id))
	wave.hp = _hp_of(wave.ids.filter(func(id: int) -> bool: return mine.has(id)), mine)
	return hurt if died or not hurt.is_empty() else null

static func _end_detour(wave: Dictionary, mine: Dictionary, enemies: Array, tick: int) -> void:
	if wave.detour == null: return
	var found: Array = enemies.filter(func(enemy: Dictionary) -> bool: return enemy.id == wave.detour)
	if found.is_empty():
		wave.detour = null
	elif not _near_wave(wave, mine, found[0]):
		wave.let_go[wave.detour] = tick
		wave.detour = null
	elif tick - wave.hit_at >= DETOUR_CALM:
		wave.detour = null

# A chaser that cannot hit a fleeing detour target stops where it stands; the wave marks the target and, at the next decision, sends every unit back to its objective.
static func _let_go(ctx: Dictionary, wave: Dictionary, mine: Dictionary, enemies: Array, skip: Dictionary, clock: Dictionary) -> bool:
	if wave.detour == null or wave.detour == clock.objective: return false
	var found: Array = enemies.filter(func(enemy: Dictionary) -> bool: return enemy.id == wave.detour)
	if found.is_empty(): return false
	var dropped: Array = _dropped(wave.ids.filter(func(id: int) -> bool: return not skip.has(id)), found[0], mine, enemies, wave.chase.get(wave.detour), ctx.teams)
	if dropped.is_empty() or not _send(ctx, {"type": "stop", "entity_ids": dropped}): return false
	wave.let_go[wave.detour] = ctx.tick
	wave.detour = null
	wave.regroup = true
	wave.chase = {}
	return true

# Positions of the enemy units among `ids`, to tell at the next decision whether one is walking away.
static func _positions(ids: Array, enemies: Array) -> Dictionary:
	var at := {}
	for enemy: Dictionary in enemies:
		if ids.has(enemy.id) and enemy.has("position"): at[enemy.id] = enemy.position
	return at

# The units of `ids` that chase `target` from beyond their reach while it flees under the guns of a visible finished enemy of its team that shoots none of `ids`.
static func _dropped(ids: Array, target: Dictionary, mine: Dictionary, enemies: Array, was: Variant, teams: Dictionary) -> Array:
	var chasers: Array = ids.filter(func(id: int) -> bool: return mine[id].combat != null and mine[id].combat.mode == "attack" and mine[id].combat.target_id == target.id and _flees(mine[id], target, was))
	if chasers.is_empty() or not enemies.any(func(enemy: Dictionary) -> bool: return _covers(enemy, target, ids, teams)): return []
	return chasers.filter(func(id: int) -> bool: return Combat.edge_gap(mine[id], target) > Combat.reach_of(mine[id].kind))

static func _flees(unit: Dictionary, target: Dictionary, was: Variant) -> bool:
	if was == null or not target.has("position"): return false
	var now_x: float = target.position[0] - unit.position[0]
	var now_y: float = target.position[1] - unit.position[1]
	var was_x: float = was[0] - unit.position[0]
	var was_y: float = was[1] - unit.position[1]
	return sqrt(now_x * now_x + now_y * now_y) > sqrt(was_x * was_x + was_y * was_y) + FLEE_STEP

static func _covers(enemy: Dictionary, target: Dictionary, ids: Array, teams: Dictionary) -> bool:
	if enemy.id == target.id or enemy.has("ghost") or not enemy.get("completed", true) or Registry.kind(enemy.kind).get("weapon", "").is_empty(): return false
	if teams.get(enemy.owner, 0) != teams.get(target.owner, -1): return false
	if enemy.get("combat") != null and ids.has(enemy.combat.target_id): return false
	return Combat.edge_gap(target, enemy) <= Combat.reach_of(enemy.kind)

static func _repick(wave: Dictionary, centre: Vector2, hurt: Array, mine: Dictionary, enemies: Array, tick: int) -> void:
	if tick - wave.switched_at < SWITCH_CAP: return
	var pick: Variant = _detour(wave, centre if hurt.is_empty() else _centre(hurt, mine), hurt, mine, enemies, tick)
	if pick == null or pick == wave.detour: return
	wave.detour = pick
	if pick != wave.target: wave.switched_at = tick

# Attackers (defences first), then shooters, then any armed enemy within reach; remembered buildings and building sites are never candidates.
static func _detour(wave: Dictionary, at: Vector2, hurt: Array, mine: Dictionary, enemies: Array, tick: int) -> Variant:
	var armed: Array = enemies.filter(func(enemy: Dictionary) -> bool:
		if not enemy.get("completed", true) or Registry.kind(enemy.kind).get("weapon", "").is_empty(): return false
		return not (wave.let_go.has(enemy.id) and tick - wave.let_go[enemy.id] < LET_GO_TICKS))
	var seen: Array = armed.filter(func(enemy: Dictionary) -> bool: return not enemy.has("ghost"))
	var attackers: Array = seen.filter(func(enemy: Dictionary) -> bool: return enemy.get("combat") != null and wave.ids.has(enemy.combat.target_id) and _near_wave(wave, mine, enemy))
	var groups: Array = [attackers.filter(_is_building), attackers.filter(func(enemy: Dictionary) -> bool: return not _is_building(enemy)), seen.filter(func(enemy: Dictionary) -> bool: return _reaches_any(enemy, hurt, mine)), armed.filter(func(enemy: Dictionary) -> bool: return _reach_squared(at.x, at.y, enemy) <= DETOUR_REACH * DETOUR_REACH)]
	for group: Array in groups:
		if not group.is_empty(): return _best(at, group)
	return null

static func _near_wave(wave: Dictionary, mine: Dictionary, enemy: Dictionary) -> bool:
	return wave.ids.any(func(id: int) -> bool: return _reach_squared(mine[id].position[0], mine[id].position[1], enemy) <= DETOUR_REACH * DETOUR_REACH)

static func _reaches_any(enemy: Dictionary, units: Array, mine: Dictionary) -> bool:
	return units.any(func(id: int) -> bool: return Combat.edge_gap(mine[id], enemy) <= Combat.reach_of(enemy.kind))

# Squared distance from a point to an enemy unit or to the nearest cell of an enemy building, on plain floats.
static func _reach_squared(x: float, y: float, enemy: Dictionary) -> float:
	var near: Array = enemy.get("position", [])
	if enemy.has("origin"):
		var size: Vector2i = Definitions.building(enemy.kind).footprint
		near = [clampf(x, enemy.origin[0], enemy.origin[0] + size.x), clampf(y, enemy.origin[1], enemy.origin[1] + size.y)]
	return (x - near[0]) * (x - near[0]) + (y - near[1]) * (y - near[1])

# The team objective while it stands; a dead one is replaced once, by the first wave that notices, from the live victims' buildings.
# Under fog a team that knows no building searches instead of chasing the one unit it sees.
static func _follow(clock: Dictionary, centre: Vector2, enemies: Array, fogged: bool) -> Variant:
	if enemies.any(func(enemy: Dictionary) -> bool: return enemy.id == clock.objective): return clock.objective
	var buildings: Array = enemies.filter(_is_building)
	var victims: Array = _victims(buildings, clock)
	var standing: Array = buildings.filter(func(building: Dictionary) -> bool: return victims.has(building.owner))
	var target: Variant = _pick(centre, (buildings if fogged else enemies) if standing.is_empty() else standing)
	if target != null: clock.objective = target
	return target

static func _waving(bot: Dictionary) -> Dictionary:
	var waving := {}
	for wave: Dictionary in bot.waves:
		for id: int in wave.ids: waving[id] = true
	return waving

# Idle units outside any wave, split by whether they already stand at the rally; a salvager on a fetch trip or beside a free crate stays out.
static func _rally_split(bot: Dictionary, mine: Dictionary, skip: Dictionary, rally: Vector2, crates: Array) -> Dictionary:
	var waving: Dictionary = _waving(bot)
	var ready: Array = []
	var walking: Array = []
	for id: int in mine:
		if waving.has(id) or skip.has(id) or _is_sapper(mine[id].kind) or not _idle(mine[id]) or _salvaging(mine[id], crates): continue
		(ready if _at_rally(mine[id].position, rally) else walking).append(id)
	return {"ready": ready, "walking": walking}

# shortcut: ignores the unit's failed-crate list and the guarded check, so it may skip the rally until an unfetched crate expires (about 1000 ticks), upgrade when bots idle there in play.
static func _salvaging(unit: Dictionary, crates: Array) -> bool:
	if unit.combat.fetching: return true
	if not unit.combat.tier_up: return false
	var limit: float = Salvage.FETCH_RADIUS * Salvage.FETCH_RADIUS
	for crate: Dictionary in crates:
		var dx: float = unit.position[0] - (crate.cell[0] + 0.5)
		var dy: float = unit.position[1] - (crate.cell[1] + 0.5)
		if dx * dx + dy * dy <= limit and not crate.has("claimed_by"): return true
	return false

static func _gather(ctx: Dictionary, state: Dictionary, bot: Dictionary, mine: Dictionary, enemies: Array, skip: Dictionary, clock: Dictionary) -> void:
	var rally: Vector2 = _rally(ctx.sim, ctx.player)
	var split: Dictionary = _rally_split(bot, mine, skip, rally, state.get("crates", []))
	if not split.walking.is_empty(): _send(ctx, {"type": "move", "entity_ids": split.walking, "target": [rally.x, rally.y]})
	_wave(ctx, state, bot, mine, enemies, split.ready, clock)

static func _wave(ctx: Dictionary, state: Dictionary, bot: Dictionary, mine: Dictionary, enemies: Array, ready: Array, clock: Dictionary) -> void:
	var live: Array[int] = _live_bots(ctx, state)
	if not live.has(ctx.player):
		clock.joiners.erase(ctx.player)
		return
	if clock.joiners.has(ctx.player): _add_to_wave(ctx, state, bot, mine, enemies, ready, clock, live)
	elif ctx.tick >= clock.due: _form(ctx, state, bot, mine, enemies, ready, clock, live)

# The first live bot to see the team's ready cost reach the target (or the wait cap) forms the wave; the others join at their next decision.
static func _form(ctx: Dictionary, state: Dictionary, bot: Dictionary, mine: Dictionary, enemies: Array, ready: Array, clock: Dictionary, live: Array[int]) -> void:
	var kinds: Array = ready.map(func(id: int) -> String: return mine[id].kind)
	var mates: Array = _mates_ready(ctx, state, live)
	kinds.append_array(mates)
	var worth: int = _cost_sum(kinds)
	var capped: bool = ctx.tick >= clock.due + WAVE_WAIT and not kinds.is_empty()
	# Defences only raise the target, so a wave short of the plain one waits without the scan.
	if worth < _wave_target(clock.wave, state, live, 0) and not capped: return
	var scan: Dictionary = _scan_target(ctx, state, enemies, clock, live)
	var search: Variant = null
	if scan.is_empty():
		search = _search_goal(ctx, state, clock, _mean_rally(ctx, live))
		if search == null: return
		scan = {"objective": search, "guards": 0, "target": _wave_target(clock.wave, state, live, 0)}
	var objective: Variant = scan.objective
	var target: int = scan.target
	if worth < target and not capped: return
	if worth < target and scan.guards > 0: objective = _softer(scan.rally, scan.order, scan.buildings, scan.defences, objective)
	# The launcher also takes what its mates' ready units cannot cover.
	@warning_ignore("integer_division")
	var share: int = maxi(target / live.size(), target - _cost_sum(mates))
	@warning_ignore("integer_division")
	var limit: int = maxi(WAVE0_UNITS / live.size(), WAVE0_UNITS - mates.size()) if clock.wave == 0 else ready.size()
	var take: Array = _take(ready, mine, share, limit, ctx.infantry_army and clock.wave > 0)
	if not take.is_empty():
		var order: Dictionary = _search_order(take, search) if search != null else {"type": "attack", "entity_ids": take, "target_id": objective, "group_speed": true}
		if not _send(ctx, order): return
		bot.waves.append(_new_wave(take, null if search != null else objective, mine))
		bot.waves.back().riders = _boarding(ctx, bot, mine)
	clock.released_by = "wait_cap" if worth < target else ("timer" if clock.prev < clock.due else "size")
	clock.launched_at = ctx.tick
	if search == null:
		clock.objective = objective
		clock.attacked_at[_row(scan.buildings, objective).owner] = ctx.tick
	clock.left_cost = maxi(target - _cost_sum(take.map(func(id: int) -> String: return mine[id].kind)), 0)
	clock.left_units = WAVE0_UNITS - take.size() if clock.wave == 0 else -1
	clock.joiners = _joiners(ctx, live)
	clock.due = ctx.tick + WAVE_GAPS[mini(clock.wave, WAVE_GAPS.size() - 1)]
	clock.wave += 1

# Empty when no enemy keeps a building; else the objective, its guards and the wave target they raise.
static func _scan_target(ctx: Dictionary, state: Dictionary, enemies: Array, clock: Dictionary, live: Array[int]) -> Dictionary:
	var buildings: Array = enemies.filter(_is_building)
	var order: Array = _victims(buildings, clock)
	if order.is_empty(): return {}
	var rally: Vector2 = _mean_rally(ctx, live)
	var objective: Variant = _pick(rally, buildings.filter(func(building: Dictionary) -> bool: return building.owner == order[0]))
	var defences: PackedFloat64Array = _defence_rects(_armed(buildings))
	var guards: int = _guard_count(rally, _row(buildings, objective), defences, false)
	return {"buildings": buildings, "order": order, "rally": rally, "objective": objective, "defences": defences, "guards": guards, "target": _wave_target(clock.wave, state, live, guards)}

# Q2 a: while no enemy building is known the waves search with what the bot saw itself (fog from bot_state, start spots and piles from public map data).
static func _observe(ctx: Dictionary, state: Dictionary, clock: Dictionary) -> void:
	if not state.has("fog"): return
	var map: Dictionary = _map_of(ctx.sim)
	var lit: Callable = func(cell: Vector2i) -> bool: return state.fog[cell.y * int(map.size[0]) + cell.x] == 1
	for cell: Vector2i in MapData.spots(map):
		if lit.call(cell): clock.checked[cell] = true
	for index: int in map.sources.size():
		if lit.call(_cell_of(map.sources[index].origin)): clock.pile_lit[index] = ctx.tick
	if clock.enemy_cell != null and lit.call(clock.enemy_cell): clock.enemy_cell = null
	for unit: Dictionary in state.entities:
		if _hostile(ctx, unit.owner) and not Registry.air_kinds.has(unit.kind) and not unit.has("container_id"):
			clock.enemy_cell = Vector2i(floori(unit.position[0]), floori(unit.position[1]))
			break

static func _unchecked_start(ctx: Dictionary, clock: Dictionary, from: Vector2, keep: Variant = null) -> Variant:
	var map: Dictionary = _map_of(ctx.sim)
	var best: Variant = null
	for cell: Vector2i in MapData.spots(map):
		if clock.checked.has(cell): continue
		var spot: Vector2 = Vector2(cell) + Vector2(0.5, 0.5)
		if spot == keep: return spot
		if best == null or from.distance_squared_to(spot) < from.distance_squared_to(best): best = spot
	return best

# Q2 b: until a team knows an enemy building, one of its fast units visits the unchecked map start spots (occupied or not), nearest first, then rejoins normal duty.
# A scout that dies is not replaced until the next wave forms.
static func _scout(ctx: Dictionary, state: Dictionary, bot: Dictionary, clock: Dictionary, skip: Dictionary) -> void:
	if not state.has("fog"): return
	var scout: Variant = clock.scout
	if scout != null and not state.entities.any(func(unit: Dictionary) -> bool: return unit.id == scout): scout = null
	var mine: Dictionary = _own_units(ctx, state)
	if scout != null and not mine.has(scout):
		clock.scout = scout
		return
	var known: bool = state.buildings.any(func(building: Dictionary) -> bool: return _hostile(ctx, building.owner) and not Combat.masked(building))
	var from: Vector2 = Vector2(mine[scout].position[0], mine[scout].position[1]) if scout != null else _rally(ctx.sim, ctx.player)
	var goal: Variant = null if known else _unchecked_start(ctx, clock, from, clock.scout_goal if scout != null else null)
	if goal == null:
		if scout != null:
			var home: Vector2 = _rally(ctx.sim, ctx.player)
			_send(ctx, {"type": "move", "entity_ids": [scout], "target": [home.x, home.y]})
		scout = null
	elif scout == null and clock.scout_wave < clock.wave:
		scout = _fastest(mine, _waving(bot), skip)
		if scout != null:
			clock.scout_wave = clock.wave
			clock.scout_goal = null
	clock.scout = scout
	if scout == null: return
	skip[scout] = true
	if (goal != clock.scout_goal or _idle(mine[scout])) and _send(ctx, {"type": "move", "entity_ids": [scout], "target": [goal.x, goal.y]}): clock.scout_goal = goal

static func _fastest(mine: Dictionary, waving: Dictionary, skip: Dictionary) -> Variant:
	var best: Variant = null
	for id: int in mine:
		if waving.has(id) or skip.has(id) or not _is_army(mine[id].kind) or not _is_vehicle(mine[id].kind): continue
		if best == null or Registry.kind(mine[id].kind).get("speed", 0.0) > Registry.kind(mine[best].kind).get("speed", 0.0): best = id
	return best

# Unchecked map start spots, nearest first; then the cell of the last enemy unit seen; then the pile lit longest ago.
static func _search_goal(ctx: Dictionary, state: Dictionary, clock: Dictionary, from: Vector2) -> Variant:
	if not state.has("fog"): return null
	var map: Dictionary = _map_of(ctx.sim)
	var best: Variant = _unchecked_start(ctx, clock, from)
	if best != null: return best
	if clock.enemy_cell != null: return Vector2(clock.enemy_cell) + Vector2(0.5, 0.5)
	var stale: int = -1
	for index: int in map.sources.size():
		if stale < 0 or clock.pile_lit.get(index, -1) < clock.pile_lit.get(stale, -1): stale = index
	if stale < 0: return null
	return pile_goal(map, map.sources[stale])

# Public map terrain only: a live blocker check would tell the bot what stands there.
static func pile_goal(map: Dictionary, source: Dictionary) -> Vector2:
	var corner := Vector2(_cell_of(source.origin))
	var size := Vector2(Registry.source_footprint(source))
	var sides: Array[Vector2] = [corner + Vector2(size.x / 2.0, size.y + 0.5), corner + Vector2(size.x / 2.0, -0.5), corner + Vector2(size.x + 0.5, size.y / 2.0), corner + Vector2(-0.5, size.y / 2.0)]
	for side: Vector2 in sides:
		if _open(map, Vector2i(side.floor())): return side
	return sides[0]

static func _search_order(ids: Array, goal: Vector2) -> Dictionary:
	return {"type": "attack_move", "entity_ids": ids, "target": [goal.x, goal.y], "group_speed": true}

# A wave with no building to hit keeps searching: idle units go to the next goal, and after a let-go every unit does.
static func _search(ctx: Dictionary, state: Dictionary, clock: Dictionary, wave: Dictionary, centre: Vector2, mine: Dictionary, skip: Dictionary, regroup: bool) -> bool:
	var goal: Variant = _search_goal(ctx, state, clock, centre)
	if goal == null: return false
	wave.target = null
	var pool: Array = wave.ids.filter(func(id: int) -> bool: return not skip.has(id) and (regroup or _idle(mine[id])))
	if not pool.is_empty(): _send(ctx, _search_order(pool, goal))
	return true

static func _map_of(sim: RefCounted) -> Dictionary:
	var map: Dictionary = sim.map_data()
	return map if not map.is_empty() else _default_map()

static func _cell_of(cell: Array) -> Vector2i:
	return Vector2i(int(cell[0]), int(cell[1]))

# A joiner takes its share of what is left and what the joiners after it cannot cover; the last live one takes all of it.
static func _add_to_wave(ctx: Dictionary, state: Dictionary, bot: Dictionary, mine: Dictionary, enemies: Array, ready: Array, clock: Dictionary, live: Array[int]) -> void:
	clock.joiners = clock.joiners.filter(func(player: int) -> bool: return live.has(player))
	var remaining: int = clock.joiners.size()
	clock.joiners.erase(ctx.player)
	var after: Array = _mates_ready(ctx, state, clock.joiners)
	@warning_ignore("integer_division")
	var share: int = maxi(clock.left_cost / remaining, clock.left_cost - _cost_sum(after))
	@warning_ignore("integer_division")
	var limit: int = ready.size() if clock.left_units < 0 else maxi(clock.left_units / remaining, clock.left_units - after.size())
	var take: Array = _take(ready, mine, share, limit, ctx.infantry_army and clock.left_units < 0)
	if take.is_empty(): return
	var objective: Variant = _follow(clock, _centre(take, mine), enemies, state.has("fog"))
	var search: Variant = _search_goal(ctx, state, clock, _mean_rally(ctx, live)) if objective == null else null
	if objective == null and search == null: return
	var order: Dictionary = _search_order(take, search) if search != null else {"type": "attack", "entity_ids": take, "target_id": objective, "group_speed": true}
	if not _send(ctx, order): return
	bot.waves.append(_new_wave(take, objective, mine))
	bot.waves.back().riders = _boarding(ctx, bot, mine)
	clock.left_cost = maxi(clock.left_cost - _cost_sum(take.map(func(id: int) -> String: return mine[id].kind)), 0)
	if clock.left_units >= 0: clock.left_units -= take.size()

static func _joiners(ctx: Dictionary, live: Array[int]) -> Array:
	var others: Array = live.filter(func(player: int) -> bool: return player != ctx.player)
	others.sort_custom(func(a: int, b: int) -> bool: return next_decision(ctx.tick, a) < next_decision(ctx.tick, b))
	return others

# Ready units of the live teammates, counted before they decide (salvagers left out, as _rally_split does); their own _defend may still take some at the join.
static func _mates_ready(ctx: Dictionary, state: Dictionary, live: Array) -> Array:
	var rallies := {}
	var waving := {}
	for player: int in live:
		if player == ctx.player: continue
		rallies[player] = _rally(ctx.sim, player)
		for wave: Dictionary in _bot(ctx.sim, player).waves:
			for id: int in wave.ids: waving[id] = true
	var kinds: Array = []
	var crates: Array = state.get("crates", [])
	for unit: Dictionary in state.entities:
		if not rallies.has(unit.owner) or waving.has(unit.id) or _is_sapper(unit.kind) or not _idle(unit) or _salvaging(unit, crates): continue
		if _at_rally(unit.position, rallies[unit.owner]): kinds.append(unit.kind)
	return kinds

static func _at_rally(position: Array, rally: Vector2) -> bool:
	var dx: float = position[0] - rally.x
	var dy: float = position[1] - rally.y
	return dx * dx + dy * dy <= RALLY_RADIUS * RALLY_RADIUS

# Enemies with a building that keeps them in the match, the one attacked least recently first (never: -1), ties lowest id.
static func _victims(buildings: Array, clock: Dictionary) -> Array:
	var owners: Array = []
	for building: Dictionary in buildings:
		if Registry.kind(building.kind).counts_for_victory and not owners.has(building.owner): owners.append(building.owner)
	owners.sort_custom(func(a: int, b: int) -> bool:
		var seen_a: int = clock.attacked_at.get(a, -1)
		var seen_b: int = clock.attacked_at.get(b, -1)
		return seen_a < seen_b or (seen_a == seen_b and a < b))
	return owners

static func _row(rows: Array, id: Variant) -> Dictionary:
	for row: Dictionary in rows:
		if row.id == id: return row
	return {}

static func _armed(buildings: Array) -> Array:
	return buildings.filter(func(building: Dictionary) -> bool: return building.completed and not Registry.kind(building.kind).get("weapon", "").is_empty())

# Per defence, DEFENCE_STRIDE floats: footprint min x, min y, max x, max y, centre x, centre y, route window.
static func _defence_rects(armed: Array) -> PackedFloat64Array:
	var rects := PackedFloat64Array()
	for defence: Dictionary in armed:
		var box: Vector2i = Definitions.building(defence.kind).footprint
		rects.append_array([defence.origin[0], defence.origin[1], defence.origin[0] + box.x, defence.origin[1] + box.y, defence.origin[0] + box.x / 2.0, defence.origin[1] + box.y / 2.0, DEF_REACH + sqrt(box.x * box.x + box.y * box.y) / 2.0 + 1.0])
	return rects

static func _rect_reach_squared(x: float, y: float, defences: PackedFloat64Array, at: int) -> float:
	var near_x: float = clampf(x, defences[at], defences[at + 2])
	var near_y: float = clampf(y, defences[at + 1], defences[at + 3])
	return (x - near_x) * (x - near_x) + (y - near_y) * (y - near_y)

static func _guard_count(rally: Vector2, goal: Dictionary, defences: PackedFloat64Array, stop_at_first: bool) -> int:
	if defences.is_empty(): return 0
	var size: Vector2i = Definitions.building(goal.kind).footprint
	var goal_x: float = goal.origin[0] + size.x / 2.0
	var goal_y: float = goal.origin[1] + size.y / 2.0
	var length: float = sqrt((goal_x - rally.x) * (goal_x - rally.x) + (goal_y - rally.y) * (goal_y - rally.y))
	var count: int = 0
	for at: int in range(0, defences.size(), DEFENCE_STRIDE):
		if not _guards(rally, goal_x, goal_y, length, defences, at): continue
		count += 1
		if stop_at_first: break
	return count

# A defence counts within DEF_REACH of the goal centre or of a point every ROUTE_STEP cells on the line of that length from the rally to it.
static func _guards(rally: Vector2, goal_x: float, goal_y: float, length: float, defences: PackedFloat64Array, at: int) -> bool:
	if _rect_reach_squared(goal_x, goal_y, defences, at) <= DEF_REACH * DEF_REACH: return true
	if length <= ROUTE_STEP: return false
	var centre_x: float = defences[at + 4]
	var centre_y: float = defences[at + 5]
	# A route point within reach of the footprint lies within reach plus half its diagonal of its centre, so farther steps cannot count; +1 absorbs rounding.
	var window: float = defences[at + 6]
	if absf((centre_x - rally.x) * (goal_y - rally.y) - (centre_y - rally.y) * (goal_x - rally.x)) > window * length: return false
	var near: float = ((centre_x - rally.x) * (goal_x - rally.x) + (centre_y - rally.y) * (goal_y - rally.y)) / length
	for step: int in range(maxi(ceili((near - window) / ROUTE_STEP), 1), floori((near + window) / ROUTE_STEP) + 1):
		var along: float = step * ROUTE_STEP
		if along >= length: return false
		if _rect_reach_squared(rally.x + (goal_x - rally.x) * along / length, rally.y + (goal_y - rally.y) * along / length, defences, at) <= DEF_REACH * DEF_REACH: return true
	return false

# The best building without a counted defence: the objective's player first, then the least recently attacked.
static func _softer(rally: Vector2, order: Array, buildings: Array, defences: PackedFloat64Array, objective: Variant) -> Variant:
	for owner: int in order:
		var open: Array = buildings.filter(func(building: Dictionary) -> bool: return building.owner == owner and _guard_count(rally, building, defences, true) == 0)
		if not open.is_empty(): return _best(rally, open)
	return objective

static func _mean_rally(ctx: Dictionary, live: Array[int]) -> Vector2:
	var sum := Vector2.ZERO
	for player: int in live: sum += _rally(ctx.sim, player)
	return sum / live.size()

# A seat is a live bot once it has decided and while it still owns a building that keeps it in the match.
static func _live_bots(ctx: Dictionary, state: Dictionary) -> Array[int]:
	var decided: Dictionary = _memory(ctx.sim, BOT_META)
	var live: Array[int] = []
	for entry: Dictionary in state.players:
		if ctx.teams[entry.id] != ctx.teams[ctx.player] or not decided.has(entry.id): continue
		if state.buildings.any(func(building: Dictionary) -> bool: return building.owner == entry.id and Registry.kind(building.kind).counts_for_victory): live.append(entry.id)
	return live

static func _wave_target(wave: int, state: Dictionary, live: Array[int], guards: int) -> int:
	var mean: int = 0
	for player in live: mean += faction_unit_cost(_faction(state, player))
	@warning_ignore("integer_division")
	return (WAVE_SIZES[mini(wave, WAVE_SIZES.size() - 1)] * live.size() + (DEF_UNITS * guards if wave > 0 else 0)) * (mean / live.size())

static func _cost_sum(kinds: Array) -> int:
	var sum: int = 0
	for kind: String in kinds: sum += unit_cost(kind)
	return sum

# Vehicles and infantry in turn, each most expensive first (ties lowest id; anti-infantry first when `counter`), until the cost share is reached.
static func _take(ready: Array, mine: Dictionary, share: int, limit: int, counter: bool) -> Array:
	var vehicles: Array = _by_cost(ready.filter(func(id: int) -> bool: return _is_vehicle(mine[id].kind)), mine, counter)
	var others: Array = _by_cost(ready.filter(func(id: int) -> bool: return not _is_vehicle(mine[id].kind)), mine, counter)
	var taken: Array = []
	var sum: int = 0
	var vehicle_turn: bool = true
	while sum < share and taken.size() < limit and not (vehicles.is_empty() and others.is_empty()):
		var id: int = (vehicles if (vehicle_turn and not vehicles.is_empty()) or others.is_empty() else others).pop_front()
		taken.append(id)
		sum += unit_cost(mine[id].kind)
		vehicle_turn = not vehicle_turn
	taken.sort()
	return taken

static func _by_cost(ids: Array, mine: Dictionary, counter: bool) -> Array:
	var order: Array = ids.duplicate()
	order.sort_custom(func(a: int, b: int) -> bool:
		if counter and anti_infantry(mine[a].kind) != anti_infantry(mine[b].kind): return anti_infantry(mine[a].kind)
		var cost_a: int = unit_cost(mine[a].kind)
		var cost_b: int = unit_cost(mine[b].kind)
		return cost_a > cost_b or (cost_a == cost_b and a < b))
	return order

static func _rally(sim: RefCounted, player: int) -> Vector2:
	return Vector2(MapData.start_cell(_map_of(sim), player)) + Vector2(0.5, 0.5)

static func _centre(ids: Array, mine: Dictionary) -> Vector2:
	var sum := Vector2.ZERO
	for id: int in ids: sum += Vector2(mine[id].position[0], mine[id].position[1])
	return sum / ids.size()

static func _hostile(ctx: Dictionary, owner: int) -> bool:
	return owner != ctx.player and ctx.teams.get(owner, 0) != ctx.teams.get(ctx.player, -1)

static func _idle(unit: Dictionary) -> bool:
	return unit.combat != null and unit.combat.mode == "guard" and unit.combat.target_id == null

static func _within(unit: Dictionary, buildings: Array, radius: float) -> bool:
	var at := Vector2(unit.position[0], unit.position[1])
	return buildings.any(func(building: Dictionary) -> bool: return Combat.distance_squared(at, building) <= radius * radius)

static func _defend(ctx: Dictionary, state: Dictionary, buildings: Array) -> Dictionary:
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	_forget_homing(bot, _own_units(ctx, state))
	_recall(ctx, state, buildings)
	var recalled: Dictionary = bot.recalled
	var intruders: Array = state.entities.filter(func(unit: Dictionary) -> bool:
		if not _hostile(ctx, unit.owner) or Registry.air_kinds.has(unit.kind) or unit.has("container_id"): return false
		if recalled.has(unit.id) and ctx.tick - recalled[unit.id] < LET_GO_TICKS: return false
		return _within(unit, buildings, DEFENCE_RADIUS))
	var sent := {}
	if intruders.is_empty(): return sent
	var groups := {}
	var waving: Dictionary = _waving(bot)
	for unit: Dictionary in state.entities:
		if unit.owner != ctx.player or _is_sapper(unit.kind) or waving.has(unit.id) or not (_idle(unit) or bot.homing.has(unit.id)): continue
		var target: Variant = _nearest(unit, intruders)
		if not groups.has(target): groups[target] = []
		groups[target].append(unit.id)
	var targets: Array = groups.keys()
	targets.sort()
	for target: Variant in targets:
		if not _send(ctx, {"type": "attack", "entity_ids": groups[target], "target_id": target}): continue
		for id: Variant in groups[target]:
			sent[id] = true
			bot.homing.erase(id)
		bot.chase.merge(_positions([target], intruders))
	return sent

# An idle Sapper goes at the seen enemy whose blast pays most, at most one Sapper per target; one whose target left the strike area, and one with nothing to do, walks back to the rally.
# A Sapper riding a wave with live units follows their mean position instead of walking back, and is ordered again only once that point is over RIDER_SLACK from the last one it was sent to.
# Only a rider's strike area includes its wave; any other Sapper strikes within DEFENCE_RADIUS of the seat's buildings and otherwise waits at the rally. Sappers stay out of waves and of _defend. shortcut: one Sapper kind exists, so the first one's weapon and size stand for all, upgrade when a second kind is added.
static func _sap(ctx: Dictionary, state: Dictionary, buildings: Array) -> void:
	var sappers: Array = []
	for unit: Dictionary in state.entities:
		if unit.owner == ctx.player and unit.combat != null and _is_sapper(unit.kind): sappers.append(unit)
	if sappers.is_empty(): return
	var mine: Dictionary = _own_units(ctx, state)
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	var waving: Dictionary = _waving(bot)
	var wave_units: Array = waving.keys().filter(func(id: int) -> bool: return mine.has(id)).map(func(id: int) -> Dictionary: return mine[id])
	var rides: Dictionary = _rides(bot, mine)
	var released: Dictionary = _released(bot, mine)
	var seen: Array = _enemies(ctx, state).filter(func(enemy: Dictionary) -> bool: return not enemy.has("ghost"))
	var home: Array[int] = []
	var area: Array[int] = []
	for index: int in seen.size():
		var at_home: bool = _near_home(seen[index], buildings)
		if at_home: home.append(index)
		if at_home or _near_waves(seen[index], wave_units): area.append(index)
	var claimed := {}
	var idle: Array = []
	var walk: Array = []
	for sapper: Dictionary in sappers:
		if sapper.combat.mode == "attack" and sapper.combat.target_id != null:
			if (area if rides.has(sapper.id) else home).any(func(index: int) -> bool: return seen[index].id == sapper.combat.target_id): claimed[sapper.combat.target_id] = true
			elif rides.has(sapper.id):
				rides[sapper.id].wave.riders[sapper.id] = null
				_trail(ctx, sapper.id, rides[sapper.id])
			else: walk.append(sapper.id)
		elif _idle(sapper) or rides.has(sapper.id): idle.append(sapper)
		elif released.has(sapper.id): walk.append(sapper.id)
	var rally: Vector2 = _rally(ctx.sim, ctx.player)
	if not idle.is_empty():
		var open: Callable = func(index: int) -> bool: return not claimed.has(seen[index].id) and not seen[index].has("rebuild") and (_is_building(seen[index]) or _is_vehicle(seen[index].kind))
		var strikes_home: Array = home.filter(open)
		var strikes_wave: Array = area.filter(open)
		var field: Dictionary = {} if strikes_wave.is_empty() else _blast_field(ctx, state, seen, idle[0].kind)
		for sapper: Dictionary in idle:
			var strikes: Array = strikes_wave if rides.has(sapper.id) else strikes_home
			var pick: int = -1 if strikes.is_empty() else _blast_pick(sapper, seen, strikes, field, claimed)
			if pick >= 0 and _send(ctx, {"type": "attack", "entity_ids": [sapper.id], "target_id": seen[pick].id}):
				claimed[seen[pick].id] = true
				if rides.has(sapper.id): rides[sapper.id].wave.riders[sapper.id] = null
			elif rides.has(sapper.id): _trail(ctx, sapper.id, rides[sapper.id])
			elif not _at_rally(sapper.position, rally): walk.append(sapper.id)
	if not walk.is_empty(): _send(ctx, {"type": "move", "entity_ids": walk, "target": [rally.x, rally.y]})

# Each rider of a wave with live units: the wave row and the mean position of those units.
static func _rides(bot: Dictionary, mine: Dictionary) -> Dictionary:
	var rides := {}
	for wave: Dictionary in bot.waves:
		var live: Array = wave.ids.filter(func(id: int) -> bool: return mine.has(id))
		if live.is_empty(): continue
		var at: Vector2 = _centre(live, mine)
		for id: int in wave.riders: rides[id] = {"wave": wave, "at": at}
	return rides

# Riders of a wave whose units are all dead: a moving one is sent home at once instead of walking on to its last point.
static func _released(bot: Dictionary, mine: Dictionary) -> Dictionary:
	var released := {}
	for wave: Dictionary in bot.waves:
		if wave.ids.any(func(id: int) -> bool: return mine.has(id)): continue
		for id: int in wave.riders: released[id] = true
	return released

static func _trail(ctx: Dictionary, id: int, ride: Dictionary) -> void:
	var last: Variant = ride.wave.riders[id]
	if last != null and last.distance_to(ride.at) <= RIDER_SLACK: return
	if _send(ctx, {"type": "move", "entity_ids": [id], "target": [ride.at.x, ride.at.y]}): ride.wave.riders[id] = ride.at

static func _near_waves(enemy: Dictionary, wave_units: Array) -> bool:
	return wave_units.any(func(unit: Dictionary) -> bool: return _reach_squared(unit.position[0], unit.position[1], enemy) <= DETOUR_REACH * DETOUR_REACH)

static func _near_home(enemy: Dictionary, buildings: Array) -> bool:
	var box: Array = _box(enemy)
	return buildings.any(func(building: Dictionary) -> bool: return _box_gap_squared(box, _box(building)) <= DEFENCE_RADIUS * DEFENCE_RADIUS)

# [x0, y0, x1, y1]: a unit is a point, a building its footprint.
static func _box(row: Dictionary) -> Array:
	if not row.has("origin"): return [row.position[0], row.position[1], row.position[0], row.position[1]]
	var size: Vector2i = Definitions.building(row.kind).footprint
	return [row.origin[0], row.origin[1], row.origin[0] + size.x, row.origin[1] + size.y]

static func _box_gap_squared(a: Array, b: Array) -> float:
	var dx: float = maxf(maxf(a[0] - b[2], b[0] - a[2]), 0.0)
	var dy: float = maxf(maxf(a[1] - b[3], b[1] - a[3]), 0.0)
	return dx * dx + dy * dy

# The blast's reach as plain columns: the seen enemies first, so a column index is an index into `seen`, then the bot's own and allied non-Sappers
# (the charge hits allies too); `value` is what the blast takes off each, cost x min(1, damage / hit points), negative for the own side.
static func _blast_field(ctx: Dictionary, state: Dictionary, seen: Array, sapper_kind: String) -> Dictionary:
	var weapon: Dictionary = CombatDefinitions.weapon(CombatDefinitions.profile(sapper_kind).weapon)
	var field := {"x": PackedFloat64Array(), "y": PackedFloat64Array(), "r": PackedFloat64Array(), "value": PackedFloat64Array(), "weapon": weapon, "kind": sapper_kind, "near": {}}
	for enemy: Dictionary in seen: _blast_row(field, enemy, 1.0)
	for unit: Dictionary in state.entities:
		if not _hostile(ctx, unit.owner) and not _is_sapper(unit.kind) and not Registry.air_kinds.has(unit.kind) and not unit.has("container_id"): _blast_row(field, unit, -1.0)
	for building: Dictionary in state.buildings:
		if not _hostile(ctx, building.owner) and not building.has("ghost") and not Combat.masked(building): _blast_row(field, building, -1.0)
	return field

static func _blast_row(field: Dictionary, row: Dictionary, weight: float) -> void:
	var box: Array = _box(row)
	var dealt: float = float(field.weapon.damage) * CombatDefinitions.armor_percent(CombatDefinitions.profile(row.kind).get("armor", ""), field.weapon.damage_type) / 100.0
	field.x.append((box[0] + box[2]) * 0.5)
	field.y.append((box[1] + box[3]) * 0.5)
	field.r.append(CombatDefinitions.radius(row.kind))
	field.value.append(weight * unit_cost(row.kind) * minf(1.0, dealt / maxf(float(row.hp), 1.0)))

# Ties go to the lower id; a target another Sapper holds, a rebuild hole and a soldier whatever they pay are passed over. -1 when nothing pays at least twice the Sapper's cost.
static func _blast_pick(sapper: Dictionary, seen: Array, area: Array, field: Dictionary, claimed: Dictionary) -> int:
	var best: int = -1
	var best_pay: float = 0.0
	for index: int in area:
		if claimed.has(seen[index].id) or seen[index].has("rebuild") or not (_is_building(seen[index]) or _is_vehicle(seen[index].kind)): continue
		var pay: float = _blast_pay(sapper, index, field)
		if pay < 2.0 * unit_cost(sapper.kind): continue
		if best < 0 or pay > best_pay or (pay == best_pay and seen[index].id < seen[best].id):
			best = index
			best_pay = pay
	return best

# The target and everything whose edge the blast ring reaches, as Combat._detonate centres it on the Sapper where it stops to fire.
static func _blast_pay(sapper: Dictionary, target: int, field: Dictionary) -> float:
	var ring: float = field.weapon.primary_radius + Combat.EDGE_EPS
	var cx: float = field.x[target]
	var cy: float = field.y[target]
	var stop: float = Combat.reach_of(field.kind) + CombatDefinitions.radius(field.kind) + field.r[target]
	var dx: float = sapper.position[0] - cx
	var dy: float = sapper.position[1] - cy
	var length: float = sqrt(dx * dx + dy * dy)
	var px: float = sapper.position[0] if length <= stop else cx + dx / length * stop
	var py: float = sapper.position[1] if length <= stop else cy + dy / length * stop
	var pay: float = field.value[target]
	for other: int in _blast_near(field, target, stop + ring):
		var ox: float = field.x[other] - px
		var oy: float = field.y[other] - py
		var reach: float = ring + field.r[other]
		if ox * ox + oy * oy <= reach * reach: pay += field.value[other]
	return pay

# Rows whose circle can touch a blast ring centred within `around` of the target, found once per target for every Sapper.
static func _blast_near(field: Dictionary, target: int, around: float) -> PackedInt32Array:
	if field.near.has(target): return field.near[target]
	var found := PackedInt32Array()
	for other: int in field.x.size():
		var ox: float = field.x[other] - field.x[target]
		var oy: float = field.y[other] - field.y[target]
		var reach: float = around + field.r[other]
		if other != target and ox * ox + oy * oy <= reach * reach: found.append(other)
	field.near[target] = found
	return found

# A chaser comes home when its target is let go, unseen, or has left RELEASE_RADIUS of every building. A let-go intruder is left alone for LET_GO_TICKS, or the unit would be sent again the moment it is home.
static func _recall(ctx: Dictionary, state: Dictionary, buildings: Array) -> void:
	var bot: Dictionary = _bot(ctx.sim, ctx.player)
	var mine: Dictionary = _own_units(ctx, state)
	var chasing: Array = []
	for id: int in mine:
		var combat: Variant = mine[id].combat
		if combat != null and combat.mode == "attack" and combat.target_id != null and not _is_sapper(mine[id].kind): chasing.append(id)
	var was: Dictionary = bot.chase
	bot.chase = {}
	if chasing.is_empty(): return
	var waving: Dictionary = _waving(bot)
	chasing = chasing.filter(func(id: int) -> bool: return not waving.has(id))
	if chasing.is_empty(): return
	var enemies: Array = _enemies(ctx, state)
	var targets := {}
	for id: int in chasing: targets[mine[id].combat.target_id] = true
	bot.chase = _positions(targets.keys(), enemies)
	var home: Array = chasing.filter(func(id: int) -> bool: return not enemies.any(func(enemy: Dictionary) -> bool: return enemy.id == mine[id].combat.target_id))
	for target: Dictionary in enemies.filter(func(enemy: Dictionary) -> bool: return targets.has(enemy.id)):
		var dropped: Array = _dropped(chasing, target, mine, enemies, was.get(target.id), ctx.teams)
		if not dropped.is_empty(): bot.recalled[target.id] = ctx.tick
		var leashed: Array = [] if not target.has("position") or _within(target, buildings, RELEASE_RADIUS) else chasing.filter(func(id: int) -> bool: return mine[id].combat.target_id == target.id)
		for id: int in dropped + leashed:
			if not home.has(id): home.append(id)
	var rally: Vector2 = _rally(ctx.sim, ctx.player)
	if home.is_empty() or not _send(ctx, {"type": "move", "entity_ids": home, "target": [rally.x, rally.y]}): return
	for id: int in home: bot.homing[id] = true

# Zero Hour's guard return rescans on the way home (AIGuardReturnState::update); a walking-home unit stays eligible for _defend until it stops walking.
static func _forget_homing(bot: Dictionary, mine: Dictionary) -> void:
	for id: int in bot.homing.keys():
		if not mine.has(id) or mine[id].combat == null or mine[id].combat.mode != "move": bot.homing.erase(id)

static func _pick(position: Vector2, enemies: Array) -> Variant:
	var buildings: Array = enemies.filter(_is_building)
	return _best(position, enemies if buildings.is_empty() else buildings)

# Score = priority - one point per DISTANCE_STEP cells (min 1): the Zero Hour attack-priority rule, numbers in docs/reference/m7-verification-archive-research.md.
static func _best(position: Vector2, candidates: Array) -> Variant:
	var best: Variant = null
	var best_score: int = 0
	for enemy: Dictionary in candidates:
		var score: int = maxi(_priority(enemy.kind) - floori(sqrt(Combat.distance_squared(position, enemy)) / DISTANCE_STEP), 1)
		if best == null or score > best_score or (score == best_score and enemy.id < best):
			best = enemy.id
			best_score = score
	return best

static func _is_building(enemy: Dictionary) -> bool:
	return not Registry.kind(enemy.kind).has("class")

static func _priority(kind: String) -> int:
	var row: Dictionary = Registry.kind(kind)
	if Registry.is_builder(kind): return 28
	if row.has("class"): return 28 if row["class"] == "vehicle" else 27
	if not row.get("weapon", "").is_empty(): return 29
	var produces: Array = row.get("produces", [])
	if produces.any(Registry.is_builder): return 26
	return 27 if row.get("receives_supply", false) or row.get("power", 0) > 0 or not produces.is_empty() else 1

static func _nearest(unit: Dictionary, enemies: Array) -> int:
	var position := Vector2(unit.position[0], unit.position[1])
	var best: int = -1
	var best_distance: float = INF
	for enemy: Variant in enemies:
		var distance: float = Combat.distance_squared(position, enemy)
		if distance < best_distance or (distance == best_distance and enemy.id < best):
			best = enemy.id
			best_distance = distance
	return best

# F3 text, one line per bot seat; reads memory but never creates any, so it cannot move a digest.
static func debug_lines(sim: RefCounted, players: Array[int]) -> PackedStringArray:
	var lines := PackedStringArray()
	var real: RefCounted = _real(sim)
	if not real.has_meta(BOT_META) or not real.has_meta(BOT_TEAM_META): return lines
	for player: int in players:
		var state: Dictionary = real.bot_state(player)
		var line: String = _debug_line(_context(real, player, state), state)
		if not line.is_empty(): lines.append(line)
	return lines

static func _debug_line(ctx: Dictionary, state: Dictionary) -> String:
	var player: int = ctx.player
	var clocks: Dictionary = ctx.sim.get_meta(BOT_TEAM_META)
	var bots: Dictionary = ctx.sim.get_meta(BOT_META)
	var team: int = ctx.teams.get(player, player)
	if not bots.has(player) or not clocks.has(team): return ""
	var clock: Dictionary = clocks[team]
	var bot: Dictionary = bots[player]
	var mine: Dictionary = _own_units(ctx, state)
	var live: Array[int] = _live_bots(ctx, state)
	if live.is_empty(): live.append(player)
	return " | ".join([
		"Bot %d %s" % [player, _faction(state, player)],
		"W%d %s" % [clock.wave, _due_text(clock.due, ctx.tick)],
		"ready " + _ready_text(ctx, state, bot, mine, clock, live),
		"home " + _home_text(bot, mine),
		"$" + _commas(ctx.credits),
		_producers_text(state, player),
		_objective_text(state, clock)])

static func _commas(value: int) -> String:
	var digits: String = str(value)
	var text: String = ""
	while digits.length() > 3:
		text = "," + digits.substr(digits.length() - 3) + text
		digits = digits.left(digits.length() - 3)
	return digits + text

static func _initials(kind: String) -> String:
	var text: String = ""
	for word: String in kind.substr(kind.find("_") + 1).split("_"): text += word.left(1).to_upper()
	return text

static func _producers_text(state: Dictionary, player: int) -> String:
	var parts := PackedStringArray()
	for building: Dictionary in state.buildings:
		if building.owner != player or not building.completed or building.has("hole_id") or not Registry.kind(building.kind).produces.any(_is_army): continue
		parts.append("%s:%s" % [_initials(building.kind), Registry.kind(building.queue[0].kind).display_name if not building.queue.is_empty() else "-"])
	return " ".join(parts) if not parts.is_empty() else "-"

static func _due_text(due: int, tick: int) -> String:
	if tick < due: return "in %ds" % ceili((due - tick) / float(TICKS_PER_SECOND))
	@warning_ignore("integer_division")
	return "late %d/%ds" % [floori((tick - due) / float(TICKS_PER_SECOND)), WAVE_WAIT / TICKS_PER_SECOND]

static func _home_text(bot: Dictionary, mine: Dictionary) -> String:
	var waving: Dictionary = _waving(bot)
	var vehicles: int = 0
	var infantry: int = 0
	for unit: Dictionary in mine.values():
		if waving.has(unit.id) or not _is_army(unit.kind): continue
		if _is_vehicle(unit.kind): vehicles += 1
		else: infantry += 1
	return "%di/%dv" % [infantry, vehicles]

# The target is the number _form compares: the plain one until an enemy building gives it guards.
static func _ready_text(ctx: Dictionary, state: Dictionary, bot: Dictionary, mine: Dictionary, clock: Dictionary, live: Array[int]) -> String:
	var ready: Array = _rally_split(bot, mine, {}, _rally(ctx.sim, ctx.player), state.get("crates", [])).ready
	var kinds: Array = ready.map(func(id: int) -> String: return mine[id].kind)
	kinds.append_array(_mates_ready(ctx, state, live))
	var scan: Dictionary = _scan_target(ctx, state, _enemies(ctx, state), clock, live)
	var target: int = scan.target if not scan.is_empty() else _wave_target(clock.wave, state, live, 0)
	return "%s/%s" % [_commas(_cost_sum(kinds)), _commas(target)]

static func _objective_text(state: Dictionary, clock: Dictionary) -> String:
	if clock.objective == null: return "->none"
	var row: Dictionary = _row(state.buildings, clock.objective)
	if row.is_empty(): row = _row(state.entities, clock.objective)
	if row.is_empty(): return "->#%d gone" % clock.objective
	return "->%s#%d" % [Registry.kind(row.kind).display_name, row.id]
