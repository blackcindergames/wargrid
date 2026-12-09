extends SceneTree

const SimPump = preload("res://scripts/match/sim_pump.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const SkirmishScene = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")

const MAP := "res://data/maps/dry_wells.json"
const FACTIONS := {1: "usa", 2: "china"}
const TICKS: int = 5400
# 1:12 after the scout left, so the panel reads a minute and seconds.
const AWAY_TICKS: int = 2160
const WINDOW := Vector2i(1280, 720)
const FRAME_CAP: int = 2000
# The round's alternative wording, shot beside the built note.
const NOTE_B: String = "Dim ground = fog: enemies there are hidden"
const PANEL: String = "HUD/Hud/SelectionPanel"

var _overlays := OverlayTests.new()
var _port: SubViewport
var _saved: String = ""
var _begun: bool = false
var _frames: int = 0
var _failed: bool = false

func _initialize() -> void:
	# Inline, so captures stay deterministic for pair looks now that a windowed run defaults to the worker.
	SimPump.force_mode_for_test("inline")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path():
		printerr("usage: godot --path game --script res://scripts/lab/fog_looks_capture.gd -- /ABSOLUTE/OUTPUT_DIR")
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
	_saved = _overlays._begin(false)
	ProductionStrip.save_hint_seen()
	_begun = true
	var main: Node = await _scene()
	for shot: Array in [["start-note", main.FOG_NOTE], ["start-note-b", NOTE_B]]:
		main.hud.show_note(shot[1], main.FOG_NOTE_MSEC)
		main.snap_zoom(0)
		if not await _save(directory.path_join(shot[0] + ".png")): return
		main.snap_zoom(-6)
		if not await _save(directory.path_join(shot[0] + "-far.png")): return
	_port.free()
	var sim: RefCounted = Skirmish.create(true, "human", FACTIONS, MAP)
	await _advance(sim, TICKS)
	var ghost: int = _ghost(sim)
	if ghost == -1: return
	await _advance(sim, AWAY_TICKS)
	if not sim.ghosts(sim.team_of(1)).any(func(row: Dictionary) -> bool: return row.id == ghost):
		_fail("the ghost was lit again")
		return
	main = await _scene()
	main.driver.adopt(sim)
	var origin: Array = Fixture.object(sim, ghost).origin
	main._camera.position = Iso.world_to_plane(Vector2(origin[0], origin[1]) + Vector2(6, 2))
	main.orders.inspected_id = ghost
	main._refresh()
	main.get_node("HUD/Hud/GroupLine").visible = false
	main._view.blend(1.0)
	if not await _save(directory.path_join("ghost-panel.png")): return
	if not await _save(directory.path_join("ghost-panel-crop.png"), main.get_node(PANEL).get_global_rect()): return
	var live: Dictionary = main.driver.current().view.duplicate()
	live.buildings = live.buildings.map(func(row: Dictionary) -> Dictionary: return _live(row, ghost))
	main._show(live)
	if not await _save(directory.path_join("live-panel-crop.png"), main.get_node(PANEL).get_global_rect()): return
	_close()
	print("FOG LOOKS CAPTURE DONE ghost %d tick %d" % [ghost, sim.tick()])
	quit(0)

func _scene() -> Node:
	_port = BaseScene.sized_port(self, WINDOW, WINDOW)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return await _overlays._scene(self, SkirmishScene, _port)

# Seat 1 is left idle so its own bot never lights the ghost again.
func _advance(sim: RefCounted, ticks: int) -> void:
	var end: int = sim.tick() + ticks
	while sim.tick() < end:
		Skirmish.issue_opponents(sim, [2])
		sim.step()
		if sim.tick() % 600 == 0: await process_frame

# A seat-1 scout looks at the enemy's first building, already damaged, then leaves, so seat 1 remembers it.
func _ghost(sim: RefCounted) -> int:
	var rows: Array = sim.snapshot().buildings.filter(func(row: Dictionary) -> bool: return row.owner == 2 and row.completed)
	if rows.is_empty():
		_fail("no enemy building")
		return -1
	var target: Dictionary = rows[0]
	Fixture.set_hp(sim, target.id, target.max_hp * 3 / 5)
	var scout: int = -1
	for offset: Vector2 in [Vector2(-1.5, -1.5), Vector2(6.5, 6.5), Vector2(-1.5, 6.5), Vector2(6.5, -1.5)]:
		scout = sim.spawn(1, Vector2(target.origin[0], target.origin[1]) + offset, "usa_builder")
		if scout != -1: break
	if scout == -1:
		_fail("no cell for the scout")
		return -1
	for i in 3: sim.step()
	sim.remove_object(scout)
	for i in Simulation.FOG_PERSIST_TICKS + 1: sim.step()
	if sim.visibility(1, target.id) != "ghost":
		_fail("building %d is %s, not a ghost" % [target.id, sim.visibility(1, target.id)])
		return -1
	return target.id

# The same row as a lit building would show it, for the panel beside the ghost's.
func _live(row: Dictionary, ghost: int) -> Dictionary:
	if row.id != ghost: return row
	var lit: Dictionary = row.duplicate()
	lit.erase("ghost")
	return lit

func _save(path: String, crop: Rect2 = Rect2()) -> bool:
	for i in 3: await process_frame
	var image: Image = _port.get_texture().get_image()
	if crop.has_area(): image = image.get_region(Rect2i(crop))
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
	printerr("fog_looks_capture: ", message)
	_close()
	quit(1)
