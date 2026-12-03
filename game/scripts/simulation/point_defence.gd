extends RefCounted

const Combat = preload("res://scripts/simulation/combat.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")

# Zero Hour PointDefenseLaserUpdate: scan every 15 ticks, shoot the tracked missile within the fire distance once the reload is over.
static func step(sim: Simulation, unit_ids: Array) -> void:
	for id: int in unit_ids:
		var laser: Dictionary = sim._entities.get(id, {})
		if laser.is_empty() or laser.combat == null or not laser.combat.has("laser_scan_tick") or laser.has("container_id"): continue
		_work(sim, laser, Registry.kind(laser.kind).point_defence)

static func _work(sim: Simulation, laser: Dictionary, rule: Dictionary) -> void:
	var combat: Dictionary = laser.combat
	if combat.laser_target != null and _index_of(sim, combat.laser_target, laser, rule.scan_distance) == -1:
		combat.laser_target = null
		combat.laser_scan_tick = sim._tick + rule.lost_scan_ticks
	if sim._tick >= combat.laser_scan_tick:
		combat.laser_target = _nearest(sim, laser, rule.scan_distance)
		combat.laser_scan_tick = sim._tick + rule.scan_ticks
	if combat.laser_target == null or sim._tick < combat.laser_ready_tick: return
	var at: int = _index_of(sim, combat.laser_target, laser, rule.fire_distance)
	if at != -1: _shoot(sim, laser, rule, at)

static func _shoot(sim: Simulation, laser: Dictionary, rule: Dictionary, at: int) -> void:
	var row: Dictionary = sim._projectiles[at]
	sim._projectiles.remove_at(at)
	sim._combat_events.append({"type": "intercept", "tick": sim._tick, "defender_id": laser.id, "attacker_id": row.launcher_id, "target_id": row.target_id, "at": row.position.duplicate(), "projectile_id": row.id})
	laser.combat.laser_ready_tick = sim._tick + rule.reload_ticks
	laser.combat.laser_target = null
	laser.combat.laser_scan_tick = sim._tick + rule.lost_scan_ticks

# Projectiles are in id order, so the first of equal distances is the lowest id; only missiles count, never shells.
static func _nearest(sim: Simulation, laser: Dictionary, reach: float) -> Variant:
	var best: Variant = null
	var best_squared: float = reach * reach
	for row: Dictionary in sim._projectiles:
		if not row.has("speed") or not Combat.hostile(sim, laser.owner, row.owner): continue
		var squared: float = _squared_gap(laser, row)
		if squared <= best_squared and (best == null or squared < best_squared):
			best = row.id
			best_squared = squared
	return best

# The projectile's index when it still flies within reach of the laser, else -1.
static func _index_of(sim: Simulation, projectile_id: int, laser: Dictionary, reach: float) -> int:
	for index in sim._projectiles.size():
		var row: Dictionary = sim._projectiles[index]
		if row.id == projectile_id: return index if _squared_gap(laser, row) <= reach * reach else -1
	return -1

static func _squared_gap(laser: Dictionary, row: Dictionary) -> float:
	var dx: float = row.position[0] - laser.position[0]
	var dy: float = row.position[1] - laser.position[1]
	return dx * dx + dy * dy
