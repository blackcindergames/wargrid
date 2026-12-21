extends RefCounted

const TILE: int = 32
const Combat = preload("res://scripts/simulation/combat_definitions.gd")
const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const Straight = preload("res://scripts/simulation/route_straightener.gd")

var fallbacks := 0
var mode: String
var _mesh: Dictionary
var _grid: AStarGrid2D

func _init(method: String) -> void:
	assert(method in ["mesh", "grid"])
	mode = method

func route(nav: Navigation, start: Vector2, goal: Vector2, radius: float) -> Array[Vector2]:
	if Straight._clear(nav, start.x, start.y, [goal.x, goal.y], radius): return [goal]
	var size := nav.size() * 2
	var a := Vector2i((start * 2).round())
	var b := Vector2i((goal * 2).round())
	if not Rect2i(Vector2i.ZERO, size).has_point(a) or not Rect2i(Vector2i.ZERO, size).has_point(b): return []
	if mode == "mesh":
		if _mesh.is_empty(): _mesh = build(_blocked(nav, size, 1), size)
		var path := _checked(nav, start, goal, _crossings(a, b, radius), radius)
		if not path.is_empty(): return path
		fallbacks += 1
	return _grid_route(nav, start, goal, radius, a, b)

func _grid_route(nav: Navigation, start: Vector2, goal: Vector2, radius: float, a: Vector2i, b: Vector2i) -> Array[Vector2]:
	_make_grid(nav)
	var points: Array = []
	for cell: Vector2i in _grid.get_id_path(a, b):
		points.append([cell.x * 0.5, cell.y * 0.5])
	return _checked(nav, start, goal, points, radius)

func slot(nav: Navigation, point: Vector2, kind: String) -> Variant:
	_make_grid(nav)
	var nearest := Vector2i((point * 2).round())
	if _grid.region.has_point(nearest) and not _grid.is_point_solid(nearest) and Straight._clear(nav, point.x, point.y, [point.x, point.y], Combat.radius(kind)):
		return point
	var cell := Vector2i(point.floor()) * 2
	var best: Variant = null
	var distance := INF
	for offset: Vector2i in [Vector2i.ONE, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ZERO]:
		var at := cell + offset
		if _grid.is_point_solid(at): continue
		var candidate := Vector2(at) * 0.5
		if candidate.distance_squared_to(point) < distance:
			best = candidate
			distance = candidate.distance_squared_to(point)
	return best

func _make_grid(nav: Navigation) -> void:
	var size := nav.size() * 2
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(Vector2i.ZERO, size)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		_grid.update()
		var solid := _blocked(nav, size, 2)
		for y in size.y:
			for x in size.x:
				if solid[y * size.x + x]: _grid.set_point_solid(Vector2i(x, y))

func _checked(nav: Navigation, start: Vector2, goal: Vector2, points: Array, radius: float) -> Array[Vector2]:
	if points.is_empty(): return []
	points.append([goal.x, goal.y])
	var out: Array[Vector2] = []
	var last := start
	for point: Array in Straight.straighten(nav, start.x, start.y, points, radius):
		if not Straight._clear(nav, last.x, last.y, point, radius):
			return []
		last = Vector2(point[0], point[1])
		out.append(last)
	return out

func _blocked(nav: Navigation, size: Vector2i, half_width: int) -> PackedByteArray:
	var solid := PackedByteArray()
	solid.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			if mini(x, size.x - x) < half_width or mini(y, size.y - y) < half_width:
				solid[y * size.x + x] = 1
	for cell: Array in nav.snapshot().blocked_cells:
		var centre := Vector2i(cell[0] * 2 + 1, cell[1] * 2 + 1)
		for y in range(maxi(0, centre.y - half_width), mini(size.y, centre.y + half_width + 1)):
			for x in range(maxi(0, centre.x - half_width), mini(size.x, centre.x + half_width + 1)):
				solid[y * size.x + x] = 1
	return solid

func _crossings(a: Vector2i, b: Vector2i, radius: float) -> Array:
	var width: int = _mesh.size.x
	var first: int = _mesh.cell_rect[a.y * width + a.x]
	var last: int = _mesh.cell_rect[b.y * width + b.x]
	if first < 0 or last < 0: return []
	var ids: PackedInt64Array = _mesh.astar.get_id_path(first, last)
	var points: Array = []
	for i in range(1, ids.size()):
		var left: Rect2i = _mesh.rects[ids[i - 1]]
		var right: Rect2i = _mesh.rects[ids[i]]
		var lo := left.position.max(right.position)
		var hi := left.end.min(right.end)
		var axis := 1 if lo.x == hi.x else 0
		var cross := (Vector2(lo) + Vector2(hi) - Vector2.ONE) * 0.25
		var inset := maxf(0.0, radius - 0.5)
		var low := lo[axis] * 0.5 + inset
		var high := (hi[axis] - 1) * 0.5 - inset
		if low <= high: cross[axis] = clampf(b[axis] * 0.5, low, high)
		var normal := 1 - axis
		var offset := 0.25 + ceilf(inset * 2.0) * 0.5
		var direction := 1 if right.position[normal] > left.position[normal] else -1
		for side: int in [-1, 1]:
			var point := cross
			point[normal] += direction * side * offset
			points.append([point.x, point.y])
	return points

static func build_tile(solid: PackedByteArray, size: Vector2i, tile: Vector2i) -> Array[Rect2i]:
	var x0: int = tile.x * TILE
	var y0: int = tile.y * TILE
	var x1: int = mini(x0 + TILE, size.x)
	var y1: int = mini(y0 + TILE, size.y)
	var rects: Array[Rect2i] = []
	var open: Dictionary = {}
	for y in range(y0, y1):
		var next_open: Dictionary = {}
		var x: int = x0
		while x < x1:
			if solid[y * size.x + x] != 0:
				x += 1
				continue
			var start: int = x
			while x < x1 and solid[y * size.x + x] == 0:
				x += 1
			var key: int = start * 65536 + x
			var index: int = int(open.get(key, -1))
			if index >= 0:
				var rect: Rect2i = rects[index]
				rect.size.y += 1
				rects[index] = rect
			else:
				index = rects.size()
				rects.append(Rect2i(start, y, x - start, 1))
			next_open[key] = index
		open = next_open
	return rects

static func build(solid: PackedByteArray, size: Vector2i) -> Dictionary:
	var rects: Array[Rect2i] = []
	for ty in range(ceili(size.y / float(TILE))):
		for tx in range(ceili(size.x / float(TILE))):
			rects.append_array(build_tile(solid, size, Vector2i(tx, ty)))
	var cell_rect := PackedInt32Array()
	cell_rect.resize(size.x * size.y)
	cell_rect.fill(-1)
	for i in range(rects.size()):
		var rect: Rect2i = rects[i]
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				cell_rect[y * size.x + x] = i
	var linked: AStar2D = link(rects, cell_rect, size)
	return {"rects": rects, "cell_rect": cell_rect, "astar": linked, "size": size}

static func link(rects: Array[Rect2i], cell_rect: PackedInt32Array, size: Vector2i) -> AStar2D:
	var astar := AStar2D.new()
	for i in range(rects.size()):
		astar.add_point(i, Vector2(rects[i].position) + Vector2(rects[i].size) / 2.0)
	for i in range(rects.size()):
		var rect: Rect2i = rects[i]
		if rect.end.x < size.x:
			for y in range(rect.position.y, rect.end.y):
				_link_rectangles(astar, cell_rect[y * size.x + rect.end.x], i)
		if rect.end.y < size.y:
			for x in range(rect.position.x, rect.end.x):
				_link_rectangles(astar, cell_rect[rect.end.y * size.x + x], i)
	return astar

static func _link_rectangles(astar: AStar2D, other: int, index: int) -> void:
	if other < 0 or other == index or astar.are_points_connected(index, other): return
	astar.connect_points(index, other)
