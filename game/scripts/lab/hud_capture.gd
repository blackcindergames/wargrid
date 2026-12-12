extends SceneTree

const SimPump = preload("res://scripts/match/sim_pump.gd")
const MatchScreen = preload("res://scripts/match/match_screen.gd")
const RefusalWords = preload("res://scripts/match/refusal_words.gd")
const LabCapture = preload("res://scripts/lab/lab_capture.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const ProductionStrip = preload("res://scripts/match/production_strip.gd")
const Skirmish = preload("res://scenes/skirmish.tscn")
const BaseScene = preload("res://tests/test_base_scene.gd")
const HudTests = preload("res://tests/test_hud.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const SkirmishTests = preload("res://tests/test_skirmish_scene.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const View = preload("res://scripts/presentation/world_view.gd")

const SETTLE_FRAMES: int = 3
const FRAME_CAP: int = 6000
const LONGEST: String = "No reachable builder approach"
const ROWS: Array = [["china_tank", 20], ["china_light_vehicle", 20], ["china_rifle_infantry", 10], ["china_rocket_infantry", 34], ["china_collector", 12]]

var _hud := HudTests.new()
var _overlays := OverlayTests.new()
var _skirmish := SkirmishTests.new()
var _base := BaseScene.new()
var _main: Node
var _port: SubViewport
var _saved: String = ""
var _begun: bool = false
var _frames: int = 0
var _failed: bool = false
var _problems: PackedStringArray = []

func shots() -> Array[Dictionary]:
	var one: Array = [BaseScene.HUD_SIZES[0]]
	return [
		_shot("slab", _slab_armed.bind(5300, "china_defence"), "4100"),
		_shot("slab-attack-armed", _slab_attack, ""),
		_shot("slab-army", _slab_army, ""),
		_shot("slab-builder", _slab_pick.bind("builder", 50000), "Build"),
		_shot("slab-poor", _slab_build.bind(500), "1200"),
		_shot("queue", _queue.bind(false), "QUEUE 9 / 9"),
		_shot("queue-empty", _queue.bind(true), "Nothing in production"),
		_shot("queue-rest", _queue.bind(false, false), "QUEUE 9 / 9", one),
		_shot("unload", _unload, ""),
		_shot("offline", _offline, "OFFLINE · LOW POWER"),
		_shot("sites", _panel.bind("", "paused", ""), "PAUSED · NO BUILDER"),
		_shot("sites-enemy", _panel.bind("", "", "enemy_site"), "UNDER CONSTRUCTION"),
		_shot("sites-factory", _panel.bind("", "factory", ""), "Right-click ground: rally point"),
		_shot("pile", _panel.bind("", "", "pile"), "CREDITS LEFT"),
		_shot("pile-empty", _panel.bind("", "", "empty"), "Empty"),
		_shot("core-one", _panel.bind("tank", "", ""), "Medium Tank"),
		_shot("core-plant", _panel.bind("", "plant", ""), "POWER"),
		_shot("core-enemy", _core_enemy, "Battle Tank"),
		_shot("core-site", _panel.bind("", "site", ""), "UNDER CONSTRUCTION"),
		_shot("rows-footer", _rows_held, "Click a kind"),
		_shot("rows-one", _rows.bind([["china_tank", 12]]), "12 selected · 1 kind"),
		_shot("rows-six", _rows.bind(_six_kinds()), "6 kinds", one),
		_shot("rows-more", _rows.bind(HudTests.NINE), "+4 kinds", one),
		_shot("collector-header", _rows.bind([["china_tank", 8], ["china_collector", 1]]), "1 idle collector"),
		_shot("collector-depot", _collector.bind("usa"), "WAITING AT SUPPLY DEPOT"),
		_shot("collector-cache", _collector.bind("frc"), "WAITING AT SUPPLY CACHE"),
		_shot("collector-no-depot", _no_depot, "NO SUPPLY DEPOT"),
		_shot("refusal", _refusal, "Not enough credits"),
		_shot("refusal-longest", _refusal_longest, RefusalWords.line(LONGEST)),
		_shot("strip", _strip.bind(8), "4800"),
		_shot("low-power", _strip.bind(12), "LOW POWER · DEFENCES OFF"),
		_shot("preview-short", _hover_build.bind(800, "china_factory"), HudTests.MINUS + "1200"),
		_shot("preview-plant", _slab_armed.bind(4800, "usa_power_plant"), "8 / 15"),
		_shot("preview-frc", _hover_build.bind(800, "frc_factory", "frc"), HudTests.MINUS + "1700"),
		_shot("preview-hover", _hover_unit, "", one),
		_shot("chips-menu-free", _menu_chip.bind(false), "Esc"),
		_shot("chips-menu-held", _menu_chip.bind(true), ""),
		_shot("chips", _chips_worst.bind(false), "PLAYTEST"),
		_shot("chips-f3", _chips_f3, "PLAYTEST"),
		_shot("chips-f3-rule", _chips_worst.bind(true), "PLAYTEST"),
		_shot("chips-checklist", _chips_checklist, "1 / "),
		_shot("chips-form", _chips_form, "PLAYTEST"),
		_shot("chips-off", _chips_off, "Menu"),
		_shot("notice", _notice, "Waiting for player"),
		_shot("freeze", _freeze.bind(false), "Match stopped"),
		_shot("freeze-copied", _freeze.bind(true), "Match stopped"),
	]

static func _shot(stem: String, setup: Callable, expect: String, sizes: Array = BaseScene.HUD_SIZES) -> Dictionary:
	return {stem = stem, setup = setup, expect = expect, sizes = sizes}

static func _six_kinds() -> Array:
	return HudTests.ROSTERS.china.map(func(kind: String) -> Array: return [kind, 120 if kind.ends_with("rifle_infantry") else 2])

# The test helpers report through `runner.check`; a false one means the state was not reached.
func check(condition: bool, message: String) -> void:
	if not condition: _problems.append(message)

func _watch(cap: int) -> void:
	_frames += 1
	if _frames > cap: _fail("frame cap %d reached" % cap)

func _initialize() -> void:
	# Inline, so captures stay deterministic for pair looks now that a windowed run defaults to the worker.
	SimPump.force_mode_for_test("inline")
	MatchScreen.default_stop = 0 # these shots and crops were framed at zoom 1
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --path game --script res://scripts/lab/hud_capture.gd -- OUTPUT_DIR")
		quit(1)
		return
	process_frame.connect(_watch.bind(FRAME_CAP))
	_run(args[0])

func _run(directory: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	var count: int = 0
	for shot: Dictionary in shots():
		for pair: Array in shot.sizes:
			var window: Vector2i = pair[0]
			var stem: String = "%s-%dx%d" % [shot.stem, window.x, window.y]
			# Scratch settings and a fresh session per shot: the owner's files stay untouched, and a ticked item never leaks into the next picture.
			_saved = _overlays._begin(true, HudTests._longest_card().id)
			ProductionStrip.save_hint_seen()
			_begun = true
			_port = BaseScene.sized_port(self, window, pair[1])
			_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await (shot.setup as Callable).call()
			# The screen's `_process` keeps the chip current; it stays off here.
			_main._show_esc_chip()
			await _settle()
			if not shot.expect.is_empty() and not BaseScene.hud_text(_main).contains(shot.expect): check(false, "no '%s' on the HUD" % shot.expect)
			if not _problems.is_empty():
				_fail("%s: %s" % [stem, "; ".join(_problems)])
				return
			var image: Image = _port.get_texture().get_image()
			if LabCapture._blank(image):
				_fail("%s is blank" % stem)
				return
			var path: String = directory.path_join(stem + ".png")
			if image.save_png(path) != OK:
				_fail("cannot save %s" % path)
				return
			print("saved ", path)
			count += 1
			_port.free()
			_overlays._end(_saved)
			_begun = false
	print("CAPTURE DONE %d shots" % count)
	quit(0)

func _settle() -> void:
	for i in SETTLE_FRAMES: await process_frame
	# Process frames can run ahead of the renderer on a loaded host; read the picture only after a draw.
	await RenderingServer.frame_post_draw

func _scene() -> void:
	_main = await _overlays._scene(self, Skirmish, _port)
	_overlays._camera(_main)
	var overlay: Node = _main.get_node("HUD/Playtest")
	if overlay.get_node("Checklist").visible: overlay.toggle_checklist()

func _adopt(sim: RefCounted) -> void:
	_main.driver.adopt(sim)
	_main._reset_camera()
	_main._refresh()

func _economy(credits: int, used: int, available: int, faction: String = "") -> void:
	var row: Dictionary = HudModel.player(_main.driver.current().view, 1)
	row.merge({"credits": credits, "power_demand": used, "power_supply": available}, true)
	if not faction.is_empty(): row.faction = faction
	_main._refresh()

func _slab_world(credits: int, loaded: bool = false) -> Dictionary:
	await _scene()
	var ids: Dictionary = _hud._slab_world(self, _main, loaded, credits)
	_main._reset_camera()
	return ids

func _slab_pick(key: String, credits: int) -> void:
	var ids: Dictionary = await _slab_world(credits)
	HudTests._select(_main, ids[key] if ids[key] is Array else [ids[key]])

func _slab_armed(credits: int, kind: String, faction: String = "") -> void:
	var cell: Button = await _build_cell(credits, kind, faction)
	if cell != null: cell.pressed.emit()

# The pointer resting on a build cell, as ts-card-short and ts-card-frcshort draw it.
func _hover_build(credits: int, kind: String, faction: String = "") -> void:
	var cell: Button = await _build_cell(credits, kind, faction, true)
	if cell == null: return
	await _settle()
	HudTests._move(_port, cell.get_global_rect().get_center())
	await _settle()
	check(cell.is_hovered() and HudTests._forecasting(_main.hud), "the pointer on %s forecasts it" % kind)

func _build_cell(credits: int, kind: String, faction: String, prerequisites: bool = false) -> Button:
	var ids: Dictionary = await _slab_world(credits)
	# A missing prerequisite forecasts nothing (hud.gd `_hovered_kind`); the factories need their faction's supply building.
	if prerequisites: HudTests._prerequisites(_main)
	_economy(credits, 0 if faction == "frc" else 8, 0 if faction == "frc" else 10, faction)
	var builder: int = {"china": ids.builder, "usa": ids.usa_builder, "frc": ids.frc_builder}[kind.get_slice("_", 0)]
	HudTests._sub_grid(_main, builder)
	var cell: Button = HudTests._cell(_main, kind)
	check(cell != null, "%s not in the builder's sub-grid %s" % [kind, HudTests._card(_main)])
	return cell

# The China builder's sub-grid: the card a build starts from.
func _slab_build(credits: int) -> void:
	var ids: Dictionary = await _slab_world(credits)
	HudTests._sub_grid(_main, ids.builder)
	check(HudTests._cell(_main, "china_defence") != null, "the sub-grid shows the tower")

func _hover_unit() -> void:
	var ids: Dictionary = await _slab_world(50000)
	HudTests._prerequisites(_main)
	HudTests._select(_main, [], ids.factory)
	await _settle()
	var button: Button = _main.get_node("HUD/Economy/Card/Q")
	HudTests._move(_port, button.get_global_rect().get_center())
	await _settle()
	check(button.is_hovered() and HudTests._forecasting(_main.hud), "the pointer on the first unit button previews it")

func _slab_attack() -> void:
	await _slab_pick("tanks", 50000)
	_base.key(_main, KEY_A)
	check(_main.orders._attack_move_mode, "attack move armed")

func _slab_army() -> void:
	await _slab_pick("tanks", 50000)
	check(HudTests._cell(_main, "attack_move") != null and HudTests._cell(_main, "build") == null, "the order cells alone, no Build")

# P16 T1: the nine-entry queue on the production panel, the pointer on NOW; `empty` the factory with nothing queued.
func _queue(empty: bool, hovered: bool = true) -> void:
	var ids: Dictionary = await _slab_world(50000)
	HudTests._select(_main, [], ids.factory)
	if not empty: HudTests._nine(_main, ids.factory)
	await _settle()
	if empty or not hovered: return
	var now: Control = BaseScene.now_row(_main)
	check(now != null, "NOW shows")
	if now == null: return
	HudTests._move(_port, now.get_global_rect().get_center())
	await _settle()
	check((now as Button).is_hovered(), "the pointer is on NOW")

func _unload() -> void:
	var ids: Dictionary = await _slab_world(50000, true)
	HudTests._select(_main, [ids.car])
	check(HudTests._cell(_main, "unload") != null, "Unload shown for the loaded Scout Car")

func _offline() -> void:
	await _scene()
	var sim: RefCounted = Fixture.make_world(50000)
	sim.add_player(2, 1000)
	var tower: int = Fixture.add_completed(sim, 1, "china_defence", Vector2i(8, 10))
	_adopt(sim)
	HudTests._pick(_main, [], tower, -1)

func _panel_ids() -> Dictionary:
	await _scene()
	var ids: Dictionary = _hud._panel_world(_main)
	_main._reset_camera()
	return ids

func _panel(unit: String, building: String, inspected: String) -> void:
	var ids: Dictionary = await _panel_ids()
	HudTests._pick(_main, [ids[unit]] if not unit.is_empty() else [], ids.get(building, -1), ids.get(inspected, -1))

func _core_enemy() -> void:
	await _panel("", "", "enemy")
	check(_main.hud.panel_edge() == View.owner_color(2), "the enemy's edge colour")

func _rows(groups: Array) -> Dictionary:
	await _scene()
	var ids: Dictionary = HudTests._rows_world(_main, groups)
	_main._reset_camera()
	return ids

# Militia die under the pointer and hold at 0; the pointer then moves on to the Rotary Gun Tank row.
func _rows_held() -> void:
	var ids: Dictionary = await _rows(ROWS)
	await _settle()
	HudTests._move(_port, HudTests._row(_main, "china_rifle_infantry").get_global_rect().get_center())
	await _settle()
	for id: int in ids.china_rifle_infantry: _main.driver.pump.live().remove_object(id)
	BaseScene.publish(_main)
	await _settle()
	HudTests._move(_port, HudTests._row(_main, "china_tank").get_global_rect().get_center())
	await _settle()
	BaseScene.publish(_main)
	var held: Button = HudTests._row(_main, "china_rifle_infantry")
	check(held != null and (held.get_node("Count") as Label).text == "0", "the Militia row holds at 0")

func _collector(faction: String) -> void:
	var ids: Dictionary = await _panel_ids()
	HudTests._waiting_collector(_main, ids.collector, faction)

func _no_depot() -> void:
	await _scene()
	var sim: RefCounted = Fixture.make_world(50000)
	sim.add_supply_source(Vector2i(24, 4), 200)
	var truck: int = sim.spawn(1, Vector2(12.5, 8.5), "usa_collector")
	_adopt(sim)
	HudTests._waiting_collector(_main, truck, "usa")
	var units: RefCounted = _main.shown_state.units
	if not units.phases.has("idle"): units.phases.append("idle")
	units.phase[units.index_of(truck)] = units.phases.find("idle")
	_main._show(_main.shown_state)

func _refusal() -> void:
	var ids: Dictionary = await _slab_world(500)
	HudTests._select(_main, [], ids.factory)
	_main.refuse("Insufficient credits", "")

func _refusal_longest() -> void:
	await _rows(HudTests.ROSTERS.china.map(func(kind: String) -> Array: return [kind, 1]))
	_main.refuse(LONGEST, "")

func _strip(used: int) -> void:
	await _scene()
	_economy(4800, used, 10)

func _menu_chip(held: bool) -> void:
	await _scene()
	if held: BaseScene.select_own_unit(_main)
	else: HudTests._select(_main, [])
	_main._show_esc_chip()
	var esc: Control = _main.get_node("HUD/MenuChip").find_child("EscChip", true, false)
	check(esc.modulate.a == (0.0 if held else 1.0), "the Esc chip %s" % ("faded" if held else "shown"))

func _f3() -> void:
	_main.get_node("HUD/PerfOverlay").toggle()

func _chips_worst(f3: bool) -> void:
	var ids: Dictionary = await _slab_world(50000)
	HudTests._select(_main, [], ids.factory)
	HudTests._nine(_main, ids.factory)
	var overlay: Node = _main.get_node("HUD/Playtest")
	overlay.toggle_checklist()
	overlay.open_marker()
	if f3: _f3()

func _chips_f3() -> void:
	await _scene()
	_f3()

func _chips_checklist() -> void:
	var ids: Dictionary = await _slab_world(50000)
	HudTests._select(_main, [], ids.plant)
	var list: Node = _main.get_node("HUD/Playtest/Checklist")
	_main.get_node("HUD/Playtest").toggle_checklist()
	(list.find_children("*", "CheckBox", true, false)[0] as CheckBox).button_pressed = true
	_f3()

func _chips_form() -> void:
	var ids: Dictionary = await _slab_world(50000)
	HudTests._select(_main, [], ids.plant)
	var overlay: Node = _main.get_node("HUD/Playtest")
	overlay.toggle_checklist()
	overlay.open_marker()
	_f3()

func _chips_off() -> void:
	await _scene()
	_main.get_node("HUD/Playtest").set_active(false)
	_f3()

# An online match still waiting has no units to select, so the notice goes on an offline slab as test_slab_rect does.
func _notice() -> void:
	await _slab_pick("tanks", 50000)
	_main.hud._show_notice("Waiting for player 2")

func _freeze(copied: bool) -> void:
	await _scene()
	var world: Dictionary = _skirmish._frozen_arena(_main)
	HudTests._select(_main, [world.ids.builder])
	world.pump.fail_next = true
	BaseScene.tick(_main)
	await _settle()
	if not copied: return
	_main.get_node(SkirmishTests.COPY).pressed.emit()
	check(_main.get_node(SkirmishTests.COPY).text == "Report copied" and world.copied.size() == 1, "Copy report copied once into the stub")

func _fail(message: String) -> void:
	if _failed: return
	_failed = true
	printerr("hud_capture: ", message)
	if is_instance_valid(_port): _port.free()
	if _begun: _overlays._end(_saved)
	quit(1)
