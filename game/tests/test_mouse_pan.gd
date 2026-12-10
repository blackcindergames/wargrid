@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const SkirmishTests = preload("res://tests/test_skirmish_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const EdgeTests = preload("res://tests/test_edge_scroll.gd")
const Orders = preload("res://scripts/match/orders.gd")
const Cursors = preload("res://scripts/presentation/cursors.gd")
const MousePan = preload("res://scripts/match/mouse_pan.gd")
const MatchScreen = preload("res://scripts/match/match_screen.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const AT := Vector2(640, 300)

func cases() -> Array[Callable]:
	return [test_wheel_bursts_step_once_per_notch_worth, test_wheel_zooms_during_placement_and_a_drag_box, test_zoom_mid_drag_box_still_selects, test_middle_click_returns_to_the_default_stop, test_zoom_mid_drag_keeps_the_press_on_the_ground, test_still_right_click_orders_on_release, test_right_drag_sends_nothing_and_keeps_selection, test_right_drag_keeps_placement, test_right_drag_keeps_attack_move, test_right_drag_pans_faster_further_out, test_middle_drag_grabs_the_map, test_drag_box_holds_a_right_press, test_drag_box_holds_a_middle_grab, test_grab_holds_edge_scroll, test_menu_and_left_click_end_a_pan, test_zoom_mid_grab_does_not_jump, test_lost_release_frees_the_next_click, test_open_menu_holds_order_and_grab, test_trackpad_scroll_pans_and_pinch_zooms]

func _drag(port: SubViewport, button: MouseButton, to: Vector2, release: bool = true) -> void:
	SkirmishTests._push_move(port, AT)
	SkirmishTests._push_button(port, AT, button, true)
	SkirmishTests._push_move(port, to)
	if release: SkirmishTests._push_button(port, to, button, false)

static func _gesture(port: SubViewport, event: InputEventGesture) -> void:
	event.position = AT * Vector2(port.size) / Vector2(port.size_2d_override)
	port.push_input(event)

func test_still_right_click_orders_on_release(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var sent: int = main._unanswered
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(5, 3), false)
	runner.check(main._unanswered == sent, "MP1 a held right press sends nothing yet")
	SkirmishTests._push_button(port, AT + Vector2(5, 3), MOUSE_BUTTON_RIGHT, false)
	runner.check(main._unanswered == sent + 1, "MP1 the release within 8 px sends the order, sent %d" % (main._unanswered - sent))
	port.free()
	overlays._end(saved)
	return true

func test_right_drag_sends_nothing_and_keeps_selection(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var sent: int = main._unanswered
	var selected: Array[int] = main.orders.selected_ids.duplicate()
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(9, 0))
	runner.check(main._unanswered == sent and main.orders.selected_ids == selected and not selected.is_empty(), "MP2 a right-drag past 8 px sends nothing and keeps the selection")
	port.free()
	overlays._end(saved)
	return true

func test_right_drag_keeps_placement(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	BaseScene.new().build_key(main, "china_power_plant")
	runner.check(main.orders._placement_kind == "china_power_plant", "MP3 fixture: placement is armed")
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(0, 40))
	runner.check(main.orders._placement_kind == "china_power_plant", "MP3 a right-drag keeps the outline")
	_drag(port, MOUSE_BUTTON_RIGHT, AT)
	runner.check(main.orders._placement_kind.is_empty(), "MP3 a still right-click cancels placement")
	port.free()
	overlays._end(saved)
	return true

func test_right_drag_keeps_attack_move(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var shapes: Array[String] = []
	Orders.set_cursor = func(shape: String, _direction: Vector2) -> void: shapes.append(shape)
	main.orders.selected_ids.assign(scene[2].tanks)
	main.orders.arm_attack_move()
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(-40, 0))
	runner.check(main.orders._attack_move_mode, "MP4 a right-drag keeps attack-move")
	runner.check(shapes == ["attack_move", "pan", "attack_move"], "MP4 the pan cursor shows while panning and the attack-move cursor comes back, got %s" % [shapes])
	_drag(port, MOUSE_BUTTON_RIGHT, AT)
	runner.check(not main.orders._attack_move_mode, "MP4 a still right-click leaves attack-move")
	Orders.set_cursor = Cursors.apply
	port.free()
	overlays._end(saved)
	return true

func test_right_drag_pans_faster_further_out(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(100, 0), false)
	var start: Vector2 = camera.position
	main._process(0.016)
	var near: Vector2 = camera.position - start
	runner.check(near.is_equal_approx(Vector2(400.0 * 0.016 / camera.zoom.x, 0.0)), "MP5 100 px from the anchor pans at the arrow speed, got %s" % near)
	SkirmishTests._push_move(port, AT + Vector2(0, 200))
	start = camera.position
	main._process(0.016)
	var far: Vector2 = camera.position - start
	runner.check(far.is_equal_approx(Vector2(0.0, 800.0 * 0.016 / camera.zoom.x)), "MP5 200 px below pans down twice as fast, got %s" % far)
	main._pause.open()
	start = camera.position
	main._process(0.016)
	runner.check(camera.position == start, "MP5 the open menu holds the camera, got %s" % (camera.position - start))
	main._pause.close()
	SkirmishTests._push_button(port, AT + Vector2(0, 200), MOUSE_BUTTON_RIGHT, false)
	start = camera.position
	main._process(0.016)
	runner.check(camera.position == start, "MP5 the release stops the pan, got %s" % (camera.position - start))
	port.free()
	overlays._end(saved)
	return true

func test_middle_drag_grabs_the_map(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	var start: Vector2 = camera.position
	var sent: int = main._unanswered
	_drag(port, MOUSE_BUTTON_MIDDLE, AT + Vector2(40, 20))
	runner.check((camera.position - start).is_equal_approx(-Vector2(40, 20) / camera.zoom.x), "MP6 a middle-drag moves the map with the pointer, got %s" % (camera.position - start))
	var held: Vector2 = camera.position
	SkirmishTests._push_move(port, AT + Vector2(90, 90))
	runner.check(camera.position == held and main._unanswered == sent, "MP6 after the release the camera holds and nothing was sent")
	port.free()
	overlays._end(saved)
	return true

func _box(port: SubViewport) -> void:
	SkirmishTests._push_move(port, AT)
	SkirmishTests._push_button(port, AT, MOUSE_BUTTON_LEFT, true)
	SkirmishTests._push_move(port, AT + Vector2(20, 20))

func test_drag_box_holds_a_right_press(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var sent: int = main._unanswered
	_box(port)
	SkirmishTests._push_button(port, AT + Vector2(20, 20), MOUSE_BUTTON_RIGHT, true)
	SkirmishTests._push_button(port, AT + Vector2(20, 20), MOUSE_BUTTON_LEFT, false)
	SkirmishTests._push_button(port, AT + Vector2(20, 20), MOUSE_BUTTON_RIGHT, false)
	runner.check(main._unanswered == sent, "MP7 a right press made under the box sends nothing after the box ends, sent %d" % (main._unanswered - sent))
	_box(port)
	SkirmishTests._push_button(port, AT + Vector2(20, 20), MOUSE_BUTTON_RIGHT, true)
	SkirmishTests._push_move(port, AT + Vector2(120, 60))
	runner.check(not main.mouse_pan.anchoring(), "MP7 a right drag under the box does not pan")
	SkirmishTests._push_button(port, AT + Vector2(120, 60), MOUSE_BUTTON_LEFT, false)
	SkirmishTests._push_button(port, AT + Vector2(120, 60), MOUSE_BUTTON_RIGHT, false)
	port.free()
	overlays._end(saved)
	return true

func test_drag_box_holds_a_middle_grab(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_box(port)
	SkirmishTests._push_button(port, AT + Vector2(20, 20), MOUSE_BUTTON_MIDDLE, true)
	SkirmishTests._push_button(port, AT + Vector2(20, 20), MOUSE_BUTTON_LEFT, false)
	var start: Vector2 = camera.position
	SkirmishTests._push_move(port, AT + Vector2(120, 60))
	runner.check(camera.position == start, "MP7 a middle press made under the box does not grab after the box ends, got %s" % (camera.position - start))
	SkirmishTests._push_button(port, AT + Vector2(120, 60), MOUSE_BUTTON_MIDDLE, false)
	port.free()
	overlays._end(saved)
	return true

func test_grab_holds_edge_scroll(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_drag(port, MOUSE_BUTTON_MIDDLE, Vector2(1279.0, 300), false)
	var start: Vector2 = camera.position
	main._process(0.016)
	runner.check(camera.position == start, "MP12 a middle grab in the edge band does not edge scroll, got %s" % (camera.position - start))
	SkirmishTests._push_button(port, Vector2(1279.0, 300), MOUSE_BUTTON_MIDDLE, false)
	port.free()
	overlays._end(saved)
	return true

func test_menu_and_left_click_end_a_pan(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var shapes: Array[String] = []
	Orders.set_cursor = func(shape: String, _direction: Vector2) -> void: shapes.append(shape)
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(50, 0), false)
	main._pause.open()
	main._process(0.016)
	runner.check(not main.mouse_pan.anchoring() and shapes.back() == "pointer", "MP13 the open menu ends the pan and its cursor, got %s" % [shapes])
	main._pause.close()
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(50, 0), false)
	SkirmishTests._push_button(port, AT + Vector2(50, 0), MOUSE_BUTTON_LEFT, true)
	runner.check(not main.mouse_pan.anchoring(), "MP13 a left press ends a pan whose release was lost")
	SkirmishTests._push_button(port, AT + Vector2(50, 0), MOUSE_BUTTON_LEFT, false)
	main.orders.selected_ids.assign(scene[2].tanks)
	main.orders.arm_attack_move()
	shapes.clear()
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(50, 0), false)
	main.orders._set_attack_move(false)
	runner.check(shapes == ["pan"], "MP13 disarming mid-pan keeps the pan cursor, got %s" % [shapes])
	SkirmishTests._push_button(port, AT + Vector2(50, 0), MOUSE_BUTTON_RIGHT, false)
	runner.check(shapes.back() == "move", "MP13 the release then shows the move cursor over the ground, got %s" % [shapes])
	Orders.set_cursor = Cursors.apply
	port.free()
	overlays._end(saved)
	return true

func test_zoom_mid_grab_does_not_jump(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_drag(port, MOUSE_BUTTON_MIDDLE, AT + Vector2(40, 0), false)
	SkirmishTests._push_button(port, AT + Vector2(40, 0), MOUSE_BUTTON_WHEEL_UP, true)
	runner.check(main.mouse_pan.grabbing(), "MP8 a wheel notch mid-grab keeps the grab")
	main.ease_zoom(1.0)
	var start: Vector2 = camera.position
	SkirmishTests._push_move(port, AT + Vector2(80, 0))
	runner.check((camera.position - start).is_equal_approx(Vector2(-40, 0) / camera.zoom.x), "MP8 after a zoom the grab moves by the new motion only, got %s at zoom %s" % [camera.position - start, camera.zoom.x])
	SkirmishTests._push_button(port, AT + Vector2(80, 0), MOUSE_BUTTON_MIDDLE, false)
	port.free()
	overlays._end(saved)
	return true

func test_lost_release_frees_the_next_click(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var sent: int = main._unanswered
	_drag(port, MOUSE_BUTTON_RIGHT, AT + Vector2(50, 0), false)
	_drag(port, MOUSE_BUTTON_RIGHT, AT)
	runner.check(main._unanswered == sent + 1 and not main.mouse_pan.anchoring(), "MP9 after a lost release the next still right-click orders, sent %d" % (main._unanswered - sent))
	port.free()
	overlays._end(saved)
	return true

func test_open_menu_holds_order_and_grab(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	var sent: int = main._unanswered
	_drag(port, MOUSE_BUTTON_RIGHT, AT, false)
	main._pause.open()
	SkirmishTests._push_button(port, AT, MOUSE_BUTTON_RIGHT, false)
	runner.check(main._unanswered == sent, "MP10 a right release behind the open menu sends nothing, sent %d" % (main._unanswered - sent))
	main._pause.close()
	_drag(port, MOUSE_BUTTON_MIDDLE, AT, false)
	main._pause.open()
	var start: Vector2 = camera.position
	SkirmishTests._push_move(port, AT + Vector2(60, 30))
	runner.check(camera.position == start, "MP10 a middle grab holds behind the open menu, got %s" % (camera.position - start))
	main._pause.close()
	SkirmishTests._push_button(port, AT + Vector2(60, 30), MOUSE_BUTTON_MIDDLE, false)
	port.free()
	overlays._end(saved)
	return true

func _pinch(port: SubViewport, factor: float) -> void:
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = factor
	_gesture(port, pinch)

func test_trackpad_scroll_pans_and_pinch_zooms(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	var start: Vector2 = camera.position
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(1.0, -2.0)
	_gesture(port, pan)
	runner.check((camera.position - start).is_equal_approx(Vector2(1.0, -2.0) * MousePan.GESTURE_PX / camera.zoom.x), "MP11 a two-finger scroll moves the camera by its delta, got %s" % (camera.position - start))
	var stop: int = main.zoom_stop
	for factor: float in [1.05, 1.05]:
		_pinch(port, factor)
	runner.check(main.zoom_stop == stop, "MP11 a pinch below one stop ratio keeps the stop, got %d" % main.zoom_stop)
	_pinch(port, 1.05)
	runner.check(main.zoom_stop == stop + 1, "MP11 the accumulated pinch steps once past the ratio, got %d from %d" % [main.zoom_stop, stop])
	_pinch(port, 1.3)
	runner.check(main.zoom_stop == stop + 3, "MP11 a big pinch steps once per ratio, got %d from %d" % [main.zoom_stop, stop])
	_pinch(port, 1.0 / 1.3)
	main.ease_zoom(1.0)
	runner.check(main.zoom_stop == stop + 2 and is_equal_approx(camera.zoom.x, main.stop_zoom(stop + 2)), "MP11 a pinch in reverse steps back, got %d" % main.zoom_stop)
	_pinch(port, 0.0)
	runner.check(main.zoom_stop == stop + 2, "MP11 a zero pinch factor returns at once and keeps the stop, got %d" % main.zoom_stop)
	port.free()
	overlays._end(saved)
	return true

func test_wheel_zooms_during_placement_and_a_drag_box(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	BaseScene.new().build_key(main, "china_power_plant")
	var stop: int = main.zoom_stop
	var sent: int = main._unanswered
	SkirmishTests._push_button(port, AT, MOUSE_BUTTON_WHEEL_UP, true)
	runner.check(not main.orders._placement_kind.is_empty() and main._unanswered == sent and main.zoom_stop == stop + 1, "MP12 the wheel zooms while a building is being placed, got stop %d from %d" % [main.zoom_stop, stop])
	main.orders._clear_placement()
	SkirmishTests._push_button(port, AT, MOUSE_BUTTON_LEFT, true)
	SkirmishTests._push_move(port, AT + Vector2(40, 40))
	SkirmishTests._push_button(port, AT + Vector2(40, 40), MOUSE_BUTTON_WHEEL_DOWN, true)
	runner.check(main.orders.is_selecting() and main.zoom_stop == stop, "MP12 the wheel zooms during a drag box, got stop %d" % main.zoom_stop)
	port.free()
	overlays._end(saved)
	return true

func test_wheel_bursts_step_once_per_notch_worth(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var clock: Array[int] = [1000]
	main.orders.now_msec = func() -> int: return clock[0]
	main.orders.wheel_notches = false
	var stop: int = main.zoom_stop
	for event in 30: _push_wheel(port, MOUSE_BUTTON_WHEEL_UP, 0.1)
	runner.check(main.zoom_stop - stop in [2, 3], "MP16 a trackpad burst of 30 wheel events of factor 0.1 steps at most three stops, got %d" % (main.zoom_stop - stop))
	stop = main.zoom_stop
	_push_wheel(port, MOUSE_BUTTON_WHEEL_DOWN, 0.03)
	runner.check(main.zoom_stop == stop - 1, "MP16 a reversal inside the burst steps at once, got %d from %d" % [main.zoom_stop, stop])
	_push_wheel(port, MOUSE_BUTTON_WHEEL_DOWN, 0.03)
	runner.check(main.zoom_stop == stop - 1, "MP16 a small event straight after adds up and waits, got %d from %d" % [main.zoom_stop, stop])
	clock[0] += Orders.WHEEL_QUIET_MSEC
	_push_wheel(port, MOUSE_BUTTON_WHEEL_DOWN, 0.03)
	runner.check(main.zoom_stop == stop - 2, "MP16 a small notch after a quiet pause steps, got %d from %d" % [main.zoom_stop, stop])
	_push_wheel(port, MOUSE_BUTTON_WHEEL_DOWN, 3.0)
	runner.check(main.zoom_stop == stop - 3, "MP16 one big wheel event steps one stop, got %d from %d" % [main.zoom_stop, stop])
	main.orders.wheel_notches = true
	_push_wheel(port, MOUSE_BUTTON_WHEEL_DOWN, 0.03)
	runner.check(main.zoom_stop == stop - 4, "MP16 native macOS wheel events step once each however small, got %d from %d" % [main.zoom_stop, stop])
	port.free()
	overlays._end(saved)
	return true

static func _push_wheel(port: SubViewport, button: MouseButton, factor: float) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.factor = factor
	SkirmishTests._push(port, event, AT)

func test_middle_click_returns_to_the_default_stop(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	MatchScreen.default_stop = MatchScreen.STOP_FARTHEST
	main.snap_zoom(3)
	_drag(port, MOUSE_BUTTON_MIDDLE, AT + Vector2(30, 0))
	runner.check(main.zoom_stop == 3, "MP13 a middle drag keeps the stop, got %d" % main.zoom_stop)
	SkirmishTests._push_button(port, AT, MOUSE_BUTTON_MIDDLE, true)
	SkirmishTests._push_button(port, AT + Vector2(30, 0), MOUSE_BUTTON_MIDDLE, false)
	runner.check(main.zoom_stop == 3, "MP13 a quick release far from the press with no motion between is a drag, got %d" % main.zoom_stop)
	_drag(port, MOUSE_BUTTON_MIDDLE, AT, false)
	main.mouse_pan._middle_msec -= 400
	SkirmishTests._push_button(port, AT, MOUSE_BUTTON_MIDDLE, false)
	main.ease_zoom(1.0)
	runner.check(main.zoom_stop == 3, "MP13 a still press held past 300 ms keeps the stop, got %d" % main.zoom_stop)
	var at: Vector2 = camera.position
	_drag(port, MOUSE_BUTTON_MIDDLE, AT)
	main.ease_zoom(1.0)
	runner.check(main.zoom_stop == -4 and is_equal_approx(camera.zoom.x, main.stop_zoom(-4)), "MP13 a short middle click eases back to the default stop, got %d" % main.zoom_stop)
	runner.check(camera.position.is_equal_approx(at), "MP13 the click does not move the look-at point, moved %s" % camera.position.distance_to(at))
	MatchScreen.default_stop = 0
	port.free()
	overlays._end(saved)
	return true

func test_zoom_mid_drag_box_still_selects(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var camera: Camera2D = main.get_node("Camera2D")
	camera.position = Iso.world_to_plane(Vector2(9.0, 6.5))
	camera.force_update_scroll()
	main.orders.selected_ids.clear()
	var tank: Vector2 = main.get_node("WorldView").get_global_transform_with_canvas() * Iso.world_to_plane(Vector2(8.5, 6.5)) + Vector2(0, -8)
	SkirmishTests._push_move(port, tank - Vector2(10, 10))
	SkirmishTests._push_button(port, tank - Vector2(10, 10), MOUSE_BUTTON_LEFT, true)
	SkirmishTests._push_move(port, tank + Vector2(10, 10))
	SkirmishTests._push_button(port, tank, MOUSE_BUTTON_WHEEL_UP, true)
	main.ease_zoom(1.0)
	runner.check(main.orders.is_selecting() and main.zoom_stop == 1, "MP14 a zoom mid-drag keeps the drag alive")
	SkirmishTests._push_button(port, tank + Vector2(10, 10), MOUSE_BUTTON_LEFT, false)
	runner.check(not main.orders.is_selecting() and main.orders.selected_ids == [scene[2].tanks[0]], "MP14 the box selects the unit under it after the zoom, got %s" % [main.orders.selected_ids])
	port.free()
	overlays._end(saved)
	return true

func test_zoom_mid_drag_keeps_the_press_on_the_ground(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var view: Node2D = main.get_node("WorldView")
	var camera: Camera2D = main.get_node("Camera2D")
	camera.position = Iso.world_to_plane(Vector2(9.0, 6.5))
	camera.force_update_scroll()
	main.orders.selected_ids.clear()
	var press: Vector2 = view.get_global_transform_with_canvas() * Iso.world_to_plane(Vector2(8.5, 6.5)) + Vector2(0, -8)
	var corner: Vector2 = press + Vector2(200, 120)
	var ground: Vector2 = view.make_canvas_position_local(press)
	SkirmishTests._push_move(port, press)
	SkirmishTests._push_button(port, press, MOUSE_BUTTON_LEFT, true)
	SkirmishTests._push_move(port, corner)
	for notch in 3: SkirmishTests._push_button(port, corner, MOUSE_BUTTON_WHEEL_UP, true)
	main.ease_zoom(1.0)
	var start: Vector2 = view.get_global_transform_with_canvas() * ground
	runner.check(start.distance_to(press) > 40.0, "MP15 the zoom moved the press point on screen, by %.1f px" % start.distance_to(press))
	var box: ReferenceRect = main._selection_box
	runner.check(box.visible and box.position.is_equal_approx(Vector2(minf(start.x, corner.x), minf(start.y, corner.y))), "MP15 the box start follows the ground under the press, wanted from %s, got %s size %s" % [start, box.position, box.size])
	SkirmishTests._push_button(port, corner, MOUSE_BUTTON_LEFT, false)
	runner.check(main.orders.selected_ids.has(scene[2].tanks[0]), "MP15 the unit under the press stays selected after a zoom at the box's moving corner, got %s" % [main.orders.selected_ids])
	port.free()
	overlays._end(saved)
	return true
