extends RefCounted

const Navigation = preload("res://scripts/simulation/grid_navigation.gd")
const BLOCK := 8
const LOOKAHEAD := 6

# Drops grid waypoints a body of the given radius can drive past: from each anchor the segment reaches as far as the capsule around it touches no blocked cell or map edge.
static func straighten(navigation: Navigation, from_x: float, from_y: float, route: Array, radius: float) -> Array:
	var kept: Array = []
	var ax: float = from_x
	var ay: float = from_y
	var next: int = 0
	while next < route.size():
		var last: int = _farthest(navigation, ax, ay, route, next, radius)
		kept.append(route[last])
		ax = route[last][0]
		ay = route[last][1]
		next = last + 1
	return kept

# The goal is tried first. Otherwise the next waypoint is accepted untested and later ones are probed at doubling steps, then bisected, so a long straight stretch costs a few tests, not one per waypoint. Waypoints hugging a building cannot be reached, so when the first one that fails is such a waypoint, a few waypoints past it are probed too, nearest the goal first.
static func _farthest(navigation: Navigation, ax: float, ay: float, route: Array, next: int, radius: float) -> int:
	if pinned(navigation, ax, ay, radius):
		return next
	var goal: int = route.size() - 1
	if goal > next and _clear(navigation, ax, ay, route[goal], radius):
		return goal
	var passed: int = next
	var step: int = 1
	var failed: int = route.size()
	while passed + step < route.size():
		if _clear(navigation, ax, ay, route[passed + step], radius):
			passed += step
			step *= 2
		else:
			failed = passed + step
			break
	while failed - passed > 1:
		var middle: int = (passed + failed) >> 1
		if _clear(navigation, ax, ay, route[middle], radius):
			passed = middle
		else:
			failed = middle
	return _beyond(navigation, ax, ay, route, passed, radius)

static func _beyond(navigation: Navigation, ax: float, ay: float, route: Array, passed: int, radius: float) -> int:
	var first: int = passed + 2
	if first >= route.size() or not pinned(navigation, route[passed + 1][0], route[passed + 1][1], radius):
		return passed
	for probe in range(mini(passed + 1 + LOOKAHEAD, route.size() - 1), first - 1, -1):
		if _clear(navigation, ax, ay, route[probe], radius):
			return probe
	return passed

# A body centred here already overlaps a blocked cell, and the capsule holds the disc around each end, so every segment from or to this point fails.
static func pinned(navigation: Navigation, px: float, py: float, radius: float) -> bool:
	if radius >= 2.5 or px - floorf(px) != 0.5 or py - floorf(py) != 0.5:
		return false
	return navigation.clearance_squared(floori(px), floori(py)) < radius * radius - 1e-9

static func _clear(navigation: Navigation, ax: float, ay: float, end: Array, radius: float) -> bool:
	return clearance_squared(navigation, ax, ay, end, radius) >= 0.0

static func clearance_squared(navigation: Navigation, ax: float, ay: float, end: Array, required: float, extra := 0.0) -> float:
	var radius := required + extra
	var bx: float = end[0]
	var by: float = end[1]
	if pinned(navigation, bx, by, required):
		return -1.0
	var reach := radius * radius
	var minimum := required * required
	var dx: float = bx - ax
	var first: int = floori(minf(ax, bx) - radius)
	var last: int = floori(maxf(ax, bx) + radius)
	# Padded by one row: the end column's computed rows can round one past the end point's.
	if navigation.rect_open(first, floori(minf(ay, by) - radius) - 1, last, floori(maxf(ay, by) + radius) + 1):
		return reach
	for block in range(first, last + 1, BLOCK):
		var block_last: int = mini(block + BLOCK - 1, last)
		var head: Vector2i = _rows(ax, ay, bx, by, dx, block, radius)
		var tail: Vector2i = _rows(ax, ay, bx, by, dx, block_last, radius)
		if navigation.rect_open(block, mini(head.x, tail.x), block_last, maxi(head.y, tail.y)):
			continue
		for cx in range(block, block_last + 1):
			var rows: Vector2i = _rows(ax, ay, bx, by, dx, cx, radius)
			for cy in range(rows.x, rows.y + 1):
				if navigation.is_cell_open(cx, cy): continue
				reach = minf(reach, _gap_squared(ax, ay, bx, by, cx, cy))
				if reach < minimum: return -1.0
	return reach

static func _rows(ax: float, ay: float, bx: float, by: float, dx: float, cx: int, radius: float) -> Vector2i:
	var low: float = maxf(minf(ax, bx), cx - radius)
	var high: float = minf(maxf(ax, bx), cx + 1.0 + radius)
	var y_low: float = minf(ay, by) if dx == 0.0 else ay + (by - ay) * (low - ax) / dx
	var y_high: float = maxf(ay, by) if dx == 0.0 else ay + (by - ay) * (high - ax) / dx
	return Vector2i(floori(minf(y_low, y_high) - radius), floori(maxf(y_low, y_high) + radius))

# Squared distance from the segment to the unit square of cell (cx, cy); zero when they overlap.
static func _gap_squared(ax: float, ay: float, bx: float, by: float, cx: int, cy: int) -> float:
	var x0: float = cx
	var y0: float = cy
	var x1: float = x0 + 1.0
	var y1: float = y0 + 1.0
	if _crosses(ax, ay, bx, by, x0, y0, x1, y1): return 0.0
	var best: float = minf(_to_square(ax, ay, x0, y0, x1, y1), _to_square(bx, by, x0, y0, x1, y1))
	best = minf(best, _to_segment(x0, y0, ax, ay, bx, by))
	best = minf(best, _to_segment(x0, y1, ax, ay, bx, by))
	best = minf(best, _to_segment(x1, y0, ax, ay, bx, by))
	best = minf(best, _to_segment(x1, y1, ax, ay, bx, by))
	return best

static func _crosses(ax: float, ay: float, bx: float, by: float, x0: float, y0: float, x1: float, y1: float) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	var dx: float = bx - ax
	var dy: float = by - ay
	if dx == 0.0:
		if ax < x0 or ax > x1: return false
	else:
		t0 = maxf(t0, minf((x0 - ax) / dx, (x1 - ax) / dx))
		t1 = minf(t1, maxf((x0 - ax) / dx, (x1 - ax) / dx))
	if dy == 0.0:
		if ay < y0 or ay > y1: return false
	else:
		t0 = maxf(t0, minf((y0 - ay) / dy, (y1 - ay) / dy))
		t1 = minf(t1, maxf((y0 - ay) / dy, (y1 - ay) / dy))
	return t0 <= t1

static func _to_square(px: float, py: float, x0: float, y0: float, x1: float, y1: float) -> float:
	var ex: float = maxf(maxf(x0 - px, 0.0), px - x1)
	var ey: float = maxf(maxf(y0 - py, 0.0), py - y1)
	return ex * ex + ey * ey

static func _to_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var dx: float = bx - ax
	var dy: float = by - ay
	var length_squared: float = dx * dx + dy * dy
	var t: float = 0.0 if length_squared == 0.0 else clampf(((px - ax) * dx + (py - ay) * dy) / length_squared, 0.0, 1.0)
	var ex: float = ax + t * dx - px
	var ey: float = ay + t * dy - py
	return ex * ex + ey * ey
