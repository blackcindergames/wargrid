extends SceneTree

# P33 minimap lab rendered to files: each variant on Dry Wells, Breakwater and Ashfall at 1280x800 and 2x, for the round.
const SCENE = preload("res://scenes/minimap_lab.tscn")
const MinimapLab = preload("res://scripts/lab/minimap_lab.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")

const MAPS: Array[String] = ["dry_wells", "breakwater", "ashfall"]
const SCALES: Array[int] = [1, 2]
const WINDOW := Vector2i(1280, 800)
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 3000
# A fixed clock, so every tip flash is drawn at its birth: the widest ring, the worst case at a tip.
const FLASH_MSEC: int = 1000

var _overlays := OverlayTests.new()
var _port: SubViewport
var _lab: MinimapLab
var _saved: String = ""
var _begun: bool = false
var _frames: int = 0
var _failed: bool = false

# per_side: players per side on each of MAPS in order (0 = the lab's two facing seats); default_only: the tree's default look.
static func shots(default_only: bool = false, per_side: Array[int] = []) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for m: int in MAPS.size():
		var id: String = MAPS[m]
		var side: int = per_side[m] if m < per_side.size() else 0
		var scene: String = id if side == 0 else "%s-%dv%d" % [id, side, side]
		var variants: Array = [MinimapLab.default_variant()] if default_only else range(MinimapLab.VARIANTS.size())
		for variant: int in variants:
			var look: String = "default" if default_only else _slug(MinimapLab.VARIANTS[variant].name)
			for scale: int in SCALES:
				all.append({"name": "%s-%s-%dx" % [scene, look, scale], "map": id, "variant": variant, "scale": scale, "per_side": side})
	return all

# Flags after the output directory: --tick=N, --default-only, --per-side=1,2,3 (one count per map in MAPS).
static func options(flags: PackedStringArray) -> Dictionary:
	var result := {"tick": MinimapLab.SETTLE_TICKS, "default_only": false, "per_side": [] as Array[int]}
	for flag: String in flags:
		if flag == "--default-only": result.default_only = true
		elif flag.begins_with("--tick=") and flag.trim_prefix("--tick=").is_valid_int(): result.tick = flag.trim_prefix("--tick=").to_int()
		elif flag.begins_with("--per-side="):
			for count: String in flag.trim_prefix("--per-side=").split(","):
				if not count.is_valid_int() or count.to_int() < 0: return {}
				result.per_side.append(count.to_int())
		else: return {}
	return result

static func _slug(variant_name: String) -> String:
	return variant_name.get_slice(" (", 0).to_lower().replace(" ", "-")

func _initialize() -> void:
	# Inline, so captures stay deterministic for pair looks now that a windowed run defaults to the worker.
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var chosen: Dictionary = options(args.slice(1)) if args.size() >= 1 else {}
	if chosen.is_empty() or not args[0].is_absolute_path():
		printerr("usage: godot --path game --script res://scripts/lab/minimap_capture.gd -- /ABSOLUTE/OUTPUT_DIR [--tick=N] [--default-only] [--per-side=1,2,3]")
		quit(1)
		return
	process_frame.connect(func() -> void:
		_frames += 1
		if _frames > FRAME_CAP: _fail("frame cap %d reached" % FRAME_CAP))
	_run(args[0], chosen)

func _run(directory: String, chosen: Dictionary) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	# Scratch settings, so the owner's settings and playtest files stay untouched.
	_saved = _overlays._begin(false)
	ProductionStrip.save_hint_seen()
	_begun = true
	_port = BaseScene.sized_port(self, WINDOW, WINDOW)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_lab = SCENE.instantiate()
	_lab.live = false
	_lab.settle_ticks = chosen.tick
	if chosen.default_only and MinimapLab.default_variant() == -1:
		_fail("no lab variant is the default projection")
		return
	var list: Array[Dictionary] = shots(chosen.default_only, chosen.per_side)
	for shot: Dictionary in list:
		if shot.per_side * 2 > MinimapLab.map_data(shot.map).starts.size():
			_fail("%s has %d starts, not enough for %dv%d" % [shot.map, MinimapLab.map_data(shot.map).starts.size(), shot.per_side, shot.per_side])
			return
	_lab.per_side = list[0].per_side
	_port.add_child(_lab)
	var count: int = 0
	for shot: Dictionary in list:
		var index: int = MinimapLab.maps().find(shot.map)
		if index == -1:
			_fail("%s is not a shipped map" % shot.map)
			return
		if _lab.map_id() != shot.map or _lab.per_side != shot.per_side:
			_lab.per_side = shot.per_side
			_lab.show_map(index)
		_lab.minimap().now_msec = func() -> int: return FLASH_MSEC
		_lab.variant_index = shot.variant
		_lab.apply_variant()
		# The default look is the player's: no lab rings at the tips.
		if chosen.default_only:
			_lab.minimap().flashes.clear()
			_lab.minimap().get_node("Overlay").queue_redraw()
		_port.size = WINDOW * int(shot.scale)
		if not await _save(directory.path_join(shot.name + ".png")): return
		print("SHOT %s %s starts=%s teams=%s tick=%d" % [shot.name, MinimapLab.VARIANTS[shot.variant].name, MinimapLab.MatchScreen.starts, MinimapLab.MatchScreen.teams, _lab.screen().shown_state.tick])
		_report_draw_calls(shot.name, await _draw_calls())
		count += 1
	_close()
	print("MINIMAP CAPTURE DONE %d shots" % count)
	quit(0)

func _save(path: String) -> bool:
	for i in SETTLE_FRAMES: await process_frame
	var image: Image = _port.get_texture().get_image()
	if LabCapture._blank(image):
		_fail("%s is blank" % path)
		return false
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	print("saved ", path)
	return true

# The port's canvas and the frame's total draw calls with the minimap shown, then hidden: the difference is the minimap's.
func _draw_calls() -> Array[Vector2i]:
	var shown: Vector2i = _calls()
	var item: RID = _lab.minimap().get_canvas_item()
	# Hidden in the renderer only, so no container lays the HUD out again.
	RenderingServer.canvas_item_set_visible(item, false)
	for i in SETTLE_FRAMES: await process_frame
	var hidden: Vector2i = _calls()
	RenderingServer.canvas_item_set_visible(item, true)
	return [shown, hidden]

func _calls() -> Vector2i:
	var canvas: int = RenderingServer.viewport_get_render_info(_port.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return Vector2i(canvas, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))

func _report_draw_calls(shot: String, calls: Array[Vector2i]) -> void:
	print("DRAW_CALLS %s minimap=%d canvas=%d canvas_without_minimap=%d total=%d total_without_minimap=%d" % [shot, calls[0].x - calls[1].x, calls[0].x, calls[1].x, calls[0].y, calls[1].y])

func _close() -> void:
	if is_instance_valid(_port): _port.free()
	if _begun: _overlays._end(_saved)
	_begun = false

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("minimap_capture: ", message)
	_close()
	quit(1)
