extends SceneTree

# Attack-mark lab: the attack-move mark variants A to D2 in the real match screen at 2560 x 1600 (1280 x 800 logical):
# three tanks on sand, grey and dark ground, a rapid move / attack-move sequence and a crowded fight, one anchor each.
const Skirmish = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const MapMarks = preload("res://scripts/presentation/map_marks.gd")
const FogLayer = preload("res://scripts/presentation/fog_layer.gd")
const SIZE := Vector2i(1280, 800)
const SCALE: int = 2
const SETTLE_FRAMES: int = 4
const SHOT_FRAME_CAP: int = 600
const ZOOM_NAMES := {0: "1", -4: "063"}
const CLICK := Vector2(24.5, 20.5)
const TANKS: Array[Vector2] = [Vector2(21.5, 23.5), Vector2(22.5, 22.5), Vector2(22.5, 23.5)]
const GROUNDS: Array[String] = ["sand", "grey", "dark"]
const AGES: Array[int] = [0, 150, 250]
# Four clicks within a second, each about a cell from the last: [ms, order, point].
const RAPID: Array = [[0, "move", Vector2(24.5, 20.5)], [250, "attack_move", Vector2(25.5, 20.5)], [500, "move", Vector2(25.0, 21.5)], [750, "attack_move", Vector2(24.0, 19.5)]]
const RAPID_FRAMES: Array[int] = [0, 120, 250, 370, 500, 620, 750, 870]
# Thirty own tanks already trading shots with twelve enemy tanks around the click when the attack-move goes out.
const CROWD_FIGHT_TICKS: int = 90
const ENEMY: int = 3

var _frames: int = 0
var _failed: bool = false
var _overlays := OverlayTests.new()
var _port: SubViewport
var _main: Node
var _saved: String = ""
var _begun: bool = false
var _only: String = ""

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 2] or (args.size() == 2 and not args[1].begins_with("--only=")):
		printerr("usage: godot --path game --script res://scripts/lab/attack_mark_capture.gd -- OUTPUT_DIR [--only=NAME_PREFIX]")
		quit(1)
		return
	if args.size() == 2: _only = args[1].trim_prefix("--only=")
	process_frame.connect(_watch)
	_run(args[0])

func _watch() -> void:
	_frames += 1
	if _frames > SHOT_FRAME_CAP: _fail("frame cap %d reached in one shot" % SHOT_FRAME_CAP)

func _run(directory: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	RenderingServer.set_default_clear_color(Palette.CANVAS)
	var count: int = 0
	for shot: Dictionary in shots():
		if not shot.name.begins_with(_only): continue
		var path: String = directory.path_join(shot.name + ".png")
		if not await _shoot(shot, path): return
		print("saved ", path)
		count += 1
	if count == 0:
		_fail("no shot starts with %s" % _only)
		return
	print("ATTACK MARK CAPTURE DONE %d shots" % count)
	quit(0)

static func shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for variant: String in MapMarks.ATTACK_MARKS:
		for stop: int in ZOOM_NAMES:
			for ground: String in GROUNDS:
				for age: int in AGES: all.append(_shot(variant, "attack", ground, age, stop))
			for age: int in RAPID_FRAMES: all.append(_shot(variant, "rapid", "sand", age, stop))
			for age: int in [0, 150]: all.append(_shot(variant, "crowd", "sand", age, stop))
	return all

static func _shot(variant: String, scene: String, ground: String, age: int, stop: int) -> Dictionary:
	var parts: Array[String] = [variant.to_lower(), scene, ground if scene == "attack" else "", "%dms" % age, "z" + ZOOM_NAMES[stop]]
	var name: String = "-".join(PackedStringArray(parts.filter(func(part: String) -> bool: return not part.is_empty())))
	return {"variant": variant, "scene": scene, "ground": ground, "age": age, "stop": stop, "name": name}

func _shoot(shot: Dictionary, path: String) -> bool:
	_frames = 0
	# Scratch settings with the helper off, so the owner's files stay untouched and no card covers the map.
	_saved = _overlays._begin(false)
	_begun = true
	ProductionStrip.save_hint_seen()
	_port = BaseScene.sized_port(self, SIZE * SCALE, SIZE)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_main = await _overlays._scene(self, Skirmish, _port)
	var units: Array[int] = []
	_main.driver.adopt(_world(shot.scene, units))
	if _failed: return false
	_main._reset_camera()
	_main._refresh()
	var view: Node = _main._view
	# Through the F8 path, so the corner label names the variant drawn.
	for i in MapMarks.ATTACK_MARKS.size():
		if view.attack_mark != shot.variant: _main.cycle_attack_mark()
	if view.attack_mark != shot.variant:
		_fail("%s: F8 never reached %s" % [shot.name, shot.variant])
		return false
	_set_ground(view, shot.ground)
	_main.snap_zoom(shot.stop)
	_main._camera.position = _main.clamp_camera(Iso.world_to_plane(_focus(shot.scene)))
	_main._camera.force_update_scroll()
	_main.orders.selected_ids.assign(units)
	_main._refresh()
	if shot.scene == "crowd":
		for i in CROWD_FIGHT_TICKS: BaseScene.tick(_main)
	var started: int = Time.get_ticks_usec()
	var now_ms: int = 0
	var last: String = ""
	for click: Array in _clicks(shot.scene):
		if click[0] > shot.age: break
		_advance(click[0] - now_ms)
		now_ms = click[0]
		view.mark_clock_usec = started + now_ms * 1000
		_main._submit({"type": click[1], "entity_ids": units.duplicate(), "target": [click[2].x, click[2].y]})
		last = click[1]
	_advance(shot.age - now_ms)
	_main._refresh()
	view.blend(1.0)
	for i in SETTLE_FRAMES:
		await process_frame
		view.mark_clock_usec = started + shot.age * 1000
		view._arrival_layer.queue_redraw()
	await RenderingServer.frame_post_draw
	var hint: Dictionary = view.order_hint(started + shot.age * 1000)
	if hint.is_empty() or hint.attack != (last == "attack_move"):
		_fail("%s: expected a live %s hint, got %s" % [shot.name, last, hint])
		return false
	var anchor: Vector2 = view.get_global_transform_with_canvas() * Iso.world_to_plane(CLICK)
	print("CLICK %s %.1f %.1f" % [shot.name, anchor.x * SCALE, anchor.y * SCALE])
	if shot.scene == "crowd": print("CROWD %s effects %d" % [shot.name, view._visuals.effects().size() if view._visuals != null else -1])
	return _save(path)

func _clicks(scene: String) -> Array:
	return RAPID if scene == "rapid" else [[0, "attack_move", CLICK]]

func _advance(ms: int) -> void:
	for i in roundi(ms * 30 / 1000.0): BaseScene.tick(_main)

# Dark is sand under the shipped fog (brightness 0.55): the darkest ground a shipped map draws; the grey biome is on none.
static func _set_ground(view: Node, ground: String) -> void:
	match ground:
		"grey": view.set_biome(0)
		"dark": view.set_ground_colors(Palette.ground_set(Palette.SAND.darkened(1.0 - FogLayer.BRIGHTNESS[0])))
		_: view.set_biome(Palette.DEFAULT_BIOME)

func _focus(scene: String) -> Vector2:
	return CLICK + (Vector2(-3, 0) if scene == "crowd" else Vector2(-1, 1))

func _save(path: String) -> bool:
	var image: Image = _port.get_texture().get_image()
	if image.get_size() != SIZE * SCALE:
		_fail("%s is %s, not %s" % [path, image.get_size(), SIZE * SCALE])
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

func _world(scene: String, units: Array[int]) -> Simulation:
	var sim := Simulation.new([], Vector2i(48, 48))
	sim.add_player(1, 20000)
	sim.add_player(ENEMY, 20000)
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(30, 40))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(34, 40))
	if scene == "crowd":
		for x in 3:
			for y in 4: _spawn(sim, ENEMY, Vector2(25.5 + x, 18.5 + y), [])
	for spot: Vector2 in _spots(scene): _spawn(sim, 1, spot, units)
	sim.step()
	return Fixture.reveal(sim)

func _spawn(sim: Simulation, owner: int, spot: Vector2, ids: Array[int]) -> void:
	var id: int = sim.spawn(owner, spot, "usa_tank")
	if id == -1: _fail("tank refused at %s" % spot)
	ids.append(id)

# Crowd: six by five tanks one per cell, the front column four cells short of the enemy block.
static func _spots(scene: String) -> Array[Vector2]:
	if scene != "crowd": return TANKS
	var spots: Array[Vector2] = []
	for x in 6:
		for y in 5: spots.append(Vector2(15.5 + x, 18.5 + y))
	return spots

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("attack_mark_capture: ", message)
	if _begun: _overlays._end(_saved)
	quit(1)
