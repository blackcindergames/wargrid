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
		if row.ticks_left <= 0: landing.append(row)
		else: flying.append(row)
	sim._projectiles = flying
	return landing

# A shell's flight length is fixed at launch; a missile's ticks_left counts its fuel and it lands when it arrives or runs dry.
static func flight(weapon: Dictionary, from: Array, end: Array) -> Dictionary:
	if weapon.get("missile", false): return {"ticks_left": weapon.fuel, "speed": weapon.speed + 0.0, "accel": weapon.accel + 0.0, "top_speed": weapon.top_speed + 0.0}
	var length: float = sqrt((end[0] - from[0]) * (end[0] - from[0]) + (end[1] - from[1]) * (end[1] - from[1]))
	return {"ticks_left": ceili(length / (weapon.speed / TICKS_PER_SECOND)) + 1}

static func _step(sim: Simulation, row: Dictionary) -> void:
	if row.has("speed"): _fly_missile(sim, row)
	else: _fly_shell(sim, row)

static func _fly_shell(sim: Simulation, row: Dictionary) -> void:
	if row.bends: _bend(sim, row)
	var left: int = row.ticks_left
	row.ticks_left = left - 1
	if row.ticks_left <= 0:
		row.position = row.end.duplicate()
		return
	row.position = [row.position[0] + (row.end[0] - row.position[0]) / left, row.position[1] + (row.end[1] - row.position[1]) / left]

# Homes on the target's centre, bursts within one tick's travel of its aim point, or where it is when the fuel is gone.
static func _fly_missile(sim: Simulation, row: Dictionary) -> void:
	if row.bends: _home(sim, row)
	row.ticks_left -= 1
	row.speed = minf(row.speed + row.accel / TICKS_PER_SECOND, row.top_speed)
	var reach: float = row.speed / TICKS_PER_SECOND
	var dx: float = row.end[0] - row.position[0]
	var dy: float = row.end[1] - row.position[1]
	var distance: float = sqrt(dx * dx + dy * dy)
	if distance <= reach:
		row.position = row.end.duplicate()
		row.ticks_left = 0
		return
	row.position = [row.position[0] + dx / distance * reach, row.position[1] + dy / distance * reach]
	if row.ticks_left <= 0: row.end = row.position.duplicate()

# A target that died, left the map or was loaded leaves the end point where it was.
static func _target_centre(sim: Simulation, row: Dictionary) -> Variant:
	var target: Dictionary = Combat.record(sim, row.target_id)
	if target.is_empty() or target.has("container_id"): return null
	return Combat._centre_of(target)

static func _home(sim: Simulation, row: Dictionary) -> void:
	var centre: Variant = _target_centre(sim, row)
	if centre != null: row.end = centre.duplicate()

static func _bend(sim: Simulation, row: Dictionary) -> void:
	var centre: Variant = _target_centre(sim, row)
	if centre == null: return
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

# What a team may draw: its own shots in full, any other shot over a cell it sees as a bare marker.
static func view_rows(sim: Simulation, team: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for row: Dictionary in sim._projectiles:
		if team <= 0 or sim.team_of(row.owner) == team: rows.append(row.duplicate(true))
		elif _lit(sim, team, row.position): rows.append({"id": row.id, "owner": row.owner, "weapon": row.weapon, "position": row.position.duplicate()})
	return rows

# A scattered shell can end up to a cell off the map, where the fog grid has no cell.
static func _lit(sim: Simulation, team: int, at: Array) -> bool:
	var size: Array = sim._navigation.snapshot().size
	return at[0] >= 0.0 and at[1] >= 0.0 and at[0] < size[0] and at[1] < size[1] and sim._fog.unit_lit(team, at[0], at[1])
