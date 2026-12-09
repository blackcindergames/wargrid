extends SceneTree

# P32 placement marks and P40's ghost body in the real match screen (ghost, band, ring, HUD line) at 1280x800 and 2x; one script for the base and slice trees.
const SimPump = preload("res://scripts/match/sim_pump.gd")
const Skirmish = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Offline = preload("res://scripts/match/offline_driver.gd")
const SIZE := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 2000
const GHOST := Vector2i(20, 20)
const ZOOM_NAMES := {-4: "063", -2: "079", 0: "1", 6: "2"}
# kind, footprint origin, expected site error ("" = a fine site)
const SCENES := {
	"free": ["usa_factory", GHOST, ""],
	"building": ["usa_factory", GHOST, "ground"],
	"rock": ["usa_factory", GHOST, "ground"],
	"own-unit": ["usa_factory", GHOST, "own_unit"],
	"heading": ["usa_factory", GHOST, "heading"],
	"hidden": ["usa_factory", GHOST, "hidden"],
	"edge": ["usa_factory", Vector2i(0, 20), "edge"],
	"supply": ["usa_supply_center", GHOST, "supply"],
	"defence": ["usa_defence", Vector2i(21, 21), ""],
	"fog": ["usa_factory", GHOST, Construction.NOT_SEEN],
	"ghost-free": ["usa_factory", GHOST, ""],
	"ghost-refused": ["usa_factory", GHOST, "ground"],
	"ghost-behind": ["usa_factory", GHOST, "ground"],
	"coral": ["usa_factory", GHOST, "heading"],
}

var _frames: int = 0
var _failed: bool = false
var _overlays := OverlayTests.new()
var _helper := BaseScene.new()
var _port: SubViewport
var _main: Node
var _saved: String = ""
var _begun: bool = false
var _builder: int = -1
var _scene: String = ""
var _only: String = ""

func _initialize() -> void:
	# Inline, so captures stay deterministic for pair looks now that a windowed run defaults to the worker.
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 2]:
		printerr("usage: godot --path game --script res://scripts/lab/placement_capture.gd -- OUTPUT_DIR [SHOT_NAME]")
		quit(1)
		return
	if args.size() == 2: _only = args[1]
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
	for scale: int in [1, 2]:
		for shot: Dictionary in _shots():
			if not _only.is_empty() and shot.name != _only: continue
			var path: String = directory.path_join(shot.name + ("-2x" if scale == 2 else "") + ".png")
			if not await _shoot(shot, scale, path): return
			print("saved ", path)
			count += 1
	if count == 0:
		_fail("no shot named %s" % _only)
		return
	print("PLACEMENT CAPTURE DONE %d shots" % count)
	quit(0)

func _shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for scene: String in SCENES: all.append({"scene": scene, "ground": "sand", "stop": 0})
	all.append({"scene": "defence", "ground": "sand", "stop": -4})
	for scene: String in ["free", "building"]:
		for ground: String in ["sand", "dark"]:
			for stop: int in ZOOM_NAMES:
				if ground != "sand" or stop != 0: all.append({"scene": scene, "ground": ground, "stop": stop})
	for scene: String in ["ghost-free", "ghost-refused", "ghost-behind", "coral"]:
		for ground: String in ["sand", "dark"]:
			for stop: int in [0, -4]:
				if ground != "sand" or stop != 0: all.append({"scene": scene, "ground": ground, "stop": stop})
	for shot: Dictionary in all: shot.name = "%s-%s-z%s" % [shot.scene, shot.ground, ZOOM_NAMES[shot.stop]]
	return all

func _shoot(shot: Dictionary, scale: int, path: String) -> bool:
	var kind: String = SCENES[shot.scene][0]
	var origin: Vector2i = SCENES[shot.scene][1]
	_scene = shot.scene
	# Scratch settings with the helper off, so the owner's files stay untouched and no card covers the map.
	_saved = _overlays._begin(false)
	_begun = true
	ProductionStrip.save_hint_seen()
	_port = BaseScene.sized_port(self, SIZE * scale, SIZE)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_main = await _overlays._scene(self, Skirmish, _port)
	_main.driver.adopt(_world(shot.scene))
	_main._reset_camera()
	_main._refresh()
	_main._view.set_biome(0 if shot.ground == "dark" else Palette.DEFAULT_BIOME)
	_main.snap_zoom(shot.stop)
	var footprint: Vector2i = Registry.kind(kind).footprint
	_main._camera.position = _main.clamp_camera(Iso.world_to_plane(Vector2(origin) + Vector2(footprint) / 2.0))
	_main._camera.force_update_scroll()
	_main.orders.selected_ids.assign([_builder])
	_main._refresh()
	_helper.build_key(_main, kind)
	await _settle()
	# As the match asks: the hover requests a preview, the next step answers it, a still pointer asks again.
	var pointer: Vector2 = Iso.world_to_plane(Vector2(origin) + Vector2(0.25, 0.25))
	_helper.hover(_main, pointer)
	BaseScene.tick(_main)
	BaseScene.tick(_main)
	_helper.hover(_main, pointer)
	_main._show_esc_chip()
	await _settle()
	var problem: String = _problem(shot.scene, kind, origin)
	if not problem.is_empty():
		_fail("%s: %s" % [shot.name, problem])
		return false
	var image: Image = _port.get_texture().get_image()
	if image.get_size() != SIZE * scale:
		_fail("%s is %s, not %s" % [path, image.get_size(), SIZE * scale])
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

func _settle() -> void:
	if _scene == "coral":
		# As coral_capture.gd: offline colours for four seats, and no "You vs ..." start line.
		Palette.set_relation_colours(1, [1, 2, 1, 2])
		_main.driver.first_note.tick = -Offline.START_LINE_TICKS
	for i in SETTLE_FRAMES: await process_frame
	await RenderingServer.frame_post_draw

# Fields P32 added are read only when present, so the base tree's answer passes on what it has.
func _problem(scene: String, kind: String, origin: Vector2i) -> String:
	var cause: String = SCENES[scene][2]
	var answer: Dictionary = _main.orders._answer
	if _main.orders._placement_kind != kind: return "not placing %s" % kind
	if answer.get("origin") != origin: return "no answer for %s, got %s" % [origin, answer]
	if answer.ok != cause.is_empty(): return "ok %s for cause '%s'" % [answer.ok, cause]
	if answer.get("site_error", cause) != cause: return "site_error '%s', want '%s'" % [answer.site_error, cause]
	var reason: Variant = _main.hud.get("placement_reason")
	if reason != null and (reason as String).is_empty() != cause.is_empty(): return "hover reason '%s' for cause '%s'" % [reason, cause]
	var view: Node = _main._view
	if view.has_method("placement_bands") and view.placement_bands().is_empty() == (scene == "supply"): return "bands %s" % [view.placement_bands()]
	if view.has_method("placement_ring") and view.placement_ring().is_empty() == (scene == "defence"): return "ring %s" % [view.placement_ring()]
	if view.has_method("placement_body") and view.placement_body().get("kind") != kind: return "body %s" % [view.placement_body()]
	return ""

# The builder lights the ghost's ground, except in the fog scene; the base sits far below it, so the scenes differ only near the ghost.
func _world(scene: String) -> Simulation:
	if scene == "coral": return _coral_world()
	var rock: Array[Vector2i] = []
	if scene == "rock":
		for cell: Vector2i in [Vector2i(19, 22), Vector2i(20, 22), Vector2i(21, 22), Vector2i(19, 23), Vector2i(20, 23), Vector2i(21, 23)]: rock.append(cell)
	var sim := Simulation.new(rock, Vector2i(48, 48))
	sim.add_player(1, 20000)
	sim.add_player(3, 20000)
	_builder = sim.spawn(1, Vector2(24.5, 38.5) if scene == "fog" else Vector2(SCENES[scene][1]) + Vector2(5.5, 6.5), "usa_builder")
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(30, 40))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(34, 40))
	match scene:
		"building": Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(22, 20))
		"own-unit": sim.spawn(1, Vector2(22.5, 22.5), "usa_tank")
		"heading": _send_to(sim, 1, Vector2(21.5, 21.5))
		"hidden": _send_to(sim, 3, Vector2(21.5, 21.5))
		"supply": sim.add_supply_source(Vector2i(23, 20), 200)
		"ghost-free": sim.spawn(1, Vector2(21.5, 18.5), "usa_tank")
		"ghost-refused":
			Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(22, 20))
			sim.spawn(1, Vector2(20.5, 21.5), "usa_tank")
		"ghost-behind":
			Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(22, 20))
			# One cell behind the back corner, where a tall body covers it on screen, and one beside the spot.
			sim.spawn(1, Vector2(19.2, 19.2), "usa_tank")
			sim.spawn(1, Vector2(18.5, 22.5), "usa_tank")
	sim.step()
	return sim if scene == "fog" else Fixture.reveal(sim)

# coral_capture.gd's spot, so the slice pairs with the coral-lightness pictures crop for crop.
func _coral_world() -> Simulation:
	var sim := Simulation.new([], Vector2i(48, 48))
	for player in range(1, 5): sim.add_player(player, 20000, "human", 2 - player % 2)
	_builder = sim.spawn(1, Vector2(GHOST) + Vector2(5.5, 6.5), "usa_builder")
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(30, 40))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(34, 40))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(22, 22))
	_send_to(sim, 1, Vector2(20.5, 20.5))
	for seat: Array in [[2, Vector2i(40, 4)], [3, Vector2i(4, 40)], [4, Vector2i(4, 4)]]: Fixture.add_completed(sim, seat[0], "usa_power_plant", seat[1])
	for unit: Array in [
		[1, Vector2(18.5, 23.5), "usa_tank"], [1, Vector2(17.5, 22.5), "usa_rifle_infantry"],
		[3, Vector2(18.5, 18.5), "usa_tank"], [2, Vector2(26.5, 22.5), "usa_tank"],
		[2, Vector2(26.5, 23.5), "usa_rifle_infantry"], [4, Vector2(21.5, 26.5), "usa_tank"]]:
		if sim.spawn(unit[0], unit[1], unit[2]) == -1: _fail("%s refused at %s" % [unit[2], unit[1]])
	if not sim.start_match([1, 2, 3, 4]).ok: _fail("match did not start")
	sim.step()
	return Fixture.reveal(sim)

static func _send_to(sim: Simulation, owner: int, target: Vector2) -> void:
	var tank: int = sim.spawn(owner, Vector2(31.5, 21.5), "usa_tank")
	Fixture.send(sim, {"type": "move", "player": owner, "entity_ids": [tank], "target": [target.x, target.y]})

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("placement_capture: ", message)
	if _begun: _overlays._end(_saved)
	quit(1)
