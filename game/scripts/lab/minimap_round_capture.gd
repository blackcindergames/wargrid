extends "res://scripts/lab/minimap_capture.gd"

# P33 marker round (user, 2026-12-07): staged scenes in each marker set and minimap terrain, cropped around the
# 168 px slot at the owner's desktop, a 16-inch laptop and the Steam Deck scale, plus the whole screen to reveal after.
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Minimap = preload("res://scripts/presentation/minimap.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const MatchScreen = preload("res://scripts/match/match_screen.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")

# 1280x800 fills a 3840x2160 desktop at 2.7x and a 1920x1200 16-inch laptop at 1.5x; the Deck is 1x.
const ROUND_SCALES := {"desktop": 2.7, "laptop": 1.5, "deck": 1.0}
# The owner judges whole screens at the scales played (user, 2026-12-07); the Deck stays a crop.
const FULL_SCALES: Array[String] = ["desktop", "laptop"]
const WORLD_SCALE: String = "laptop"
const CONTEXT := Vector2(400, 300)
const ROUND_FRAME_CAP: int = 14000
# [marker set, terrain, enemy keyline, building style, darker minimap fog, attacked marks]: set C on grey in each building style.
const HOLLOW: Array = ["C", "grey", false, "hollow", false, false]
const PLATE: Array = ["C", "grey", false, "plate", false, false]
const STYLES: Array = [HOLLOW, PLATE, ["C", "grey", false, "framed", false, false], ["C", "grey", false, "solid", false, false]]
# The plate with one change each: the enemy rim, the darker fog, 0 A.D.'s white attacked marks (user, 2026-12-07).
const EXTRAS := {
	"keyline": ["C", "grey", true, "plate", false, false],
	"fog": ["C", "grey", false, "plate", true, false],
	"ping": ["C", "grey", false, "plate", false, true],
}
# Seen against fogged grey ground dE 13.1 (today's 0.8: 7.3); fogged ground stays 9.7 from a seen cliff.
const DARK_FOG: float = 0.65
const LADDER: Array[int] = [1, 5, 15, 30, 100]
const ARMY := {"rifle_infantry": 12, "rocket_infantry": 4, "light_vehicle": 4, "tank": 6, "heavy_tank": 4}
# Clips at the desktop scale, 15 frames a second: `ticks` per frame, 2 real time, 4 twice as fast.
const CLIP_FRAMES: int = 120
const TICKS_PER_SECOND: int = 30
const CLIPS: Array[Dictionary] = [
	{"name": "cross", "map": "ashfall", "tick": 7200, "ticks": 4, "looks": STYLES},
	{"name": "meet", "map": "ashfall", "tick": 7200, "ticks": 4, "looks": STYLES},
	{"name": "raid", "map": "ashfall", "tick": 7200, "ticks": 2, "looks": [PLATE, EXTRAS.ping]},
]
const SCENES: Array[Dictionary] = [
	{"name": "groups", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "mirror", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "scattered", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "base", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "edge", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "established", "map": "ashfall", "per_side": 0, "tick": 14400, "extra": []},
	{"name": "dense", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "teams", "map": "ashfall", "per_side": 3, "tick": 7200, "extra": ["keyline"]},
	{"name": "supply", "map": "ashfall", "per_side": 3, "tick": 7200, "extra": ["keyline", "fog"]},
	{"name": "shore", "map": "breakwater", "per_side": 0, "tick": 7200, "extra": ["keyline", "fog"]},
	{"name": "flash", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": ["ping"]},
	{"name": "ladder", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "among", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
]

var _map: Dictionary = {}
var _problems: Array[String] = []
# Where the scene's own subject stands: the camera edge crosses it, the flash marks it.
var _subject := Vector2.ZERO
# Set when the world shot looks elsewhere than the minimap's camera, so the frame gives nothing away.
var _world_focus: Variant = null
# Cells under buildings, which the map rows do not show.
var _taken: Dictionary = {}
# The units a scene stages as its subject: the flash scene's attacked Riflemen.
var _subject_ids: Array[int] = []
var _clock_msec: int = FLASH_MSEC

static func looks(scene: Dictionary) -> Array:
	var all: Array = STYLES.duplicate()
	for extra: String in scene.extra: all.append(EXTRAS[extra])
	return all

static func look_slug(look: Array) -> String:
	return "%s-%s-%s%s%s%s" % [String(look[0]).to_lower().replace("'", "p"), look[1], look[3], "-key" if look[2] else "", "-fog" if look[4] else "", "-ping" if look[5] else ""]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var only: String = args[1].trim_prefix("--only=") if args.size() == 2 and args[1].begins_with("--only=") else ""
	if args.is_empty() or not args[0].is_absolute_path() or (args.size() > 1 and only.is_empty()):
		printerr("usage: godot --path game --script res://scripts/lab/minimap_round_capture.gd -- /ABSOLUTE/OUTPUT_DIR [--only=SCENE]")
		quit(1)
		return
	process_frame.connect(func() -> void:
		_frames += 1
		if _frames > ROUND_FRAME_CAP: _fail("frame cap %d reached" % ROUND_FRAME_CAP))
	_round(args[0], only)

func _round(directory: String, only: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	_saved = _overlays._begin(false)
	ProductionStrip.save_hint_seen()
	_begun = true
	# Inline, so a clip's steps run on this thread between frames.
	SimPump.force_mode_for_test("inline")
	_port = BaseScene.sized_port(self, WINDOW, WINDOW)
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_lab = SCENE.instantiate()
	_lab.live = false
	_lab.variant_index = MinimapLab.default_variant()
	_port.add_child(_lab)
	_lab.get_node("Lab").visible = false
	var count: int = 0
	for scene: Dictionary in SCENES:
		if not only.is_empty() and scene.name != only: continue
		if not _stage_scene(scene): return
		for look: Array in looks(scene):
			_show_look(scene.name, look)
			var base: String = "%s-%s" % [scene.name, look_slug(look)]
			for scale_name: String in ROUND_SCALES:
				_port.size = Vector2i(Vector2(WINDOW) * ROUND_SCALES[scale_name])
				if not await _save_round(directory, base, scale_name): return
				count += 1
			_report_draw_calls(base, await _draw_calls())
			if not await _save_world(directory, base): return
		_report_lifts(scene.name)
	for clip: Dictionary in CLIPS:
		if not only.is_empty() and clip.name != only: continue
		if not await _clip(directory, clip): return
		count += 1
	_close()
	print("MINIMAP ROUND CAPTURE DONE %d shots and clips" % count)
	quit(0)

# The lab's match on the scene's map, settled and staged; false after a failure.
func _stage_scene(scene: Dictionary) -> bool:
	_map = MinimapLab.map_data(scene.map)
	_problems.clear()
	_world_focus = null
	_subject_ids = []
	_lab.per_side = scene.get("per_side", 0)
	_lab.settle_ticks = scene.tick
	var staging := Callable(self, "_stage_" + scene.name)
	_lab.stage = func(sim: Simulation) -> Variant:
		_taken = _building_cells(sim)
		return staging.call(sim)
	_lab.show_map(MinimapLab.maps().find(scene.map))
	if not _problems.is_empty():
		_fail("%s: %s" % [scene.name, ", ".join(_problems)])
		return false
	_frame(scene.name)
	return true

# Every look sees the same frames: each frame steps the match once, then saves the whole screen in each look.
func _clip(directory: String, clip: Dictionary) -> bool:
	if not _stage_scene(clip): return false
	var screen: MatchScreen = _lab.screen()
	screen.driver.bots.clear()
	var map: Minimap = _lab.minimap()
	map.flashes.clear()
	map.now_msec = func() -> int: return _clock_msec
	_port.size = Vector2i(Vector2(WINDOW) * ROUND_SCALES.desktop)
	var first: int = screen.shown_state.tick
	for frame: int in CLIP_FRAMES:
		_clock_msec = FLASH_MSEC + frame * clip.ticks * 1000 / TICKS_PER_SECOND
		if frame > 0: _advance(screen, map, clip.ticks)
		for look: Array in clip.looks:
			_apply_look(look)
			var folder: String = directory.path_join("clip-%s-%s" % [clip.name, look_slug(look)])
			if frame == 0 and DirAccess.make_dir_recursive_absolute(folder) != OK:
				_fail("cannot create %s" % folder)
				return false
			for i: int in SETTLE_FRAMES: await process_frame
			var image: Image = _port.get_texture().get_image()
			var path: String = folder.path_join("f%04d.png" % frame)
			if (frame == 0 and LabCapture._blank(image)) or image.save_png(path) != OK:
				_fail("cannot save %s" % path)
				return false
	print("CLIP %s ticks %d..%d flashes=%d" % [clip.name, first, screen.shown_state.tick, map.flashes.size()])
	return true

# Steps the match as the screen would, the minimap collecting each step's hits; marks are kept so either look can show them.
func _advance(screen: MatchScreen, map: Minimap, ticks: int) -> void:
	map.ping_marks = true
	for i: int in ticks:
		screen.driver.step()
		for note: SimPump.Note in screen.driver.drain(): map.collect(note.events, screen.driver.current().view, 1)
	screen._refresh()

# The scene's camera after the lab's landing: the edge scene puts the frame's left edge across the group.
func _frame(scene: String) -> void:
	var screen: MatchScreen = _lab.screen()
	if scene == "edge":
		var plane: Vector2 = Iso.world_to_plane(_subject)
		var shown: Rect2 = screen.visible_plane()
		screen._move_camera(screen._camera.position + Vector2(plane.x - shown.position.x, 0.0))
	_lab.minimap().show_camera(screen.visible_plane())

func _show_look(scene: String, look: Array) -> void:
	_apply_look(look)
	var map: Minimap = _lab.minimap()
	map.now_msec = func() -> int: return FLASH_MSEC
	map.flashes.clear()
	map.pinged.clear()
	if scene == "flash":
		map.flashes.append({"at": _subject, "ally": false, "born": FLASH_MSEC})
		for id: int in _subject_ids: map.pinged[id] = FLASH_MSEC
	map.get_node("Overlay").queue_redraw()
	print("LOOK %s %s" % [scene, look])

# The look on the minimap alone: the lab's apply_variant would ring the map's tips again.
func _apply_look(look: Array) -> void:
	var map: Minimap = _lab.minimap()
	map.set_look(look[0], look[1], look[2])
	map.building_style = look[3]
	map.get_node("Fog").set_look(DARK_FOG if look[4] else Minimap.FOG_BRIGHTNESS, true)
	map.ping_marks = look[5]

func _save_round(directory: String, base: String, scale_name: String) -> bool:
	for i: int in SETTLE_FRAMES: await process_frame
	var image: Image = _port.get_texture().get_image()
	if LabCapture._blank(image):
		_fail("%s-%s is blank" % [base, scale_name])
		return false
	var scale: float = ROUND_SCALES[scale_name]
	var slot: Rect2 = _lab.minimap().get_global_rect()
	var context := Rect2(slot.position.x, slot.end.y - CONTEXT.y, CONTEXT.x, CONTEXT.y)
	var crop := Rect2i(Vector2i((context.position * scale).round()), Vector2i((context.size * scale).round()))
	var path: String = directory.path_join("%s-%s.png" % [base, scale_name])
	if image.get_region(crop).save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	print("saved ", path)
	if not FULL_SCALES.has(scale_name): return true
	path = directory.path_join("%s-%s-full.png" % [base, scale_name])
	if image.save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	print("saved ", path)
	return true

# The whole screen at the laptop scale, with the camera on the scene's subject when the minimap's camera looked away.
func _save_world(directory: String, base: String) -> bool:
	var screen: MatchScreen = _lab.screen()
	var kept: Vector2 = screen._camera.position
	if _world_focus is Vector2: screen._move_camera(screen._landing(_world_focus))
	_lab.minimap().show_camera(screen.visible_plane())
	_port.size = Vector2i(Vector2(WINDOW) * ROUND_SCALES[WORLD_SCALE])
	for i: int in SETTLE_FRAMES: await process_frame
	var path: String = directory.path_join(base + "-world.png")
	var saved: bool = _port.get_texture().get_image().save_png(path) == OK
	screen._move_camera(kept)
	_lab.minimap().show_camera(screen.visible_plane())
	if not saved: _fail("cannot save %s" % path)
	return saved

# The colours each owner is drawn in after the lift, for the colour study.
func _report_lifts(scene: String) -> void:
	var map: Minimap = _lab.minimap()
	var saved: String = map.terrain
	for terrain: String in Minimap.TERRAINS:
		map.set_look(map.marker_set, terrain, map.keyline)
		var row: Array = []
		for player: Dictionary in _lab.screen().shown_state.players:
			row.append("%d:%s>%s" % [player.id, Palette.owner_colors(player.id)[0].to_html(false), map.owner_colour(player.id).to_html(false)])
		print("LIFT %s %s %s" % [scene, terrain, " ".join(row)])
	map.set_look(map.marker_set, saved, map.keyline)

func _start(player: int) -> Vector2:
	var seat: int = MinimapLab.MatchScreen.starts[player - 1]
	for start: Dictionary in _map.starts:
		if int(start.seat) == seat: return Vector2(start.cell[0], start.cell[1]) + Vector2(0.5, 0.5)
	return Vector2.ZERO

func _row_cell(at: Vector2i) -> String:
	var rows: Array = _map.cells
	if at.y < 0 or at.y >= rows.size() or at.x < 0 or at.x >= String(rows[at.y]).length(): return "#"
	return rows[at.y][at.x]

func _open(centre: Vector2, radius: int) -> bool:
	for y: int in range(-radius, radius + 1):
		for x: int in range(-radius, radius + 1):
			var cell: Vector2i = Vector2i(centre.floor()) + Vector2i(x, y)
			if _row_cell(cell) != "." or _taken.has(cell): return false
	return true

static func _building_cells(sim: Simulation) -> Dictionary:
	var cells: Dictionary = {}
	for building: Dictionary in sim.snapshot().buildings:
		var footprint: Vector2i = Registry.kind(building.kind).get("footprint", Vector2i.ONE)
		for y: int in footprint.y:
			for x: int in footprint.x: cells[Vector2i(building.origin[0] + x, building.origin[1] + y)] = true
	return cells

# Own units the bots left near a staged scene, so only the staged ones stand there.
func _clear_own(sim: Simulation, centre: Vector2, radius: float, keep: Array[int]) -> void:
	for entity: Dictionary in sim.snapshot().entities:
		if entity.owner == 1 and not keep.has(entity.id) and Vector2(entity.position[0], entity.position[1]).distance_to(centre) < radius: sim.remove_object(entity.id)

# The first point along the line from `from` to `to` with open ground all around.
func _open_spot(from: Vector2, to: Vector2, radius: int) -> Vector2:
	for step: int in 101:
		var at: Vector2 = from.lerp(to, step / 100.0)
		if _open(at, radius): return at.floor() + Vector2(0.5, 0.5)
	_problems.append("no open ground of radius %d from %s to %s" % [radius, from, to])
	return from

# Units on a grid around `centre`, nearest points first, skipping blocked ones.
func _group(sim: Simulation, owner: int, kinds: Array, centre: Vector2, spacing: float) -> Array[int]:
	var points: Array[Vector2] = []
	for y: int in range(-6, 7):
		for x: int in range(-6, 7): points.append(centre + Vector2(x, y) * spacing)
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(centre) < b.distance_squared_to(centre))
	var ids: Array[int] = []
	for point: Vector2 in points:
		if ids.size() == kinds.size(): break
		var id: int = sim.spawn(owner, point, kinds[ids.size()])
		if id != -1: ids.append(id)
	if ids.size() < kinds.size(): _problems.append("placed %d of %d units for player %d at %s" % [ids.size(), kinds.size(), owner, centre])
	return ids

func _faction(player: int) -> String:
	return MinimapLab.MatchScreen.factions[player]

func _kinds(player: int, counts: Dictionary) -> Array:
	var kinds: Array = []
	for slot: String in counts:
		for i: int in counts[slot]: kinds.append("%s_%s" % [_faction(player), slot])
	return kinds

# One of each slot in turn, so classes stand side by side, not in blocks.
func _mixed(player: int, counts: Dictionary) -> Array:
	var left: Dictionary = counts.duplicate()
	var kinds: Array = []
	while left.values().any(func(count: int) -> bool: return count > 0):
		for slot: String in left:
			if left[slot] == 0: continue
			kinds.append("%s_%s" % [_faction(player), slot])
			left[slot] -= 1
	return kinds

func _base_centre(sim: Simulation, player: int) -> Vector2:
	for building: Dictionary in sim.snapshot().buildings:
		if building.owner == player and Registry.kind(building.kind).get("slot", "") == "command_center":
			return Vector2(building.origin[0], building.origin[1]) + Vector2(Registry.kind(building.kind).footprint) / 2.0
	_problems.append("player %d has no Headquarters" % player)
	return _start(player)

# Tanks left, infantry right on the screen, 32 cells apart along the screen's width; the camera stays home.
func _stage_groups(sim: Simulation) -> Variant:
	return _two_groups(sim, 1.0)

func _stage_mirror(sim: Simulation) -> Variant:
	return _two_groups(sim, -1.0)

func _two_groups(sim: Simulation, side: float) -> Variant:
	var centre: Vector2 = _open_spot(_start(1).lerp(_start(2), 0.45), _start(2), 11)
	var ids: Array[int] = _group(sim, 1, _kinds(1, {"tank": 8}), centre + Vector2(-8, 8) * side, 1.5)
	ids.append_array(_group(sim, 1, _kinds(1, {"rifle_infantry": 8}), centre + Vector2(8, -8) * side, 1.0))
	_clear_own(sim, centre, 20.0, ids)
	sim.step()
	_world_focus = centre
	return _base_centre(sim, 1)

# Lone units 6 cells apart, own and China's, the state where a mark's shape can tell its class; the camera stays home.
func _stage_scattered(sim: Simulation) -> Variant:
	var centre: Vector2 = _open_spot(_start(1).lerp(_start(2), 0.45), _start(2), 12)
	var toward: Vector2 = (_start(2) - _start(1)).normalized() * 9.0
	var mix: Dictionary = {"rifle_infantry": 2, "light_vehicle": 1, "heavy_tank": 1}
	var ids: Array[int] = _group(sim, 1, _mixed(1, mix), centre - toward, 6.0)
	_group(sim, 2, _mixed(2, mix), centre + toward, 6.0)
	_clear_own(sim, centre, 24.0, ids)
	sim.step()
	_world_focus = centre
	return _base_centre(sim, 1)

func _stage_base(sim: Simulation) -> Variant:
	var base: Vector2 = _base_centre(sim, 1)
	_subject = _open_spot(base, _start(2), 3)
	_subject_ids = _group(sim, 1, _kinds(1, {"rifle_infantry": 10}), _subject, 1.0)
	sim.step()
	return base

func _stage_edge(sim: Simulation) -> Variant:
	_subject = _open_spot(_start(1).lerp(_start(2), 0.45), _start(2), 4)
	_group(sim, 1, _mixed(1, {"rifle_infantry": 6, "light_vehicle": 3, "heavy_tank": 3}), _subject, 1.3)
	sim.step()
	return _subject

func _stage_established(sim: Simulation) -> Variant:
	return _base_centre(sim, 1)

func _stage_dense(sim: Simulation) -> Variant:
	var centre: Vector2 = _open_spot(_start(1).lerp(_start(2), 0.5), _start(2), 9)
	var toward: Vector2 = (_start(2) - _start(1)).normalized() * 4.0
	var army: Dictionary = {"rifle_infantry": 12, "rocket_infantry": 4, "light_vehicle": 4, "tank": 6, "heavy_tank": 4}
	_group(sim, 1, _mixed(1, army), centre - toward, 1.0)
	_group(sim, 2, _mixed(2, army), centre + toward, 1.0)
	sim.step()
	return centre

# Teams 1,1,1,2,2,2: players 2 and 3 are the green and teal allies, 4 the red enemy (Palette.relation_colours).
func _stage_teams(sim: Simulation) -> Variant:
	var army: Dictionary = {"rifle_infantry": 5, "light_vehicle": 2, "tank": 3}
	var first: Vector2 = _open_spot(_start(1).lerp(_start(4), 0.3), _start(4), 6)
	_group(sim, 1, _mixed(1, army), first + Vector2(-3, 3), 1.0)
	_group(sim, 3, _mixed(3, army), first + Vector2(3, -3), 1.0)
	var second: Vector2 = _open_spot(first + Vector2(8, 8), first + Vector2(30, 30), 6)
	_group(sim, 2, _mixed(2, army), second + Vector2(-3, 3), 1.0)
	_group(sim, 4, _mixed(4, army), second + Vector2(3, -3), 1.0)
	sim.step()
	return (first + second) / 2.0

# Player 6 is the yellow enemy: own scout sees its base, leaves, and the base stays as remembered footprints.
func _stage_supply(sim: Simulation) -> Variant:
	var yellow: Vector2 = _base_centre(sim, 6)
	var scout: Array[int] = _group(sim, 1, _kinds(1, {"light_vehicle": 1}), _open_spot(yellow, _start(1), 1), 1.0)
	for i: int in 3: sim.step()
	if not scout.is_empty(): sim.remove_object(scout[0])
	for i: int in Simulation.FOG_PERSIST_TICKS + 10: sim.step()
	# A pile out in the field, not one of a base's own, so its diamond stands apart.
	var near: Vector2 = _start(1).lerp(_start(6), 0.45)
	var pile := Vector2(-1, -1)
	for source: Dictionary in sim.snapshot().sources:
		var at := Vector2(source.origin[0], source.origin[1]) + Vector2.ONE
		var lonely: bool = range(1, 7).all(func(player: int) -> bool: return at.distance_to(_start(player)) > 25.0)
		if lonely and (pile.x < 0 or at.distance_to(near) < pile.distance_to(near)): pile = at
	if pile.x < 0:
		_problems.append("no supply pile away from the bases")
		return null
	_group(sim, 6, _mixed(6, {"rifle_infantry": 3, "light_vehicle": 2}), pile + Vector2(4, -4), 1.0)
	_group(sim, 1, _kinds(1, {"light_vehicle": 2}), pile + Vector2(-3, 3), 1.0)
	sim.step()
	if not sim.view_state(1).buildings.any(func(row: Dictionary) -> bool: return row.has("ghost")): _problems.append("no remembered building")
	return pile

func _shore_score(at: Vector2i) -> float:
	var water: int = 0
	var ground: int = 0
	for y: int in range(-4, 5):
		for x: int in range(-4, 5):
			match _row_cell(at + Vector2i(x, y)):
				"~": water += 1
				".": ground += 1
				_: return -1.0
	return -1.0 if water < 25 or ground < 30 else 1.0

func _stage_shore(sim: Simulation) -> Variant:
	var home: Vector2 = _start(1)
	var best := Vector2(-1, -1)
	for y: int in range(0, _map.size[1], 2):
		for x: int in range(0, _map.size[0], 2):
			var at := Vector2(x, y)
			if at.distance_to(home) > 12.0 and _shore_score(Vector2i(x, y)) > 0.0 and (best.x < 0 or at.distance_to(home) < best.distance_to(home)): best = at
	if best.x < 0:
		_problems.append("no shore on %s" % _map.name)
		return null
	_group(sim, 1, _mixed(1, {"rifle_infantry": 5, "light_vehicle": 2, "tank": 3}), best, 1.0)
	_group(sim, 2, _mixed(2, {"rifle_infantry": 3, "tank": 2}), best + (_start(2) - home).normalized() * 6.0, 1.0)
	sim.step()
	return best

func _stage_flash(sim: Simulation) -> Variant:
	_stage_base(sim)
	return _start(1).lerp(_start(2), 0.5)

# Own armies of 1, 5, 15, 30 and 100 in open ground, one behind the other toward the enemy; the camera stays home.
func _stage_ladder(sim: Simulation) -> Variant:
	var toward: Vector2 = (_start(2) - _start(1)).normalized()
	var at: Vector2 = _start(1).lerp(_start(2), 0.15)
	var kept: Array[int] = []
	for size: int in LADDER:
		var radius: int = ceili(sqrt(size) / 2.0) + 1
		at = _open_spot(at, _start(2), radius)
		kept.append_array(_group(sim, 1, _army(1, size), at, 1.0))
		_clear_own(sim, at, radius + 6.0, kept)
		if size == 30: _world_focus = at
		at += toward * (radius * 2 + 8)
	sim.step()
	return _base_centre(sim, 1)

# Twelve own units between the own buildings, where infantry vanished into the base; the camera stays home.
func _stage_among(sim: Simulation) -> Variant:
	var base: Vector2 = _base_centre(sim, 1)
	_group(sim, 1, _mixed(1, {"rifle_infantry": 8, "light_vehicle": 2, "tank": 2}), base, 2.0)
	sim.step()
	return base

# Ten Riflemen and four vehicles walk across the own base, side to side.
func _stage_cross(sim: Simulation) -> Variant:
	var base: Vector2 = _base_centre(sim, 1)
	var across: Vector2 = (_start(2) - _start(1)).normalized().orthogonal() * 8.0
	var from: Vector2 = _open_spot(base + across, base + across * 3.0, 2)
	_order(sim, 1, "move", _group(sim, 1, _mixed(1, {"rifle_infantry": 10, "light_vehicle": 2, "tank": 2}), from, 1.0), base - across * 1.5)
	return base

# Two armies of thirty, 16 cells apart in open ground, attack-move into each other; the camera stays home.
func _stage_meet(sim: Simulation) -> Variant:
	var centre: Vector2 = _open_spot(_start(1).lerp(_start(2), 0.5), _start(2), 10)
	var toward: Vector2 = (_start(2) - _start(1)).normalized() * 8.0
	var own: Array[int] = _group(sim, 1, _army(1, 30), centre - toward, 1.0)
	_clear_own(sim, centre, 20.0, own)
	_order(sim, 1, "attack_move", own, centre + toward)
	_order(sim, 2, "attack_move", _group(sim, 2, _army(2, 30), centre + toward, 1.0), centre - toward)
	return _base_centre(sim, 1)

# Six enemy Riflemen and four tanks raid the Riflemen beside the own base; the camera looks at mid-map, so the minimap flashes.
func _stage_raid(sim: Simulation) -> Variant:
	var base: Vector2 = _base_centre(sim, 1)
	_subject = _open_spot(base, _start(2), 3)
	_group(sim, 1, _kinds(1, {"rifle_infantry": 10}), _subject, 1.0)
	var from: Vector2 = _subject + (_start(2) - _start(1)).normalized() * 7.0
	_order(sim, 2, "attack_move", _group(sim, 2, _mixed(2, {"rifle_infantry": 6, "tank": 4}), from, 1.0), base)
	return _start(1).lerp(_start(2), 0.5)

func _order(sim: Simulation, player: int, type: String, ids: Array[int], target: Vector2) -> void:
	var result: Dictionary = sim.issue_command({"tick": sim.tick(), "player": player, "sequence": sim.last_sequence(player) + 1, "type": type, "entity_ids": ids, "target": [target.x, target.y]})
	if not result.ok: _problems.append("%s for player %d refused: %s" % [type, player, result.error])

# A mixed army in the dense scene's proportions; one unit is a scout.
func _army(player: int, size: int) -> Array:
	if size == 1: return _kinds(player, {"light_vehicle": 1})
	var scaled: Dictionary = {}
	for slot: String in ARMY: scaled[slot] = ceili(ARMY[slot] * size / 30.0)
	return _mixed(player, scaled).slice(0, size)
