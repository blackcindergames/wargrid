extends SceneTree

# P35 pair look: move, attack-move and rally chevrons by age, and the quiet destination mark, in the real match screen
# at 1280x800 and 2x, or the gate shots at one BaseScene.HUD_SIZES window; one script for the base and slice trees.
const Skirmish = preload("res://scenes/skirmish.tscn")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SIZE := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 2000
const RETAKES: int = 5
const ZOOM_NAMES := {0: "1", -4: "063"}
const CLICK := Vector2(24.5, 20.5)
# Two tanks in a row and one below between them, about four tank widths left of the click, as the picked sheet draws them.
const TANKS: Array[Vector2] = [Vector2(21.5, 23.5), Vector2(22.5, 22.5), Vector2(22.5, 23.5)]
const FACTORY := Vector2i(18, 22)
# En route: the order has reached the units and the chevrons are gone.
const EN_ROUTE_MS: int = 500

var _frames: int = 0
var _failed: bool = false
var _overlays := OverlayTests.new()
var _port: SubViewport
var _main: Node
var _saved: String = ""
var _begun: bool = false
var _only: String = ""
var _drawn_at: int = 0
# [window, logical, name suffix] per pass
var _passes: Array[Array] = [[SIZE, SIZE, ""], [SIZE * 2, SIZE, "-2x"]]
var _gate: bool = false

func _initialize() -> void:
	# Inline, so captures stay deterministic for pair looks now that a windowed run defaults to the worker.
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not _options(args.slice(1)):
		printerr("usage: godot --path game --script res://scripts/lab/orders_capture.gd -- OUTPUT_DIR [--only=SHOT_NAME] [--size=WIDTHxHEIGHT]")
		quit(1)
		return
	process_frame.connect(_watch)
	_run(args[0])

# --size names a BaseScene.HUD_SIZES window: one pass at its logical size, gate shots only.
func _options(options: PackedStringArray) -> bool:
	for option: String in options:
		if option.begins_with("--only="):
			_only = option.trim_prefix("--only=")
			continue
		if not option.begins_with("--size="): return false
		var rows: Array = BaseScene.HUD_SIZES.filter(func(row: Array) -> bool: return "%dx%d" % [row[0].x, row[0].y] == option.trim_prefix("--size="))
		if rows.is_empty(): return false
		_passes = [[rows[0][0], rows[0][1], ""]]
		_gate = true
	return true

func _gate_shot(shot: Dictionary) -> bool:
	return shot.scene == "quiet" or (shot.scene == "move" and shot.age in [0, 150])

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
	for pass_size: Array in _passes:
		for shot: Dictionary in _shots():
			if not _only.is_empty() and shot.name != _only: continue
			if _gate and not _gate_shot(shot): continue
			var path: String = directory.path_join(shot.name + pass_size[2] + ".png")
			if not await _shoot(shot, pass_size, path): return
			print("saved ", path)
			count += 1
	if count == 0:
		_fail("no shot named %s" % _only)
		return
	print("ORDERS CAPTURE DONE %d shots" % count)
	quit(0)

func _shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for ground: String in ["sand", "grey"]:
		for age: int in [0, 150, 250, 400]: all.append({"scene": "move", "ground": ground, "age": age, "tag": "%dms" % age})
	for scene: String in ["attack-move", "rally"]:
		for age: int in [0, 150]: all.append({"scene": scene, "ground": "sand", "age": age, "tag": "%dms" % age})
	for ground: String in ["sand", "grey"]:
		for destinations: String in ["off", "on"]: all.append({"scene": "quiet", "ground": ground, "age": EN_ROUTE_MS, "tag": "dest-" + destinations})
	all.append({"scene": "group100", "ground": "sand", "age": EN_ROUTE_MS, "tag": ""})
	var shots: Array[Dictionary] = []
	for shot: Dictionary in all:
		for stop: int in ZOOM_NAMES:
			var zoomed: Dictionary = shot.duplicate()
			zoomed.stop = stop
			var parts: Array = [shot.scene, shot.ground, shot.tag, "z" + ZOOM_NAMES[stop]]
			zoomed.name = "-".join(PackedStringArray(parts.filter(func(part: String) -> bool: return not part.is_empty())))
			shots.append(zoomed)
	return shots

func _shoot(shot: Dictionary, pass_size: Array, path: String) -> bool:
	var window: Vector2i = pass_size[0]
	var logical: Vector2i = pass_size[1]
	var scale: float = float(window.x) / logical.x
	var suffix: String = pass_size[2]
	# Scratch settings with the helper off, so the owner's files stay untouched and no card covers the map.
	_saved = _overlays._begin(false)
	_begun = true
	ProductionStrip.save_hint_seen()
	_port = BaseScene.sized_port(self, window, logical)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_main = await _overlays._scene(self, Skirmish, _port)
	var units: Array[int] = []
	var factory: Array[int] = [-1]
	_main.driver.adopt(_world(shot.scene, units, factory))
	if _failed: return false
	_main._reset_camera()
	_main._refresh()
	var view: Node = _main._view
	view.set_biome(0 if shot.ground == "grey" else Palette.DEFAULT_BIOME)
	view.set_show_destinations(shot.tag == "dest-on")
	_main.snap_zoom(shot.stop)
	_main._camera.position = _main.clamp_camera(Iso.world_to_plane(_focus(shot.scene)))
	_main._camera.force_update_scroll()
	view._arrival_layer.draw.connect(func() -> void: _drawn_at = Time.get_ticks_usec())
	var clock: bool = "mark_clock_usec" in view
	var started: int = Time.get_ticks_usec()
	if clock: view.mark_clock_usec = started
	_order(shot.scene, units, factory[0])
	for i in int(shot.age * 30 / 1000): BaseScene.tick(_main)
	_main._refresh()
	view.blend(1.0)
	var drawn: float = await _settle(shot, clock, started)
	for retake in RETAKES:
		if clock or shot.age not in [0, 400] or absf(drawn - shot.age) <= 20.0: break
		print("RETAKE %s drawn at %.1f ms" % [shot.name, drawn])
		drawn = await _settle(shot, clock, started)
	if not clock and shot.age in [0, 400] and absf(drawn - shot.age) > 20.0:
		_fail("%s drawn at %.1f ms after %d retakes" % [shot.name, drawn, RETAKES])
		return false
	print("AGE %s%s drawn %.1f ms (target %d)" % [shot.name, suffix, drawn, shot.age])
	var problem: String = _problem(shot, units)
	if not problem.is_empty():
		_fail("%s: %s" % [shot.name, problem])
		return false
	var click: Vector2 = view.get_global_transform_with_canvas() * Iso.world_to_plane(CLICK)
	print("CLICK %s%s %.1f %.1f" % [shot.name, suffix, click.x * scale, click.y * scale])
	_print_tank(shot, scale, suffix, view, units)
	return _save(path, window)

# Base has no mark clock: each settle frame re-stamps the hint to the wanted age, and the last draw's wall time gives the drawn age.
func _settle(shot: Dictionary, clock: bool, started: int) -> float:
	var restamp: int = 0
	for i in SETTLE_FRAMES:
		await process_frame
		if clock:
			_main._view.mark_clock_usec = started + shot.age * 1000
		else:
			restamp = Time.get_ticks_usec() - shot.age * 1000
			_main._view.add_hint(CLICK, restamp)
		_main._view._arrival_layer.queue_redraw()
	await RenderingServer.frame_post_draw
	return float(shot.age) if clock else (_drawn_at - restamp) / 1000.0

func _focus(scene: String) -> Vector2:
	return CLICK + (Vector2(-4, 1) if scene == "group100" else Vector2(-1, 1))

func _order(scene: String, units: Array[int], factory: int) -> void:
	if scene == "rally":
		_main.orders.select_producer(factory, false)
		_main._submit({"type": "set_rally", "building_id": factory, "target": [CLICK.x, CLICK.y]})
		return
	_main.orders.selected_ids.assign(units)
	_main._refresh()
	_main._submit({"type": "attack_move" if scene == "attack-move" else "move", "entity_ids": units.duplicate(), "target": [CLICK.x, CLICK.y]})

func _problem(shot: Dictionary, units: Array[int]) -> String:
	var hints: Array = _main._view.hints()
	if shot.age == 0 and (hints.is_empty() or Vector2(hints[0].point) != CLICK): return "no hint at the click: %s" % [hints]
	if shot.age < EN_ROUTE_MS: return ""
	var rows: RefCounted = _main.shown_state.units
	var en_route: int = 0
	for id: int in units:
		var i: int = rows.index_of(id)
		if i != -1 and (rows.flags[i] & ViewRows.ORDERED) != 0: en_route += 1
		elif i != -1: print("IDLE %s %d at (%.2f, %.2f), %.2f cells from the click" % [shot.name, id, rows.x[i], rows.y[i], Vector2(rows.x[i], rows.y[i]).distance_to(CLICK)])
	print("EN ROUTE %s %d/%d" % [shot.name, en_route, units.size()])
	# The group's front tanks may already stand on their slots.
	if en_route < (1 if shot.scene == "group100" else units.size()): return "%d of %d units en route" % [en_route, units.size()]
	if "drawn_destination_marks" in _main._view: print("QUIET %s %d segments" % [shot.name, (_main._view.drawn_destination_marks as PackedVector2Array).size()])
	return ""

# The middle tank's screen box from its pick extent, for the picked crops' scale.
func _print_tank(shot: Dictionary, scale: float, suffix: String, view: Node, units: Array[int]) -> void:
	if shot.scene != "move" or shot.age != 0: return
	var rows: RefCounted = _main.shown_state.units
	var i: int = rows.index_of(units[2])
	var box: Rect2 = view._vehicle_bounds("usa_tank", Vector2(rows.x[i], rows.y[i]))
	var transform: Transform2D = view.get_global_transform_with_canvas()
	print("TANK %s%s %.1f %.1f %.1f %.1f" % [shot.name, suffix,(transform * box.position).x * scale, (transform * box.position).y * scale, (transform * box.end).x * scale, (transform * box.end).y * scale])

func _save(path: String, window: Vector2i) -> bool:
	var image: Image = _port.get_texture().get_image()
	if image.get_size() != window:
		_fail("%s is %s, not %s" % [path, image.get_size(), window])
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

func _world(scene: String, units: Array[int], factory: Array[int]) -> Simulation:
	var sim := Simulation.new([], Vector2i(48, 48))
	sim.add_player(1, 20000)
	sim.add_player(3, 20000)
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(30, 40))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(34, 40))
	if scene == "rally": factory[0] = Fixture.add_completed(sim, 1, "usa_factory", FACTORY)
	for spot: Vector2 in _spots(scene):
		var id: int = sim.spawn(1, spot, "usa_tank")
		if id == -1: _fail("tank refused at %s" % spot)
		units.append(id)
	sim.step()
	return Fixture.reveal(sim)

# A hundred tanks one per cell in a ten by ten block left of the click.
func _spots(scene: String) -> Array[Vector2]:
	if scene == "rally": return []
	if scene != "group100": return TANKS
	var spots: Array[Vector2] = []
	for x in 10:
		for y in 10: spots.append(Vector2(13.5 + x, 21.5 + y))
	return spots

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("orders_capture: ", message)
	if _begun: _overlays._end(_saved)
	quit(1)
