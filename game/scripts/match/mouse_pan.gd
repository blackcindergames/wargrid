extends RefCounted

const Orders = preload("res://scripts/match/orders.gd")
# OpenRA's dead zone: a right press that stays this close is a click, past it a pan.
const SLOP: float = 8.0
# 100 px from the anchor pans at the arrow keys' 400 px/s.
const ANCHOR_SPEED: float = 4.0
# shortcut: Godot's macOS pan gesture is the scroll delta in points scaled by 0.03 (not checked in its source), so ~33 px per unit; tune if the trackpad feels slow or fast.
const GESTURE_PX: float = 33.0
# A middle press shorter and nearer than this is a click, longer or farther a grab.
const CLICK_MSEC: int = 300
const CLICK_PX: float = 5.0

var _screen: Node
var _press: InputEventMouseButton = null
var _anchoring: bool = false
var _pointer: Vector2
var _grabbing: bool = false
var _grab_last: Vector2
var _pinch: float = 1.0
var _middle_press: InputEventMouseButton = null
var _middle_msec: int = 0
var _middle_far: bool = false

func _init(screen: Node) -> void:
	_screen = screen

func anchoring() -> bool:
	return _anchoring

func grabbing() -> bool:
	return _grabbing

# Zero Hour's anchor scroll (GeneralsGameCode afc2a103f LookAtXlat.cpp:256-281, :476-483): speed grows with distance from the press.
func anchor_offset() -> Vector2:
	return (_pointer - _press.position) * ANCHOR_SPEED if _anchoring else Vector2.ZERO

# Presses come only from the map (`_unhandled_input`); motion and releases come from `_input` too, so this stays idempotent.
func take(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		# Zero Hour starts no RMB scroll under a drag box (LookAtXlat.cpp:266); orders ignore these presses there.
		if _screen.orders.is_selecting(): return false
		# A button press ends a pan or grab whose release the platform lost; the wheel keeps it.
		if button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]: drop()
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_press = button
			_pointer = button.position
			return true
		if button.button_index == MOUSE_BUTTON_MIDDLE:
			_grabbing = true
			_grab_last = button.position
			_middle_press = button
			_middle_msec = Time.get_ticks_msec()
			_middle_far = false
			return true
		return false
	if event is InputEventPanGesture:
		_screen.grab_camera((event as InputEventPanGesture).delta * GESTURE_PX / _screen.get_node("Camera2D").zoom.x)
		return true
	if event is InputEventMagnifyGesture:
		_pinched((event as InputEventMagnifyGesture).factor, (event as InputEventMagnifyGesture).position)
		return true
	follow(event)
	return false

# Once per stop ratio; the remainder stays, so a slow pinch adds up.
func _pinched(factor: float, at: Vector2) -> void:
	# A factor of zero or below would never reach a step, so the loops below would not end.
	if factor <= 0.0: return
	var step: float = pow(2.0, 1.0 / _screen.STOPS_PER_DOUBLING)
	_pinch *= factor
	while _pinch >= step:
		_pinch /= step
		_screen.change_zoom(1, at)
	while _pinch <= 1.0 / step:
		_pinch *= step
		_screen.change_zoom(-1, at)

# Orders ignore right and middle releases, so nothing here needs swallowing.
func follow(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_pointer = motion.position
		if _press != null and not _anchoring and _pointer.distance_to(_press.position) > SLOP: _set_anchoring(true)
		# Relative steps, so a zoom mid-grab does not jump; the second call per event moves zero.
		if _grabbing and _pointer.distance_to(_middle_press.position) > CLICK_PX: _middle_far = true
		if _grabbing: _screen.grab_camera((_grab_last - _pointer) / _screen.get_node("Camera2D").zoom.x)
		_grab_last = _pointer
		return
	var button := event as InputEventMouseButton
	if button == null or button.pressed: return
	if button.button_index == MOUSE_BUTTON_MIDDLE: _release_middle(button.position)
	if button.button_index != MOUSE_BUTTON_RIGHT or _press == null: return
	var press: InputEventMouseButton = _press
	_press = null
	if _anchoring: _set_anchoring(false)
	# A release far from the press with no motion between is a drag too.
	elif button.position.distance_to(press.position) <= SLOP and not _screen.menu_open() and not _screen.input_over(): _screen.orders.handle(press)

# A release far from the press with no motion between is a drag too.
func _release_middle(at: Vector2) -> void:
	if not _grabbing: return
	_grabbing = false
	if not _middle_far and at.distance_to(_middle_press.position) <= CLICK_PX and Time.get_ticks_msec() - _middle_msec < CLICK_MSEC and not _screen.menu_open() and not _screen.input_over(): _screen.reset_zoom()

func drop() -> void:
	_press = null
	_grabbing = false
	_pinch = 1.0
	if _anchoring: _set_anchoring(false)

func _set_anchoring(on: bool) -> void:
	_anchoring = on
	Orders.set_cursor.call(Input.CURSOR_MOVE if on else (Input.CURSOR_CROSS if _screen.orders._attack_move_mode or _screen.orders.ping_armed else Input.CURSOR_ARROW))
