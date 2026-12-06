extends SceneTree

# P2.3a3 white marks rendered to files at zoom 0.5, 1 and 2, for the reviewer's compare with the round 6 pictures.
const WorldView = preload("res://scripts/presentation/world_view.gd")
const SelectionBox = preload("res://scripts/match/selection_box.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SIZE := Vector2i(1280, 720)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 600
const RING_AGE_USEC: int = 150000

var _frames: int = 0
var _failed: bool = false
var _viewport: SubViewport
var _view: WorldView
var _camera: Camera2D
var _box: ReferenceRect
var _sim: Simulation
var _ids := {}

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/marks_capture.gd -- OUTPUT_DIR")
		quit(1)
		return
	process_frame.connect(_watch)
	_run(args[0])

func _watch() -> void:
	_frames += 1
	if _frames > FRAME_CAP: _fail("frame cap %d reached" % FRAME_CAP)

func _run(directory: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	RenderingServer.set_default_clear_color(Palette.CANVAS)
	_stage()
	_build_world()
	for shot: Dictionary in _shots():
		_apply(shot)
		for i in SETTLE_FRAMES: await process_frame
		var path: String = directory.path_join(shot.name + ".png")
		if _viewport.get_texture().get_image().save_png(path) != OK:
			_fail("cannot save %s" % path)
			return
		print("saved ", path)
	print("MARKS CAPTURE DONE %d shots" % _shots().size())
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

func _build_world() -> void:
	_sim = Simulation.new([], Vector2i(32, 32))
	_sim.add_player(1, 20000)
	_sim.add_player(2, 20000)
	Fixture.reveal(_sim)
	_ids.builder = _sim.spawn(1, Vector2(4.5, 22.5), "usa_builder")
	_ids.selected = _sim.spawn(1, Vector2(6.5, 8.5), "usa_tank")
	_ids.hovered = _sim.spawn(1, Vector2(9.5, 8.5), "usa_tank")
	_ids.attacker = _sim.spawn(1, Vector2(12.5, 8.5), "usa_tank")
	_ids.foe = _sim.spawn(2, Vector2(16.5, 8.5), "usa_tank")
	_ids.factory = Fixture.add_completed(_sim, 1, "usa_factory", Vector2i(3, 12))
	Fixture.add_completed(_sim, 1, "usa_power_plant", Vector2i(24, 2))
	_ids.defence = Fixture.add_completed(_sim, 1, "usa_defence", Vector2i(20, 4))
	_ids.raider = _sim.spawn(2, Vector2(25.5, 6.5), "usa_tank")
	_ids.blocker = Fixture.add_completed(_sim, 1, "usa_power_plant", Vector2i(12, 13))
	_ids.enemy_plant = Fixture.add_completed(_sim, 2, "usa_power_plant", Vector2i(22, 14))
	_ids.pile = _sim.add_supply_source(Vector2i(26, 20), 20)
	Fixture.send(_sim, {"type": "attack", "entity_ids": [_ids.attacker], "target_id": _ids.foe})
	Fixture.send(_sim, {"type": "build", "builder_id": _ids.builder, "building_kind": "usa_power_plant", "origin": [7, 20]})
	for i in 30: _sim.step()
	Fixture.send(_sim, {"type": "stop", "entity_ids": [_ids.builder]})
	_sim.step()

func _state() -> Dictionary:
	var state: Dictionary = _sim.snapshot()
	for building: Dictionary in state.buildings:
		if building.id == _ids.factory: building.rally = [4.5, 17.5]
	return state

func _shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for zoom: float in [0.5, 1.0, 2.0]:
		all.append({"name": "marks-z%s" % _zoom_name(zoom), "zoom": zoom, "focus": Vector2(12, 11), "scene": &"marks"})
	all.append({"name": "place-valid-z1", "zoom": 1.0, "focus": Vector2(12, 11), "scene": &"valid"})
	all.append({"name": "resume-z1", "zoom": 1.0, "focus": Vector2(8, 20), "scene": &"resume"})
	all.append({"name": "drag-z1", "zoom": 1.0, "focus": Vector2(10, 9), "scene": &"drag"})
	all.append({"name": "inspect-z1", "zoom": 1.0, "focus": Vector2(24, 17), "scene": &"inspect"})
	all.append({"name": "edge-z05", "zoom": 0.5, "focus": Vector2(20, 20), "scene": &"none"})
	return all

static func _zoom_name(zoom: float) -> String:
	return "05" if zoom == 0.5 else str(int(zoom))

func _apply(shot: Dictionary) -> void:
	_camera.zoom = Vector2.ONE * shot.zoom
	_camera.position = Iso.world_to_plane(shot.focus)
	_view.set_zoom(shot.zoom)
	var selected: Array[int] = []
	var hovered: int = -1
	var inspected: int = -1
	var cells: Array[Vector2i] = []
	var valid: bool = false
	var drag: Array[int] = []
	_box.hide()
	match shot.scene:
		&"marks":
			selected.assign([_ids.selected, _ids.attacker, _ids.factory, _ids.defence])
			hovered = _ids.hovered
			cells = _footprint(Vector2i(11, 12), Vector2i(3, 3))
		&"valid":
			cells = _footprint(Vector2i(15, 11), Vector2i(2, 2))
			valid = true
		&"resume":
			selected.assign([_ids.builder])
			hovered = _site()
		&"drag": drag = _drag_box()
		&"inspect":
			inspected = _ids.enemy_plant
			hovered = _ids.pile
	_view.set_state(_state(), selected)
	_view.set_hovered(hovered)
	_view.set_inspected(inspected)
	_view.set_build_preview(cells, valid)
	_view.set_drag_preview(drag)
	# A ring started at time 0 has long closed, so it clears the last shot's ring.
	_view.add_hint(Vector2(9.5, 12.0), Time.get_ticks_usec() - RING_AGE_USEC if shot.scene == &"marks" else 0)

static func _footprint(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in size.y:
		for x in size.x: cells.append(origin + Vector2i(x, y))
	return cells

func _site() -> int:
	for building: Dictionary in _sim.snapshot().buildings:
		if not building.completed: return building.id
	_fail("no paused site")
	return -1

# The canvas transform follows the camera only on the next frame, so the box is placed from the camera itself.
func _drag_box() -> Array[int]:
	var plane := Rect2(Iso.world_to_plane(Vector2(5.5, 8.5)) + Vector2(-10, -20), Vector2(290, 160))
	_view.set_state(_state(), [])
	_box.position = (plane.position - _camera.position) * _camera.zoom + Vector2(SIZE) / 2.0
	_box.size = plane.size * _camera.zoom
	_box.show()
	return _view.pick_entities(plane)

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("marks_capture: ", message)
	quit(1)
