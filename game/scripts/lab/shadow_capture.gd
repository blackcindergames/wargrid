extends SceneTree

# p37-shadow-looks round: hull shadow looks under the China Twin-Gun and a mixed group per owner, framed like the picked
# heavies.html groups (twin-gun-grey), drawn by this lab script under the game's bodies; the built-* looks keep the game's own
# shadows for P37's pair look.
const WorldView = preload("res://scripts/presentation/world_view.gd")
const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const Director = preload("res://scripts/presentation/visual_director.gd")
const GraphicsSettings = preload("res://scripts/presentation/graphics_settings.gd")
const Shapes = preload("res://scripts/presentation/shapes.gd")
const Bake = preload("res://scripts/presentation/shape_bake.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SIZE := Vector2i(1280, 720)
# The picked picture's group band (heavies.html drawWeight: top 334, centres at top + 386 * 0.55); the round crops every picture here.
const CROP := Rect2i(0, 336, 1280, 384)
const GROUP_Y: float = 546.3
const SETTLE_FRAMES: int = 4
const FRAME_CAP: int = 2000
const WORLD_CENTRE := Vector2(30, 30)
const ZOOMS := {"z1": 1.0, "z063": 0.63}
const GROUNDS := {"sand": Palette.DEFAULT_BIOME, "grey": 0}
const INFANTRY_RADIUS: float = 6.0
# heavies.html drawWeight: kind, cell offset from the group centre, hull heading, turret heading.
const GROUP := [
	["china_heavy_tank", Vector2(0, 0), 0.6, 0.6], ["china_tank", Vector2(1.4, -1.0), 0.6, 1.1], ["china_tank", Vector2(2.6, 0.2), 0.6, 0.6],
	["usa_tank", Vector2(-1.0, 1.4), 0.6, 0.1], ["usa_tank", Vector2(0.2, 2.6), 0.6, 0.6],
	["usa_rifle_infantry", Vector2(1.3, 1.0), 0.7, 0.7], ["usa_rifle_infantry", Vector2(1.6, 1.3), 0.7, 0.7], ["usa_rifle_infantry", Vector2(1.0, 1.5), 0.7, 0.7],
]
const PLANT_CENTRE := Vector2(-2, -2)
const VEHICLES: Array[String] = ["china_heavy_tank", "china_tank", "usa_tank"]
# The vehicles the picked picture never drew.
const UNPICTURED: Array[String] = ["usa_light_vehicle", "frc_light_vehicle", "usa_builder", "china_builder", "china_collector", "frc_tank", "china_light_vehicle", "usa_heavy_tank", "frc_heavy_tank"]
# Nothing collides and each unit of a group gets its own end cell (guide chapter 6), so one per cell is the tightest a group rests.
const HORDE_STEP: float = 1.0
# Defaults are the picked look: grid rhombus as far as the hull reaches, centred, 30 % black, High quality, overlaps darken.
const BASE := {"turn": "grid", "offset": 0.0, "quality": GraphicsSettings.HIGH, "alpha": 0.3, "cap": false, "drawn": true, "infantry": true, "scene": "group", "own": false, "grounds": ["sand", "grey"], "zooms": ["z1", "z063"]}
const LOOKS := {
	"picked": {},
	# The game's own shadows, as built.
	"built": {"own": true, "drawn": false},
	"built-low": {"own": true, "drawn": false, "quality": GraphicsSettings.LOW, "grounds": ["sand"], "zooms": ["z063"]},
	"built-marks": {"own": true, "drawn": false, "scene": "marks"},
	"built-vehicles": {"own": true, "drawn": false, "scene": "vehicles", "grounds": ["sand"]},
	# No unit shadows: the baseline the visible shadow pixels are counted against.
	"none": {"drawn": false},
	"turn-rhombus": {"turn": "rhombus"},
	"turn-hull": {"turn": "hull"},
	"offset-sixth": {"offset": 1.0 / 6.0},
	"offset-third": {"offset": 1.0 / 3.0},
	"offset-half": {"offset": 0.5},
	"low-none": {"quality": GraphicsSettings.LOW, "drawn": false},
	"low-hull": {"quality": GraphicsSettings.LOW, "infantry": false},
	"grey-40": {"alpha": 0.4, "grounds": ["grey"]},
	"grey-50": {"alpha": 0.5, "grounds": ["grey"]},
	"horde-darken": {"scene": "horde"},
	"horde-cap": {"scene": "horde", "cap": true},
	# Two blocks half a cell apart, as when one group drives through another.
	"passing-darken": {"scene": "passing", "grounds": ["sand"]},
	"passing-cap": {"scene": "passing", "cap": true, "grounds": ["sand"]},
	"heads-none": {"scene": "headings", "drawn": false, "grounds": ["sand"]},
	"heads-grid": {"scene": "headings", "grounds": ["sand"]},
	"heads-rhombus": {"scene": "headings", "turn": "rhombus", "grounds": ["sand"]},
	"heads-hull": {"scene": "headings", "turn": "hull", "grounds": ["sand"]},
	# Not picks: turning plus the offset step's third.
	"turn-rhombus-third": {"turn": "rhombus", "offset": 1.0 / 3.0, "grounds": ["sand"]},
	"turn-hull-third": {"turn": "hull", "offset": 1.0 / 3.0, "grounds": ["sand"]},
}

class FixedTurrets extends Director:
	func update(_objects: Array[Dictionary], _state: Dictionary = {}) -> void:
		pass

var _frames: int = 0
var _failed: bool = false
var _reach := {}
var _hull_box := {}

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() not in [1, 2]:
		printerr("usage: godot --path game --script res://scripts/lab/shadow_capture.gd -- OUTPUT_DIR [LOOK]")
		quit(1)
		return
	process_frame.connect(_watch)
	_run(args[0], args[1] if args.size() == 2 else "")

func _watch() -> void:
	_frames += 1
	if _frames > FRAME_CAP: _fail("frame cap %d reached" % FRAME_CAP)

func _run(directory: String, only: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	RenderingServer.set_default_clear_color(Palette.CANVAS)
	for kind: String in VEHICLES:
		_measure(kind)
		print("SHADOW %s reach %.3f cells, rhombus %d x %d px at zoom 1, hull box %s cells" % [kind, _reach[kind], roundi(64 * sqrt(2.0) * _reach[kind]), roundi(32 * sqrt(2.0) * _reach[kind]), _hull_box[kind].size])
	var count: int = 0
	for look: String in LOOKS:
		if not only.is_empty() and look != only: continue
		var spec: Dictionary = BASE.merged(LOOKS[look], true)
		for ground: String in spec.grounds:
			for zoom: String in spec.zooms:
				var path: String = directory.path_join("%s-%s-%s.png" % [look, ground, zoom])
				if not await _shoot(spec, GROUNDS[ground], ZOOMS[zoom], path): return
				print("saved ", path)
				count += 1
	if count == 0:
		_fail("no look named %s" % only)
		return
	print("SHADOW CAPTURE DONE %d shots" % count)
	quit(0)

# The shape audit's ground reach (WorldBatch.hull_reach) and the hull parts' ground box at heading 0, detail 0.
func _measure(kind: String) -> void:
	var role: StringName = WorldBatch.kind_info(kind)[0]
	var specs: Array[Dictionary] = Shapes.parts(role, 0)
	var ahead := PackedVector2Array()
	for part in specs.size():
		if specs[part].angle == &"turret": continue
		var mesh: Dictionary = Bake.mesh(role, part, 0, 0)
		for i: int in mesh.points.size(): ahead.append(Iso.plane_to_world(mesh.points[i] + Vector2(0, mesh.lifts[i])))
	var box := Rect2(ahead[0], Vector2.ZERO)
	for point in ahead: box = box.expand(point)
	_reach[kind] = WorldBatch.hull_reach(role)
	_hull_box[kind] = box

func _shoot(spec: Dictionary, biome: int, zoom: float, path: String) -> bool:
	var port := SubViewport.new()
	port.size = SIZE
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	var view := WorldView.new()
	port.add_child(view)
	var camera := Camera2D.new()
	port.add_child(camera)
	camera.make_current()
	camera.position = Iso.world_to_plane(WORLD_CENTRE)
	camera.zoom = Vector2.ONE * zoom
	var placed: Variant = _world(spec.scene, zoom)
	if placed == null: return false
	var turrets := FixedTurrets.new()
	turrets._angles = placed.turrets
	view.set_visuals(turrets)
	view.set_biome(biome)
	view.set_quality(spec.quality)
	view.set_zoom(zoom)
	view.set_state(placed.state, placed.selected)
	if not spec.own:
		for item: Dictionary in view._items:
			item.shadow = 0.0
			item.hull_shadow = Vector2.ZERO
		view._rebuild_batch()
	if spec.drawn: _add_shadows(view, placed.state, spec)
	for i in SETTLE_FRAMES: await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = port.get_texture().get_image()
	port.free()
	if image.get_size() != SIZE:
		_fail("%s is %s, not %s" % [path, image.get_size(), SIZE])
		return false
	if LabCapture._blank(image):
		_fail("%s is blank" % path)
		return false
	if image.get_region(CROP).save_png(path) != OK:
		_fail("cannot save %s" % path)
		return false
	return true

# Shadows under the bodies, where the batch draws today's. Capped, one group faded as a whole so overlaps never add up; uncapped
# polygons draw straight, since a group holding 30 % polygons composites to about 33 % (measured on these captures).
func _add_shadows(view: Node2D, state: Dictionary, spec: Dictionary) -> void:
	var layer := Node2D.new()
	layer.show_behind_parent = true
	var colour := Color(0, 0, 0, 1.0 if spec.cap else spec.alpha)
	var polygons: Array[PackedVector2Array] = []
	for entity: Dictionary in state.entities:
		var shape: PackedVector2Array = _shadow(entity, spec)
		if not shape.is_empty(): polygons.append(shape)
	layer.draw.connect(func() -> void:
		for polygon in polygons: layer.draw_colored_polygon(polygon, colour))
	var top: Node2D = layer
	if spec.cap:
		top = CanvasGroup.new()
		top.show_behind_parent = true
		top.self_modulate.a = spec.alpha
		top.add_child(layer)
	view.add_child(top)
	view.move_child(top, view.get_node("Bodies").get_index())

func _shadow(entity: Dictionary, spec: Dictionary) -> PackedVector2Array:
	var anchor := Vector2(entity.position[0], entity.position[1])
	var centre: Vector2 = Iso.world_to_plane(anchor)
	if Registry.kind(entity.kind)["class"] != "vehicle":
		if not spec.infantry: return PackedVector2Array()
		return PackedVector2Array([centre + Vector2(0, -INFANTRY_RADIUS), centre + Vector2(INFANTRY_RADIUS, 0), centre + Vector2(0, INFANTRY_RADIUS), centre + Vector2(-INFANTRY_RADIUS, 0)])
	var reach: float = _reach[entity.kind]
	var heading: float = atan2(entity.heading[1], entity.heading[0])
	var corners: Array[Vector2] = []
	match spec.turn:
		"grid": for k in 4: corners.append(Vector2.from_angle(-PI * 0.75 + k * PI / 2) * reach)
		"rhombus": for k in 4: corners.append(Vector2.from_angle(heading - PI * 0.75 + k * PI / 2) * reach)
		"hull":
			var box: Rect2 = _hull_box[entity.kind]
			for corner: Vector2 in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]: corners.append(corner.rotated(heading))
	# Away from the light on the left: down-right by a share of the rhombus's own half width and half height.
	var shift: Vector2 = Vector2(32, 16) * sqrt(2.0) * reach * spec.offset
	var shape := PackedVector2Array()
	for corner in corners: shape.append(Iso.world_to_plane(anchor + corner) + shift)
	return shape

# Group centres sit where heavies.html draws them on screen, so every capture shares the picked picture's frame.
func _world(scene: String, zoom: float) -> Variant:
	var sim := Simulation.new([], Vector2i(64, 64))
	for player in range(1, 5): sim.add_player(player, 20000)
	Fixture.reveal(sim)
	var headings := {}
	var turrets := {}
	var plants := {}
	for place: Array in _places(scene):
		var screen: Vector2 = place[1] - Vector2(SIZE) / 2.0
		var centre: Vector2 = Iso.plane_to_world(Iso.world_to_plane(WORLD_CENTRE) + screen / zoom)
		for entry: Array in place[2]:
			var id: int = sim.spawn(place[0], centre + entry[1], entry[0], {})
			if id == -1:
				_fail("spawn of %s refused" % entry[0])
				return null
			headings[id] = entry[2]
			turrets[id] = entry[3]
		if scene == "group":
			var origin: Vector2 = centre + PLANT_CENTRE - Vector2.ONE
			plants[Fixture.add_completed(sim, place[0], "china_power_plant", Vector2i(origin.round()))] = origin
	var state: Dictionary = sim.snapshot()
	var selected: Array[int] = []
	for entity: Dictionary in state.entities:
		entity.heading = [cos(headings[entity.id]), sin(headings[entity.id])]
		if scene == "marks": _mark(entity, selected)
	for building: Dictionary in state.buildings:
		building.origin = [plants[building.id].x, plants[building.id].y]
	return {"state": state, "turrets": turrets, "selected": selected}

# Selected and damaged, so brackets and bars show; the kinds that horde wear their ring.
func _mark(entity: Dictionary, selected: Array[int]) -> void:
	selected.append(entity.id)
	entity.hp = entity.max_hp * 3 / 5
	if Registry.kind(entity.kind).has("horde") and entity.combat != null: entity.combat.horde = 1

# Owner, screen centre, units; "headings" is one Twin-Gun per compass heading, 160 px apart across the band.
func _places(scene: String) -> Array:
	var places: Array = []
	if scene == "headings":
		for k in 8: places.append([1, Vector2(80 + 160 * k, GROUP_Y), [["china_heavy_tank", Vector2.ZERO, k * PI / 4, k * PI / 4]]])
		return places
	if scene == "vehicles":
		for k in UNPICTURED.size(): places.append([1, Vector2(1280.0 / UNPICTURED.size() * (k + 0.5), GROUP_Y), [[UNPICTURED[k], Vector2.ZERO, 0.6, 0.6]]])
		return places
	for owner in range(1, 5):
		var units: Array = GROUP if scene == "group" else _marked_horde() if scene == "marks" else _horde(Vector2.ZERO)
		if scene == "passing": units = units + _horde(Vector2(0.5, 0.5))
		places.append([owner, Vector2(160 + 320 * (owner - 1), GROUP_Y), units])
	return places

func _horde(shift: Vector2) -> Array:
	var units: Array = []
	for row in 3:
		for column in 3:
			units.append(["china_heavy_tank", Vector2(column - 1, row - 1) * HORDE_STEP + shift, 0.6, 0.6])
	return units

# Five Medium Tanks, a horde, at the corners and centre of the block; Twin-Guns between them.
func _marked_horde() -> Array:
	var units: Array = _horde(Vector2.ZERO)
	for k in units.size():
		if k % 2 == 0: units[k][0] = "china_light_vehicle"
	return units

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("shadow_capture: ", message)
	quit(1)
