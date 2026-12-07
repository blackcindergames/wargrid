@warning_ignore_start("untyped_declaration")
extends RefCounted

const BaseScene = preload("res://tests/test_base_scene.gd")
const HudTests = preload("res://tests/test_hud.gd")
const SkirmishTests = preload("res://tests/test_skirmish_scene.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Skirmish = preload("res://scenes/skirmish.tscn")
const Minimap = preload("res://scripts/presentation/minimap.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const MapProjection = preload("res://scripts/presentation/map_projection.gd")
const AllyTests = preload("res://tests/test_ally_bots.gd")
const PATH: String = "HUD/Hud/Minimap"
const RIFLE: String = "usa_rifle_infantry"

func cases() -> Array[Callable]:
	return [test_minimap_layout_per_state, test_dots_follow_the_fogged_view, test_draw_order_and_shapes, test_flash_dedupe, test_click_round_trip, test_drag_sets_the_camera_directly, test_right_click_is_consumed, test_click_keeps_armed_modes, test_edge_scroll_over_the_minimap, test_offline_swallows_the_mouse, test_overlay_redraws_without_a_new_view, test_dot_colours_read_on_the_ground, test_offline_reasons, test_water_on_the_ground, test_family_colours_read_on_the_ground, test_ally_bot_offline_on_breakwater, test_fogged_ground_keeps_the_map, test_out_seat_follows_the_team, test_lost_release_ends_the_drag, test_dots_redraw_every_sixth_tick, test_overlay_redraws_every_frame, test_reset_redraws_the_next_view, test_lift_follows_the_map_water, test_projections, test_marker_sizes_by_class, test_dots_stay_batched, test_class_marker_sets, test_enemy_keyline, test_keyline_shares_the_centre_at_the_slot_edge, test_building_styles, test_attacked_marks_blink_white, test_blink_redraws_only_on_change, test_default_look, test_minimap_terrains]

func _match(runner, size: Array = BaseScene.HUD_SIZES[0]) -> Array:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin()
	var port: SubViewport = BaseScene.sized_port(runner, size[0], size[1])
	port.notification(Viewport.NOTIFICATION_VP_MOUSE_ENTER)
	var main = await overlays._scene(runner, Skirmish, port)
	main.get_node("HUD/Playtest/Checklist").hide()
	await HudTests._frames(runner)
	return [port, main, overlays, saved]

func _end(scene: Array) -> void:
	scene[0].free()
	scene[2]._end(scene[3])

static func _minimap(main) -> Minimap:
	return main.get_node(PATH)

static func _own(main, suffix: String) -> Dictionary:
	for row: Dictionary in main.driver.current().view.buildings:
		if row.owner == main.local_player and row.kind.ends_with(suffix): return row
	return {}

static func _own_unit(main) -> int:
	var units = main.driver.current().view.units
	for i in units.size():
		if units.owner[i] == main.local_player and units.container[i] == -1: return units.id[i]
	return -1

static func _camera(main) -> Vector2:
	return main.get_node("Camera2D").position

static func _show_camera(main) -> void:
	_minimap(main).show_camera(main.visible_plane())

# A point well inside the map, away from the camera's start.
static func _far_point(main) -> Vector2:
	return main.map_size * Vector2(0.5, 0.4)

# The Barracks keeps the seat in the match, so the radar is off for the Headquarters alone.
static func _lose_headquarters(main, hq: Dictionary) -> void:
	Fixture.add_completed(main.driver.pump.live(), main.local_player, "usa_barracks", Vector2i(hq.origin[0], hq.origin[1] + 4))
	main.driver.pump.live().remove_object(hq.id)
	BaseScene.publish(main)

func test_minimap_layout_per_state(runner) -> bool:
	for size: Array in BaseScene.HUD_SIZES:
		var scene: Array = await _match(runner, size)
		var main = scene[1]
		var view: Rect2 = main.get_viewport().get_visible_rect()
		var minimap: Minimap = _minimap(main)
		var hq: Dictionary = _own(main, "command_center")
		runner.check(not hq.is_empty(), "MM1 fixture: the start has an own Headquarters at %s" % size[1])
		var states: Array = [["online", ""]]
		states.append(["low power", Minimap.LOW_POWER])
		states.append(["no Headquarters", Minimap.HQ_LOST])
		for state: Array in states:
			if state[0] == "low power":
				Fixture.add_completed(main.driver.pump.live(), main.local_player, "usa_defence", Vector2i(hq.origin[0] + 4, hq.origin[1]))
				BaseScene.publish(main)
			elif state[0] == "no Headquarters":
				_lose_headquarters(main, hq)
			BaseScene.select_own_unit(main)
			main._refresh()
			await HudTests._frames(runner)
			var at: String = "%s at %s" % [state[0], size[1]]
			var rect: Rect2 = minimap.get_global_rect()
			runner.check(rect == Rect2(0, view.end.y - 168.0, 168, 168), "MM1 %s: bottom left, 168 x 168, got %s" % [at, rect])
			runner.check(minimap.projection == MapProjection.B and minimap.dressed and minimap.map_area() == Rect2(0, 0, 168, 168), "MM1 %s: the upright diamond, dressed, over the whole 168 slot" % at)
			runner.check(minimap.reason == state[1], "MM1 %s: reason '%s', got '%s'" % [at, state[1], minimap.reason])
			var panel: Rect2 = HudTests._rect(main, "HUD/Hud/SelectionPanel")
			runner.check(absf(panel.position.x - 176.0) <= 0.5 and not panel.intersects(rect), "MM1 %s: the selection panel 8 right of the minimap, got %s" % [at, panel])
			var panels: Dictionary = BaseScene.hud_panels(main)
			runner.check(panels.has(PATH), "MM1 %s: the minimap is in the no-overlap list" % at)
			for path: String in panels:
				if path != PATH: runner.check(not rect.intersects(panels[path]), "MM1 %s: clear of %s %s" % [at, path, panels[path]])
			var offline: Control = minimap.get_node("Offline")
			runner.check(offline.is_visible_in_tree() != state[1].is_empty() and minimap.get_node("Dots").is_visible_in_tree() == state[1].is_empty(), "MM1 %s: the offline lines only when offline" % at)
			if state[1].is_empty(): continue
			var title: Label = offline.get_node("Title")
			var cause: Label = offline.get_node("Cause")
			runner.check(title.text == "RADAR OFFLINE" and cause.text == state[1] and HudTests._colour(cause) == HudTests._token("warn") and HudTests._colour(title) == HudTests._token("muted"), "MM1 %s: RADAR OFFLINE in muted over '%s' in warn, got '%s' '%s'" % [at, state[1], title.text, cause.text])
			runner.check(Array(minimap.draw_order) == ["offline", "borders"], "MM1 %s: the borders draw over the offline fill, got %s" % [at, minimap.draw_order])
			var area := Rect2(rect.position + Vector2(8, 8), Vector2(152, 152))
			for label: Label in [title, cause]:
				var text_width: float = label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x
				var box: Rect2 = label.get_global_rect()
				runner.check(area.encloses(box) and text_width <= 152.0, "MM1 %s: '%s' fits the 8 px inset text box, got %s, %.0f wide" % [at, label.text, box, text_width])
		_end(scene)
	return true

func test_dots_follow_the_fogged_view(runner) -> bool:
	var scene: Array = await _match(runner)
	var main = scene[1]
	var view: Dictionary = main.driver.current().view
	runner.check(view.has("fog"), "MM2 fixture: the match publishes a fogged view")
	await HudTests._frames(runner)
	# Dots redraw every few ticks, so draw exactly the captured view.
	_minimap(main).reset()
	_minimap(main).show_view(view, main.view_player, false)
	await runner.process_frame
	var drawn: Array = Array(_minimap(main).drawn_ids)
	var shown: Array = view.buildings.map(func(row: Dictionary) -> int: return row.id)
	for i in view.units.size():
		if view.units.container[i] == -1: shown.append(view.units.id[i])
	drawn.sort()
	shown.sort()
	runner.check(drawn == shown, "MM2 every dot is a row of the published view and every row has one, got %s against %s" % [drawn, shown])
	var hidden: Array = []
	var live: Dictionary = main.driver.pump.live().snapshot()
	for row: Dictionary in live.buildings + live.entities:
		if main._team_of(row.owner) != main._local_team() and not shown.has(row.id): hidden.append(row.id)
	runner.check(not hidden.is_empty(), "MM2 fixture: the fog hides some enemy objects")
	runner.check(hidden.all(func(id: int) -> bool: return not drawn.has(id)), "MM2 no dot for an enemy the fog hides, hidden %s" % [hidden])
	_end(scene)
	return true

static func _view(units: Array, buildings: Array, players: Array = [{"id": 1, "team": 1}, {"id": 2, "team": 1}, {"id": 3, "team": 2}]) -> Dictionary:
	return {"tick": 1, "map": {"size": [40, 40], "blocked_cells": []}, "players": players, "buildings": buildings, "sources": [], "units": ViewRows.from_units(units)}

static func _unit(id: int, owner: int, at: Vector2, container: int = -1, kind: String = "usa_tank") -> Dictionary:
	var row: Dictionary = {"id": id, "owner": owner, "kind": kind, "position": [at.x, at.y], "combat": {"tier": 0}}
	if container != -1: row.container_id = container
	return row

static func _building(id: int, owner: int, kind: String, origin: Vector2i, extra: Dictionary = {}) -> Dictionary:
	return {"id": id, "owner": owner, "kind": kind, "origin": [origin.x, origin.y], "completed": true}.merged(extra)

func _standalone(runner) -> Minimap:
	var minimap := Minimap.new()
	runner.root.add_child(minimap)
	# The build as played before p33-jobs, which these cases pin; the shipped look has its own fixture and MM28.
	minimap.set_look("A", "today", false)
	minimap.set_map(Vector2i(40, 40))
	return minimap

func test_draw_order_and_shapes(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var units: Array = [_unit(10, 3, Vector2(5, 5)), _unit(11, 1, Vector2(6, 6)), _unit(12, 2, Vector2(7, 7)), _unit(13, 1, Vector2(8, 8), 20)]
	var buildings: Array = [_building(20, 1, "usa_command_center", Vector2i(10, 10)), _building(21, 3, "usa_barracks", Vector2i(30, 30), {"ghost": true}), _building(22, 2, "usa_barracks", Vector2i(20, 20)), _building(23, 3, "usa_barracks", Vector2i(25, 5))]
	minimap.show_view(_view(units, buildings), 1, false)
	await runner.process_frame
	runner.check(Array(minimap.drawn_ids) == [21, 22, 12, 20, 11, 23, 10], "MM3 remembered, then ally, own and enemy on top, buildings under units, a passenger not drawn, got %s" % [minimap.drawn_ids])
	runner.check([Minimap.side(1, 1, {1: 1, 2: 1, 3: 2}), Minimap.side(2, 1, {1: 1, 2: 1, 3: 2}), Minimap.side(3, 1, {1: 1, 2: 1, 3: 2}), Minimap.side(3, 1, {1: 0, 3: 0})] == [Minimap.OWN, Minimap.ALLY, Minimap.ENEMY, Minimap.ENEMY], "MM3 own, same team, other team; team 0 has no allies")
	var cell: float = _cell_pixels(minimap)
	var wanted: Array = [["diamond", 7.0 * 1.4], ["diamond", 7.0 * 1.4 - 4.0], ["disc", 7.0], ["disc", 5.0], ["square", 3.0 * cell], ["square", 5.0], ["diamond", 7.0 * 1.4], ["diamond", 5.0 * 1.4]]
	runner.check(_marks_match(minimap, wanted), "MM3 marks sized by class: tanks 5 px, a 2x2 Barracks at the 7 px floor, a 3x3 Headquarters by its footprint (%.2f px), got %s" % [3.0 * cell, _marks(minimap)])
	minimap.free()
	return true

# The side of a square with one cell's area on the minimap.
static func _cell_pixels(minimap: Minimap) -> float:
	var x_axis: Vector2 = minimap.map_point(Vector2(1, 0)) - minimap.map_point(Vector2.ZERO)
	var y_axis: Vector2 = minimap.map_point(Vector2(0, 1)) - minimap.map_point(Vector2.ZERO)
	return sqrt(absf(x_axis.cross(y_axis)))

static func _marks(minimap: Minimap) -> Array:
	var names: Array[String] = ["square", "disc", "diamond", "hollow"]
	return range(minimap.drawn_shapes.size()).map(func(i: int) -> Array: return [names[minimap.drawn_shapes[i]], minimap.drawn_widths[i]])

static func _marks_match(minimap: Minimap, wanted: Array) -> bool:
	var drawn: Array = _marks(minimap)
	return drawn.size() == wanted.size() and range(wanted.size()).all(func(i: int) -> bool: return drawn[i][0] == wanted[i][0] and absf(drawn[i][1] - wanted[i][1]) < 1e-3)

func test_marker_sizes_by_class(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var units: Array = [_unit(10, 1, Vector2(5, 5), -1, RIFLE), _unit(11, 1, Vector2(6, 6)), _unit(12, 1, Vector2(7, 7), -1, "usa_collector"), _unit(13, 2, Vector2(8, 8), -1, RIFLE), _unit(14, 3, Vector2(9, 9), -1, RIFLE), _unit(15, 3, Vector2(10, 10))]
	var buildings: Array = [_building(20, 1, "usa_defence", Vector2i(20, 20)), _building(21, 1, "usa_command_center", Vector2i(25, 25)), _building(22, 3, "usa_command_center", Vector2i(30, 10)), _building(23, 3, "usa_command_center", Vector2i(10, 30), {"ghost": true})]
	minimap.show_view(_view(units, buildings), 1, false)
	await runner.process_frame
	var cell: float = _cell_pixels(minimap)
	runner.check(3.0 * cell > 7.0 and 3.0 * cell < 12.0, "MM20 fixture: a 3x3 footprint lies between the floor and the ceiling on a 40x40 map, got %.2f px" % (3.0 * cell))
	var hq: float = 3.0 * cell
	var wanted: Array = [["diamond", hq * 1.4], ["diamond", hq * 1.4 - 4.0], ["disc", 3.0], ["square", 7.0], ["square", hq], ["square", 3.0], ["square", 5.0], ["square", 5.0], ["diamond", hq * 1.4], ["diamond", 3.0 * 1.4], ["diamond", 5.0 * 1.4]]
	runner.check(Array(minimap.drawn_ids) == [23, 13, 20, 21, 10, 11, 12, 22, 14, 15], "MM20 fixture: draw order, got %s" % [minimap.drawn_ids])
	runner.check(_marks_match(minimap, wanted), "MM20 infantry 3 px, vehicles and the Supply Helicopter 5 px, a 1x1 building at the 7 px floor, a 3x3 by its footprint; square own, disc ally, diamond enemy and remembered; got %s" % [_marks(minimap)])
	var marks: Array = _marks(minimap)
	runner.check(marks[0] == marks[8], "MM20 a remembered building is as large as a seen one, got %s and %s" % [marks[0], marks[8]])
	var small: Dictionary = _view([], [buildings[1], buildings[2], buildings[3]])
	small.map.size = [10, 10]
	minimap.reset()
	minimap.show_view(small, 1, false)
	await runner.process_frame
	runner.check(3.0 * _cell_pixels(minimap) > 12.0 and _marks_match(minimap, [["diamond", 12.0 * 1.4], ["diamond", 12.0 * 1.4 - 4.0], ["square", 12.0], ["diamond", 12.0 * 1.4]]), "MM20 on a 10x10 map buildings stop at the 12 px ceiling, remembered too, got %s" % [_marks(minimap)])
	minimap.free()
	return true

# Headless draw calls read 0, so batching is checked on the source: discs share one texture, no per-marker polygons or circles.
func test_dots_stay_batched(runner) -> bool:
	var source: String = FileAccess.get_file_as_string("res://scripts/presentation/minimap.gd")
	# Exports ship compiled scripts without source; the editor suites run the scan.
	if OS.has_feature("template") and source.is_empty():
		runner.check(ResourceLoader.exists("res://scripts/presentation/minimap.gd"), "MM21 an export ships the minimap compiled, without the source this scan reads")
		return true
	var start: int = source.find("func _draw_dots")
	var dots: String = source.substr(start, source.find("func _draw_overlay") - start)
	runner.check(start != -1 and not dots.is_empty(), "MM21 fixture: the dots code is found")
	for drawn: String in ["draw_circle(", "draw_polygon(", "draw_colored_polygon(", "draw_arc(", "draw_polyline(", "draw_line(", "draw_multiline("]:
		runner.check(not dots.contains(drawn), "MM21 the dots layer has no %s call" % drawn)
	runner.check(dots.count("draw_texture_rect(") == 1 and dots.contains("draw_texture_rect(disc_texture()"), "MM21 the one textured draw is the shared disc texture")
	runner.check(source.count("_dots.draw_") == dots.count("_dots.draw_"), "MM21 the dots layer draws only from its own code")
	return true

func _class_fixture(runner, marker_set: String, keyline: bool = false) -> Minimap:
	var minimap: Minimap = _standalone(runner)
	minimap.set_look(marker_set, "today", keyline)
	minimap.building_style = "hollow"
	var units: Array = [_unit(10, 1, Vector2(5, 5), -1, "usa_rifle_infantry"), _unit(11, 1, Vector2(6, 6), -1, "usa_light_vehicle"), _unit(12, 1, Vector2(7, 7), -1, "usa_heavy_tank"), _unit(13, 1, Vector2(8, 8), -1, "usa_collector"), _unit(14, 3, Vector2(9, 9), -1, "china_tank"), _unit(15, 3, Vector2(10, 10), -1, "china_rifle_infantry")]
	var buildings: Array = [_building(20, 1, "usa_defence", Vector2i(20, 20)), _building(21, 1, "usa_command_center", Vector2i(25, 25)), _building(22, 3, "usa_barracks", Vector2i(30, 10)), _building(23, 3, "usa_command_center", Vector2i(10, 30), {"ghost": true})]
	var view: Dictionary = _view(units, buildings)
	view.sources = [{"origin": [30, 5]}]
	minimap.show_view(view, 1, false)
	return minimap

func test_class_marker_sets(runner) -> bool:
	for marker_set: String in ["B", "B'"]:
		var minimap: Minimap = _class_fixture(runner, marker_set)
		await runner.process_frame
		var sizes: Dictionary = Minimap.MARKER_SETS[marker_set]
		var barracks: float = clampf(2.0 * _cell_pixels(minimap), 4.0, 7.0)
		var wanted: Array = [["diamond", 3.0], ["hollow", 7.0], ["hollow", 4.0], ["hollow", 7.0], ["hollow", barracks], ["square", sizes.vehicle], ["square", sizes.heavy], ["square", sizes.vehicle], ["disc", 2.0], ["square", sizes.heavy], ["disc", 2.0]]
		runner.check(Array(minimap.drawn_ids) == [23, 20, 21, 22, 11, 12, 13, 10, 14, 15], "MM22 %s supply, remembered, every side's buildings under every unit, own then enemy, dots over squares, got %s" % [marker_set, minimap.drawn_ids])
		runner.check(_marks_match(minimap, wanted), "MM22 %s shape says the class: infantry a 2 px dot, vehicle and Supply Helicopter %d px squares, tanks %d px, buildings hollow 4 to 7 px, remembered hollow, supply a 3 px diamond; got %s" % [marker_set, sizes.vehicle, sizes.heavy, _marks(minimap)])
		minimap.free()
	var dots: Minimap = _class_fixture(runner, "C")
	await runner.process_frame
	var mobile: Array = _marks(dots).filter(func(mark: Array) -> bool: return mark[0] != "hollow" and mark[0] != "diamond")
	runner.check(mobile.size() == 6 and mobile.all(func(mark: Array) -> bool: return mark == ["disc", 2.0]), "MM22 C draws every mobile unit as a 2 px dot, got %s" % [mobile])
	runner.check(Array(dots.drawn_ids) == [23, 20, 21, 22, 10, 11, 12, 13, 14, 15], "MM22 C keeps id order among the dots, got %s" % [dots.drawn_ids])
	runner.check([Minimap.mark_class("frc_builder"), Minimap.mark_class("china_light_vehicle"), Minimap.mark_class("frc_tank"), Minimap.mark_class("china_heavy_tank")] == ["infantry", "vehicle", "heavy", "heavy"], "MM22 classes: the Laborer is infantry, the light-vehicle slot a vehicle, each tank and heavy tank heavy")
	dots.free()
	return true

func test_enemy_keyline(runner) -> bool:
	var minimap: Minimap = _class_fixture(runner, "B", true)
	await runner.process_frame
	var marks: Array = _marks(minimap)
	var barracks: float = clampf(2.0 * _cell_pixels(minimap), 4.0, 7.0)
	var wanted: Array = [["hollow", barracks + 2.0], ["hollow", barracks]]
	var enemy_units: Array = [["square", 6.0], ["disc", 4.0], ["square", 4.0], ["disc", 2.0]]
	var near := func(got: Array, want: Array) -> bool: return got.size() == want.size() and range(want.size()).all(func(i: int) -> bool: return got[i][0] == want[i][0] and absf(got[i][1] - want[i][1]) < 1e-3)
	runner.check(marks.size() == 14 and near.call(marks.slice(4, 6), wanted) and near.call(marks.slice(10), enemy_units), "MM23 every enemy keyline (a dark copy 2 px wider) is drawn before any enemy fill of its layer, so a group keeps one rim, got %s" % [marks])
	runner.check(not marks.slice(0, 4).has(["square", 5.0]) and not marks.slice(6, 10).has(["square", 5.0]), "MM23 own and remembered marks have no keyline, got %s" % [marks])
	minimap.free()
	return true

func test_keyline_shares_the_centre_at_the_slot_edge(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	minimap.set_look("C", "grey", true)
	minimap.building_style = "plate"
	minimap.show_view(_view([_unit(14, 3, Vector2(0.1, 0.1), -1, "china_tank")], [_building(21, 1, "usa_command_center", Vector2i(20, 20)), _building(22, 3, "usa_barracks", Vector2i(0, 0))]), 1, false)
	await runner.process_frame
	var rects: Array = Array(minimap.drawn_rects)
	var centres: Array = rects.map(func(box: Rect2) -> Vector2: return box.get_center())
	runner.check(rects.size() == 5 and centres[1].is_equal_approx(centres[2]) and centres[3].is_equal_approx(centres[4]), "MM23 at the diamond's tip an enemy's rim and fill share one centre, got %s" % [rects])
	minimap.free()
	return true

func test_blink_redraws_only_on_change(runner) -> bool:
	var minimap: Minimap = _class_fixture(runner, "C")
	await runner.process_frame
	minimap.now_msec = func() -> int: return 1000
	minimap.pinged[10] = 1000
	minimap._process(0.0)
	await runner.process_frame
	var first: int = minimap.overlay_draws
	for frame: int in 3:
		minimap._process(0.0)
		await runner.process_frame
	runner.check(minimap.overlay_draws == first, "MM29 a blinking mark with no ring redraws nothing while its phase holds, got %d draws after %d" % [minimap.overlay_draws, first])
	minimap.now_msec = func() -> int: return 1000 + Minimap.PING_HALF_BLINK
	minimap._process(0.0)
	await runner.process_frame
	runner.check(minimap.overlay_draws == first + 1, "MM29 the blink's flip redraws once, got %d after %d" % [minimap.overlay_draws, first])
	var moved: Dictionary = minimap._view.duplicate()
	moved.tick = minimap._view.tick + Minimap.DOT_EVERY
	minimap.show_view(moved, 1, false)
	await runner.process_frame
	runner.check(minimap.overlay_draws == first + 2, "MM29 a dots redraw redraws the white marks with them, got %d after %d" % [minimap.overlay_draws, first])
	minimap.now_msec = func() -> int: return 1000 + Minimap.FLASH_MSEC
	minimap._process(0.0)
	await runner.process_frame
	runner.check(minimap.pinged.is_empty() and minimap.overlay_draws == first + 3, "MM29 the mark's expiry redraws once, got %d after %d" % [minimap.overlay_draws, first])
	minimap.free()
	return true

func test_building_styles(runner) -> bool:
	var wanted: Dictionary = {"hollow": ["hollow"], "plate": ["square"], "framed": ["square", "hollow"], "solid": ["square"]}
	for style: String in Minimap.BUILDING_STYLES:
		var minimap: Minimap = _class_fixture(runner, "C")
		minimap.building_style = style
		minimap._dots.queue_redraw()
		await runner.process_frame
		var names: Array = _marks(minimap).map(func(mark: Array) -> String: return mark[0])
		var per: Array = wanted[style]
		var buildings: Array = names.slice(2, 2 + 3 * per.size())
		runner.check(buildings == per + per + per, "MM26 %s: each of the three buildings drawn as %s, got %s" % [style, per, names])
		var first_unit: int = 2 + 3 * per.size()
		var unit_marks: Array = names.slice(first_unit)
		runner.check(unit_marks.size() == 6 and unit_marks.all(func(name: String) -> bool: return name == "disc"), "MM26 %s: every unit above every building, got %s" % [style, unit_marks])
		if style == "framed":
			var edge: Color = minimap.drawn_colours[3]
			runner.check(edge.get_luminance() < minimap.drawn_colours[first_unit].get_luminance() and edge.get_luminance() > minimap.drawn_colours[2].get_luminance(), "MM26 framed: the outline is dimmer than a unit and lighter than the plate, got #%s" % edge.to_html(false))
		if style == "plate":
			var plate: Color = minimap.drawn_colours[2]
			var ground: Color = Minimap.TERRAINS[minimap.terrain].ground
			var unit: Color = minimap.drawn_colours[first_unit]
			runner.check(plate.get_luminance() < ground.get_luminance() and ground.get_luminance() < unit.get_luminance(), "MM26 plate: building darker than the ground, unit lighter, got #%s / #%s / #%s" % [plate.to_html(false), ground.to_html(false), unit.to_html(false)])
		minimap.free()
	return true

func test_attacked_marks_blink_white(runner) -> bool:
	var minimap: Minimap = _class_fixture(runner, "C")
	minimap.now_msec = func() -> int: return 1000
	minimap.show_camera(Rect2(Vector2(0, 0), Vector2(1, 1)))
	var view: Dictionary = minimap._view
	minimap.ping_marks = false
	minimap.collect(_events([_shot(100, 15, 10)]), view, 1)
	runner.check(minimap.flashes.size() == 1 and minimap.ping_rects(1000).is_empty(), "MM27 with the marks off: the ring only, no white marks")
	minimap.ping_marks = true
	minimap.collect(_events([_shot(101, 15, 10)]), view, 1)
	var unit: Rect2 = minimap.marker_box(minimap.map_point(Vector2(5, 5)), Minimap.MARKER_SETS.C.infantry)
	runner.check(minimap.flashes.size() == 1 and minimap.ping_rects(1000) == [unit], "MM27 a hit the ring's bucket holds back still marks the Rifleman white, got %s" % [minimap.ping_rects(1000)])
	minimap.collect(_events([_shot(102, 10, 15)]), view, 1)
	runner.check(minimap.ping_rects(1000).size() == 1, "MM27 an enemy hit never marks")
	runner.check(minimap.ping_rects(1000 + Minimap.PING_HALF_BLINK).is_empty() and minimap.ping_rects(1000 + 2 * Minimap.PING_HALF_BLINK).size() == 1, "MM27 the mark blinks: off for the second half second, on again for the third")
	minimap.now_msec = func() -> int: return 1000 + Minimap.PING_HALF_BLINK
	minimap.collect(_events([_shot(102, 15, 10)]), view, 1)
	runner.check(minimap.ping_rects(1000 + Minimap.PING_HALF_BLINK).is_empty(), "MM27 a new hit keeps the shared blink: a unit under steady fire still blinks")
	minimap.collect(_events([_shot(102, 11, 12)]), view, 1)
	runner.check(not minimap.pinged.has(12) and minimap.pinged.size() == 1, "MM27 own fire never marks, got %s" % [minimap.pinged])
	var building: Dictionary = _building(21, 1, "usa_command_center", Vector2i(25, 25))
	minimap.collect(_events([{"type": "impact", "tick": 103, "attacker_id": 15, "point": [26.0, 26.0], "victims": [{"id": 21, "building": building}]}]), view, 1)
	var footprint: Rect2 = minimap.marker_box(minimap.map_point(Minimap.row_centre(building)), minimap.footprint_size("usa_command_center", minimap.cell_pixels()))
	runner.check(minimap.ping_rects(1000).has(footprint), "MM27 a building hit marks its whole footprint, got %s" % [minimap.ping_rects(1000)])
	var boarded: Dictionary = _view([_unit(10, 1, Vector2(5, 5), 11, "usa_rifle_infantry"), _unit(11, 1, Vector2(6, 6), -1, "usa_light_vehicle")], view.buildings)
	minimap.show_view(boarded, 1, false)
	runner.check(minimap.ping_rects(1000) == [footprint], "MM27 a marked unit that boards stops blinking with its dot, got %s" % [minimap.ping_rects(1000)])
	var last: int = minimap.pinged.values().max()
	minimap.now_msec = func() -> int: return last + Minimap.FLASH_MSEC
	minimap.flashes.clear()
	minimap._process(0.0)
	runner.check(minimap.pinged.is_empty(), "MM27 a mark stops %d ms after its latest hit, also with no ring left" % Minimap.FLASH_MSEC)
	minimap.pinged[10] = last
	minimap.reset()
	runner.check(minimap.pinged.is_empty(), "MM27 a reset clears the marks")
	minimap.free()
	return true

func test_default_look(runner) -> bool:
	var minimap := Minimap.new()
	var look: Array = [minimap.marker_set, minimap.terrain, minimap.building_style, minimap.keyline, minimap.ping_marks]
	runner.check(look == ["C", "grey", "plate", true, true], "MM28 the minimap ships the p33-jobs picks: dots on grey, plate buildings, enemy rim, white attacked marks, got %s" % [look])
	runner.check(is_equal_approx(minimap.get_node("Fog").brightness, 0.65), "MM28 the minimap's fog darkens to 65 %%, got %s" % minimap.get_node("Fog").brightness)
	minimap.free()
	return true

func test_minimap_terrains(runner) -> bool:
	var rows: Array = [".....", "#####", "#~###", "#####"]
	var grey: Dictionary = Minimap.TERRAINS.grey
	var image: Image = Minimap.ground_image(Vector2i(5, 4), rows, grey)
	var got: Array = [Vector2i(0, 0), Vector2i(3, 1), Vector2i(1, 2), Vector2i(3, 2), Vector2i(0, 3), Vector2i(1, 3)].map(func(cell: Vector2i) -> String: return image.get_pixelv(cell).to_html(false))
	var want: Array = [grey.ground, grey.cliff, grey.water, grey.cliff, grey.cliff, grey.cliff].map(func(colour: Color) -> String: return colour.to_html(false))
	runner.check(got == want, "MM24 grey: ground, water and one cliff colour, got %s" % [got])
	var red: Color = Palette.ENEMY_HUES[0][0]
	for name: String in Minimap.TERRAINS:
		var look: Dictionary = Minimap.TERRAINS[name]
		var lifted: Color = Minimap.legible(red, true, look)
		runner.check(Minimap.contrast(lifted, look.ground) >= 3.0 and Minimap.contrast(lifted, look.water) >= 3.0, "MM24 red lifts to 3:1 on %s ground and water, got #%s" % [name, lifted.to_html(false)])
	var minimap: Minimap = _standalone(runner)
	minimap.set_map(Vector2i(5, 4), rows)
	minimap.set_look("B", "grey", false)
	runner.check(_same(minimap.ground_texture().get_image().get_pixel(0, 0), grey.ground) and minimap.owner_colour(3) == Minimap.legible(Palette.owner_colors(3)[0], true, grey), "MM24 a terrain change redraws the ground and lifts the owner colours for it")
	minimap.free()
	return true

static func _shot(tick: int, attacker: int, target: int) -> Dictionary:
	return {"type": "shot", "tick": tick, "attacker_id": attacker, "target_id": target, "splash": false}

static func _events(list: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(list)
	return typed

func test_flash_dedupe(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	# Riflemen: their shots hit at once; a tank's shell only hits at its impact.
	var units: Array = [[1, 1, Vector2(3, 3)], [2, 1, Vector2(8, 8)], [3, 1, Vector2(15, 3)], [4, 2, Vector2(30, 30)], [5, 3, Vector2(4, 4)], [6, 3, Vector2(31, 31)], [7, 1, Vector2(35, 5)]].map(func(row: Array) -> Dictionary: return _unit(row[0], row[1], row[2], -1, RIFLE))
	var view: Dictionary = _view(units, [_building(40, 1, "usa_command_center", Vector2i(36, 36))])
	minimap.show_view(view, 1, false)
	runner.check(minimap.reason == "", "MM4 fixture: the radar is online")
	minimap.show_camera(Rect2(Vector2(0, 0), Vector2(1, 1)))
	minimap.collect(_events([_shot(100, 5, 1)]), view, 1)
	runner.check(minimap.flashes.size() == 1 and not minimap.flashes[0].ally, "MM4 an own unit hit off screen flashes amber, got %s" % [minimap.flashes])
	minimap.collect(_events([_shot(101, 5, 2)]), view, 1)
	runner.check(minimap.flashes.size() == 1, "MM4 a second hit in the same 10 x 10 bucket within 10 s does not flash")
	minimap.collect(_events([_shot(102, 5, 3)]), view, 1)
	runner.check(minimap.flashes.size() == 2, "MM4 a hit in another bucket flashes")
	minimap.collect(_events([_shot(399, 5, 1)]), view, 1)
	runner.check(minimap.flashes.size() == 2, "MM4 the same bucket at 299 ticks still waits")
	minimap.collect(_events([_shot(400, 5, 1)]), view, 1)
	runner.check(minimap.flashes.size() == 3, "MM4 the same bucket flashes again at 300 ticks (10 s)")
	minimap.collect(_events([_shot(500, 6, 4)]), view, 1)
	runner.check(minimap.flashes.size() == 4 and minimap.flashes[3].ally, "MM4 an ally's unit hit flashes in the ally colour")
	minimap.collect(_events([_shot(500, 1, 5)]), view, 1)
	runner.check(minimap.flashes.size() == 4, "MM4 an enemy hit never flashes")
	minimap.collect(_events([_shot(500, 4, 7)]), view, 1)
	runner.check(minimap.flashes.size() == 4, "MM4 a teammate's own fire never flashes")
	minimap.show_camera(Rect2(Vector2(-2000, -100), Vector2(4000, 2000)))
	minimap.collect(_events([_shot(600, 5, 7)]), view, 1)
	runner.check(minimap.flashes.size() == 4, "MM4 a hit inside the view rectangle does not flash")
	var building: Dictionary = _building(30, 1, "usa_barracks", Vector2i(20, 30))
	minimap.show_camera(Rect2(Vector2(0, 0), Vector2(1, 1)))
	minimap.collect(_events([{"type": "impact", "tick": 700, "attacker_id": 5, "point": [21.0, 31.0], "victims": [{"id": 30, "building": building}]}]), view, 1)
	runner.check(minimap.flashes.size() == 5 and minimap.flashes[4].at == Vector2(21, 31), "MM4 a building hit by a travelling shot flashes at its centre, got %s" % [minimap.flashes.back()])
	var faded: int = minimap.flashes[4].born + Minimap.FLASH_MSEC
	minimap.now_msec = func() -> int: return faded
	minimap._process(0.0)
	runner.check(minimap.flashes.is_empty(), "MM4 a flash fades after %d ms" % Minimap.FLASH_MSEC)
	_flash_waits_for_the_impact(runner, minimap)
	_flash_for_a_unit_the_hit_killed(runner, minimap)
	minimap.free()
	return true

# combat.gd _launch emits a `shot` when a shell leaves the barrel; the damage comes with the `impact`.
func _flash_waits_for_the_impact(runner, minimap: Minimap) -> void:
	var view: Dictionary = _view([_unit(1, 1, Vector2(3, 23)), _unit(2, 1, Vector2(23, 3)), _unit(5, 3, Vector2(4, 24))], [_building(40, 1, "usa_command_center", Vector2i(36, 36))])
	minimap.show_view(view, 1, false)
	var before: int = minimap.flashes.size()
	minimap.collect(_events([_shot(800, 5, 1)]), view, 1)
	runner.check(minimap.flashes.size() == before, "MM4 an enemy tank's shell does not flash when fired")
	minimap.collect(_events([{"type": "impact", "tick": 830, "attacker_id": 5, "target_id": 1, "point": [3.0, 23.0], "victims": [{"id": 1, "damage": 1}]}]), view, 1)
	runner.check(minimap.flashes.size() == before + 1 and minimap.flashes.back().at == Vector2(3, 23), "MM4 its impact on the own unit flashes, got %s" % [minimap.flashes])
	minimap.collect(_events([{"type": "shot", "tick": 840, "attacker_id": 99, "target_id": 2, "splash": false, "impact": true}]), view, 1)
	runner.check(minimap.flashes.size() == before + 1, "MM4 a hidden shooter's blast shot waits for its impact too")
	minimap.collect(_events([{"type": "shot", "tick": 840, "attacker_id": 99, "target_id": 2, "splash": false, "impact": false}]), view, 1)
	runner.check(minimap.flashes.size() == before + 2, "MM4 a hidden shooter's plain shot flashes at once")

# The pump publishes the view after the step, so a unit the hit killed is only in the view shown before it.
func _flash_for_a_unit_the_hit_killed(runner, minimap: Minimap) -> void:
	var before_hit: Dictionary = _view([_unit(1, 1, Vector2(23, 23), -1, RIFLE), _unit(5, 3, Vector2(24, 24), -1, RIFLE)], [_building(40, 1, "usa_command_center", Vector2i(36, 36))])
	minimap.show_view(before_hit, 1, false)
	var after_hit: Dictionary = _view([_unit(5, 3, Vector2(24, 24), -1, RIFLE)], [_building(40, 1, "usa_command_center", Vector2i(36, 36))])
	var count: int = minimap.flashes.size()
	minimap.collect(_events([_shot(900, 5, 1)]), after_hit, 1)
	runner.check(minimap.flashes.size() == count + 1 and minimap.flashes.back().at == Vector2(23, 23), "MM4 an own unit killed by the hit flashes where it stood, got %s" % [minimap.flashes])

func test_click_round_trip(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	for size: Vector2i in [Vector2i(40, 40), Vector2i(64, 48), Vector2i(128, 96)]:
		minimap.set_map(size)
		for world: Vector2 in [Vector2.ZERO, Vector2(size), Vector2(size.x, 0), Vector2(0, size.y), Vector2(size) * 0.3]:
			var point: Vector2 = minimap.map_point(world)
			runner.check(minimap.world_at(point).distance_to(world) < 1e-3 and minimap.map_area().grow(0.01).has_point(point), "MM5 %s: %s maps into the map area and back, got %s via %s" % [size, world, minimap.world_at(point), point])
	minimap.free()
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	var target: Vector2 = _far_point(main)
	var at: Vector2 = _minimap(main).get_global_rect().position + _minimap(main).map_point(target)
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_LEFT, true)
	runner.check(main.glide_seconds_left() > 0.0, "MM5 a click glides")
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_LEFT, false)
	main.glide_camera(1.0)
	_show_camera(main)
	var centre: Vector2 = _minimap(main).world_at(_minimap(main).camera_rect().get_center())
	runner.check(centre.distance_to(target) < 0.05 and _camera(main).distance_to(main._landing(target)) < 0.01, "MM5 after the glide the view rectangle centres on the clicked point, wanted %s, got %s" % [target, centre])
	_end(scene)
	return true

func test_drag_sets_the_camera_directly(runner) -> bool:
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	var minimap: Minimap = _minimap(main)
	var origin: Vector2 = minimap.get_global_rect().position
	SkirmishTests._push_button(port, origin + minimap.map_point(main.map_size * 0.5), MOUSE_BUTTON_LEFT, true)
	var target: Vector2 = _far_point(main)
	SkirmishTests._push_move(port, origin + minimap.map_point(target))
	runner.check(minimap.dragging() and main.glide_seconds_left() == 0.0 and _camera(main).distance_to(main._landing(target)) < 0.01, "MM6 a drag puts the camera on the pointer at once, no glide, got %s want %s" % [_camera(main), main._landing(target)])
	SkirmishTests._push_button(port, origin + minimap.map_point(target), MOUSE_BUTTON_LEFT, false)
	runner.check(not minimap.dragging(), "MM6 the release ends the drag")
	_end(scene)
	return true

func test_right_click_is_consumed(runner) -> bool:
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	var unit: int = _own_unit(main)
	main.orders.selected_ids.assign([unit])
	main._refresh()
	var gestures: int = main.orders.gestures
	var camera: Vector2 = _camera(main)
	var at: Vector2 = _minimap(main).get_global_rect().get_center()
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_RIGHT, true)
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_RIGHT, false)
	runner.check(main.orders.gestures == gestures and main.orders.selected_ids == ([unit] as Array[int]) and _camera(main) == camera and main.glide_seconds_left() == 0.0, "MM7 a right-click on the minimap orders nothing and moves nothing")
	SkirmishTests._push_button(port, Vector2(700, 300), MOUSE_BUTTON_RIGHT, true)
	SkirmishTests._push_button(port, Vector2(700, 300), MOUSE_BUTTON_RIGHT, false)
	runner.check(main.orders.gestures == gestures + 1, "MM7 fixture: the same right-click on the ground orders a move")
	_end(scene)
	return true

func test_click_keeps_armed_modes(runner) -> bool:
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	var minimap: Minimap = _minimap(main)
	var units = main.driver.current().view.units
	var builder: int = -1
	for i in units.size():
		if units.owner[i] == main.local_player and units.kinds[units.kind[i]].ends_with("_builder"): builder = units.id[i]
	runner.check(builder != -1, "MM8 fixture: an own builder")
	var near: Vector2 = Vector2(units.x[units.index_of(builder)], units.y[units.index_of(builder)])
	var tank: int = main.driver.pump.live().spawn(main.local_player, near + Vector2(2, 2), "usa_tank")
	BaseScene.publish(main)
	main.orders.selected_ids.assign([builder])
	main._refresh()
	main.orders._enter_placement("usa_power_plant")
	runner.check(main.orders._placement_kind == "usa_power_plant", "MM8 fixture: placement armed")
	HudTests._click_in(port, minimap.get_global_rect().position + minimap.map_point(_far_point(main)))
	runner.check(main.orders._placement_kind == "usa_power_plant" and main.glide_seconds_left() > 0.0, "MM8 a minimap click in placement moves the camera and keeps the placement")
	main.orders._clear_placement()
	main.glide_camera(1.0)
	runner.check(tank != -1, "MM8 fixture: an own tank")
	main.orders.selected_ids.assign([tank])
	main._refresh()
	main.orders.arm_attack_move()
	var gestures: int = main.orders.gestures
	HudTests._click_in(port, minimap.get_global_rect().position + minimap.map_point(main.map_size * 0.6))
	runner.check(main.orders._attack_move_mode and main.orders.gestures == gestures and main.glide_seconds_left() > 0.0, "MM8 a minimap click with attack-move armed moves the camera, keeps the mode and sends no order")
	_end(scene)
	return true

func test_edge_scroll_over_the_minimap(runner) -> bool:
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	main.centre_camera(main.map_size * 0.5)
	main.glide_camera(1.0)
	var view: Rect2 = main.get_viewport().get_visible_rect()
	var edge := Vector2(1, view.end.y - 84.0)
	runner.check(main.hud.blocks(edge), "MM9 fixture: the left edge point lies on the minimap")
	SkirmishTests._push_move(port, edge)
	var before: Vector2 = _camera(main)
	main.edge_scroll(0.016)
	runner.check(_camera(main).x < before.x, "MM9 the left edge over the minimap pans left, as over every panel (ES1)")
	SkirmishTests._push_button(port, edge, MOUSE_BUTTON_LEFT, true)
	runner.check(_minimap(main).dragging() and main.edge_direction() == Vector2.ZERO, "MM9 a held minimap drag pauses edge scroll")
	SkirmishTests._push_button(port, edge, MOUSE_BUTTON_LEFT, false)
	runner.check(main.edge_direction().x < 0.0, "MM9 the release resumes it")
	_end(scene)
	return true

func test_offline_swallows_the_mouse(runner) -> bool:
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	_lose_headquarters(main, _own(main, "command_center"))
	var unit: int = _own_unit(main)
	main.orders.selected_ids.assign([unit])
	main._refresh()
	await HudTests._frames(runner)
	var minimap: Minimap = _minimap(main)
	runner.check(minimap.reason == Minimap.HQ_LOST, "MM10 fixture: offline without a Headquarters")
	var camera: Vector2 = _camera(main)
	var gestures: int = main.orders.gestures
	HudTests._click_in(port, minimap.get_global_rect().get_center())
	SkirmishTests._push_button(port, minimap.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT, true)
	SkirmishTests._push_button(port, minimap.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT, false)
	runner.check(_camera(main) == camera and main.glide_seconds_left() == 0.0 and not minimap.dragging(), "MM10 an offline minimap moves nothing")
	runner.check(main.orders.selected_ids == ([unit] as Array[int]) and main.orders.gestures == gestures, "MM10 no click falls through to the ground: the selection holds and no order goes out")
	_end(scene)
	return true

func test_overlay_redraws_without_a_new_view(runner) -> bool:
	var scene: Array = await _match(runner)
	var main = scene[1]
	var minimap: Minimap = _minimap(main)
	var overlay: int = minimap.overlay_draws
	main.grab_camera(Vector2(200, 0))
	main._process(0.016)
	await runner.process_frame
	runner.check(minimap.overlay_draws > overlay, "MM11 a camera move redraws the view rectangle the next frame")
	var dots: int = minimap.dot_draws
	minimap.flashes.append({"at": main.map_size * 0.5, "ally": false, "born": minimap.now_msec.call()})
	overlay = minimap.overlay_draws
	await runner.process_frame
	await runner.process_frame
	runner.check(minimap.overlay_draws >= overlay + 2, "MM11 a live flash redraws every frame, got %d draws in 2 frames" % (minimap.overlay_draws - overlay))
	runner.check(minimap.dot_draws == dots, "MM11 the dots wait for the next view, got %d against %d" % [minimap.dot_draws, dots])
	_end(scene)
	return true

# On a map with water, such as Breakwater's sea, dots sit on water as well as ground, seen and under the minimap fog.
static func _backgrounds(water: bool) -> Array[Color]:
	var dim: float = Minimap.FOG_BRIGHTNESS
	var backs: Array[Color] = [Minimap.GROUND, Minimap.fogged_ground()]
	if water: backs.append_array([Palette.WATER, Color(Palette.WATER.r * dim, Palette.WATER.g * dim, Palette.WATER.b * dim)])
	return backs

static func _worst(colour: Color, water: bool) -> float:
	return _backgrounds(water).map(func(back: Color) -> float: return Minimap.contrast(colour, back)).min()

static func _dot_colours() -> Array[Color]:
	var colours: Array[Color] = []
	for bright: bool in [false, true]:
		for owner_id in range(1, 9): colours.append(Palette.owner_colors(owner_id, bright)[0])
	for pair: Array in Palette.team_colours([3, 4]).values(): colours.append_array(pair)
	for family: Array in Palette.ALLY_HUES + Palette.ENEMY_HUES: colours.append_array(family)
	return colours

func test_dot_colours_read_on_the_ground(runner) -> bool:
	for water: bool in [false, true]:
		var where: String = "ground and water" if water else "ground"
		for colour: Color in _dot_colours():
			var shown: Color = Minimap.legible(colour, water)
			runner.check(_worst(shown, water) >= 3.0, "MM12 %s reads at 3:1 or more on %s, seen and fogged, got %.2f" % [colour.to_html(false), where, _worst(shown, water)])
			if _worst(colour, water) >= 3.0: runner.check(shown == colour, "MM12 %s already reads on %s and stays as the world draws it" % [colour.to_html(false), where])
		for colour: Color in [Color("d6120c"), Color("7242fe")]:
			var steps: Array = range(1, 21).filter(func(k: int) -> bool: return Minimap.legible(colour, water) == colour.lerp(Color.WHITE, k * 0.05))
			runner.check(steps.size() == 1 and _worst(colour.lerp(Color.WHITE, (steps[0] - 1) * 0.05), water) < 3.0, "MM12 %s is lifted on %s in 5 %% steps, the first that reads, got steps %s" % [colour.to_html(false), where, steps])
	runner.check(absf(Minimap.contrast(Color("d6120c"), Minimap.GROUND) - 2.37) < 0.01 and Minimap.legible(Color("d6120c")) != Color("d6120c"), "MM12 palette A red (2.37:1) is lifted")
	runner.check(Minimap.legible(Color("d6120c")).to_html(false) == "e04d49", "MM12 on a land map red keeps the ground-only lift #e04d49, got #%s" % Minimap.legible(Color("d6120c")).to_html(false))
	runner.check(Minimap.legible(Color("d6120c"), true).to_html(false) == "ed9492", "MM12 on a map with water red lifts further, to #ed9492, got #%s" % Minimap.legible(Color("d6120c"), true).to_html(false))
	return true

func test_offline_reasons(runner) -> bool:
	var hq := _building(1, 1, "usa_command_center", Vector2i(2, 2))
	var low: Array = [{"id": 1, "team": 1, "power_supply": 0, "power_demand": 3}]
	var fine: Array = [{"id": 1, "team": 1, "power_supply": 5, "power_demand": 3}]
	runner.check(Minimap.offline_reason(_view([], [hq], fine), 1) == "", "MM13 a Headquarters with enough power: online")
	runner.check(Minimap.offline_reason(_view([], [hq], low), 1) == Minimap.LOW_POWER, "MM13 demand over supply: Low power")
	runner.check(Minimap.offline_reason(_view([], [], low), 1) == Minimap.HQ_LOST, "MM13 no Headquarters and low power: Headquarters lost wins")
	runner.check(Minimap.offline_reason(_view([], [hq.merged({"completed": false}, true)], fine), 1) == Minimap.HQ_LOST, "MM13 a Headquarters still under construction does not count")
	runner.check(Minimap.offline_reason(_view([], [_building(2, 2, "usa_command_center", Vector2i(2, 2))], fine), 1) == Minimap.HQ_LOST, "MM13 an ally's Headquarters does not count")
	var frc: Array = [{"id": 1, "team": 1, "power_supply": 0, "power_demand": 0}]
	runner.check(Minimap.offline_reason(_view([], [_building(1, 1, "frc_command_center", Vector2i(2, 2))], frc), 1) == "", "MM13 FRC has no power, so only the Headquarters counts")
	runner.check(Minimap.offline_reason(_view([], [_building(1, 1, "china_command_center", Vector2i(2, 2))], fine), 1) == "", "MM13 China's Headquarters counts")
	var setup: Dictionary = _view([], [], fine).merged({"match": {"status": "setup"}})
	runner.check(Minimap.offline_reason(setup, 1) == "", "MM13 during the online faction setup no seat has a Headquarters yet: no reason, got '%s'" % Minimap.offline_reason(setup, 1))
	return true

static func _same(a: Color, b: Color) -> bool:
	return a.to_html(false) == b.to_html(false)

func test_water_on_the_ground(runner) -> bool:
	var image: Image = Minimap.ground_image(Vector2i(4, 2), ["~.#~", ".~"])
	var got: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)].map(func(cell: Vector2i) -> String: return image.get_pixelv(cell).to_html(false))
	var want: Array = [Palette.WATER, Minimap.GROUND, Minimap.CLIFF, Palette.WATER, Minimap.GROUND, Palette.WATER, Minimap.GROUND].map(func(colour: Color) -> String: return colour.to_html(false))
	runner.check(got == want, "MM14 water cells take the palette water, open ground and cliffs keep theirs, a short row is open ground, got %s" % [got])
	return true

# The ally-bots lane's family hues, every shade a side of four or more reaches.
func test_family_colours_read_on_the_ground(runner) -> bool:
	var teams: Array[int] = [1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2]
	for bright: bool in [false, true]:
		var minimap: Minimap = _standalone(runner)
		minimap.set_map(Vector2i(40, 40), ["~"])
		minimap.show_view(_view([], [], [{"id": 1, "team": 1}]), 1, bright)
		var before: Color = minimap.owner_colour(2)
		Palette.set_relation_colours(1, teams)
		for owner_id in range(1, teams.size() + 1):
			var world: Color = Palette.owner_colors(owner_id, bright)[0]
			var shown: Color = minimap.owner_colour(owner_id)
			for back: Color in _backgrounds(true):
				runner.check(shown == Minimap.legible(world, true) and Minimap.contrast(shown, back) >= 3.0, "MM15 P%d %s draws its world colour %s lifted to 3:1 on #%s, got %s at %.2f" % [owner_id, "bright" if bright else "base", world.to_html(false), back.to_html(false), shown.to_html(false), Minimap.contrast(shown, back)])
			if _worst(world, true) >= 3.0: runner.check(shown == world, "MM15 P%d %s already reads and stays as the world draws it" % [owner_id, world.to_html(false)])
		runner.check(minimap.owner_colour(2) != before and _same(Palette.owner_colors(2, bright)[0], Palette.ALLY_HUES[0][1 if bright else 0]), "MM15 the family colours replace the cached slot colour at once")
		Palette.clear_team_colours()
		minimap.free()
	return true

# Owner's match 1: you and an ally bot against two bots on Breakwater, offline.
func test_ally_bot_offline_on_breakwater(runner) -> bool:
	var allies = AllyTests.new()
	var before: Array = allies._statics()
	var main = await allies._scene(runner, {1: "usa", 2: "china", 3: "frc", 4: "usa"}, [1, 1, 2, 2] as Array[int], "breakwater")
	main.set_process(true)
	await HudTests._frames(runner)
	var minimap: Minimap = _minimap(main)
	var view: Dictionary = main.driver.current().view
	var ally: Array = view.buildings.filter(func(row: Dictionary) -> bool: return row.owner == 2 and not row.has("ghost")).map(func(row: Dictionary) -> int: return row.id)
	for i in view.units.size():
		if view.units.owner[i] == 2 and view.units.container[i] == -1: ally.append(view.units.id[i])
	var drawn: Array = Array(minimap.drawn_ids)
	runner.check(not ally.is_empty() and Minimap.side(2, main.local_player, Minimap.teams_of(view)) == Minimap.ALLY, "MM16 fixture: the ally bot's base is in your view and on your side")
	var built: Array = ally.filter(func(id: int) -> bool: return view.units.index_of(id) == -1)
	var walking: Array = ally.slice(built.size())
	var buildings: int = view.buildings.size()
	runner.check(view.buildings.all(func(row: Dictionary) -> bool: return not row.has("ghost")) and drawn.slice(0, built.size()) == built and drawn.slice(buildings, buildings + walking.size()) == walking, "MM16 the ally bot's buildings are drawn first, and its units first above every building, got %s against %s" % [drawn, ally])
	var look: Dictionary = Minimap.TERRAINS[minimap.terrain]
	runner.check(minimap.owner_colour(2) == Minimap.legible(Palette.ALLY_HUES[0][0], true, look) and minimap.owner_colour(3) == Minimap.legible(Palette.ENEMY_HUES[0][0], true, look), "MM16 the ally bot is its cool family hue and the enemy its warm one")
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/breakwater.json")).cells
	var ground: Image = minimap.ground_texture().get_image()
	var wet: int = 0
	var wrong: Array = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != "~": continue
			wet += 1
			if not _same(ground.get_pixel(x, y), look.water) and wrong.size() < 5: wrong.append(Vector2i(x, y))
	runner.check(wet > 0 and wrong.is_empty(), "MM16 every one of Breakwater's %d water cells is water on the minimap, wrong at %s" % [wet, wrong])
	main.free()
	allies._restore(before)
	return true

func test_fogged_ground_keeps_the_map(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var fog = minimap.get_node("Fog")
	runner.check(is_equal_approx(fog.brightness, Minimap.FOG_BRIGHTNESS), "MM17 the minimap fog uses its own brightness, got %.2f" % fog.brightness)
	var fogged: Color = Minimap.fogged_ground()
	runner.check(Minimap.contrast(Minimap.GROUND, fogged) >= 1.1, "MM17 seen and fogged ground stay apart, got %.2f" % Minimap.contrast(Minimap.GROUND, fogged))
	# Fog only darkens, so a dot lighter than every background it sits on reads at least as well fogged as seen.
	for water: bool in [false, true]:
		for colour: Color in _dot_colours():
			var shown: Color = Minimap.legible(colour, water)
			for back: Color in _backgrounds(water):
				runner.check(Minimap.luminance(shown) > Minimap.luminance(back), "MM17 %s lifted from %s is lighter than #%s" % [shown.to_html(false), colour.to_html(false), back.to_html(false)])
	runner.check(Minimap.remembered_colours(Color.RED)[1] == fogged, "MM17 a remembered building's inner diamond is fogged ground, got %s" % [Minimap.remembered_colours(Color.RED)])
	minimap.free()
	return true

func test_out_seat_follows_the_team(runner) -> bool:
	var players: Array = [{"id": 1, "team": 1, "power_supply": 0, "power_demand": 0, "alive": false}, {"id": 2, "team": 1, "alive": true}, {"id": 3, "team": 2, "alive": true}]
	var ally_hq := _building(2, 2, "usa_command_center", Vector2i(2, 2))
	var enemy_hq := _building(3, 3, "usa_command_center", Vector2i(30, 30))
	var ongoing: Dictionary = _view([_unit(10, 2, Vector2(5, 5))], [ally_hq, enemy_hq], players).merged({"match": {"status": "ongoing"}})
	runner.check(Minimap.offline_reason(ongoing, 1) == "", "MM18 an out seat whose ally plays on sees the team's radar")
	var won: Dictionary = ongoing.merged({"match": {"status": "won"}}, true)
	runner.check(Minimap.offline_reason(won, 1) == Minimap.HQ_LOST, "MM18 after the match the out seat's radar stays off")
	var still_in: Array = players.duplicate(true)
	still_in[0].alive = true
	var alive: Dictionary = _view([], [ally_hq, enemy_hq], still_in).merged({"match": {"status": "ongoing"}})
	runner.check(Minimap.offline_reason(alive, 1) == Minimap.HQ_LOST, "MM18 a seat the simulation keeps alive without its Headquarters: Headquarters lost")
	var minimap: Minimap = _standalone(runner)
	minimap.show_view(ongoing, 1, false)
	await runner.process_frame
	runner.check(minimap.reason == "" and minimap.get_node("Dots").visible and not minimap.get_node("Offline").visible, "MM18 the minimap shows the team's dots, got reason '%s'" % minimap.reason)
	runner.check(Array(minimap.drawn_ids).has(10), "MM18 the ally's unit has a dot")
	minimap.free()
	return true

func test_lift_follows_the_map_water(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var red: Color = Palette.owner_colors(2)[0]
	runner.check(Minimap.legible(red) != Minimap.legible(red, true), "MM19 fixture: water changes the red's lift")
	minimap.show_view(_view([], [], [{"id": 1, "team": 1}]), 1, false)
	runner.check(minimap.owner_colour(2) == Minimap.legible(red), "MM19 a land map lifts for the ground only, got #%s" % minimap.owner_colour(2).to_html(false))
	minimap.set_map(Vector2i(40, 40), [".~"])
	runner.check(minimap.owner_colour(2) == Minimap.legible(red, true), "MM19 a map with water recomputes the cached colour, got #%s" % minimap.owner_colour(2).to_html(false))
	minimap.set_map(Vector2i(40, 40), ["..#"])
	runner.check(minimap.owner_colour(2) == Minimap.legible(red), "MM19 back on land the cache drops the water lift, got #%s" % minimap.owner_colour(2).to_html(false))
	minimap.free()
	return true

# A release the minimap never gets (focus lost, menu or card over the match) must not leave the drag held.
func test_lost_release_ends_the_drag(runner) -> bool:
	var scene: Array = await _match(runner)
	var port: SubViewport = scene[0]
	var main = scene[1]
	var minimap: Minimap = _minimap(main)
	var at: Vector2 = minimap.get_global_rect().position + minimap.map_point(main.map_size * 0.5)
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_LEFT, true)
	runner.check(minimap.dragging(), "MM16 fixture: the press starts a drag")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	runner.check(not minimap.dragging(), "MM16 losing focus ends the drag")
	main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	SkirmishTests._push_button(port, at, MOUSE_BUTTON_LEFT, true)
	main._pause.open()
	main._process(0.016)
	runner.check(not minimap.dragging(), "MM16 the open menu ends the drag")
	main._pause.close()
	var camera: Vector2 = _camera(main)
	SkirmishTests._push_move(port, minimap.get_global_rect().position + minimap.map_point(_far_point(main)))
	runner.check(_camera(main) == camera, "MM16 hovering after the lost release moves no camera, got %s from %s" % [_camera(main), camera])
	_end(scene)
	return true

func test_dots_redraw_every_sixth_tick(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var view: Dictionary = _view([_unit(10, 1, Vector2(5, 5)), _unit(11, 3, Vector2(9, 9))], [_building(20, 1, "usa_command_center", Vector2i(20, 20))])
	runner.check(await _dot_redraws(runner, minimap, view, [1, 2, 3, 4, 5, 6, 7, 8, 12, 13]) == [1, 7, 13], "MM17 one view per tick: dots redraw at ticks 1, 7 and 13")
	runner.check(Array(minimap.drawn_ids) == [20, 10, 11], "MM17 a redraw draws the view's dots, got %s" % [minimap.drawn_ids])
	minimap.reset()
	runner.check(await _dot_redraws(runner, minimap, view, [1, 3, 5, 7]) == [1, 7], "MM17 a catch-up drain that skips ticks still redraws 6 ticks on")
	minimap.reset()
	runner.check(await _dot_redraws(runner, minimap, view, [1, 2, 3, 4, 4, 4]) == [1, 4], "MM17 a tick shown again redraws once, so a frozen screen ends on its last tick")
	runner.check(await _dot_redraws(runner, minimap, view, [10, 0]) == [10, 0], "MM17 a tick going back (a new match) redraws at once")
	minimap.free()
	return true

# The ticks whose view redrew the dots, one view per frame.
func _dot_redraws(runner, minimap: Minimap, view: Dictionary, ticks: Array) -> Array:
	var redrawn: Array = []
	for tick: int in ticks:
		var dots: int = minimap.dot_draws
		minimap.show_view(view.merged({"tick": tick}, true), 1, false)
		await runner.process_frame
		if minimap.dot_draws > dots: redrawn.append(tick)
	return redrawn

func test_overlay_redraws_every_frame(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	minimap.show_view(_view([_unit(10, 1, Vector2(5, 5))], [_building(20, 1, "usa_command_center", Vector2i(20, 20))]), 1, false)
	await runner.process_frame
	for shown in range(2, 5):
		var overlay: int = minimap.overlay_draws
		minimap.show_camera(Rect2(shown * 64.0, 0.0, 640.0, 360.0))
		await runner.process_frame
		runner.check(minimap.overlay_draws > overlay, "MM17 a camera move redraws the view rectangle without a flash, frame %d" % shown)
	minimap.flashes.append({"at": Vector2(20, 20), "ally": false, "born": minimap.now_msec.call()})
	for frame in 2:
		var overlay: int = minimap.overlay_draws
		await runner.process_frame
		runner.check(minimap.overlay_draws > overlay, "MM17 a live flash redraws the overlay without a camera move, frame %d" % frame)
	minimap.free()
	return true

func test_reset_redraws_the_next_view(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var before: Dictionary = _view([_unit(10, 1, Vector2(5, 5)), _unit(11, 3, Vector2(9, 9))], [_building(20, 1, "usa_command_center", Vector2i(20, 20))])
	for tick in [1, 2, 3]:
		minimap.show_view(before.merged({"tick": tick}, true), 1, false)
		await runner.process_frame
	var dots: int = minimap.dot_draws
	minimap.reset()
	minimap.show_view(_view([_unit(30, 1, Vector2(15, 15))], [_building(31, 1, "usa_command_center", Vector2i(30, 30))]).merged({"tick": 4}, true), 1, false)
	await runner.process_frame
	runner.check(Array(minimap.drawn_ids) == [31, 30] and minimap.dot_draws == dots + 1, "MM18 after a reset the next view's dots draw at once, got %s after %d redraws" % [minimap.drawn_ids, minimap.dot_draws - dots])
	minimap.free()
	return true

const PROJECTION_SIZES: Array[Vector2i] = [Vector2i(40, 40), Vector2i(81, 108), Vector2i(140, 141), Vector2i(194, 187)]
const PROJECTION_AXES: Array = [[Vector2(2, 1), Vector2(-2, 1)], [Vector2(1, 1), Vector2(-1, 1)], [Vector2(1, 0), Vector2(0, 1)]]

static func _projection_label(shape: int, dressed: bool, size: Vector2i) -> String:
	return "%s%s %s" % ["ABC"[shape], " dressed" if dressed else "", size]

static func _close(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < 1e-3

static func _nearest_on_outline(point: Vector2, outline: PackedVector2Array) -> Vector2:
	var best: Vector2 = outline[0]
	for i in outline.size():
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(point, outline[i], outline[(i + 1) % outline.size()])
		if point.distance_to(on) < point.distance_to(best): best = on
	return best

func test_projections(runner) -> bool:
	var minimap: Minimap = _standalone(runner)
	var slot := Rect2(0, 0, Minimap.SLOT, Minimap.SLOT)
	for shape: int in [MapProjection.A, MapProjection.B, MapProjection.C]:
		for dressed: bool in [false, true]:
			minimap.set_projection(shape, dressed)
			for size: Vector2i in PROJECTION_SIZES:
				minimap.set_map(size)
				var label: String = _projection_label(shape, dressed, size)
				_projection_shape(runner, minimap, shape, dressed, size, label)
				_projection_round_trip(runner, minimap, size, label)
				_projection_corner_clicks(runner, minimap, shape, size, slot, label)
				_projection_camera_box(runner, minimap, shape, dressed, size, label)
				var fog: Node2D = minimap.get_node("Fog")
				for world: Vector2 in [Vector2.ZERO, Vector2(size), Vector2(size) * Vector2(0.7, 0.2)]:
					runner.check(_close(fog.transform * Iso.world_to_plane(world), minimap.map_point(world)), "MP2 %s: the fog covers the ground at %s" % [label, world])
				for corner: Vector2 in MapProjection.corners(Rect2(Vector2.ZERO, Vector2(size))):
					var at: Vector2 = minimap.keep_inside(minimap.map_point(corner), Minimap.FLASH_REACH)
					runner.check(slot.encloses(Rect2(at - Vector2.ONE * Minimap.FLASH_REACH, Vector2.ONE * Minimap.FLASH_REACH * 2.0)), "MP5 %s: a flash at the tip %s stays inside the slot, got %s" % [label, corner, at])
				var middle: Vector2 = minimap.map_point(Vector2(size) / 2.0)
				runner.check(minimap.keep_inside(middle, Minimap.FLASH_REACH) == middle, "MP5 %s: a mark inside the map is not moved" % label)
	minimap.set_projection(MapProjection.DEFAULT, MapProjection.DRESSED)
	minimap.set_map(Vector2i(40, 40))
	runner.check(MapProjection.DEFAULT == MapProjection.B and MapProjection.DRESSED and minimap.map_area() == Rect2(0, 0, Minimap.SLOT, Minimap.SLOT), "MP1 the default is the owner's pick, B dressed over the whole slot")
	minimap.free()
	return true

func _projection_shape(runner, minimap: Minimap, shape: int, dressed: bool, size: Vector2i, label: String) -> void:
	var area: Rect2 = minimap.map_area()
	var wanted := Rect2(0, 0, Minimap.SLOT, Minimap.SLOT) if dressed else Rect2(Minimap.PAD, Minimap.PAD, Minimap.SLOT - 2.0 * Minimap.PAD, Minimap.SLOT - 2.0 * Minimap.PAD)
	runner.check(area == wanted, "MP1 %s: the map area is %s, got %s" % [label, wanted, area])
	var outline := PackedVector2Array()
	for corner: Vector2 in MapProjection.corners(Rect2(Vector2.ZERO, Vector2(size))): outline.append(minimap.map_point(corner))
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for at: Vector2 in outline: bounds = bounds.expand(at)
	var fills: bool = absf(bounds.size.x - area.size.x) < 1e-3 or absf(bounds.size.y - area.size.y) < 1e-3
	runner.check(fills and area.grow(1e-3).encloses(bounds) and _close(bounds.get_center(), area.get_center()), "MP1 %s: the map fills its area and is centred, got %s in %s" % [label, bounds, area])
	var x_axis: Vector2 = minimap.map_point(Vector2(1, 0)) - minimap.map_point(Vector2.ZERO)
	var y_axis: Vector2 = minimap.map_point(Vector2(0, 1)) - minimap.map_point(Vector2.ZERO)
	var axes: Array = PROJECTION_AXES[shape]
	runner.check(x_axis.normalized().distance_to(axes[0].normalized()) < 1e-4 and y_axis.normalized().distance_to(axes[1].normalized()) < 1e-4, "MP1 %s: the cell axes run along %s, got %s and %s" % [label, axes, x_axis, y_axis])
	if shape != MapProjection.A: runner.check(absf(x_axis.length() - y_axis.length()) < 1e-4, "MP1 %s: one cell is as long on both axes" % label)
	if shape != MapProjection.C:
		var up: Vector2 = minimap.map_point(Vector2(size) / 2.0 + Iso.plane_to_world(Vector2(0, -32))) - minimap.map_point(Vector2(size) / 2.0)
		runner.check(absf(up.x) < 1e-4 and up.y < 0.0, "MP1 %s: up on the screen is up on the minimap, got %s" % [label, up])

func _projection_round_trip(runner, minimap: Minimap, size: Vector2i, label: String) -> void:
	for world: Vector2 in [Vector2.ZERO, Vector2(size), Vector2(size.x, 0), Vector2(0, size.y), Vector2(size) * 0.3, Vector2(size) * Vector2(0.9, 0.1)]:
		var point: Vector2 = minimap.map_point(world)
		runner.check(_close(minimap.world_at(point), world) and minimap.map_area().grow(0.01).has_point(point), "MP3 %s: %s maps into the area and back, got %s via %s" % [label, world, minimap.world_at(point), point])

func _projection_corner_clicks(runner, minimap: Minimap, shape: int, size: Vector2i, slot: Rect2, label: String) -> void:
	var outline := PackedVector2Array()
	for corner: Vector2 in MapProjection.corners(Rect2(Vector2.ZERO, Vector2(size))): outline.append(minimap.map_point(corner))
	for click: Vector2 in MapProjection.corners(slot) + MapProjection.corners(minimap.map_area()):
		var world: Vector2 = minimap.world_at(click)
		var on_edge: bool = minf(minf(world.x, world.y), minf(size.x - world.x, size.y - world.y)) < 1e-3
		runner.check(Rect2(Vector2.ZERO, Vector2(size)).grow(1e-3).has_point(world) and (on_edge or Geometry2D.is_point_in_polygon(click, outline)), "MP4 %s: a click at %s lands on the map, got %s" % [label, click, world])
		if shape == MapProjection.A: continue
		var nearest: Vector2 = click if Geometry2D.is_point_in_polygon(click, outline) else _nearest_on_outline(click, outline)
		runner.check(_close(minimap.map_point(world), nearest), "MP4 %s: a click at %s goes to the nearest map edge %s, got %s" % [label, click, nearest, minimap.map_point(world)])

func _projection_camera_box(runner, minimap: Minimap, shape: int, dressed: bool, size: Vector2i, label: String) -> void:
	var plane := Rect2(Iso.world_to_plane(Vector2(size) / 2.0) - Vector2(320, 180), Vector2(640, 360))
	minimap.show_camera(plane)
	var corners: PackedVector2Array = minimap.camera_corners()
	var wanted: PackedVector2Array = []
	for at: Vector2 in MapProjection.corners(plane): wanted.append(minimap.map_point(Iso.plane_to_world(at)))
	runner.check(corners.size() == 4 and range(4).all(func(i: int) -> bool: return _close(corners[i], wanted[i])), "MP6 %s: the camera box has the screen's four corners, got %s, wanted %s" % [label, corners, wanted])
	var top: Vector2 = wanted[1] - wanted[0]
	var bounds := Rect2(wanted[0], Vector2.ZERO)
	for at: Vector2 in wanted: bounds = bounds.expand(at)
	runner.check(minimap.camera_rect().position.distance_to(bounds.position) < 1e-3 and minimap.camera_rect().size.distance_to(bounds.size) < 1e-3, "MP6 %s: the camera rect bounds the box" % label)
	if shape == MapProjection.C: runner.check(absf(top.x) > 1.0 and absf(top.y) > 1.0, "MP6 %s: the camera box turns with the cells, top edge %s" % [label, top])
	else: runner.check(absf(top.y) < 1e-3, "MP6 %s: the camera box stays level, top edge %s" % [label, top])
	minimap.set_projection(MapProjection.C if shape != MapProjection.C else MapProjection.A, false)
	var moved: Vector2 = minimap.map_point(Iso.plane_to_world(plane.position))
	runner.check(_close(minimap.camera_corners()[0], moved), "MP6 %s: a projection switch moves the camera box with it" % label)
	minimap.set_projection(shape, dressed)
