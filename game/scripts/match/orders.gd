extends RefCounted

const Iso = preload("res://scripts/presentation/isometric.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const RefusalWords = preload("res://scripts/match/refusal_words.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const SoundDirector = preload("res://scripts/presentation/sound_director.gd")
const ControlGroups = preload("res://scripts/match/control_groups.gd")
const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const Cursors = preload("res://scripts/presentation/cursors.gd")
const BUILDER_LOST: String = "Builder lost"
const GROUPS_UNITS_ONLY: String = "Groups hold units only"
# A Space spot has no footprint; the ring starts from a 2 x 2 cell diamond around it.
const SPOT_CELLS := Vector2(2, 2)
# Two seconds of ticks (queue follow-up round's accidental-cancel window).
const ACCIDENT_TICKS: int = 60
const WHEEL_QUIET_MSEC: int = 100

var selected_ids: Array[int] = []
var selected_building_id: int = -1
var groups := ControlGroups.new()
var inspected_id: int = -1
var _screen: Node
var _selecting: bool = false
var _dragged: bool = false
var _start: Vector2 # on the plane, so a camera move under a drag keeps the box on the ground
var _pointer: Vector2
var _start_selection: Array[int] = []
var _shift: bool = false
var _double: bool = false
var _ctrl: bool = false
var _alt: bool = false
# Native macOS sends trackpad scrolls as pan gestures, so its wheel events are notches with a small accelerated factor.
var wheel_notches: bool = OS.get_name() == "macOS"
# A browser's pixel-mode notch is factor 3 (100 px x 0.03), so a web burst needs that much per stop.
var wheel_step: float = 3.0 if OS.has_feature("web") else 1.0
var now_msec: Callable = Time.get_ticks_msec
var _wheel_msec: int = -WHEEL_QUIET_MSEC
var _wheel_direction: int = 0
var _wheel_sum: float = 0.0
var _placement_kind: String = ""
var _sub_grid: bool = false
var _preview_origin: Vector2i
var _preview_key: Array = []
var _attack_move_mode: bool = false
var ping_armed: bool = false
var _awaiting_build: String = ""
# Its refusal already beeped; a Builder lost in the next view stays quiet, any later one beeps.
var _build_refused: bool = false
# Any submit, re-arm or Esc after the build click bumps this, so a late refusal reopens placement only over an untouched selection.
var gestures: int = 0
var accidental_cancels: int = 0
var _last_cancel: Dictionary = {}
# Produce orders sent and not yet answered, so a second Shift-click in the same view sends only what is left.
var _producing: Array[Dictionary] = []
var _awaiting_from: Array = []
var _answer: Dictionary = {}
var _start_pending: bool = true
# Headless reads of the cursor stay at the arrow, so tests swap this for a recorder of (name, pan direction).
static var set_cursor: Callable = Cursors.apply
# What a click under the pointer sends (P39): the click itself and the cursor read this one resolver.
var click: Dictionary = {"command": {}, "reason": ""}
var _hover_at: Vector2
var _hover_hud: bool = false
var _over_own: bool = false
var _motion_pick: Dictionary = {}
var _closed_map: Dictionary = {}
var _closed_cells: Dictionary = {}
var _cursor: Array = []

func _init(screen: Node) -> void:
	_screen = screen

func handle(event: InputEvent) -> void:
	_motion_pick = {}
	_take(event)
	refresh_cursor()
	_motion_pick = {}

func _take(event: InputEvent) -> void:
	if not takes_orders(): return
	if event.is_action_pressed("deselect"):
		# An armed ping is the outer layer, so this Esc only disarms it.
		if not ping_armed: inspected_id = -1
		gestures += 1
	var mouse := event as InputEventMouse
	var on_hud: bool = mouse != null and _screen.hud.blocks(mouse.position)
	_hover(event, on_hud)
	# A press that began on the map ends over a panel: only a drag goes on there, never a click, an order or the ghost.
	if on_hud and not _selecting: return
	if _wheel_zoom(event): return
	if _card_key(event) or _group_key(event) or _camera_key(event) or _ping_key(event) or _ping_input(event): return
	if _placement_kind.is_empty() and (_combat_input(event) or _sub_grid_escape(event)): return
	if not _placement_kind.is_empty():
		_placement_input(event)
		return
	if _building_input(event): return
	_selection_input(event, on_hud)

# Web trackpads and Windows precision touchpads send bursts of small wheel events (Godot 4.7.2 platform/web/display_server_web.cpp:687-707, platform/windows/display_server_windows.cpp:6471-6484), so within a burst the factors add up to one stop each.
func _wheel_zoom(event: InputEvent) -> bool:
	var wheel := event as InputEventMouseButton
	if wheel == null or not wheel.pressed or not wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: return false
	var direction: int = 1 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1
	var now: int = now_msec.call()
	var quiet: bool = now - _wheel_msec >= WHEEL_QUIET_MSEC or direction != _wheel_direction
	_wheel_msec = now
	_wheel_direction = direction
	_wheel_sum = 0.0 if quiet else _wheel_sum + wheel.factor
	if not (quiet or wheel_notches or _wheel_sum >= wheel_step): return true
	_wheel_sum = 0.0
	_screen.change_zoom(direction, wheel.position)
	return true

func takes_orders() -> bool:
	return not _screen.shown_over() and not _screen.frozen() and not _screen._playtest.holds_match()

# Every arm and disarm goes through here, so the attack-move cursor never outlives the mode.
func _set_attack_move(on: bool) -> void:
	if on: gestures += 1
	_attack_move_mode = on
	refresh_cursor()

func arm_attack_move() -> void:
	if not takes_orders() or busy() or selected_ids.is_empty(): return
	_set_ping(false)
	_set_attack_move(true)
	_screen._reshow()

func stop_selected() -> void:
	if not takes_orders() or busy() or selected_ids.is_empty(): return
	_set_attack_move(false)
	_set_ping(false)
	_screen._submit({"type":"stop","entity_ids":selected_ids.duplicate()})

func busy() -> bool:
	return _selecting or not _placement_kind.is_empty()

func escape_pending() -> bool:
	return _attack_move_mode or ping_armed or inspected_id != -1 or _selecting or not selected_ids.is_empty() or not _placement_kind.is_empty() or selected_building_id != -1

func reset() -> void:
	accidental_cancels = 0
	_last_cancel = {}
	_producing.clear()
	selected_ids.clear()
	selected_building_id = -1
	inspected_id = -1
	_placement_kind = ""
	_sub_grid = false
	_set_attack_move(false)
	_set_ping(false)
	_awaiting_build = ""
	_build_refused = false
	_answer = {}
	_selecting = false
	_dragged = false
	_start_pending = true
	groups.reset()

# Online the seat owns nothing until its choose_faction step, so the start is the first view it owns anything in and takes orders in (3-6).
func select_start(state: Dictionary) -> void:
	var seat: int = _screen.local_player
	var units: RefCounted = state.units
	if not _start_pending or not takes_orders() or (not units.owner.has(seat) and not state.get("buildings", []).any(func(found: Dictionary) -> bool: return found.owner == seat)): return
	_start_pending = false
	if escape_pending(): return
	var kind: String = Registry.faction(HudModel.player(state, seat).get("faction", Registry.Factions.DEFAULT_FACTION)).get("start_unit", "")
	var start: int = -1
	for i: int in units.size():
		if units.owner[i] == seat and units.kinds[units.kind[i]] == kind and (start == -1 or units.id[i] < start): start = units.id[i]
	if start != -1: selected_ids.assign([start])

func prune(state: Dictionary) -> void:
	if selected_building_id != -1 and HudModel.building(state, selected_building_id).is_empty(): selected_building_id = -1
	var boarded: bool = not _placement_kind.is_empty() and selected_ids.size() == 1 and _contained(state.units, selected_ids[0])
	selected_ids.assign(selected_ids.filter(func(id: int) -> bool: return _outside(state.units, id)))
	if HudModel.inspected(state, inspected_id).is_empty() or _contained(state.units, inspected_id): inspected_id = -1
	if _sub_grid and _builder() == -1: _sub_grid = false
	var refused: bool = _build_refused
	_build_refused = false
	if not _placement_kind.is_empty() and _builder() == -1:
		_clear_placement()
		# A builder that went inside is safe, so the placement closes without a loss line.
		if not boarded: _screen.refuse(BUILDER_LOST, "" if refused else "error")

static func _contained(rows: RefCounted, id: int) -> bool:
	var i: int = rows.index_of(id)
	return i != -1 and (rows.flags[i] & ViewRows.CONTAINED) != 0

static func _outside(rows: RefCounted, id: int) -> bool:
	return rows.index_of(id) != -1 and not _contained(rows, id)

func view_selection() -> Array[int]:
	var ids: Array[int] = []
	if selected_building_id != -1: ids.append(selected_building_id)
	else: ids.assign(selected_ids)
	return ids

func is_selecting() -> bool:
	return _selecting

# Every grid key without Ctrl, Cmd or Alt is the card's (Shift too, so a held Shift never eats a press): it presses the cell shown under it, else nothing; never during a drag.
func _card_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not HudModel.GRID_KEYS.has(key.physical_keycode): return false
	if key.ctrl_pressed or key.meta_pressed or key.alt_pressed or is_selecting(): return true
	var action: String = ""
	for cell: Array in HudModel.card(_screen.shown_state, _screen._hud_selection(), _screen.local_player):
		if cell[0] == key.physical_keycode: action = cell[1]
	if action.is_empty(): _no_cell(key.physical_keycode)
	else: press_cell(action, key.shift_pressed)
	return true

# 1-9 recall, Shift adds, Ctrl or Cmd saves (Shift+Ctrl is the save for browsers that keep Ctrl+N, 3-18); Alt does nothing (3-17), nor does any of it during a drag or a placement.
func _group_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var slot: int = ControlGroups.KEYS.find(key.physical_keycode) if key != null else -1
	if slot == -1 or not key.pressed or key.echo: return false
	if is_selecting() or key.alt_pressed or not _placement_kind.is_empty(): return true
	if key.ctrl_pressed or key.meta_pressed: _save_group(slot)
	elif key.shift_pressed: _add_to_group(slot)
	else: _recall_group(slot)
	return true

# H centres on the Headquarters (again: back) and Space on the last base attack; the camera moves in placement and the sub-grid too, never during a drag.
func _camera_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not key.physical_keycode in [KEY_H, KEY_SPACE]: return false
	if key.ctrl_pressed or key.meta_pressed or key.alt_pressed or is_selecting() or _screen.menu_open(): return true
	if key.physical_keycode == KEY_H:
		var home: Dictionary = HudModel.home_building(_screen.shown_state, _screen.local_player)
		if home.is_empty(): return true
		var origin := Vector2(home.origin[0], home.origin[1])
		var size := Vector2(Registry.kind(home.kind).get("footprint", Vector2i.ONE))
		if _screen.jump_home(origin + size / 2.0): _screen._view.show_arrival(origin, size, _screen._view.ARRIVAL_HOME, _screen.glide_seconds_left())
		return true
	var spot: Variant = _space_spot()
	if spot == null: return true
	_screen.centre_camera(spot)
	_screen._view.show_arrival(spot - SPOT_CELLS / 2.0, SPOT_CELLS, _screen._view.ARRIVAL_ATTACK, _screen.glide_seconds_left())
	return true

# The latest shown alert with a spot, kept after its line hides; attacks keep their own pick between own and allied (user, 2026-11-21).
func _space_spot() -> Variant:
	var alert: Dictionary = _screen.hud.space_alert
	if alert.is_empty(): return null
	if alert.line in ["base_under_attack", "allied_base_under_attack"]: return _screen._sound.director.last_attack()
	return alert.spot

# Units only; a building or an inspected enemy leaves the group be, nothing selected empties it.
func _save_group(slot: int) -> void:
	if not selected_ids.is_empty(): groups.save(slot, selected_ids)
	elif selected_building_id == -1 and inspected_id == -1: groups.clear(slot)
	else:
		# Without a line a veteran reads the key as broken (PX F6).
		if selected_building_id != -1: _screen.refuse(GROUPS_UNITS_ONLY, "")
		return
	_report_group(slot)

func _add_to_group(slot: int) -> void:
	if selected_ids.is_empty(): return
	groups.add(slot, selected_ids)
	_report_group(slot)

func _report_group(slot: int) -> void:
	var count: int = groups.ids(slot).filter(_live).size()
	if count > 0: _screen.hud.group_saved(slot + 1, count)

func _live(id: int) -> bool:
	return not _unit(id).is_empty() and not _unit(id).inside

func _exists(id: int) -> bool:
	return not _unit(id).is_empty()

# A contained member stays in the group but is not selected while inside (ZH keeps riders in the squad).
# An all-dead group keeps the selection but still ends the modes, so the next click never fires a mode armed before the key.
func _recall_group(slot: int) -> void:
	var members: Array[int] = []
	members.assign(groups.ids(slot).filter(_exists))
	groups.keep(slot, members)
	var live: Array[int] = []
	live.assign(members.filter(_live))
	gestures += 1
	_sub_grid = false
	_set_attack_move(false)
	_set_ping(false)
	var centre: bool = groups.double_tap(slot)
	if not live.is_empty():
		selected_ids.assign(live)
		selected_building_id = -1
		inspected_id = -1
		if centre: _screen.centre_camera(_centroid(live))
	_screen._reshow()

# The production strip: a click ends a placement and selects the producer where it stands (`prune` and `_drop_stale_attack_move` then end the sub-grid and attack move); a double click also glides there.
func select_producer(id: int, jump: bool) -> void:
	var found: Dictionary = HudModel.building(_screen.shown_state, id)
	if not takes_orders() or found.get("owner", -1) != _screen.local_player or not found.get("completed", true): return
	if not _placement_kind.is_empty(): _clear_placement()
	_set_ping(false)
	gestures += 1
	selected_ids.clear()
	selected_building_id = id
	inspected_id = -1
	if jump: _screen.centre_camera(Vector2(found.origin[0], found.origin[1]) + Vector2(Registry.kind(found.kind).get("footprint", Vector2i.ONE)) / 2.0)
	_screen._reshow()

func _centroid(units: Array[int]) -> Vector2:
	var rows: RefCounted = _screen.shown_state.units
	var sum := Vector2.ZERO
	for id: int in units:
		var i: int = rows.index_of(id)
		sum += Vector2(rows.x[i], rows.y[i])
	return sum / units.size()

# A key or a click on a shown cell; the Hud's cells carry the actions of `HudModel.card`.
func press_cell(action: String, shift: bool = false) -> void:
	if not takes_orders(): return
	var blocked: Dictionary = HudModel.blocked(_screen.shown_state, _screen._hud_selection(), _screen.local_player, action)
	if not blocked.is_empty():
		gestures += 1
		_screen.refuse(blocked.reason, blocked.sound)
		_screen._reshow()
		return
	match action:
		"build": _open_build()
		"back": _back()
		"attack_move": arm_attack_move()
		"stop": stop_selected()
		"unload": _unload_selected()
		_: _press(action, shift)

func _no_cell(code: Key) -> void:
	if code != HudModel.BUILD_KEY or not selected_ids.is_empty() or selected_building_id != -1 or inspected_id != -1: return
	_screen.refuse(HudModel.select_builder(_screen.shown_state, _screen.local_player))
	_screen._reshow()

func _open_build() -> void:
	if _builder() == -1: _screen.refuse(HudModel.SELECT_ONE_BUILDER, "")
	else:
		_sub_grid = true
		_set_attack_move(false)
		_set_ping(false)
	_screen._reshow()

# Back cancels a placement to the sub-grid, else closes the sub-grid; like Esc, it keeps a late refusal from reopening placement.
func _back() -> void:
	gestures += 1
	if not _placement_kind.is_empty(): _clear_placement()
	else:
		_sub_grid = false
		_screen._reshow()

func _sub_grid_escape(event: InputEvent) -> bool:
	if not _sub_grid or is_selecting() or not event.is_action_pressed("deselect"): return false
	_back()
	return true

func _combat_input(event: InputEvent) -> bool:
	if _attack_move_mode and (event.is_action_pressed("deselect") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed)):
		_set_attack_move(false)
		_screen._reshow()
		return true
	if _attack_move_mode and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			var command: Dictionary = resolve(_screen._view.make_canvas_position_local(event.position)).command
			_set_attack_move(false)
			if not command.is_empty(): _screen._submit(command)
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and not is_selecting():
		return _right_click(_screen._view.make_canvas_position_local(event.position))
	return false

func _right_click(plane: Vector2) -> bool:
	var order: Dictionary = resolve(plane)
	if not order.reason.is_empty():
		_screen.refuse(order.reason, "")
		_screen._reshow()
		return true
	if order.command.is_empty(): return false
	_screen._submit(order.command)
	return true

# {command, reason}: what a click at this ground point sends now (the left click while attack-move is armed, else the
# right click), or the refusal said instead; read-only, so the cursor can ask it on every motion and refresh.
func resolve(plane: Vector2) -> Dictionary:
	if _attack_move_mode:
		var target: Vector2 = Iso.plane_to_world(plane)
		var armed: Array = selected_ids.filter(func(id: int) -> bool: return HudModel.is_armed_unit(_screen.shown_state, id, _screen.local_player))
		return _click({"type":"attack_move","entity_ids":armed,"target":[target.x,target.y]} if not armed.is_empty() else {})
	# Every right-click order needs a selection, so the picks below are skipped without one.
	if selected_ids.is_empty() and selected_building_id == -1: return _click({})
	var enemy: int = _screen._view.pick_target(plane, _screen.local_player)
	var defence: Dictionary = HudModel.building(_screen.shown_state, selected_building_id)
	if enemy != -1 and not defence.is_empty() and defence.owner == _screen.local_player and defence.completed and defence.get("combat") != null:
		return _click({"type":"defence_attack","building_id":defence.id,"target_id":enemy})
	if enemy != -1 and not selected_ids.is_empty(): return _click({"type":"attack","entity_ids":selected_ids.duplicate(),"target_id":enemy})
	var source: int = _screen._view.pick_source(plane)
	var context: Dictionary = _context_order(source if source != -1 else _screen._view.pick_object(plane))
	if not context.is_empty(): return context
	var rally: Dictionary = _rally(plane)
	if not rally.is_empty() or selected_ids.is_empty(): return _click(rally)
	var target: Vector2 = Iso.plane_to_world(plane)
	return _click({"type":"move","entity_ids":selected_ids.duplicate(),"target":[target.x,target.y]})

static func _click(command: Dictionary, reason: String = "") -> Dictionary:
	return {"command": command, "reason": reason}

func refresh_cursor() -> void:
	if _screen.shown_state.is_empty(): return
	# Children leave the tree before the screen's own _exit_tree disarms attack move.
	if not _screen._view.is_inside_tree():
		_put(["pointer", Vector2.ZERO])
		return
	var plane: Vector2 = _screen._view.make_canvas_position_local(_hover_at)
	click = _click({}) if _hover_hud or not takes_orders() or busy() else resolve(plane)
	var command: Dictionary = click.command
	_over_own = command.get("type") == "move" and _owner(_motion_pick if not _motion_pick.is_empty() else _screen._view.resolve_pick(plane)) == _screen.local_player
	_screen.driver.request_check(command.merged({"player": _screen.local_player}) if not command.is_empty() and not _over_own and _checked(command) else {})
	show_cursor()

# Only a change reaches the system cursor.
func show_cursor() -> void:
	_put(cursor())

func _put(shown: Array) -> void:
	if shown == _cursor: return
	_cursor = shown
	set_cursor.call(shown[0], shown[1])

# [name, pan direction]: a pan wins, then the armed ping's system cross, then what the click under the pointer does.
func cursor() -> Array:
	var pan: Vector2 = _screen.mouse_pan.anchor_offset() if _screen.mouse_pan.anchoring() else _screen.edge_direction()
	if pan != Vector2.ZERO: return ["pan", Cursors.eight_way(pan)]
	if ping_armed: return ["cross", Vector2.ZERO]
	var type: String = click.command.get("type", "")
	if _screen.menu_open() or _screen.input_over(): return ["pointer", Vector2.ZERO]
	if not click.reason.is_empty(): return ["cannot", Vector2.ZERO]
	# A left click there selects the own unit or building, so the pointer stays (p39-cursors select step).
	if type.is_empty() or (type == "move" and _over_own): return ["pointer", Vector2.ZERO]
	if _refused(): return ["cannot", Vector2.ZERO]
	match type:
		"attack", "defence_attack": return ["attack", Vector2.ZERO]
		"attack_move", "move": return [type, Vector2.ZERO]
	return ["pointer", Vector2.ZERO]

# An answer arrives a tick after its request and stands for the same order on the same cell; a refusal also stands over
# further rock, or further off-map cells, until their own answer, so a sweep across rock does not flash move.
func _refused() -> bool:
	var answer: Dictionary = _screen.driver.check_answer()
	if answer.is_empty() or answer.error.is_empty() or not _checked(click.command): return false
	var asked: Dictionary = click.command.merged({"player": _screen.local_player})
	if _cell(answer.command) == _cell(asked): return true
	if not asked.has("target") or answer.command.merged({"target": asked.target}, true) != asked: return false
	var off: bool = _off_map(asked.target)
	return off == _off_map(answer.command.target) and (off or _closed(asked.target))

func _off_map(target: Array) -> bool:
	var size: Array = _screen.shown_state.map.size
	return not Rect2i(0, 0, size[0], size[1]).has_point(Vector2i(Vector2(target[0], target[1]).floor()))

func _closed(target: Array) -> bool:
	var map: Dictionary = _screen.shown_state.map
	if not is_same(map, _closed_map):
		_closed_map = map
		_closed_cells = {}
		for pair: Array in map.blocked_cells: _closed_cells[Vector2i(pair[0], pair[1])] = true
	return _closed_cells.has(Vector2i(Vector2(target[0], target[1]).floor()))

static func _cell(command: Dictionary) -> Dictionary:
	if not command.has("target"): return command
	return command.merged({"target": Vector2(command.target[0], command.target[1]).floor()}, true)

# A cell the team does not light now is never checked, so the cursor tells nothing the fog hides (P22's placement rule).
func _checked(command: Dictionary) -> bool:
	var fog: Variant = _screen.shown_state.get("fog")
	if not fog is PackedByteArray or fog.is_empty(): return true
	if command.has("source_id"): return not _pile_in_fog(command.source_id)
	if not command.has("target"): return true
	var size: Vector2i = Vector2i(_screen.shown_state.map.size[0], _screen.shown_state.map.size[1])
	var cell := Vector2i(Vector2(command.target[0], command.target[1]).floor())
	return not Rect2i(Vector2i.ZERO, size).has_point(cell) or fog[cell.y * size.x + cell.x] == 1

func _pile_in_fog(id: int) -> bool:
	for source: Dictionary in _screen.shown_state.sources:
		if source.id == id: return WorldBatch.pile_in_fog(_screen.shown_state, source)
	return false

func arm_ping() -> void:
	if not takes_orders() or busy() or not _screen.can_ping(): return
	_set_ping(not ping_armed)
	_screen._reshow()

# Disarming an unarmed ping leaves the cursor alone, so attack-move and placement keep theirs.
func _set_ping(on: bool) -> void:
	if not on and not ping_armed: return
	if on: _set_attack_move(false)
	ping_armed = on
	refresh_cursor()

func _ping_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != HudModel.PING_KEY or not _screen.can_ping(): return false
	if not (key.ctrl_pressed or key.meta_pressed or key.alt_pressed): arm_ping()
	return true

func _ping_input(event: InputEvent) -> bool:
	if not ping_armed: return false
	var button := event as InputEventMouseButton
	if event.is_action_pressed("deselect") or (button != null and button.button_index == MOUSE_BUTTON_RIGHT and button.pressed):
		_set_ping(false)
		_screen._reshow()
		return true
	if button == null or button.button_index != MOUSE_BUTTON_LEFT: return false
	if not button.pressed:
		_set_ping(false)
		_ping_at(_screen._view.make_canvas_position_local(button.position))
	return true

func _ping_at(plane: Vector2) -> void:
	var target: Vector2 = Iso.plane_to_world(plane)
	_screen._submit({"type": "ping", "target": [target.x, target.y]})

func _hover(event: InputEvent, on_hud: bool) -> void:
	if event is InputEventMouse:
		_hover_at = event.position
		_hover_hud = on_hud
	if event is InputEventMouseMotion:
		if not on_hud: _motion_pick = _screen._view.resolve_pick(_screen._view.make_canvas_position_local(event.position))
		var hovered: int = _motion_pick.get("id", -1)
		if hovered != _screen._view.hovered_id():
			_screen._view.set_hovered(hovered)
			_screen._reshow()

# F3 the performance numbers, F5 to F7 the offline fog keys; it never reaches here while a text field has the focus.
func _debug_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo: return false
	if key.physical_keycode != KEY_F3: return _screen.fog_key(key.physical_keycode)
	_screen._perf.toggle()
	return true

func _placement_input(event: InputEvent) -> void:
	if _debug_key(event): return
	if event.is_action_pressed("deselect"):
		_clear_placement()
	elif event is InputEventMouseMotion:
		_update_preview(_screen._view.make_canvas_position_local(event.position))
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed: _clear_placement()
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _awaiting_build.is_empty():
			_update_preview(_screen._view.make_canvas_position_local(event.position))
			# As Zero Hour: a spot this view already knows is refused is never sent, so no order voice plays.
			if _known_refused():
				var funds: bool = _answer.error == SoundDirector.FUNDS_ERROR
				_screen.refuse(_answer.error if funds or _answer.site_error.is_empty() else _placement_words(_answer.site_error), "disabled" if funds else "error", {"building_kind": _placement_kind})
				return
			_screen._submit({"type":"build","builder_id":_builder(),"building_kind":_placement_kind,"origin":[_preview_origin.x,_preview_origin.y]})
			_awaiting_build = _placement_kind
			_awaiting_from = [_builder(), gestures]
			if _screen.driver.closes_placement_on_click(): _clear_placement()

func answered(answer: Dictionary) -> void:
	if answer.command.get("type") == "produce": _answer_produce(answer.command)
	if _awaiting_build.is_empty() or answer.command.get("type") != "build": return
	var kind: String = _awaiting_build
	_awaiting_build = ""
	var online: bool = _screen.driver.closes_placement_on_click()
	if answer.ok and not online: _clear_placement()
	# The drained view, not the shown one: the builder may have died in a tick drained with this answer.
	elif not answer.ok and online and not _awaiting_from.is_empty() and _screen.driver.current().view.units.index_of(_awaiting_from[0]) == -1: _screen.refuse(BUILDER_LOST, "" if _beeped(answer) else "error")
	# A gesture begun since the click keeps its release; reopening would turn it into a build.
	elif not answer.ok and online and not busy() and [_builder(), gestures] == _awaiting_from: _enter_placement(kind)
	# Set after the reopen, whose own repaint would otherwise spend it before the view that shows the builder gone.
	_build_refused = not answer.ok and _beeped(answer)

# A dead builder's refusal is silent (overtaken), so Builder lost carries the beep.
func _beeped(answer: Dictionary) -> bool:
	return not RefusalWords.answer(answer.error, answer.command, _screen.driver.current().view).sound.is_empty()

# Hover and click read a preview's reason through the wording table, so they say the same.
func _placement_words(site_error: String) -> String:
	return RefusalWords.answer(site_error, {"building_kind": _placement_kind}, _screen.shown_state).line if RefusalWords.covers(site_error) else HudModel.placement_reason(site_error)

func _building_input(event: InputEvent) -> bool:
	if event.is_action_pressed("deselect"):
		selected_building_id = -1
	return false

func _selection_input(event: InputEvent, on_hud: bool) -> void:
	if _debug_key(event): return
	if event.is_action_pressed("deselect"):
		selected_ids.clear()
		_selecting = false
		end_drag_box()
		_screen._reshow()
	elif event is InputEventMouseMotion and _selecting:
		_update_drag(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_selecting = true
				_dragged = false
				_pointer = event.position
				_start = _screen._view.make_canvas_position_local(_pointer)
				_start_selection = selected_ids.duplicate()
				_shift = event.shift_pressed
				_double = event.double_click
				_ctrl = event.ctrl_pressed
				_alt = event.alt_pressed
			elif _selecting:
				_finish_selection(event.position, on_hud)

func _update_drag(point: Vector2) -> void:
	_pointer = point
	var start: Vector2 = _screen._view.get_global_transform_with_canvas() * _start
	_dragged = _dragged or start.distance_to(point) >= 6.0
	var rect := Rect2(start, point - start).abs()
	_screen._selection_box.position = rect.position
	_screen._selection_box.size = rect.size
	_screen._selection_box.visible = _dragged
	var preview: Array[int] = []
	if _dragged: preview = _screen._view.pick_entities(Rect2(_start, _screen._view.make_canvas_position_local(point) - _start), _screen.hud.blocking_rects())
	_screen._view.set_drag_preview(preview)

# Units move under a still pointer, so the preview follows every frame, not only mouse motion.
func refresh_drag() -> void:
	if _selecting: _update_drag(_pointer)

func end_drag_box() -> void:
	_screen._selection_box.hide()
	var none: Array[int] = []
	_screen._view.set_drag_preview(none)

func _finish_selection(point: Vector2, on_hud: bool) -> void:
	_update_drag(point)
	_selecting = false
	end_drag_box()
	# A click released on a panel belongs to the HUD, even when the press was just beside it.
	if not _dragged and on_hud:
		_screen._reshow()
		return
	var picked: Array[int] = []
	var plane: Vector2 = _screen._view.make_canvas_position_local(point)
	var pick: Dictionary = {"tier": "ground", "id": -1}
	if _dragged:
		picked = _screen._view.pick_entities(Rect2(_start, plane - _start), _screen.hud.blocking_rects())
	else:
		pick = _screen._view.resolve_pick(plane)
	var own: bool = _owner(pick) == _screen.local_player
	# Alt+click pings at once (7-23), never on an own unit, so Alt+double-click keeps its whole-map select.
	if not _dragged and _alt and _screen.can_ping() and not (own and pick.tier == "unit"):
		if not _double: _ping_at(plane)
		return
	selected_building_id = pick.id if pick.tier == "building" and own else -1
	inspected_id = pick.id if pick.tier != "ground" and not own else -1
	if selected_building_id != -1 or inspected_id != -1: selected_ids.clear()
	else: _select_units(pick, picked)
	_screen._reshow()

# Shift-click toggles one own unit; Shift on ground or a drag keeps what was selected at the press.
func _select_units(pick: Dictionary, picked: Array[int]) -> void:
	if pick.tier == "unit" and _double and not _ctrl: picked = _matching_ids(pick.id, _alt)
	elif pick.tier == "unit" and _shift and _start_selection.has(pick.id): _start_selection.erase(pick.id)
	elif pick.tier == "unit": picked.append(pick.id)
	selected_ids.clear()
	if _shift: selected_ids.assign(_start_selection)
	for id in picked:
		if not selected_ids.has(id): selected_ids.append(id)
	selected_ids.sort()

func _owner(pick: Dictionary) -> int:
	if pick.tier == "ground": return -1
	var found: Dictionary = HudModel.inspected(_screen.shown_state, pick.id)
	return found.get("owner", 0)

func _matching_ids(id: int, whole_map: bool) -> Array[int]:
	var view_rect: Rect2 = _screen._view.get_global_transform_with_canvas().affine_inverse() * _screen.get_viewport().get_visible_rect()
	var picked: Array[int] = []
	var base: Dictionary = _unit(id)
	if base.is_empty(): return picked
	for other: int in _screen._view.pick_entities(Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6) if whole_map else view_rect):
		var candidate: Dictionary = _unit(other)
		if not candidate.is_empty() and candidate.kind == base.kind and not candidate.inside:
			picked.append(other)
	return picked

func _unit(id: int) -> Dictionary:
	var rows: RefCounted = _screen.shown_state.units
	var i: int = rows.index_of(id)
	if i == -1: return {}
	var record: Dictionary = HudModel.unit_record(rows, i)
	record["inside"] = (rows.flags[i] & ViewRows.CONTAINED) != 0
	return record

func _hint_point(payload: Dictionary) -> Variant:
	if payload.type != "resume_build":
		if payload.type in ["move", "attack_move", "set_rally"]: return Vector2(payload.target[0], payload.target[1])
		return null
	var building: Dictionary = HudModel.building(_screen.shown_state,payload.building_id)
	if building.is_empty(): return null
	return Vector2(building.origin[0],building.origin[1]) + Vector2(Definitions.building(building.kind).footprint) / 2.0

# Shift queues a batch as separate produce commands, which one frame sends in one tick message.
func _press(kind: String, shift: bool) -> void:
	if selected_building_id == -1:
		_enter_placement(kind)
		return
	# The drained view, which the answers that free `_producing` match.
	var count: int = HudModel.batch(_screen.driver.current().view, selected_building_id, kind, _screen.local_player, _producing) if shift else 1
	if count > 0: _count_accident(kind)
	for i: int in count:
		var order: Dictionary = {"type":"produce","building_id":selected_building_id,"unit_kind":kind}
		_producing.append(order)
		_screen._submit(order, false)
	_screen._reshow()

# Every submit gets one answer, taken or refused, so each answer frees one.
func _answer_produce(command: Dictionary) -> void:
	for i: int in _producing.size():
		if _producing[i].building_id == command.get("building_id") and _producing[i].unit_kind == command.get("unit_kind"):
			_producing.remove_at(i)
			return

# A cancel, then the same kind queued at the same producer within two seconds: an accident for the playtest record (queue follow-up round).
func _count_accident(kind: String) -> void:
	if _last_cancel.get("building", -1) != selected_building_id or _last_cancel.get("kind", "") != kind: return
	if _screen.shown_state.tick - _last_cancel.tick <= ACCIDENT_TICKS: accidental_cancels += 1
	_last_cancel = {}

func _builder() -> int:
	if selected_ids.size() != 1: return -1
	var unit: Dictionary = _unit(selected_ids[0])
	return unit.id if not unit.is_empty() and Registry.is_builder(unit.kind) and unit.owner == _screen.local_player else -1

func _enter_placement(kind: String) -> void:
	gestures += 1
	_set_attack_move(false)
	_set_ping(false)
	if _builder() == -1:
		_screen.refuse(HudModel.SELECT_ONE_BUILDER, "")
		_screen._reshow()
		return
	_placement_kind = kind
	_sub_grid = true
	selected_building_id = -1
	_preview_key = []
	_answer = {}
	_screen.hud.show_placement_reason("")
	_screen.driver.request_preview({})
	_update_preview(_screen._view.get_local_mouse_position())
	_screen._reshow()

# The camera moved under a standing pointer, so the ghost goes where the pointer now is; over a panel it stays, as it does for motion.
func camera_moved() -> void:
	refresh_drag()
	if _placement_kind.is_empty() or _screen.hud.blocks(_screen.get_viewport().get_mouse_position()): return
	_update_preview(_screen._view.get_local_mouse_position())

func _clear_placement() -> void:
	_placement_kind = ""
	_build_refused = false
	_screen.hud.show_placement_reason("")
	_screen.driver.request_preview({})
	var empty: Array[Vector2i] = []
	_screen._view.set_build_preview(empty,false)
	_screen._reshow()

func _update_preview(plane: Vector2) -> void:
	_preview_origin = Vector2i(Iso.plane_to_world(plane).floor())
	var key: Array = [_placement_kind,_preview_origin,_screen.shown_state.tick]
	if key == _preview_key: return
	_preview_key = key
	_show_ghost()
	_screen.driver.request_preview({"player":_screen.local_player,"builder_id":_builder(),"kind":_placement_kind,"origin":_preview_origin})

# The look follows the site, never credits; with no answer yet the ghost is refused.
func _show_ghost() -> void:
	var cells: Array[Vector2i] = Construction.cells(_placement_kind,_preview_origin)
	_screen._view.set_build_preview(cells,not _answer.is_empty() and _answer.site_error.is_empty(),_crossed(cells),_placement_kind,_answer.get("site_error",""))

# Every cell before the first answer and for a cause that is not about single cells; while a new answer is pending, the last answer's blocked cells inside this footprint.
func _crossed(cells: Array[Vector2i]) -> Array[Vector2i]:
	var crossed: Array[Vector2i] = []
	if not _answer.is_empty() and _answer.site_error.is_empty(): return crossed
	if _answer.is_empty() or _answer.blocked.is_empty() or _answer.site_error == "hidden": return cells
	for entry: Array in _answer.blocked:
		var cell := Vector2i(entry[0],entry[1])
		if cells.has(cell): crossed.append(cell)
	return crossed

func show_preview(answer: Dictionary) -> void:
	if _placement_kind.is_empty(): return
	if answer.get("kind") == _placement_kind:
		_answer = answer
		# Any answer of this kind, so a sweep keeps the last reason until the new spot's answer instead of flickering.
		_screen.hud.show_placement_reason(_placement_words(answer.site_error))
		if answer.origin == _preview_origin: _show_ghost()
	# A still mouse asks again each tick, so a click is judged against the shown tick.
	if _preview_key.size() == 3 and _preview_key[2] != _screen.shown_state.tick:
		_preview_key[2] = _screen.shown_state.tick
		_screen.driver.request_preview({"player":_screen.local_player,"builder_id":_builder(),"kind":_placement_kind,"origin":_preview_origin})

func _known_refused() -> bool:
	return not _answer.is_empty() and not _answer.ok and _answer.origin == _preview_origin and _answer.tick == _screen.shown_state.tick

# The click on a pile, a container or an own foundation; empty when the object takes no context order.
func _context_order(id: int) -> Dictionary:
	if selected_ids.is_empty(): return {}
	var state: Dictionary = _screen.shown_state
	for source: Dictionary in state.sources:
		if source.id != id: continue
		var collectors: bool = true
		for unit_id: int in selected_ids:
			var unit: Dictionary = _unit(unit_id)
			if not unit.is_empty() and Registry.collects(unit.kind).is_empty(): collectors = false
		if collectors: return _click({"type":"gather","entity_ids":selected_ids.duplicate(),"source_id":id})
		return _click({}, "Choose homogeneous collector selection")
	var building: Dictionary = HudModel.building(state,id)
	if selected_ids != [id] and HudModel.is_container(state, id, _screen.local_player):
		return _click({"type":"enter","entity_ids":selected_ids.filter(func(unit_id: int) -> bool: return unit_id != id),"target_id":id})
	if not building.is_empty() and building.owner == _screen.local_player and not building.completed:
		if _builder() != -1: return _click({"type":"resume_build","builder_id":_builder(),"building_id":id})
		return _click({}, HudModel.SELECT_ONE_BUILDER)
	return {}

func _unload_selected() -> void:
	if busy(): return
	_set_attack_move(false)
	_set_ping(false)
	var id: int = HudModel.unload_target(_screen.shown_state, _screen._hud_selection(), _screen.local_player)
	if id != -1: _screen._submit({"type":"unload","target_id":id})

func _rally(plane: Vector2) -> Dictionary:
	var building: Dictionary = HudModel.building(_screen.shown_state,selected_building_id)
	if building.is_empty() or building.owner != _screen.local_player or not Registry.can_rally(building.kind): return {}
	var cell: Vector2 = Iso.plane_to_world(plane).floor() + Vector2(.5,.5)
	return {"type":"set_rally","building_id":building.id,"target":[cell.x,cell.y]}

# Online, a full outbox refuses at once: nothing is pending then, nothing flashes and no accident can follow.
func _cancel_entry(id: int) -> void:
	if not takes_orders(): return
	var queue: Array = HudModel.building(_screen.shown_state, selected_building_id).get("queue", [])
	if not _screen._submit({"type":"cancel_production","building_id":selected_building_id,"production_id":id}).ok: return
	for entry: Dictionary in queue:
		if entry.id == id: _last_cancel = {"building": selected_building_id, "kind": entry.kind, "tick": _screen.shown_state.tick}
	_screen.hud.pending_cancels[id] = true

func _cancel_build() -> void:
	if not takes_orders(): return
	_screen._submit({"type":"cancel_build","building_id":selected_building_id})
