@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const HudTests = preload("res://tests/test_hud.gd")
const SkirmishTests = preload("res://tests/test_skirmish_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const HudModel = preload("res://scripts/match/hud_model.gd")
const View = preload("res://scripts/presentation/world_view.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Scene = preload("res://scenes/skirmish.tscn")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const MatchScreen = preload("res://scripts/match/match_screen.gd")
const Announcer = preload("res://scripts/presentation/announcer.gd")
const LINE: String = "HUD/Hud/AlertLine"
const AWAY := Vector2(192, 544) # world (20, 14), inside the camera limit at every stop
# Half the 168 px dock below the dock line (hud-v5-layout.md), in HUD px.
const ABOVE: float = 84.0

func cases() -> Array[Callable]:
	return [test_camera_stops_a_quarter_screen_past_the_map, test_zoom_keeps_the_cursor_point, test_zoom_stops_clamp_and_restart_resets, test_zoom_changes_reach_the_record, test_h_glides_to_the_headquarters, test_h_again_returns_to_where_you_were, test_arrival_ring, test_h_lands_above_the_dock, test_zoom_mid_glide_keeps_the_landing,test_h_centres_on_the_headquarters, test_h_without_one, test_space_without_an_event, test_open_menu_holds_h_and_space, test_space_jumps_to_the_last_hit, test_space_prefers_own_and_survives_the_target, test_space_after_a_click_presses_nothing, test_keys_in_placement_and_sub_grid, test_alert_line_text_and_timer, test_alert_line_layout, test_alert_line_gives_way_only_upward, test_space_goes_to_the_latest_alert_and_falls_back, test_alert_colour_by_meaning]

func _world(runner) -> Array:
	var main = await SkirmishTests.new()._setup(runner)
	var ids: Dictionary = HudTests.new()._slab_world(runner, main, false)
	main.get_node("Camera2D").position = AWAY
	return [main, ids]

func _key(main, code: Key, ctrl: bool = false, settle: bool = true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	event.ctrl_pressed = ctrl
	main._unhandled_input(event)
	if settle: main.glide_camera(1.0)

static func _plane(main, world: Vector2) -> Vector2:
	var below: Vector2 = Vector2(0.0, ABOVE) / main.get_node("Camera2D").zoom.x
	return main.clamp_camera(Iso.world_to_plane(world) + below)

func _hit(main, target: int, id: int = 9, ahead: int = 1) -> void:
	var tick: int = main.shown_state.tick + ahead
	var events: Array[Dictionary] = [{"type": "impact", "tick": tick, "attacker_id": id, "target_id": target, "point": [0.0, 0.0], "victims": [{"id": target, "damage": 1}], "target_there": true}]
	var results: Array[Dictionary] = []
	main._sound.director.collect_step(tick, events, results)
	main._refresh()

func test_h_glides_to_the_headquarters(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	Fixture.add_completed(main.driver.pump.live(), 1, "usa_command_center", Vector2i(4, 4))
	BaseScene.publish(main)
	var camera: Camera2D = main.get_node("Camera2D")
	var expected: Vector2 = _plane(main, Vector2(5.5, 5.5))
	_key(main, KEY_H, false, false)
	runner.check(camera.position == AWAY, "CK10 H does not land on the same frame, got %s" % camera.position)
	main.glide_camera(1.0)
	runner.check(camera.position.is_equal_approx(expected), "CK10 the glide ends on the Headquarters, wanted %s, got %s" % [expected, camera.position])
	camera.position = expected + Vector2(40, 0)
	_key(main, KEY_H, false, false)
	main.glide_camera(0.075)
	var eased: float = 1.0 - camera.position.distance_to(expected) / 40.0
	runner.check(eased > 0.6 and eased < 1.0, "CK10 a 40 px hop has eased out past half the way at 0.075 s, got %.2f" % eased)
	main.glide_camera(0.085)
	runner.check(camera.position.is_equal_approx(expected), "CK10 a 40 px hop is done by 0.16 s, wanted %s, got %s" % [expected, camera.position])
	var west: Vector2 = main.clamp_camera(Vector2(-100000, 0))
	var east: Vector2 = main.clamp_camera(Vector2(100000, 0))
	camera.position = west
	main.centre_camera(Iso.plane_to_world(east - Vector2(0.0, ABOVE)))
	main.glide_camera(0.3)
	runner.check(not camera.position.is_equal_approx(east), "CK10 a %d px jump across the map is still gliding at 0.3 s, got %s" % [int(east.x - west.x), camera.position])
	main.centre_camera(Iso.plane_to_world(east - Vector2(0.0, ABOVE)))
	main.glide_camera(0.17)
	runner.check(camera.position.is_equal_approx(east), "CK10 a retarget near the end takes the short time from where the camera is, done by 0.17 s, got %s" % camera.position)
	camera.position = west
	main.centre_camera(Iso.plane_to_world(east - Vector2(0.0, ABOVE)))
	main.glide_camera(0.3)
	main.glide_camera(0.15)
	runner.check(camera.position.is_equal_approx(east), "CK10 the jump across the map is done by 0.45 s, wanted %s, got %s" % [east, camera.position])
	camera.position = AWAY
	_key(main, KEY_H, false, false)
	main.glide_camera(0.1)
	main.pan_camera(Vector2.RIGHT, 0.016)
	var panned: Vector2 = camera.position
	main.glide_camera(1.0)
	runner.check(panned != AWAY and camera.position == panned, "CK10 a manual pan cancels the glide, got %s after the pan at %s" % [camera.position, panned])
	_hit(main, ids.factory, ids.enemy)
	var factory_at: Vector2 = _plane(main, Vector2(15.5, 15.5))
	camera.position = AWAY
	_key(main, KEY_H, false, false)
	main.glide_camera(0.1)
	_key(main, KEY_SPACE, false, false)
	main.glide_camera(1.0)
	runner.check(camera.position.is_equal_approx(factory_at), "CK10 Space mid-glide retargets to the hit, wanted %s, got %s" % [factory_at, camera.position])
	camera.position = AWAY
	_key(main, KEY_H, false, false)
	main.orders._selecting = true
	main.glide_camera(1.0)
	main.orders._selecting = false
	runner.check(camera.position == AWAY, "CK10 a drag box ends the glide, got %s" % camera.position)
	main.centre_camera(Iso.plane_to_world(Vector2(100000, 100000)))
	main.glide_camera(0.15)
	var mid: Vector2 = camera.position
	main.glide_camera(1.0)
	var bottom: Vector2 = main.clamp_camera(Vector2(0, 100000))
	runner.check(mid.y < bottom.y and camera.position.is_equal_approx(bottom), "CK10 the glide heads for the clamped target, mid-way %s, and stops on the bound, got %s" % [mid, camera.position])
	main.centre_camera(Iso.plane_to_world(bottom - Vector2(0.0, 10.0)))
	main.glide_camera(1.0)
	runner.check(camera.position.is_equal_approx(bottom), "CK10 a target near the bottom bound stays clamped after the dock shift, got %s" % camera.position)
	camera.position = expected + Vector2(2, 0)
	main._jump_back = null # a first H: a second one this near goes back (CK14)
	_key(main, KEY_H, false, false)
	runner.check(camera.position.is_equal_approx(expected), "CK10 a target a few px away is reached at once, got %s" % camera.position)
	main.free()
	return true

func test_h_lands_above_the_dock(runner) -> bool:
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port: SubViewport = BaseScene.sized_port(runner, pair[0], size)
		var main = await OverlayTests.new()._scene(runner, Scene, port)
		HudTests._blocked_world(main, 1000)
		Fixture.add_completed(main.driver.pump.live(), 1, "usa_command_center", Vector2i(4, 4))
		BaseScene.publish(main)
		var camera: Camera2D = main.get_node("Camera2D")
		var height: float = main.get_viewport().get_visible_rect().size.y
		for zoom: int in ([0, 1] if size.y == 720 else [0]):
			main.snap_zoom(zoom * 6)
			camera.position = AWAY
			_key(main, KEY_H)
			var on_screen: float = (Iso.world_to_plane(Vector2(5.5, 5.5)) - camera.get_screen_center_position()).y * camera.zoom.y + height / 2.0
			runner.check(height == size.y and is_equal_approx(on_screen, (height - 168.0) / 2.0), "CK11 H lands the Headquarters in the middle of the map above the dock line at %s zoom %.1f: wanted y %.1f, got %.1f" % [size, camera.zoom.x, (height - 168.0) / 2.0, on_screen])
		port.free()
	return true

func test_zoom_mid_glide_keeps_the_landing(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	Fixture.add_completed(main.driver.pump.live(), 1, "usa_command_center", Vector2i(4, 4))
	BaseScene.publish(main)
	var camera: Camera2D = main.get_node("Camera2D")
	var before: Vector2 = _plane(main, Vector2(5.5, 5.5))
	_key(main, KEY_H, false, false)
	main.glide_camera(0.1)
	main.change_zoom(1)
	main.ease_zoom(0.05)
	main.ease_zoom(1.0)
	main.glide_camera(1.0)
	var expected: Vector2 = _plane(main, Vector2(5.5, 5.5))
	runner.check(expected != before and camera.position.is_equal_approx(expected), "CK12 a zoom mid-glide lands above the dock at the new zoom, wanted %s, got %s" % [expected, camera.position])
	main.free()
	return true

# 0 A.D.'s jumpCamera: the same key again on arrival goes back.
func test_h_again_returns_to_where_you_were(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	Fixture.add_completed(main.driver.pump.live(), 1, "usa_command_center", Vector2i(4, 4))
	BaseScene.publish(main)
	var camera: Camera2D = main.get_node("Camera2D")
	var home: Vector2 = _plane(main, Vector2(5.5, 5.5))
	_key(main, KEY_H)
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(AWAY), "CK14 H again at the Headquarters returns to where the camera was, wanted %s, got %s" % [AWAY, camera.position])
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(home), "CK14 a third H goes home again, got %s" % camera.position)
	camera.position = home + Vector2(30, 0) / camera.zoom.x
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(home), "CK14 H panned 30 px off the Headquarters centres on it, not back, got %s" % camera.position)
	camera.position = AWAY
	_key(main, KEY_H, false, false)
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(AWAY), "CK14 a double tap during the glide returns, got %s" % camera.position)
	camera.position = AWAY
	_key(main, KEY_H)
	main.pan_camera(Vector2.RIGHT, 0.01)
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(home), "CK14 a pan after arriving forgets the back spot: H centres again, got %s" % camera.position)
	var near: Vector2 = home + Vector2(15, 0) / camera.zoom.x
	camera.position = near
	main._jump_back = null
	_key(main, KEY_H)
	_key(main, KEY_H)
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(home), "CK14 from 15 px off: home, back, then home again, never stuck, got %s" % camera.position)
	main.free()
	return true

# Picked in the queue follow-up round (user, 2026-11-23): leaves the footprint, grows to 1.7x, fades in 0.6 s; amber at a Space spot; none on H's return.
func test_arrival_ring(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var view = main.get_node("WorldView")
	Fixture.add_completed(main.driver.pump.live(), 1, "usa_command_center", Vector2i(4, 4))
	BaseScene.publish(main)
	runner.check(view.arrival_ring(0).is_empty(), "CK15 no ring before a jump")
	var layer: int = view.get_node("Arrival").get_index()
	runner.check(layer > view.get_node("Structures").get_index() and layer < view.get_node("Bodies").get_index(), "CK15 the ring is a ground mark: over the footprints, under buildings and units")
	var pressed: int = Time.get_ticks_usec()
	_key(main, KEY_H, false, false)
	var start: int = view.arrival_started_usec()
	runner.check(start >= pressed + int(main._glide_seconds * 1.0e6) and main._glide_seconds > 0.1, "CK15 the ring starts when the %.2f s glide lands, %d usec after the press" % [main._glide_seconds, start - pressed])
	main.glide_camera(1.0)
	var first: Dictionary = view.arrival_ring(start)
	var footprint: PackedVector2Array = view._cell_polygon(Vector2(4, 4), Vector2(3, 3))
	runner.check(not first.is_empty() and first.color == View.ARRIVAL_HOME and _same_polygon(first.polygon, footprint) and first.alpha > 0.9, "CK15 H starts a ring on the Headquarters footprint, got %s" % [first])
	var late: Dictionary = view.arrival_ring(start + 590000)
	var centre: Vector2 = Iso.world_to_plane(Vector2(5.5, 5.5))
	var grown: float = late.polygon[0].distance_to(centre) / footprint[0].distance_to(centre)
	runner.check(late.alpha < 0.1 and grown > 1.69 and grown <= 1.7, "CK15 near 0.6 s it has grown to about 1.7x (%.3f) and faded, got %s" % [grown, late])
	runner.check(view.arrival_ring(start + 600000).is_empty(), "CK15 gone after 0.6 s")
	_key(main, KEY_H)
	runner.check(view.arrival_started_usec() == start, "CK15 H's return starts no ring")
	_hit(main, ids.factory, ids.enemy)
	_key(main, KEY_SPACE)
	var attack: Dictionary = view.arrival_ring(view.arrival_started_usec())
	runner.check(not attack.is_empty() and attack.color == View.ARRIVAL_ATTACK, "CK15 Space starts an amber ring, got %s" % [attack])
	main.free()
	return true

static func _same_polygon(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size(): return false
	for i in a.size():
		if not a[i].is_equal_approx(b[i]): return false
	return true

func test_h_centres_on_the_headquarters(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var sim = main.driver.pump.live()
	var early: int = Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(4, 4))
	var late: int = Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(6, 14))
	BaseScene.publish(main)
	var camera: Camera2D = main.get_node("Camera2D")
	_key(main, KEY_H)
	var expected: Vector2 = _plane(main, Vector2(5.5, 5.5))
	runner.check(early < late and camera.position.is_equal_approx(expected) and expected != AWAY, "CK1 H centres on the lowest-id Headquarters (3 x 3 at 4,4), wanted %s, got %s" % [expected, camera.position])
	camera.position = AWAY
	_key(main, KEY_H, true)
	runner.check(camera.position == AWAY, "CK1 Ctrl+H does nothing, got %s" % camera.position)
	HudTests._select(main, world[1].tanks)
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(expected) and main.orders.selected_ids == world[1].tanks, "CK1 H leaves the selection alone, got %s" % [main.orders.selected_ids])
	main.free()
	return true

func test_h_without_one(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var sim = main.driver.pump.live()
	for found: Dictionary in main.shown_state.buildings: sim.remove_object(found.id)
	Fixture.add_completed(sim, 1, "usa_barracks", Vector2i(4, 4))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(20, 6))
	BaseScene.publish(main)
	var camera: Camera2D = main.get_node("Camera2D")
	var centre: Vector2 = _plane(main, Vector2(21.0, 7.0))
	_key(main, KEY_H)
	runner.check(camera.position.is_equal_approx(centre) and centre != AWAY, "CK2 without a Headquarters H centres on the costliest own building, the later 800 Power Plant over the 600 Barracks, wanted %s, got %s" % [centre, camera.position])
	var empty = await _world(runner)
	var bare = empty[0]
	for found: Dictionary in bare.shown_state.buildings: bare.driver.pump.live().remove_object(found.id)
	BaseScene.publish(bare)
	_key(bare, KEY_H)
	runner.check(bare.shown_state.buildings.is_empty() and bare.get_node("Camera2D").position == AWAY, "CK2 with no building H does nothing, got %s" % bare.get_node("Camera2D").position)
	bare.free()
	main.free()
	return true

func test_space_without_an_event(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var camera: Camera2D = main.get_node("Camera2D")
	_key(main, KEY_SPACE)
	runner.check(camera.position == AWAY, "CK3 Space before any attack does nothing, got %s" % camera.position)
	_hit(main, world[1].tanks[0])
	_key(main, KEY_SPACE)
	runner.check(camera.position == AWAY, "CK3 a shot at a unit is no base attack, got %s" % camera.position)
	_hit(main, world[1].factory, world[1].enemy, 2)
	var stored: Variant = main._sound.director.last_attack()
	runner.check(stored is Vector2 and stored.is_equal_approx(Vector2(15.5, 15.5)), "CK3 fixture: the factory hit is the stored destination, got %s" % [stored])
	_key(main, KEY_SPACE, true)
	runner.check(camera.position == AWAY, "CK3 Ctrl+Space does nothing, got %s" % camera.position)
	main.free()
	return true

func test_open_menu_holds_h_and_space(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var camera: Camera2D = main.get_node("Camera2D")
	_hit(main, world[1].factory, world[1].enemy, 2)
	main._pause.open()
	_key(main, KEY_SPACE)
	_key(main, KEY_H)
	runner.check(camera.position == AWAY, "CK3 H and Space do nothing behind the open menu, got %s" % camera.position)
	main._pause.close()
	_key(main, KEY_SPACE)
	runner.check(camera.position != AWAY, "CK3 closing the menu frees Space, got %s" % camera.position)
	main.free()
	return true

func test_space_jumps_to_the_last_hit(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_hit(main, ids.factory, ids.enemy)
	var factory_at: Vector2 = _plane(main, Vector2(15.5, 15.5))
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(factory_at) and factory_at != AWAY, "CK4 Space jumps to the building hit, wanted %s, got %s" % [factory_at, camera.position])
	camera.position = AWAY
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(factory_at), "CK4 Space works again, in the voice cooldown, no cycling, got %s" % camera.position)
	var later: Dictionary = main.shown_state.duplicate()
	later.tick = 100000
	main._sound.director.update(later)
	camera.position = AWAY
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(factory_at), "CK4 a stored hit has no age limit, got %s" % camera.position)
	main.free()
	return true

func test_space_prefers_own_and_survives_the_target(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_hit(main, ids.factory, ids.enemy)
	var factory_at: Vector2 = _plane(main, Vector2(15.5, 15.5))
	main.driver.pump.live().remove_object(ids.factory)
	BaseScene.publish(main)
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(factory_at), "CK5 the target died: Space still goes to the stored position, got %s" % camera.position)
	main.free()
	return await _space_after_a_kill_in_the_shot_step(runner)

# The hit reaches the director only after its building left both views, so only the row the pump attached to the shot can place it.
func _space_after_a_kill_in_the_shot_step(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var camera: Camera2D = main.get_node("Camera2D")
	var tick: int = main.shown_state.tick + 1
	var events: Array[Dictionary] = [{"type": "impact", "tick": tick, "attacker_id": ids.enemy, "target_id": ids.factory, "point": [0.0, 0.0], "victims": [{"id": ids.factory, "damage": 1}], "target_there": true}]
	SimPump._attach_targets(events, main.shown_state.buildings)
	main.driver.pump.live().remove_object(ids.factory)
	BaseScene.publish(main)
	var results: Array[Dictionary] = []
	main._sound.director.collect_step(tick, events, results)
	main._refresh()
	_key(main, KEY_SPACE)
	var factory_at: Vector2 = _plane(main, Vector2(15.5, 15.5))
	runner.check(events[0].victims[0].has("building") and camera.position.is_equal_approx(factory_at), "CK5 a building gone from both views is still placed by the row its shot carried, got %s, want %s" % [camera.position, factory_at])
	main.free()
	return true

func test_space_after_a_click_presses_nothing(runner) -> bool:
	var main = await SkirmishTests.new()._setup(runner)
	var sim = Skirmish.create()
	var barracks: int = Fixture.build(runner, sim, "usa_barracks", Vector2i(12, 12))
	main.driver.adopt(sim)
	main.orders.selected_building_id = barracks
	main._refresh()
	await runner.process_frame
	var camera: Camera2D = main.get_node("Camera2D")
	camera.position = AWAY
	_hit(main, barracks)
	var scene := SkirmishTests.new()
	scene._click_control(main, main.get_node("HUD/Economy/Card/Q"))
	var produced: int = main.driver.queued().filter(func(command: Dictionary) -> bool: return command.type == "produce").size()
	scene._push_key(main, KEY_SPACE)
	main.glide_camera(1.0)
	var again: int = main.driver.queued().filter(func(command: Dictionary) -> bool: return command.type == "produce").size()
	var focus: Control = main.get_viewport().gui_get_focus_owner()
	runner.check(produced == 1 and again == 1 and focus == null, "CK6 a clicked cell never keeps the focus, so Space presses nothing (HD#36): %d then %d, focus %s" % [produced, again, focus])
	runner.check(camera.position != AWAY, "CK6 the Space reached the game and jumped, got %s" % camera.position)
	main.free()
	return true

func test_keys_in_placement_and_sub_grid(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var camera: Camera2D = main.get_node("Camera2D")
	_hit(main, ids.factory, ids.enemy)
	HudTests._select(main, [ids.builder])
	var base := BaseScene.new()
	base.key(main, HudModel.BUILD_KEY)
	runner.check(main.orders._sub_grid, "CK7 fixture: the sub-grid is open")
	_key(main, KEY_SPACE)
	runner.check(main.orders._sub_grid and camera.position != AWAY, "CK7 Space in the sub-grid moves the camera and keeps it open, got %s" % camera.position)
	camera.position = AWAY
	base.build_key(main, "usa_power_plant")
	var kind: String = main.orders._placement_kind
	_key(main, KEY_H)
	runner.check(kind != "" and main.orders._placement_kind == kind and camera.position != AWAY, "CK7 H in placement moves the camera and keeps placement, got '%s' %s" % [main.orders._placement_kind, camera.position])
	main.free()
	return true

func test_alert_line_text_and_timer(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var now: Array = [0]
	main.hud.now_msec = func() -> int: return now[0]
	var line: Control = main.get_node(LINE)
	var text: Label = line.find_child("Text", true, false)
	runner.check(not line.visible, "CK8 no alert line before a hit")
	_hit(main, ids.factory, ids.enemy)
	runner.check(line.visible and text.text == "Base under attack", "CK8 an own base hit shows its line, got '%s'" % text.text)
	now[0] = 3999
	main.hud._process(0.0)
	runner.check(line.visible, "CK8 the line stays 4 s")
	now[0] = 4000
	main.hud._process(0.0)
	runner.check(not line.visible, "CK8 the line is gone after 4 s")
	main.free()
	return true

func test_alert_line_layout(runner) -> bool:
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port: SubViewport = BaseScene.sized_port(runner, pair[0], size)
		var main = await OverlayTests.new()._scene(runner, Scene, port)
		var ids: Dictionary = HudTests._blocked_world(main, 1000)
		_hit(main, ids.factory)
		main.hud._show_notice("Waiting for player 1 to finish loading the map")
		await HudTests._frames(runner)
		var rect: Rect2 = HudTests._rect(main, LINE)
		var at: String = " at %s" % size
		var panels: Dictionary = BaseScene.hud_panels(main)
		runner.check(panels.has(LINE) and panels.has("HUD/Hud/Notice"), "CK9 the no-overlap list holds the alert line and the notice%s, got %s" % [at, panels.keys()])
		runner.check(rect.position.is_equal_approx(Vector2(8, 48)) and rect.size.y == 28.0, "CK9 the line sits at (8, 48), 28 high%s, got %s" % [at, rect])
		for path: String in panels:
			if path != LINE: runner.check(not rect.intersects(panels[path]), "CK9 the line clears %s%s" % [path, at])
		main.hud.alert(_caption("allied_base_under_attack", Vector2.ONE))
		await HudTests._frames(runner)
		var longer: Rect2 = HudTests._rect(main, LINE)
		runner.check(longer.position.is_equal_approx(Vector2(8, 48)) and longer.size.y == 28.0 and longer.size.x > rect.size.x, "CK9 the allied text keeps the line's place and height and widens it%s, got %s then %s" % [at, rect, longer])
		for path: String in panels:
			if path != LINE: runner.check(not longer.intersects(panels[path]), "CK9 the allied line clears %s%s" % [path, at])
		main.hud.alert(_caption("base_under_attack", Vector2.ONE))
		await HudTests._frames(runner)
		runner.check(HudTests._rect(main, LINE) == rect, "CK9 the shorter text shrinks the line back%s, got %s want %s" % [at, HudTests._rect(main, LINE), rect])
		main.hud.alert(_caption("construction_complete", Vector2.ONE, _longest_building()))
		await HudTests._frames(runner)
		var named: Rect2 = HudTests._rect(main, LINE)
		var text: Label = main.get_node(LINE).find_child("Text", true, false)
		runner.check(text.text.ends_with(_longest_building()) and named.size.y == 28.0 and named.end.x <= size.x - 8 and text.get_minimum_size().x <= text.size.x, "CK9 the longest named caption fits whole on one line%s, got %s '%s'" % [at, named, text.text])
		for path: String in panels:
			if path != LINE: runner.check(not named.intersects(panels[path]), "CK9 the longest named caption clears %s%s" % [path, at])
		for defeats: Array in [[1, 2, 8], [1, 2, 6, 7]]:
			main.hud.reset()
			var entries: Array[Dictionary] = []
			for id: int in defeats: entries.append({"name": "You" if id == 1 else ("P2" if id == 2 else "Bot %d" % (id - 2)), "colour": View.owner_color(id), "you": id == 1})
			main.hud.defeated(entries)
			await HudTests._frames(runner)
			var want: String = "You, P2 and Bot 6 have been defeated" if defeats.size() == 3 else "You, P2, Bot 4 and Bot 5 have been defeated"
			var joined: Rect2 = HudTests._rect(main, LINE)
			var names: RichTextLabel = main.get_node(LINE).find_child("Names", true, false)
			runner.check(names.get_parsed_text() == want and not text.visible and joined.position.is_equal_approx(Vector2(8, 48)) and joined.size.y == 28.0 and joined.end.x <= size.x - 8 and names.get_minimum_size().x <= names.size.x and names.size.x > 0.0, "CK9 '%s' fits whole on one line%s, got %s '%s' %s in %s" % [want, at, joined, names.get_parsed_text(), names.get_minimum_size(), names.size])
			runner.check(names.mouse_filter == Control.MOUSE_FILTER_IGNORE, "CK9 the defeat line lets clicks through to the map%s" % at)
			for path: String in panels:
				if path != LINE: runner.check(not joined.intersects(panels[path]), "CK9 '%s' clears %s%s" % [want, path, at])
		port.free()
	return true

func _screen_of(main, plane: Vector2) -> Vector2:
	return main.get_viewport().get_canvas_transform() * plane

func test_zoom_keeps_the_cursor_point(runner) -> bool:
	var main = (await _world(runner))[0]
	var camera: Camera2D = main.get_node("Camera2D")
	main.snap_zoom(-3)
	camera.position = Iso.world_to_plane(main.map_size / 2.0)
	camera.force_update_scroll()
	var cursor := Vector2(900, 200)
	var held: Vector2 = main.get_viewport().get_canvas_transform().affine_inverse() * cursor
	main.change_zoom(1, cursor)
	var worst: float = 0.0
	while main.zoom_easing():
		main.ease_zoom(1.0 / 60.0)
		worst = maxf(worst, _screen_of(main, held).distance_to(cursor))
	runner.check(worst <= 1.0 and is_equal_approx(camera.zoom.x, main.stop_zoom(-2)), "CK13 the point under the cursor stays under it across a step, worst %.3f px at zoom %s" % [worst, camera.zoom.x])
	main.free()
	return true

func test_camera_stops_a_quarter_screen_past_the_map(runner) -> bool:
	var main = (await _world(runner))[0]
	var camera: Camera2D = main.get_node("Camera2D")
	var size: Vector2 = main.map_size
	var screen: Vector2 = main.get_viewport().get_visible_rect().size
	for stop: int in [MatchScreen.STOP_FARTHEST, 0, MatchScreen.STOP_CLOSEST]:
		main.snap_zoom(stop)
		var quarter: Vector2 = screen / (4.0 * camera.zoom.x)
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			camera.position = Iso.world_to_plane(size / 2.0)
			main._move_camera(camera.position + direction * 100000.0)
			var reach: Array = [Vector2(quarter.x, 0), Vector2(-quarter.x, 0), Vector2(0, quarter.y), Vector2(0, -quarter.y)].map(func(offset: Vector2) -> Vector2: return Iso.plane_to_world(camera.position + offset))
			var inside: bool = reach.all(func(world: Vector2) -> bool: return world.x > -0.001 and world.y > -0.001 and world.x < size.x + 0.001 and world.y < size.y + 0.001)
			var touching: bool = reach.any(func(world: Vector2) -> bool: return minf(minf(world.x, world.y), minf(size.x - world.x, size.y - world.y)) < 0.001)
			runner.check(inside and touching, "CK17 at stop %d heading %s the camera stops with a quarter screen of canvas at most along the centre lines, quarter-screen points %s on a %s map" % [stop, direction, reach, size])
	main.free()
	return true

func test_zoom_stops_clamp_and_restart_resets(runner) -> bool:
	var main = (await _world(runner))[0]
	var camera: Camera2D = main.get_node("Camera2D")
	main.snap_zoom(5)
	main.change_zoom(1)
	main.change_zoom(1)
	main.ease_zoom(1.0)
	runner.check(main.zoom_stop == 6 and camera.zoom.x == 2.0, "CK18 the closest stop is zoom 2.0 and a second notch stays, got stop %d zoom %s" % [main.zoom_stop, camera.zoom.x])
	var at: Vector2 = camera.position
	main.change_zoom(1)
	runner.check(not main.zoom_easing() and camera.position == at, "CK18 a notch at the end stop moves nothing")
	main.snap_zoom(5)
	main.change_zoom(1)
	main.ease_zoom(0.05)
	runner.check(is_equal_approx(main._view._zoom, main.stop_zoom(5)), "CK18 the detail keeps the old stop before the ease's midpoint, got %s" % main._view._zoom)
	main.ease_zoom(0.05)
	runner.check(main._view._zoom == 2.0 and main.zoom_easing(), "CK18 the detail swaps to the new stop at the midpoint, got %s" % main._view._zoom)
	main.ease_zoom(1.0)
	main.snap_zoom(-3)
	main.change_zoom(-1)
	main.change_zoom(-1)
	main.ease_zoom(1.0)
	runner.check(main.zoom_stop == -4 and is_equal_approx(camera.zoom.x, 0.6299605), "CK18 the farthest stop is zoom 0.63, got stop %d zoom %s" % [main.zoom_stop, camera.zoom.x])
	main.snap_zoom(0)
	main.change_zoom(1)
	main.ease_zoom(0.05)
	var part: float = camera.zoom.x
	main.change_zoom(1)
	main.ease_zoom(0.002)
	runner.check(absf(camera.zoom.x - part) < 0.02, "CK18 the second notch restarts from the zoom on screen, %s then %s a moment later" % [part, camera.zoom.x])
	main.ease_zoom(1.0)
	runner.check(part > 1.0 and part < main.stop_zoom(1) and is_equal_approx(camera.zoom.x, main.stop_zoom(2)), "CK18 a notch mid-ease moves the target on from the zoom on screen, got %s then %s" % [part, camera.zoom.x])
	var saved: int = MatchScreen.default_stop
	MatchScreen.default_stop = MatchScreen.STOP_FARTHEST
	main.change_zoom(1)
	main._restart_world()
	runner.check(main.zoom_stop == -4 and not main.zoom_easing() and is_equal_approx(camera.zoom.x, main.stop_zoom(-4)) and main.zoom_changes.is_empty(), "CK18 a restart returns to the default stop and ends the ease, got stop %d" % main.zoom_stop)
	MatchScreen.default_stop = saved
	main.free()
	return true

func test_zoom_changes_reach_the_record(runner) -> bool:
	var main = (await _world(runner))[0]
	for i in 3: BaseScene.tick(main)
	main.change_zoom(1)
	main.change_zoom(-1)
	main.change_zoom(-1)
	var tick: int = main.shown_state.tick
	runner.check(main.zoom_changes == [[tick, 1], [tick, 0], [tick, -1]], "CK19 each target change is a [tick, stop] pair, got %s" % [main.zoom_changes])
	runner.check(tick > 0, "CK19 the match is past tick 0, got %d" % tick)
	runner.check(main.playtest_match().get("zoom_changes") == main.zoom_changes and main.playtest_match().get("zoom_start") == MatchScreen.default_stop, "CK19 the match record carries them and the starting stop")
	main.free()
	return true


# Priority 9 so a layout check never meets the priority rule.
static func _caption(line: String, spot: Variant, name: String = "", priority: int = 9) -> Dictionary:
	return {"line": line, "text": Announcer.CAPTIONS[line] + ("" if name.is_empty() else " · " + name), "priority": priority, "spot": spot}

static func _longest_building() -> String:
	var longest: String = ""
	for id: String in Registry.buildings():
		var name: String = Registry.kind(id).display_name
		if name.length() > longest.length(): longest = name
	return longest

func test_alert_line_gives_way_only_upward(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var now: Array = [0]
	main.hud.now_msec = func() -> int: return now[0]
	var line: Control = main.get_node(LINE)
	var text: Label = line.find_child("Text", true, false)
	var key: Label = line.find_child("Key", true, false)
	main.hud.alert(_caption("building_lost", Vector2(3, 3), "Barracks", Announcer.PRIORITY.building_lost))
	runner.check(line.visible and text.text == "Structure lost · Barracks" and key.visible and key.text == HudModel.key_label(KEY_SPACE), "CK11 a caption with a spot shows the Space key cap, got '%s' '%s' %s" % [text.text, key.text, key.visible])
	now[0] = 1000
	main.hud.alert(_caption("unit_ready", null, "Rifleman", Announcer.PRIORITY.unit_ready))
	runner.check(text.text == "Structure lost · Barracks", "CK11 a lower caption leaves the shown one, got '%s'" % text.text)
	main.hud.alert(_caption("building_lost", Vector2(5, 5), "Power Plant", Announcer.PRIORITY.building_lost))
	runner.check(text.text == "Structure lost · Power Plant", "CK11 an equal caption replaces it, got '%s'" % text.text)
	now[0] = 5000
	main.hud._process(0.0)
	main.hud.alert(_caption("unit_ready", null, "Rifleman", Announcer.PRIORITY.unit_ready))
	runner.check(line.visible and text.text == "Unit ready · Rifleman" and not key.visible, "CK11 once the line is gone a lower caption shows, without the Space key, got '%s' %s" % [text.text, key.visible])
	main.free()
	return true

func test_space_goes_to_the_latest_alert_and_falls_back(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var ids: Dictionary = world[1]
	var now: Array = [0]
	main.hud.now_msec = func() -> int: return now[0]
	var camera: Camera2D = main.get_node("Camera2D")
	main._sound.director.ping(Vector2(12, 14), main.shown_state.tick)
	main._refresh()
	var pinged: Vector2 = _plane(main, Vector2(12, 14))
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(pinged) and pinged != AWAY, "CK12 Space goes to a teammate's ping, wanted %s, got %s" % [pinged, camera.position])
	now[0] = 5000
	main.hud._process(0.0)
	main.hud.alert(_caption("unit_ready", null, "Rifleman", Announcer.PRIORITY.unit_ready))
	camera.position = AWAY
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(pinged), "CK12 a caption without a spot leaves Space on the last known position, got %s" % camera.position)
	_hit(main, ids.factory, ids.enemy)
	camera.position = AWAY
	_key(main, KEY_SPACE)
	runner.check(camera.position.is_equal_approx(_plane(main, Vector2(15.5, 15.5))), "CK12 a newer attack takes Space, got %s" % camera.position)
	main.hud.reset()
	camera.position = AWAY
	_key(main, KEY_SPACE)
	runner.check(camera.position == AWAY, "CK12 reset forgets the spot, got %s" % camera.position)
	main.free()
	return true

# Good news in the row colour, so the warn colour keeps meaning trouble.
func test_alert_colour_by_meaning(runner) -> bool:
	var world: Array = await _world(runner)
	var main = world[0]
	var now: Array = [0]
	main.hud.now_msec = func() -> int: return now[0]
	var text: Label = main.get_node(LINE).find_child("Text", true, false)
	var warn: Color = main.hud.get_theme_color("warn", &"Tokens")
	var plain: Color = main.hud.get_theme_color("text", &"Tokens")
	var lines: Dictionary = {"building_lost": warn, "construction_complete": plain, "low_power": warn, "ping": plain, "insufficient_funds": warn, "unit_ready": plain, "allied_base_under_attack": warn, "base_under_attack": warn}
	for line: String in lines:
		now[0] += 5000
		main.hud._process(0.0)
		main.hud.alert(_caption(line, null, "", Announcer.PRIORITY[line]))
		runner.check(text.get_theme_color("font_color") == lines[line], "CK13 '%s' shows in %s, got %s" % [line, lines[line].to_html(false), text.get_theme_color("font_color").to_html(false)])
	main.free()
	return true
