extends Node2D

const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Combat = preload("res://scripts/simulation/combat.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Profiler = preload("res://scripts/debug/profiler.gd")
const LABEL_WIDTH: float = 160.0
const MAP_LABEL_SIZE: int = 12
const Terrain = preload("res://scripts/presentation/terrain_view.gd")
const StructureLayer = preload("res://scripts/presentation/structure_layer.gd")
const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const BodyLayer = preload("res://scripts/presentation/body_layer.gd")
const GraphicsSettings = preload("res://scripts/presentation/graphics_settings.gd")
const Director = preload("res://scripts/presentation/visual_director.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const FogLayer = preload("res://scripts/presentation/fog_layer.gd")
const MapMarks = preload("res://scripts/presentation/map_marks.gd")
var _preview_cells: Array[Vector2i] = []
var _preview_valid: bool = false
var _preview_crossed: Array[Vector2i] = []
var _preview_bands: Array[Rect2i] = []
var _preview_ring: Dictionary = {}
var _state: Dictionary = {}
var _rows: ViewRows = ViewRows.from_units([])
var _order := PackedInt32Array()
var _unit_items: Array[Dictionary] = []
var _structure_items: Array[Dictionary] = []
var _last_points: Dictionary = {}
var _selection := {}
var _inspected_id: int = -1
var local_player: int = 1
var view_player: int = 1
var _hints: Array[Dictionary] = []
var _hovered_id: int = -1
var _biome: int = Palette.DEFAULT_BIOME
var _terrain: Node2D = Terrain.new()
var water: Array = Terrain.NO_WATER
var _structures: Node2D = StructureLayer.new()
var _bodies: Node2D = BodyLayer.new()
var fog := FogLayer.new()
var _batch := WorldBatch.new()
var _structure_key: Array = []
var _visuals: Director
var _visual_tick: int = -1
var _waiting: Dictionary = {}
var _canvas: CanvasItem
var draw_usec: int = 0
var _arrival: Dictionary = {}
var _arrival_layer := Node2D.new()
var drawn_selection_lines: int = -1
var _items: Array[Dictionary] = []
var time_draws: bool = false
var _quality: int = GraphicsSettings.HIGH
var _zoom: float = 1.0
var _bright: bool = false
var _smooth: bool = true
var _show_destinations: bool = false
var batch_builds: int = 0
var _tick_usec: int = 0
var _alpha: float = 1.0
var _fresh: bool = false
var _blend_tick: int = -1
var _pose := {}
var _prev_pose := {}
var _moves: Array = []
var _drawn := {}
var _shots := {}
var _shot_moves: Array = []
var _ink := MapMarks.new()
var _ground_ink := MapMarks.new()
var _ground_marks := PackedVector2Array()
var drawn_ground_marks := PackedVector2Array()
var _ground_hover := PackedVector2Array()
var drawn_ground_hover := PackedVector2Array()
var _destinations := PackedVector2Array()
# The cells the last order click sends units away from: stale until its order runs a few ticks later.
var _replaced := {}
var _quiet := PackedVector2Array()
var drawn_destination_marks := PackedVector2Array()
# Captures and tests draw an exact mark age; -1 is wall time.
var mark_clock_usec: int = -1
var _drag_preview: Array[int] = []
var _ghost := CanvasGroup.new()
var _ghost_layer := Node2D.new()
var _ghost_batch := WorldBatch.new()
var _placement_kind: String = ""
var _placement_rect := Rect2i()
var _placement_key: Array = []
var ghost_builds: int = 0
const GHOST_OPACITY: float = 0.55
const WIDE_PICK_WIDTH: float = 36.0
const MUZZLE_LIFT: float = 20.0
const HEALTH_BAR := Vector2(24, 3)
# Above every vehicle's radius but the Twin-Gun's, which gets a diamond as wide as its body.
const WIDE_RADIUS: float = 0.85
const SELECT_COLOR := Color("8cff87")
# Arrival ring, picked in the queue follow-up round (user, 2026-11-23); the dark under-stroke is art direction §11's.
const ARRIVAL_HOME := Color("9cbcff")
const ARRIVAL_ATTACK := Color("f5b94a")
const ARRIVAL_UNDER := Color("0b1016")
const ARRIVAL_USEC: int = 600000
const ARRIVAL_GROWTH: float = 1.7

func _init() -> void:
	_terrain.name = "Terrain"
	_terrain.show_behind_parent = true
	add_child(_terrain)
	_structures.name = "Structures"
	_structures.show_behind_parent = true
	add_child(_structures)
	# Over the ground and footprints only: bodies are dimmed one by one (ghosts, piles in fog), so no roof is cut by a cell edge.
	add_child(fog)
	# A ground mark: over the footprints, under buildings and units (the round's picture, user 2026-11-23).
	_arrival_layer.name = "Arrival"
	_arrival_layer.show_behind_parent = true
	_arrival_layer.draw.connect(_draw_arrival)
	_arrival_layer.draw.connect(_draw_ground_marks)
	add_child(_arrival_layer)
	_bodies.name = "Bodies"
	_bodies.show_behind_parent = true
	add_child(_bodies)
	# One group faded as a whole, so the body's own faces do not show through each other (one page P40).
	_ghost.name = "PlacementGhost"
	_ghost.show_behind_parent = true
	_ghost.self_modulate.a = GHOST_OPACITY
	_ghost.visible = false
	_ghost_layer.draw.connect(_draw_placement_body)
	_ghost.add_child(_ghost_layer)
	add_child(_ghost)
	_canvas = self

static func owner_color(owner_id: int, bright: bool = false) -> Color:
	return Palette.owner_colors(owner_id, bright)[0]

func _tint(owner_id: int) -> Color:
	return owner_color(owner_id, _bright)

# A ghost's health is last seen, not live, so its bar takes the HUD's muted grey.
static func bar_color(object: Dictionary, fraction: float) -> Color:
	return ThemeDB.get_project_theme().get_color("muted", &"Tokens") if object.get("ghost", false) else health_color(fraction)

static func health_color(fraction: float) -> Color:
	var f: float = clampf(fraction, 0.0, 1.0)
	if f >= 1.0: return Palette.HEALTH_GREEN
	if f < 0.5: return Palette.HEALTH_RED.lerp(Palette.HEALTH_YELLOW, f * 2.0)
	return Palette.HEALTH_YELLOW.lerp(Palette.HEALTH_GREEN, (f - 0.5) * 2.0)

# "Damaged or hovered" (user, 2026-11-18): a selected healthy unit shows no bar.
static func shows_health(hp: int, max_hp: int, hovered: bool) -> bool:
	return hovered or hp < max_hp

func set_quality(quality: int) -> void:
	_quality = quality
	_settle_if_not_interpolating()
	_rebuild_batch()
	_refresh_placement_body()

func set_smooth(smooth: bool) -> void:
	_smooth = smooth
	_settle_if_not_interpolating()
	_rebuild_batch()

func _interpolating() -> bool:
	return _smooth and _quality == GraphicsSettings.HIGH

func _settle_if_not_interpolating() -> void:
	if _interpolating() or _moves.is_empty(): return
	_apply_alpha(1.0)
	_moves.clear()
	_drawn.clear()

func set_zoom(zoom: float) -> void:
	_zoom = zoom
	_refresh_ground_marks()
	_arrival_layer.queue_redraw()
	_rebuild_batch()
	_refresh_placement_body()

func detail() -> int:
	return GraphicsSettings.detail(_quality, _zoom)

func set_visuals(director: Director) -> void:
	_visuals = director

func bright_owners() -> bool:
	return _bright

# Neon mode: brighter owner hues on bodies, rings and structure footprints.
func set_bright_owners(bright: bool) -> void:
	_bright = bright
	_batch.bright_owners = bright
	_structure_key = []
	_structures.queue_redraw()
	_rebuild_batch()
	_refresh_placement_body()

# Lab: any ground colours; the next set_biome call applies again.
func set_ground_colors(colors: Dictionary) -> void:
	_biome = -1
	_terrain.set_palette(colors)

func set_fog_look(brightness: float, soft: bool) -> void:
	fog.set_look(brightness, soft)
	if _batch.fog_brightness == brightness: return
	_batch.fog_brightness = brightness
	Palette.colour_version += 1
	_rebuild_batch()

func set_biome(biome: int) -> void:
	if biome == _biome: return
	_biome = biome
	_terrain.set_palette(Palette.ground(biome))

func selected_unit_lines() -> PackedVector2Array:
	var lines := PackedVector2Array()
	if _selection.is_empty(): return lines
	for i in _order:
		if _selection.has(_rows.id[i]): lines.append_array(_unit_mark(i))
	return lines

# Aligned to the ground diamond, not turned with the heading.
func _unit_mark(i: int) -> PackedVector2Array:
	return MapMarks.brackets(_diamond_corners(_kind_of(i), _drawn_position(i)), _zoom)

func _diamond_corners(kind: String, point: Vector2) -> PackedVector2Array:
	var anchor: Vector2 = Iso.world_to_plane(point)
	var rx: float = _half_width(kind) + 4.0
	return PackedVector2Array([anchor + Vector2(0, -rx * 0.5), anchor + Vector2(rx, 0), anchor + Vector2(0, rx * 0.5), anchor + Vector2(-rx, 0)])

static func hp_fraction(hp: int, max_hp: int) -> float:
	return clampf(float(hp) / float(max_hp), 0.0, 1.0) if max_hp > 0 else 1.0

func set_state(state: Dictionary, selected_ids: Array[int]) -> void:
	var view: Dictionary = state.duplicate()
	view.units = ViewRows.from_units(view.get("entities", []))
	view.erase("entities")
	set_view(view, selected_ids)

func set_view(view: Dictionary, selected_ids: Array[int]) -> void:
	_state = view
	_rows = view.units
	_selection = {}
	for id in selected_ids: _selection[id] = true
	_terrain.set_map(_state.get("map", {}), water)
	var zone: int = Profiler.begin()
	if _state.has("map"): fog.set_mask(WorldBatch.mask_of(_state), Vector2i(_state.map.size[0], _state.map.size[1]))
	Profiler.end(&"view.fog", zone)
	zone = Profiler.begin()
	_order = WorldBatch.depth_order(_rows)
	Profiler.end(&"view.sort", zone)
	zone = Profiler.begin()
	_remember_points()
	Profiler.end(&"view.points", zone)
	zone = Profiler.begin()
	_refresh_structures()
	Profiler.end(&"view.structures_key", zone)
	var batch_zone: int = Profiler.begin()
	zone = Profiler.begin()
	_rebuild_items(WorldBatch.structure_items(_state), WorldBatch.crate_items(shown_crates(), _state.get("tick", 0)))
	_refresh_ground_marks()
	Profiler.end(&"view.objects", zone)
	zone = Profiler.begin()
	_track_poses()
	_apply_alpha(_alpha)
	Profiler.end(&"view.poses", zone)
	zone = Profiler.begin()
	if _visuals != null and _state.get("tick", 0) != _visual_tick:
		_visual_tick = _state.get("tick", 0)
		_visuals.update(_unit_items + _structure_items, _state)
	Profiler.end(&"view.visuals", zone)
	zone = Profiler.begin()
	_rebuild_batch()
	Profiler.end(&"view.build", zone)
	Profiler.end(&"view.batch", batch_zone)

# Ids only ascend, so one merge pass keeps a unit's item across ticks.
func _rebuild_items(structures: Array[Dictionary], crates: Array[Dictionary]) -> void:
	var old: Array[Dictionary] = _unit_items
	var next: Array[Dictionary] = []
	var j: int = 0
	for i in _rows.size():
		var id: int = _rows.id[i]
		while j < old.size() and old[j].id < id: j += 1
		var item: Dictionary = old[j] if j < old.size() and old[j].id == id else {}
		WorldBatch.write_unit_item(item, _rows, i)
		next.append(item)
	_unit_items = next
	_structure_items = structures
	_items = []
	for i in _order: _items.append(next[i])
	_items.append_array(structures)
	_items.append_array(crates)

# Interpolation (High only): each moving unit is drawn between its previous and its current tick.
# More than one tick at once (online catch-up, a restart) snaps instead of blending.
func _track_poses() -> void:
	var tick: int = _state.get("tick", 0)
	if tick != _blend_tick:
		_track_shots(tick > _blend_tick)
		_prev_pose = _pose if tick == _blend_tick + 1 else {}
		_pose = {}
		if _interpolating():
			for item: Dictionary in _unit_items: _pose[item.id] = _pose_of(item)
		_blend_tick = tick
		_alpha = 0.0
		_tick_usec = Time.get_ticks_usec()
		_fresh = true
	_moves = []
	if not _interpolating(): return
	for item: Dictionary in _unit_items:
		var old: Variant = _prev_pose.get(item.id)
		var now: Vector3 = _pose_of(item)
		if old != null and old != now: _moves.append([item, old, now])

# A shell crosses about 12 px a tick at the farthest zoom and strobes drawn per tick, so it blends from its last tick even after a skipped one.
# One first seen this tick (at its launcher, or coming out of fog) waits a tick for a direction.
func _track_shots(keep: bool) -> void:
	var known: Dictionary = _shots if keep else {}
	_shots = {}
	_shot_moves = []
	for row: Dictionary in _state.get("projectiles", []):
		var at: Vector2 = Iso.world_to_plane(Vector2(row.position[0], row.position[1]))
		var last: Variant = known.get(row.id)
		_shots[row.id] = [at, at if last == null else last[1]]
		if last != null: _shot_moves.append([last[0], at, last[1], WorldBatch.Shared.WEAPONS.get(row.weapon, {}).get("missile", false)])

static func _pose_of(item: Dictionary) -> Vector3:
	return Vector3(item.anchor.x, item.anchor.y, item.heading)

func _apply_alpha(alpha: float) -> void:
	_alpha = alpha
	_drawn.clear()
	for move: Array in _moves:
		var item: Dictionary = move[0]
		var from: Vector3 = move[1]
		var to: Vector3 = move[2]
		item.anchor = Vector2(lerpf(from.x, to.x, alpha), lerpf(from.y, to.y, alpha))
		item.heading = lerp_angle(from.z, to.z, alpha)
		_drawn[item.id] = item.anchor

# alpha runs 0 to 1 over one tick and stays at 1 while no tick arrives (a lockstep stall), so nothing rubber-bands.
func blend(alpha: float) -> void:
	if not _blending(): return
	_apply_alpha(clampf(alpha, 0.0, 1.0))
	_rebuild_batch()

# Called once per rendered frame. The frame that carried a tick already drew alpha 0.
func advance_frame(now_usec: int = -1) -> void:
	if not _arrival.is_empty() or not _hints.is_empty(): _arrival_layer.queue_redraw()
	if _fresh:
		_fresh = false
		return
	if not _blending(): return
	var now: int = Time.get_ticks_usec() if now_usec < 0 else now_usec
	var alpha: float = clampf(float(now - _tick_usec) * Engine.physics_ticks_per_second / 1.0e6, 0.0, 1.0)
	if alpha == _alpha: return
	var started: int = Time.get_ticks_usec() if time_draws else 0
	blend(alpha)
	if time_draws: draw_usec += Time.get_ticks_usec() - started

func _blending() -> bool:
	return not _moves.is_empty() or (_interpolating() and not _shot_moves.is_empty())

func _drawn_position(i: int) -> Vector2:
	return _drawn.get(_rows.id[i], Vector2(_rows.x[i], _rows.y[i]))

func _kind_of(i: int) -> String:
	return _rows.kinds[_rows.kind[i]]

func _rebuild_batch() -> void:
	if not _state.has("map"): return
	batch_builds += 1
	var angles := {}
	var effects: Array[Dictionary] = []
	if _visuals != null:
		angles = _visuals.turret_angles()
		effects = _visuals.effects()
	_batch.build(_items, angles, detail(), _quality == GraphicsSettings.HIGH, effects, _shot_moves, _alpha if _interpolating() else 1.0)
	_bodies.queue_redraw()
	queue_redraw()

# The order chevrons run on wall time from the order, so a stalled match still shows them close.
func add_hint(point: Vector2, now_usec: int = -1) -> void:
	_replaced = {}
	for old in _destinations: _replaced[Vector2i(old.floor())] = true
	# A click before the last one's order ran replaces that order too.
	if not _hints.is_empty(): _replaced[Vector2i(Vector2(_hints[0].point).floor())] = true
	_hints = [{"point": point, "started": _mark_now() if now_usec < 0 else now_usec}]
	_arrival_layer.queue_redraw()

# The unreachable-move line takes the chevrons back; its blocked units have no destination mark left.
func clear_hint() -> void:
	_hints = []
	_arrival_layer.queue_redraw()

func hints() -> Array:
	return _hints.duplicate()

func _mark_now() -> int:
	return Time.get_ticks_usec() if mark_clock_usec < 0 else mark_clock_usec

# The chevrons at `now_usec` as {point, radius, alpha}, empty before the order and once faded.
func order_hint(now_usec: int) -> Dictionary:
	if _hints.is_empty(): return {}
	var age: int = now_usec - _hints[0].started
	if age < 0 or age >= MapMarks.CHEVRON_USEC: return {}
	return {"point": _hints[0].point, "radius": MapMarks.chevron_radius(age), "alpha": MapMarks.chevron_alpha(age)}

# The marks under the bodies: building and pile brackets, so a body hides its far corner, the order chevrons and the quiet destination marks.
func collect_ground_marks(now_usec: int = -1) -> MapMarks:
	_ground_ink.clear()
	_ground_ink.add(_ground_marks, MapMarks.BUILDING_LINE)
	_ground_ink.add_faint(_ground_hover, MapMarks.BUILDING_LINE)
	var hint: Dictionary = order_hint(_mark_now() if now_usec < 0 else now_usec)
	if not hint.is_empty(): _ground_ink.add(MapMarks.chevrons(Iso.world_to_plane(hint.point), hint.radius), MapMarks.ORDER_RING_LINE, Color(1, 1, 1, hint.alpha))
	_quiet = _quiet_marks(hint)
	_ground_ink.add_faint(_quiet, MapMarks.ORDER_RING_LINE)
	for band in _preview_bands: _ground_ink.add(MapMarks.outline(_cell_polygon(Vector2(band.position), Vector2(band.size))), MapMarks.GHOST_LINE)
	if not _preview_ring.is_empty(): _ground_ink.add(MapMarks.world_ring(_preview_ring.centre, _preview_ring.radius), MapMarks.GHOST_LINE)
	_tint_placement()
	return _ground_ink

func _draw_ground_marks() -> void:
	var now: int = _mark_now()
	if not _hints.is_empty() and now - _hints[0].started >= MapMarks.CHEVRON_USEC: _hints = []
	var marks: MapMarks = collect_ground_marks(now)
	drawn_ground_marks = marks.stroke(MapMarks.BUILDING_LINE)
	drawn_ground_hover = _ground_hover
	drawn_destination_marks = _quiet
	marks.draw(_arrival_layer, _zoom)

# The ground layer otherwise redraws only for zoom, hint and arrival, so a selection, hover or destination change queues it here.
func _refresh_ground_marks() -> void:
	var lines: PackedVector2Array = _ground_mark_lines()
	var hover: PackedVector2Array = _ground_hover_lines()
	var destinations: PackedVector2Array = _destination_points()
	if lines == _ground_marks and hover == _ground_hover and destinations == _destinations: return
	_ground_marks = lines
	_ground_hover = hover
	_destinations = destinations
	_arrival_layer.queue_redraw()

# One order point per cell for the selected own units walking to a place of their own, not to their own build site.
func _destination_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	if _selection.is_empty(): return points
	var cells := {}
	var builders := {}
	for building: Dictionary in _state.get("buildings", []):
		if building.get("builder_id") != null: builders[building.builder_id] = true
	for id: int in _selection:
		var i: int = _rows.index_of(id)
		if i == -1 or builders.has(id) or not _walks_to_own_place(i): continue
		var point := Vector2(_rows.order_x[i], _rows.order_y[i])
		if cells.has(Vector2i(point.floor())): continue
		cells[Vector2i(point.floor())] = true
		points.append(point)
	return points

# Only the player's own move walks: chases, attack-move slots and a retaliation's walk home are the simulation's; a collector's walk is its own loop.
func _walks_to_own_place(i: int) -> bool:
	if _rows.owner[i] != view_player or (_rows.flags[i] & ViewRows.ORDERED) == 0 or _rows.target[i] != -1: return false
	if (_rows.flags[i] & ViewRows.COLLECTING) != 0: return false
	return _rows.mode[i] == ViewRows.NONE or _rows.modes[_rows.mode[i]] == "move"

# The converged chevrons on each destination, but not under a live hint's own cell nor where the hint's click sent units away from.
func _quiet_marks(hint: Dictionary) -> PackedVector2Array:
	var lines := PackedVector2Array()
	for point in _destinations:
		var cell := Vector2i(point.floor())
		if hint.is_empty() or (cell != Vector2i(Vector2(hint.point).floor()) and not _replaced.has(cell)): lines.append_array(MapMarks.chevrons(Iso.world_to_plane(point), MapMarks.CHEVRON_TO))
	return lines

func _ground_mark_lines() -> PackedVector2Array:
	var lines := PackedVector2Array()
	if _selection.is_empty() and _inspected_id == -1: return lines
	for object: Dictionary in _state.get("buildings", []) + _state.get("sources", []):
		if object.id == _inspected_id or _selection.has(object.id): lines.append_array(MapMarks.brackets(_footprint(object), _zoom))
	return lines

func hovered_id() -> int:
	return _hovered_id

func set_hovered(id: int) -> void:
	if id == _hovered_id: return
	_hovered_id = id
	_refresh_ground_marks()
	queue_redraw()

# The own units a drag released now would select, bracketed as if hovered.
func set_drag_preview(ids: Array[int]) -> void:
	if ids == _drag_preview: return
	_drag_preview = ids.duplicate()
	queue_redraw()

func drag_preview() -> Array[int]:
	return _drag_preview.duplicate()

static func building_label(building: Dictionary) -> String:
	if building.completed: return ""
	var label: String = "%d%%" % (building.work * 100 / (Definitions.building(building.kind).ticks * 1000))
	# A ghost row carries no builder.
	return label + " paused" if building.get("builder_id", 0) == null else label

static func text_height() -> float:
	return ThemeDB.fallback_font.get_height(MAP_LABEL_SIZE)

func pile_text_points(source: Dictionary) -> PackedVector2Array:
	var top: Vector2 = Iso.world_to_plane(Vector2(source.origin[0], source.origin[1])) + Vector2(0, -8)
	return PackedVector2Array([top - Vector2(0, text_height()), top])

func resume_candidate() -> int:
	if _selection.size() != 1: return -1
	var i: int = _rows.index_of(_selection.keys()[0])
	if i == -1 or _rows.owner[i] != local_player or not Registry.is_builder(_kind_of(i)): return -1
	for building: Dictionary in _state.get("buildings", []):
		if building.id == _hovered_id and building.owner == local_player and not building.completed and building.builder_id == null: return building.id
	return -1

func _half_width(kind: String) -> float:
	var row: Dictionary = Registry.kind(kind)
	if row.get("class", "") == "infantry": return 6.0
	if row.get("radius", 0.0) > WIDE_RADIUS: return 32.0 * row.radius - 4.0
	var weapon: Dictionary = CombatDefinitions.weapon(row.get("weapon", ""))
	return 15.0 if weapon.get("damage_type", "") == "armor_piercing" else 12.0

func _vehicle_bounds(kind: String, point: Vector2) -> Rect2:
	var extent: Rect2 = WorldBatch.pick_extent(kind)
	return Rect2(extent.position + Iso.world_to_plane(point), extent.size)

func _pick_bounds(i: int) -> Rect2:
	var kind: String = _kind_of(i)
	var bounds: Rect2 = _vehicle_bounds(kind, _drawn_position(i))
	if not WorldBatch.INFANTRY_ROLES.has(WorldBatch.kind_info(kind)[0]): return bounds
	var centre: float = bounds.get_center().x
	return Rect2(centre - WIDE_PICK_WIDTH / 2.0, bounds.position.y, WIDE_PICK_WIDTH, bounds.size.y)

func set_show_destinations(on: bool) -> void:
	_show_destinations = on
	queue_redraw()

func order_marks() -> Array[Vector2]:
	var marks: Array[Vector2] = []
	if not _show_destinations: return marks
	for i in _order:
		if _rows.owner[i] == view_player and (_rows.flags[i] & ViewRows.ORDERED) != 0: marks.append(Iso.world_to_plane(Vector2(_rows.order_x[i], _rows.order_y[i])))
	return marks

func health_rect(bounds: Rect2) -> Rect2:
	return Rect2(bounds.position + Vector2(0, -10), HEALTH_BAR)

func horde_count() -> int:
	return _items.filter(func(item: Dictionary) -> bool: return item.horde).size()

# Zero Hour draws a salvage crate only for the faction that can pick it up.
func shown_crates() -> Array:
	if _state.get("crates", []).is_empty(): return []
	for player: Dictionary in _state.get("players", []):
		if player.id == view_player and Registry.kind(Registry.faction(player.get("faction", "")).get("start_unit", "")).has("salvage"): return _state.get("crates", [])
	return []

func pick_target(plane_point: Vector2, own: int) -> int:
	var teams: Dictionary = _teams()
	for n in range(_order.size() - 1, -1, -1):
		var i: int = _order[n]
		if teams.get(_rows.owner[i], _rows.owner[i]) != teams.get(own, own) and (_rows.flags[i] & ViewRows.CONTAINED) == 0 and not Registry.air_kinds.has(_kind_of(i)) and _pick_bounds(i).has_point(plane_point): return _rows.id[i]
	var point: Vector2 = Iso.plane_to_world(plane_point)
	for building: Dictionary in _state.get("buildings", []):
		var definition: Dictionary = Definitions.building(building.kind)
		if teams.get(building.owner, building.owner) == teams.get(own, own) or definition.is_empty() or Combat.masked(building): continue
		if Rect2(Vector2(building.origin[0], building.origin[1]), Vector2(definition.footprint)).has_point(point): return building.id
	return -1

func _teams() -> Dictionary:
	var teams := {}
	for player: Dictionary in _state.get("players", []): teams[player.id] = player.get("team", player.id)
	return teams

func pick_entity(plane_point: Vector2, any_owner: bool = false) -> int:
	for n in range(_order.size() - 1, -1, -1):
		var i: int = _order[n]
		if (any_owner or _rows.owner[i] == local_player) and (_rows.flags[i] & (ViewRows.HOLE | ViewRows.CONTAINED)) == 0 and _pick_bounds(i).has_point(plane_point):
			return _rows.id[i]
	return -1

func _draw() -> void:
	if not _state.has("map"):
		return
	var started: int = Time.get_ticks_usec() if time_draws else 0
	var total: int = Profiler.begin()
	var zone: int = Profiler.begin()
	_draw_rects()
	_draw_lines()
	Profiler.end(&"draw.units", zone)
	zone = Profiler.begin()
	collect_marks().draw(self, _zoom)
	_draw_labels()
	Profiler.end(&"draw.overlays", zone)
	Profiler.end(&"draw", total)
	if time_draws: draw_usec += Time.get_ticks_usec() - started

# One pass per command type: all rects here, then all lines, then text.
func _draw_rects() -> void:
	for i in _order:
		if _wants_bar(_unit_items[i]): _draw_health(health_rect(_vehicle_bounds(_kind_of(i), _drawn_position(i))).position, _unit_items[i])
	for building: Dictionary in _state.get("buildings", []):
		var definition: Dictionary = Definitions.building(building.kind)
		if definition.is_empty(): continue
		_draw_health(Iso.world_to_plane(Vector2(building.origin[0], building.origin[1]) + Vector2(definition.footprint) / 2.0) + Vector2(-HEALTH_BAR.x / 2.0, -WorldBatch.top_lift(building.kind) - 10.0), building)

func _draw_lines() -> void:
	var crosses := PackedVector2Array()
	for point in order_marks():
		crosses.append_array([point - Vector2(6, 0), point + Vector2(6, 0), point - Vector2(0, 6), point + Vector2(0, 6)])
	if not crosses.is_empty(): draw_multiline(crosses, SELECT_COLOR, 2.0)

func _draw_labels() -> void:
	for building: Dictionary in _state.get("buildings", []):
		var definition: Dictionary = Definitions.building(building.kind)
		var progress: String = "" if definition.is_empty() else building_label(building)
		if not progress.is_empty(): _draw_label(Iso.world_to_plane(Vector2(building.origin[0], building.origin[1]) + Vector2(definition.footprint) / 2.0), progress)
	for source: Dictionary in _state.get("sources", []):
		var lines: PackedStringArray = _pile_lines(source, _waiting.get(source.id, 0))
		var points: PackedVector2Array = pile_text_points(source)
		for i in lines.size(): _draw_label(points[i], lines[i])

func draw_bodies() -> void:
	var started: int = Time.get_ticks_usec() if time_draws else 0
	_batch.submit(_bodies.get_canvas_item())
	if time_draws: draw_usec += Time.get_ticks_usec() - started

# Drawn into the child layer, which redraws only when `_structure_key` changes.
func draw_structures() -> void:
	_canvas = _structures
	var zone: int = Profiler.begin()
	for source: Dictionary in _state.get("sources",[]):
		_draw_footprint(source.origin,Registry.source_footprint(source),Color("9f8045"))
	for building: Dictionary in _state.get("buildings",[]):
		var definition: Dictionary = Definitions.building(building.kind)
		if definition.is_empty(): continue
		var tint: Color = _tint(building.owner)
		_draw_footprint(building.origin,definition.footprint,tint.lerp(Color("687b8c"),0.4) if building.completed else tint.lerp(Color("887966"),0.6))
	Profiler.end(&"draw.structures", zone)
	_canvas = self

func _refresh_structures() -> void:
	_waiting = _waiting_counts()
	var key: Array = []
	for source: Dictionary in _state.get("sources", []):
		key.append_array([source.id, source.origin[0], source.origin[1]])
	for building: Dictionary in _state.get("buildings", []):
		key.append_array([building.id, building.owner, building.kind, building.origin[0], building.origin[1], building.completed])
	if key == _structure_key: return
	_structure_key = key
	_structures.queue_redraw()

func _wants_bar(object: Dictionary) -> bool:
	return object.has("hp") and shows_health(object.hp, object.max_hp, object.id == _hovered_id)

func _draw_health(top_left: Vector2, object: Dictionary) -> void:
	if not _wants_bar(object): return
	var fraction: float = hp_fraction(object.hp, object.max_hp)
	_canvas.draw_rect(Rect2(top_left, HEALTH_BAR), Color(0, 0, 0, 0.7))
	_canvas.draw_rect(Rect2(top_left, Vector2(HEALTH_BAR.x * fraction, HEALTH_BAR.y)), bar_color(object, fraction))

func focus_targets() -> Dictionary:
	var targets := {}
	if _selection.is_empty(): return targets
	for i in _order:
		var aim: int = _rows.target[i]
		if aim == -1 or not _selection.has(_rows.id[i]): continue
		targets[aim] = targets.get(aim, false) or (_rows.flags[i] & ViewRows.ATTACKING) != 0
	return targets

# The white marks of this frame, drawn above the bodies; `draw` empties it again.
func collect_marks() -> MapMarks:
	_ink.clear()
	var diamonds: PackedVector2Array = selected_unit_lines()
	drawn_selection_lines = diamonds.size()
	_ink.add(diamonds, MapMarks.UNIT_LINE)
	_ink_placement()
	_ink_marked()
	_ink_hover()
	_ink_focus()
	_ink_resume()
	_ink_rally()
	_ink_cues()
	return _ink

func _ink_focus() -> void:
	var targets: Dictionary = focus_targets()
	if targets.is_empty(): return
	var lift := Vector2(0, -MapMarks.RETICLE_LIFT)
	for i in _order:
		if targets.has(_rows.id[i]): _ink.add(MapMarks.reticle(Iso.world_to_plane(_drawn_position(i)) + lift), MapMarks.RETICLE_LINE)
	for building: Dictionary in _state.get("buildings", []):
		var definition: Dictionary = Definitions.building(building.kind)
		if targets.has(building.id) and not definition.is_empty(): _ink.add(MapMarks.reticle(_footprint_centre(building, definition) + lift), MapMarks.RETICLE_LINE)

func set_inspected(id: int) -> void:
	if id == _inspected_id: return
	_inspected_id = id
	_refresh_ground_marks()
	queue_redraw()

# Own, allied and enemy picks share the selection mark; the red inspect boxes are gone (user, 2026-11-19).
func _ink_marked() -> void:
	var i: int = _rows.index_of(_inspected_id) if _inspected_id != -1 else -1
	if i != -1: _ink.add(_unit_mark(i), MapMarks.UNIT_LINE)

# Building and pile hover draws on the ground with their selection (_ground_hover_lines).
func _ink_hover() -> void:
	if _hovered_id != -1 and not _drag_preview.has(_hovered_id): _ink_faint_unit(_hovered_id)
	for id in _drag_preview: _ink_faint_unit(id)

func _ink_faint_unit(id: int) -> void:
	var i: int = _rows.index_of(id)
	if i != -1 and _row_shown(i): _ink.add_faint(_unit_mark(i), MapMarks.UNIT_LINE)

func _row_shown(i: int) -> bool:
	return (_rows.flags[i] & (ViewRows.HOLE | ViewRows.CONTAINED)) == 0

func _ground_hover_lines() -> PackedVector2Array:
	if _hovered_id == -1 or _rows.index_of(_hovered_id) != -1: return PackedVector2Array()
	for object: Dictionary in _state.get("buildings", []) + _state.get("sources", []):
		if object.id == _hovered_id: return MapMarks.brackets(_footprint(object), _zoom)
	return PackedVector2Array()

# A building's or a pile's ground footprint, empty for a kind without a definition.
func _footprint(object: Dictionary) -> PackedVector2Array:
	var size: Vector2i = Registry.source_footprint(object)
	if object.has("kind"):
		var definition: Dictionary = Definitions.building(object.kind)
		if definition.is_empty(): return PackedVector2Array()
		size = definition.footprint
	return _cell_polygon(Vector2(object.origin[0], object.origin[1]), Vector2(size))

func _footprint_centre(building: Dictionary, definition: Dictionary) -> Vector2:
	return Iso.world_to_plane(Vector2(building.origin[0], building.origin[1]) + Vector2(definition.footprint) / 2.0)

func _ink_resume() -> void:
	var id: int = resume_candidate()
	if id == -1: return
	for building: Dictionary in _state.get("buildings", []):
		if building.id == id: _ink.add(MapMarks.dashed_outline(_footprint(building), _zoom), MapMarks.BUILDING_LINE)

func _ink_placement() -> void:
	if _preview_cells.is_empty(): return
	var colour: Color = _placement_colour()
	var footprint: Rect2i = _cells_rect(_preview_cells)
	_ink.add(MapMarks.outline(_cell_polygon(Vector2(footprint.position), Vector2(footprint.size))), MapMarks.GHOST_LINE, colour)
	if _preview_valid: return
	for cell in _preview_crossed: _ink.add(MapMarks.cell_cross(Vector2(cell)), MapMarks.CROSS_LINE, colour)

# Open cells of a refused spot stay muted, so the blocked ones show which way to nudge it.
func _tint_placement() -> void:
	if _preview_cells.is_empty(): return
	var colour: Color = _placement_colour()
	for cell in _preview_cells:
		var share: float = 1.0 if _preview_valid or _preview_crossed.has(cell) else MapMarks.FAINT
		_ground_ink.tint(_cell_polygon(Vector2(cell), Vector2.ONE), Color(colour, MapMarks.PLACEMENT_TINT * share))

# Lighter than the HUD's warn so a refused spot reads on sand and grey ground (coral-lightness pick, user, 2026-12-07).
const PLACEMENT_REFUSED := Color("ff9585")

func _placement_colour() -> Color:
	return ThemeDB.get_project_theme().get_color("free", &"Tokens") if _preview_valid else PLACEMENT_REFUSED

# It plays once the glide lands (the round's picture), so `delay` is the glide's time left.
func show_arrival(origin: Vector2, size: Vector2, color: Color, delay: float) -> void:
	_arrival = {"polygon": _cell_polygon(origin, size), "centre": Iso.world_to_plane(origin + size / 2.0), "color": color, "started": Time.get_ticks_usec() + int(delay * 1.0e6)}
	_arrival_layer.queue_redraw()

func arrival_started_usec() -> int:
	return _arrival.get("started", -1)

# The ring's look at `now_usec`, empty once it has faded; eases out as the round's picture does.
func arrival_ring(now_usec: int) -> Dictionary:
	if _arrival.is_empty(): return {}
	var t: float = float(now_usec - _arrival.started) / ARRIVAL_USEC
	if t >= 1.0 or t < 0.0: return {}
	var grown: float = lerpf(1.0, ARRIVAL_GROWTH, 1.0 - pow(1.0 - t, 3.0))
	var polygon := PackedVector2Array()
	for point: Vector2 in _arrival.polygon: polygon.append(_arrival.centre + (point - _arrival.centre) * grown)
	return {"polygon": polygon, "color": _arrival.color, "alpha": 0.95 * (1.0 - t)}

func _draw_arrival() -> void:
	var now: int = Time.get_ticks_usec()
	var ring: Dictionary = arrival_ring(now)
	if ring.is_empty():
		if now >= _arrival.get("started", 0): _arrival = {}
		return
	var closed: PackedVector2Array = ring.polygon
	closed.append(closed[0])
	_arrival_layer.draw_polyline(closed, Color(ARRIVAL_UNDER, ring.alpha), 5.0)
	_arrival_layer.draw_polyline(closed, Color(ring.color, ring.alpha), 3.0)

func rally_marker() -> Array:
	var building: Dictionary = _rally_building()
	return [] if building.is_empty() else building.rally

func _rally_building() -> Dictionary:
	for building: Dictionary in _state.get("buildings", []):
		if _selection.has(building.id) and building.owner == view_player and Registry.can_rally(building.kind) and building.has("rally"): return building
	return {}

# Until P2.6 draws doors, the door is the middle of the footprint's front edge.
func rally_door(building: Dictionary) -> Vector2:
	var size := Vector2(Definitions.building(building.kind).footprint)
	return Iso.world_to_plane(Vector2(building.origin[0], building.origin[1]) + Vector2(size.x / 2.0, size.y))

func _ink_rally() -> void:
	var building: Dictionary = _rally_building()
	if not building.is_empty(): _ink.add_rally(rally_door(building), Iso.world_to_plane(Vector2(building.rally[0], building.rally[1])))

func pile_lines(source: Dictionary) -> PackedStringArray:
	return _pile_lines(source, _waiting_counts().get(source.id, 0))

func _pile_lines(source: Dictionary, waiting: int) -> PackedStringArray:
	var lines := PackedStringArray(["Boxes %d" % source.boxes])
	# The dock queue is live: a grey pile would show which collectors are there.
	if not WorldBatch.pile_in_fog(_state, source): lines.append("docked %d · waiting %d" % [0 if source.active_collector_id == null else 1, waiting])
	return lines

func _waiting_counts() -> Dictionary:
	var counts := {}
	for i in _rows.size():
		if (_rows.flags[i] & ViewRows.WAITING_SOURCE) != 0: counts[_rows.queue[i]] = counts.get(_rows.queue[i], 0) + 1
	return counts

func _ink_cues() -> void:
	for line: Dictionary in battery_target_lines(): _ink.add(MapMarks.dashed(line.from, line.to, _zoom), MapMarks.TARGET_LINE)

func battery_target_lines() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for building: Dictionary in _state.get("buildings", []):
		var combat: Variant = building.get("combat")
		if not _selection.has(building.id) or combat == null or combat.target_id == null or not _last_points.has(combat.target_id): continue
		var to: Vector2 = _last_points[combat.target_id]
		# A unit's point already stands 8 above its ground point; a building's is its footprint centre.
		if _rows.index_of(combat.target_id) == -1: to.y -= MapMarks.TARGET_LIFT
		lines.append({"from": _last_points[building.id] + Vector2(0, -MUZZLE_LIFT - MapMarks.TARGET_LIFT), "to": to})
	return lines

# Points only for selected batteries and their targets.
func _remember_points() -> void:
	var wanted := {}
	for building: Dictionary in _state.get("buildings", []):
		var combat: Variant = building.get("combat")
		if _selection.has(building.id) and combat != null and combat.target_id != null:
			wanted[building.id] = true
			wanted[combat.target_id] = true
	_last_points = _points_of(wanted, _state.get("buildings", []))

func _points_of(wanted: Dictionary, buildings: Array) -> Dictionary:
	var points := {}
	if wanted.is_empty(): return points
	for id: int in wanted:
		var i: int = _rows.index_of(id)
		if i != -1: points[id] = Iso.world_to_plane(Vector2(_rows.x[i], _rows.y[i])) + Vector2(0, -8)
	for building: Dictionary in buildings:
		if not wanted.has(building.id): continue
		var definition: Dictionary = Definitions.building(building.kind)
		if not definition.is_empty(): points[building.id] = Iso.world_to_plane(Vector2(building.origin[0], building.origin[1]) + Vector2(definition.footprint) / 2.0)
	return points

func _cell_polygon(origin: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([Iso.world_to_plane(origin), Iso.world_to_plane(origin + Vector2(size.x, 0)),
		Iso.world_to_plane(origin + size), Iso.world_to_plane(origin + Vector2(0, size.y))])

func pick_entities(plane_rect: Rect2, blocked: Array[Rect2] = []) -> Array[int]:
	var rect := plane_rect.abs()
	var ids: Array[int] = []
	# A view outside the tree has no canvas, so only a filtered pick reads it.
	var to_screen: Transform2D = get_global_transform_with_canvas() if not blocked.is_empty() else Transform2D.IDENTITY
	for i in _rows.size():
		var point: Vector2 = Iso.world_to_plane(_drawn_position(i))
		if _rows.owner[i] == local_player and (_rows.flags[i] & (ViewRows.HOLE | ViewRows.CONTAINED)) == 0 and point.x >= rect.position.x and point.y >= rect.position.y and point.x <= rect.end.x and point.y <= rect.end.y:
			var screen: Vector2 = to_screen * point
			if not blocked.any(func(panel: Rect2) -> bool: return panel.has_point(screen)): ids.append(_rows.id[i])
	ids.sort()
	return ids

# Click and hover share it: tier, then the local player's before others, then front-most as drawn (air above ground).
func resolve_pick(plane_point: Vector2) -> Dictionary:
	var best: int = -1
	var best_key: Array = []
	for i in _rows.size():
		if (_rows.flags[i] & (ViewRows.HOLE | ViewRows.CONTAINED)) != 0 or not _pick_bounds(i).has_point(plane_point): continue
		var key: Array = [_rows.owner[i] == local_player, WorldBatch.sort_key(WorldBatch.kind_info(_kind_of(i))[1], _drawn_position(i), _rows.id[i])]
		if best == -1 or key > best_key:
			best = _rows.id[i]
			best_key = key
	if best != -1: return {"tier": "unit", "id": best}
	var point: Vector2 = Iso.plane_to_world(plane_point)
	var building: int = -1
	for object: Dictionary in _state.get("buildings", []):
		var definition: Dictionary = Definitions.building(object.kind)
		if definition.is_empty() or Combat.masked(object) or not _covers(object.origin, definition.footprint, point): continue
		if building == -1 or object.owner == local_player: building = object.id
	if building != -1: return {"tier": "building", "id": building}
	for source: Dictionary in _state.get("sources", []):
		if _covers(source.origin, Registry.source_footprint(source), point): return {"tier": "pile", "id": source.id}
	return {"tier": "ground", "id": -1}

func _covers(origin: Array, size: Vector2i, point: Vector2) -> bool:
	return point.x >= origin[0] and point.y >= origin[1] and point.x <= origin[0] + size.x and point.y <= origin[1] + size.y

func pick_source(plane_point: Vector2) -> int:
	var point: Vector2 = Iso.plane_to_world(plane_point)
	for source: Dictionary in _state.get("sources",[]):
		var origin := Vector2(source.origin[0],source.origin[1])
		if Rect2(origin,Vector2(Registry.source_footprint(source))).has_point(point): return source.id
	return -1

func pick_object(plane_point: Vector2) -> int:
	var mobile: int = pick_entity(plane_point)
	if mobile != -1: return mobile
	var point: Vector2 = Iso.plane_to_world(plane_point)
	var found: int = -1
	for list: String in ["buildings", "sources"]:
		for object: Dictionary in _state.get(list, []):
			# A hole its laborer rebuilds is masked, so the site over it answers (F55, user, 2026-12-10, as Zero Hour).
			if (found != -1 and object.id >= found) or Combat.masked(object): continue
			var size: Vector2i = Registry.source_footprint(object)
			if object.has("kind"):
				var definition: Dictionary = Definitions.building(object.kind)
				if definition.is_empty(): continue
				size = definition.footprint
			var origin := Vector2(object.origin[0],object.origin[1])
			if point.x >= origin.x and point.y >= origin.y and point.x <= origin.x + size.x and point.y <= origin.y + size.y: found = object.id
	return found

func set_build_preview(cells: Array[Vector2i], valid: bool, crossed: Array[Vector2i] = [], kind: String = "", site_error: String = "") -> void:
	var bands: Array[Rect2i] = _supply_bands(cells, kind, site_error)
	var ring: Dictionary = _range_ring(cells, kind)
	# Before the early return: two kinds can share one footprint and one answer.
	_placement_kind = "" if cells.is_empty() else kind
	if not cells.is_empty(): _placement_rect = _cells_rect(cells)
	_refresh_placement_body()
	# The ghost's answer repeats every tick while it rests; an unchanged one redraws nothing.
	if cells == _preview_cells and valid == _preview_valid and crossed == _preview_crossed and bands == _preview_bands and ring == _preview_ring: return
	_preview_cells = cells.duplicate()
	_preview_valid = valid
	_preview_crossed = crossed.duplicate()
	_preview_bands = bands
	_preview_ring = ring
	_arrival_layer.queue_redraw()
	queue_redraw()

# {kind, owner, anchor} of the body under the placement marks, empty when not placing.
func placement_body() -> Dictionary:
	if _placement_key.is_empty(): return {}
	var rect: Rect2i = _placement_key[1]
	return {"kind": _placement_key[0], "owner": _placement_key[2], "anchor": Vector2(rect.position) + Vector2(rect.size) / 2.0}

func placement_batch() -> WorldBatch:
	return _ghost_batch

# Validity never reaches the body: the marks say whether the spot is free.
func _refresh_placement_body() -> void:
	var key: Array = [] if _placement_kind.is_empty() else [_placement_kind, _placement_rect, local_player, detail(), _bright]
	if key == _placement_key: return
	_placement_key = key
	ghost_builds += 1
	var items: Array[Dictionary] = []
	if not key.is_empty(): items = _finished_building(_placement_kind, _placement_rect.position, local_player)
	_ghost_batch.bright_owners = _bright
	_ghost_batch.build(items, {}, detail(), false)
	_ghost.visible = not key.is_empty()
	_ghost_layer.queue_redraw()

static func _finished_building(kind: String, origin: Vector2i, owner_id: int) -> Array[Dictionary]:
	var building := {"id": 0, "kind": kind, "owner": owner_id, "origin": [origin.x, origin.y], "completed": true}
	return WorldBatch.structure_items({"buildings": [building]})

func _draw_placement_body() -> void:
	_ghost_batch.submit(_ghost_layer.get_canvas_item())

# Clearance bands (cells within the placed kind's supply_clearance of a pile) that the footprint enters.
func placement_bands() -> Array[Rect2i]:
	return _preview_bands.duplicate()

# {centre, radius} in world cells, empty unless the placed kind has a weapon.
func placement_ring() -> Dictionary:
	return _preview_ring.duplicate()

func _supply_bands(cells: Array[Vector2i], kind: String, site_error: String) -> Array[Rect2i]:
	var bands: Array[Rect2i] = []
	if site_error != "supply" or cells.is_empty(): return bands
	var footprint: Rect2i = _cells_rect(cells)
	var clearance: int = Registry.kind(kind).get("supply_clearance", 0)
	for source: Dictionary in _state.get("sources", []):
		var band := Rect2i(Vector2i(source.origin[0], source.origin[1]), Registry.source_footprint(source)).grow(clearance)
		if band.intersects(footprint): bands.append(band)
	return bands

# Weapon range counts edge to edge (combat.gd), so the reach from the centre adds the defence's own body radius.
func _range_ring(cells: Array[Vector2i], kind: String) -> Dictionary:
	if cells.is_empty() or kind.is_empty(): return {}
	var weapon: Dictionary = CombatDefinitions.weapon(Registry.kind(kind).get("weapon", ""))
	if weapon.is_empty(): return {}
	var footprint: Rect2i = _cells_rect(cells)
	return {"centre": Vector2(footprint.position) + Vector2(footprint.size) / 2.0, "radius": weapon.range + CombatDefinitions.radius(kind)}

func _cells_rect(cells: Array[Vector2i]) -> Rect2i:
	var rect := Rect2i(cells[0], Vector2i.ONE)
	for cell in cells: rect = rect.merge(Rect2i(cell, Vector2i.ONE))
	return rect

func _draw_footprint(origin: Array, size: Vector2i, color: Color) -> void:
	_canvas.draw_colored_polygon(_cell_polygon(Vector2(origin[0],origin[1]), Vector2(size)),color)

func _draw_label(point: Vector2, text: String) -> void:
	_canvas.draw_string(ThemeDB.fallback_font,point + Vector2(-LABEL_WIDTH / 2.0,0),text,HORIZONTAL_ALIGNMENT_CENTER,LABEL_WIDTH,MAP_LABEL_SIZE,Color.WHITE)
