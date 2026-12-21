extends Node

const Army = preload("res://scripts/debug/movement_army.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Rows = preload("res://scripts/simulation/view_rows.gd")
const TARGETS := [Army.LONG, Army.SHORT, Army.CLIFFS[0][1], Army.CLIFFS[1][1]]
const NAMES: Array[String] = ["Long march", "Short march", "Cliff pass", "Cliff turn"]
const DRILL_ZOOM := 1.0

var army: Army
var trial := false
var _scenario := 0
var _paused := false
var _follow := true
var _orders := {}
var _origin := {}
var _moved := {}
var _view: Dictionary
var _delivery := 0
var _last_start := 0
var _marks := 0

func _ready() -> void:
	_start(0)

func _start(index: int) -> void:
	_scenario = index
	_orders = {0: TARGETS[index]} if index < Army.FIRST_DRILL else {}
	_zoom(0.75 if index < 2 else 1.5 if index < Army.FIRST_DRILL else DRILL_ZOOM)
	_restart()

# A replay keeps the active mode, so one drill can be run under both.
func _restart() -> void:
	army = Army.new(trial, _scenario)
	_paused = false
	_moved.clear()
	_last_start = 0
	_delivery = 0
	_marks = 0
	_follow = _scenario < Army.FIRST_DRILL
	$WorldView.clear_hint()
	_view = army.sim.view_state()
	_note_origin()
	if not _follow:
		var size: Array = _view.map.size
		$Camera2D.position = Iso.world_to_plane(Vector2(size[0], size[1]) / 2.0)
	_show_army()

func _note_origin() -> void:
	var rows: Rows = _view.units
	_origin.clear()
	for id in army.ids:
		var i := rows.index_of(id)
		if i >= 0: _origin[id] = Vector2(rows.x[i], rows.y[i])

func _physics_process(_delta: float) -> void:
	if _paused: return
	var tick := army.sim.tick()
	if _orders.has(tick):
		_note_origin()
		_moved.clear()
		_last_start = 0
		_delivery = 0
		army.move(_orders[tick])
	_view = army.step()
	_show_army()

func _toggle_mode() -> void:
	trial = not trial
	army.set_trial(trial)
	_show_army()

func _show_army() -> void:
	var rows: Rows = _view.units
	$WorldView.set_view(_view, army.ids)
	if army.clicks != _marks:
		_marks = army.clicks
		$WorldView.add_hint(army.goal)
	var center := Vector2.ZERO
	var counts := {"arrived": 0, "blocked": 0, "path_pending": 0}
	for id in army.ids:
		var i := rows.index_of(id)
		if i < 0: continue
		var here := Vector2(rows.x[i], rows.y[i])
		center += here
		var status := Rows.STATUSES[rows.status[i]] if rows.status[i] < Rows.STATUSES.size() else ""
		if counts.has(status): counts[status] += 1
		if _view.tick > 0 and _origin.get(id, here) != here: _moved[id] = true
	if _follow: $Camera2D.position = Iso.world_to_plane(center / maxf(1.0, army.ids.size()))
	if _view.tick > 0 and counts.path_pending == 0 and not _delivery: _delivery = _view.tick
	if _moved.size() == army.ids.size() and not _last_start: _last_start = _view.tick
	$HUD/Panel/Status.text = _status(counts)

func _status(counts: Dictionary) -> String:
	var lines: Array[String] = ["%s   •   %s   •   Tick %d%s" % [
		"New Movement + Avoidance" if trial else "Current", _name(), _view.tick, "   Paused" if _paused else ""]]
	var shared := "Waiting %d   •   Arrived %d   •   Blocked %d" % [counts.path_pending, counts.arrived, counts.blocked]
	if _scenario < Army.FIRST_DRILL:
		lines.append("Started %d/%d   •   Last start %s   •   Queue cleared %s   •   %s" % [
			_moved.size(), army.ids.size(), _last_start if _last_start else "–", _delivery if _delivery else "–", shared])
	else:
		lines.append(shared)
	lines.append("Longest wait %.1f s%s   •   Fallbacks %d" % [army.longest / 30.0,
		" (unit %d)" % army.longest_id if army.longest_id >= 0 else "", army.fallbacks()])
	var delivered := army.deliveries(_view)
	if delivered >= 0: lines.append("Deliveries %d" % delivered)
	if army.clicks > 0 and _scenario >= Army.FIRST_DRILL:
		lines.append("Mean distance to click %.1f   •   at click %.1f" % [army.mean_distance(_view.units), army.order_distance])
	if _scenario >= Army.FIRST_DRILL: lines.append(army.note)
	lines.append("F8 switch mode   •   R replay   •   1–4 marches   •   5–9, 0 drills   •   Space pause")
	lines.append("Right-click move   •   Wheel zoom   •   Middle drag pan   •   F follow")
	return "\n".join(lines)

func _name() -> String:
	return NAMES[_scenario] if _scenario < Army.FIRST_DRILL else "Drill: " + Army.DRILLS[_scenario - Army.FIRST_DRILL]

func _zoom(level: float) -> void:
	var scale := clampf(level, 0.125, 3.0)
	$Camera2D.zoom = Vector2.ONE * scale
	$WorldView.set_zoom(scale)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F8: _toggle_mode()
			KEY_R: _restart()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9: _start(event.keycode - KEY_1)
			KEY_0: _start(Army.FIRST_DRILL + Army.DRILLS.size() - 1)
			KEY_SPACE:
				_paused = not _paused
				_show_army()
			KEY_F: _follow = true
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _zoom($Camera2D.zoom.x * 1.25)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom($Camera2D.zoom.x / 1.25)
			MOUSE_BUTTON_RIGHT:
				var point := Iso.plane_to_world($WorldView.get_global_mouse_position())
				var size: Array = _view.map.size
				if Rect2(Vector2.ZERO, Vector2(size[0], size[1])).has_point(point):
					_orders[army.sim.tick()] = point
					_paused = false
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_follow = false
		$Camera2D.position -= event.relative / $Camera2D.zoom
