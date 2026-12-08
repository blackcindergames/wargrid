extends SceneTree

# P39 cursor round: each candidate cursor drawn into a match frame beside a unit, on sand and grey ground, at 1x, 2x and 1920x1080.
# Kenney's Cursor Pack (CC0) is read from /kenney, mounted read-only; no Kenney file enters game/.
const Skirmish = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
# window: [window size, logical size, cursor file scale (1: the 32 px files, 2: the 64 px ones)]
# A system cursor keeps its pixel size, so at 1920x1080 it stays 32 px while the map grows 1.5x.
const WINDOWS := {
	"1x": [Vector2i(1280, 800), Vector2i(1280, 800), 1],
	"2x": [Vector2i(2560, 1600), Vector2i(1280, 800), 2],
	"1080": [Vector2i(1920, 1080), Vector2i(1280, 720), 1],
}
# One crop for every shot, so flipping between options and steps never jumps.
const CROP := Vector2i(480, 300)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 4000
const KENNEY := "/kenney/PNG"
const KENNEY_STYLE := {"a": "Basic", "b": "Outline"}
const CENTRE := Vector2(21.5, 21.0)
const OWN := Vector2(20.5, 21.5)
const OTHER_OWN := Vector2(18.5, 21.5)
const ENEMY := Vector2(23.5, 19.5)
const GROUND := Vector2(20.5, 18.5)
const ROCKS: Array[Vector2i] = [Vector2i(22, 23), Vector2i(23, 23), Vector2i(22, 24), Vector2i(23, 24)]
const ROCK := Vector2(23.0, 24.0)
# Far right of the main crop, so the main shots stay as they were; the pile shots centre on it.
const PILE_ORIGIN := Vector2i(28, 8)
const PILE_CENTRE := Vector2(30.0, 10.5)
const PILE_WATCHER := Vector2(26.5, 12.5)
# Units draw above their ground point; the pointer sits on the body.
const BODY_LIFT := Vector2(0, -6)
const PAN_RADIUS := Vector2(170, 105)
const PAN_DIRECTIONS := {"n": Vector2(0, -1), "ne": Vector2(1, -1), "e": Vector2(1, 0), "se": Vector2(1, 1), "s": Vector2(0, 1), "sw": Vector2(-1, 1), "w": Vector2(-1, 0), "nw": Vector2(-1, -1)}
# The summary row: the five cursors of one set side by side, offsets from the crop centre.
const ROW: Array[String] = ["attack", "move", "cannot-move", "select", "pan"]
const ROW_Y: float = -100.0
const ROW_STEP: float = 60.0
# step: Kenney file, the hotspot as a share of the glyph's drawn box
const STEPS := {
	"attack": ["target_round_b", Vector2(0.5, 0.5)],
	"move": ["arrow_s", Vector2(0.5, 1.0)],
	"cannot-move": ["disabled", Vector2(0.5, 0.5)],
	"select": ["pointer_c", Vector2(0.0, 0.0)],
	"pan": ["navigation_%s", Vector2(0.5, 0.5)],
}

# Draws the cursors on top of the match in logical pixels; `size` maps the C shapes to the cursor's pixel size.
class CursorLayer extends Node2D:
	const MapMarks = preload("res://scripts/presentation/map_marks.gd")
	# The Wargrid-drawn option's starting values, listed in the round as nobody-picked.
	const WHITE := Color(1, 1, 1)
	const EDGE := Color(14.0 / 255.0, 18.0 / 255.0, 22.0 / 255.0)
	const LINE: float = 2.5
	const EDGE_LINE: float = 4.5
	const FILL_EDGE: float = 3.0
	# The map's attack reticle at 1.5 times its size.
	const RETICLE_SCALE: float = 1.5
	const RING: float = 9.0
	const DOT: float = 2.0
	const POINTER: Array[Vector2] = [Vector2(0, 0), Vector2(0, 20), Vector2(5.5, 14.5), Vector2(14, 14)]
	const POINTER_MIDDLE := Vector2(7, 10)
	const CHEVRON_TIP: float = 9.0
	const CHEVRON_BACK: float = 6.0
	const CHEVRON_HALF: float = 6.5
	const CHEVRON_NOTCH: float = 3.0

	var textures: Array[Dictionary] = []
	var shapes: Array[Dictionary] = []
	var size: float = 1.0

	func _draw() -> void:
		for item: Dictionary in textures: draw_texture_rect(item.texture, item.rect, false)
		for item: Dictionary in shapes:
			draw_set_transform(item.at, 0.0, Vector2.ONE * size)
			var at: Vector2 = -POINTER_MIDDLE if item.centred and item.shape == "select" else Vector2.ZERO
			call("_draw_" + item.shape.replace("-", "_"), at, item.direction)
		draw_set_transform(Vector2.ZERO)

	func _draw_attack(at: Vector2, _direction: Vector2) -> void:
		var radius: float = MapMarks.RETICLE_RADIUS * RETICLE_SCALE
		var tick: float = MapMarks.RETICLE_TICK * RETICLE_SCALE
		for width_colour: Array in [[EDGE_LINE, EDGE], [LINE, WHITE]]:
			draw_arc(at, radius, 0, TAU, 48, width_colour[1], width_colour[0], true)
			for direction: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				draw_line(at + direction * radius, at + direction * (radius - tick), width_colour[1], width_colour[0], true)

	func _draw_move(at: Vector2, _direction: Vector2) -> void:
		draw_arc(at, RING, 0, TAU, 48, EDGE, EDGE_LINE, true)
		draw_arc(at, RING, 0, TAU, 48, WHITE, LINE, true)
		draw_circle(at, DOT + (EDGE_LINE - LINE) / 2.0, EDGE)
		draw_circle(at, DOT, WHITE)

	func _draw_cannot_move(at: Vector2, _direction: Vector2) -> void:
		var slash: Vector2 = Vector2(1, 1).normalized() * RING
		for width_colour: Array in [[EDGE_LINE, EDGE], [LINE, WHITE]]:
			draw_arc(at, RING, 0, TAU, 48, width_colour[1], width_colour[0], true)
			draw_line(at - slash, at + slash, width_colour[1], width_colour[0], true)

	func _draw_select(at: Vector2, _direction: Vector2) -> void:
		var points := PackedVector2Array()
		for point: Vector2 in POINTER: points.append(at + point)
		_filled(points)

	func _draw_pan(at: Vector2, direction: Vector2) -> void:
		var ahead: Vector2 = direction.normalized()
		var side: Vector2 = ahead.orthogonal()
		_filled(PackedVector2Array([at + ahead * CHEVRON_TIP, at - ahead * CHEVRON_BACK + side * CHEVRON_HALF,
			at - ahead * (CHEVRON_BACK - CHEVRON_NOTCH), at - ahead * CHEVRON_BACK - side * CHEVRON_HALF]))

	func _filled(points: PackedVector2Array) -> void:
		var closed: PackedVector2Array = points.duplicate()
		closed.append(points[0])
		draw_polyline(closed, EDGE, FILL_EDGE, true)
		draw_colored_polygon(points, WHITE)

var _frames: int = 0
var _failed: bool = false
var _overlays := OverlayTests.new()
var _helper := BaseScene.new()
var _port: SubViewport
var _main: Node
var _layer: CursorLayer
var _saved: String = ""
var _begun: bool = false
var _own: int = -1
var _only: PackedStringArray = []

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 2]:
		printerr("usage: godot --path game --script res://scripts/lab/cursor_capture.gd -- OUTPUT_DIR [SHOT_NAME,SHOT_NAME...]")
		quit(1)
		return
	if args.size() == 2: _only = args[1].split(",")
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
	var groups := {}
	for shot: Dictionary in _shots():
		if _only.is_empty() or _only.has(shot.name):
			var key: String = "%s|%s|%s" % [shot.world, shot.ground, shot.window]
			if not groups.has(key): groups[key] = []
			groups[key].append(shot)
	var count: int = 0
	for key: String in groups:
		var first: Dictionary = groups[key][0]
		if not await _open(first.world, first.ground, first.window): return
		for shot: Dictionary in groups[key]:
			var path: String = directory.path_join(shot.name + ("-2x" if shot.window == "2x" else "") + ".png")
			if not await _shoot(shot, path): return
			print("saved ", path)
			count += 1
		_close()
	if count == 0:
		_fail("no shot named %s" % ",".join(_only))
		return
	if _failed: return
	print("CURSOR CAPTURE DONE %d shots" % count)
	quit(0)

func _shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for option: String in ["a", "b", "c"]:
		for window: String in ["1x", "2x"]:
			for ground: String in ["sand", "grey"]:
				for step: String in STEPS: all.append(_shot("%s-%s-%s" % [step, option, ground], step, option, ground, window, "main"))
				all.append(_shot("set-%s-%s" % [option, ground], "set", option, ground, window, "main"))
			all.append(_shot("cannot-attack-%s-sand" % option, "cannot-attack", option, "sand", window, "worker"))
			all.append(_shot("pile-%s-sand" % option, "pile", option, "sand", window, "pile"))
		all.append(_shot("set-%s-sand-1080" % option, "set", option, "sand", "1080", "main"))
	return all

static func _shot(name: String, step: String, option: String, ground: String, window: String, world: String) -> Dictionary:
	return {"name": name, "step": step, "option": option, "ground": ground, "window": window, "world": world}

func _open(world: String, ground: String, window: String) -> bool:
	# Scratch settings with the helper off, so the owner's files stay untouched and no card covers the map.
	_saved = _overlays._begin(false)
	_begun = true
	ProductionStrip.save_hint_seen()
	_port = BaseScene.sized_port(self, WINDOWS[window][0], WINDOWS[window][1])
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_main = await _overlays._scene(self, Skirmish, _port)
	_main.driver.adopt(_world(world))
	_main._reset_camera()
	_main._refresh()
	_main._view.set_biome(0 if ground == "grey" else Palette.DEFAULT_BIOME)
	_main.snap_zoom(0)
	_main._camera.position = _main.clamp_camera(Iso.world_to_plane(PILE_CENTRE if world == "pile" else CENTRE))
	_main._camera.force_update_scroll()
	_main.orders.selected_ids.assign([_own])
	_main._refresh()
	# The adopted world starts at the default world's tick, so without this id 1 is drawn at the old world's pose.
	_main._view.blend(1.0)
	var canvas := CanvasLayer.new()
	canvas.layer = 128
	_layer = CursorLayer.new()
	_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.add_child(_layer)
	_port.add_child(canvas)
	return not _failed

func _close() -> void:
	_port.free()
	_overlays._end(_saved)
	_begun = false

func _shoot(shot: Dictionary, path: String) -> bool:
	var window: Vector2i = WINDOWS[shot.window][0]
	var ratio: float = float(window.x) / float((WINDOWS[shot.window][1] as Vector2i).x)
	var files: int = WINDOWS[shot.window][2]
	var centre: Vector2 = _screen(PILE_CENTRE if shot.world == "pile" else CENTRE)
	var spots: Dictionary = _spots(shot.step, centre)
	_helper.hover(_main, Iso.world_to_plane(spots.hover))
	_layer.textures.clear()
	_layer.shapes.clear()
	_layer.size = files / ratio
	for spot: Array in spots.points:
		var step: String = spot[0]
		var direction: String = spot[1]
		var at: Vector2 = spot[2]
		var centred: bool = spot[3]
		if shot.option == "c":
			_layer.shapes.append({"shape": step, "at": at, "direction": PAN_DIRECTIONS.get(direction, Vector2.ZERO), "centred": centred})
			continue
		var image: Image = _kenney(shot.option, (STEPS[step][0] as String).replace("%s", direction), files)
		if image == null: return false
		var box: Rect2i = image.get_used_rect()
		var anchor: Vector2 = Vector2(0.5, 0.5) if centred else (STEPS[step][1] as Vector2)
		var hotspot: Vector2 = Vector2(box.position) + Vector2(box.size) * anchor
		# Placed on whole window pixels, so each cursor pixel lands on one screen pixel.
		var corner: Vector2 = (at * ratio - hotspot).round() / ratio
		_layer.textures.append({"texture": ImageTexture.create_from_image(image), "rect": Rect2(corner, Vector2(image.get_size()) / ratio)})
	_layer.queue_redraw()
	await _settle()
	var frame: Image = _port.get_texture().get_image()
	if frame.get_size() != window:
		_fail("%s is %s, not %s" % [path, frame.get_size(), window])
		return false
	var crop := Rect2i(Vector2i(((centre - Vector2(CROP) / 2.0) * ratio).round()), Vector2i((Vector2(CROP) * ratio).round()))
	if not Rect2i(Vector2i.ZERO, frame.get_size()).encloses(crop):
		_fail("%s: crop %s leaves the frame" % [shot.name, crop])
		return false
	var image: Image = frame.get_region(crop)
	if LabCapture._blank(image):
		_fail("%s is blank" % path)
		return false
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	return true

# Where the pointer sits per shot, in logical screen pixels: [step, pan direction, point, centred], and which world point it hovers.
func _spots(step: String, centre: Vector2) -> Dictionary:
	match step:
		"attack": return {"hover": ENEMY, "points": [["attack", "", _screen(ENEMY) + BODY_LIFT, false]]}
		"move": return {"hover": GROUND, "points": [["move", "", _screen(GROUND), false]]}
		"cannot-move": return {"hover": ROCK, "points": [["cannot-move", "", _screen(ROCK), false]]}
		"cannot-attack": return {"hover": ENEMY, "points": [["cannot-move", "", _screen(ENEMY) + BODY_LIFT, false]]}
		"select": return {"hover": OTHER_OWN, "points": [["select", "", _screen(OTHER_OWN) + BODY_LIFT, false]]}
		"set", "pile":
			var row: Array = []
			var y: float = ROW_Y if step == "set" else 0.0
			for i in ROW.size():
				row.append([ROW[i], "e", (centre + Vector2((i - 2) * ROW_STEP, y)).round(), true])
			return {"hover": GROUND, "points": row}
	var ring: Array = []
	for direction: String in PAN_DIRECTIONS:
		ring.append(["pan", direction, (centre + (PAN_DIRECTIONS[direction] as Vector2).normalized() * PAN_RADIUS).round(), false])
	return {"hover": GROUND, "points": ring}

func _screen(world: Vector2) -> Vector2:
	return _main.get_node("WorldView").get_global_transform_with_canvas() * Iso.world_to_plane(world)

func _kenney(option: String, file: String, files: int) -> Image:
	var path: String = "%s/%s/%s/%s.png" % [KENNEY, KENNEY_STYLE[option], "Double" if files == 2 else "Default", file]
	var image: Image = Image.load_from_file(path)
	if image == null or image.get_size() != Vector2i(32, 32) * files:
		_fail("cannot read %s at %d px" % [path, 32 * files])
		return null
	return image

func _settle() -> void:
	for i in SETTLE_FRAMES: await process_frame
	await RenderingServer.frame_post_draw

# "worker" puts a Bulldozer where the selected tank stands; "pile" adds a supply pile beyond the main crop.
func _world(variant: String) -> Simulation:
	var rock: Array[Vector2i] = []
	rock.assign(ROCKS)
	var sim := Simulation.new(rock, Vector2i(48, 48))
	sim.add_player(1, 20000)
	sim.add_player(3, 20000)
	_own = sim.spawn(1, OWN, "usa_builder" if variant == "worker" else "usa_tank")
	for unit: Array in [[_own, OWN], [sim.spawn(1, OTHER_OWN, "usa_tank"), OTHER_OWN], [sim.spawn(3, ENEMY, "usa_tank"), ENEMY]]:
		if unit[0] == -1: _fail("unit refused at %s" % unit[1])
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(40, 40))
	# The tank beside the pile lights it, so the pile is drawn as seen, not fogged.
	if variant == "pile" and (sim.add_supply_source(PILE_ORIGIN, 200) == -1 or sim.spawn(1, PILE_WATCHER, "usa_tank") == -1): _fail("pile refused at %s" % PILE_ORIGIN)
	# No step: a stepped world lets the selected tank aim at the enemy, and its reticle would sit under the attack cursor.
	return Fixture.reveal(sim)

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("cursor_capture: ", message)
	if _begun: _overlays._end(_saved)
	quit(1)
