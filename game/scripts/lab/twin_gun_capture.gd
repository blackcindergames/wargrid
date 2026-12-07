extends SceneTree

# twin-gun-weight round reference: today's Twin-Gun, Rotary Gun Tank and Battle Tank at 8 headings in owners 1 to 4,
# unselected, on sand at zoom 1.
const WorldView = preload("res://scripts/presentation/world_view.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SIZE := Vector2i(1280, 720)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 120
const ROWS: Array[String] = ["china_heavy_tank", "china_tank", "usa_tank"]
const FIRST := Vector2(8.5, 31.5)
const ROW_STEP := Vector2(1.6, 1.6)
const CENTRE := Vector2(17.1, 26.1)

var _frames: int = 0
var _failed: bool = false

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/twin_gun_capture.gd -- OUTPUT_PNG")
		quit(1)
		return
	process_frame.connect(_watch)
	_run(args[0])

func _watch() -> void:
	_frames += 1
	if _frames > FRAME_CAP: _fail("frame cap %d reached" % FRAME_CAP)

func _run(path: String) -> void:
	await process_frame
	RenderingServer.set_default_clear_color(Palette.CANVAS)
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var view := WorldView.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(view)
	var camera := Camera2D.new()
	viewport.add_child(camera)
	camera.make_current()
	camera.position = Iso.world_to_plane(CENTRE)
	var state: Variant = _world()
	if state == null: return
	view.set_biome(Palette.DEFAULT_BIOME)
	view.set_state(state, [] as Array[int])
	for i in SETTLE_FRAMES: await process_frame
	var image: Image = viewport.get_texture().get_image()
	if image.get_size() != SIZE:
		_fail("%s is %s, not %s" % [path, image.get_size(), SIZE])
		return
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return
	print("TWIN GUN CAPTURE DONE ", path)
	quit(0)

# Headings are set on the snapshot the view reads, so the simulation stays untouched.
func _world() -> Variant:
	var sim := Simulation.new([], Vector2i(40, 40))
	for player in range(1, 5): sim.add_player(player, 20000)
	Fixture.reveal(sim)
	var headings := {}
	for row in ROWS.size():
		for k in 8:
			var id: int = sim.spawn(k % 4 + 1, FIRST + ROW_STEP * row + Vector2(2 * k, -2 * k), ROWS[row])
			if id == -1:
				_fail("spawn of %s refused" % ROWS[row])
				return null
			headings[id] = k * PI / 4.0
	var state: Dictionary = sim.snapshot()
	for entity: Dictionary in state.entities:
		var angle: float = headings[entity.id]
		entity.heading = [cos(angle), sin(angle)]
	return state

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("twin_gun_capture: ", message)
	quit(1)
