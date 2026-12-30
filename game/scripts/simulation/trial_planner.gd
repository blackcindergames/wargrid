extends "res://scripts/simulation/movement_lab.gd"

# One static rectangle mesh per clearance class: infantry keep half-cell points >= 0.5 from terrain, vehicles >= 1.
class TileMesh extends RefCounted:
	var half_width := 1
	var size := Vector2i.ZERO
	var solid := PackedByteArray()
	var rects: Array[Rect2i] = []
	var cell_rect := PackedInt32Array()
	var graph := AStar2D.new()
	var tiles: Array[Array] = []
	var spare: Array[int] = []
	var labels := PackedInt32Array()
	var labelled := false

var searches := 0
var rebuilt := 0
var _meshes: Array[TileMesh] = []
var _corridors := {}
var _slot_origin := Vector2.ZERO
var _has_origin := false

func _init(nav: Navigation) -> void:
	super("mesh")
	for width: int in [1, 2]:
		_meshes.append(_make(nav, width))

func reset() -> void:
	_corridors.clear()
	searches = 0

func set_origin(position: Array) -> void:
	_slot_origin = Vector2(position[0], position[1])
	_has_origin = true

# previous is the earlier nav.snapshot().blocked_cells; only tiles within reach of a changed cell are rebuilt.
func update_map(nav: Navigation, previous: Array) -> void:
	var changed := _changed_cells(nav, previous)
	if changed.is_empty(): return
	_corridors.clear()
	for mesh in _meshes:
		var wide := _tiles_wide(mesh)
		var dirty := {}
		for cell in changed:
			var low := (cell * 2 + Vector2i.ONE - Vector2i.ONE * mesh.half_width).max(Vector2i.ZERO)
			var high := (cell * 2 + Vector2i.ONE + Vector2i.ONE * mesh.half_width).min(mesh.size - Vector2i.ONE)
			for ty in range(_tile_of(low.y), _tile_of(high.y) + 1):
				for tx in range(_tile_of(low.x), _tile_of(high.x) + 1):
					dirty[ty * wide + tx] = true
		var tiles: Array = dirty.keys()
		tiles.sort()
		for tile: int in tiles: _stamp(nav, mesh, _tile_region(mesh, tile))
		_repair(mesh, tiles)

func slot(nav: Navigation, point: Vector2, kind: String) -> Variant:
	var radius := Combat.terrain_radius(kind)
	var mesh := _mesh_for(radius)
	var home := _label(mesh, _lattice(mesh, _slot_origin)) if _has_origin else -1
	if _usable(nav, mesh, point, radius, home): return point
	var cell := point.floor()
	var best: Variant = null
	var distance := INF
	for y: float in [0.5, 0.0, 0.875]:
		for x: float in [0.5, 0.0, 0.875]:
			var candidate := cell + Vector2(x,y)
			var d := candidate.distance_squared_to(point)
			if d < distance and _usable(nav, mesh, candidate, radius, home):
				best = candidate
				distance = d
	return best

func route(nav: Navigation, start: Vector2, goal: Vector2, radius: float, group: Dictionary = {}) -> Array[Vector2]:
	# Prefer a line the widest vehicle in this clearance class could take.
	var preferred := 0.80 if radius > 0.50 else radius
	if Straight._clear(nav, start.x, start.y, [goal.x, goal.y], preferred): return [goal]
	if preferred != radius and (not Straight._clear(nav,start.x,start.y,[start.x,start.y],preferred) or not Straight._clear(nav,goal.x,goal.y,[goal.x,goal.y],preferred)):
		preferred = radius
		if Straight._clear(nav,start.x,start.y,[goal.x,goal.y],radius): return [goal]
	var kind := _kind(radius)
	var mesh := _meshes[kind]
	var a := _lattice(mesh, start)
	var b := _lattice(mesh, goal)
	if a.x < 0 or b.x < 0 or _label(mesh, a) != _label(mesh, b): return []
	var width := mesh.size.x
	var ids := _corridor(mesh, kind, mesh.cell_rect[a.y * width + a.x], mesh.cell_rect[b.y * width + b.x])
	if ids.is_empty(): return []
	var points: Array = [[a.x * 0.5, a.y * 0.5]]
	points.append_array(_portals(mesh, ids, b, group))
	points.append([b.x * 0.5, b.y * 0.5])
	var out: Array[Vector2] = []
	var from := start
	# A body already too close to terrain may only walk out, to the nearest safe point.
	if not Straight._clear(nav, start.x, start.y, [start.x, start.y], radius):
		from = Vector2(a) * 0.5
		out.append(from)
	var made := _checked(nav, from, goal, points, preferred)
	if made.is_empty():
		fallbacks += 1
		return []
	if not out.is_empty() and made.size() > 1 and made[0] == from: made.pop_front()
	out.append_array(made)
	return out

# Canonical rows per class (rectangle, label, neighbours), ids ignored, for comparing a local repair with a fresh build.
func layout() -> Array:
	var out: Array = []
	for mesh in _meshes:
		if not mesh.labelled: _relabel(mesh)
		var rows: Array = []
		var seen := {}
		for id: int in mesh.rects.size():
			if not mesh.graph.has_point(id): continue
			var rect := mesh.rects[id]
			var near: Array = []
			for other: int in mesh.graph.get_point_connections(id):
				near.append(mesh.rects[other].position.y * 4096 + mesh.rects[other].position.x)
			near.sort()
			rows.append([rect.position.y, rect.position.x, rect.size.x, rect.size.y, mesh.labels[id], near])
		rows.sort()
		for row: Array in rows:
			if not seen.has(row[4]): seen[row[4]] = seen.size()
			row[4] = seen[row[4]]
		out.append(rows)
	return out

func _kind(radius: float) -> int:
	return 0 if radius <= 0.5 else 1

func _mesh_for(radius: float) -> TileMesh:
	return _meshes[_kind(radius)]

func _usable(nav: Navigation, mesh: TileMesh, point: Vector2, radius: float, home: int) -> bool:
	var at := Vector2i((point * 2.0).round())
	if not Rect2i(Vector2i.ZERO, mesh.size).has_point(at) or mesh.solid[at.y * mesh.size.x + at.x] != 0: return false
	if home >= 0 and _label(mesh, at) != home: return false
	return Straight._clear(nav, point.x, point.y, [point.x, point.y], radius)

func _changed_cells(nav: Navigation, previous: Array) -> Array[Vector2i]:
	var before := {}
	for cell: Array in previous: before[cell[0] * 4096 + cell[1]] = true
	var now := {}
	var changed: Array[Vector2i] = []
	for cell: Array in nav.snapshot().blocked_cells:
		now[cell[0] * 4096 + cell[1]] = true
		if not before.has(cell[0] * 4096 + cell[1]): changed.append(Vector2i(cell[0], cell[1]))
	for cell: Array in previous:
		if not now.has(cell[0] * 4096 + cell[1]): changed.append(Vector2i(cell[0], cell[1]))
	return changed

func _make(nav: Navigation, width: int) -> TileMesh:
	var mesh := TileMesh.new()
	mesh.half_width = width
	mesh.size = nav.size() * 2
	mesh.solid.resize(mesh.size.x * mesh.size.y)
	mesh.cell_rect.resize(mesh.size.x * mesh.size.y)
	mesh.cell_rect.fill(-1)
	var tiles: Array[int] = []
	for i in _tiles_wide(mesh) * ceili(mesh.size.y / float(TILE)):
		mesh.tiles.append([])
		tiles.append(i)
	_stamp(nav, mesh, Rect2i(Vector2i.ZERO, mesh.size))
	_repair(mesh, tiles)
	return mesh

func _tiles_wide(mesh: TileMesh) -> int:
	return ceili(mesh.size.x / float(TILE))

func _tile_of(fine: int) -> int:
	return floori(fine / float(TILE))

func _tile_at(mesh: TileMesh, tile: int) -> Vector2i:
	var wide := _tiles_wide(mesh)
	return Vector2i(tile % wide, floori(tile / float(wide)))

func _tile_region(mesh: TileMesh, tile: int) -> Rect2i:
	return Rect2i(_tile_at(mesh, tile) * TILE, Vector2i(TILE, TILE)).intersection(Rect2i(Vector2i.ZERO, mesh.size))

# Marks every half-cell point of the region that is within the class clearance of terrain or the map edge.
func _stamp(nav: Navigation, mesh: TileMesh, region: Rect2i) -> void:
	var width := mesh.size.x
	var reach := mesh.half_width
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var edge := mini(x, width - x) < reach or mini(y, mesh.size.y - y) < reach
			mesh.solid[y * width + x] = 1 if edge else 0
	var cells := nav.size()
	var low := Vector2i(ceili((region.position.x - reach - 1) / 2.0), ceili((region.position.y - reach - 1) / 2.0)).max(Vector2i.ZERO)
	var high := Vector2i(floori((region.end.x + reach - 2) / 2.0), floori((region.end.y + reach - 2) / 2.0)).min(cells - Vector2i.ONE)
	for cy in range(low.y, high.y + 1):
		for cx in range(low.x, high.x + 1):
			if nav.is_cell_open(cx, cy): continue
			var box := Rect2i(cx * 2 + 1 - reach, cy * 2 + 1 - reach, reach * 2 + 1, reach * 2 + 1).intersection(region)
			for y in range(box.position.y, box.end.y):
				for x in range(box.position.x, box.end.x): mesh.solid[y * width + x] = 1

# Rebuilds the listed tiles' rectangles, then relinks only those rectangles, which repairs the links across their borders.
func _repair(mesh: TileMesh, tiles: Array) -> void:
	var made: Array[int] = []
	for tile: int in tiles:
		made.append_array(_rebuild_tile(mesh, tile))
	for id: int in made: _link(mesh, id)
	mesh.labelled = false
	rebuilt += tiles.size()

func _rebuild_tile(mesh: TileMesh, tile: int) -> Array[int]:
	var held: Array = mesh.tiles[tile]
	for id: int in held:
		mesh.graph.remove_point(id)
		mesh.rects[id] = Rect2i()
		mesh.spare.append(id)
	held.clear()
	var region := _tile_region(mesh, tile)
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x): mesh.cell_rect[y * mesh.size.x + x] = -1
	var ids: Array[int] = []
	for rect in build_tile(mesh.solid, mesh.size, _tile_at(mesh, tile)):
		var id: int
		if mesh.spare.is_empty():
			id = mesh.rects.size()
			mesh.rects.append(rect)
		else:
			id = mesh.spare.pop_back()
			mesh.rects[id] = rect
		mesh.graph.add_point(id, Vector2(rect.position) + Vector2(rect.size) / 2.0)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x): mesh.cell_rect[y * mesh.size.x + x] = id
		held.append(id)
		ids.append(id)
	return ids

func _link(mesh: TileMesh, id: int) -> void:
	var rect := mesh.rects[id]
	var width := mesh.size.x
	for y in range(rect.position.y, rect.end.y):
		if rect.end.x < width: _link_rectangles(mesh.graph, mesh.cell_rect[y * width + rect.end.x], id)
		if rect.position.x > 0: _link_rectangles(mesh.graph, mesh.cell_rect[y * width + rect.position.x - 1], id)
	for x in range(rect.position.x, rect.end.x):
		if rect.end.y < mesh.size.y: _link_rectangles(mesh.graph, mesh.cell_rect[rect.end.y * width + x], id)
		if rect.position.y > 0: _link_rectangles(mesh.graph, mesh.cell_rect[(rect.position.y - 1) * width + x], id)

func _relabel(mesh: TileMesh) -> void:
	mesh.labels.resize(mesh.rects.size())
	mesh.labels.fill(-1)
	for first: int in mesh.rects.size():
		if mesh.labels[first] >= 0 or not mesh.graph.has_point(first): continue
		var stack: Array[int] = [first]
		mesh.labels[first] = first
		while not stack.is_empty():
			for next: int in mesh.graph.get_point_connections(stack.pop_back()):
				if mesh.labels[next] >= 0: continue
				mesh.labels[next] = first
				stack.append(next)
	mesh.labelled = true

func _label(mesh: TileMesh, at: Vector2i) -> int:
	if at.x < 0: return -1
	if not mesh.labelled: _relabel(mesh)
	var id := mesh.cell_rect[at.y * mesh.size.x + at.x]
	return -1 if id < 0 else mesh.labels[id]

# Nearest open half-cell point within three half cells, or (-1, -1).
func _lattice(mesh: TileMesh, point: Vector2) -> Vector2i:
	var centre := Vector2i((point * 2.0).round())
	if Rect2i(Vector2i.ZERO, mesh.size).has_point(centre) and mesh.solid[centre.y * mesh.size.x + centre.x] == 0:
		# A quarter-cell tie still needs the scan's row and column order.
		if absf(point.x - centre.x * 0.5) < 0.25 and absf(point.y - centre.y * 0.5) < 0.25: return centre
	var best := Vector2i(-1, -1)
	var gap := INF
	for y in range(centre.y - 3, centre.y + 4):
		for x in range(centre.x - 3, centre.x + 4):
			if x < 0 or y < 0 or x >= mesh.size.x or y >= mesh.size.y or mesh.solid[y * mesh.size.x + x] != 0: continue
			var apart := point.distance_squared_to(Vector2(x, y) * 0.5)
			if apart < gap:
				best = Vector2i(x, y)
				gap = apart
	return best

func _corridor(mesh: TileMesh, kind: int, first: int, last: int) -> PackedInt64Array:
	var key := (kind << 40) | (first << 20) | last
	if _corridors.has(key): return _corridors[key]
	searches += 1
	var ids := mesh.graph.get_id_path(first, last)
	if not ids.is_empty(): _corridors[key] = ids
	return ids

func _portals(mesh: TileMesh, ids: PackedInt64Array, goal: Vector2i, group: Dictionary) -> Array:
	var points: Array = []
	for i in range(1, ids.size()):
		var left := mesh.rects[ids[i - 1]]
		var right := mesh.rects[ids[i]]
		var lo := left.position.max(right.position)
		var hi := left.end.min(right.end)
		var axis := 1 if lo.x == hi.x else 0
		var normal := 1 - axis
		var forward := right.position[normal] > left.position[normal]
		var point := Vector2i.ZERO
		if not group.has("lane"):
			point[axis] = clampi(goal[axis], lo[axis], hi[axis] - 1)
		else:
			var rank: float = group.lane if forward == (axis == 1) else 1.0 - group.lane
			var span := mini(hi[axis]-1-lo[axis],ceili(2.0*group.near))
			var first := clampi(goal[axis] - (span >> 1),lo[axis],hi[axis]-1-span)
			point[axis] = first + roundi(rank * span)
		for side: int in [lo[normal] - 1 if forward else lo[normal], lo[normal] if forward else lo[normal] - 1]:
			point[normal] = side
			points.append([point.x * 0.5, point.y * 0.5])
	return points
