extends "res://scripts/lab/minimap_capture.gd"

# P33 marker round (user, 2026-12-07): staged scenes in each marker set and minimap terrain, cropped around the
# 168 px slot at the owner's desktop, a 16-inch laptop and the Steam Deck scale, plus the whole screen to reveal after.
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Minimap = preload("res://scripts/presentation/minimap.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const MatchScreen = preload("res://scripts/match/match_screen.gd")

# 1280x800 fills a 3840x2160 desktop at 2.7x and a 1920x1200 16-inch laptop at 1.5x; the Deck is 1x.
const ROUND_SCALES := {"desktop": 2.7, "laptop": 1.5, "deck": 1.0}
const WORLD_SCALE: String = "laptop"
const CONTEXT := Vector2(400, 300)
const ROUND_FRAME_CAP: int = 6000
# The sets on today's terrain, so only the markers differ from A; terrain and keyline are their own steps, shown with B.
const SETS: Array = [["A", "today", false], ["B", "today", false], ["B'", "today", false], ["C", "today", false]]
const TERRAIN_LOOKS: Array = [["B", "sand", false], ["B", "grey", false]]
const KEYLINES: Array = [["B", "today", true], ["B", "sand", true], ["B", "grey", true]]
# B with marks on whole slot pixels, in every scene: the alignment question needs rendered pictures.
const ALIGNED: Array = [["B", "today", false, true]]
const SCENES: Array[Dictionary] = [
	{"name": "groups", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "mirror", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "scattered", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "base", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "edge", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "established", "map": "ashfall", "per_side": 0, "tick": 14400, "extra": ["terrain"]},
	{"name": "dense", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
	{"name": "teams", "map": "ashfall", "per_side": 3, "tick": 7200, "extra": ["terrain", "keyline"]},
	{"name": "supply", "map": "ashfall", "per_side": 3, "tick": 7200, "extra": ["terrain", "keyline"]},
	{"name": "shore", "map": "breakwater", "per_side": 0, "tick": 7200, "extra": ["terrain", "keyline"]},
	{"name": "flash", "map": "ashfall", "per_side": 0, "tick": 7200, "extra": []},
]

var _map: Dictionary = {}
var _problems: Array[String] = []
# Where the scene's own subject stands: the camera edge crosses it, the flash marks it.
var _subject := Vector2.ZERO
# Set when the world shot looks elsewhere than the minimap's camera, so the frame gives nothing away.
var _world_focus: Variant = null
# Cells under buildings, which the map rows do not show.
var _taken: Dictionary = {}

static func looks(scene: Dictionary) -> Array:
	var all: Array = SETS.duplicate()
	if scene.extra.has("terrain"): all.append_array(TERRAIN_LOOKS)
	if scene.extra.has("keyline"): all.append_array(KEYLINES)
	all.append_array(ALIGNED)
	return all

static func look_slug(look: Array) -> String:
	return "%s-%s%s%s" % [String(look[0]).to_lower().replace("'", "p"), look[1], "-key" if look[2] else "", "-px" if _aligned(look) else ""]

static func _aligned(look: Array) -> bool:
	return look.size() > 3 and look[3]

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
		_map = MinimapLab.map_data(scene.map)
		_problems.clear()
		_world_focus = null
		_lab.per_side = scene.per_side
		_lab.settle_ticks = scene.tick
		var staging := Callable(self, "_stage_" + scene.name)
		_lab.stage = func(sim: Simulation) -> Variant:
			_taken = _building_cells(sim)
			return staging.call(sim)
		_lab.show_map(MinimapLab.maps().find(scene.map))
		if not _problems.is_empty():
			_fail("%s: %s" % [scene.name, ", ".join(_problems)])
			return
		_frame(scene.name)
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
	_close()
	print("MINIMAP ROUND CAPTURE DONE %d shots" % count)
	quit(0)

# The scene's camera after the lab's landing: the edge scene puts the frame's left edge across the group.
func _frame(scene: String) -> void:
	var screen: MatchScreen = _lab.screen()
	if scene == "edge":
		var plane: Vector2 = Iso.world_to_plane(_subject)
		var shown: Rect2 = screen.visible_plane()
		screen._move_camera(screen._camera.position + Vector2(plane.x - shown.position.x, 0.0))
	_lab.minimap().show_camera(screen.visible_plane())

func _show_look(scene: String, look: Array) -> void:
	_lab.marker_index = Minimap.MARKER_SETS.keys().find(look[0])
	_lab.terrain_index = Minimap.TERRAINS.keys().find(look[1])
	_lab.keyline = look[2]
	_lab.apply_variant()
	var map: Minimap = _lab.minimap()
	map.aligned = _aligned(look)
	map.now_msec = func() -> int: return FLASH_MSEC
	map.flashes.clear()
	if scene == "flash": map.flashes.append({"at": _subject, "ally": false, "born": FLASH_MSEC})
	map.get_node("Overlay").queue_redraw()
	print("LOOK %s %s" % [scene, look])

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
	_group(sim, 1, _kinds(1, {"rifle_infantry": 10}), _subject, 1.0)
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
