extends SceneTree

# P27 first evidence: scripted headless fights, one RUN line each. Usage: godot --headless --path game --script res://scripts/debug/p27_fight.gd
const Simulation = preload("res://scripts/simulation/simulation.gd")

const TICK_CAP: int = 3000
const MAP_SIZE := Vector2i(64, 64)
const MID_Y: float = 32.5
const LEFT_X: float = 20.5
const FIGHT_GAPS: Array[float] = [8.5, 9.0, 9.5]
const REVERSE_GAPS: Array[float] = [14.0, 14.5, 15.0]
const CROSSING_GAPS: Array[float] = [4.0, 4.5, 5.0]
const CROSSING_TICK_CAP: int = 1500
const TICKS_PER_SECOND: float = 30.0

func _init() -> void:
	for gap in FIGHT_GAPS:
		print(_line("atrooper5_v_tank3", gap, _run_fight(gap, false)))
		print(_line("atrooper5_v_tank3_heavy1", gap, _run_fight(gap, true)))
	for gap in REVERSE_GAPS: print(_line("tank3_v_militia6_walking", gap, _run_reverse(gap)))
	for gap in CROSSING_GAPS: print(_line("tank3_v_militia6_crossing", gap, _run_crossing(gap)))
	quit(0)

static func _run_fight(gap: float, heavy: bool) -> Dictionary:
	var sim: Simulation = Simulation.new([], MAP_SIZE)
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	var kinds: Dictionary = {}
	var troopers: Array[int] = _column(sim, 1, LEFT_X, 5, "china_rocket_infantry", kinds)
	var usa_kinds: Array[String] = ["usa_tank", "usa_tank", "usa_tank"]
	if heavy: usa_kinds.insert(1, "usa_heavy_tank")
	var usa: Array[int] = []
	for i in usa_kinds.size():
		usa.append(_spawn(sim, 2, Vector2(LEFT_X + gap, MID_Y + (i - (usa_kinds.size() - 1) / 2.0) * 1.6), usa_kinds[i], kinds))
	_order(sim, 1, troopers, [LEFT_X + gap, MID_Y])
	_order(sim, 2, usa, [LEFT_X, MID_Y])
	return _play(sim, kinds)

# The tanks get no order: they only react, and the militia walk into them.
static func _run_reverse(gap: float) -> Dictionary:
	var sim: Simulation = Simulation.new([], MAP_SIZE)
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	var kinds: Dictionary = {}
	var infantry: Array[int] = _column(sim, 1, LEFT_X, 6, "china_rifle_infantry", kinds, 1.2)
	for i in 3: _spawn(sim, 2, Vector2(LEFT_X + gap, MID_Y + (i - 1) * 1.6), "usa_tank", kinds)
	_order(sim, 1, infantry, [LEFT_X + gap, MID_Y])
	return _play(sim, kinds)

# The militia walk past the tanks at right angles to the line of fire and never shoot; the tanks hold their ground and attack.
static func _run_crossing(gap: float) -> Dictionary:
	var sim: Simulation = Simulation.new([], MAP_SIZE)
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	var kinds: Dictionary = {}
	var tanks: Array[int] = _column(sim, 2, LEFT_X, 3, "usa_tank", kinds, 1.6)
	var walkers: Array[int] = []
	for i in 6: walkers.append(_spawn(sim, 1, Vector2(LEFT_X + gap, 4.5 + i * 1.2), "china_rifle_infantry", kinds))
	_order(sim, 2, tanks, [LEFT_X, MID_Y], "attack_move")
	_order(sim, 1, walkers, [LEFT_X + gap, 60.5], "move")
	return _play(sim, kinds, CROSSING_TICK_CAP)

static func _spawn(sim: Simulation, owner: int, at: Vector2, kind: String, kinds: Dictionary) -> int:
	var id: int = sim.spawn(owner, at, kind)
	assert(id > 0)
	kinds[id] = kind
	return id

static func _column(sim: Simulation, owner: int, x: float, count: int, kind: String, kinds: Dictionary, spacing: float = 0.8) -> Array[int]:
	var ids: Array[int] = []
	for i in count: ids.append(_spawn(sim, owner, Vector2(x, MID_Y + (i - (count - 1) / 2.0) * spacing), kind, kinds))
	return ids

static func _order(sim: Simulation, player: int, ids: Array[int], target: Array, type: String = "attack_move") -> void:
	var result: Dictionary = sim.issue_command({"tick": sim.tick(), "player": player, "sequence": 0, "type": type, "entity_ids": ids, "target": target})
	assert(result.ok, result.error)

static func _play(sim: Simulation, kinds: Dictionary, tick_cap: int = TICK_CAP) -> Dictionary:
	var stats: Dictionary = {"shots": {}, "impacts": {}, "target_there": {}, "any_victim": {}, "intercepts": 0, "laser_ticks": 0, "first_intercept": -1, "last_intercept": -1}
	var finished: bool = false
	while sim.tick() < tick_cap and not finished:
		var owners: Dictionary = {}
		var laser_alive: bool = false
		for unit: Dictionary in sim.snapshot().entities:
			owners[unit.owner] = true
			if unit.kind == "usa_heavy_tank": laser_alive = true
		finished = owners.size() < 2
		if finished: break
		if laser_alive: stats.laser_ticks += 1
		sim.step()
		_tally(sim.combat_events(), kinds, stats)
	return {"ticks": sim.tick(), "finished": finished, "entities": sim.snapshot().entities, "stats": stats}

static func _tally(events: Array[Dictionary], kinds: Dictionary, stats: Dictionary) -> void:
	for event in events:
		var kind: String = kinds.get(event.get("attacker_id", -1), "")
		match event.type:
			"shot":
				if not event.splash: _bump(stats.shots, kind)
			"impact":
				_bump(stats.impacts, kind)
				if event.target_there: _bump(stats.target_there, kind)
				if not event.victims.is_empty(): _bump(stats.any_victim, kind)
			"intercept":
				stats.intercepts += 1
				if stats.first_intercept < 0: stats.first_intercept = event.tick
				stats.last_intercept = event.tick

static func _bump(counts: Dictionary, key: String) -> void:
	counts[key] = counts.get(key, 0) + 1

static func _count(counts: Dictionary, kinds: Array[String]) -> int:
	var total: int = 0
	for kind in kinds: total += counts.get(kind, 0)
	return total

static func _survivors(entities: Array, owner: int) -> Array[String]:
	var rows: Array[String] = []
	for unit: Dictionary in entities:
		if unit.owner == owner: rows.append("%s:%d" % [String(unit.kind).trim_prefix("china_").trim_prefix("usa_"), int(unit.hp / 1000.0)])
	return rows

static func _line(name: String, gap: float, result: Dictionary) -> String:
	var s: Dictionary = result.stats
	var china: Array[String] = _survivors(result.entities, 1)
	var usa: Array[String] = _survivors(result.entities, 2)
	var winner: String = "none_at_cap"
	if result.finished: winner = "china" if usa.is_empty() and not china.is_empty() else ("usa" if china.is_empty() and not usa.is_empty() else "both_dead")
	var tanks: Array[String] = ["usa_tank", "usa_heavy_tank"]
	var has_impacts: bool = not s.impacts.is_empty()
	var rocket_impacts: int = _count(s.impacts, ["china_rocket_infantry"])
	var laser_seconds: float = s.laser_ticks / TICKS_PER_SECOND
	var lasered_per_s: String = "n/a" if laser_seconds == 0.0 else "%.2f" % (s.intercepts / laser_seconds)
	return "RUN %s gap=%.1f ticks=%d winner=%s china_left=%s usa_left=%s rocket_shots=%d rocket_impacts=%s rocket_empty_bursts=%s intercepts=%d laser_seconds=%.1f lasered_per_s=%s intercept_ticks=%d..%d shell_shots=%d shell_impacts=%s shell_target_there=%s shell_hit_anyone=%s militia_shots=%d" % [
		name, gap, result.ticks, winner, china, usa, _count(s.shots, ["china_rocket_infantry"]),
		str(rocket_impacts) if has_impacts else "n/a", str(rocket_impacts - _count(s.target_there, ["china_rocket_infantry"])) if has_impacts else "n/a",
		s.intercepts, laser_seconds, lasered_per_s, s.first_intercept, s.last_intercept,
		_count(s.shots, tanks), str(_count(s.impacts, tanks)) if has_impacts else "n/a",
		str(_count(s.target_there, tanks)) if has_impacts else "n/a", str(_count(s.any_victim, tanks)) if has_impacts else "n/a",
		_count(s.shots, ["china_rifle_infantry"])]
