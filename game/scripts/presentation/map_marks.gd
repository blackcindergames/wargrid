extends RefCounted

const Iso = preload("res://scripts/presentation/isometric.gd")

# White over a dark under-stroke 2 px wider, told apart by shape (user, 2026-11-15 and 2026-11-19).
const UNDER := Color(14.0 / 255.0, 18.0 / 255.0, 22.0 / 255.0, 0.78)
const UNDER_EXTRA: float = 2.0
const UNIT_LINE: float = 1.25
const BUILDING_LINE: float = 1.5
# Selection brackets (user, 2026-12-05); share, minimum and closed limit are starting values for the captures.
const BRACKET_SHARE: float = 0.25
const BRACKET_MIN: float = 4.0
const BRACKET_CLOSED: float = 0.45
# Hover and drag preview: the selection mark at this opacity, white and under-stroke both (user, 2026-12-05).
const FAINT: float = 0.45
# The faint white alone, so it reads as white on sand, not grey (user, 2026-12-07, selection-brackets round).
const FAINT_WHITE: float = 0.6
# Reticle and dash sizes are agent proposals for the advisory round.
const RETICLE_RADIUS: float = 6.0
const RETICLE_TICK: float = 3.0
const RETICLE_LINE: float = 1.5
const RETICLE_LIFT: float = 8.0
const DASH: float = 6.0
const GAP: float = 4.0
const TARGET_LINE: float = 1.25
const TARGET_LIFT: float = 8.0
const ORDER_RING_FROM: float = 18.0
const ORDER_RING_TO: float = 4.0
const ORDER_RING_USEC: int = 400000
const ORDER_RING_LINE: float = 1.5
# Order chevrons (one page P35): starting values for the pair look.
const CHEVRON_FROM: float = 18.0
const CHEVRON_TO: float = 12.0
const CHEVRON_ARM: float = 3.0
const CHEVRON_PLUS: float = 2.0
const CHEVRON_CLOSE_USEC: int = 150000
const CHEVRON_HOLD_USEC: int = 250000
const CHEVRON_USEC: int = 400000
const ISO_ARMS: Array[Vector2] = [Vector2(1, 0.5), Vector2(1, -0.5), Vector2(-1, 0.5), Vector2(-1, -0.5)]
# Attack-move mark lab, debug builds only: A as built, B coral, C coral with a centre x, D1 doubled, D2 inward.
const ATTACK_MARKS: Array[String] = ["A", "B", "C", "D1", "D2"]
const COMBAT := Color("ed776b")
const DOUBLE_GAP: float = 3.0
const GHOST_LINE: float = 1.25
# The mark-colours round's fill under a building spot's coloured lines (user, 2026-12-06).
const PLACEMENT_TINT: float = 0.35
const CROSS_LINE: float = 1.5
const CROSS_FROM: float = 0.22
const CROSS_TO: float = 0.78
const RALLY_LINE: float = 1.25
const POLE: float = 24.0
const POLE_LINE: float = 1.5
const FLAG := Vector2(10, 9)
const FLAG_EDGE: float = 1.5
const FOOT := Vector2(4, 2)
const FOOT_LINE: float = 1.0
const RING_STEPS: int = 24
# A defence ring spans hundreds of pixels; 24 steps would show its facets.
const RANGE_RING_STEPS: int = 72

var _strokes := {}
var _faint := {}
var _fills: Array[PackedVector2Array] = []
var _tints: Array = []

func add(segments: PackedVector2Array, width: float, colour: Color = Color.WHITE) -> void:
	if not _strokes.has(colour): _strokes[colour] = {}
	_append(_strokes[colour], segments, width)

func add_faint(segments: PackedVector2Array, width: float) -> void:
	_append(_faint, segments, width)

static func _append(strokes: Dictionary, segments: PackedVector2Array, width: float) -> void:
	if segments.is_empty(): return
	var held: PackedVector2Array = strokes.get(width, PackedVector2Array())
	held.append_array(segments)
	strokes[width] = held

func fill(polygon: PackedVector2Array) -> void:
	_fills.append(polygon)

# A see-through fill with no dark edge; the lines drawn over it carry one.
func tint(polygon: PackedVector2Array, colour: Color) -> void:
	_tints.append([polygon, colour])

func stroke(width: float, colour: Color = Color.WHITE) -> PackedVector2Array:
	return _strokes.get(colour, {}).get(width, PackedVector2Array())

func faint(width: float) -> PackedVector2Array:
	return _faint.get(width, PackedVector2Array())

func fills() -> Array[PackedVector2Array]:
	return _fills

func clear() -> void:
	_strokes.clear()
	_faint.clear()
	_fills.clear()
	_tints.clear()

func draw(canvas: CanvasItem, zoom: float) -> void:
	for line: Array in passes(zoom):
		if line[2] == 0.0: canvas.draw_colored_polygon(line[0], line[1])
		else: canvas.draw_multiline(line[0], line[1], line[2], true)
	clear()

# [points, colour, world width] in draw order, width 0 for a filled polygon. Every under-stroke comes before any line,
# so one mark's dark edge never cuts another's line.
func passes(zoom: float) -> Array:
	var lines: Array = []
	for tinted: Array in _tints: lines.append([tinted[0], tinted[1], 0.0])
	for colour: Color in _strokes:
		for width: float in _strokes[colour]: lines.append([_strokes[colour][width], Color(UNDER, UNDER.a * colour.a), (width + UNDER_EXTRA) / zoom])
	for width: float in _faint: lines.append([_faint[width], Color(UNDER, UNDER.a * FAINT), (width + UNDER_EXTRA) / zoom])
	for polygon in _fills: lines.append([outline(polygon), UNDER, FLAG_EDGE / zoom])
	for polygon in _fills: lines.append([polygon, Color.WHITE, 0.0])
	for width: float in _faint: lines.append([_faint[width], Color(1, 1, 1, FAINT_WHITE), width / zoom])
	for colour: Color in _strokes:
		for width: float in _strokes[colour]: lines.append([_strokes[colour][width], colour, width / zoom])
	return lines

static func outline(polygon: PackedVector2Array) -> PackedVector2Array:
	var segments := PackedVector2Array()
	for i in polygon.size(): segments.append_array([polygon[i], polygon[(i + 1) % polygon.size()]])
	return segments

static func corner_ticks(polygon: PackedVector2Array, share: float) -> PackedVector2Array:
	var ticks := PackedVector2Array()
	var count: int = polygon.size()
	for i in count:
		var corner: Vector2 = polygon[i]
		ticks.append_array([corner.lerp(polygon[(i + count - 1) % count], share), corner, corner, corner.lerp(polygon[(i + 1) % count], share)])
	return ticks

# A shape too small for a BRACKET_MIN screen-px tick within BRACKET_CLOSED of its shortest edge stays closed.
static func brackets(polygon: PackedVector2Array, zoom: float) -> PackedVector2Array:
	if polygon.is_empty(): return polygon
	var edge: float = INF
	for i in polygon.size(): edge = minf(edge, polygon[i].distance_to(polygon[(i + 1) % polygon.size()]))
	var share: float = maxf(BRACKET_SHARE, BRACKET_MIN / zoom / edge)
	return outline(polygon) if share > BRACKET_CLOSED else corner_ticks(polygon, share)

# Godot's dashed line has equal dash and gap, so the 6/4 segments are cut here, in screen px.
static func dashed(from: Vector2, to: Vector2, zoom: float) -> PackedVector2Array:
	var segments := PackedVector2Array()
	var length: float = from.distance_to(to)
	if length == 0.0: return segments
	var step: Vector2 = (to - from) / length
	var at: float = 0.0
	while at < length:
		segments.append_array([from + step * at, from + step * minf(at + DASH / zoom, length)])
		at += (DASH + GAP) / zoom
	return segments

static func dashed_outline(polygon: PackedVector2Array, zoom: float) -> PackedVector2Array:
	var segments := PackedVector2Array()
	for i in polygon.size(): segments.append_array(dashed(polygon[i], polygon[(i + 1) % polygon.size()], zoom))
	return segments

static func ellipse(centre: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in RING_STEPS: points.append(centre + Vector2(cos(TAU * i / RING_STEPS) * radii.x, sin(TAU * i / RING_STEPS) * radii.y))
	return outline(points)

static func world_ring(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in RANGE_RING_STEPS: points.append(Iso.world_to_plane(centre + Vector2.from_angle(TAU * i / RANGE_RING_STEPS) * radius))
	return outline(points)

static func reticle(centre: Vector2) -> PackedVector2Array:
	var segments: PackedVector2Array = ellipse(centre, Vector2.ONE * RETICLE_RADIUS)
	for direction: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		segments.append_array([centre + direction * RETICLE_RADIUS, centre + direction * (RETICLE_RADIUS - RETICLE_TICK)])
	return segments

static func cell_cross(cell: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Iso.world_to_plane(cell + Vector2(0.5, CROSS_FROM)), Iso.world_to_plane(cell + Vector2(0.5, CROSS_TO)),
		Iso.world_to_plane(cell + Vector2(CROSS_FROM, 0.5)), Iso.world_to_plane(cell + Vector2(CROSS_TO, 0.5))])

# Ground-plane radius of the closing order ring, -1 once it has closed.
static func order_ring_radius(age_usec: int) -> float:
	if age_usec < 0 or age_usec >= ORDER_RING_USEC: return -1.0
	return lerpf(ORDER_RING_FROM, ORDER_RING_TO, float(age_usec) / ORDER_RING_USEC)

# Four chevrons, apex outward at the tips of the 2:1 ellipse with arms along the ground grid, and a small centre +.
static func chevrons(centre: Vector2, radius: float) -> PackedVector2Array:
	var segments: PackedVector2Array = _chevron_tips(centre, radius)
	segments.append_array([centre - Vector2(CHEVRON_PLUS, 0), centre + Vector2(CHEVRON_PLUS, 0), centre - Vector2(0, CHEVRON_PLUS), centre + Vector2(0, CHEVRON_PLUS)])
	return segments

# Apex at `radius` on the 2:1 ellipse; arms toward the centre point the chevron outward, away from it inward.
static func _chevron_tips(centre: Vector2, radius: float, outward: bool = true) -> PackedVector2Array:
	var segments := PackedVector2Array()
	for tip: Vector2 in [Vector2(-radius, 0), Vector2(radius, 0), Vector2(0, -radius / 2.0), Vector2(0, radius / 2.0)]:
		for arm: Vector2 in ISO_ARMS:
			if (arm.dot(tip) < 0.0) == outward: segments.append_array([centre + tip, centre + tip + arm * CHEVRON_ARM])
	return segments

static func attack_chevrons(centre: Vector2, radius: float, variant: String) -> PackedVector2Array:
	match variant:
		"C":
			var segments: PackedVector2Array = _chevron_tips(centre, radius)
			segments.append_array([centre - ISO_ARMS[0] * CHEVRON_PLUS, centre + ISO_ARMS[0] * CHEVRON_PLUS, centre - ISO_ARMS[1] * CHEVRON_PLUS, centre + ISO_ARMS[1] * CHEVRON_PLUS])
			return segments
		"D1": return _chevron_tips(centre, radius) + _chevron_tips(centre, radius + DOUBLE_GAP)
		"D2": return _chevron_tips(centre, radius, false)
	return chevrons(centre, radius)

static func attack_colour(variant: String) -> Color:
	return COMBAT if variant in ["B", "C"] else Color.WHITE

static func chevron_radius(age_usec: int) -> float:
	return lerpf(CHEVRON_FROM, CHEVRON_TO, minf(float(age_usec) / CHEVRON_CLOSE_USEC, 1.0))

static func chevron_alpha(age_usec: int) -> float:
	return clampf(float(CHEVRON_USEC - age_usec) / (CHEVRON_USEC - CHEVRON_HOLD_USEC), 0.0, 1.0)

static func flag(foot: Vector2) -> PackedVector2Array:
	var top: Vector2 = foot + Vector2(0, -POLE)
	return PackedVector2Array([top, top + Vector2(FLAG.x, 0), top + FLAG, top + Vector2(0, FLAG.y)])

func add_rally(door: Vector2, foot: Vector2) -> void:
	add(PackedVector2Array([door, foot]), RALLY_LINE)
	add(PackedVector2Array([foot, foot + Vector2(0, -POLE)]), POLE_LINE)
	add(ellipse(foot, FOOT), FOOT_LINE)
	fill(flag(foot))
