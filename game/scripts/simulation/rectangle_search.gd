extends RefCounted

var remaining := 0
var paused := false
var _positions := PackedVector2Array()
var _neighbors: Array[PackedInt64Array] = []
var _rect_pair := Vector2i.ZERO
var _rect_paths := {}
var _heap: Array[Array] = []
var _cost := {}
var _parent := {}
var _closed := {}

func _init(graph: AStar2D) -> void:
	for i in graph.get_point_count():
		_positions.append(graph.get_point_position(i))
		_neighbors.append(graph.get_point_connections(i))

func reset() -> void:
	paused = false
	_rect_paths.clear()
	_clear()

func _clear() -> void:
	_heap.clear()
	_cost.clear()
	_parent.clear()
	_closed.clear()

func snapshot() -> Dictionary:
	var state := {"paths": []}
	for key: Vector2i in _rect_paths:
		state.paths.append([key.x, key.y, Array(_rect_paths[key])])
	if paused:
		var costs := []
		for node: int in _cost:
			costs.append([node, _cost[node], _parent.get(node), _closed.has(node)])
		state["frontier"] = [_rect_pair.x, _rect_pair.y, _heap.duplicate(true), costs]
	return state

func get_id_path(start: int, goal: int) -> PackedInt64Array:
	var key := Vector2i(start, goal)
	if not paused or key != _rect_pair:
		paused = false
		if _rect_paths.has(key): return _rect_paths[key]
		_rect_pair = key
		_clear()
		_cost[start] = 0.0
		_heap_push([0.0, 0.0, start])
	while remaining > 0 and not _heap.is_empty():
		var node := _heap_pop()
		if _closed.has(node): continue
		_closed[node] = true
		remaining -= 1
		if node == goal:
			var path := PackedInt64Array([node])
			while node != start:
				node = _parent[node]
				path.append(node)
			path.reverse()
			paused = false
			_rect_paths[key] = path
			return path
		for next: int in _neighbors[node]:
			if _closed.has(next): continue
			var cost: float = _cost[node] + _positions[node].distance_to(_positions[next])
			if cost >= _cost.get(next, INF): continue
			_parent[next] = node
			_cost[next] = cost
			_heap_push([cost + _positions[next].distance_to(_positions[goal]), cost, next])
	paused = not _heap.is_empty()
	return PackedInt64Array()

func _before(a: Array, b: Array) -> bool:
	if a[0] != b[0]: return a[0] < b[0]
	if a[1] != b[1]: return a[1] < b[1]
	return a[2] < b[2]

func _heap_push(row: Array) -> void:
	var i := _heap.size()
	_heap.append(row)
	while i:
		var parent := (i - 1) >> 1
		if not _before(row, _heap[parent]): break
		_heap[i] = _heap[parent]
		i = parent
	_heap[i] = row

func _heap_pop() -> int:
	var id: int = _heap[0][2]
	var row: Array = _heap.pop_back()
	if _heap.is_empty(): return id
	var i := 0
	while 2 * i + 1 < _heap.size():
		var child := 2 * i + 1
		if child + 1 < _heap.size() and _before(_heap[child + 1], _heap[child]): child += 1
		if not _before(_heap[child], row): break
		_heap[i] = _heap[child]
		i = child
	_heap[i] = row
	return id
