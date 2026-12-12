extends RefCounted

const MapMarks = preload("res://scripts/presentation/map_marks.gd")

# Set C of the p39-cursors round (user, 2026-12-10): white over the map marks' dark edge, in 1x pixels.
const WHITE := Color(1, 1, 1)
const EDGE := Color(14.0 / 255.0, 18.0 / 255.0, 22.0 / 255.0)
const LINE: float = 2.5
# One thin, crisp edge for the whole set, as the move pair's (user, 2026-12-12).
const EDGE_LINE: float = 3.7
const FILL_EDGE: float = 1.8
const FEATHER: float = 0.6
const MARK_SCALE: float = 1.5
const RING: float = 9.0
# The picked set's arrow at 0.82, for the 15 to 20 % smaller pointer the owner asked for (user, 2026-12-12).
const POINTER: Array[Vector2] = [Vector2(0, 0), Vector2(0, 16.4), Vector2(4.51, 11.89), Vector2(11.48, 11.48)]
const PAN_TIP: float = 9.0
const PAN_BACK: float = 6.0
const PAN_HALF: float = 6.5
const PAN_NOTCH: float = 3.0
const SIZE: int = 32
# The owner's picture (user, 2026-12-12), four chevrons pointing out with a dot for move and a + for attack-move, in two looks
# for the pick in play, flipped with F8: [image px, chevron apex, arm, line, dot radius (0: none), + arm, + line].
const MOVE_LOOKS: Array[Array] = [[28, 10.5, 3.68, 1.89, 1.33, 3.36, 1.54], [24, 9.0, 2.6, 2.0, 0.0, 2.8, 1.2]]
const POINTER_HOTSPOT := Vector2(2, 2)

static var _images: Dictionary = {}
static var move_look: int = 0
# The image the arrow cursor carries, which HUD panels show too.
static var arrow: String = ""

# [segments as pairs, rings as (x, y, radius), filled polygons, image size, hotspot], 1x pixels around the hotspot.
static func shape(name: String, direction: Vector2) -> Array:
	var lines := PackedVector2Array()
	var rings: Array[Vector3] = []
	var fills: Array[PackedVector2Array] = []
	match name:
		"attack":
			var radius: float = MapMarks.RETICLE_RADIUS * MARK_SCALE
			rings.append(Vector3(0, 0, radius))
			for ahead: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				lines.append_array([ahead * radius, ahead * (radius - MapMarks.RETICLE_TICK * MARK_SCALE)])
		"move", "attack_move":
			var look: Array = MOVE_LOOKS[move_look]
			for ahead: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]: fills.append(_chevron(ahead, look[1], look[2], look[3]))
			if name == "attack_move": fills.append(_plus(look[5], look[6]))
			elif look[4] > 0.0: fills.append(_dot(look[4]))
		"cannot":
			var slash: Vector2 = Vector2(1, 1).normalized() * RING
			rings.append(Vector3(0, 0, RING))
			lines.append_array([-slash, slash])
		"pointer":
			var points := PackedVector2Array()
			for point: Vector2 in POINTER: points.append(point)
			fills.append(points)
		"pan":
			var ahead: Vector2 = direction.normalized()
			var side: Vector2 = ahead.orthogonal()
			fills.append(PackedVector2Array([ahead * PAN_TIP, -ahead * PAN_BACK + side * PAN_HALF, -ahead * (PAN_BACK - PAN_NOTCH), -ahead * PAN_BACK - side * PAN_HALF]))
	var size: int = MOVE_LOOKS[move_look][0] if name in ["move", "attack_move"] else SIZE
	return [lines, rings, fills, size, POINTER_HOTSPOT if name == "pointer" else Vector2.ONE * size / 2.0]

# A right-angled chevron, apex out along `ahead`, flat ends square to its arms.
static func _chevron(ahead: Vector2, reach: float, arm: float, line: float) -> PackedVector2Array:
	var side: Vector2 = ahead.orthogonal()
	var apex: Vector2 = ahead * reach
	var ends: Array[Vector2] = [apex + (side - ahead) * arm, apex - (side + ahead) * arm]
	var normals: Array[Vector2] = [(ahead + side) / sqrt(2.0), (ahead - side) / sqrt(2.0)]
	var half: float = line / 2.0
	return PackedVector2Array([ends[0] + normals[0] * half, apex + ahead * half * sqrt(2.0), ends[1] + normals[1] * half, ends[1] - normals[1] * half, apex - ahead * half * sqrt(2.0), ends[0] - normals[0] * half])

static func _dot(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for step in 16: points.append(Vector2.from_angle(step * TAU / 16.0) * radius)
	return points

static func _plus(arm: float, line: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half: float = line / 2.0
	for turn in 4:
		for corner: Vector2 in [Vector2(-half, -arm), Vector2(half, -arm), Vector2(half, -half)]: points.append(corner.rotated(turn * PI / 2.0))
	return points

static func eight_way(direction: Vector2) -> Vector2:
	return Vector2.from_angle(snappedf(direction.angle(), PI / 4.0)).round()

# macOS and browsers take cursor pixels as points, so 32 px stays the 32 px class there; Windows gives its DPI.
static func pixel_scale() -> float:
	match OS.get_name():
		"macOS", "Web": return 1.0
		"Windows": return maxf(1.0, DisplayServer.screen_get_dpi() / 96.0)
	return maxf(1.0, DisplayServer.screen_get_scale())

static func hotspot(name: String, scale: float) -> Vector2:
	return ((shape(name, Vector2.RIGHT)[4] as Vector2) * scale).round()

static func image(name: String, direction: Vector2, scale: float) -> Image:
	var key: Array = [name, direction, scale, move_look]
	if not _images.has(key): _images[key] = draw(shape(name, direction), scale)
	return _images[key]

# Drawn by coverage per pixel, so every size is sharp: strokes with flat ends as the map's lines, fills with an edge outside.
static func draw(shaped: Array, scale: float) -> Image:
	var size: int = ceili(shaped[3] * scale)
	var origin: Vector2 = ((shaped[4] as Vector2) * scale).round()
	var edge := PackedFloat32Array()
	var white := PackedFloat32Array()
	edge.resize(size * size)
	white.resize(size * size)
	var lines: PackedVector2Array = shaped[0]
	for i in range(0, lines.size(), 2): _stroke(edge, white, size, origin, scale, lines[i], lines[i + 1], -1.0)
	for ring: Vector3 in shaped[1]: _stroke(edge, white, size, origin, scale, Vector2(ring.x, ring.y), Vector2(ring.x, ring.y), ring.z)
	for polygon: PackedVector2Array in shaped[2]: _fill(edge, white, size, origin, scale, polygon)
	var picture := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var i: int = y * size + x
			var alpha: float = white[i] + edge[i] * (1.0 - white[i])
			if alpha > 0.0: picture.set_pixel(x, y, Color((WHITE * white[i] + EDGE * edge[i] * (1.0 - white[i])) / alpha, alpha))
	return picture

# A segment, or with a radius a ring around `from`.
static func _stroke(edge: PackedFloat32Array, white: PackedFloat32Array, size: int, origin: Vector2, scale: float, from: Vector2, to: Vector2, radius: float) -> void:
	var box: Rect2 = Rect2(from, Vector2.ZERO).expand(to).grow(maxf(radius, 0.0) + EDGE_LINE)
	for y in range(maxi(0, floori(origin.y + box.position.y * scale)), mini(size, ceili(origin.y + box.end.y * scale))):
		for x in range(maxi(0, floori(origin.x + box.position.x * scale)), mini(size, ceili(origin.x + box.end.x * scale))):
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5) - origin) / scale
			var across: float = absf(at.distance_to(from) - radius)
			var beyond: float = -INF
			if radius < 0.0:
				var along: Vector2 = (to - from).normalized()
				var t: float = (at - from).dot(along)
				across = absf((at - from).cross(along))
				beyond = maxf(-t, t - from.distance_to(to))
			var i: int = y * size + x
			edge[i] = maxf(edge[i], _line(across, beyond, EDGE_LINE))
			white[i] = maxf(white[i], _line(across, beyond, LINE))

# The round's pictures filled the arrows unsmoothed over Godot's antialiased polyline, so the edge copies its mitred corners and feather.
static func _fill(edge: PackedFloat32Array, white: PackedFloat32Array, size: int, origin: Vector2, scale: float, polygon: PackedVector2Array) -> void:
	var points: PackedVector2Array = polygon.duplicate()
	points.append(polygon[0])
	var count: int = points.size()
	var previous: Vector2 = (points[count - 1] - points[count - 2]).normalized()
	var first: Vector2 = (points[1] - points[0]).normalized()
	var half: float = _antialiased_width(FILL_EDGE) / 2.0
	var solid := PackedVector2Array()
	var rim := PackedVector2Array()
	for k in count:
		var ahead: Vector2 = previous if k == count - 1 else (points[k + 1] - points[k]).normalized()
		if k == count - 1: previous = first
		var offset: Vector2 = _mitre(ahead, previous)
		solid.append_array([points[k] + offset * half, points[k] - offset * half])
		rim.append_array([points[k] + offset * (half + FEATHER), points[k] - offset * (half + FEATHER)])
		previous = ahead
	for k in count - 1:
		var j: int = k * 2
		_triangle(edge, size, origin, scale, [solid[j], solid[j + 1], solid[j + 2]], Vector3.ONE)
		_triangle(edge, size, origin, scale, [solid[j + 1], solid[j + 2], solid[j + 3]], Vector3.ONE)
		for side in 2:
			_triangle(edge, size, origin, scale, [solid[j + side], rim[j + side], solid[j + 2 + side]], Vector3(1, 0, 1))
			_triangle(edge, size, origin, scale, [rim[j + side], solid[j + 2 + side], rim[j + 2 + side]], Vector3(0, 1, 0))
	var box := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon: box = box.expand(point)
	for y in range(maxi(0, floori(origin.y + box.position.y * scale)), mini(size, ceili(origin.y + box.end.y * scale))):
		for x in range(maxi(0, floori(origin.x + box.position.x * scale)), mini(size, ceili(origin.x + box.end.x * scale))):
			# Nudged as a GPU's top-left rule: a centre on a right or bottom edge stays out.
			if Geometry2D.is_point_in_polygon((Vector2(x, y) + Vector2(0.502, 0.501) - origin) / scale, polygon): white[y * size + x] = 1.0

# Godot's polyline joint: the bisector, lengthened to a mitre of at most three half widths.
static func _mitre(ahead: Vector2, previous: Vector2) -> Vector2:
	var bisector: Vector2 = (previous - ahead).normalized()
	var sine: float = sin(atan2(bisector.cross(previous), bisector.dot(previous)))
	if is_zero_approx(sine) or ahead.is_equal_approx(previous) or bisector.is_zero_approx(): return ahead.orthogonal()
	return bisector * clampf(1.0 / sine, -3.0, 3.0)

# Godot narrows an antialiased line so the feather keeps it about as wide as asked.
static func _antialiased_width(width: float) -> float:
	if width <= FEATHER * 2.0: return width * 0.5
	if width <= FEATHER * 4.0: return remap(width, FEATHER * 2.0, FEATHER * 4.0, width * 0.5, width - FEATHER * 0.5)
	return width - FEATHER * 0.5

# Vertex alphas blend across the triangle as a GPU's do; a pixel counts when its centre is inside.
static func _triangle(edge: PackedFloat32Array, size: int, origin: Vector2, scale: float, corners: Array[Vector2], alphas: Vector3) -> void:
	var area: float = (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if is_zero_approx(area): return
	var box := Rect2(corners[0], Vector2.ZERO).expand(corners[1]).expand(corners[2])
	for y in range(maxi(0, floori(origin.y + box.position.y * scale)), mini(size, ceili(origin.y + box.end.y * scale))):
		for x in range(maxi(0, floori(origin.x + box.position.x * scale)), mini(size, ceili(origin.x + box.end.x * scale))):
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5) - origin) / scale
			var weights := Vector3((corners[1] - at).cross(corners[2] - at), (corners[2] - at).cross(corners[0] - at), (corners[0] - at).cross(corners[1] - at)) / area
			if weights.x < 0.0 or weights.y < 0.0 or weights.z < 0.0: continue
			edge[y * size + x] = maxf(edge[y * size + x], weights.dot(alphas))

# As the round's pictures drew lines (Godot's antialiased draw_line and draw_arc): a narrowed solid core, feathered around.
static func _line(across: float, beyond: float, width: float) -> float:
	var half: float = _antialiased_width(width) / 2.0
	return clampf(1.0 - maxf(across - half, beyond) / FEATHER, 0.0, 1.0)

# Every match cursor is the arrow's image, so HUD and menus show it; the ping's cross leaves them the pointer.
static func apply(name: String, direction: Vector2) -> void:
	arrow = "pointer" if name == "cross" else name
	if DisplayServer.get_name() == "headless": return
	var scale: float = pixel_scale()
	Input.set_custom_mouse_cursor(image(arrow, direction, scale), Input.CURSOR_ARROW, hotspot(arrow, scale))
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if name == "cross" else Input.CURSOR_ARROW)

# Drawn when the match opens (about 7 ms at 1x, 27 ms at 2x), so the first hover never stalls a frame.
static func prepare() -> void:
	if DisplayServer.get_name() == "headless": return
	for name: String in ["attack", "attack_move", "move", "cannot", "pointer"]: image(name, Vector2.ZERO, pixel_scale())
	for step in 8: image("pan", eight_way(Vector2.from_angle(step * PI / 4.0)), pixel_scale())

static func reset() -> void:
	arrow = ""
	if DisplayServer.get_name() == "headless": return
	Input.set_custom_mouse_cursor(null)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
