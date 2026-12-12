extends SceneTree

# P39 cursor round: each candidate cursor drawn into a match frame beside a unit, on sand and grey ground, at 1x, 2x and 1920x1080.
# Kenney's Cursor Pack (CC0) is read from /kenney, mounted read-only; no Kenney file enters game/. Set C is the game's own
# cursor images (`cursors.gd`), so its shots are the P39 pair look; `attack-move` exists only for C.
const Skirmish = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Cursors = preload("res://scripts/presentation/cursors.gd")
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
const POINTER_MIDDLE := Vector2(7, 10)
# step: Kenney file, the hotspot as a share of the glyph's drawn box
const STEPS := {
	"attack": ["target_round_b", Vector2(0.5, 0.5)],
	"move": ["arrow_s", Vector2(0.5, 1.0)],
	"cannot-move": ["disabled", Vector2(0.5, 0.5)],
	"select": ["pointer_c", Vector2(0.0, 0.0)],
	"pan": ["navigation_%s", Vector2(0.5, 0.5)],
	"attack-move": ["", Vector2(0.5, 0.5)],
}
# The round's step names for the game's cursor names.
const GAME_NAMES := {"attack": "attack", "move": "move", "cannot-move": "cannot", "select": "pointer", "pan": "pan", "attack-move": "attack_move"}

# Draws the cursor images on top of the match in logical pixels.
class CursorLayer extends Node2D:
	var textures: Array[Dictionary] = []

	func _draw() -> void:
		for item: Dictionary in textures: draw_texture_rect(item.texture, item.rect, false)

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
var _zoom: int = 0

func _initialize() -> void:
	# The windowed run would start the worker; captures stay deterministic inline.
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 2, 3]:
		printerr("usage: godot --path game --script res://scripts/lab/cursor_capture.gd -- OUTPUT_DIR [SHOT_NAME,SHOT_NAME...] [ZOOM_STOP]")
		quit(1)
		return
	if args.size() >= 2: _only = args[1].split(",", false)
	if args.size() == 3: _zoom = int(args[2])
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
				for step: String in STEPS:
					if step != "attack-move" or option == "c": all.append(_shot("%s-%s-%s" % [step, option, ground], step, option, ground, window, "main"))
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
	_main.snap_zoom(_zoom)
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
	for spot: Array in spots.points:
		var step: String = spot[0]
		var direction: String = spot[1]
		var at: Vector2 = spot[2]
		var centred: bool = spot[3]
		var image: Image = Cursors.image(GAME_NAMES[step], PAN_DIRECTIONS.get(direction, Vector2.ZERO), files) if shot.option == "c" else _kenney(shot.option, (STEPS[step][0] as String).replace("%s", direction), files)
		if image == null: return false
		var box: Rect2i = image.get_used_rect()
		var anchor: Vector2 = Vector2(0.5, 0.5) if centred else (STEPS[step][1] as Vector2)
		var hotspot: Vector2 = Vector2(box.position) + Vector2(box.size) * anchor
		# Option C sits where the round drew it: on its hotspot, the row's pointer on its middle.
		if shot.option == "c": hotspot = Cursors.hotspot(GAME_NAMES[step], files) + (POINTER_MIDDLE * files if centred and step == "select" else Vector2.ZERO)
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
	# Where each pointer lands in the saved crop, for collages that cut around it.
	for spot: Array in spots.points: print("spot %s %s %d %d" % [shot.name, spot[1], roundi((spot[2] as Vector2).x * ratio) - crop.position.x, roundi((spot[2] as Vector2).y * ratio) - crop.position.y])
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
		"move", "attack-move": return {"hover": GROUND, "points": [[step, "", _screen(GROUND), false]]}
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
