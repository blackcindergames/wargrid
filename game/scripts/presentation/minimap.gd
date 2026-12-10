extends Control

signal camera_requested(world: Vector2, glide: bool)

const Palette = preload("res://scripts/presentation/palette.gd")
const FogLayer = preload("res://scripts/presentation/fog_layer.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Cues = preload("res://scripts/presentation/sound_cues.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const MapProjection = preload("res://scripts/presentation/map_projection.gd")
const PLANE_TO_WORLD := Transform2D(Vector2(1.0 / 64.0, -1.0 / 64.0), Vector2(1.0 / 32.0, 1.0 / 32.0), Vector2.ZERO)

const SLOT: float = 168.0
const PAD: float = 8.0
const GROUND := Color("2f352e")
const CLIFF := Color("1f231e")
const OFFLINE_FILL := Color("0c141a")
# Seen against fogged grey ground dE 13.1, where 0.8 gave 7.3; still lighter than the world's 0.55 (p33-jobs, user, 2026-12-07).
const FOG_BRIGHTNESS: float = 0.65
# hud-v5-layout `ally`; the theme has no token for it yet.
const ALLY_FLASH := Color("69ceaa")
const OFFLINE: String = "RADAR OFFLINE"
const LOW_POWER: String = "Low power"
const HQ_LOST: String = "Headquarters lost"
const INFANTRY_SIZE: float = 3.0
const VEHICLE_SIZE: float = 5.0
# Above the vehicle size: a 3x3 footprint spans under 5 px on every shipped map, so a base would read as a tank.
const BUILDING_FLOOR: float = 7.0
const BUILDING_CEILING: float = 12.0
# A diamond 1.4 times a square's side covers about the square's area.
const DIAMOND_WIDTH: float = 1.4
const SOURCE_SQUARE: float = 4.0
const SQUARE: int = 0
const DISC: int = 1
const DIAMOND: int = 2
const HOLLOW: int = 3
# P33 marker round (user, 2026-12-07): shape says the class, colour the owner; A is the build as played.
# Workshop sizes were for a 200 px minimap; kept as logical slot px, since 168/200 would round 3 and 4 alike.
const MARKER_SETS := {
	"A": {},
	"B": {"infantry": 2.0, "vehicle": 3.0, "heavy": 4.0},
	"B'": {"infantry": 2.0, "vehicle": 4.0, "heavy": 5.0},
	"C": {"infantry": 2.0, "vehicle": 2.0, "heavy": 2.0},
}
const FOOTPRINT_FLOOR: float = 4.0
const FOOTPRINT_CEILING: float = 7.0
const SUPPLY_WIDTH: float = 3.0
const SUPPLY := Color("d4c393")
const CAMERA := Color("e0e5e8")
# Minimap-only terrain (user, 2026-12-07): grey is ChatGPT's "B, neutral with blue water" as relayed; sand the workshop's B Tactical terrain.
const TERRAINS := {
	"today": {"ground": GROUND, "cliff": CLIFF, "water": Palette.WATER},
	"sand": {"ground": Color("827955"), "cliff": Color("5a5540"), "water": Color("264754")},
	"grey": {"ground": Color("50565c"), "cliff": Color("202327"), "water": Color("1a4560")},
}
const MIN_CONTRAST: float = 3.0
# Zero Hour Radar.cpp:1302-1303 (CnC_Generals_Zero_Hour @ 0a05454): one event per 250 units per 10 s; 25 units per cell.
const FLASH_TICKS: int = 300
const BUCKET_CELLS: int = 10
const FLASH_MSEC: int = 3000
# The flash ring's largest radius plus half its line, so a flash at a tip stays inside the slot.
const FLASH_REACH: float = 11.0
# Ticks between dot redraws: Zero Hour's 5 Hz at 30 ticks per second (W3DRadar.cpp:64, :1397 @ 0a05454).
const DOT_EVERY: int = 6
const OWN: int = 0
const ALLY: int = 1
const ENEMY: int = 2

var now_msec: Callable = Time.get_ticks_msec
var dot_draws: int = 0
var overlay_draws: int = 0
var drawn_ids := PackedInt32Array()
# Shape and width of every shape drawn, since headless draws leave no pixels to measure.
var drawn_shapes := PackedByteArray()
var drawn_widths := PackedFloat32Array()
var drawn_rects: Array[Rect2] = []
var drawn_colours := PackedColorArray()
var draw_order := PackedStringArray()
var reason: String = ""
var flashes: Array[Dictionary] = []
var projection: int = MapProjection.DEFAULT
var dressed: bool = MapProjection.DRESSED
# The p33-jobs picks (user, 2026-12-07); the other sets, grounds and styles stay as lab looks.
const DEFAULT_MARKERS: String = "C"
const DEFAULT_TERRAIN: String = "grey"
var marker_set: String = DEFAULT_MARKERS
var terrain: String = DEFAULT_TERRAIN
var keyline: bool = true
# How a building is drawn: its outline; a dark plate (dark building, mid ground, bright unit, also in greyscale);
# the plate under a dim outline, so it never passes for a cliff; or a mid-tone footprint as OpenRA and AoE4 draw.
const BUILDING_STYLES: Array[String] = ["hollow", "plate", "framed", "solid"]
var building_style: String = "plate"
# P33 attack step (user, 2026-12-07): 0 A.D.'s pinged entities blink white on top (MiniMapTexture.cpp:668-705 @ 547ecb8fbc, blinkduration 1 s).
const PING_HALF_BLINK: int = 500
var ping_marks: bool = true
var _blink_on: bool = false
var pinged: Dictionary = {}
var _cells: Array = []
var _map_size := Vector2i.ZERO
var _to_map := Transform2D.IDENTITY
var _ground: ImageTexture
var _fog: FogLayer
var _dots: Control
var _overlay: Control
var _offline: VBoxContainer
var _cause: Label
var _view: Dictionary = {}
var _seat: int = 1
var _bright: bool = false
var _dot_tick: int = -DOT_EVERY
var _shown_tick: int = -1
var _plane := Rect2()
var _camera := PackedVector2Array()
var _flashed: Dictionary = {}
var _dragging: bool = false
var _colours: Dictionary = {}
var _colour_key: Array = []
var _water: bool = false
static var _disc: ImageTexture

func _init() -> void:
	name = "Minimap"
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_top = -SLOT
	offset_right = SLOT
	custom_minimum_size = Vector2(SLOT, SLOT)
	_fog = FogLayer.new()
	_fog.show_behind_parent = false
	_fog.visible = false
	_fog.set_look(FOG_BRIGHTNESS, true)
	add_child(_fog)
	_dots = _layer("Dots", _draw_dots)
	_overlay = _layer("Overlay", _draw_overlay)
	_build_offline()

func _layer(layer_name: String, painter: Callable) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(PRESET_FULL_RECT)
	layer.draw.connect(painter)
	add_child(layer)
	return layer

func _build_offline() -> void:
	_offline = VBoxContainer.new()
	_offline.name = "Offline"
	_offline.mouse_filter = MOUSE_FILTER_IGNORE
	_offline.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, int(PAD))
	_offline.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Array in [["Title", &"HudLabel", OFFLINE, "muted"], ["Cause", &"HudRow", "", "warn"]]:
		var label := Label.new()
		label.name = part[0]
		label.theme_type_variation = part[1]
		label.text = part[2]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color", get_theme_color(part[3], &"Tokens"))
		_offline.add_child(label)
	_cause = _offline.get_node("Cause")
	_offline.visible = false
	add_child(_offline)

# cells: the map's rows as in the map file; empty draws every cell as open ground.
func set_map(cells_size: Vector2i, cells: Array = []) -> void:
	_map_size = cells_size
	_cells = cells
	_fit()
	_ground = ImageTexture.create_from_image(ground_image(cells_size, cells, TERRAINS[terrain]))
	_water = cells.any(func(row: String) -> bool: return row.contains("~"))
	queue_redraw()

func set_look(markers: String, ground: String, enemy_keyline: bool) -> void:
	marker_set = markers
	keyline = enemy_keyline
	if ground != terrain:
		terrain = ground
		if _map_size != Vector2i.ZERO: set_map(_map_size, _cells)
	queue_redraw()
	_dots.queue_redraw()
	_overlay.queue_redraw()

func set_projection(shape: int, dressed_map: bool) -> void:
	projection = shape
	dressed = dressed_map
	if _map_size != Vector2i.ZERO: _fit()
	queue_redraw()
	_dots.queue_redraw()

func _fit() -> void:
	_to_map = MapProjection.fit(Vector2(_map_size), map_area(), projection)
	# The fog layer draws in the world view's plane.
	_fog.transform = _to_map * PLANE_TO_WORLD
	if _plane.has_area(): show_camera(_plane)

static func ground_image(cells_size: Vector2i, cells: Array, look: Dictionary = TERRAINS.today) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(cells_size.x * cells_size.y * 3)
	for y in cells_size.y:
		for x in cells_size.x:
			var colour: Color = _cell_colour(cells, Vector2i(x, y), look)
			var at: int = (y * cells_size.x + x) * 3
			bytes[at] = colour.r8
			bytes[at + 1] = colour.g8
			bytes[at + 2] = colour.b8
	return Image.create_from_data(cells_size.x, cells_size.y, false, Image.FORMAT_RGB8, bytes)

static func _cell(cells: Array, at: Vector2i) -> String:
	var row: String = cells[at.y] if at.y >= 0 and at.y < cells.size() else ""
	return row[at.x] if at.x >= 0 and at.x < row.length() else "."

static func _cell_colour(cells: Array, at: Vector2i, look: Dictionary) -> Color:
	match _cell(cells, at):
		".": return look.ground
		"~": return look.water
	return look.cliff

func ground_texture() -> ImageTexture:
	return _ground

func map_point(world: Vector2) -> Vector2:
	return _to_map * world

# A click beside the map lands on its nearest edge.
func world_at(point: Vector2) -> Vector2:
	return (_to_map.affine_inverse() * point).clamp(Vector2.ZERO, Vector2(_map_size))

func map_area() -> Rect2:
	if dressed: return Rect2(0, 0, SLOT, SLOT)
	return Rect2(PAD, PAD, SLOT - 2.0 * PAD, SLOT - 2.0 * PAD)

# A mark moved in just enough that `reach` around it stays inside the slot, so marks at the tips never clip.
func keep_inside(at: Vector2, reach: float) -> Vector2:
	return at.clamp(Vector2.ONE * reach, Vector2.ONE * (SLOT - reach))

func dragging() -> bool:
	return _dragging

func drop() -> void:
	_dragging = false

func show_view(view: Dictionary, seat: int, bright: bool) -> void:
	_view = view
	_seat = seat
	_bright = bright
	var cells_size := Vector2i(view.map.size[0], view.map.size[1])
	if cells_size != _map_size: set_map(cells_size)
	_set_reason(offline_reason(view, seat))
	var fog: Variant = view.get("fog")
	_fog.set_mask(fog if fog is PackedByteArray else PackedByteArray(), _map_size)
	_fog.visible = reason.is_empty() and fog is PackedByteArray
	var tick: int = view.tick
	if _dots_due(tick):
		_dot_tick = tick
		_dots.queue_redraw()
		# White marks move with their dots.
		if not pinged.is_empty(): _overlay.queue_redraw()
	_shown_tick = tick

# Counted in ticks, not views, so a catch-up drain cannot stretch the lag; a tick shown again (a frozen screen) catches up once.
func _dots_due(tick: int) -> bool:
	return tick < _dot_tick or tick - _dot_tick >= DOT_EVERY or (tick == _shown_tick and tick != _dot_tick)

func _set_reason(cause: String) -> void:
	if cause == reason: return
	reason = cause
	_cause.text = cause
	_offline.visible = not cause.is_empty()
	_dots.visible = cause.is_empty()
	_overlay.visible = cause.is_empty()
	if not cause.is_empty():
		_dragging = false
		flashes.clear()
		pinged.clear()
	queue_redraw()

# A lost Headquarters wins over low power: power alone cannot bring the radar back. FRC has no power, so never low.
# A seat that is out while its team plays on watches through the team's radar; online setup has no Headquarters yet.
static func offline_reason(view: Dictionary, seat: int) -> String:
	if _status(view) == "setup" or is_out(view, seat): return ""
	if not has_headquarters(view, seat): return HQ_LOST
	for row: Dictionary in view.players:
		if row.id == seat and row.get("power_demand", 0) > row.get("power_supply", 0): return LOW_POWER
	return ""

static func has_headquarters(view: Dictionary, seat: int) -> bool:
	for row: Dictionary in view.buildings:
		if row.owner == seat and row.get("completed", true) and not row.has("rebuild") and not row.has("ghost") and Registry.kind(row.kind).get("slot", "") == "command_center": return true
	return false

static func is_out(view: Dictionary, seat: int) -> bool:
	if _status(view) != "ongoing": return false
	for row: Dictionary in view.players:
		if row.id == seat: return not row.get("alive", true)
	return false

static func _status(view: Dictionary) -> String:
	var match_state: Variant = view.get("match")
	return match_state.status if match_state is Dictionary else ""

static func fogged_ground() -> Color:
	return _fogged(GROUND)

static func _fogged(colour: Color) -> Color:
	return Color(colour.r * FOG_BRIGHTNESS, colour.g * FOG_BRIGHTNESS, colour.b * FOG_BRIGHTNESS)

static func side(owner_id: int, seat: int, teams: Dictionary) -> int:
	if owner_id == seat: return OWN
	var team: int = teams.get(seat, 0)
	return ALLY if team != 0 and teams.get(owner_id, -1) == team else ENEMY

static func teams_of(view: Dictionary) -> Dictionary:
	var teams: Dictionary = {}
	for row: Dictionary in view.players: teams[row.id] = row.team
	return teams

# The world's owner colour, lifted toward white in 5 % steps only until it reads at 3:1 on the ground, and on water where the map has some (hud-v5-layout "Owner colour").
static func legible(colour: Color, water: bool = false, look: Dictionary = TERRAINS.today) -> Color:
	var lifted: Color = colour
	var step: int = 0
	while _worst_contrast(lifted, water, look) < MIN_CONTRAST and step < 20:
		step += 1
		lifted = colour.lerp(Color.WHITE, step * 0.05)
	return lifted

# Fogged backgrounds are left out: fog only darkens, and a dot at 3:1 on a background is lighter than it.
static func _worst_contrast(colour: Color, water: bool, look: Dictionary) -> float:
	var worst: float = contrast(colour, look.ground)
	if water: worst = minf(worst, contrast(colour, look.water))
	return worst

static func contrast(a: Color, b: Color) -> float:
	var la: float = luminance(a)
	var lb: float = luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

static func luminance(c: Color) -> float:
	return 0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) + 0.0722 * _linear(c.b)

static func _linear(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)

func owner_colour(owner_id: int) -> Color:
	var key: Array = [_bright, Palette.colour_version, _water, terrain]
	if key != _colour_key:
		_colour_key = key
		_colours = {}
	if not _colours.has(owner_id): _colours[owner_id] = legible(Palette.owner_colors(owner_id, _bright)[0], _water, TERRAINS[terrain])
	return _colours[owner_id]

# The screen area above the dock, in the world view's plane.
func show_camera(plane: Rect2) -> void:
	_plane = plane
	var shown: PackedVector2Array = (_to_map * PLANE_TO_WORLD) * MapProjection.corners(plane)
	if shown == _camera: return
	_camera = shown
	_overlay.queue_redraw()

# Clockwise from the screen's top left; a turned box under C.
func camera_corners() -> PackedVector2Array:
	return _camera

func camera_rect() -> Rect2:
	if _camera.is_empty(): return Rect2()
	var shown := Rect2(_camera[0], Vector2.ZERO)
	for at: Vector2 in _camera: shown = shown.expand(at)
	return shown

func reset() -> void:
	flashes.clear()
	pinged.clear()
	_flashed = {}
	_dragging = false
	_dot_tick = -DOT_EVERY
	_shown_tick = -1
	_overlay.queue_redraw()

# Own and allied victims off screen, one flash per bucket per FLASH_TICKS; an ally's own fire never flashes.
func collect(events: Array[Dictionary], view: Dictionary, seat: int) -> void:
	if events.is_empty() or not reason.is_empty(): return
	var teams: Dictionary = teams_of(view)
	for event: Dictionary in events:
		if event.type == "shot": _hit(event.target_id, event.get("target_building", {}), event, view, seat, teams)
		elif event.type == "impact":
			for victim: Dictionary in event.victims: _hit(victim.id, victim.get("building", {}), event, view, seat, teams)

# A travelling shot flashes at its `impact`, as the sound director's base alert does (sound_director.gd _shot).
func _hit(id: int, building: Dictionary, event: Dictionary, view: Dictionary, seat: int, teams: Dictionary) -> void:
	var victim: Array = _locate(id, building, view)
	if victim.is_empty() or side(victim[0], seat, teams) == ENEMY: return
	var at: Vector2 = victim[1]
	if _plane.has_point(Iso.world_to_plane(at)): return
	var bucket := Vector2i((at / BUCKET_CELLS).floor())
	var key: int = (bucket.x << 16) | (bucket.y & 0xffff)
	var held: bool = event.tick - _flashed.get(key, -FLASH_TICKS) < FLASH_TICKS
	if held and not ping_marks: return
	var shooter: Array = _locate(event.attacker_id, {}, view)
	if event.type == "shot" and Cues.travels("" if shooter.is_empty() else Cues.weapon_id(shooter[2], shooter[3]), event): return
	if not shooter.is_empty() and side(shooter[0], seat, teams) != ENEMY: return
	if ping_marks:
		pinged[id] = now_msec.call()
		_overlay.queue_redraw()
	if held: return
	_flashed[key] = event.tick
	flashes.append({"at": at, "ally": victim[0] != seat, "born": now_msec.call()})
	_overlay.queue_redraw()

# The view is published after the step, so a unit the step killed is only in the one shown before.
func _locate(id: int, building: Dictionary, view: Dictionary) -> Array:
	var found: Array = _find(id, building, view)
	if found.is_empty() and not _view.is_empty() and not is_same(_view, view): found = _find(id, building, _view)
	return found

# [owner, position, kind, tier] of a unit or building in the view, empty when the view does not hold it.
static func _find(id: int, building: Dictionary, view: Dictionary) -> Array:
	if not building.is_empty(): return [building.owner, row_centre(building), building.kind, 0]
	var units: RefCounted = view.units
	var i: int = units.index_of(id)
	if i != -1: return [units.owner[i], Vector2(units.x[i], units.y[i]), units.kinds[units.kind[i]], units.tier[i]]
	for row: Dictionary in view.buildings:
		if row.id == id: return [row.owner, row_centre(row), row.kind, 0]
	return []

static func row_centre(row: Dictionary) -> Vector2:
	return Vector2(row.origin[0], row.origin[1]) + Vector2(Registry.kind(row.kind).get("footprint", Vector2i.ONE)) / 2.0

func _process(_delta: float) -> void:
	if flashes.is_empty() and pinged.is_empty(): return
	var now: int = now_msec.call()
	var changed: bool = not flashes.is_empty()
	flashes = flashes.filter(func(flash: Dictionary) -> bool: return now - flash.born < FLASH_MSEC)
	for id: int in pinged.keys():
		if now - pinged[id] >= FLASH_MSEC:
			pinged.erase(id)
			changed = true
	var blink_on: bool = posmod(now, 2 * PING_HALF_BLINK) < PING_HALF_BLINK
	if changed or blink_on != _blink_on: _overlay.queue_redraw()
	_blink_on = blink_on

func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null:
		accept_event()
		if press.button_index != MOUSE_BUTTON_LEFT: return
		_dragging = press.pressed and reason.is_empty()
		if _dragging: camera_requested.emit(world_at(press.position), true)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging: camera_requested.emit(world_at(motion.position), false)

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var line: Color = get_theme_color("line", &"Tokens")
	draw_rect(area, Palette.CANVAS if dressed else get_theme_color("bg", &"Tokens"))
	draw_order.clear()
	# The plain rects first, so they share one batch before the ground's texture; the borders go over the offline fill.
	if not reason.is_empty():
		draw_rect(map_area(), OFFLINE_FILL)
		draw_order.append("offline")
	draw_rect(Rect2(0, 0, area.size.x, 1), line)
	draw_rect(Rect2(area.size.x - 1, 0, 1, area.size.y), line)
	draw_order.append("borders")
	if reason.is_empty() and _ground != null:
		draw_set_transform_matrix(_to_map)
		draw_texture_rect(_ground, Rect2(Vector2.ZERO, Vector2(_map_size)), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if dressed:
			var frame: PackedVector2Array = _to_map * MapProjection.corners(Rect2(Vector2.ZERO, Vector2(_map_size)))
			frame.append(frame[0])
			draw_polyline(frame, line, 1.0, true)

# Ground, supply, remembered buildings, then ally, own and enemy on top; buildings under units.
func _draw_dots() -> void:
	dot_draws += 1
	drawn_ids.clear()
	drawn_shapes.clear()
	drawn_widths.clear()
	drawn_rects.clear()
	drawn_colours.clear()
	if _view.is_empty(): return
	if marker_set != "A":
		_draw_classes()
		return
	var teams: Dictionary = teams_of(_view)
	var muted: Color = get_theme_color("muted", &"Tokens")
	var cell: float = cell_pixels()
	for source: Dictionary in _view.get("sources", []):
		_square(map_point(_source_centre(source)), SOURCE_SQUARE, muted)
	var sides: Array = [[], [], []]
	for row: Dictionary in _view.buildings:
		if row.has("ghost"): _remembered(row, cell)
		else: sides[side(row.owner, _seat, teams)].append(row)
	var units: RefCounted = _view.units
	var unit_sizes := PackedFloat32Array()
	for kind: String in units.kinds: unit_sizes.append(unit_size(kind))
	var by_side: Array = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i: int in units.size():
		if units.container[i] == -1: by_side[side(units.owner[i], _seat, teams)].append(i)
	for who: int in [ALLY, OWN, ENEMY]:
		for row: Dictionary in sides[who]:
			drawn_ids.append(row.id)
			_mark(who, map_point(row_centre(row)), owner_colour(row.owner), building_size(row.kind, cell))
		for i: int in by_side[who]:
			drawn_ids.append(units.id[i])
			_mark(who, map_point(Vector2(units.x[i], units.y[i])), owner_colour(units.owner[i]), unit_sizes[units.kind[i]])

# Shape says the class, colour the owner: supply, remembered, then ally, own and enemy; buildings under units, dots over squares.
func _draw_classes() -> void:
	var teams: Dictionary = teams_of(_view)
	var cell: float = cell_pixels()
	for source: Dictionary in _view.get("sources", []):
		_diamond(map_point(_source_centre(source)), SUPPLY_WIDTH, SUPPLY)
	var sides: Array = [[], [], []]
	for row: Dictionary in _view.buildings:
		if not row.has("ghost"):
			sides[side(row.owner, _seat, teams)].append(row)
			continue
		drawn_ids.append(row.id)
		_hollow(map_point(row_centre(row)), footprint_size(row.kind, cell), owner_colour(row.owner).lerp(TERRAINS[terrain].ground, 0.4))
	var units: RefCounted = _view.units
	var classes := PackedStringArray()
	for kind: String in units.kinds: classes.append(mark_class(kind))
	var by_side: Array = [[PackedInt32Array(), PackedInt32Array()], [PackedInt32Array(), PackedInt32Array()], [PackedInt32Array(), PackedInt32Array()]]
	for i: int in units.size():
		if units.container[i] == -1: by_side[side(units.owner[i], _seat, teams)][int(_is_dot(classes[units.kind[i]]))].append(i)
	# Buildings of every side under every unit, so infantry beside any base stay visible.
	for who: int in [ALLY, OWN, ENEMY]:
		# Every keyline before any fill, so a neighbour's keyline never covers a mark: a group keeps one dark rim.
		if keyline and who == ENEMY: _draw_buildings(sides[who], cell, true)
		_draw_buildings(sides[who], cell, false)
	for who: int in [ALLY, OWN, ENEMY]:
		if keyline and who == ENEMY: _draw_units(by_side[who], classes, true)
		_draw_units(by_side[who], classes, false)

func _draw_buildings(rows: Array, cell: float, keyline_pass: bool) -> void:
	for row: Dictionary in rows:
		var width: float = footprint_size(row.kind, cell)
		# Clamped for the rim's size in both passes, so at the slot edge the rim stays around its fill.
		var at: Vector2 = keep_inside(map_point(row_centre(row)), width / 2.0 + 1.0)
		if keyline_pass:
			_hollow(at, width + 2.0, Palette.CANVAS)
			continue
		drawn_ids.append(row.id)
		var colour: Color = owner_colour(row.owner)
		match building_style:
			"plate", "framed": _square(at, width, colour.lerp(Palette.CANVAS, 0.7))
			"solid": _square(at, width, colour.lerp(TERRAINS[terrain].ground, 0.4))
		match building_style:
			"hollow": _hollow(at, width, colour)
			"framed": _hollow(at, width, colour.lerp(TERRAINS[terrain].ground, 0.5))

func _draw_units(groups: Array, classes: PackedStringArray, keyline_pass: bool) -> void:
	var units: RefCounted = _view.units
	for group: PackedInt32Array in groups:
		for i: int in group:
			if not keyline_pass: drawn_ids.append(units.id[i])
			var mark: String = classes[units.kind[i]]
			var at: Vector2 = keep_inside(map_point(Vector2(units.x[i], units.y[i])), MARKER_SETS[marker_set][mark] / 2.0 + 1.0)
			_class_mark(at, mark, Palette.CANVAS if keyline_pass else owner_colour(units.owner[i]), 2.0 if keyline_pass else 0.0)

func _is_dot(mark: String) -> bool:
	return mark == "infantry" or marker_set == "C"

func _class_mark(at: Vector2, mark: String, colour: Color, grow: float) -> void:
	var width: float = MARKER_SETS[marker_set][mark] + grow
	if _is_dot(mark): _disc_at(at, width / 2.0, colour)
	else: _square(at, width, colour)

# The tank and heavy tank of each faction are heavy; `air`, the Supply Helicopter, is a vehicle.
static func mark_class(kind: String) -> String:
	if Registry.kind(kind).get("class", "") == "infantry": return "infantry"
	return "heavy" if kind.ends_with("_tank") else "vehicle"

func footprint_size(kind: String, cell: float) -> float:
	var footprint := Vector2(Registry.kind(kind).get("footprint", Vector2i.ONE))
	return clampf(maxf(footprint.x, footprint.y) * cell, FOOTPRINT_FLOOR, FOOTPRINT_CEILING)

static func _source_centre(source: Dictionary) -> Vector2:
	var footprint: Vector2 = Vector2(source.footprint[0], source.footprint[1]) if source.has("footprint") else Vector2(Registry.SOURCE_FOOTPRINT)
	return Vector2(source.origin[0], source.origin[1]) + footprint / 2.0

func _remembered(row: Dictionary, cell: float) -> void:
	drawn_ids.append(row.id)
	var width: float = building_size(row.kind, cell) * DIAMOND_WIDTH
	var at: Vector2 = keep_inside(map_point(row_centre(row)), width / 2.0)
	var colours: Array[Color] = remembered_colours(owner_colour(row.owner))
	_diamond(at, width, colours[0])
	_diamond(at, width - 4.0, colours[1])

static func remembered_colours(colour: Color) -> Array[Color]:
	return [colour.lerp(GROUND, 0.4), fogged_ground()]

# `air`, the Supply Helicopter, reads as a vehicle.
static func unit_size(kind: String) -> float:
	return INFANTRY_SIZE if Registry.kind(kind).get("class", "") == "infantry" else VEHICLE_SIZE

func building_size(kind: String, cell: float) -> float:
	var footprint := Vector2(Registry.kind(kind).get("footprint", Vector2i.ONE))
	return clampf(maxf(footprint.x, footprint.y) * cell, BUILDING_FLOOR, BUILDING_CEILING)

# The side of a square with one cell's area on the minimap, so every projection scales buildings alike.
func cell_pixels() -> float:
	return sqrt(absf(_to_map.determinant()))

func _mark(who: int, at: Vector2, colour: Color, size_px: float) -> void:
	match who:
		OWN: _square(at, size_px, colour)
		ALLY: _disc_at(at, size_px / 2.0, colour)
		_: _diamond(at, size_px * DIAMOND_WIDTH, colour)

# The square a mark of `side_px` centred on `point` covers, kept inside the slot.
func marker_box(point: Vector2, side_px: float) -> Rect2:
	var at: Vector2 = keep_inside(point, side_px / 2.0) - Vector2.ONE * side_px / 2.0
	return Rect2(at, Vector2.ONE * side_px)

func _record(shape: int, box: Rect2, colour: Color) -> void:
	drawn_shapes.append(shape)
	drawn_widths.append(box.size.x)
	drawn_rects.append(box)
	drawn_colours.append(colour)

func _square(point: Vector2, side_px: float, colour: Color) -> void:
	var box: Rect2 = marker_box(point, side_px)
	_record(SQUARE, box, colour)
	_dots.draw_rect(box, colour)

# Four one-pixel sides, plain rects like the squares so they share a batch.
func _hollow(point: Vector2, side_px: float, colour: Color) -> void:
	var box: Rect2 = marker_box(point, side_px)
	_record(HOLLOW, box, colour)
	var at: Vector2 = box.position
	for edge: Rect2 in [Rect2(at, Vector2(side_px, 1)), Rect2(at.x, at.y + side_px - 1, side_px, 1), Rect2(at.x, at.y + 1, 1, side_px - 2), Rect2(at.x + side_px - 1, at.y + 1, 1, side_px - 2)]:
		_dots.draw_rect(edge, colour)

func _diamond(point: Vector2, width: float, colour: Color) -> void:
	var box: Rect2 = marker_box(point, width)
	_record(DIAMOND, box, colour)
	var half: float = width / 2.0
	var at: Vector2 = box.get_center()
	_dots.draw_primitive(PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0)]), PackedColorArray([colour, colour, colour, colour]), PackedVector2Array())

# A textured rect, so every disc joins one batch, where a circle polygon would cost a draw call each.
func _disc_at(point: Vector2, radius: float, colour: Color) -> void:
	var box: Rect2 = marker_box(point, radius * 2.0)
	_record(DISC, box, colour)
	_dots.draw_texture_rect(disc_texture(), box, false, colour)

static func disc_texture() -> ImageTexture:
	if _disc != null: return _disc
	var side_px: int = 32
	var image := Image.create(side_px, side_px, false, Image.FORMAT_RGBA8)
	var centre := Vector2.ONE * side_px / 2.0
	for y in side_px:
		for x in side_px:
			var alpha: float = clampf(side_px / 2.0 - Vector2(x + 0.5, y + 0.5).distance_to(centre), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	_disc = ImageTexture.create_from_image(image)
	return _disc

func _draw_overlay() -> void:
	overlay_draws += 1
	var area: Rect2 = map_area()
	if projection == MapProjection.C: _draw_turned_camera(area)
	else:
		var shown: Rect2 = camera_rect().intersection(area)
		# One screen pixel at any HUD scale: a negative width draws a thin line.
		if shown.has_area() and marker_set != "A": _overlay.draw_rect(shown, CAMERA, false, -1.0)
		elif shown.has_area():
			for edge: Rect2 in [Rect2(shown.position, Vector2(shown.size.x, 1)), Rect2(shown.position.x, shown.end.y - 1, shown.size.x, 1), Rect2(shown.position, Vector2(1, shown.size.y)), Rect2(shown.end.x - 1, shown.position.y, 1, shown.size.y)]:
				_overlay.draw_rect(edge, Color.WHITE)
	var now: int = now_msec.call()
	if ping_marks:
		for box: Rect2 in ping_rects(now): _overlay.draw_rect(box, Color.WHITE)
	for flash: Dictionary in flashes:
		var age: float = float(now - flash.born) / FLASH_MSEC
		var radius: float = 4.0 + 6.0 * (1.0 - fmod(age * 3.0, 1.0))
		_overlay.draw_arc(keep_inside(map_point(flash.at), FLASH_REACH), radius, 0.0, TAU, 24, ALLY_FLASH if flash.ally else get_theme_color("amber", &"Tokens"), 2.0)

# Each attacked unit or building still in the view, in its mark's size, during the on half of one shared blink, so a new hit never restarts it.
func ping_rects(now: int) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _view.is_empty() or posmod(now, 2 * PING_HALF_BLINK) >= PING_HALF_BLINK: return rects
	for id: int in pinged:
		var found: Array = _find(id, {}, _view)
		if found.is_empty(): continue
		var index: int = _view.units.index_of(id)
		if index != -1 and _view.units.container[index] != -1: continue
		var unit: bool = index != -1
		var width: float = MARKER_SETS[marker_set].get(mark_class(found[2]), unit_size(found[2])) if unit else footprint_size(found[2], cell_pixels())
		rects.append(marker_box(map_point(found[1]), width))
	return rects

func _draw_turned_camera(area: Rect2) -> void:
	if _camera.is_empty(): return
	for shown: PackedVector2Array in Geometry2D.intersect_polygons(_camera, MapProjection.corners(area)):
		shown.append(shown[0])
		_overlay.draw_polyline(shown, Color.WHITE, 1.0, true)
