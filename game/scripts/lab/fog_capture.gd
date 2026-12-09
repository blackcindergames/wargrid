extends SceneTree

const SimPump = preload("res://scripts/match/sim_pump.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const MapData = preload("res://scripts/simulation/map_data.gd")
const SkirmishScene = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")

const MAP := "res://data/maps/dry_wells.json"
const FACTIONS := {1: "usa", 2: "china"}
# Three minutes in: both bases are up and the first units walk out.
const TICKS: int = 5400
const WINDOW := Vector2i(1280, 720)
const FRAME_CAP: int = 2000

var _overlays := OverlayTests.new()
var _port: SubViewport
var _main: Node
var _saved: String = ""
var _begun: bool = false
var _frames: int = 0
var _failed: bool = false

func _initialize() -> void:
	# Inline, so captures stay deterministic for pair looks now that a windowed run defaults to the worker.
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path():
		printerr("usage: godot --path game --script res://scripts/lab/fog_capture.gd -- /ABSOLUTE/OUTPUT_DIR")
		quit(1)
		return
	process_frame.connect(func() -> void:
		_frames += 1
		if _frames > FRAME_CAP: _fail("frame cap %d reached" % FRAME_CAP))
	_run(args[0])

func _run(directory: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	var sim: RefCounted = Skirmish.create(true, "human", FACTIONS, MAP)
	while sim.tick() < TICKS:
		Skirmish.issue_opponents(sim, [1, 2])
		sim.step()
		if sim.tick() % 600 == 0: await process_frame
	_saved = _overlays._begin(false)
	ProductionStrip.save_hint_seen()
	_begun = true
	_port = BaseScene.sized_port(self, WINDOW, WINDOW)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_main = await _overlays._scene(self, SkirmishScene, _port)
	_main.driver.adopt(sim)
	_main._refresh()
	var own := Vector2(MapData.start_cell(sim.map_data(), 1))
	var size: Array = sim.map_data().size
	_main.snap_zoom(-6)
	_main._camera.position = Iso.world_to_plane(own.lerp(Vector2(size[0], size[1]) / 2.0, 0.35))
	_main._view.blend(1.0)
	for shot: Array in [["b055-soft", 0.55], ["b065-soft", 0.65], ["b075-soft", 0.75]]:
		while not is_equal_approx(_main._view.fog.brightness, shot[1]): _main.fog_key(KEY_F5)
		if not await _save(directory.path_join(shot[0] + ".png")): return
	while not is_equal_approx(_main._view.fog.brightness, 0.65): _main.fog_key(KEY_F5)
	_main.fog_key(KEY_F6)
	if not await _save(directory.path_join("b065-hard.png")): return
	_main.fog_key(KEY_F6)
	_main.fog_key(KEY_F7)
	BaseScene.publish(_main)
	_main._view.blend(1.0)
	if not await _save(directory.path_join("b065-soft-bot-view.png")): return
	_close()
	print("FOG CAPTURE DONE tick %d" % sim.tick())
	quit(0)

func _save(path: String) -> bool:
	for i in 3: await process_frame
	var image: Image = _port.get_texture().get_image()
	if LabCapture._blank(image):
		_fail("%s is blank" % path)
		return false
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	return true

func _close() -> void:
	if is_instance_valid(_port): _port.free()
	if _begun: _overlays._end(_saved)
	_begun = false

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("fog_capture: ", message)
	_close()
	quit(1)
