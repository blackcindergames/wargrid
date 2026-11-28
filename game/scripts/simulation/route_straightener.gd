extends RefCounted

const Navigation = preload("res://scripts/simulation/grid_navigation.gd")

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

# The next waypoint is accepted untested; later ones are probed at doubling steps, then bisected, so a long straight stretch costs a few tests, not one per waypoint.
static func _farthest(navigation: Navigation, ax: float, ay: float, route: Array, next: int, radius: float) -> int:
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
	return passed

static func _clear(navigation: Navigation, ax: float, ay: float, end: Array, radius: float) -> bool:
	var bx: float = end[0]
	var by: float = end[1]
	var reach: float = radius * radius
	var dx: float = bx - ax
	for cx in range(floori(minf(ax, bx) - radius), floori(maxf(ax, bx) + radius) + 1):
		var low: float = maxf(minf(ax, bx), cx - radius)
		var high: float = minf(maxf(ax, bx), cx + 1.0 + radius)
		var y_low: float = minf(ay, by) if dx == 0.0 else ay + (by - ay) * (low - ax) / dx
		var y_high: float = maxf(ay, by) if dx == 0.0 else ay + (by - ay) * (high - ax) / dx
		for cy in range(floori(minf(y_low, y_high) - radius), floori(maxf(y_low, y_high) + radius) + 1):
			if not navigation.is_walkable(Vector2(cx + 0.5, cy + 0.5)) and _gap_squared(ax, ay, bx, by, cx, cy) < reach:
				return false
	return true

# Squared distance from the segment to the unit square of cell (cx, cy); zero when they overlap.
static func _gap_squared(ax: float, ay: float, bx: float, by: float, cx: int, cy: int) -> float:
	var x0: float = cx
	var y0: float = cy
	var x1: float = x0 + 1.0
	var y1: float = y0 + 1.0
	if _crosses(ax, ay, bx, by, x0, y0, x1, y1): return 0.0
	var best: float = minf(_to_square(ax, ay, x0, y0, x1, y1), _to_square(bx, by, x0, y0, x1, y1))
	for corner_x: float in [x0, x1]:
		for corner_y: float in [y0, y1]:
			best = minf(best, _to_segment(corner_x, corner_y, ax, ay, bx, by))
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
