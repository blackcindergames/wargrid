extends SceneTree

# WP5 selection marks rendered to files, 1x and as a Retina window shows them (2x), for the owner's before/after look.
const WorldView = preload("res://scripts/presentation/world_view.gd")
const SelectionBox = preload("res://scripts/match/selection_box.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const ViewCaps = preload("res://scripts/presentation/view_caps.gd")
const SIZE := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 600
const GROUP_COLUMNS: int = 8
const GROUP_KINDS: Array[String] = ["usa_rifle_infantry", "usa_rifle_infantry", "usa_rifle_infantry", "usa_tank", "usa_tank", "china_heavy_tank"]
# The match camera's farthest stops, stop_zoom(-4) and stop_zoom(-2), beside 0.5, 1 and 2.
const ZOOMS: Array[float] = [0.5, 0.6299605249, 0.7937005259, 1.0, 2.0]

var _frames: int = 0
var _failed: bool = false
var _viewport: SubViewport
var _view: WorldView
var _camera: Camera2D
var _box: ReferenceRect
var _sim: Simulation
var _ids := {}
var _group: Array[int] = []
var _zoom: float = -1.0
var _logical: Vector2i = SIZE

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var windows: Array[Array] = [[SIZE, ""], [SIZE * 2, "-2x"]]
	if args.size() == 2: windows = [[_parse_size(args[1]), ""]]
	if args.size() not in [1, 2] or windows[0][0] == Vector2i.ZERO:
		printerr("usage: godot --path game --script res://scripts/lab/marks_capture.gd -- OUTPUT_DIR [WIDTHxHEIGHT]")
		quit(1)
		return
	process_frame.connect(_watch)
	_run(args[0], windows)

static func _parse_size(text: String) -> Vector2i:
	var parts: PackedStringArray = text.split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return Vector2i.ZERO
	var size := Vector2i(parts[0].to_int(), parts[1].to_int())
	return size if size.x > 0 and size.y > 0 else Vector2i.ZERO

# The canvas size the game's canvas_items stretch gives a window of this many pixels (aspect expand, as view_caps.gd sets).
static func _logical_size(window: Vector2i) -> Vector2i:
	var base: Vector2i = ViewCaps.layout_for(window).size
	var scale: float = minf(float(window.x) / base.x, float(window.y) / base.y)
	return Vector2i((Vector2(window) / scale).round())

func _watch() -> void:
	_frames += 1
	if _frames > FRAME_CAP: _fail("frame cap %d reached" % FRAME_CAP)

func _run(directory: String, windows: Array[Array]) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	RenderingServer.set_default_clear_color(Palette.CANVAS)
	_stage()
	if not _build_world(): return
	var count: int = 0
	for window: Array in windows:
		# As the game's window draws the canvas: a Retina 2560x1600 is logical 1280x800, every pixel doubled.
		_logical = _logical_size(window[0])
		_viewport.size = window[0]
		_viewport.size_2d_override = _logical
		_viewport.size_2d_override_stretch = true
		for shot: Dictionary in _shots():
			_apply(shot)
			for i in SETTLE_FRAMES: await process_frame
			var image: Image = _viewport.get_texture().get_image()
			var path: String = directory.path_join(shot.name + window[1] + ".png")
			if image.get_size() != window[0]:
				_fail("%s is %s, not %s" % [path, image.get_size(), window[0]])
				return
			if image.save_png(path) != OK:
				_fail("cannot save %s" % path)
				return
			print("saved ", path)
			count += 1
	print("MARKS CAPTURE DONE %d shots" % count)
	quit(0)

func _stage() -> void:
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_view = WorldView.new()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_viewport.add_child(_view)
	_camera = Camera2D.new()
	_viewport.add_child(_camera)
	_camera.make_current()
	var hud := CanvasLayer.new()
	_viewport.add_child(hud)
	_box = SelectionBox.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.hide()
	hud.add_child(_box)

func _build_world() -> bool:
	_sim = Simulation.new([], Vector2i(40, 40))
	_sim.add_player(1, 20000)
	_sim.add_player(2, 20000)
	Fixture.reveal(_sim)
	_ids.builder = _sim.spawn(1, Vector2(4.5, 22.5), "usa_builder")
	_ids.factory = Fixture.add_completed(_sim, 1, "usa_factory", Vector2i(8, 12))
	_ids.enemy_plant = Fixture.add_completed(_sim, 2, "usa_power_plant", Vector2i(22, 14))
	_ids.pile = _sim.add_supply_source(Vector2i(26, 20), 20)
	Fixture.send(_sim, {"type": "build", "builder_id": _ids.builder, "building_kind": "usa_power_plant", "origin": [7, 20]})
	for i in 30: _sim.step()
	Fixture.send(_sim, {"type": "stop", "entity_ids": [_ids.builder]})
	_sim.step()
	# Spawned after the steps, so nothing moves them before the shots.
	_ids.infantry = _sim.spawn(1, Vector2(6.5, 8.5), "usa_rifle_infantry")
	_ids.infantry_b = _sim.spawn(1, Vector2(8.5, 8.5), "usa_rifle_infantry")
	_ids.tank = _sim.spawn(1, Vector2(10.5, 8.5), "usa_tank")
	_ids.tank_b = _sim.spawn(1, Vector2(12.5, 8.5), "usa_tank")
	_ids.twin = _sim.spawn(1, Vector2(14.5, 8.5), "china_heavy_tank")
	for row in GROUP_KINDS.size():
		for column in GROUP_COLUMNS: _group.append(_sim.spawn(1, Vector2(18.5 + column, 26.5 + row), GROUP_KINDS[row]))
	if _ids.values().has(-1) or _group.has(-1):
		_fail("a spawn was refused")
		return false
	return true

func _shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for ground: String in ["sand", "dark"]:
		# The building shots follow zoom-1 shots, so only the selection change can redraw the ground pass.
		for scene: StringName in [&"one-infantry", &"one-tank", &"one-twingun", &"building", &"building-hovered", &"sel6", &"sel24", &"sel48", &"hover", &"drag"]:
			all.append({"scene": scene, "ground": ground, "zoom": 1.0})
		for zoom: float in ZOOMS:
			all.append({"scene": &"zoom", "ground": ground, "zoom": zoom})
	all.append({"scene": &"resume", "ground": "sand", "zoom": 1.0})
	all.append({"scene": &"inspect", "ground": "sand", "zoom": 1.0})
	# A match starts at the farthest stop.
	all.append({"scene": &"sel24", "ground": "sand", "zoom": ZOOMS[1]})
	for shot: Dictionary in all: shot.name = "%s-%s-z%s" % [shot.scene, shot.ground, _zoom_name(shot.zoom)]
	return all

static func _zoom_name(zoom: float) -> String:
	return {0.5: "05", 1.0: "1", 2.0: "2"}.get(zoom, "0%d" % roundi(zoom * 100))

func _focus(scene: StringName) -> Vector2:
	match scene:
		&"one-infantry": return Vector2(6.5, 8.5)
		&"one-tank": return Vector2(10.5, 8.5)
		&"one-twingun": return Vector2(14.5, 8.5)
		&"building", &"building-hovered": return Vector2(9.5, 13.5)
		&"sel6", &"sel24", &"sel48", &"drag": return Vector2(22.0, 29.0)
		&"hover": return Vector2(11.5, 8.5)
		&"resume": return Vector2(8, 20)
		&"inspect": return Vector2(24, 17)
	return Vector2(10.5, 10.5)

func _apply(shot: Dictionary) -> void:
	_camera.zoom = Vector2.ONE * shot.zoom
	_camera.position = Iso.world_to_plane(_focus(shot.scene))
	# set_zoom redraws the ground pass itself, so it runs only on a zoom change.
	if shot.zoom != _zoom: _view.set_zoom(shot.zoom)
	_zoom = shot.zoom
	_view.set_biome(0 if shot.ground == "dark" else Palette.DEFAULT_BIOME)
	var selected: Array[int] = []
	var hovered: int = -1
	var inspected: int = -1
	var drag: Array[int] = []
	_box.hide()
	match shot.scene:
		&"one-infantry": selected.assign([_ids.infantry])
		&"one-tank": selected.assign([_ids.tank])
		&"one-twingun": selected.assign([_ids.twin])
		&"building": selected.assign([_ids.factory])
		&"building-hovered":
			selected.assign([_ids.factory])
			hovered = _ids.factory
		&"sel6":
			for row in GROUP_KINDS.size(): selected.append(_group[row * GROUP_COLUMNS + row])
		&"sel24":
			for row in GROUP_KINDS.size():
				for column in range(row % 2, GROUP_COLUMNS, 2): selected.append(_group[row * GROUP_COLUMNS + column])
		&"sel48": selected.assign(_group)
		&"hover":
			selected.assign([_ids.infantry, _ids.tank])
			hovered = _ids.tank_b
		&"drag": drag = _drag_box()
		&"zoom":
			selected.assign([_ids.infantry, _ids.tank, _ids.twin, _ids.factory])
			hovered = _ids.infantry_b
		&"resume":
			selected.assign([_ids.builder])
			hovered = _site()
		&"inspect":
			inspected = _ids.enemy_plant
			hovered = _ids.pile
	_view.set_state(_sim.snapshot(), selected)
	_view.set_hovered(hovered)
	_view.set_inspected(inspected)
	_view.set_drag_preview(drag)

func _site() -> int:
	for building: Dictionary in _sim.snapshot().buildings:
		if not building.completed: return building.id
	_fail("no paused site")
	return -1

# The canvas transform follows the camera only on the next frame, so the box is placed from the camera itself.
func _drag_box() -> Array[int]:
	var plane := Rect2(Iso.world_to_plane(Vector2(20.0, 29.0)) - Vector2(130, 70), Vector2(260, 140))
	_view.set_state(_sim.snapshot(), [])
	_box.position = (plane.position - _camera.position) * _camera.zoom + Vector2(_logical) / 2.0
	_box.size = plane.size * _camera.zoom
	_box.show()
	return _view.pick_entities(plane)

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("marks_capture: ", message)
	quit(1)
