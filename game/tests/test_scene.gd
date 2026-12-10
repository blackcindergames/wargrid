@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const Main = preload("res://scenes/skirmish.tscn")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const RefusalWords = preload("res://scripts/match/refusal_words.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")

func cases() -> Array[Callable]:
	return [test_ready, test_clicks, test_rejection, test_camera, test_driver, test_boxes, test_drag_rules, test_double_click_same_kind_on_screen, test_double_click_alt_whole_map, test_double_click_shift_keeps, test_double_click_ctrl_ignored, test_double_click_enemy_or_ground_plain]

func _m2_world(sealed_corner: bool = false) -> Simulation:
	var blocked: Array[Vector2i] = []
	for y in range(4, 10):
		for x in range(6, 9):
			blocked.append(Vector2i(x, y))
	if sealed_corner:
		for y in range(5, 16):
			for x in range(5, 16):
				if (x - 15) * (x - 15) + (y - 15) * (y - 15) <= 100 and not blocked.has(Vector2i(x, y)): blocked.append(Vector2i(x, y))
	var sim := Simulation.new(blocked)
	sim.add_player(1, 0)
	for y in range(1, 5):
		for x in range(1, 6):
			sim.spawn(1, Vector2(x + 0.5, y + 0.5))
	return sim

func _install_world(main, sealed_corner: bool = false) -> void:
	main.driver.adopt(_m2_world(sealed_corner))
	# A new world is a new match: the default world's start selection must not carry over by id.
	main.orders.reset()
	main._reset_camera()
	main._refresh()

func setup(runner):
	var main = Main.instantiate()
	runner.root.add_child(main)
	_install_world(main)
	main.set_physics_process(false)
	main.set_process(false)
	await runner.process_frame
	return main

func click(runner, view, plane: Vector2, button: MouseButton) -> void:
	var viewport_point: Vector2 = view.get_global_transform_with_canvas() * plane
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = runner.root.get_final_transform() * viewport_point
		event.global_position = event.position
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.process_frame

func select(runner, main) -> void:
	await click(runner, main.get_node("WorldView"), Iso.world_to_plane(Vector2(1.5, 1.5)) + Vector2(0, -8), MOUSE_BUTTON_LEFT)

func test_ready(runner) -> bool:
	var main = await setup(runner)
	var state: Dictionary = main.driver.pump.live().snapshot()
	runner.check(state.entities.size() == 20 and state.entities[0].owner == 1 and state.entities[0].position == [1.5, 1.5], "S1 twenty vehicles")
	var positions: Dictionary = {}
	for i in range(state.entities.size()):
		var unit: Dictionary = state.entities[i]
		@warning_ignore("integer_division")
		runner.check(unit.id == i + 1 and unit.owner == 1 and unit.position == [float(i % 5) + 1.5, float(i / 5) + 1.5], "S1 authored start")
		positions[unit.position] = true
	runner.check(positions.size() == 20, "S1 unique starts")
	runner.check(state.map.blocked_cells.size() == 18, "S1 static obstacle")
	runner.check(main.has_node("Camera2D") and main.has_node("WorldView") and main.has_node("HUD/Hud"), "S1 scene nodes")
	runner.check(main.orders.selected_ids == [], "S1 no selection")
	runner.check(main.get_node("Camera2D").position == Iso.world_to_plane(Vector2(8, 8)), "S1 camera center")
	var stops: Array = ["HUD/Hud/TopStrip", "HUD/Hud/SelectionPanel", "HUD/Economy", "HUD/MenuChip", "HUD/Playtest/Chip", "HUD/Playtest/Checklist", "HUD/Playtest/MarkerDialog"].filter(func(path: String) -> bool: return main.get_node(path).mouse_filter == Control.MOUSE_FILTER_STOP and not main.get_node(path).mouse_force_pass_scroll_events)
	var passes: Array = ["HUD/Hud", "HUD/Hud/Notice", "HUD/Hud/RefusalLine", "HUD/SelectionBox"].filter(func(path: String) -> bool: return main.get_node(path).mouse_filter == Control.MOUSE_FILTER_IGNORE)
	runner.check(stops.size() == 7 and passes.size() == 4, "S1 panels stop clicks and the wheel, the rest passes, got %s %s" % [stops, passes])
	runner.check(ProjectSettings.get_setting("physics/common/physics_ticks_per_second") == 30, "S1 tick rate")
	runner.check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility", "S1 renderer")
	for action in ["camera_left", "camera_right", "camera_up", "camera_down"]:
		runner.check(not InputMap.has_action(action), "S1 no WASD camera action " + action)
	for binding in [["ui_left", KEY_LEFT], ["ui_right", KEY_RIGHT], ["ui_up", KEY_UP], ["ui_down", KEY_DOWN], ["deselect", KEY_ESCAPE]]:
		var event := InputEventKey.new()
		event.keycode = binding[1]
		runner.check(InputMap.action_has_event(binding[0], event), "S1 action binding " + str(binding))
	main.free()
	return true

func test_clicks(runner) -> bool:
	var main = await setup(runner)
	var camera: Camera2D = main.get_node("Camera2D")
	var view = main.get_node("WorldView")
	var sequence := 0
	for center in [Vector2(0, 128), Vector2(80, 160)]:
		for zoom in [0.5, 1.0, 2.0]:
			camera.position = center
			camera.zoom = Vector2.ONE * zoom
			camera.force_update_scroll()
			await runner.process_frame
			await select(runner, main)
			runner.check(main.orders.selected_ids == [1], "S2 transformed selection " + str([center, zoom]))
			await click(runner, view, Iso.world_to_plane(Vector2(4.5, 5.5)), MOUSE_BUTTON_RIGHT)
			main.driver.flush()
			var state: Dictionary = main.driver.pump.live().snapshot()
			runner.check(state.pending_commands.size() == sequence + 1, "S2 one command per press")
			if state.pending_commands.size() > sequence:
				var cmd: Dictionary = state.pending_commands[sequence]
				runner.check(Vector2(cmd.target[0], cmd.target[1]).distance_to(Vector2(4.5, 5.5)) <= 1e-5, "S2 inverse exact target")
				runner.check(cmd.player == 1 and cmd.entity_ids == [1] and cmd.tick == state.tick and cmd.sequence == sequence, "S2 command envelope")
			sequence += 1
	var target := Vector2(4.25, 6.1)
	await click(runner, view, Iso.world_to_plane(target), MOUSE_BUTTON_RIGHT)
	main.driver.flush()
	var pending: Array = main.driver.pump.live().snapshot().pending_commands
	runner.check(pending.size() == sequence + 1, "S2 non-center command queued")
	if pending.size() > sequence:
		var point: Array = pending[sequence].target
		runner.check(Vector2(point[0], point[1]).distance_to(target) <= 1e-5, "S2 exact non-center target")
	main.free()
	return true

func test_rejection(runner) -> bool:
	var main = await setup(runner)
	_install_world(main, true)
	var view = main.get_node("WorldView")
	await select(runner, main)
	await click(runner, view, Iso.world_to_plane(Vector2(4.5, 5.5)), MOUSE_BUTTON_RIGHT)
	BaseScene.tick(main)
	var active: Dictionary = main.driver.pump.live().snapshot()
	await click(runner, view, Iso.world_to_plane(Vector2(15.5, 15.5)), MOUSE_BUTTON_RIGHT)
	runner.check(main.driver.pump.live().snapshot() == active, "S3 rejected order preserves active destination and sequence")
	BaseScene.tick(main)
	var words: String = RefusalWords.line(main.hud.refusal)
	var line: Control = main.get_node("HUD/Hud/RefusalLine")
	runner.check(main.hud.refusal.begins_with("Target") and line.visible and (line.find_child("Text", true, false) as Label).text == words, "S3 HUD rejection reason in the table's words, got '%s'" % words)
	await click(runner, view, Iso.world_to_plane(Vector2(5.5, 5.5)), MOUSE_BUTTON_RIGHT)
	main.driver.flush()
	var queued: Dictionary = main.driver.pump.live().snapshot()
	runner.check(queued.pending_commands.size() == 1 and queued.pending_commands[0].sequence == 1, "S3 rejection did not consume sequence")
	BaseScene.tick(main)
	runner.check(main.hud.refusal.is_empty() and not line.visible, "S3 the accepted answer clears error, got '%s'" % main.hud.refusal)
	queued = main.driver.pump.live().snapshot()
	await click(runner, view, Iso.world_to_plane(Vector2(0.5, 0.5)), MOUSE_BUTTON_LEFT)
	runner.check(main.orders.selected_ids == [], "S3 empty clears")
	await click(runner, view, Iso.world_to_plane(Vector2(4.5, 4.5)), MOUSE_BUTTON_RIGHT)
	runner.check(main.driver.pump.live().snapshot() == queued and main.driver.queued().is_empty(), "S3 unselected right no order")
	await select(runner, main)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	await runner.process_frame
	escape.pressed = false
	Input.parse_input_event(escape)
	await runner.process_frame
	runner.check(main.orders.selected_ids == [], "S3 escape clears")
	main.free()
	return true

func test_camera(runner) -> bool:
	var main = await setup(runner)
	var camera: Camera2D = main.get_node("Camera2D")
	var before: Dictionary = main.driver.pump.live().snapshot()
	var centre: Vector2 = Iso.world_to_plane(main.map_size / 2.0)
	camera.position = centre
	main.pan_camera(Vector2.RIGHT, 0.1)
	runner.check(camera.position == centre + Vector2(40, 0), "S4 pan zoom one")
	camera.position = centre
	main.snap_zoom(6)
	main.pan_camera(Vector2.RIGHT, 0.1)
	runner.check(camera.zoom == Vector2(2, 2) and camera.position == centre + Vector2(20, 0), "S4 pan zoom two")
	camera.position = centre
	main.pan_camera(Vector2.ONE, 0.1)
	runner.check(camera.position.distance_to(centre + Vector2.ONE * 20 / sqrt(2.0)) <= 1e-4, "S4 normalized diagonal on both axes")
	main.pan_camera(Vector2.DOWN, 100)
	var bottom: Vector2 = main.clamp_camera(Vector2(0, 100000))
	runner.check(camera.position.is_equal_approx(bottom) and bottom.y > centre.y, "S4 positive pan bounds, got %s" % camera.position)
	main.pan_camera(Vector2.UP, 100)
	runner.check(camera.position.is_equal_approx(main.clamp_camera(Vector2(0, -100000))), "S4 negative pan bounds, got %s" % camera.position)
	main.change_zoom(1)
	main.change_zoom(1)
	main.ease_zoom(1.0)
	runner.check(camera.zoom == Vector2(2, 2) and main.zoom_stop == 6, "S4 max zoom")
	main.change_zoom(-1)
	main.ease_zoom(1.0)
	runner.check(is_equal_approx(camera.zoom.x, main.stop_zoom(5)), "S4 one stop out")
	for i in range(20):
		main.change_zoom(-1)
		main.ease_zoom(1.0)
	runner.check(is_equal_approx(camera.zoom.x, main.stop_zoom(-4)) and main.zoom_stop == -4, "S4 min zoom")
	main.pan_camera(Vector2.ONE, 100)
	runner.check(camera.position.is_equal_approx(centre), "S4 a map smaller than the camera limit holds the camera on its centre, got %s" % camera.position)
	runner.check(main.driver.pump.live().snapshot() == before and main.driver.queued().is_empty(), "S4 camera cannot change simulation")
	main.free()
	return true

func test_driver(runner) -> bool:
	var main = Main.instantiate()
	runner.root.add_child(main)
	_install_world(main)
	var before: int = main.driver.pump.live().snapshot().tick
	await runner.physics_frame
	await runner.process_frame
	BaseScene.settle(main)
	runner.check(main.driver.pump.live().snapshot().tick > before, "S5 live driver advances")
	main.set_physics_process(false)
	main.set_process(false)
	before = main.driver.pump.live().snapshot().tick
	BaseScene.tick(main)
	runner.check(main.driver.pump.live().snapshot().tick == before + 1, "S5 one callback one tick")
	main.free()
	return true

func _mouse(runner, _main, viewport_point: Vector2, button: MouseButton, pressed: bool, shift: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = runner.root.get_final_transform() * viewport_point
	event.global_position = event.position
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	Input.parse_input_event(event)
	await runner.process_frame

func _motion(runner, viewport_point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = runner.root.get_final_transform() * viewport_point
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(event)
	await runner.process_frame

func _box(runner, main, from: Vector2, to: Vector2, shift: bool = false) -> void:
	var transform: Transform2D = main.get_node("WorldView").get_global_transform_with_canvas()
	await _mouse(runner, main, transform * from, MOUSE_BUTTON_LEFT, true, shift)
	await _motion(runner, transform * to)
	await _mouse(runner, main, transform * to, MOUSE_BUTTON_LEFT, false, shift)

func _key(runner, key: Key, physical: bool = false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		if physical:
			event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.process_frame

func test_boxes(runner) -> bool:
	var main = await setup(runner)
	var camera: Camera2D = main.get_node("Camera2D")
	for center in [Vector2(0, 128), Vector2(80, 160)]:
		for zoom in [0.5, 1.0, 2.0]:
			camera.position = center
			camera.zoom = Vector2.ONE * zoom
			camera.force_update_scroll()
			await runner.process_frame
			for reverse in [false, true]:
				await _box(runner, main, Vector2(33, 81) if reverse else Vector2(-33, 47), Vector2(-33, 47) if reverse else Vector2(33, 81))
				runner.check(main.orders.selected_ids == [1, 2, 6, 7], "S6 transformed/reverse box " + str([center, zoom, reverse]))
	# The last zoom puts a box corner near the HUD's build menu; the Shift checks are about the world.
	camera.position = Vector2(0, 128)
	camera.zoom = Vector2.ONE
	camera.force_update_scroll()
	await runner.process_frame
	await click(runner, main.get_node("WorldView"), Iso.world_to_plane(Vector2(5.5, 1.5)) + Vector2(0, -8), MOUSE_BUTTON_LEFT)
	await _box(runner, main, Vector2(-33, 47), Vector2(33, 81), true)
	await _box(runner, main, Vector2(-33, 47), Vector2(33, 81), true)
	runner.check(main.orders.selected_ids == [1, 2, 5, 6, 7], "S6 Shift union sorted without duplicates")
	var transform: Transform2D = main.get_node("WorldView").get_global_transform_with_canvas()
	var empty: Vector2 = transform * Vector2(0, 0)
	await _mouse(runner, main, empty, MOUSE_BUTTON_LEFT, true, true)
	await _mouse(runner, main, empty, MOUSE_BUTTON_LEFT, false, true)
	runner.check(main.orders.selected_ids == [1, 2, 5, 6, 7], "S6 Shift empty preserves")
	await click(runner, main.get_node("WorldView"), Iso.world_to_plane(Vector2(12.5, 12.5)), MOUSE_BUTTON_RIGHT)
	var pending: Array = main.driver.queued()
	runner.check(pending.size() == 1 and pending[0].entity_ids == [1, 2, 5, 6, 7], "S6 exactly one sorted group order")
	main.free()
	return true

func test_drag_rules(runner) -> bool:
	var main = await setup(runner)
	var camera: Camera2D = main.get_node("Camera2D")
	var transform: Transform2D = main.get_node("WorldView").get_global_transform_with_canvas()
	var point: Vector2 = transform * (Iso.world_to_plane(Vector2(1.5, 1.5)) + Vector2(0, -8))
	await _mouse(runner, main, point, MOUSE_BUTTON_LEFT, true)
	runner.check(main.orders.selected_ids == [], "S7 selection waits for release")
	await _mouse(runner, main, point + Vector2(5, 0), MOUSE_BUTTON_LEFT, false)
	runner.check(main.orders.selected_ids == [1], "S7 five-pixel excursion is click")
	await _mouse(runner, main, point, MOUSE_BUTTON_LEFT, true)
	await _motion(runner, point + Vector2(6, 0))
	var before: Vector2 = camera.position
	var zoom: Vector2 = camera.zoom
	main.pan_camera(Vector2.RIGHT, 0.5)
	main.change_zoom(1)
	main.ease_zoom(1.0)
	runner.check(camera.position.x > before.x and camera.zoom.x > zoom.x, "S7 the arrows pan and the wheel zooms under a drag (P3), got %s from %s" % [camera.position, before])
	main.change_zoom(-1)
	main.ease_zoom(1.0)
	await _mouse(runner, main, point, MOUSE_BUTTON_RIGHT, true)
	await _mouse(runner, main, point, MOUSE_BUTTON_RIGHT, false)
	runner.check(main.driver.pump.live().snapshot().pending_commands == [] and main.driver.queued().is_empty(), "S7 right during drag ignored")
	await _mouse(runner, main, point + Vector2(5, 0), MOUSE_BUTTON_LEFT, false)
	runner.check(main.orders.selected_ids == [], "S7 max excursion retains drag classification, got %s" % [main.orders.selected_ids])
	await _mouse(runner, main, point, MOUSE_BUTTON_LEFT, true)
	await _motion(runner, point + Vector2(100, 100))
	await _key(runner, KEY_ESCAPE)
	await _mouse(runner, main, point + Vector2(100, 100), MOUSE_BUTTON_LEFT, false)
	runner.check(main.orders.selected_ids == [] and not main.get_node("HUD/SelectionBox").visible, "S7 Escape cancels drag and later release")
	main.pan_camera(Vector2.RIGHT, 0.25)
	runner.check(camera.position != before, "S7 camera resumes after cancel")
	main.free()
	return true

func _double_click(runner, main, plane: Vector2, shift: bool = false, ctrl: bool = false, alt: bool = false) -> void:
	var point: Vector2 = main.get_node("WorldView").get_global_transform_with_canvas() * plane
	for double in [false, true]:
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = runner.root.get_final_transform() * point
			event.global_position = event.position
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			event.double_click = double and pressed
			event.shift_pressed = shift
			event.ctrl_pressed = ctrl
			event.alt_pressed = alt
			Input.parse_input_event(event)
			await runner.process_frame

func _double_fixture(runner) -> Dictionary:
	var main = await setup(runner)
	var sim = main.driver.pump.live()
	var fixture := {"main": main, "tank": sim.spawn(1, Vector2(3.5, 6.5), "usa_tank"), "far": sim.spawn(1, Vector2(14.5, 14.5)), "enemy": sim.spawn(2, Vector2(2.5, 6.5))}
	sim._entities[20].container_id = 1
	var camera: Camera2D = main.get_node("Camera2D")
	camera.position = Vector2(0, 128)
	camera.zoom = Vector2.ONE * 2.0
	camera.force_update_scroll()
	BaseScene.publish(main)
	await runner.process_frame
	return fixture

func _light_ids(skip: Array) -> Array[int]:
	var ids: Array[int] = []
	for id in range(1, 21):
		if not skip.has(id): ids.append(id)
	return ids

func test_double_click_same_kind_on_screen(runner) -> bool:
	var fixture: Dictionary = await _double_fixture(runner)
	var main = fixture.main
	runner.check(fixture.far != -1 and fixture.tank != -1 and fixture.enemy != -1, "G26 fixture spawned")
	await _double_click(runner, main, Iso.world_to_plane(Vector2(3.5, 1.5)) + Vector2(0, -8))
	runner.check(main.orders.selected_ids == _light_ids([20]), "G26 double click picks visible own same kind, not tank, off-screen or passenger")
	main.free()
	return true

func test_double_click_alt_whole_map(runner) -> bool:
	var fixture: Dictionary = await _double_fixture(runner)
	var main = fixture.main
	await _double_click(runner, main, Iso.world_to_plane(Vector2(3.5, 1.5)) + Vector2(0, -8), false, false, true)
	var expected := _light_ids([20])
	expected.append(fixture.far)
	runner.check(main.orders.selected_ids == expected, "G26 Alt double click spans the whole map")
	main.free()
	return true

func test_double_click_shift_keeps(runner) -> bool:
	var fixture: Dictionary = await _double_fixture(runner)
	var main = fixture.main
	await click(runner, main.get_node("WorldView"), Iso.world_to_plane(Vector2(3.5, 6.5)) + Vector2(0, -8), MOUSE_BUTTON_LEFT)
	runner.check(main.orders.selected_ids == [fixture.tank], "G26 tank selected first")
	await _double_click(runner, main, Iso.world_to_plane(Vector2(3.5, 1.5)) + Vector2(0, -8), true)
	var expected := _light_ids([20])
	expected.append(fixture.tank)
	expected.sort()
	runner.check(main.orders.selected_ids == expected, "G26 Shift double click keeps the earlier selection")
	main.free()
	return true

func test_double_click_ctrl_ignored(runner) -> bool:
	var fixture: Dictionary = await _double_fixture(runner)
	var main = fixture.main
	await _double_click(runner, main, Iso.world_to_plane(Vector2(3.5, 1.5)) + Vector2(0, -8), false, true)
	runner.check(main.orders.selected_ids == [3], "G26 Ctrl double click is a plain click")
	main.free()
	return true

func test_double_click_enemy_or_ground_plain(runner) -> bool:
	var fixture: Dictionary = await _double_fixture(runner)
	var main = fixture.main
	await _double_click(runner, main, Iso.world_to_plane(Vector2(2.5, 6.5)) + Vector2(0, -8))
	runner.check(main.orders.selected_ids == [], "G26 double click on an enemy selects nothing")
	await _double_click(runner, main, Iso.world_to_plane(Vector2(12.5, 12.5)))
	runner.check(main.orders.selected_ids == [], "G26 double click on empty ground selects nothing")
	main.free()
	return true
