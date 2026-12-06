extends SceneTree

# P33 minimap lab rendered to files: each variant on Dry Wells, Breakwater and Ashfall at 1280x800 and 2x, for the round.
const SCENE = preload("res://scenes/minimap_lab.tscn")
const MinimapLab = preload("res://scripts/lab/minimap_lab.gd")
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

static func shots() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for id: String in MAPS:
		for variant: int in MinimapLab.VARIANTS.size():
			for scale: int in SCALES:
				all.append({"name": "%s-%s-%dx" % [id, _slug(MinimapLab.VARIANTS[variant].name), scale], "map": id, "variant": variant, "scale": scale})
	return all

static func _slug(variant_name: String) -> String:
	return variant_name.get_slice(" (", 0).to_lower().replace(" ", "-")

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path():
		printerr("usage: godot --path game --script res://scripts/lab/minimap_capture.gd -- /ABSOLUTE/OUTPUT_DIR")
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
	await process_frame
	# Scratch settings, so the owner's settings and playtest files stay untouched.
	_saved = _overlays._begin(false)
	ProductionStrip.save_hint_seen()
	_begun = true
	_port = BaseScene.sized_port(self, WINDOW, WINDOW)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_lab = SCENE.instantiate()
	_lab.live = false
	_port.add_child(_lab)
	var count: int = 0
	for shot: Dictionary in shots():
		var index: int = MinimapLab.maps().find(shot.map)
		if index == -1:
			_fail("%s is not a shipped map" % shot.map)
			return
		if _lab.map_id() != shot.map: _lab.show_map(index)
		_lab.minimap().now_msec = func() -> int: return FLASH_MSEC
		_lab.variant_index = shot.variant
		_lab.apply_variant()
		_port.size = WINDOW * int(shot.scale)
		if not await _save(directory.path_join(shot.name + ".png")): return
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
