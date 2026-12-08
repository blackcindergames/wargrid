extends SceneTree

# P15 advisory round: each faction's factory and heavy building with its tanks on sand, a lone Tank Arsenal, and a China
# base in the enemy's colour, with the production strip owner 1's busy buildings show, at zoom 1 and 0.63, 1280x800 and 2x.
const WorldView = preload("res://scripts/presentation/world_view.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SIZE := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 600
const ZOOMS := {"z1": 1.0, "z063": 0.63}
# owner, then per building: kind, origin, unit it produces (strip chip and the unit standing in front; "" for neither)
const SCENES := {
	"usa": [1, [["usa_factory", Vector2i(25, 30), "usa_tank"], ["usa_heavy_factory", Vector2i(29, 30), "usa_heavy_tank"]]],
	"china": [1, [["china_factory", Vector2i(25, 30), "china_tank"], ["china_heavy_factory", Vector2i(29, 30), "china_heavy_tank"]]],
	"frc": [1, [["frc_factory", Vector2i(25, 30), "frc_tank"], ["frc_heavy_factory", Vector2i(29, 30), "frc_heavy_tank"], ["frc_barracks", Vector2i(33, 31), "frc_suicide_infantry"], ["frc_barracks", Vector2i(33, 28), "frc_rifle_infantry"]]],
	"china-lone": [1, [["china_heavy_factory", Vector2i(29, 30), "china_heavy_tank"]]],
	"china-enemy-base": [2, [["china_command_center", Vector2i(17, 30), ""], ["china_supply_center", Vector2i(21, 30), ""], ["china_factory", Vector2i(25, 30), ""], ["china_heavy_factory", Vector2i(29, 30), ""], ["china_barracks", Vector2i(33, 31), ""]]],
}
const CENTRE := Vector2(29.0, 32.0)

var _frames: int = 0
var _failed: bool = false

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/heavies_capture.gd -- OUTPUT_DIR")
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
	var count: int = 0
	for scene: String in SCENES:
		for zoom: String in ZOOMS:
			for scale: int in [1, 2]:
				var path: String = directory.path_join("%s-%s%s.png" % [scene, zoom, "-2x" if scale == 2 else ""])
				if not await _shoot(scene, ZOOMS[zoom], scale, path): return
				print("saved ", path)
				count += 1
	print("HEAVIES CAPTURE DONE %d shots" % count)
	quit(0)

func _shoot(scene: String, zoom: float, scale: int, path: String) -> bool:
	var port := SubViewport.new()
	port.size = SIZE * scale
	port.size_2d_override = SIZE
	port.size_2d_override_stretch = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	var view := WorldView.new()
	port.add_child(view)
	var camera := Camera2D.new()
	port.add_child(camera)
	camera.make_current()
	camera.position = Iso.world_to_plane(CENTRE)
	camera.zoom = Vector2.ONE * zoom
	var state: Variant = _world(scene)
	if state == null: return false
	view.set_biome(Palette.DEFAULT_BIOME)
	view.set_zoom(zoom)
	view.set_state(state, [] as Array[int])
	var layer := CanvasLayer.new()
	port.add_child(layer)
	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	var strip := ProductionStrip.new()
	# No first-time hint over the chips, and no settings file read or written.
	strip._hint_left = ProductionStrip.HINT_GONE
	hud.add_child(strip)
	# The match sets the strip beside its Menu button; here 8 px from the edge, since the Menu is not drawn.
	strip.offset_left = -8.0
	strip.offset_right = -8.0
	var chips: Array = HudModel.strip_chips(state, 1)
	var want: int = SCENES[scene][1].filter(func(entry: Array) -> bool: return entry[2] != "").size() if SCENES[scene][0] == 1 else 0
	if chips.size() != want:
		_fail("%s: %d strip chips, want %d" % [scene, chips.size(), want])
		return false
	strip.show_chips(chips, -1, WorldView.owner_color(1))
	for i in SETTLE_FRAMES: await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = port.get_texture().get_image()
	if image.get_size() != SIZE * scale:
		_fail("%s is %s, not %s" % [path, image.get_size(), SIZE * scale])
		return false
	if LabCapture._blank(image):
		_fail("%s is blank" % path)
		return false
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	port.free()
	return true

# One queued unit per building, 42 % worked, set on the snapshot so the simulation stays untouched.
func _world(scene: String) -> Variant:
	var owner: int = SCENES[scene][0]
	var entries: Array = SCENES[scene][1]
	var sim := Simulation.new([], Vector2i(64, 64))
	sim.add_player(1, 20000)
	if owner != 1: sim.add_player(owner, 20000)
	Fixture.reveal(sim)
	var faction: String = (entries[0][0] as String).get_slice("_", 0)
	# Off screen; without it the heavy building's power need slows the strip's bars to warn.
	if faction != "frc": Fixture.add_completed(sim, owner, faction + "_power_plant", Vector2i(60, 14))
	var queues := {}
	var x: float = 26.5
	for entry: Array in entries:
		var id: int = Fixture.add_completed(sim, owner, entry[0], entry[1])
		if entry[2] == "": continue
		queues[id] = entry[2]
		if sim.spawn(owner, Vector2(x, 35.5), entry[2]) == -1:
			_fail("spawn of %s refused" % entry[2])
			return null
		x += 3.5
	var state: Dictionary = sim.snapshot()
	for found: Dictionary in state.buildings:
		if queues.has(found.id):
			var unit: String = queues[found.id]
			found.queue = [{"id": 900 + found.id, "kind": unit, "paid_cost": 0, "work": int(0.42 * Registry.kind(unit).ticks * 1000)}]
	return state

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("heavies_capture: ", message)
	quit(1)
