extends Node

const Army = preload("res://scripts/debug/movement_army.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Rows = preload("res://scripts/simulation/view_rows.gd")
const TARGETS := [Army.LONG, Army.SHORT, Army.CLIFFS[0][1], Army.CLIFFS[1][1]]
const NAMES := ["Long march", "Short march", "Cliff pass", "Cliff turn"]

var army: Army
var trial := true
var _scenario := 0
var _paused := false
var _follow := true
var _orders := {}
var _origin: Rows
var _moved := {}
var _delivery := 0
var _last_start := 0

func _ready() -> void:
	_start(0)

func _start(index: int) -> void:
	_scenario = index
	_orders = {0: TARGETS[index]}
	_zoom(0.75 if index < 2 else 1.5)
	_restart()

func _restart() -> void:
	army = Army.new(trial, _scenario)
	_paused = false
	_moved.clear()
	_last_start = 0
	_delivery = 0
	_follow = true
	$WorldView.clear_hint()
	_show_army()

func _physics_process(_delta: float) -> void:
	if _paused: return
	var tick := army.sim.tick()
	if _orders.has(tick):
		_origin = army.sim.view_state().units
		_moved.clear()
		_last_start = 0
		_delivery = 0
		if army.move(_orders[tick]): $WorldView.add_hint(_orders[tick])
	army.sim.step()
	_show_army()

func _show_army() -> void:
	var view := army.sim.view_state()
	var rows: Rows = view.units
	$WorldView.set_view(view, army.ids)
	var center := Vector2.ZERO
	var arrived := rows.status.count(Rows.STATUSES.find("arrived"))
	var blocked := rows.status.count(Rows.STATUSES.find("blocked"))
	for i in rows.size():
		center += Vector2(rows.x[i], rows.y[i])
		if view.tick > 0 and (_origin.x[i] != rows.x[i] or _origin.y[i] != rows.y[i]): _moved[i] = true
	if _follow: $Camera2D.position = Iso.world_to_plane(center / rows.size())
	var pending: int = army.sim.waiting() if trial else rows.status.count(Rows.STATUSES.find("path_pending"))
	if view.tick > 0 and pending == 0 and not _delivery: _delivery = view.tick
	if _moved.size() == rows.size() and not _last_start: _last_start = view.tick
	$HUD/Panel/Status.text = "%s   •   %s   •   Tick %d%s\n" % [
		"P5 mesh" if trial else "Current", NAMES[_scenario], view.tick, "   Paused" if _paused else ""]
	$HUD/Panel/Status.text += "Started %d/%d   •   Last start %s   •   Waiting %d   •   Queue cleared %s   •   Arrived %d   •   Blocked %d\n" % [
		_moved.size(), rows.size(), _last_start if _last_start else "–", pending, _delivery if _delivery else "–", arrived, blocked]
	$HUD/Panel/Status.text += "Tab compare   •   R replay   •   1–2 marches   •   3–4 cliffs   •   Space pause\nRight-click move   •   Wheel zoom   •   Middle drag pan   •   F follow"

func _zoom(level: float) -> void:
	var scale := clampf(level, 0.125, 3.0)
	$Camera2D.zoom = Vector2.ONE * scale
	$WorldView.set_zoom(scale)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB:
				trial = not trial
				_restart()
			KEY_R: _restart()
			KEY_1, KEY_2, KEY_3, KEY_4: _start(event.keycode - KEY_1)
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
				var size: Array = army.sim.view_state().map.size
				if Rect2(Vector2.ZERO, Vector2(size[0], size[1])).has_point(point):
					_orders[army.sim.tick()] = point
					_paused = false
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_follow = false
		$Camera2D.position -= event.relative / $Camera2D.zoom
