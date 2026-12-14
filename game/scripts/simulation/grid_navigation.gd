extends RefCounted

const Profiler = preload("res://scripts/debug/profiler.gd")
const SIZE := Vector2i(16, 16)
var _grid := AStarGrid2D.new()
var _blocked: Array[Vector2i] = []
var _clearance := PackedFloat64Array()
var _bits := PackedInt64Array()
var _words_wide: int

var _map_size: Vector2i
var _snapshot_cache: Dictionary = {}
var _components := PackedInt32Array()
var _component_cells: Array[Array] = []
const NEIGHBORS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

func _init(blocked_cells: Array[Vector2i] = [], grid_size: Vector2i = SIZE) -> void:
	assert(grid_size.x > 0 and grid_size.y > 0 and grid_size.x <= 256 and grid_size.y <= 256)
	var zone: int = Profiler.begin()
	_map_size = grid_size
	_grid.region = Rect2i(Vector2i.ZERO, grid_size)
	_grid.cell_size = Vector2.ONE
	_grid.cell_shape = AStarGrid2D.CELL_SHAPE_SQUARE
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.jumping_enabled = false
	_grid.update()
	_words_wide = (grid_size.x + 63) >> 6
	_bits.resize(_words_wide * grid_size.y)
	_clearance.resize(grid_size.x * grid_size.y)
	_apply_blocked(_normalize(blocked_cells))
	Profiler.end(&"navigation.build", zone)

func size() -> Vector2i:
	return _map_size

func _cell_before(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)

func _normalize(cells: Array[Vector2i]) -> Array[Vector2i]:
	var keys := PackedInt32Array()
	keys.resize(cells.size())
	for i in range(cells.size()):
		assert(_grid.region.has_point(cells[i]))
		keys[i] = _index(cells[i])
	keys.sort()
	var normalized: Array[Vector2i] = []
	var previous: int = -1
	for key in keys:
		if key == previous: continue
		previous = key
		@warning_ignore("integer_division")
		normalized.append(Vector2i(key % _map_size.x, key / _map_size.x))
	return normalized

func _apply_blocked(cells: Array[Vector2i]) -> void:
	_snapshot_cache = {}
	_clearance.fill(-1.0)
	for cell in _blocked:
		_mark(cell, false)
	_blocked = cells
	for cell in _blocked:
		_mark(cell, true)
	_rebuild_components()

func _index(cell: Vector2i) -> int:
	return cell.y * _map_size.x + cell.x

func _rebuild_components() -> void:
	var zone: int = Profiler.begin()
	_rebuild_component_cells()
	Profiler.end(&"navigation.components", zone)

func _rebuild_component_cells() -> void:
	_components.resize(_map_size.x * _map_size.y)
	_components.fill(-1)
	_component_cells.clear()
	var queue: Array[Vector2i] = []
	var count: int = 0
	for y in range(_map_size.y):
		for x in range(_map_size.x):
			var seed_cell := Vector2i(x, y)
			if _grid.is_point_solid(seed_cell) or _components[_index(seed_cell)] != -1:
				continue
			queue.clear()
			queue.append(seed_cell)
			_components[_index(seed_cell)] = count
			var read: int = 0
			while read < queue.size():
				var cell: Vector2i = queue[read]
				read += 1
				for offset in NEIGHBORS:
					var neighbor: Vector2i = cell + offset
					if not _grid.region.has_point(neighbor) or _grid.is_point_solid(neighbor):
						continue
					if _components[_index(neighbor)] == -1:
						_components[_index(neighbor)] = count
						queue.append(neighbor)
			count += 1
	for i in range(count):
		var cells: Array[Vector2i] = []
		_component_cells.append(cells)
	for y in range(_map_size.y):
		for x in range(_map_size.x):
			var label: int = _components[_index(Vector2i(x, y))]
			if label >= 0:
				_component_cells[label].append(Vector2i(x, y))

# One bit per cell, set when blocked, 64 cells to a word.
func _mark(cell: Vector2i, solid: bool) -> void:
	_grid.set_point_solid(cell, solid)
	var at: int = cell.y * _words_wide + (cell.x >> 6)
	var bit: int = 1 << (cell.x & 63)
	if solid:
		_bits[at] |= bit
	else:
		_bits[at] &= ~bit

# True when the inclusive cell rectangle lies inside the map and holds no blocked cell.
func rect_open(x0: int, y0: int, x1: int, y1: int) -> bool:
	if x0 < 0 or y0 < 0 or x1 >= _map_size.x or y1 >= _map_size.y:
		return false
	var first: int = x0 >> 6
	var last: int = x1 >> 6
	var head: int = -1 << (x0 & 63)
	var tail: int = ~((-1 << (x1 & 63)) << 1)
	for y in range(y0, y1 + 1):
		var row: int = y * _words_wide
		if first == last:
			if (_bits[row + first] & head & tail) != 0:
				return false
			continue
		if (_bits[row + first] & head) != 0 or (_bits[row + last] & tail) != 0:
			return false
		for word in range(row + first + 1, row + last):
			if _bits[word] != 0:
				return false
	return true

func _forget_clearance(cell: Vector2i) -> void:
	for y in range(maxi(cell.y - 2, 0), mini(cell.y + 3, _map_size.y)):
		for x in range(maxi(cell.x - 2, 0), mini(cell.x + 3, _map_size.x)):
			_clearance[y * _map_size.x + x] = -1.0

# Squared distance from the centre of cell (x, y) to the nearest blocked cell within two cells (the map edge counts as blocked); INF when none.
func clearance_squared(x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= _map_size.x or y >= _map_size.y:
		return 0.0
	var at: int = y * _map_size.x + x
	if _clearance[at] < 0.0:
		_clearance[at] = _nearest_blocked_squared(x, y)
	return _clearance[at]

func _nearest_blocked_squared(x: int, y: int) -> float:
	var best: float = INF
	for cy in range(y - 2, y + 3):
		for cx in range(x - 2, x + 3):
			if not is_cell_open(cx, cy):
				best = minf(best, _square_gap(x + 0.5, y + 0.5, cx, cy))
	return best

# Same expression as the straightener's _to_square.
func _square_gap(px: float, py: float, cx: int, cy: int) -> float:
	var x0: float = cx
	var y0: float = cy
	var ex: float = maxf(maxf(x0 - px, 0.0), px - (x0 + 1.0))
	var ey: float = maxf(maxf(y0 - py, 0.0), py - (y0 + 1.0))
	return ex * ex + ey * ey

func is_walkable(point: Vector2) -> bool:
	if not point.is_finite() or point.x < 0 or point.y < 0 or point.x >= _map_size.x or point.y >= _map_size.y:
		return false
	return not _grid.is_point_solid(Vector2i(point.floor()))

# Nearest open cell of the component by squared cell distance within radius; equal cells go to the one nearest the mean (anchor_sum / count), then row-then-column. Null when none.
func nearest_open_cell(cell: Vector2i, radius: int, component: int, anchor_sum: Vector2i, count: int) -> Variant:
	var best: Variant = null
	var best_gap: int = radius * radius
	var best_pull: int = 0
	for dy in range(-radius,radius + 1):
		for dx in range(-radius,radius + 1):
			var gap: int = dx * dx + dy * dy
			var x: int = cell.x + dx
			var y: int = cell.y + dy
			if gap > best_gap or not is_cell_open(x,y) or _components[_index(Vector2i(x,y))] != component: continue
			var pull: int = (x * count - anchor_sum.x) * (x * count - anchor_sum.x) + (y * count - anchor_sum.y) * (y * count - anchor_sum.y)
			if best == null or gap < best_gap or pull < best_pull:
				best = Vector2i(x,y)
				best_gap = gap
				best_pull = pull
	return best

func is_cell_open(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < _map_size.x and y < _map_size.y and not _grid.is_point_solid(Vector2i(x, y))

func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if not is_walkable(from) or not is_walkable(to):
		return points
	var start := Vector2i(from.floor())
	var end := Vector2i(to.floor())
	if start == end:
		return [to]
	var zone: int = Profiler.begin()
	var cells: Array[Vector2i] = _grid.get_id_path(start, end, false)
	Profiler.end(&"navigation.astar", zone)
	if cells.is_empty():
		return points
	for cell in cells:
		points.append(Vector2(cell) + Vector2(0.5, 0.5))
	if points.back() != to:
		points.append(to)
	if points.front() == from:
		points.pop_front()
	return points

func snapshot() -> Dictionary:
	if _snapshot_cache.is_empty():
		var cells: Array = []
		for cell in _blocked:
			var pair: Array = [cell.x, cell.y]
			pair.make_read_only()
			cells.append(pair)
		cells.make_read_only()
		var size_pair: Array = [_map_size.x, _map_size.y]
		size_pair.make_read_only()
		_snapshot_cache = {"size": size_pair, "blocked_cells": cells}
		_snapshot_cache.make_read_only()
	return _snapshot_cache

func component_at(point: Vector2) -> int:
	if not is_walkable(point):
		return -1
	return _components[_index(Vector2i(point.floor()))]

func cells_in_component(component: int) -> Array[Vector2i]:
	if component < 0 or component >= _component_cells.size():
		return []
	return _component_cells[component].duplicate()

func _is_rectangle(cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return false
	var bounds: Array[Vector2i] = _bounds(cells)
	return (bounds[1].x - bounds[0].x + 1) * (bounds[1].y - bounds[0].y + 1) == cells.size()

func _open(cell: Vector2i) -> bool:
	return _grid.region.has_point(cell) and not _grid.is_point_solid(cell)

func _bounds(cells: Array[Vector2i]) -> Array[Vector2i]:
	var low: Vector2i = cells[0]
	var high: Vector2i = cells[0]
	for cell in cells:
		low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
		high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
	return [low, high]

func _ring(low: Vector2i, high: Vector2i) -> Array[Vector2i]:
	var ring: Array[Vector2i] = []
	for x in range(low.x - 1, high.x + 2):
		ring.append(Vector2i(x, low.y - 1))
	for y in range(low.y, high.y + 2):
		ring.append(Vector2i(high.x + 1, y))
	for x in range(high.x, low.x - 2, -1):
		ring.append(Vector2i(x, high.y + 1))
	for y in range(high.y, low.y - 1, -1):
		ring.append(Vector2i(low.x - 1, y))
	return ring

func _ring_arcs(cells: Array[Vector2i]) -> int:
	var bounds: Array[Vector2i] = _bounds(cells)
	var ring: Array[Vector2i] = _ring(bounds[0], bounds[1])
	var arcs: int = 0
	for i in range(ring.size()):
		if _open(ring[i]) and not _open(ring[i - 1]):
			arcs += 1
	return arcs

func blocks_locally(cells: Array[Vector2i]) -> bool:
	return _is_rectangle(cells) and cells.all(_open) and _ring_arcs(cells) <= 1

func replace_blocked_cells(cells: Array[Vector2i]) -> String:
	var zone: int = Profiler.begin()
	var normalized: Array[Vector2i] = _normalize(cells)
	if normalized == _blocked:
		Profiler.end(&"navigation.replace", zone)
		return "none"
	var added: Array[Vector2i] = []
	var removed: Array[Vector2i] = []
	_diff(normalized, added, removed)
	var local: bool = false
	if removed.is_empty() and blocks_locally(added):
		for cell in added:
			_mark(cell, true)
			_forget_clearance(cell)
			var list: Array = _component_cells[_components[_index(cell)]]
			list.remove_at(list.bsearch_custom(cell, _cell_before))
			_components[_index(cell)] = -1
		local = true
	elif added.is_empty() and _is_rectangle(removed):
		var label: int = _single_neighbor_label(removed)
		if label >= 0:
			_open_cells(removed, label)
			local = true
	if local:
		_blocked = normalized
		_snapshot_cache = {}
	else:
		_apply_blocked(normalized)
	Profiler.end(&"navigation.replace", zone)
	return "local" if local else "full"

# Frees a rectangle of blocked cells without the caller's full cell list; the result and the state equal replace_blocked_cells on the remaining cells.
func unblock_rect(cells: Array[Vector2i]) -> String:
	var positions: Array[int] = _blocked_positions(cells)
	var label: int = _single_neighbor_label(cells) if positions.size() == cells.size() and _is_rectangle(cells) else -1
	if label < 0:
		var rest: Array[Vector2i] = []
		rest.assign(_blocked.filter(func(cell: Vector2i) -> bool: return not cells.has(cell)))
		return replace_blocked_cells(rest)
	var zone: int = Profiler.begin()
	_open_cells(cells, label)
	positions.sort()
	positions.reverse()
	for position in positions: _blocked.remove_at(position)
	_snapshot_cache = {}
	Profiler.end(&"navigation.replace", zone)
	return "local"

func _open_cells(cells: Array[Vector2i], label: int) -> void:
	for cell in cells:
		_mark(cell, false)
		_forget_clearance(cell)
		_components[_index(cell)] = label
		var list: Array = _component_cells[label]
		list.insert(list.bsearch_custom(cell, _cell_before), cell)

# Index in _blocked of each of the cells that is blocked.
func _blocked_positions(cells: Array[Vector2i]) -> Array[int]:
	var found: Array[int] = []
	for cell in cells:
		var position: int = _blocked.bsearch_custom(cell, _cell_before)
		if position < _blocked.size() and _blocked[position] == cell: found.append(position)
	return found

# Both lists are in row-major order, so one merge pass on integer keys finds the changed cells.
func _diff(normalized: Array[Vector2i], added: Array[Vector2i], removed: Array[Vector2i]) -> void:
	var width: int = _map_size.x
	var i: int = 0
	var j: int = 0
	var count_new: int = normalized.size()
	var count_old: int = _blocked.size()
	while i < count_new or j < count_old:
		var new_key: int = normalized[i].y * width + normalized[i].x if i < count_new else 1 << 40
		var old_key: int = _blocked[j].y * width + _blocked[j].x if j < count_old else 1 << 40
		if new_key < old_key:
			added.append(normalized[i])
			i += 1
		elif old_key < new_key:
			removed.append(_blocked[j])
			j += 1
		else:
			i += 1
			j += 1

# -1 unless every open cell 4-adjacent to the rectangle carries one label.
func _single_neighbor_label(rectangle: Array[Vector2i]) -> int:
	var inside: Dictionary = {}
	for cell in rectangle:
		inside[cell] = true
	var label: int = -1
	for cell in rectangle:
		for offset in NEIGHBORS:
			var neighbor: Vector2i = cell + offset
			if inside.has(neighbor) or not _open(neighbor):
				continue
			var found: int = _components[_index(neighbor)]
			if label != -1 and found != label:
				return -1
			label = found
	return label
