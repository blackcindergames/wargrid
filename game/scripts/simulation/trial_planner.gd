extends "res://scripts/simulation/movement_lab.gd"

const Search = preload("res://scripts/simulation/rectangle_search.gd")

var search: Search
var shared: Array[Array] = []
var body := 0.0
var _snapped := {}
var _regions := PackedInt32Array()
var _source := -1

func _init(nav: Navigation) -> void:
	super("mesh")
	_make_grid(nav)
	var size := nav.size() * 2
	_mesh = build(_blocked(nav, size, 1), size)
	search = Search.new(_mesh.astar)
	_mesh.astar = search
	_label_regions(build(_blocked(nav, size, 2), size))

func _label_regions(fine: Dictionary) -> void:
	var graph: AStar2D = fine.astar
	var labels := PackedInt32Array()
	labels.resize(graph.get_point_count())
	labels.fill(-1)
	for seed_id in labels.size():
		if labels[seed_id] >= 0: continue
		var stack := [seed_id]
		labels[seed_id] = seed_id
		while not stack.is_empty():
			for neighbor: int in graph.get_point_connections(stack.pop_back()):
				if labels[neighbor] >= 0: continue
				labels[neighbor] = seed_id
				stack.append(neighbor)
	_regions = fine.cell_rect
	for i in _regions.size():
		if _regions[i] >= 0: _regions[i] = labels[_regions[i]]

func set_origin(position: Array) -> void:
	_source = _region(_project(Vector2(position[0], position[1])))

func _region(point: Vector2) -> int:
	var cell := Vector2i((point * 2).round())
	if not _grid.region.has_point(cell): return -1
	return _regions[cell.y * _grid.region.size.x + cell.x]

func slot(nav: Navigation, point: Vector2, kind: String) -> Variant:
	var candidate: Variant = super(nav, point, kind)
	if candidate == null or _source < 0 or _region(candidate) == _source: return candidate
	return null

func reset() -> void:
	search.reset()
	shared.clear()
	body = 0.0

func route(nav: Navigation, start: Vector2, goal: Vector2, radius: float, share: bool = true) -> Array[Vector2]:
	if Straight._clear(nav, start.x, start.y, [goal.x, goal.y], radius):
		search.paused = false
		return [goal]
	for path: Array in shared:
		if not share or radius > body: break
		var joined := _join_shared(nav, path, start, goal, radius)
		if not joined.is_empty():
			search.paused = false
			return joined
	var a := Vector2i((start * 2).round())
	var b := Vector2i((goal * 2).round())
	if not _grid.region.has_point(a) or not _grid.region.has_point(b):
		search.paused = false
		return []
	var clearance := maxf(radius, body) if share else radius
	var points := _crossings(a, b, clearance)
	if search.remaining > 0: search.paused = false
	if search.paused: return []
	for point: Array in points:
		var original := Vector2(point[0], point[1])
		if not _snapped.has(original): _snapped[original] = _project(original)
		var projected: Vector2 = _snapped[original]
		point[0] = projected.x
		point[1] = projected.y
	var made := _checked(nav, start, goal, points, clearance)
	if share and made.size() > 2 and body > 0.0: shared.append(made)
	if not made.is_empty(): return made
	fallbacks += 1
	# shortcut: bound synchronous fine-grid retries before rollout.
	return _grid_route(nav, start, goal, radius, Vector2i(_project(start) * 2), b)

func _join_shared(nav: Navigation, path: Array, start: Vector2, goal: Vector2, radius: float) -> Array[Vector2]:
	for i in mini(3, path.size() - 2):
		if not Straight._clear(nav, start.x, start.y, [path[i].x, path[i].y], radius): continue
		for j in range(path.size() - 2, maxi(i, path.size() - 5), -1):
			if Straight._clear(nav, path[j].x, path[j].y, [goal.x, goal.y], radius):
				var result: Array[Vector2] = path.slice(i, j + 1)
				result.append(goal)
				return result
		break
	return []

func _project(point: Vector2) -> Vector2:
	var center := Vector2i((point * 2).round())
	if _grid.region.has_point(center) and not _grid.is_point_solid(center): return Vector2(center) * 0.5
	var best := INF
	var found := point
	for y in range(center.y - 2, center.y + 3):
		for x in range(center.x - 2, center.x + 3):
			var at := Vector2i(x, y)
			if not _grid.region.has_point(at) or _grid.is_point_solid(at): continue
			var candidate := Vector2(at) * 0.5
			if point.distance_squared_to(candidate) < best:
				best = point.distance_squared_to(candidate)
				found = candidate
	return found
