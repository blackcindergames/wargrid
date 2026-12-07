extends Node

# P33 minimap lab: the old A and the four variants of the owner's round (minimap-projection, 2026-12-05), shown on
# the match's own minimap and the launcher's preview, over a match in progress on each shipped map.
const MatchScreen = preload("res://scripts/match/match_screen.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const SkirmishScene = preload("res://scenes/skirmish.tscn")
const MapProjection = preload("res://scripts/presentation/map_projection.gd")
const Minimap = preload("res://scripts/presentation/minimap.gd")
const MapPreview = preload("res://scripts/presentation/map_preview.gd")
const Palette = preload("res://scripts/presentation/palette.gd")

const VARIANTS: Array[Dictionary] = [
	{"name": "A (old)", "projection": MapProjection.A, "dressed": false},
	{"name": "B plain", "projection": MapProjection.B, "dressed": false},
	{"name": "B dressed", "projection": MapProjection.B, "dressed": true},
	{"name": "C plain", "projection": MapProjection.C, "dressed": false},
	{"name": "C dressed", "projection": MapProjection.C, "dressed": true},
]
const FACTIONS := {1: "usa", 2: "china"}
const TEAM_FACTIONS: Array[String] = ["usa", "china", "frc"]
const SESSION_SIZE := Vector2i(1280, 800)
# Four minutes in: both bases stand and the first wave (Skirmish.FIRST_WAVE_TICK) is out on the map.
const SETTLE_TICKS: int = 7200
# The lab's match must never touch the owner's playtest sitting.
const PLAYTESTS: String = "user://minimap_lab_playtests"

var settle_ticks: int = SETTLE_TICKS
# 0 keeps the two seats facing each other; N seats N against N as the launcher fills a team match.
var per_side: int = 0
# Off in captures and tests: the match stands still at the settled tick.
var live: bool = true
var variant_index: int = 0
var map_index: int = 0
# The P33 marker round's looks (user, 2026-12-07), over whichever projection Tab shows.
var marker_index: int = Minimap.MARKER_SETS.keys().find(Minimap.DEFAULT_MARKERS)
var terrain_index: int = Minimap.TERRAINS.keys().find(Minimap.DEFAULT_TERRAIN)
var keyline: bool = true
# Called with the settled simulation before the screen adopts it; a Vector2 it returns is the cell the camera centres on.
var stage: Callable
var _screen: MatchScreen
var _saved: Array = []
@onready var _status: Label = $Lab/Panel/Rows/Status
@onready var _preview: MapPreview = $Lab/Panel/Rows/Preview

static func maps() -> Array:
	return MatchSettings.PLAY_MAPS.keys()

static func map_data(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(MatchSettings.map_path(id)))

# Seat 1 and the start farthest from it, so the two armies spread over the whole map.
static func seats(id: String) -> Array[int]:
	var starts: Array = map_data(id).starts
	var home := Vector2(starts[0].cell[0], starts[0].cell[1])
	var far: Dictionary = starts[0]
	for start: Dictionary in starts:
		if Vector2(start.cell[0], start.cell[1]).distance_to(home) > Vector2(far.cell[0], far.cell[1]).distance_to(home): far = start
	return [int(starts[0].seat), int(far.seat)]

# Player 1 on the map's first start, the rest by the launcher's fill rule: allies beside it, the other side farthest.
static func team_seats(id: String, side: int) -> Array[int]:
	var first: int = int(map_data(id).starts[0].seat)
	return MatchSettings.starts(id, 0, MatchSettings.teams(side, side), {"chosen": [{"player": 1, "start": first}]})

static func team_factions(count: int) -> Dictionary:
	var result := {}
	for player in range(1, count + 1): result[player] = TEAM_FACTIONS[(player - 1) % TEAM_FACTIONS.size()]
	return result

static func default_variant() -> int:
	for i in VARIANTS.size():
		if VARIANTS[i].projection == MapProjection.DEFAULT and VARIANTS[i].dressed == MapProjection.DRESSED: return i
	return -1

func _ready() -> void:
	_saved = [MatchScreen.map_path, MatchScreen.starts, MatchScreen.factions, PlaytestSession.dir, PlaytestSession.current, MatchScreen.teams]
	PlaytestSession.dir = PLAYTESTS
	PlaytestSession.current = null
	if get_tree().current_scene == self: _start_session()
	show_map(0)

func _exit_tree() -> void:
	MatchScreen.map_path = _saved[0]
	MatchScreen.starts = _saved[1]
	MatchScreen.factions = _saved[2]
	PlaytestSession.dir = _saved[3]
	PlaytestSession.current = _saved[4]
	MatchScreen.teams = _saved[5]
	if not DirAccess.dir_exists_absolute(PLAYTESTS): return
	for file: String in DirAccess.get_files_at(PLAYTESTS): DirAccess.remove_absolute(PLAYTESTS.path_join(file))
	DirAccess.remove_absolute(PLAYTESTS)

# Only the running main scene: a test or capture viewport keeps its own size.
func _start_session() -> void:
	var window: Window = get_window()
	window.size = SESSION_SIZE
	window.content_scale_size = SESSION_SIZE

func screen() -> MatchScreen:
	return _screen

func minimap() -> Minimap:
	return _screen.hud.minimap

func preview() -> MapPreview:
	return _preview

func map_id() -> String:
	return maps()[map_index]

func show_map(index: int) -> void:
	map_index = posmod(index, maps().size())
	var chosen: Array[int] = seats(map_id()) if per_side == 0 else team_seats(map_id(), per_side)
	MatchScreen.map_path = MatchSettings.map_path(map_id())
	MatchScreen.starts = chosen
	MatchScreen.factions = FACTIONS if per_side == 0 else team_factions(chosen.size())
	var teams: Array[int] = []
	if per_side > 0: teams = MatchSettings.teams(per_side, per_side)
	MatchScreen.teams = teams
	# Freed at once: a screen left waiting would still answer the viewport's resize.
	if _screen != null: _screen.free()
	_screen = SkirmishScene.instantiate()
	add_child(_screen)
	move_child(_screen, 0)
	if not live:
		_screen.set_process(false)
		_screen.set_physics_process(false)
	var sim: Simulation = _settled(chosen)
	var focus: Variant = stage.call(sim) if stage.is_valid() else null
	_screen.driver.adopt(sim)
	_screen._reset_camera()
	if focus is Vector2: _screen._move_camera(_screen._landing(focus))
	_screen._refresh()
	_screen._playtest.set_active(false)
	# The fog note would sit beside the minimap in every look being compared.
	_screen.get_node("HUD/Hud/GroupLine").visible = false
	minimap().show_camera(_screen.visible_plane())
	_preview.show_map(map_data(map_id()))
	var colours := {}
	for i in chosen.size(): colours[chosen[i]] = Palette.owner_colors(i + 1, false)[0]
	_preview.show_starts(colours, {})
	apply_variant()

# Every seat runs the skirmish bot up to the settle tick; from there the match screen's own bots play the others.
func _settled(chosen: Array[int]) -> Simulation:
	var sim: Simulation = Skirmish.create(true, "human", MatchScreen.factions, MatchScreen.map_path, chosen, chosen.size(), MatchScreen.teams)
	var players: Array[int] = []
	for player in range(1, chosen.size() + 1): players.append(player)
	while sim.tick() < settle_ticks:
		Skirmish.issue_opponents(sim, players)
		sim.step()
	return sim

func step_variant(direction: int) -> void:
	variant_index = posmod(variant_index + direction, VARIANTS.size())
	apply_variant()

func apply_variant() -> void:
	var variant: Dictionary = VARIANTS[variant_index]
	minimap().set_projection(variant.projection, variant.dressed)
	_preview.projection = variant.projection
	_preview.dressed = variant.dressed
	_preview.queue_redraw()
	minimap().set_look(Minimap.MARKER_SETS.keys()[marker_index], Minimap.TERRAINS.keys()[terrain_index], keyline)
	flash_tips()
	_status.text = status_text()

func step_look(markers: int, terrain: int, toggle_keyline: bool) -> void:
	marker_index = posmod(marker_index + markers, Minimap.MARKER_SETS.size())
	terrain_index = posmod(terrain_index + terrain, Minimap.TERRAINS.size())
	keyline = keyline != toggle_keyline
	apply_variant()

# A ring at each tip of the map, the marks a variant must keep inside the slot.
func flash_tips() -> void:
	var map: Minimap = minimap()
	var born: int = map.now_msec.call()
	map.flashes.clear()
	for tip: Vector2 in MapProjection.corners(Rect2(Vector2.ZERO, _screen.map_size)):
		map.flashes.append({"at": tip, "ally": false, "born": born})
	map.get_node("Overlay").queue_redraw()

func status_text() -> String:
	var look: String = "%s · %s%s" % [Minimap.MARKER_SETS.keys()[marker_index], Minimap.TERRAINS.keys()[terrain_index], " · keyline" if keyline else ""]
	return "%s · %s · %s %dx%d" % [VARIANTS[variant_index].name, look, MatchSettings.PLAY_MAPS[map_id()], _screen.map_size.x, _screen.map_size.y]

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# The match menu keeps its own Tab and keys.
	if key == null or not key.pressed or key.echo or _screen.menu_open(): return
	match key.physical_keycode:
		KEY_TAB: step_variant(-1 if key.shift_pressed else 1)
		KEY_BRACKETLEFT: show_map(map_index - 1)
		KEY_BRACKETRIGHT: show_map(map_index + 1)
		KEY_T: flash_tips()
		KEY_M: step_look(-1 if key.shift_pressed else 1, 0, false)
		KEY_G: step_look(0, 1, false)
		KEY_K: step_look(0, 0, true)
		_: return
	get_viewport().set_input_as_handled()
