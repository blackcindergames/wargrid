extends RefCounted

const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")

const NO_ROW := Vector2i(1, 0)

# Counter per cell: 1 seen before (grey), 2 lit with no viewer (timer running), 2 + n lit by n viewers.
class TeamFog:
	var grid := PackedInt32Array()
	var mask := PackedByteArray()
	var deadlines: Dictionary = {}
	var due: Dictionary = {}
	var ghosts: Dictionary = {}
	var seen: Dictionary = {}
	# Enemy units on a lit cell at the last pass; last_seen holds only the others, so a lit unit costs nothing per tick.
	var lit_units: Dictionary = {}
	var last_seen: Dictionary = {}
	# Cells that turned lit or dark since the last pass.
	var flipped := PackedInt32Array()
	var tracked: bool = false
	# Display-only, outside the snapshot like match stats: no rule or bot reads it.
	var piles: Dictionary = {}

# Tests only: every cell reads lit, as before fog existed.
var revealed: bool = false:
	set(value):
		revealed = value
		for fog: TeamFog in _teams.values(): fog.tracked = false
var _width: int
var _height: int
var _persist: int
var _grace: int
var _teams: Dictionary = {}
var _blank: TeamFog
# Viewer id -> [team, centre x, centre y, radius].
var _looks: Dictionary = {}
var _discs: Dictionary = {}
var _radii: Dictionary = {}
var _tick: int = 0
var _tracked: int = 0
# Every uncontained unit by cell, kept from the dirty objects of each pass.
var _unit_cells: Dictionary = {}
var _cell_of: Dictionary = {}
var _writes: int = 0
var _mismatches: int = 0

func _init(size: Vector2i, persist: int, grace: int) -> void:
	_width = size.x
	_height = size.y
	_persist = persist
	_grace = grace
	_blank = team(0)
	_teams.erase(0)

func team(team_id: int) -> TeamFog:
	if _teams.has(team_id): return _teams[team_id]
	var fresh := TeamFog.new()
	fresh.grid.resize(_width * _height)
	fresh.grid.fill(1)
	fresh.mask.resize(_width * _height)
	_teams[team_id] = fresh
	return fresh

# Queries never create a team: an unknown team sees nothing.
func _seen_by(team_id: int) -> TeamFog:
	return _teams.get(team_id, _blank)

func width() -> int:
	return _width

# The counters a target scan reads inline; empty when every cell reads lit.
func lit_counts(team_id: int) -> PackedInt32Array:
	return PackedInt32Array() if revealed or team_id <= 0 else _seen_by(team_id).grid

func writes() -> int:
	return _writes

func mismatches() -> int:
	return _mismatches

func clear_writes() -> void:
	_writes = 0

func begin(tick: int) -> void:
	_tick = tick

func look(id: int, team_id: int, kind: String, cx: int, cy: int) -> void:
	var radius: int = _radius(kind)
	if radius < 0: return
	var old: Array = _looks.get(id, [])
	if old.is_empty():
		_looks[id] = [team_id, cx, cy, radius]
		_relook(team(team_id), [], _looks[id])
		return
	if old[1] == cx and old[2] == cy and old[3] == radius: return
	var before: Array = old.duplicate()
	old[1] = cx
	old[2] = cy
	old[3] = radius
	_relook(team(old[0]), before, old)

func drop(id: int) -> void:
	if not _looks.has(id): return
	_relook(team(_looks[id][0]), _looks[id], [])
	_looks.erase(id)

func finish() -> void:
	for team_id: int in _teams:
		_expire(_teams[team_id])

func fog_grid(team_id: int) -> PackedInt32Array:
	return _seen_by(team_id).grid.duplicate()

func mask(team_id: int) -> PackedByteArray:
	return _seen_by(team_id).mask.duplicate()

func unit_lit(team_id: int, x: float, y: float) -> bool:
	return revealed or _seen_by(team_id).grid[floori(y) * _width + floori(x)] >= 2

func building_lit(team_id: int, origin: Array, kind: String) -> bool:
	return area_lit(team_id, origin, Definitions.building(kind).footprint)

func pile_lit(team_id: int, source: Dictionary) -> bool:
	return area_lit(team_id, source.origin, Registry.source_footprint(source))

func area_lit(team_id: int, origin: Array, size: Vector2i) -> bool:
	if revealed: return true
	var grid: PackedInt32Array = _seen_by(team_id).grid
	for y in range(origin[1], origin[1] + size.y):
		for x in range(origin[0], origin[0] + size.x):
			if grid[y * _width + x] >= 2: return true
	return false

# Off-map cells pass, so the footprint check, not fog, refuses them.
func cells_lit(team_id: int, cells: Array[Vector2i]) -> bool:
	if revealed: return true
	var grid: PackedInt32Array = _seen_by(team_id).grid
	for cell: Vector2i in cells:
		if cell.x >= 0 and cell.y >= 0 and cell.x < _width and cell.y < _height and grid[cell.y * _width + cell.x] < 2: return false
	return true

func sees(team_id: int, target: Dictionary) -> bool:
	if revealed: return true
	if target.has("origin"): return building_lit(team_id, target.origin, target.kind)
	return not target.has("container_id") and unit_lit(team_id, target.position[0], target.position[1])

func has_ghost(team_id: int, id: int) -> bool:
	return _seen_by(team_id).ghosts.has(id)

func ghost(team_id: int, id: int) -> Dictionary:
	return _seen_by(team_id).ghosts.get(id, {}).duplicate(true)

func ghost_rows(team_id: int) -> Array:
	var ghosts: Dictionary = _seen_by(team_id).ghosts
	var ids: Array = ghosts.keys()
	ids.sort()
	return ids.map(func(id: int) -> Dictionary: return ghosts[id].duplicate(true))

# Lit piles live, the others as the team last saw them, including piles gone since.
func pile_rows(team_id: int, sources: Dictionary) -> Array:
	var known: Dictionary = _seen_by(team_id).piles
	var ids: Array = sources.keys()
	for id: int in known:
		if not sources.has(id): ids.append(id)
	ids.sort()
	var rows: Array = []
	for id: int in ids:
		var live: Dictionary = sources.get(id, {})
		var lit: bool = not live.is_empty() and (not known.has(id) or pile_lit(team_id, live))
		rows.append((live if lit else known[id]).duplicate(true))
	return rows

func seen_within_grace(team_id: int, id: int, tick: int) -> bool:
	var fog: TeamFog = _seen_by(team_id)
	if fog.lit_units.has(id): return tick - _tracked <= _grace
	return fog.last_seen.has(id) and tick - fog.last_seen[id] <= _grace

# dirty: the objects whose cell, viewer status or existence changed since the last pass.
func track(sim: Simulation, tick: int, dirty: Dictionary) -> void:
	_index_units(sim, dirty)
	for team_id: int in _teams:
		var fog: TeamFog = _teams[team_id]
		_drop_lit_ghosts(fog, team_id)
		_track_buildings(sim, fog, team_id, tick)
		_track_units(sim, fog, team_id, tick, dirty)
		_track_piles(sim, fog, team_id)
	_tracked = tick

func snapshot() -> Array:
	var ids: Array = _teams.keys()
	ids.sort()
	return ids.map(_team_snapshot)

# Rebuilds every team's counters from the live objects (not from _looks) and compares them with the incremental grid.
func verify(sim: Simulation) -> void:
	var counts: Dictionary = {}
	for team_id: int in _teams:
		var fresh := PackedInt32Array()
		fresh.resize(_width * _height)
		counts[team_id] = fresh
	sim._each_viewer(func(_id: int, team_id: int, kind: String, cx: int, cy: int) -> void:
		var radius: int = _radius(kind)
		if radius >= 0: _count_disc(counts[team_id], [team_id, cx, cy, radius]))
	for team_id: int in _teams:
		if not _agrees(_teams[team_id], counts[team_id]) or not _lit_units_agree(sim, team_id): _mismatches += 1

func _lit_units_agree(sim: Simulation, team_id: int) -> bool:
	var lit: int = 0
	var known: Dictionary = _teams[team_id].lit_units
	for unit: Dictionary in sim._entities.values():
		if not unit.has("container_id") and sim.team_of(unit.owner) != team_id and unit_lit(team_id, unit.position[0], unit.position[1]):
			if not known.has(unit.id): return false
			lit += 1
	return lit == known.size()

func _team_snapshot(team_id: int) -> Dictionary:
	var fog: TeamFog = _teams[team_id]
	var deadlines: Array = []
	var cells: Array = fog.deadlines.keys()
	cells.sort()
	for cell: int in cells: deadlines.append([cell, fog.deadlines[cell]])
	var recent: Array = []
	var seen: Dictionary = fog.last_seen.duplicate()
	for id: int in fog.lit_units: seen[id] = _tracked
	var ids: Array = seen.keys()
	ids.sort()
	for id: int in ids: recent.append([id, seen[id]])
	return {"team": team_id, "deadlines": deadlines, "ghosts": ghost_rows(team_id), "last_seen": recent}

func _agrees(fog: TeamFog, counts: PackedInt32Array) -> bool:
	for index in range(counts.size()):
		var value: int = fog.grid[index]
		var timer: bool = fog.deadlines.has(index)
		if counts[index] > 0:
			if value != 2 + counts[index] or timer: return false
		elif not ((value == 1 and not timer) or (value == 2 and timer)):
			return false
	return true

func _count_disc(counts: PackedInt32Array, found: Array) -> void:
	for y in range(maxi(found[2] - found[3], 0), mini(found[2] + found[3], _height - 1) + 1):
		var row: Vector2i = _row(found, y)
		for x in range(row.x, row.y + 1): counts[y * _width + x] += 1

func _radius(kind: String) -> int:
	if not _radii.has(kind):
		var sight: float = CombatDefinitions.sight(kind)
		_radii[kind] = ceili(sight) if sight > 0.0 else -1
	return _radii[kind]

# Row half-widths of the disc of radius r: every cell with dx^2 + dy^2 <= r^2 + r.
func _disc(radius: int) -> PackedInt32Array:
	if _discs.has(radius): return _discs[radius]
	var widths := PackedInt32Array()
	for dy in range(-radius, radius + 1): widths.append(_isqrt(radius * radius + radius - dy * dy))
	_discs[radius] = widths
	return widths

func _isqrt(value: int) -> int:
	var root: int = int(sqrt(float(value)))
	while root * root > value: root -= 1
	while (root + 1) * (root + 1) <= value: root += 1
	return root

# Cells [x, y] = lo..hi of the viewer's disc on row y, clipped to the map; lo > hi when empty.
func _row(found: Array, y: int) -> Vector2i:
	if found.is_empty() or absi(y - found[2]) > found[3]: return NO_ROW
	var half: int = _disc(found[3])[y - found[2] + found[3]]
	return Vector2i(maxi(found[1] - half, 0), mini(found[1] + half, _width - 1))

# Edge diff of two discs, written inline: a call per cell cost 15 times the write (P22 perf spike).
# An empty row is [_width, _width - 1], so the split ranges below need no special case.
func _relook(fog: TeamFog, before: Array, after: Array) -> void:
	var grid: PackedInt32Array = fog.grid
	var lit_mask: PackedByteArray = fog.mask
	var deadlines: Dictionary = fog.deadlines
	var flipped: PackedInt32Array = fog.flipped
	var grey: int = _tick + _persist
	var due: Array = fog.due.get_or_add(grey, [])
	var bx: int = before[1] if not before.is_empty() else 0
	var by: int = before[2] if not before.is_empty() else 0
	var br: int = before[3] if not before.is_empty() else -1
	var ax: int = after[1] if not after.is_empty() else 0
	var ay: int = after[2] if not after.is_empty() else 0
	var ar: int = after[3] if not after.is_empty() else -1
	var bdisc: PackedInt32Array = _disc(br) if br >= 0 else PackedInt32Array()
	var adisc: PackedInt32Array = _disc(ar) if ar >= 0 else PackedInt32Array()
	var last: int = _width - 1
	var written: int = 0
	for y in range(maxi(mini(_first_row(before), _first_row(after)), 0), mini(maxi(_last_row(before), _last_row(after)), _height - 1) + 1):
		var wlo: int = _width
		var whi: int = last
		if absi(y - by) <= br:
			wlo = maxi(bx - bdisc[y - by + br], 0)
			whi = mini(bx + bdisc[y - by + br], last)
		var nlo: int = _width
		var nhi: int = last
		if absi(y - ay) <= ar:
			nlo = maxi(ax - adisc[y - ay + ar], 0)
			nhi = mini(ax + adisc[y - ay + ar], last)
		var base: int = y * _width
		for x in range(wlo, mini(whi, nlo - 1) + 1):
			written += 1
			if grid[base + x] == 3:
				grid[base + x] = 2
				deadlines[base + x] = grey
				due.append(base + x)
			else: grid[base + x] -= 1
		for x in range(maxi(wlo, nhi + 1), whi + 1):
			written += 1
			if grid[base + x] == 3:
				grid[base + x] = 2
				deadlines[base + x] = grey
				due.append(base + x)
			else: grid[base + x] -= 1
		for x in range(nlo, mini(nhi, wlo - 1) + 1):
			written += 1
			var value: int = grid[base + x]
			if value == 2: deadlines.erase(base + x)
			elif value == 1:
				lit_mask[base + x] = 1
				flipped.append(base + x)
			grid[base + x] = 3 if value < 3 else value + 1
		for x in range(maxi(nlo, whi + 1), nhi + 1):
			written += 1
			var value: int = grid[base + x]
			if value == 2: deadlines.erase(base + x)
			elif value == 1:
				lit_mask[base + x] = 1
				flipped.append(base + x)
			grid[base + x] = 3 if value < 3 else value + 1
	_writes += written

func _first_row(found: Array) -> int:
	return found[2] - found[3] if not found.is_empty() else _height

func _last_row(found: Array) -> int:
	return found[2] + found[3] if not found.is_empty() else -1

func _expire(fog: TeamFog) -> void:
	if not fog.due.has(_tick): return
	for index: int in fog.due[_tick]:
		if fog.deadlines.get(index, -1) != _tick: continue
		fog.deadlines.erase(index)
		fog.grid[index] = 1
		fog.mask[index] = 0
		fog.flipped.append(index)
		_writes += 1
	fog.due.erase(_tick)

func _drop_lit_ghosts(fog: TeamFog, team_id: int) -> void:
	var lit: Array = []
	for id: int in fog.ghosts:
		var row: Dictionary = fog.ghosts[id]
		if building_lit(team_id, row.origin, row.kind): lit.append(id)
	for id: int in lit: fog.ghosts.erase(id)

func _track_buildings(sim: Simulation, fog: TeamFog, team_id: int, tick: int) -> void:
	var alive: int = 0
	for building: Dictionary in sim._buildings.values():
		if sim.team_of(building.owner) == team_id: continue
		if building_lit(team_id, building.origin, building.kind):
			fog.seen[building.id] = true
			alive += 1
		elif fog.seen.erase(building.id): _remember(fog, building, tick)
	if alive == fog.seen.size(): return
	for id: int in fog.seen.keys():
		if not sim._buildings.has(id): fog.seen.erase(id)

func _remember(fog: TeamFog, building: Dictionary, tick: int) -> void:
	fog.ghosts[building.id] = {"id": building.id, "kind": building.kind, "owner": building.owner, "origin": [building.origin[0], building.origin[1]], "hp": building.hp, "max_hp": building.max_hp, "completed": building.completed, "work": building.work, "seen_tick": tick}

func _index_units(sim: Simulation, dirty: Dictionary) -> void:
	for id: int in dirty:
		var unit: Dictionary = sim._entities.get(id, {})
		var cell: int = -1 if unit.is_empty() or unit.has("container_id") else floori(unit.position[1]) * _width + floori(unit.position[0])
		var was: int = _cell_of.get(id, -1)
		if cell == was: continue
		if was >= 0:
			_unit_cells[was].erase(id)
			if _unit_cells[was].is_empty(): _unit_cells.erase(was)
		if cell < 0:
			_cell_of.erase(id)
			continue
		_cell_of[id] = cell
		_unit_cells.get_or_add(cell, []).append(id)

# Only units on a flipped cell or dirty can change lit; a unit going dark keeps the tick of the last pass that lit it.
func _track_units(sim: Simulation, fog: TeamFog, team_id: int, tick: int, dirty: Dictionary) -> void:
	if not fog.tracked:
		fog.tracked = true
		for id: int in _cell_of: _see(sim, fog, team_id, id)
	for cell: int in fog.flipped:
		for id: int in _unit_cells.get(cell, []): _see(sim, fog, team_id, id)
	fog.flipped.clear()
	for id: int in dirty: _see(sim, fog, team_id, id)
	if fog.last_seen.is_empty(): return
	for id: int in fog.last_seen.keys():
		if tick - fog.last_seen[id] > _grace: fog.last_seen.erase(id)

func _see(sim: Simulation, fog: TeamFog, team_id: int, id: int) -> void:
	var cell: int = _cell_of.get(id, -1)
	var lit: bool = cell >= 0 and sim.team_of(sim._entities[id].owner) != team_id and (revealed or fog.grid[cell] >= 2)
	if lit == fog.lit_units.has(id): return
	if lit:
		fog.lit_units[id] = true
		fog.last_seen.erase(id)
	else:
		fog.lit_units.erase(id)
		fog.last_seen[id] = _tracked

func _track_piles(sim: Simulation, fog: TeamFog, team_id: int) -> void:
	for id: int in fog.piles.keys():
		if not sim._sources.has(id) and pile_lit(team_id, fog.piles[id]): fog.piles.erase(id)
	for source: Dictionary in sim._sources.values():
		var known: Dictionary = fog.piles.get(source.id, {})
		if not known.is_empty() and (known.boxes == source.boxes or not pile_lit(team_id, source)): continue
		fog.piles[source.id] = source.duplicate(true)
