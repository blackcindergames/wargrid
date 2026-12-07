extends SceneTree

# Mark-colours round: placement, move, attack and rally marks in three colour options. A lab overlay draws them from
# MapMarks' own shapes and widths, so the shipping marks stay white.
const WorldView = preload("res://scripts/presentation/world_view.gd")
const MapMarks = preload("res://scripts/presentation/map_marks.gd")
# The per-cell outline main drew when the mark-colours round was captured; P32 dropped it from MapMarks.
const CELL_LINE: float = 1.25
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const SIZE := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 300
# The match camera's farthest stop, stop_zoom(-4), where a match starts; then 1 and 2.
const ZOOMS := {"063": 0.6299605249, "1": 1.0, "2": 2.0}
const CENTRE := Vector2(20, 20)
# The workshop's colours.
const TURQUOISE := Color("65dfc4")
const CORAL := Color("ed776b")
const AMBER := Color("f3c677")
const FILL_ALPHA: float = 0.35
const FILLS := {"valid": TURQUOISE, "refused": CORAL}
const OPTIONS := {
	"white": {"lines": {}, "fill": false},
	"fill": {"lines": {}, "fill": true},
	"workshop": {"lines": {"valid": TURQUOISE, "refused": CORAL, "move": TURQUOISE, "attack": CORAL, "rally": AMBER}, "fill": true},
}
const VALID_ORIGIN := Vector2i(13, 17)
const REFUSED_ORIGIN := Vector2i(17, 23)
const PLACEMENT_SIZE := Vector2i(2, 2)
const FACTORY_ORIGIN := Vector2i(19, 15)
const RALLY := Vector2(21.5, 22.5)
const MOVE := Vector2(24.5, 17.5)
const TARGET := Vector2(27.5, 22.5)
# A still of the closing order ring, 120 ms into its 400 ms.
const MOVE_AGE_USEC: int = 120000

class Overlay extends Node2D:
	var zoom: float = 1.0
	var lines: Dictionary = {}
	var fill: bool = false
	var marks: Dictionary = {}
	var footprints: Dictionary = {}

	# MapMarks.passes per purpose, recoloured; every dark edge still comes before any line, as in the game.
	func _draw() -> void:
		if fill:
			for purpose: String in footprints: draw_colored_polygon(footprints[purpose], Color(FILLS[purpose], FILL_ALPHA))
		var stages: Array = [[], [], []]
		for purpose: String in marks:
			var colour: Color = lines.get(purpose, Color.WHITE)
			for line: Array in (marks[purpose] as MapMarks).passes(zoom):
				if line[1] != Color.WHITE: stages[0].append(line)
				elif line[2] == 0.0: stages[1].append([line[0], colour, 0.0])
				else: stages[2].append([line[0], colour, line[2]])
		for stage: Array in stages:
			for line: Array in stage:
				if line[2] == 0.0: draw_colored_polygon(line[0], line[1])
				else: draw_multiline(line[0], line[1], line[2], true)

var _frames: int = 0
var _failed: bool = false
var _viewport: SubViewport
var _view: WorldView
var _overlay: Overlay
var _camera: Camera2D
var _sim: Simulation
var _selected: Array[int] = []
var _zoom: float = -1.0

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/mark_colours_capture.gd -- OUTPUT_DIR")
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
	# Offline colours: you blue, ally green, enemies red and orange (user, 2026-12-05).
	Palette.set_relation_colours(1, [1, 2, 1, 2])
	_stage()
	if not _build_world(): return
	_overlay.marks = _marks()
	_overlay.footprints = {"valid": _cells_polygon(VALID_ORIGIN, PLACEMENT_SIZE), "refused": _cells_polygon(REFUSED_ORIGIN, PLACEMENT_SIZE)}
	var count: int = 0
	for option: String in OPTIONS:
		for ground: String in ["sand", "dark"]:
			for zoom_name: String in ZOOMS:
				_apply(option, ground, ZOOMS[zoom_name])
				for i in SETTLE_FRAMES: await process_frame
				var image: Image = _viewport.get_texture().get_image()
				var path: String = directory.path_join("%s-%s-z%s.png" % [option, ground, zoom_name])
				if image.get_size() != SIZE:
					_fail("%s is %s, not %s" % [path, image.get_size(), SIZE])
					return
				if image.save_png(path) != OK:
					_fail("cannot save %s" % path)
					return
				print("saved ", path)
				count += 1
	print("MARK COLOURS CAPTURE DONE %d shots" % count)
	quit(0)

func _stage() -> void:
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_view = WorldView.new()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_viewport.add_child(_view)
	_overlay = Overlay.new()
	_viewport.add_child(_overlay)
	_camera = Camera2D.new()
	_viewport.add_child(_camera)
	_camera.make_current()

func _build_world() -> bool:
	_sim = Simulation.new([], Vector2i(40, 40))
	for player in range(1, 5): _sim.add_player(player, 20000)
	Fixture.reveal(_sim)
	var factory: int = Fixture.add_completed(_sim, 1, "usa_factory", FACTORY_ORIGIN)
	var ids: Array[int] = [factory]
	# Own pair attacking, the ally beside placement and move, the orange enemy beside refusal and rally, the red target.
	for unit: Array in [
		[1, Vector2(23.5, 20.5), "usa_tank"], [1, Vector2(22.5, 21.5), "usa_rifle_infantry"],
		[3, Vector2(12.5, 20.5), "usa_tank"], [3, Vector2(25.5, 19.5), "usa_tank"],
		[4, Vector2(20.5, 25.5), "usa_tank"], [4, Vector2(22.5, 24.5), "usa_rifle_infantry"],
		[2, TARGET, "usa_tank"], [2, Vector2(26.5, 23.5), "usa_rifle_infantry"]]:
		ids.append(_sim.spawn(unit[0], unit[1], unit[2]))
	if ids.has(-1):
		_fail("a spawn was refused")
		return false
	_selected.assign(ids.slice(0, 3))
	return true

func _marks() -> Dictionary:
	var marks := {}
	for purpose: String in ["valid", "refused", "move", "attack", "rally"]: marks[purpose] = MapMarks.new()
	for cell: Vector2i in _cells(VALID_ORIGIN): marks.valid.add(MapMarks.outline(_cells_polygon(cell, Vector2i.ONE)), CELL_LINE)
	for cell: Vector2i in _cells(REFUSED_ORIGIN):
		marks.refused.add(MapMarks.outline(_cells_polygon(cell, Vector2i.ONE)), CELL_LINE)
		marks.refused.add(MapMarks.cell_cross(Vector2(cell)), MapMarks.CROSS_LINE)
	var radius: float = MapMarks.order_ring_radius(MOVE_AGE_USEC)
	marks.move.add(MapMarks.ellipse(Iso.world_to_plane(MOVE), Vector2(radius, radius / 2.0)), MapMarks.ORDER_RING_LINE)
	marks.attack.add(MapMarks.reticle(Iso.world_to_plane(TARGET) + Vector2(0, -MapMarks.RETICLE_LIFT)), MapMarks.RETICLE_LINE)
	var size := Vector2(Definitions.building("usa_factory").footprint)
	(marks.rally as MapMarks).add_rally(Iso.world_to_plane(Vector2(FACTORY_ORIGIN) + Vector2(size.x / 2.0, size.y)), Iso.world_to_plane(RALLY))
	return marks

static func _cells(origin: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in PLACEMENT_SIZE.x:
		for y in PLACEMENT_SIZE.y: cells.append(origin + Vector2i(x, y))
	return cells

static func _cells_polygon(origin: Vector2i, size: Vector2i) -> PackedVector2Array:
	var o := Vector2(origin)
	return PackedVector2Array([Iso.world_to_plane(o), Iso.world_to_plane(o + Vector2(size.x, 0)), Iso.world_to_plane(o + Vector2(size)), Iso.world_to_plane(o + Vector2(0, size.y))])

func _apply(option: String, ground: String, zoom: float) -> void:
	_camera.zoom = Vector2.ONE * zoom
	_camera.position = Iso.world_to_plane(CENTRE)
	if zoom != _zoom: _view.set_zoom(zoom)
	_zoom = zoom
	_view.set_biome(0 if ground == "dark" else Palette.DEFAULT_BIOME)
	_view.set_state(_sim.snapshot(), _selected)
	_overlay.zoom = zoom
	_overlay.lines = OPTIONS[option].lines
	_overlay.fill = OPTIONS[option].fill
	_overlay.queue_redraw()

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("mark_colours_capture: ", message)
	quit(1)
