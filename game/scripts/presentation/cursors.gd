extends RefCounted

const MapMarks = preload("res://scripts/presentation/map_marks.gd")

# Set C of the p39-cursors round (user, 2026-12-10): white over the map marks' dark edge, in 1x pixels.
const WHITE := Color(1, 1, 1)
const EDGE := Color(14.0 / 255.0, 18.0 / 255.0, 22.0 / 255.0)
const LINE: float = 2.5
const EDGE_LINE: float = 4.5
const FILL_EDGE: float = 3.0
const MARK_SCALE: float = 1.5
const RING: float = 9.0
const POINTER: Array[Vector2] = [Vector2(0, 0), Vector2(0, 20), Vector2(5.5, 14.5), Vector2(14, 14)]
const PAN_TIP: float = 9.0
const PAN_BACK: float = 6.0
const PAN_HALF: float = 6.5
const PAN_NOTCH: float = 3.0
# P35's closed chevrons with arms and + at twice the map's, on a circle: the map's 2:1 squash crowds the + at 32 px.
# Proposals on the P39 one page, nobody picked them yet.
const CHEVRON_SCALE: float = 2.0
const CHEVRON_TALL: float = 1.0
const MOVE_RADIUS: float = 13.0
const ATTACK_MOVE_RADIUS: float = 17.0
const SIZE: int = 32
const ATTACK_MOVE_SIZE: int = 40
const POINTER_HOTSPOT := Vector2(2, 2)

static var _images: Dictionary = {}

# [segments as pairs, rings as (x, y, radius), filled polygons, image size, hotspot], 1x pixels around the hotspot.
static func shape(name: String, direction: Vector2) -> Array:
	var lines := PackedVector2Array()
	var rings: Array[Vector3] = []
	var fills: Array[PackedVector2Array] = []
	match name:
		"attack", "attack_move":
			var radius: float = MapMarks.RETICLE_RADIUS * MARK_SCALE
			rings.append(Vector3(0, 0, radius))
			for ahead: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				lines.append_array([ahead * radius, ahead * (radius - MapMarks.RETICLE_TICK * MARK_SCALE)])
			# The reticle marks the point, so the chevrons' centre + is left out.
			if name == "attack_move": lines.append_array(_chevrons(ATTACK_MOVE_RADIUS).slice(0, -4))
		"move": lines = _chevrons(MOVE_RADIUS)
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
	var size: int = ATTACK_MOVE_SIZE if name == "attack_move" else SIZE
	return [lines, rings, fills, size, POINTER_HOTSPOT if name == "pointer" else Vector2.ONE * size / 2.0]

static func _chevrons(radius: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2.ONE * CHEVRON_SCALE, 0.0, Vector2.ZERO) * MapMarks.chevrons(Vector2.ZERO, radius / CHEVRON_SCALE, CHEVRON_TALL)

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
	var key: Array = [name, direction, scale]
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
			var end: float = clampf(0.5 - beyond * scale, 0.0, 1.0)
			var i: int = y * size + x
			edge[i] = maxf(edge[i], _cover(across, EDGE_LINE, scale) * end)
			white[i] = maxf(white[i], _cover(across, LINE, scale) * end)

static func _fill(edge: PackedFloat32Array, white: PackedFloat32Array, size: int, origin: Vector2, scale: float, polygon: PackedVector2Array) -> void:
	var box := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon: box = box.expand(point)
	box = box.grow(FILL_EDGE)
	for y in range(maxi(0, floori(origin.y + box.position.y * scale)), mini(size, ceili(origin.y + box.end.y * scale))):
		for x in range(maxi(0, floori(origin.x + box.position.x * scale)), mini(size, ceili(origin.x + box.end.x * scale))):
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5) - origin) / scale
			var distance: float = INF
			for k in polygon.size(): distance = minf(distance, at.distance_to(Geometry2D.get_closest_point_to_segment(at, polygon[k], polygon[(k + 1) % polygon.size()])))
			var inside: float = 1.0 if Geometry2D.is_point_in_polygon(at, polygon) else -1.0
			var i: int = y * size + x
			edge[i] = maxf(edge[i], _cover(distance, FILL_EDGE, scale))
			white[i] = maxf(white[i], clampf(0.5 + inside * distance * scale, 0.0, 1.0))

static func _cover(distance: float, width: float, scale: float) -> float:
	return clampf((width / 2.0 - distance) * scale + 0.5, 0.0, 1.0)

# Every match cursor but the ping's cross is the arrow's image, so HUD and menus show the pointer under it.
static func apply(name: String, direction: Vector2) -> void:
	if DisplayServer.get_name() == "headless": return
	if name == "cross":
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		return
	var scale: float = pixel_scale()
	Input.set_custom_mouse_cursor(image(name, direction, scale), Input.CURSOR_ARROW, hotspot(name, scale))
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

static func reset() -> void:
	if DisplayServer.get_name() == "headless": return
	Input.set_custom_mouse_cursor(null)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
