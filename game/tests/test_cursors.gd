@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const EdgeTests = preload("res://tests/test_edge_scroll.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const SkirmishTests = preload("res://tests/test_skirmish_scene.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Cursors = preload("res://scripts/presentation/cursors.gd")
const Orders = preload("res://scripts/match/orders.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Skirmish = preload("res://scenes/skirmish.tscn")

const ME: int = 1
const ENEMY: int = 2
# A 23-cell rock square: its centre lies 12 cells from any free cell, past the 10 a blocked move snaps across.
const BLOCK := Rect2i(25, 25, 23, 23)
const BLOCK_CENTRE := Vector2(36.5, 36.5)
const POCKET := Vector2i(8, 34)
const HOLE_ORIGIN := Vector2i(30, 8)

func cases() -> Array[Callable]:
	return [test_attack_move_and_pointer, test_cannot_from_the_simulation, test_silent_fallbacks, test_masked_rebuild_site, test_fog_hides_the_answer, test_armed_attack_move, test_click_sends_the_pointers_order, test_pan_cursor, test_cursor_images, test_ping_leaves_the_hud_the_pointer, test_answer_fits_its_own_order, test_own_rebuild_site, test_sweep_across_rock, test_fogged_pile, test_pointer_in_a_bar]

# Revealed, so every enemy reads visible; the view's fog still follows own sight, which the watcher spreads over the test cells.
func _world(watcher: bool = true) -> Dictionary:
	var rocks: Array[Vector2i] = []
	for x in range(BLOCK.position.x, BLOCK.end.x):
		for y in range(BLOCK.position.y, BLOCK.end.y): rocks.append(Vector2i(x, y))
	for x in range(POCKET.x - 1, POCKET.x + 2):
		for y in range(POCKET.y - 1, POCKET.y + 2):
			if Vector2i(x, y) != POCKET: rocks.append(Vector2i(x, y))
	var sim := Simulation.new(rocks, Vector2i(48, 48))
	sim.add_player(ME, 20000)
	sim.add_player(ENEMY, 20000)
	var ids := {}
	ids.tank = sim.spawn(ME, Vector2(20.5, 21.5), "usa_tank")
	ids.other = sim.spawn(ME, Vector2(18.5, 21.5), "usa_tank")
	ids.dozer = sim.spawn(ME, Vector2(16.5, 21.5), "usa_builder")
	ids.collector = sim.spawn(ME, Vector2(16.5, 18.5), "china_collector")
	ids.enemy = sim.spawn(ENEMY, Vector2(23.5, 19.5), "usa_tank")
	ids.air = sim.spawn(ENEMY, Vector2(24.5, 15.5), "usa_collector")
	ids.car = sim.spawn(ENEMY, Vector2(12.5, 14.5), "usa_light_vehicle")
	ids.pile = sim.add_supply_source(Vector2i(12, 22), 200)
	# An idle supply helicopter, sight 24 and no weapon.
	if watcher: ids.watcher = sim.spawn(ME, Vector2(24.5, 24.5), "usa_collector")
	Fixture.add_completed(sim, ME, "usa_command_center", Vector2i(2, 2))
	Fixture.add_completed(sim, ENEMY, "usa_command_center", Vector2i(42, 2))
	return {"sim": Fixture.reveal(sim), "ids": ids}

func _scene(runner, world: Dictionary):
	var main = Skirmish.instantiate()
	runner.root.add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	main.driver.adopt(world.sim)
	main._reset_camera()
	main._refresh()
	await runner.process_frame
	return main

func _select(main, ids: Array) -> void:
	main.orders.selected_ids.assign(ids)
	main._refresh()

func _cursor(main, world: Vector2) -> String:
	return _cursor_at(main, Iso.world_to_plane(world))

# Centres the camera on the plane point, moves the pointer there and gives the check one tick to answer.
func _cursor_at(main, plane: Vector2) -> String:
	main._camera.position = plane
	main._camera.force_update_scroll()
	BaseScene.new().hover(main, plane)
	BaseScene.tick(main)
	return main.orders.cursor()[0]

func test_attack_move_and_pointer(runner) -> bool:
	var world: Dictionary = _world()
	var ids: Dictionary = world.ids
	var main = await _scene(runner, world)
	_select(main, [])
	runner.check(_cursor(main, Vector2(21.5, 24.5)) == "pointer", "CU1 nothing selected: the pointer over ground, got %s" % [main.orders.cursor()])
	_select(main, [ids.tank])
	runner.check(_cursor(main, Vector2(23.5, 19.5)) == "attack", "CU1 an enemy tank under the pointer: attack, got %s" % [main.orders.click])
	runner.check(_cursor(main, Vector2(21.5, 24.5)) == "move", "CU1 open ground: move, got %s" % [main.orders.click])
	runner.check(_cursor(main, Vector2(18.5, 21.5)) == "pointer", "CU1 an own tank under the pointer: the pointer, a left click selects it")
	main._submit({"type": "move", "entity_ids": [ids.other], "target": [18.5, 29.5]})
	for i in 90:
		BaseScene.tick(main)
		if main.orders.cursor()[0] == "move": break
	runner.check(main.orders.cursor()[0] == "move", "CU1 the own tank drives off from under a still pointer: move after its tick, got %s" % [main.orders.click])
	main.orders._hover(InputEventMouseMotion.new(), true)
	main.orders.refresh_cursor()
	runner.check(main.orders.cursor()[0] == "pointer", "CU1 over the HUD: the pointer, got %s" % [main.orders.cursor()])
	BaseScene.new().hover(main, Iso.world_to_plane(Vector2(21.5, 26.5)))
	main.orders._placement_kind = "usa_power_plant"
	main.orders.refresh_cursor()
	runner.check(main.orders.cursor()[0] == "pointer", "CU1 while placing a building: the pointer, got %s" % [main.orders.cursor()])
	main.free()
	runner.check(Cursors.arrow == "", "CU1 leaving the match gives the launcher back the system arrow, got '%s'" % Cursors.arrow)
	return true

func test_cannot_from_the_simulation(runner) -> bool:
	var world: Dictionary = _world()
	var ids: Dictionary = world.ids
	var main = await _scene(runner, world)
	_select(main, [ids.tank])
	runner.check(_cursor(main, BLOCK_CENTRE) == "cannot", "CU2 a rock cell no free cell within reach of: cannot, got %s, answer %s" % [main.orders.click, main.driver.check_answer()])
	runner.check(main.driver.check_answer().error == "Target must be walkable and within map", "CU2 the simulation's own refusal decides, got %s" % [main.driver.check_answer()])
	runner.check(_cursor(main, Vector2(POCKET) + Vector2(0.5, 0.5)) == "move", "CU2 a walkable cell walled off: move, as the simulation accepts it (the units end blocked), got %s" % [main.driver.check_answer()])
	_select(main, [ids.dozer])
	runner.check(_cursor(main, Vector2(23.5, 19.5)) == "cannot", "CU2 a worker-only selection on an enemy: cannot, got %s" % [main.driver.check_answer()])
	_select(main, [ids.tank, ids.collector])
	runner.check(_cursor(main, Vector2(13.5, 23.5)) == "cannot" and main.orders.click.reason == "Choose homogeneous collector selection", "CU2 a mixed gather on a pile: cannot, with the click's refusal, got %s" % [main.orders.click])
	_select(main, [ids.collector])
	runner.check(_cursor(main, Vector2(13.5, 23.5)) == "pointer" and main.orders.click.command.type == "gather", "CU2 collectors on a pile: gather, which has no cursor of its own, got %s" % [main.orders.click])
	main.free()
	return true

func test_silent_fallbacks(runner) -> bool:
	var world: Dictionary = _world()
	var ids: Dictionary = world.ids
	var passenger: int = world.sim.spawn(ENEMY, Vector2(12.5, 15.5), "usa_rifle_infantry")
	runner.check(Fixture.send(world.sim, {"type": "enter", "entity_ids": [passenger], "target_id": ids.car, "player": ENEMY}).ok, "CU3 fixture: the rifleman boards")
	for i in 60:
		if Fixture.object(world.sim, passenger).has("container_id"): break
		world.sim.step()
	runner.check(Fixture.object(world.sim, passenger).has("container_id"), "CU3 fixture: the rifleman is inside the car")
	var main = await _scene(runner, world)
	_select(main, [ids.tank])
	var air: String = _cursor_at(main, main._view._pick_bounds(main.shown_state.units.index_of(ids.air)).get_center())
	runner.check(main._view.resolve_pick(main._view.make_canvas_position_local(main.orders._hover_at)).id == ids.air, "CU3 fixture: the pointer is on the enemy helicopter")
	runner.check(air == "move" and main.orders.click.command.type == "move", "CU3 an enemy air target the selection cannot hit: the click moves under it, so move, got %s" % [main.orders.click])
	var car: String = _cursor(main, Vector2(12.5, 14.5))
	runner.check(car == "attack" and main.orders.click.command.get("target_id") == ids.car, "CU3 a contained target: the click attacks its transport, got %s" % [main.orders.click])
	main.free()
	return true

# F55: the hole a laborer is rebuilding is masked, so the click (and the cursor) answers for the rebuild site over it.
func test_masked_rebuild_site(runner) -> bool:
	var sim := Simulation.new([], Vector2i(48, 48))
	sim.add_player(ME, 20000)
	sim.add_player(ENEMY, 20000)
	Fixture.add_completed(sim, ME, "usa_command_center", Vector2i(2, 2))
	Fixture.add_completed(sim, ENEMY, "frc_command_center", Vector2i(42, 2))
	sim.remove_object(Fixture.add_completed(sim, ENEMY, "frc_barracks", HOLE_ORIGIN))
	for i in 602: sim.step()
	var hole: Dictionary = {}
	var site: Dictionary = {}
	for building: Dictionary in sim.snapshot().buildings:
		if building.has("rebuild"): hole = building
		if building.has("hole_id"): site = building
	runner.check(not hole.is_empty() and hole.rebuild.worker_id != null, "CU4 fixture: the hole has its laborer, got %s" % [hole])
	var tank: int = sim.spawn(ME, Vector2(26.5, 9.5), "usa_tank")
	var main = await _scene(runner, {"sim": Fixture.reveal(sim)})
	_select(main, [tank])
	var shown: String = _cursor(main, Vector2(HOLE_ORIGIN) + Vector2(1, 1))
	runner.check(not site.is_empty(), "CU4 fixture: the laborer's rebuild site stands on the hole")
	runner.check(main._view.resolve_pick(main._view.make_canvas_position_local(main.orders._hover_at)).id == site.get("id"), "CU4 the hover marks the enemy site too, never the hole")
	runner.check(shown == "attack" and main.orders.click.command.get("target_id", -1) == site.get("id") and main.driver.check_answer().error.is_empty(), "CU4 a masked FRC rebuild site: attack on the site, never the masked hole %d, got %s" % [hole.get("id", -1), main.orders.click])
	main.free()
	return true

func test_fog_hides_the_answer(runner) -> bool:
	var world: Dictionary = _world(false)
	var main = await _scene(runner, world)
	_select(main, [world.ids.tank])
	runner.check(main.shown_state.get("fog") is PackedByteArray, "CU5 fixture: the view carries fog")
	runner.check(_cursor(main, BLOCK_CENTRE) == "move" and main.driver.check_answer().is_empty(), "CU5 a grey rock cell: plain move and no check asked, got %s %s" % [main.orders.cursor(), main.driver.check_answer()])
	main.free()
	return true

func test_armed_attack_move(runner) -> bool:
	var world: Dictionary = _world()
	var main = await _scene(runner, world)
	_select(main, [world.ids.tank])
	main.orders.arm_attack_move()
	runner.check(_cursor(main, Vector2(21.5, 24.5)) == "attack_move", "CU6 armed attack-move over ground: the attack-move cursor, got %s" % [main.orders.click])
	runner.check(_cursor(main, BLOCK_CENTRE) == "cannot", "CU6 armed attack-move where the simulation refuses: cannot")
	main.orders._set_attack_move(false)
	runner.check(main.orders.cursor()[0] != "attack_move", "CU6 disarmed: the attack-move cursor goes")
	main.free()
	return true

func test_click_sends_the_pointers_order(runner) -> bool:
	var world: Dictionary = _world()
	var ids: Dictionary = world.ids
	var main = await _scene(runner, world)
	for spot: Array in [[[ids.tank], Vector2(21.25, 24.75), "move"], [[ids.tank], Vector2(23.5, 19.5), "attack"], [[ids.collector], Vector2(13.5, 23.5), "gather"]]:
		_select(main, spot[0])
		_cursor(main, spot[1])
		var shown: Dictionary = main.orders.click.command.merged({"player": ME})
		BaseScene.new().right_click(main, Iso.world_to_plane(spot[1]))
		var sent: Dictionary = main.driver._queue.back() if not main.driver._queue.is_empty() else {}
		runner.check(shown.get("type") == spot[2] and sent == shown, "CU7 the right click sends the %s the pointer showed, %s vs sent %s" % [spot[2], shown, sent])
		BaseScene.tick(main)
	main.free()
	return true

func test_pan_cursor(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[0])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var shown: Array = []
	Orders.set_cursor = func(name: String, direction: Vector2) -> void: shown.append([name, direction])
	var at := Vector2(640, 300)
	SkirmishTests._push_move(port, at)
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_RIGHT, true)
	SkirmishTests._push_move(port, at + Vector2(-60, 50))
	runner.check(shown.back() == ["pan", Vector2(-1, 1)], "CU8 a right-drag down-left: the pan arrow points there, got %s" % [shown])
	SkirmishTests._push_button(port, at + Vector2(-60, 50), MOUSE_BUTTON_RIGHT, false)
	runner.check(main.orders.cursor()[0] != "pan", "CU8 the release ends the pan cursor")
	SkirmishTests._push_move(port, Vector2(1279, 300))
	runner.check(shown.back() == ["pan", Vector2(1, 0)], "CU8 the pointer in the right edge band: the pan arrow points right, got %s" % [shown])
	# No tick and a processing screen, so no fresh view whose refresh would hide whether the frame itself updates the cursor.
	main.set_physics_process(false)
	main.set_process(true)
	await SkirmishTests._frames(runner)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main._process(0.016)
	runner.check(shown.back()[0] != "pan", "CU8 the window loses focus: the next frame takes the pan arrow away, got %s" % [shown])
	Orders.set_cursor = Cursors.apply
	port.free()
	overlays._end(saved)
	return true

func test_cursor_images(runner) -> bool:
	for scale: float in [1.0, 2.0]:
		for name: String in ["attack", "attack_move", "move", "cannot", "pointer"]:
			var image: Image = Cursors.image(name, Vector2.ZERO, scale)
			var size: int = int((Cursors.MOVE_SIZE if name in ["move", "attack_move"] else 32) * scale)
			var spot: Vector2 = Cursors.hotspot(name, scale)
			runner.check(image.get_size() == Vector2i(size, size) and image.get_used_rect().has_area() and Rect2(Vector2.ZERO, Vector2(size, size)).has_point(spot), "CU9 %s at %sx: %d px with the hotspot inside, got %s %s" % [name, scale, size, image.get_size(), spot])
		_check_move_pair(runner, scale)
		# Against the picked set's arrow drawn the same way (user, 2026-12-12: 15 to 20 % smaller).
		var picked: Image = Cursors.draw([PackedVector2Array(), [], [PackedVector2Array([Vector2(0, 0), Vector2(0, 20), Vector2(5.5, 14.5), Vector2(14, 14)])], 32, Vector2(2, 2)], scale)
		var tall: float = float(_white_rows(Cursors.image("pointer", Vector2.ZERO, scale))) / _white_rows(picked)
		runner.check(tall >= 0.8 and tall <= 0.85, "CU13 the pointer is 15 to 20 %% smaller than the picked set's at %sx, got %.3f of it" % [scale, tall])
	var right: Image = Cursors.image("pan", Vector2(1, 0), 1.0)
	runner.check(right.get_pixel(16 + 7, 16).a > 0.9 and right.get_pixel(16 - 7, 16).a < 0.1, "CU9 the right pan arrow's tip is right of the hotspot, its notch left")
	runner.check(Cursors.eight_way(Vector2(3, 1)) == Vector2(1, 0) and Cursors.eight_way(Vector2(1, 1.2)) == Vector2(1, 1) and Cursors.eight_way(Vector2(-0.1, -5)) == Vector2(0, -1), "CU9 a pan direction snaps to the nearest of eight")
	return true

# The owner's picture in its simpler look (user, 2026-12-12): four chevrons pointing out, a + for attack-move only.
func _check_move_pair(runner, scale: float) -> void:
	var move: Image = Cursors.image("move", Vector2.ZERO, scale)
	var attack_move: Image = Cursors.image("attack_move", Vector2.ZERO, scale)
	var centre := Vector2i(Cursors.hotspot("move", scale))
	runner.check(move.get_pixelv(centre).a < 0.05 and attack_move.get_pixelv(centre).is_equal_approx(Color.WHITE), "CU13 move's centre is open and attack-move's + is white on the hotspot at %sx" % scale)
	var arm := centre + Vector2i(roundi(2 * scale), 0)
	runner.check(attack_move.get_pixelv(arm).is_equal_approx(Color.WHITE) and not move.get_pixelv(arm).is_equal_approx(Color.WHITE), "CU13 attack-move's + reaches out from the centre at %sx" % scale)
	var differ: int = 0
	for y in move.get_height():
		for x in move.get_width():
			if Vector2(x, y).distance_to(Vector2(centre)) > 8.0 * scale and not move.get_pixel(x, y).is_equal_approx(attack_move.get_pixel(x, y)): differ += 1
	runner.check(differ == 0, "CU13 move and attack-move share their chevrons, so they differ only at the centre, got %d pixels apart at %sx" % [differ, scale])
	var tip: int = _first_white(move, centre.x)
	runner.check(tip >= 0 and tip < _first_white(move, centre.x + roundi(2 * scale)) and not move.get_pixelv(Vector2i(centre.x, tip + roundi(4 * scale))).is_equal_approx(Color.WHITE), "CU13 the top chevron points out, with its open side towards the centre, at %sx" % scale)
	for image: Image in [move, attack_move]:
		var border: float = 0.0
		for i in image.get_width():
			for at: Vector2i in [Vector2i(i, 0), Vector2i(i, image.get_height() - 1), Vector2i(0, i), Vector2i(image.get_width() - 1, i)]: border = maxf(border, image.get_pixelv(at).a)
		runner.check(border < 0.05, "CU13 nothing of the chevrons' edge is cut at the image border at %sx, got alpha %.2f" % [scale, border])

static func _white_rows(image: Image) -> int:
	var rows: int = 0
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).is_equal_approx(Color.WHITE):
				rows += 1
				break
	return rows

static func _first_white(image: Image, x: int) -> int:
	for y in image.get_height():
		if image.get_pixel(x, y).is_equal_approx(Color.WHITE): return y
	return -1

func test_ping_leaves_the_hud_the_pointer(runner) -> bool:
	Cursors.apply("attack", Vector2.ZERO)
	Cursors.apply("cross", Vector2.ZERO)
	runner.check(Cursors.arrow == "pointer", "CU10 the armed ping's cross: HUD panels keep the arrow, which carries the pointer, not the last map cursor, got %s" % [Cursors.arrow])
	Cursors.reset()
	return true

# The answer arrives a tick after the request, so a refusal for one cell or building never shows over another.
func test_answer_fits_its_own_order(runner) -> bool:
	var world: Dictionary = _world()
	var main = await _scene(runner, world)
	_select(main, [world.ids.tank])
	runner.check(_cursor(main, BLOCK_CENTRE) == "cannot", "CU11 fixture: the rock is refused")
	BaseScene.new().hover(main, Iso.world_to_plane(BLOCK_CENTRE + Vector2(0.3, -0.2)))
	runner.check(main.orders.cursor()[0] == "cannot", "CU11 the same cell keeps its refusal before the next answer, got %s" % [main.orders.cursor()])
	BaseScene.new().hover(main, Iso.world_to_plane(Vector2(21.5, 24.5)))
	runner.check(main.orders.cursor()[0] == "move", "CU11 open ground before its own answer: move, never the rock's refusal, got %s" % [main.orders.cursor()])
	main.driver.request_check({})
	runner.check(main.driver.check_answer().is_empty(), "CU11 an empty request drops the last answer, so it never stands for a later order, got %s" % [main.driver.check_answer()])
	main.free()
	return true

# The one page's refuting observation: a sweep across refused rock must not flash move on each new cell.
func test_sweep_across_rock(runner) -> bool:
	var world: Dictionary = _world()
	var main = await _scene(runner, world)
	_select(main, [world.ids.tank])
	runner.check(_cursor(main, BLOCK_CENTRE) == "cannot", "CU15 fixture: the rock is refused")
	for step in range(1, 5):
		BaseScene.new().hover(main, Iso.world_to_plane(BLOCK_CENTRE + Vector2(step, 0)))
		var before: String = main.orders.cursor()[0]
		BaseScene.tick(main)
		runner.check(before == "cannot" and main.orders.cursor()[0] == "cannot", "CU15 rock cell %d of the sweep: cannot before and after its own answer, got %s then %s" % [step, before, main.orders.cursor()[0]])
	runner.check(_cursor(main, Vector2(48.5, 30.5)) == "cannot", "CU15 fixture: off the map is refused")
	BaseScene.new().hover(main, Iso.world_to_plane(Vector2(47.5, 30.5)))
	runner.check(main.orders.cursor()[0] == "move", "CU15 rock just inside the border after an off-map refusal: move, the refusal does not cross the border, got %s" % [main.orders.cursor()])
	main.free()
	return true

# A pile out of sight shows what the team last saw, so the cursor asks the simulation nothing about it.
func test_fogged_pile(runner) -> bool:
	var sim := Simulation.new([], Vector2i(48, 48))
	sim.add_player(ME, 20000)
	sim.add_player(ENEMY, 20000)
	var collector: int = sim.spawn(ME, Vector2(16.5, 18.5), "china_collector")
	sim.add_supply_source(Vector2i(40, 40), 200)
	Fixture.add_completed(sim, ME, "usa_command_center", Vector2i(2, 2))
	Fixture.add_completed(sim, ENEMY, "usa_command_center", Vector2i(42, 2))
	var main = await _scene(runner, {"sim": sim})
	_select(main, [collector])
	runner.check(_cursor(main, Vector2(40.5, 40.5)) == "pointer" and main.orders.click.command.get("type") == "gather", "CU5 fixture: a gather on the remembered pile, got %s" % [main.orders.click])
	runner.check(main.driver.check_answer().is_empty(), "CU5 a remembered pile: no check asked, so its live amount never shows, got %s" % [main.driver.check_answer()])
	main.free()
	return true

# Past a stretch cap the bars show no map and a click there sends nothing, so the cursor promises nothing either.
func test_pointer_in_a_bar(runner) -> bool:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var scene: Array = await EdgeTests.new()._scene(runner, overlays, BaseScene.HUD_SIZES[3])
	var port: SubViewport = scene[0]
	var main = scene[1]
	var view: Rect2 = main.get_viewport().get_visible_rect()
	for start: Array in [["mid-map", Vector2(860, 300)], ["the edge band", Vector2(view.end.x - 1.0, 300)]]:
		SkirmishTests._push_move(port, start[1])
		BaseScene.tick(main)
		var motion := InputEventMouseMotion.new()
		motion.position = Vector2(view.end.x + 40.0, 300)
		main._input(motion)
		main._unhandled_input(motion)
		main._process(0.016)
		BaseScene.tick(main)
		runner.check(main.orders.cursor()[0] == "pointer", "CU16 from %s into a bar: the pointer, got %s" % [start[0], main.orders.cursor()])
	port.free()
	overlays._end(saved)
	return true

# F55 (user, 2026-12-10): while the laborer rebuilds, the site masks its hole for every click, as Zero Hour.
func test_own_rebuild_site(runner) -> bool:
	var sim := Simulation.new([], Vector2i(48, 48))
	sim.add_player(ME, 20000)
	sim.add_player(ENEMY, 20000)
	Fixture.add_completed(sim, ME, "frc_command_center", Vector2i(2, 2))
	Fixture.add_completed(sim, ENEMY, "usa_command_center", Vector2i(42, 2))
	sim.remove_object(Fixture.add_completed(sim, ME, "frc_barracks", HOLE_ORIGIN))
	for i in 602: sim.step()
	var hole: Dictionary = {}
	var site: Dictionary = {}
	for building: Dictionary in sim.snapshot().buildings:
		if building.has("rebuild"): hole = building
		if building.has("hole_id"): site = building
	var builder: int = sim.spawn(ME, Vector2(26.5, 9.5), "frc_builder")
	var tank: int = sim.spawn(ME, Vector2(26.5, 12.5), "usa_tank")
	var main = await _scene(runner, {"sim": Fixture.reveal(sim)})
	_select(main, [builder])
	var over: Vector2 = Vector2(HOLE_ORIGIN) + Vector2(1, 1)
	var shown: String = _cursor(main, over)
	var plane: Vector2 = main._view.make_canvas_position_local(main.orders._hover_at)
	runner.check(not site.is_empty() and hole.id < site.id, "CU12 fixture: the laborer's site %s stands on the lower-id hole %s" % [site.get("id"), hole.get("id")])
	runner.check(main._view.pick_object(plane) == site.id and main._view.resolve_pick(plane).id == site.id, "CU12 the click and the hover both take the site, never the masked hole, got %d and %s" % [main._view.pick_object(plane), main._view.resolve_pick(plane)])
	runner.check(shown == "cannot" and main.orders.click.command.get("type") == "resume_build" and main.driver.check_answer().error == "Foundation is being rebuilt", "CU12 an own builder over it: cannot, from the simulation's refusal, got %s %s %s" % [shown, main.orders.click, main.driver.check_answer()])
	BaseScene.new().right_click(main, plane)
	BaseScene.tick(main)
	runner.check(main.hud.refusal == "Foundation is being rebuilt", "CU12 the click answers with the refusal, got '%s'" % [main.hud.refusal])
	_select(main, [tank])
	runner.check(_cursor(main, over) == "cannot" and main.orders.click.reason == HudModel.SELECT_ONE_BUILDER, "CU12 an own tank over it: an own unfinished building's rule, got %s" % [main.orders.click])
	main.free()
	return true
