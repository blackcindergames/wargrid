extends RefCounted

const Combat = preload("res://scripts/simulation/combat.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")

const TICKS_PER_SECOND: float = 30.0
# Zero Hour: a shell's end point follows its target by up to 100 units/s, 4 cells/s here.
const BEND_PER_TICK: float = 4.0 / TICKS_PER_SECOND

static func add(sim: Simulation, row: Dictionary) -> void:
	row.id = sim._next_projectile_id
	sim._next_projectile_id += 1
	sim._projectiles.append(row)

# Moves every projectile one tick in id order and returns the ones that land now, removed from the flying list.
static func advance(sim: Simulation) -> Array[Dictionary]:
	var landing: Array[Dictionary] = []
	var flying: Array[Dictionary] = []
	for row: Dictionary in sim._projectiles:
		_step(sim, row)
		if row.ticks_left == 0: landing.append(row)
		else: flying.append(row)
	sim._projectiles = flying
	return landing

static func _step(sim: Simulation, row: Dictionary) -> void:
	if row.bends: _bend(sim, row)
	var left: int = row.ticks_left
	row.ticks_left = left - 1
	if row.ticks_left == 0:
		row.position = row.end.duplicate()
		return
	row.position = [row.position[0] + (row.end[0] - row.position[0]) / left, row.position[1] + (row.end[1] - row.position[1]) / left]

# A target that died, left the map or was loaded leaves the end point where it was.
static func _bend(sim: Simulation, row: Dictionary) -> void:
	var target: Dictionary = Combat.record(sim, row.target_id)
	if target.is_empty() or target.has("container_id"): return
	var centre: Array = Combat._centre_of(target)
	var dx: float = centre[0] - row.end[0]
	var dy: float = centre[1] - row.end[1]
	var distance: float = sqrt(dx * dx + dy * dy)
	if distance <= BEND_PER_TICK:
		row.end = centre.duplicate()
	else:
		row.end = [row.end[0] + dx / distance * BEND_PER_TICK, row.end[1] + dy / distance * BEND_PER_TICK]

static func snapshot(sim: Simulation) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for row: Dictionary in sim._projectiles: rows.append(row.duplicate(true))
	return rows

# What a team may draw: its own shots and any shot over a cell it sees.
static func view_rows(sim: Simulation, team: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for row: Dictionary in sim._projectiles:
		if team <= 0 or sim.team_of(row.owner) == team or sim._fog.unit_lit(team, row.position[0], row.position[1]): rows.append(row.duplicate(true))
	return rows
