extends SceneTree

# Stall-notice round: each wording on the surface it would use (the HUD notice, or the freeze card's body) in the real
# match screen at 1280x800; the lines are lab text only, the game shows none of them yet.
const Skirmish = preload("res://scenes/skirmish.tscn")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SIZE := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 600
# The reason the pump records when it abandons a job (sim_pump.gd _watch), so the freeze card is the one a stall shows.
const STALL_REASON := "stall: job at tick %d ran over %d frames"
# name, surface ("notice" or "freeze"), text ("" = today's)
const SHOTS: Array[Array] = [
	["notice-none", "notice", ""],
	["notice-b", "notice", "Game running slow"],
	["notice-c", "notice", "Falling behind: the match runs slower than real time"],
	["notice-d", "notice", "This computer can't keep up: the match runs slower, orders still count"],
	["notice-e", "notice", "Match running slow: your orders still count"],
	["freeze-today", "freeze", ""],
	["freeze-stall", "freeze", "The game stopped responding and cannot continue. Please copy the report and send it to us."],
	["freeze-froze", "freeze", "The match froze and cannot continue. Please copy the report and send it to us."],
]

var _frames: int = 0
var _failed: bool = false
var _overlays := OverlayTests.new()
var _port: SubViewport
var _main: Node
var _saved: String = ""
var _begun: bool = false
var _tanks: Array[int] = []

func _initialize() -> void:
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/stall_capture.gd -- OUTPUT_DIR")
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
	for shot: Array in SHOTS:
		var path: String = directory.path_join(shot[0] + ".png")
		if not await _shoot(shot[1], shot[2], path): return
		print("saved ", path)
	print("STALL CAPTURE DONE %d shots" % SHOTS.size())
	quit(0)

func _shoot(surface: String, text: String, path: String) -> bool:
	_saved = _overlays._begin(false)
	_begun = true
	ProductionStrip.save_hint_seen()
	_port = BaseScene.sized_port(self, SIZE, SIZE)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_main = await _overlays._scene(self, Skirmish, _port)
	_main.driver.adopt(_world())
	_main._reset_camera()
	_main.snap_zoom(0)
	_main._camera.position = _main.clamp_camera(Iso.world_to_plane(Vector2(22.0, 22.0)))
	_main._camera.force_update_scroll()
	_main.orders.selected_ids.assign(_tanks)
	if surface == "freeze":
		_main.driver._failure = STALL_REASON % [_main.driver.current().tick + 1, SimPump.STALL_FRAMES]
		_main._clear_on_first_failure()
	_main._refresh()
	_main._show_esc_chip()
	# Mid-match: the opening fog line has long faded.
	_main.hud._group_line.visible = false
	# The same call a refresh makes, for every shot so the minimap matches; a notice shot carries the line the driver would return.
	var selection: Dictionary = _main._hud_selection()
	if surface == "notice": selection.notice = text
	_main.hud.update_hud(_main.shown_state, selection, _main.view_player, _main.local_player)
	if surface == "freeze" and not text.is_empty(): _main._result_panel._body.text = text
	for i in SETTLE_FRAMES: await process_frame
	await RenderingServer.frame_post_draw
	var problem: String = _problem(surface, text)
	if not problem.is_empty():
		_fail("%s: %s" % [path.get_file(), problem])
		return false
	var image: Image = _port.get_texture().get_image()
	if image.get_size() != SIZE:
		_fail("%s is %s, not %s" % [path, image.get_size(), SIZE])
		return false
	if LabCapture._blank(image):
		_fail("%s is blank" % path)
		return false
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	_port.free()
	_overlays._end(_saved)
	_begun = false
	return true

func _problem(surface: String, text: String) -> String:
	var notice: Control = _main.hud._notice
	var card: Control = _main._result_panel
	if _main.hud._group_line.visible: return "fog line shown"
	if surface == "notice":
		if card.visible: return "result panel shown"
		if notice.visible == text.is_empty(): return "notice visible %s for '%s'" % [notice.visible, text]
		if not text.is_empty() and _main.hud._notice_text.text != text: return "notice reads '%s'" % _main.hud._notice_text.text
		return ""
	if not _main.frozen(): return "not frozen"
	if not card.visible: return "freeze card hidden"
	if notice.visible: return "notice over the freeze card"
	return ""

# Your base mid-match with three tanks selected and an enemy building far off, so no defeat or start line shows.
func _world() -> Simulation:
	var sim := Simulation.new([], Vector2i(48, 48))
	sim.add_player(1, 20000, "human", 1)
	sim.add_player(2, 20000, "human", 2)
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(16, 16))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(23, 16))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(16, 23))
	Fixture.add_completed(sim, 2, "usa_power_plant", Vector2i(42, 42))
	_tanks.clear()
	for spot: Vector2 in [Vector2(24.5, 23.5), Vector2(25.5, 23.5), Vector2(24.5, 24.5)]:
		var id: int = sim.spawn(1, spot, "usa_tank")
		if id == -1: _fail("tank refused at %s" % spot)
		_tanks.append(id)
	for spot: Vector2 in [Vector2(22.5, 25.5), Vector2(23.5, 26.5)]:
		if sim.spawn(1, spot, "usa_rifle_infantry") == -1: _fail("rifleman refused at %s" % spot)
	if not sim.start_match([1, 2]).ok: _fail("match did not start")
	sim.step()
	return Fixture.reveal(sim)

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("stall_capture: ", message)
	if _begun: _overlays._end(_saved)
	quit(1)
