@warning_ignore_start("untyped_declaration")
extends RefCounted

const View = preload("res://scripts/presentation/world_view.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Terrain = preload("res://scripts/presentation/terrain_view.gd")
const TICK_USEC: int = 33333
const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const MapMarks = preload("res://scripts/presentation/map_marks.gd")
const Shapes = preload("res://scripts/presentation/shapes.gd")
const Bake = preload("res://scripts/presentation/shape_bake.gd")
const Director = preload("res://scripts/presentation/visual_director.gd")
const GraphicsSettings = preload("res://scripts/presentation/graphics_settings.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatFixture = preload("res://tests/combat_fixture.gd")
const MovementWorkload = preload("res://scripts/debug/movement_workload.gd")

func cases() -> Array[Callable]:
	return [test_pick, test_pile_label_drawn_over_buildings, test_box_and_order,test_economy_picking,test_build_preview, test_move_chevrons_close_then_fade, test_new_order_restarts_chevrons, test_chevrons_white_on_dark_edge, test_attack_mark_variants, test_mark_clock_draws_that_age, test_resume_hint,test_depth_order_matches_comparator,test_battery_target_line,test_building_label_has_no_kind_id,test_horde_count,test_rebuild_laborer_unselectable, test_crates_frc_only, test_passengers_not_pickable, test_terrain_redraws_only_when_map_changes, test_structures_redraw_only_when_they_change, test_small_pile_view, test_structures_redraw_when_a_pile_vanishes, test_pick_under_roof, test_structure_bodies_in_shared_list, test_building_health_bar_in_overlay_pass, test_health_bar_rule, test_health_color_ends, test_selection_is_ground_diamond, test_twin_gun_diamond_is_wider, test_biome_change_redraws_terrain, test_grid_only_while_placing, test_cues_draw_on_low_in_the_view, test_effects_age_per_tick_not_per_refresh, test_bodies_submitted_each_frame, test_quality_change_rebuilds, test_draw_timing_only_on_request, test_air_pick_box_follows_lift, test_pick_covers_drawn_body, test_selected_battery_line_without_a_shot, test_kind_info_follows_air_kinds, test_custom_ground_colors_rearm_the_biome, test_default_biome_is_sand, test_ground_is_built_once, test_shells_blend_between_ticks, test_blend_between_ticks, test_overlays_and_picks_follow_the_drawn_pose, test_stall_holds_and_does_not_rebuild, test_catch_up_and_restart_snap, test_same_tick_refresh_keeps_the_pose, test_heading_wraps, test_low_never_blends, test_smooth_off_never_blends, test_blend_leaves_effects_alone, test_wide_infantry_pick_default, test_pivot_roles_pick_extent_covers_every_pose, test_horde_ring_in_the_batch, test_neon_reaches_structures_and_rings, test_selection_is_a_set_for_per_frame_loops, test_resolve_pick_table, test_pick_target_skips_teammate, test_contained_units_leave_the_view, test_riders_still_shoot_visibly]

func test_pick(runner) -> bool:
	var view = View.new()
	runner.check(view.pick_entity(Vector2.ZERO) == -1, "V1 empty")
	var sim = Simulation.new()
	sim.spawn(1, Vector2(2.5, 2.5))
	sim.spawn(2, Vector2(4.5, 4.5))
	var state: Dictionary = sim.snapshot()
	view.set_state(state, [1])
	var anchor := Iso.world_to_plane(Vector2(2.5, 2.5))
	var box: Rect2 = WorldBatch.pick_extent(state.entities[0].kind)
	runner.check(view.pick_entity(anchor + Vector2(0, -8)) == 1, "V1 interior")
	runner.check(view.pick_entity(anchor + box.position + Vector2(0.5, 0.5)) == 1, "V1 top left bound")
	for offset in [Vector2(-1, box.size.y / 2.0), Vector2(box.size.x + 1, box.size.y / 2.0), Vector2(box.size.x / 2.0, -1), Vector2(box.size.x / 2.0, box.size.y + 1)]:
		runner.check(view.pick_entity(anchor + box.position + offset) == -1, "V1 outside " + str(offset))
	runner.check(view.pick_entity(Iso.world_to_plane(Vector2(4.5, 4.5)) + Vector2(0, -8)) == -1, "V1 enemy ignored")
	state.entities.clear()
	runner.check(view.pick_entity(anchor + Vector2(0, -8)) == 1, "V1 set_state keeps its own entity list")
	view.free()
	return true

func test_box_and_order(runner) -> bool:
	var view = View.new()
	var sim = Simulation.new()
	sim.spawn(1, Vector2(2.5, 2.5))
	sim.spawn(1, Vector2(2.5, 3.5))
	sim.spawn(2, Vector2(3.5, 2.5))
	var state: Dictionary = sim.snapshot()
	var selected: Array[int] = [1]
	view.set_state(state, selected)
	selected.clear()
	runner.check(view._selection.keys() == [1], "V2 selection copied")
	var a := Iso.world_to_plane(Vector2(2.5, 2.5))
	var b := Iso.world_to_plane(Vector2(2.5, 3.5))
	runner.check(view.pick_entities(Rect2(a, b - a)) == [1, 2], "V2 normalized inclusive anchor rectangle")
	runner.check(view.pick_entities(Rect2(b, a - b)) == [1, 2], "V2 reversed rectangle")
	runner.check(view.pick_entities(Rect2(Vector2(-100, 0), Vector2(200, 200))) == [1, 2], "V2 enemy excluded, IDs sorted")
	state.entities[1].position = [2.5, 2.5]
	view.set_state(state, [])
	runner.check(view.pick_entity(a + Vector2(0, -8)) == 2, "V2 overlap tie picks last drawn ID")
	state.entities[0].position = [2.7, 2.7]
	state.entities[1].position = [2.6, 2.6]
	state.entities.reverse()
	view.set_state(state, [])
	runner.check(view.pick_entity(Vector2(0, 74)) == 1, "V2 ground depth precedes ID/input order")
	view.free()
	return true

func test_economy_picking(runner) -> bool:
	var sim = Fixture.make_world()
	var source: int = sim.add_supply_source(Vector2i(24,4),8)
	var building: int = Fixture.build(runner,sim,"usa_power_plant",Vector2i(8,4))
	var view = View.new()
	view.set_state(sim.snapshot(),[building])
	runner.check(view.pick_object(Iso.world_to_plane(Vector2(8,4))) == building,"V3 footprint inclusive origin")
	runner.check(view.pick_object(Iso.world_to_plane(Vector2(10,6))) == building,"V3 footprint inclusive far edge")
	runner.check(view.pick_object(Iso.world_to_plane(Vector2(25.5,5.5))) == source,"V3 neutral source")
	var air: int = sim.spawn(1,Vector2(25.5,5.5),"usa_collector")
	view.set_state(sim.snapshot(),[air])
	runner.check(view.pick_object(Iso.world_to_plane(Vector2(25.5,5.5)) + Vector2(0,-WorldBatch.AIR_LIFT - 8.0)) == air,"V3 air unit precedence over source")
	view.set_state({},[])
	runner.check(view.pick_object(Vector2.ZERO) == -1,"V3 empty safe")
	view.free()
	return true

func test_build_preview(runner) -> bool:
	var view = View.new()
	var cells: Array[Vector2i] = [Vector2i(8,4),Vector2i(9,4)]
	var sim = Fixture.make_world()
	var before: Dictionary = sim.snapshot()
	view.set_state(before,[])
	view.set_build_preview(cells,true)
	cells.clear()
	runner.check(view.get("_preview_cells") == [Vector2i(8,4),Vector2i(9,4)],"V4 preview copied")
	runner.check(sim.snapshot() == before,"V4 preview no simulation mutation")
	view.set_build_preview([],false)
	runner.check(view.get("_preview_cells") == [],"V4 preview clear")
	var main = preload("res://scripts/match/match_screen.gd").new()
	var ids: Array[int] = [1]
	main.orders.selected_ids = ids
	runner.check(main.orders.view_selection() == [1],"V4 default selection hook")
	var selected: Array[int] = main.orders.view_selection()
	selected.clear()
	runner.check(main.orders.selected_ids == [1],"V4 hook selection copied")
	main.free()
	view.free()
	return true

func _tick_state(sim, ticks: int) -> Dictionary:
	for i in ticks: sim.step()
	return sim.snapshot()

const CHEVRON_POINTS: int = 20

# The hint as the ground layer draws it at `now`: white segments at the ring width, their alpha and the under-stroke's.
func _drawn_hint(view, now: int) -> Dictionary:
	var segments := PackedVector2Array()
	var alpha: float = 0.0
	var under: float = 0.0
	for line: Array in view.collect_ground_marks(now).passes(1.0):
		var colour: Color = line[1]
		if line[2] == MapMarks.ORDER_RING_LINE + MapMarks.UNDER_EXTRA and Color(colour, 1.0).is_equal_approx(Color(MapMarks.UNDER, 1.0)): under = maxf(under, colour.a)
		elif line[2] == MapMarks.ORDER_RING_LINE and Color(colour, 1.0) == Color.WHITE:
			segments.append_array(line[0])
			alpha = maxf(alpha, colour.a)
	return {"segments": segments, "alpha": alpha, "under": under}

static func _box(points: PackedVector2Array) -> Rect2:
	if points.is_empty(): return Rect2()
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points: box = box.expand(point)
	return box

# Apexes outward on the 2:1 ellipse around the click, so the drawn extent is the ellipse's box.
static func _ellipse_box(point: Vector2, radius: float) -> Rect2:
	var radii := Vector2(radius, radius / 2.0)
	return Rect2(Iso.world_to_plane(point) - radii, radii * 2.0)

func _chevrons_at(view, now: int, point: Vector2, radius: float) -> bool:
	var segments: PackedVector2Array = _drawn_hint(view, now).segments
	return segments.size() == CHEVRON_POINTS and _box(segments).is_equal_approx(_ellipse_box(point, radius))

func test_move_chevrons_close_then_fade(runner) -> bool:
	var view = View.new()
	var sim = Simulation.new()
	sim.spawn(1, Vector2(2.5, 2.5))
	view.set_state(sim.snapshot(), [])
	view.add_hint(Vector2(5, 5), 1000)
	view.set_state(_tick_state(sim, 60), [])
	runner.check(view.hints().size() == 1, "OB1 (H1) one click is one hint, ticks do not end it")
	var start: Dictionary = _drawn_hint(view, 1000)
	runner.check(start.segments.size() == CHEVRON_POINTS, "OB1 at 0 ms four chevrons and a centre + (10 segments), got %d points" % start.segments.size())
	runner.check(_chevrons_at(view, 1000, Vector2(5, 5), 18.0), "OB1 (H1) at 0 ms the chevron apexes sit at radius 18 around the click, half as high, got %s" % _box(start.segments))
	var closing: Rect2 = _box(_drawn_hint(view, 1000 + 75000).segments)
	runner.check(_drawn_hint(view, 1000 + 75000).segments.size() == CHEVRON_POINTS and closing.size.x > 24.0 and closing.size.x < 36.0, "OB1 (H1) at 75 ms the chevrons are closing between radius 18 and 12, got %s" % closing)
	for age: int in [150000, 200000, 249000]:
		runner.check(_chevrons_at(view, 1000 + age, Vector2(5, 5), 12.0), "OB1 at %.0f ms the chevrons have closed to radius 12 and hold, got %s" % [age / 1000.0, _box(_drawn_hint(view, 1000 + age).segments)])
	var held: Dictionary = _drawn_hint(view, 1000 + 249000)
	runner.check(held.alpha == 1.0 and is_equal_approx(held.under, MapMarks.UNDER.a), "OB1 full strength through the hold, got alpha %f under %f" % [held.alpha, held.under])
	var fading: Dictionary = _drawn_hint(view, 1000 + 325000)
	runner.check(fading.alpha > 0.0 and fading.alpha < 1.0 and is_equal_approx(fading.under, MapMarks.UNDER.a * fading.alpha), "OB1 after the hold the stroke fades and the under-stroke fades with it, got alpha %f under %f" % [fading.alpha, fading.under])
	runner.check(_drawn_hint(view, 1000 + 375000).alpha < fading.alpha, "OB1 the fade keeps falling toward 400 ms")
	var last: Dictionary = _drawn_hint(view, 1000 + 399999)
	runner.check(last.segments.size() == CHEVRON_POINTS and last.alpha > 0.0 and last.alpha < 0.01, "OB1 (H1) alive just before 0.4 s, nearly faded, got alpha %f" % last.alpha)
	runner.check(view.collect_ground_marks(1000 + 400000).passes(1.0).is_empty(), "OB1 (H1) gone at 0.4 s of wall time")
	view.free()
	return true

func test_new_order_restarts_chevrons(runner) -> bool:
	var view = View.new()
	var sim = Simulation.new()
	sim.spawn(1, Vector2(2.5, 2.5))
	view.set_state(sim.snapshot(), [])
	view.add_hint(Vector2(5, 5), 1000)
	var second: int = 1000 + 200000
	view.add_hint(Vector2(7, 3), second)
	runner.check(view.hints().size() == 1 and view.hints()[0].point == Vector2(7, 3), "OB2 (H2) a new command replaces the previous marker")
	runner.check(_chevrons_at(view, second, Vector2(7, 3), 18.0), "OB2 (H2) a command 200 ms after the first restarts the chevrons open at the new point, got %s" % _box(_drawn_hint(view, second).segments))
	runner.check(_chevrons_at(view, second + 200000, Vector2(7, 3), 12.0), "OB2 only one set is drawn, closed on the new point, got %d points" % _drawn_hint(view, second + 200000).segments.size())
	view.free()
	return true

func test_chevrons_white_on_dark_edge(runner) -> bool:
	var view = View.new()
	view.set_state(Simulation.new().snapshot(), [])
	view.add_hint(Vector2(5, 5), 1000)
	var now: int = 1000 + 200000
	var colours: Array = []
	for line: Array in view.collect_ground_marks(now).passes(1.0):
		if not Color(line[1], 1.0).is_equal_approx(Color(MapMarks.UNDER, 1.0)) and not colours.has(line[1]): colours.append(line[1])
	runner.check(colours == [Color.WHITE], "OB3 the chevrons are white, got %s" % [colours])
	var held: Dictionary = _drawn_hint(view, now)
	runner.check(held.segments.size() == CHEVRON_POINTS and is_equal_approx(held.under, MapMarks.UNDER.a), "OB3 the chevrons carry the dark under-stroke at the order ring's width, as the other marks")
	var point: Variant = Orders.new(null)._hint_point({"type": "attack_move", "entity_ids": [1], "target": [5.0, 5.0]})
	var attack = View.new()
	attack.set_state(Simulation.new().snapshot(), [])
	if point != null: attack.add_hint(point, 1000)
	runner.check(point != null and _drawn_hint(attack, now).segments == held.segments, "OB3 an attack-move click draws the same chevrons as a move")
	attack.free()
	view.free()
	return true

const CORAL := Color("ed776b")

# The hint's lines at the ring width by opaque colour, under-strokes left out.
func _hint_strokes(view, now: int) -> Dictionary:
	var strokes := {}
	for line: Array in view.collect_ground_marks(now).passes(1.0):
		if line[2] == MapMarks.ORDER_RING_LINE: strokes[Color(line[1], 1.0)] = line[0]
	return strokes

func _variant_view(variant: String, attack: bool):
	var view = View.new()
	view.set_state(Simulation.new().snapshot(), [])
	view.attack_mark = variant
	view.add_hint(Vector2(5, 5), 1000, attack)
	return view

static func _through(segment_from: Vector2, segment_to: Vector2, centre: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(centre, segment_from, segment_to).distance_to(centre) < 0.01

func test_attack_mark_variants(runner) -> bool:
	var now: int = 1000 + 200000
	var centre: Vector2 = Iso.world_to_plane(Vector2(5, 5))
	var move: PackedVector2Array = MapMarks.chevrons(centre, MapMarks.CHEVRON_TO)
	runner.check(MapMarks.ATTACK_MARKS == ["A", "B", "C", "D1", "D2"], "AM1 the attack-move variants are A, B, C, D1, D2 in that order")
	for variant: String in ["A", "B", "C", "D1", "D2"]:
		var moved = _variant_view(variant, false)
		runner.check(_hint_strokes(moved, now) == {Color.WHITE: move}, "AM1 with attack mark %s a move keeps A's white chevrons" % variant)
		moved.free()
	var a = _variant_view("A", true)
	runner.check(_hint_strokes(a, now) == {Color.WHITE: move} and a.order_hint(now).attack, "AM2 A: an attack-move draws the move's white chevrons, its hint marked as attack")
	a.free()
	var b = _variant_view("B", true)
	runner.check(_hint_strokes(b, now) == {CORAL: move}, "AM3 B: the move's geometry in coral #ed776b, got %s" % [_hint_strokes(b, now).keys()])
	runner.check(is_equal_approx(_drawn_under(b, now), MapMarks.UNDER.a), "AM3 B keeps the dark under-stroke")
	b.free()
	var c = _variant_view("C", true)
	var c_lines: PackedVector2Array = _hint_strokes(c, now).get(CORAL, PackedVector2Array())
	runner.check(c_lines.size() == 20 and c_lines.slice(0, 16) == move.slice(0, 16), "AM4 C: the move's four coral chevrons, got %d points" % c_lines.size())
	var crossed: bool = c_lines.size() == 20
	for i in range(16, c_lines.size(), 2):
		var d: Vector2 = c_lines[i + 1] - c_lines[i]
		crossed = crossed and _through(c_lines[i], c_lines[i + 1], centre) and absf(d.x) > 0.1 and absf(d.y) > 0.1 and is_equal_approx(d.length(), MapMarks.CHEVRON_PLUS * 2.0 * Vector2(1, 0.5).length())
	runner.check(crossed, "AM4 C: a centre x along the ground grid, its arms as long as the move's +, in place of the +")
	c.free()
	var d1 = _variant_view("D1", true)
	var d1_lines: PackedVector2Array = _hint_strokes(d1, now).get(Color.WHITE, PackedVector2Array())
	var outer: PackedVector2Array = MapMarks.chevrons(centre, MapMarks.CHEVRON_TO + MapMarks.DOUBLE_GAP)
	runner.check(MapMarks.DOUBLE_GAP == 3.0 and d1_lines.size() == 32 and d1_lines.slice(0, 16) == move.slice(0, 16) and d1_lines.slice(16) == outer.slice(0, 16), "AM5 D1: white, each chevron doubled 3 units further out at the same arm length, got %d points" % d1_lines.size())
	var plus_free: bool = true
	for i in range(0, d1_lines.size(), 2): plus_free = plus_free and not _through(d1_lines[i], d1_lines[i + 1], centre)
	runner.check(plus_free and _box(d1_lines).is_equal_approx(_ellipse_box(Vector2(5, 5), MapMarks.CHEVRON_TO + 3.0)), "AM5 D1: no centre +, the outer apexes at radius 15")
	runner.check(_box(_hint_strokes(d1, 1000).get(Color.WHITE, PackedVector2Array())).is_equal_approx(_ellipse_box(Vector2(5, 5), MapMarks.CHEVRON_FROM + 3.0)), "AM5 D1 opens and closes with the move's timing")
	d1.free()
	var d2 = _variant_view("D2", true)
	var d2_lines: PackedVector2Array = _hint_strokes(d2, now).get(Color.WHITE, PackedVector2Array())
	var inward: bool = d2_lines.size() == 16
	for i in range(0, d2_lines.size(), 2):
		var apex: Vector2 = d2_lines[i] - centre
		inward = inward and is_equal_approx(Vector2(apex.x, apex.y * 2.0).length(), MapMarks.CHEVRON_TO) and (d2_lines[i + 1] - centre).length() > apex.length() and is_equal_approx((d2_lines[i + 1] - d2_lines[i]).length(), MapMarks.CHEVRON_ARM * Vector2(1, 0.5).length())
	runner.check(inward, "AM6 D2: four white chevrons, apex on the closing ellipse and arms reaching outward, so they point in at the click; no centre +, got %d points" % d2_lines.size())
	d2.free()
	return true

func _drawn_under(view, now: int) -> float:
	var under: float = 0.0
	for line: Array in view.collect_ground_marks(now).passes(1.0):
		if line[2] == MapMarks.ORDER_RING_LINE + MapMarks.UNDER_EXTRA: under = maxf(under, line[1].a)
	return under

func _set_clock(view, usec: int) -> void:
	if "mark_clock_usec" in view: view.set("mark_clock_usec", usec)

func test_mark_clock_draws_that_age(runner) -> bool:
	var view = View.new()
	runner.root.add_child(view)
	var sim = Simulation.new()
	sim.spawn(1, Vector2(2.5, 2.5))
	view.set_state(sim.snapshot(), [])
	runner.check("mark_clock_usec" in view and view.get("mark_clock_usec") == -1, "OB4 the view has mark_clock_usec, -1 (wall time) by default")
	# Ten seconds ahead of wall time, so wall time would draw nothing and prune nothing.
	var started: int = Time.get_ticks_usec() + 10000000
	_set_clock(view, started)
	view.add_hint(Vector2(5, 5), started)
	await runner.process_frame
	runner.check(view.drawn_ground_marks.size() == CHEVRON_POINTS and _box(view.drawn_ground_marks).is_equal_approx(_ellipse_box(Vector2(5, 5), 18.0)), "OB4 at clock age 0 the ground layer draws the open chevrons, got %s" % _box(view.drawn_ground_marks))
	_set_clock(view, started + 200000)
	view.advance_frame()
	await runner.process_frame
	runner.check(view.hints().size() == 1, "OB4 a hint 0.2 s old on the clock stays")
	runner.check(view.drawn_ground_marks.size() == CHEVRON_POINTS and _box(view.drawn_ground_marks).is_equal_approx(_ellipse_box(Vector2(5, 5), 12.0)), "OB4 at clock age 200 ms the ground layer draws the closed chevrons, got %s" % _box(view.drawn_ground_marks))
	_set_clock(view, started + 400000)
	view.advance_frame()
	await runner.process_frame
	runner.check(view.hints().is_empty() and view.drawn_ground_marks.is_empty(), "OB4 the prune reads the clock: at clock age 400 ms the hint is pruned and nothing is drawn, though wall time has not reached it")
	view.free()
	return true

func test_resume_hint(runner) -> bool:
	var view = View.new()
	var sim = Fixture.make_world()
	Fixture.send(sim, {"type":"build","builder_id":1,"building_kind":"usa_power_plant","origin":[8,4]})
	sim.step()
	Fixture.send(sim, {"type":"stop","entity_ids":[1]})
	sim.step()
	var state: Dictionary = sim.snapshot()
	var building: Dictionary = state.buildings[0]
	runner.check(building.builder_id == null, "H2 fixture: foundation has no builder")
	view.set_state(state, [1])
	view.set_hovered(building.id)
	runner.check(view.resume_candidate() == building.id, "H2 one builder selected over an unattended foundation")
	runner.check(View.building_label(building).ends_with(" paused"), "H2 label ends paused, got " + View.building_label(building))
	view.set_state(state, [])
	runner.check(view.resume_candidate() == -1, "H2 no builder selected")
	var second: int = sim.spawn(1, Vector2(5.5, 5.5), "usa_builder")
	state = sim.snapshot()
	view.set_state(state, [1, second])
	runner.check(view.resume_candidate() == -1, "H2 two builders selected")
	state.buildings[0].builder_id = 1
	view.set_state(state, [1])
	runner.check(view.resume_candidate() == -1 and not View.building_label(state.buildings[0]).ends_with(" paused"), "H2 attached builder: no candidate, no paused")
	view.free()
	return true

func test_depth_order_matches_comparator(runner) -> bool:
	var sim = MovementWorkload.create("open")
	for i in range(40): sim.step()
	var state: Dictionary = sim.snapshot()
	var view = View.new()
	view.set_state(state, [])
	var expected: Array = state.entities.duplicate()
	expected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var depth_a: float = a.position[0] + a.position[1]
		var depth_b: float = b.position[0] + b.position[1]
		return a.id < b.id if depth_a == depth_b else depth_a < depth_b)
	var got: Array = Array(view._order).map(func(i): return view._state.units.id[i])
	runner.check(state.entities.size() == 300 and got == expected.map(func(u): return u.id), "VW2 depth order matches the comparator")
	view.free()
	return true

func _battery_world(with_tank: bool = true) -> Array:
	var sim = CombatFixture.world()
	sim.add_player(1, 10000)
	sim.add_player(2, 0)
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(1, 1))
	var battery: int = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(10, 10))
	var tank: int = sim.spawn(2, Vector2(16.5, 10.5), "usa_tank") if with_tank else -1
	return [sim, battery, tank]

func test_battery_target_line(runner) -> bool:
	var view = View.new()
	var world: Array = _battery_world()
	var sim = world[0]
	sim.step()
	var state: Dictionary = sim.snapshot()
	view.set_state(state, [])
	runner.check(view.battery_target_lines().is_empty(), "V6 unselected battery draws no target line")
	view.set_state(state, [world[1]])
	var lines: Array = view.battery_target_lines()
	runner.check(lines.size() == 1 and lines[0].to == view._last_points[world[2]], "V6 selected battery draws a line to its target")
	var idle = _battery_world(false)
	idle[0].step()
	view.set_state(idle[0].snapshot(), [idle[1]])
	runner.check(view.battery_target_lines().is_empty(), "V6 selected battery without a target draws none")
	view.free()
	return true

func test_building_label_has_no_kind_id(runner) -> bool:
	var sim = Fixture.make_world()
	Fixture.send(sim, {"type":"build","builder_id":1,"building_kind":"usa_power_plant","origin":[8,4]})
	sim.step()
	var building: Dictionary = sim.snapshot().buildings[0]
	var label: String = View.building_label(building)
	runner.check(not label.contains("usa_") and not label.contains("P1") and label.ends_with("%"), "I4 progress label is just the percent, got " + label)
	building.completed = true
	runner.check(View.building_label(building).is_empty(), "I4 a completed building has no world text")
	return true

func test_horde_count(runner) -> bool:
	var view = View.new()
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 1000)
	var ids: Array = []
	for kind in ["china_rifle_infantry", "china_rifle_infantry", "china_light_vehicle", "usa_rifle_infantry"]:
		ids.append(sim.spawn(1, Vector2(3.5 + ids.size() * 3, 4.5), kind))
	sim._entities[ids[0]].combat.horde = 2
	sim._entities[ids[2]].combat.horde = 1
	view.set_state(sim.snapshot(), [])
	runner.check(view.horde_count() == 2, "V3 two units carry a horde bonus, got %d" % view.horde_count())
	view.free()
	return true

func test_rebuild_laborer_unselectable(runner) -> bool:
	var view = View.new()
	var sim = CombatFixture.world()
	sim.add_player(1, 1000)
	sim.add_player(2, 1000)
	var id: int = Fixture.add_completed(sim, 1, "frc_barracks", Vector2i(10, 10))
	sim.remove_object(id)
	var hole: Dictionary = sim.snapshot().buildings[0]
	while sim.tick() < hole.rebuild.respawn_tick: sim.step()
	sim.step()
	var state: Dictionary = sim.snapshot()
	var worker: Dictionary = state.entities.filter(func(u: Dictionary) -> bool: return u.has("hole_id"))[0]
	var site: Dictionary = state.buildings.filter(func(b: Dictionary) -> bool: return b.has("hole_id"))[0]
	view.set_state(state, [])
	var anchor := Iso.world_to_plane(Vector2(worker.position[0], worker.position[1])) + Vector2(0, -8)
	runner.check(view.pick_entity(anchor) == -1 and view.pick_entity(anchor, true) == -1, "V9 a click on the rebuild laborer selects nothing")
	runner.check(view.pick_entities(Rect2(anchor - Vector2(40, 40), Vector2(80, 80))).is_empty(), "V9 a drag box over the rebuild laborer selects nothing")
	var inside: Vector2 = Iso.world_to_plane(Vector2(11, 11))
	runner.check(view.pick_target(inside, 2) == site.id, "V9 pick_target over a masked hole returns the site")
	view.free()
	return true

func test_crates_frc_only(runner) -> bool:
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	sim._crates.append({"cell": [4, 7], "until": 900})
	sim._crates.append({"cell": [12, 3], "until": 950})
	for seat in [[1, "frc", 2], [2, "usa", 0]]:
		sim._players[1].faction = seat[1]
		var view = View.new()
		view.local_player = 1
		view.set_state(sim.snapshot(), [])
		var heaps: Array = _crate_items(view)
		runner.check(heaps.size() == seat[2], "V10 a %s seat sees %d crates, got %d" % [seat[1], seat[2], heaps.size()])
		for heap: Dictionary in heaps:
			runner.check(heap.anchor in [Vector2(4.5, 7.5), Vector2(12.5, 3.5)], "V10 a crate draws at the centre of its cell, got %s" % heap.anchor)
		view.free()
	var viewer = View.new()
	sim._players[1].faction = "frc"
	viewer.local_player = 2
	viewer.view_player = 1
	viewer.set_state(sim.snapshot(), [])
	runner.check(_crate_items(viewer).size() == 2, "V10 crates follow view_player, not the seat")
	viewer.free()
	return true

static func _crate_items(view) -> Array:
	return view._items.filter(func(item: Dictionary) -> bool: return item.role == &"salvage_heap")

func test_passengers_not_pickable(runner) -> bool:
	var view = View.new()
	var sim = CombatFixture.world()
	sim.add_player(1, 1000)
	sim.add_player(2, 1000)
	var car: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rider: int = sim.spawn(1, Vector2(12.5, 10.5), "usa_rifle_infantry")
	var foe_car: int = sim.spawn(2, Vector2(20.5, 20.5), "usa_light_vehicle")
	var foe_rider: int = sim.spawn(2, Vector2(22.5, 20.5), "usa_rifle_infantry")
	for pair: Array in [[rider, car], [foe_rider, foe_car]]:
		sim._entities[pair[0]].container_id = pair[1]
		sim._entities[pair[0]].position = sim._entities[pair[1]].position.duplicate()
	view.set_state(sim.snapshot(), [])
	var box := Rect2(Iso.world_to_plane(Vector2(10.5, 10.5)) - Vector2(60, 60), Vector2(120, 120))
	runner.check(view.pick_entities(box) == [car], "V10 a drag box over a loaded transport selects the carrier only: %s" % [view.pick_entities(box)])
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(20.5, 20.5)) + Vector2(0, -8), 1) == foe_car, "V10 right-click on an enemy transport targets the carrier")
	view.free()
	return true

func test_terrain_redraws_only_when_map_changes(runner) -> bool:
	var sim = Fixture.make_world()
	var view = View.new()
	runner.root.add_child(view)
	var terrain = view.get_node("Terrain")
	runner.check(terrain.show_behind_parent,"V9 terrain draws behind the parent's objects")
	view.set_state({},[])
	await runner.process_frame
	runner.check(terrain.draws == 0,"V9 no map draws no terrain")
	view.set_state(sim.snapshot(),[])
	await runner.process_frame
	var first: int = terrain.draws
	runner.check(first == 1,"V9 first state draws the terrain once")
	for i in 10:
		sim.step()
		view.set_state(sim.snapshot(),[])
		view.queue_redraw()
	await runner.process_frame
	runner.check(terrain.draws == first,"V9 ten ticks on one map keep the cached terrain")
	Fixture.build(runner,sim,"usa_power_plant",Vector2i(8,4))
	view.set_state(sim.snapshot(),[])
	await runner.process_frame
	runner.check(terrain.draws == first + 1,"V9 a new building footprint redraws the terrain")
	view.set_state(Fixture.make_world().snapshot(),[])
	await runner.process_frame
	runner.check(terrain.draws == first + 2,"V9 a new simulation redraws the terrain")
	view.free()
	return true

func test_structures_redraw_only_when_they_change(runner) -> bool:
	var sim = Fixture.make_world()
	var hall: int = Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(7, 8))
	sim.add_supply_source(Vector2i(10, 10), 5)
	var view = View.new()
	runner.root.add_child(view)
	var layer = view.get_node("Structures")
	runner.check(layer.show_behind_parent, "V12 structures draw behind the parent's units")
	runner.check(view.get_node("Bodies").show_behind_parent and view.get_node("Bodies").get_index() > layer.get_index(), "V12 bodies draw over the footprints")
	view.set_state(sim.snapshot(), [])
	await runner.process_frame
	var first: int = layer.draws
	runner.check(first == 1, "V12 first state draws the structures once")
	for i in 10:
		sim.step()
		view.set_state(sim.snapshot(), [])
		view.queue_redraw()
	await runner.process_frame
	runner.check(layer.draws == first, "V12 ten ticks with no structure change keep the cached layer")
	var selected: Array[int] = [hall]
	view.set_state(sim.snapshot(), selected)
	await runner.process_frame
	runner.check(layer.draws == first, "V12 selecting a building keeps the layer: its white mark is drawn above the bodies")
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(14, 8))
	view.set_state(sim.snapshot(), selected)
	await runner.process_frame
	runner.check(layer.draws == first + 1, "V12 a new building redraws the layer")
	view.free()
	return true

class LoggingView extends View:
	var order: Array[String] = []

	func _draw_label(_point: Vector2, text: String) -> void:
		if text.begins_with("Boxes"): order.append("label on parent" if _canvas == self else "label on other")

	func _draw_footprint(_origin: Array, size: Vector2i, color: Color) -> void:
		if size == Vector2i(3, 3) and color != Color("9f8045"): order.append("building on parent" if _canvas == self else "building behind")

func test_pile_label_drawn_over_buildings(runner) -> bool:
	var sim = Fixture.make_world()
	var source: int = sim.add_supply_source(Vector2i(10, 10), 5)
	var hall: int = Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(7, 8))
	var view = LoggingView.new()
	runner.root.add_child(view)
	view.set_state(sim.snapshot(), [])
	var points: PackedVector2Array = view.pile_text_points(Fixture.object(sim, source))
	var label := Rect2(points[0] + Vector2(-View.LABEL_WIDTH / 2.0, -view.text_height()), Vector2(View.LABEL_WIDTH, 2.0 * view.text_height()))
	var origin: Array = Fixture.object(sim, hall).origin
	var diamond: PackedVector2Array = view._cell_polygon(Vector2(origin[0], origin[1]), Vector2(3, 3))
	runner.check(not Geometry2D.intersect_polygons(diamond, PackedVector2Array([label.position, Vector2(label.end.x, label.position.y), label.end, Vector2(label.position.x, label.end.y)])).is_empty(), "V11 fixture: the building diamond reaches the pile label")
	await runner.process_frame
	await runner.process_frame
	runner.check(view.order.has("building behind") and not view.order.has("building on parent"), "V11 the footprint is drawn on the layer behind the parent, got " + str(view.order))
	runner.check(view.order.has("label on parent") and not view.order.has("label on other"), "V11 the pile label is drawn by the parent, over every body, got " + str(view.order))
	view.free()
	return true

class SourceSizeView extends View:
	var sizes: Array[Vector2i] = []

	func _draw_footprint(_origin: Array, size: Vector2i, color: Color) -> void:
		if color == Color("9f8045"): sizes.append(size)

func test_small_pile_view(runner) -> bool:
	var sim = Fixture.make_world()
	var pile: int = sim.add_supply_source(Vector2i(24,4),50,Vector2i.ONE,true)
	var dock: int = sim.add_supply_source(Vector2i(10,20),8)
	var view = SourceSizeView.new()
	runner.root.add_child(view)
	view.set_state(sim.snapshot(),[])
	runner.check(view.pick_object(Iso.world_to_plane(Vector2(24.5,4.5))) == pile and view.pick_source(Iso.world_to_plane(Vector2(24.5,4.5))) == pile,"V13 the pile's own cell picks it")
	runner.check(view.pick_object(Iso.world_to_plane(Vector2(25.5,5.5))) == -1 and view.pick_source(Iso.world_to_plane(Vector2(25.5,5.5))) == -1,"V13 a cell a 4x5 pile would cover does not")
	runner.check(view.pick_source(Iso.world_to_plane(Vector2(12,22))) == dock,"V13 docks still pick over 4x5")
	await runner.process_frame
	runner.check(view.sizes == [Vector2i.ONE,Vector2i(4,5)],"V13 each source drawn at its own footprint, got " + str(view.sizes))
	sim.remove_object(pile)
	var selected: Array[int] = [pile]
	view.set_state(sim.snapshot(),selected)
	view.queue_redraw()
	await runner.process_frame
	runner.check(view.pick_source(Iso.world_to_plane(Vector2(24.5,4.5))) == -1,"V13 a selected pile that vanished is not picked")
	view.free()
	return true

func test_structures_redraw_when_a_pile_vanishes(runner) -> bool:
	var sim = Fixture.make_world()
	var pile: int = sim.add_supply_source(Vector2i(10,10),1,Vector2i.ONE,true)
	var view = View.new()
	runner.root.add_child(view)
	var layer = view.get_node("Structures")
	view.set_state(sim.snapshot(),[])
	await runner.process_frame
	var first: int = layer.draws
	sim.remove_object(pile)
	view.set_state(sim.snapshot(),[])
	await runner.process_frame
	runner.check(layer.draws == first + 1,"V14 the structure layer redraws when a pile disappears")
	view.free()
	return true

func test_pick_under_roof(runner) -> bool:
	var sim = Fixture.make_world()
	Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var tank: int = sim.spawn(1, Vector2(11.5, 9.5), "usa_tank")
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	runner.check(view.pick_entity(Iso.world_to_plane(Vector2(11.5, 9.5)) + Vector2(0, -8)) == tank, "V15 tank north of the factory is picked at its ground anchor")
	var highest: float = 0.0
	for part in Shapes.parts(&"war_factory", 2).size():
		for point in Bake.mesh(&"war_factory", part, 0, 2).points: highest = minf(highest, point.y)
	var roof: Vector2 = Iso.world_to_plane(Vector2(11.5, 11.5)) + Vector2(0, highest + 3.0)
	runner.check(view.pick_object(roof) == -1, "V15 a click on the drawn roof outside the ground footprint picks nothing")
	view.free()
	return true

func test_structure_bodies_in_shared_list(runner) -> bool:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var ids: Array = WorldBatch.objects(sim.snapshot()).map(func(item: Dictionary) -> int: return item.id)
	runner.check(ids.has(factory), "V16 the factory is in the shared object list")
	return true

class HealthView extends View:
	var canvases: Array = []

	func _draw_health(_top_left: Vector2, object: Dictionary) -> void:
		if object.has("origin"): canvases.append(_canvas)

func test_building_health_bar_in_overlay_pass(runner) -> bool:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	sim._buildings[factory].hp = 1000
	var view = HealthView.new()
	runner.root.add_child(view)
	view.set_state(sim.snapshot(), [])
	await runner.process_frame
	await runner.process_frame
	runner.check(not view.canvases.is_empty() and view.canvases.all(func(canvas) -> bool: return canvas == view), "V17 the building bar is drawn by the parent, got %d on other canvases" % view.canvases.filter(func(canvas) -> bool: return canvas != view).size())
	view.free()
	return true

func test_health_bar_rule(runner) -> bool:
	runner.check(not View.shows_health(100, 100, false), "V18 full hp, not hovered shows no bar")
	runner.check(View.shows_health(99, 100, false), "V18 damaged shows a bar")
	runner.check(View.shows_health(100, 100, true), "V18 hovered shows a bar")
	return true

func test_health_color_ends(runner) -> bool:
	runner.check(View.health_color(1.0) == Palette.HEALTH_GREEN, "V19 full is green")
	runner.check(View.health_color(0.5) == Palette.HEALTH_YELLOW, "V19 half is yellow")
	runner.check(View.health_color(0.0) == Palette.HEALTH_RED, "V19 empty is red")
	runner.check(View.health_color(0.75).is_equal_approx(Palette.HEALTH_YELLOW.lerp(Palette.HEALTH_GREEN, 0.5)), "V19 linear between")
	runner.check(View.health_color(2.0) == Palette.HEALTH_GREEN and View.health_color(-1.0) == Palette.HEALTH_RED, "V19 clamped")
	return true

func _diamond_width(kind: String) -> float:
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 1000)
	var selected: Array[int] = [sim.spawn(1, Vector2(10.5, 10.5), kind)]
	var view = View.new()
	view.set_state(sim.snapshot(), selected)
	var lines: PackedVector2Array = view.selected_unit_lines()
	view.free()
	return lines[5].x - lines[13].x

func test_twin_gun_diamond_is_wider(runner) -> bool:
	var tank: float = _diamond_width("usa_tank")
	runner.check(is_equal_approx(tank, 38.0) and _diamond_width("usa_heavy_tank") == tank and _diamond_width("frc_heavy_tank") == tank and is_equal_approx(_diamond_width("frc_light_vehicle"), 32.0), "V20b the diamond stays sized by the weapon for one-cell vehicles")
	runner.check(is_equal_approx(_diamond_width("china_heavy_tank"), 57.6), "V20b the Twin-Gun's diamond spans its 1.2-cell body, got %f" % _diamond_width("china_heavy_tank"))
	return true

func test_selection_is_ground_diamond(runner) -> bool:
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 1000)
	var tank: int = sim.spawn(1, Vector2(6.5, 7.5), "usa_tank")
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	runner.check(view.selected_unit_lines().is_empty(), "V20 nothing selected draws no diamond")
	var selected: Array[int] = [tank]
	view.set_state(sim.snapshot(), selected)
	var lines: PackedVector2Array = view.selected_unit_lines()
	var anchor: Vector2 = Iso.world_to_plane(Vector2(6.5, 7.5))
	runner.check(lines.size() == 16, "V20 a selected unit adds 4 brackets of 2 segments, got %d points" % lines.size())
	var center := Vector2.ZERO
	for point in lines: center += point / lines.size()
	runner.check(center.distance_to(anchor) < 0.01, "V20 the brackets are centred on the ground anchor")
	var top: float = lines[1].y
	var bottom: float = lines[9].y
	runner.check(lines[1].x == anchor.x and lines[5].x - lines[13].x > 2.0 * (bottom - top) - 0.01, "V20 the brackets' diamond is twice as wide as high, like a cell")
	view.free()
	return true

func test_biome_change_redraws_terrain(runner) -> bool:
	var sim = Fixture.make_world()
	var view = View.new()
	runner.root.add_child(view)
	var terrain = view.get_node("Terrain")
	view.set_state(sim.snapshot(), [])
	await runner.process_frame
	var first: int = terrain.draws
	view.set_biome(0)
	await runner.process_frame
	runner.check(terrain.draws == first + 1, "V21 a biome change on the same map redraws the terrain once")
	view.set_biome(0)
	await runner.process_frame
	runner.check(terrain.draws == first + 1, "V21 the same biome again keeps the cached terrain")
	terrain.set_palette(Palette.ground(0))
	await runner.process_frame
	runner.check(terrain.draws == first + 2, "V21 set_palette always redraws")
	view.free()
	return true

func test_grid_only_while_placing(runner) -> bool:
	var sim = Fixture.make_world()
	var view = View.new()
	runner.root.add_child(view)
	var terrain = view.get_node("Terrain")
	view.set_state(sim.snapshot(), [])
	await runner.process_frame
	var draws: int = terrain.draws
	runner.check(not view.has_method("grid_lines"), "V22 no map-wide grid while placing")
	var cells: Array[Vector2i] = [Vector2i(8, 4), Vector2i(9, 4), Vector2i(8, 5), Vector2i(9, 5)]
	view.set_build_preview(cells, false, cells)
	await runner.process_frame
	var footprint := Rect2(Iso.world_to_plane(Vector2(8, 4)), Vector2.ZERO).expand(Iso.world_to_plane(Vector2(10, 4))).expand(Iso.world_to_plane(Vector2(10, 6))).expand(Iso.world_to_plane(Vector2(8, 6))).grow(0.01)
	var outside: Array[Vector2] = []
	for line: Array in view.collect_marks().passes(1.0):
		for point: Vector2 in line[0]:
			if not footprint.has_point(point): outside.append(point)
	runner.check(outside.is_empty(), "V22 every placement mark stays on the footprint, got %s" % [outside])
	view.set_build_preview([], false)
	await runner.process_frame
	runner.check(terrain.draws == draws, "V22 placing never redraws the cached terrain")
	view.free()
	return true

class BodySpyView extends View:
	var body_draws: int = 0

	func draw_bodies() -> void:
		body_draws += 1
		super()

func _duel() -> Array:
	var sim = Fixture.make_world()
	var attacker: int = sim.spawn(1, Vector2(5.5, 5.5), "usa_tank")
	var target: int = sim.spawn(2, Vector2(9.5, 5.5), "usa_tank")
	return [sim, attacker, target]

func _shot_director(attacker: int, target: int) -> Director:
	var director := Director.new()
	var events: Array[Dictionary] = [{"type": "shot", "tick": 1, "attacker_id": attacker, "target_id": target, "damage": 1, "splash": false}]
	var none: Array[Dictionary] = []
	director.collect_step(1, events, none)
	return director

func test_cues_draw_on_low_in_the_view(runner) -> bool:
	var duel := _duel()
	var counts: Array[int] = []
	for director in [null, _shot_director(duel[1], duel[2])]:
		var view = View.new()
		view.set_quality(GraphicsSettings.LOW)
		if director != null: view.set_visuals(director)
		view.set_state(duel[0].snapshot(), [])
		counts.append(view._batch.triangle_count)
		view.free()
	runner.check(counts[1] > counts[0], "V24 Low still draws shot cues, triangles %d without, %d with a shot" % counts)
	return true

func test_effects_age_per_tick_not_per_refresh(runner) -> bool:
	var duel := _duel()
	var director := _shot_director(duel[1], duel[2])
	var view = View.new()
	view.set_visuals(director)
	view.set_state(duel[0].snapshot(), [])
	view.set_state(duel[0].snapshot(), [])
	var ages: Array = director.effects().map(func(effect: Dictionary) -> int: return effect.age)
	runner.check(not ages.is_empty() and ages.all(func(age: int) -> bool: return age == 0), "V25 two refreshes of one tick do not age effects, got %s" % [ages])
	duel[0].step()
	view.set_state(duel[0].snapshot(), [])
	runner.check(director.effects().all(func(effect: Dictionary) -> bool: return effect.age == 1), "V25 the next tick ages them once")
	view.free()
	return true

func test_bodies_submitted_each_frame(runner) -> bool:
	var duel := _duel()
	var view = BodySpyView.new()
	runner.root.add_child(view)
	view.set_state(duel[0].snapshot(), [])
	await runner.process_frame
	await runner.process_frame
	runner.check(view.body_draws >= 1, "V26 the body layer asked the view to submit the batch, got %d" % view.body_draws)
	view.free()
	return true

func test_quality_change_rebuilds(runner) -> bool:
	var duel := _duel()
	duel[0].spawn(1, Vector2(7.5, 7.5), "usa_rifle_infantry")
	var view = View.new()
	view.set_state(duel[0].snapshot(), [])
	var high: int = view._batch.triangle_count
	view.set_quality(GraphicsSettings.LOW)
	runner.check(view._batch.triangle_count < high, "V27 Low shows fewer triangles without a new tick (%d -> %d)" % [high, view._batch.triangle_count])
	view.free()
	var soldiers = Fixture.make_world()
	soldiers.spawn(1, Vector2(5.5, 5.5), "usa_rifle_infantry")
	view = View.new()
	view.set_state(soldiers.snapshot(), [])
	view.set_quality(GraphicsSettings.HIGH)
	view.set_zoom(0.5)
	var far: int = view._batch.triangle_count
	view.set_zoom(2.0)
	runner.check(view._batch.triangle_count > far, "V27 zoom changes the detail at once (%d -> %d)" % [far, view._batch.triangle_count])
	view.free()
	return true

func test_draw_timing_only_on_request(runner) -> bool:
	var duel := _duel()
	var view = View.new()
	runner.root.add_child(view)
	view.set_state(duel[0].snapshot(), [])
	await runner.process_frame
	await runner.process_frame
	runner.check(view.draw_usec == 0 and not view.time_draws, "V28 no draw timing unless asked")
	view.free()
	return true

func test_air_pick_box_follows_lift(runner) -> bool:
	var sim = Fixture.make_world()
	var heli: int = sim.spawn(1, Vector2(9.0, 9.0), "usa_collector")
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	var anchor: Vector2 = Iso.world_to_plane(Vector2(9.0, 9.0))
	runner.check(view.pick_entity(anchor + Vector2(0, -WorldBatch.AIR_LIFT - 8.0)) == heli, "V29 the helicopter is picked where it is drawn")
	view.free()
	return true

func test_pick_covers_drawn_body(runner) -> bool:
	var view = View.new()
	var sim = CombatFixture.world()
	sim.add_player(1, 1000)
	for kind in ["usa_tank", "usa_rifle_infantry", "usa_light_vehicle", "usa_builder", "china_collector"]:
		var id: int = sim.spawn(1, Vector2(10.5, 10.5), kind)
		for quarter in 4:
			var state: Dictionary = sim.snapshot()
			var unit: Dictionary = state.entities.filter(func(u: Dictionary) -> bool: return u.id == id)[0]
			unit.heading = [cos(quarter * PI / 2.0), sin(quarter * PI / 2.0)]
			view.set_state(state, [])
			var batch = WorldBatch.new()
			batch.build(WorldBatch.objects(state).filter(func(item: Dictionary) -> bool: return item.id == id) as Array[Dictionary], {}, 1, false)
			var top := Vector2(0, 1e9)
			var bottom := Vector2(0, -1e9)
			for point in batch.points:
				if point.y < top.y: top = point
				if point.y > bottom.y: bottom = point
			runner.check(view.pick_entity(top + Vector2(0, 1)) == id, "V16 %s heading %d: the top of the drawn body picks it (%s)" % [kind, quarter, top])
			runner.check(view.pick_entity(bottom + Vector2(0, -1)) == id, "V16 %s heading %d: the bottom of the drawn body picks it (%s)" % [kind, quarter, bottom])
		sim.remove_object(id)
	view.free()
	return true

func test_selected_battery_line_without_a_shot(runner) -> bool:
	var view = View.new()
	var world: Array = _battery_world()
	world[0].step()
	var state: Dictionary = world[0].snapshot()
	state.combat_events = []
	view.set_state(state, [world[1]])
	var lines: Array = view.battery_target_lines()
	runner.check(lines.size() == 1 and view._last_points.has(world[2]), "V31 a selected battery with a target draws its line on a tick without a shot")
	view.free()
	return true

func test_kind_info_follows_air_kinds(runner) -> bool:
	var saved: Dictionary = Registry.air_kinds
	runner.check(WorldBatch.kind_info("usa_tank")[1] == WorldBatch.LAYER_GROUND, "V32 a tank is ground")
	Registry.air_kinds = {"usa_tank": true}
	runner.check(WorldBatch.kind_info("usa_tank")[1] == WorldBatch.LAYER_AIR, "V32 swapping air_kinds drops the cached layer")
	Registry.air_kinds = saved
	runner.check(WorldBatch.kind_info("usa_tank")[1] == WorldBatch.LAYER_GROUND, "V32 swapping back restores it")
	return true

func test_custom_ground_colors_rearm_the_biome(runner) -> bool:
	var view = View.new()
	view.set_ground_colors({"ground": Color.RED, "cliff_top": Color.RED, "cliff_side": Color.RED})
	view.set_biome(1)
	runner.check(view._terrain._colors.ground == Palette.ground(1).ground, "V33 set_biome applies again after custom ground colours")
	view.free()
	return true

func test_ground_is_built_once(runner) -> bool:
	var terrain = Terrain.new()
	terrain.set_map({"size": [40, 40], "blocked_cells": []})
	terrain._draw()
	runner.check(terrain.ground_builds == 1, "W2 first draw builds the ground, got %d" % terrain.ground_builds)
	terrain.set_map({"size": [40, 40], "blocked_cells": [[3, 3]]})
	terrain._draw()
	terrain.set_map({"size": [40, 40], "blocked_cells": [[3, 3], [4, 3]]})
	terrain._draw()
	runner.check(terrain.draws == 3 and terrain.ground_builds == 1, "W2 a placement redraws the terrain but reuses the ground, got %d builds" % terrain.ground_builds)
	terrain.set_palette(Palette.ground(0))
	terrain._draw()
	runner.check(terrain.ground_builds == 2, "W2 a palette change rebuilds the ground once")
	terrain.set_map({"size": [41, 40], "blocked_cells": []})
	terrain._draw()
	runner.check(terrain.ground_builds == 3, "W2 a new map size rebuilds the ground")
	terrain.free()
	return true

func _pair(from: Vector2 = Vector2(10.5, 10.5), to: Vector2 = Vector2(13.5, 10.5), turn: Array = [0.0, 0.0]) -> Dictionary:
	var sim = Fixture.make_world()
	var id: int = sim.spawn(1, from, "usa_rifle_infantry")
	var first: Dictionary = sim.snapshot().duplicate(true)
	var second: Dictionary = first.duplicate(true)
	second.tick = first.tick + 1
	for state: Dictionary in [first, second]:
		for unit: Dictionary in state.entities:
			if unit.id == id:
				unit.position = [from.x, from.y] if state == first else [to.x, to.y]
				if turn[0] != 0.0 or turn[1] != 0.0: unit.heading = [cos(turn[0 if state == first else 1]), sin(turn[0 if state == first else 1])]
	var third: Dictionary = second.duplicate(true)
	third.tick = first.tick + 2
	return {"id": id, "a": first, "b": second, "c": third}

func _anchor(view, id: int) -> Vector2:
	for item: Dictionary in view._items:
		if item.id == id: return item.anchor
	return Vector2(-999, -999)

func _item(view, id: int) -> Dictionary:
	for item: Dictionary in view._items:
		if item.id == id: return item
	return {}

func _shell_head(view) -> Vector2:
	# The tracer's white core is its last six vertices and ends at the head.
	var points: PackedVector2Array = view._batch.points
	return (points[points.size() - 5] + points[points.size() - 4]) / 2.0

func test_shells_blend_between_ticks(runner) -> bool:
	var f := _pair(Vector2(10.5, 10.5), Vector2(10.5, 10.5))
	var shell := func(x: float) -> Array: return [{"id": 4, "owner": 1, "weapon": "cannon", "position": [x, 12.0]}]
	f.a.projectiles = shell.call(4.0)
	f.b.projectiles = shell.call(4.5)
	f.c.projectiles = shell.call(5.0)
	var view = View.new()
	view.set_state(f.a, [])
	var bare: int = view._batch.triangle_count
	view.set_state(f.b, [])
	runner.check(view._batch.triangle_count == bare + 4, "W13 a shell seen on a second tick draws as one tracer, first sight waits for a direction, got %d more triangles" % (view._batch.triangle_count - bare))
	var lift := Vector2(0, -WorldBatch.SHOT_LIFT)
	runner.check(_shell_head(view).is_equal_approx(Iso.world_to_plane(Vector2(4.0, 12.0)) + lift), "W13 right after a tick the shell is drawn where it was, got %s" % _shell_head(view))
	var start := Time.get_ticks_usec()
	view._tick_usec = start
	view._fresh = false
	view.advance_frame(start + int(TICK_USEC * 0.5))
	runner.check(_shell_head(view).is_equal_approx(Iso.world_to_plane(Vector2(4.25, 12.0)) + lift), "W13 a frame halfway through the tick draws the shell halfway though no unit moves, got %s" % _shell_head(view))
	view.set_state(f.c, [])
	view.blend(1.0)
	runner.check(_shell_head(view).is_equal_approx(Iso.world_to_plane(Vector2(5.0, 12.0)) + lift), "W13 alpha 1 reaches the new tick, got %s" % _shell_head(view))
	view.free()
	return true

func test_blend_between_ticks(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(10.5, 10.5)), "W3 right after a tick the unit is drawn where it was, got %s" % _anchor(view, f.id))
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(12.0, 10.5)), "W3 halfway at alpha 0.5, got %s" % _anchor(view, f.id))
	var hash_half: int = hash(view._batch.points)
	view.blend(1.0)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)) and hash(view._batch.points) != hash_half, "W3 alpha 1 reaches the new tick and the batch follows")
	view.blend(7.0)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 alpha is clamped to 1")
	view.free()
	return true

func test_overlays_and_picks_follow_the_drawn_pose(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_state(f.a, [f.id])
	view.set_state(f.b, [f.id])
	var extent: Rect2 = WorldBatch.pick_extent("usa_rifle_infantry")
	var old_point: Vector2 = Iso.world_to_plane(Vector2(10.5, 10.5)) + extent.get_center()
	var new_point: Vector2 = Iso.world_to_plane(Vector2(13.5, 10.5)) + extent.get_center()
	runner.check(view.pick_entity(old_point) == f.id and view.pick_entity(new_point) == -1, "W3 a click hits where the unit is drawn at alpha 0")
	var lines: PackedVector2Array = view.selected_unit_lines()
	runner.check(((lines[1] + lines[9]) / 2.0).is_equal_approx(Iso.world_to_plane(Vector2(10.5, 10.5))), "W3 the selection brackets sit on the drawn unit at alpha 0")
	view.blend(1.0)
	runner.check(view.pick_entity(new_point) == f.id and view.pick_entity(old_point) == -1, "W3 a click hits the new pose at alpha 1")
	lines = view.selected_unit_lines()
	runner.check(((lines[1] + lines[9]) / 2.0).is_equal_approx(Iso.world_to_plane(Vector2(13.5, 10.5))), "W3 the selection brackets follow")
	view.free()
	return true

func test_stall_holds_and_does_not_rebuild(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	var start: int = view._tick_usec
	view.advance_frame(start + 5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(10.5, 10.5)), "W3 the frame of a tick keeps the tick pose, got %s" % _anchor(view, f.id))
	view.advance_frame(start + 16666)
	runner.check(_anchor(view, f.id).x > 11.0 and _anchor(view, f.id).x < 13.0, "W3 a later frame is between, got %s" % _anchor(view, f.id))
	view.advance_frame(start + TICK_USEC * 10)
	var settled: int = hash(view._batch.points)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 a stalled lockstep parks the unit at the new tick, got %s" % _anchor(view, f.id))
	for i in 5: view.advance_frame(start + TICK_USEC * (11 + i))
	runner.check(hash(view._batch.points) == settled and _anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 no rubber band while the stall lasts")
	var builds: int = view.batch_builds
	view.advance_frame(start + TICK_USEC * 30)
	runner.check(view.batch_builds == builds, "W3 a stalled frame does not rebuild the batch")
	view.free()
	return true

func test_catch_up_and_restart_snap(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_state(f.a, [])
	view.set_state(f.c, [])
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 two ticks at once snap to the new pose, got %s" % _anchor(view, f.id))
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 nothing blends after a catch-up")
	view.set_state(f.a, [])
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(10.5, 10.5)), "W3 a restart to an older tick snaps")
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(10.5, 10.5)), "W3 nothing blends backwards")
	view.free()
	return true

func test_same_tick_refresh_keeps_the_pose(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	view.set_state(f.b, [f.id])
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(12.0, 10.5)), "W3 a selection refresh in the same tick keeps the drawn pose, got %s" % _anchor(view, f.id))
	view.blend(0.75)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(12.75, 10.5)), "W3 the blend still runs from the previous tick")
	view.free()
	return true

func test_heading_wraps(runner) -> bool:
	var f := _pair(Vector2(10.5, 10.5), Vector2(11.5, 10.5), [deg_to_rad(170.0), deg_to_rad(-170.0)])
	var view = View.new()
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	var angle: float = _item(view, f.id).heading
	runner.check(cos(angle) < -0.99, "W3 a heading crossing 180 degrees turns the short way, got %f" % rad_to_deg(angle))
	view.blend(1.0)
	runner.check(is_equal_approx(wrapf(_item(view, f.id).heading - deg_to_rad(-170.0), -PI, PI), 0.0), "W3 alpha 1 ends on the new heading")
	view.free()
	return true

func test_smooth_off_never_blends(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_smooth(false)
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W9 Smooth off keeps the tick position, got %s" % _anchor(view, f.id))
	view.set_smooth(true)
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(12.0, 10.5)), "W9 Smooth on blends under High")
	view.set_smooth(false)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W9 switching Smooth off mid-blend returns to the tick pose")
	view.set_quality(GraphicsSettings.LOW)
	view.set_smooth(true)
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W9 Low never blends even with Smooth on")
	view.free()
	return true

func test_low_never_blends(runner) -> bool:
	var f := _pair()
	var view = View.new()
	view.set_quality(GraphicsSettings.LOW)
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 Low keeps the tick position, got %s" % _anchor(view, f.id))
	view.set_quality(GraphicsSettings.HIGH)
	view.set_state(f.a, [])
	view.set_state(f.b, [])
	view.blend(0.5)
	view.set_quality(GraphicsSettings.LOW)
	runner.check(_anchor(view, f.id).is_equal_approx(Vector2(13.5, 10.5)), "W3 switching to Low mid-blend returns to the tick pose")
	view.free()
	return true

func test_blend_leaves_effects_alone(runner) -> bool:
	var sim = Fixture.make_world()
	var attacker: int = sim.spawn(1, Vector2(5.5, 5.5), "usa_tank")
	var target: int = sim.spawn(2, Vector2(9.5, 5.5), "usa_tank")
	var director := Director.new()
	var events: Array[Dictionary] = [{"type": "shot", "tick": 1, "attacker_id": attacker, "target_id": target, "damage": 1, "splash": false}]
	var none: Array[Dictionary] = []
	director.collect_step(1, events, none)
	var view = View.new()
	view.set_visuals(director)
	var first: Dictionary = sim.snapshot()
	view.set_state(first, [])
	var second: Dictionary = first.duplicate(true)
	second.tick = first.tick + 1
	second.entities[1].position = [6.5, 5.5]
	view.set_state(second, [])
	var ages: Array = director.effects().map(func(effect: Dictionary) -> int: return effect.age)
	for i in 4:
		view.blend(0.2 * i)
		view.advance_frame(view._tick_usec + TICK_USEC * i)
	runner.check(not ages.is_empty() and director.effects().map(func(effect: Dictionary) -> int: return effect.age) == ages, "W3 frames between ticks do not age effects")
	view.free()
	return true

func test_wide_infantry_pick_default(runner) -> bool:
	var sim = Fixture.make_world()
	var id: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_rifle_infantry")
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	var extent: Rect2 = WorldBatch.pick_extent("usa_rifle_infantry")
	var point: Vector2 = Iso.world_to_plane(Vector2(10.5, 10.5)) + extent.get_center() + Vector2(16.0, 0)
	runner.check(view.pick_entity(point) == id, "W6 the wide box catches a click 16 px beside the body by default")
	runner.check(view.pick_entity(point + Vector2(5.0, 0)) != id, "W6 the box is 36 px, not unlimited")
	var tank: int = sim.spawn(1, Vector2(16.5, 10.5), "usa_tank")
	view.set_state(sim.snapshot(), [])
	var tank_box: Rect2 = WorldBatch.pick_extent("usa_tank")
	var beside: Vector2 = Iso.world_to_plane(Vector2(16.5, 10.5)) + Vector2(tank_box.end.x + 4.0, tank_box.get_center().y)
	runner.check(view.pick_entity(beside) != tank, "W6 vehicles keep the drawn-body box")
	view.free()
	return true

func test_pivot_roles_pick_extent_covers_every_pose(runner) -> bool:
	var extent: Rect2 = WorldBatch.pick_extent("frc_tank")
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for hull in range(0, Shapes.HEADING_BUCKETS, 4):
		for turret in range(0, Shapes.HEADING_BUCKETS, 4):
			for point: Vector2 in WorldBatch._body(&"tank_frc", 1, 0, hull, turret).points:
				lo = lo.min(point)
				hi = hi.max(point)
	runner.check(extent.encloses(Rect2(lo, hi - lo)), "W6 the FRC tank click box covers every hull and turret pose, box %s drawn %s" % [extent, Rect2(lo, hi - lo)])
	return true

func _horde_states() -> Array:
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 1000)
	var id: int = sim.spawn(1, Vector2(8.5, 8.5), "china_rifle_infantry")
	var plain: Dictionary = sim.snapshot()
	sim._entities[id].combat.horde = 2
	return [plain, sim.snapshot(), id]

func test_horde_ring_in_the_batch(runner) -> bool:
	var states := _horde_states()
	var plain = View.new()
	var horde = View.new()
	for view in [plain, horde]: view.set_quality(GraphicsSettings.LOW)
	plain.set_state(states[0], [])
	horde.set_state(states[1], [])
	var extra: int = horde._batch.triangle_count - plain._batch.triangle_count
	runner.check(extra > 0 and extra <= 64, "W5 a horde unit adds a cheap ring to the one array, got %d triangles" % extra)
	runner.check(horde.horde_count() == 1 and plain.horde_count() == 0, "W5 the view counts horde units")
	var owner: Color = Palette.owner_colors(1)[0]
	runner.check(is_equal_approx(horde._batch.colors[0].a, 0.25) and Color(horde._batch.colors[0], 1.0).is_equal_approx(owner), "W5 the ring is drawn first, in the owner colour, got %s" % horde._batch.colors[0])
	var anchor: Vector2 = Iso.world_to_plane(Vector2(8.5, 8.5))
	runner.check(absf(horde._batch.points[0].x - anchor.x) <= 11.5 and absf(horde._batch.points[0].y - anchor.y) <= 6.0, "W5 the ring lies on the ground under the unit")
	runner.check(not horde._batch.points.has(Vector2.ZERO) and horde._batch.points.size() == horde._batch.colors.size(), "W5 no white diamond")
	plain.free()
	horde.free()
	return true

func test_neon_reaches_structures_and_rings(runner) -> bool:
	runner.check(View.owner_color(1, true) == Palette.OWNER_BRIGHT[0] and View.owner_color(1) == Palette.OWNER_BASE[0], "W8 the structure tint takes the Neon hues")
	var states := _horde_states()
	var view = View.new()
	view.set_quality(GraphicsSettings.LOW)
	view.set_state(states[1], [])
	view._structure_key = [1, 2]
	view.set_bright_owners(true)
	runner.check(view._tint(1) == Palette.OWNER_BRIGHT[0], "W8 the view tints footprints with Neon hues")
	runner.check(view._structure_key.is_empty(), "W8 the structure layer is told to redraw")
	runner.check(Color(view._batch.colors[0], 1.0).is_equal_approx(Palette.OWNER_BRIGHT[0]), "W8 the horde ring follows Neon")
	view.free()
	return true

func test_default_biome_is_sand(runner) -> bool:
	var view = View.new()
	runner.check(view._terrain._colors.ground == Palette.ground(Palette.DEFAULT_BIOME).ground, "W1 a view starts on sand")
	view.free()
	return true

func test_selection_is_a_set_for_per_frame_loops(runner) -> bool:
	var sim = Fixture.make_world()
	var ids: Array[int] = []
	for i in 400: ids.append(sim.spawn(1, Vector2(2.5 + i % 28, 2.5 + floori(i / 28.0)), "usa_rifle_infantry"))
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	runner.check(view.selected_unit_lines().is_empty() and view.focus_targets().is_empty() and view.resume_candidate() == -1, "V34 nothing selected means no overlay work")
	view.set_state(sim.snapshot(), ids.slice(0, 150))
	runner.check(view._selection is Dictionary and view._selection.size() == 150 and view.selected_unit_lines().size() == 16 * view.pick_entities(Rect2(-1e6, -1e6, 2e6, 2e6)).filter(func(id: int) -> bool: return view._selection.has(id)).size(), "V34 each selected unit gets one set of brackets, looked up in a set")
	runner.check(view.resume_candidate() == -1, "V34 more than one selected never resumes")
	view.free()
	return true

# One world for the resolver table (PK1) and the scene's hover and click checks (PK2): [label, plane point, tier, id] rows.
static func pick_world(runner) -> Dictionary:
	var sim = Fixture.make_world(10000, Vector2i(48, 48))
	sim.add_player(2, 1000)
	sim.add_player(3, 1000)
	var hub: int = Fixture.add_completed(sim, 1, "frc_defence", Vector2i(40, 20))
	Fixture.load_unit(runner, sim, sim.spawn(1, Vector2(39.5, 20.5), "frc_rifle_infantry"), hub)
	var own: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_tank")
	var enemy: int = sim.spawn(2, Vector2(20.5, 10.5), "usa_tank")
	var ally: int = sim.spawn(3, Vector2(10.5, 20.5), "usa_tank")
	var behind: int = sim.spawn(1, Vector2(30.5, 10.5), "usa_tank")
	var in_front: int = sim.spawn(2, Vector2(32.5, 10.5), "usa_tank")
	sim._entities[in_front].position = [30.6, 10.6]
	var ground: int = sim.spawn(1, Vector2(36.55, 10.55), "usa_tank")
	var heli: int = sim.spawn(1, Vector2(36.5, 10.5), "usa_collector")
	var rider: int = sim.spawn(1, Vector2(9.5, 37.5), "usa_rifle_infantry")
	var plant: int = Fixture.add_completed(sim, 2, "usa_power_plant", Vector2i(9, 37))
	var neighbour: int = Fixture.add_completed(sim, 2, "usa_power_plant", Vector2i(24, 37))
	var own_plant: int = Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(26, 37))
	var pile: int = sim.add_supply_source(Vector2i(30, 30), 8)
	var lift := Vector2(0, -8)
	var rows: Array = [
		["own unit", Iso.world_to_plane(Vector2(10.5, 10.5)) + lift, "unit", own],
		["enemy unit", Iso.world_to_plane(Vector2(20.5, 10.5)) + lift, "unit", enemy],
		["allied unit", Iso.world_to_plane(Vector2(10.5, 20.5)) + lift, "unit", ally],
		["own unit behind an enemy drawn in front", Iso.world_to_plane(Vector2(30.5, 10.5)) + lift, "unit", behind],
		["own aircraft over an own ground unit", Iso.world_to_plane(Vector2(36.5, 10.5)) + Vector2(0, -20.5), "unit", heli],
		["unit on a building footprint", Iso.world_to_plane(Vector2(9.5, 37.5)) + lift, "unit", rider],
		["enemy building", Iso.world_to_plane(Vector2(10.5, 38.5)), "building", plant],
		["own building", Iso.world_to_plane(Vector2(27.0, 38.0)), "building", own_plant],
		["pile", Iso.world_to_plane(Vector2(31.5, 31.5)), "pile", pile],
		["ground", Iso.world_to_plane(Vector2(44.5, 44.5)), "ground", -1],
		["unit inside a hub", Iso.world_to_plane(Vector2(40.5, 20.5)), "building", hub],
		["own building on the edge it shares with an older enemy one", Iso.world_to_plane(Vector2(26.0, 38.0)), "building", own_plant]]
	return {"sim": sim, "rows": rows, "in_front": in_front, "ground_unit": ground, "neighbour": neighbour}

func test_resolve_pick_table(runner) -> bool:
	var world: Dictionary = pick_world(runner)
	var view = View.new()
	view.set_state(world.sim.snapshot(), [])
	var rows: Array = world.rows
	runner.check(view.pick_entity(rows[3][1], true) == world.in_front and view.pick_entity(rows[4][1]) == world.ground_unit and view.pick_object(rows[11][1]) == world.neighbour, "PK1 fixture: the enemy is drawn in front of the own unit, the ground-layer order would pick the ground unit under the aircraft, and id order the enemy building on the shared edge")
	for row: Array in rows:
		var got: Dictionary = view.resolve_pick(row[1]) if view.has_method("resolve_pick") else {}
		runner.check(got == {"tier": row[2], "id": row[3]}, "PK1 %s: %s %d, got %s" % [row[0], row[2], row[3], got])
	view.free()
	return true

func test_pick_target_skips_teammate(runner) -> bool:
	var view = View.new()
	var sim = CombatFixture.world()
	sim.add_player(1, 1000, "human", 1)
	sim.add_player(2, 1000, "human", 1)
	sim.add_player(3, 1000, "human", 2)
	var mate_unit: int = sim.spawn(2, Vector2(10.5, 10.5), "usa_light_vehicle")
	var foe_unit: int = sim.spawn(3, Vector2(20.5, 10.5), "usa_light_vehicle")
	var mate_building: int = Fixture.add_completed(sim, 2, "usa_factory", Vector2i(10, 20))
	var foe_building: int = Fixture.add_completed(sim, 3, "usa_factory", Vector2i(20, 20))
	view.set_state(sim.snapshot(), [])
	var lift := Vector2(0, -8)
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(10.5, 10.5)) + lift, 1) == -1, "V11 a teammate's unit is no target")
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(11, 21)), 1) == -1, "V11 a teammate's building is no target")
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(20.5, 10.5)) + lift, 1) == foe_unit, "V11 an enemy unit still is")
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(21, 21)), 1) == foe_building, "V11 an enemy building still is")
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(10.5, 10.5)) + lift, 3) == mate_unit, "V11 the other team's seat can target it")
	runner.check(view.pick_target(Iso.world_to_plane(Vector2(11, 21)), 3) == mate_building, "V11 and the building")
	view.free()
	return true

const Orders = preload("res://scripts/match/orders.gd")

func _contained_world(host_kind: String, with_rider: bool) -> Array:
	var sim = Fixture.make_world(10000, Vector2i(48, 48))
	var host: int = sim.spawn(1, Vector2(10.5, 10.5), host_kind) if host_kind == "usa_light_vehicle" else Fixture.add_completed(sim, 1, host_kind, Vector2i(10, 10))
	var rider: int = sim.spawn(1, Vector2(12.5, 10.5), "frc_rifle_infantry" if host_kind == "frc_defence" else "usa_rifle_infantry") if with_rider else -1
	sim.spawn(1, Vector2(30.5, 30.5), "usa_tank")
	if with_rider: sim._entities[rider].hp -= 1000
	return [sim, host, rider]

func _view_of(sim, selected: Array[int], quality: int) -> View:
	var view = View.new()
	view.set_quality(quality)
	view.set_state(sim.snapshot(), selected)
	return view

func _bar_ids(view: View) -> Array:
	return Array(view._order).filter(func(i: int) -> bool: return view._wants_bar(view._unit_items[i])).map(func(i: int) -> int: return view._rows.id[i])

func _drawn_state(sim, rider: int) -> Dictionary:
	var high = _view_of(sim, [rider], GraphicsSettings.HIGH)
	var low = _view_of(sim, [rider], GraphicsSettings.LOW)
	var found := {"bodies": low._batch.triangle_count, "shadows": high._batch.triangle_count - low._batch.triangle_count, "bars": _bar_ids(low), "lines": low.selected_unit_lines().size()}
	found.listed = WorldBatch.objects(sim.snapshot()).any(func(item: Dictionary) -> bool: return item.id == rider)
	var orders := Orders.new(null)
	orders.selected_ids.assign([rider])
	orders.inspected_id = rider
	orders.prune(low._state)
	found.kept = orders.selected_ids.duplicate()
	found.inspected = orders.inspected_id
	high.free()
	low.free()
	return found

func test_contained_units_leave_the_view(runner) -> bool:
	for host_kind: String in ["usa_light_vehicle", "frc_defence"]:
		var empty: Array = _contained_world(host_kind, false)
		var none: Dictionary = _drawn_state(empty[0], -1)
		var world: Array = _contained_world(host_kind, true)
		var sim = world[0]
		var rider: int = world[2]
		var outside: Dictionary = _drawn_state(sim, rider)
		runner.check(outside.bodies > none.bodies and outside.shadows > none.shadows and outside.bars == [rider] and outside.lines > 0 and outside.kept == [rider], "CV1 %s a rider outside has body, shadow, bar, selection" % host_kind)
		Fixture.load_unit(runner, sim, rider, world[1])
		var inside: Dictionary = _drawn_state(sim, rider)
		runner.check(inside.bodies == none.bodies, "CV1 %s no body for a rider inside" % host_kind)
		runner.check(inside.shadows == none.shadows, "CV1 %s no shadow for a rider inside" % host_kind)
		runner.check(inside.bars.is_empty(), "CV1 %s no health bar for a rider inside" % host_kind)
		runner.check(inside.lines == 0, "CV1 %s no selection diamond for a rider inside" % host_kind)
		runner.check(outside.listed and not inside.listed, "CV1 %s the shared object list leaves out a rider inside" % host_kind)
		runner.check(inside.kept.is_empty(), "CV1 %s a boarded rider leaves the selection" % host_kind)
		runner.check(outside.inspected == rider and inside.inspected == -1, "CV1 %s a boarded rider is no longer inspected" % host_kind)
		runner.check(Fixture.send(sim, {"type": "unload", "target_id": world[1]}).ok, "CV1 %s unload accepted" % host_kind)
		sim.step()
		var out: Dictionary = _drawn_state(sim, rider)
		runner.check(out.bodies == outside.bodies and out.shadows == outside.shadows and out.bars == [rider], "CV1 %s an unloaded rider is drawn again" % host_kind)
	return true

func test_riders_still_shoot_visibly(runner) -> bool:
	var sim = Fixture.make_world(10000, Vector2i(48, 48))
	sim.add_player(2, 1000)
	var car: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rider: int = sim.spawn(1, Vector2(12.5, 10.5), "usa_rifle_infantry")
	var foe: int = sim.spawn(2, Vector2(16.5, 10.5), "usa_tank")
	Fixture.load_unit(runner, sim, rider, car)
	var director := _shot_director(rider, foe)
	var view = View.new()
	view.set_visuals(director)
	view.set_state(sim.snapshot(), [])
	var types: Array = director.effects().filter(func(effect: Dictionary) -> bool: return effect.id == rider).map(func(effect: Dictionary) -> StringName: return effect.type)
	runner.check(types.has(&"muzzle") and types.has(&"dash"), "CV2 a rider inside a Scout Car still shows muzzle flash and tracer, got %s" % [types])
	view.free()
	return true
