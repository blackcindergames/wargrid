@warning_ignore_start("untyped_declaration")
extends RefCounted

const View = preload("res://scripts/presentation/world_view.gd")
const MapMarks = preload("res://scripts/presentation/map_marks.gd")
const Terrain = preload("res://scripts/presentation/terrain_view.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Scene = preload("res://scenes/skirmish.tscn")
const SelectionBox = preload("res://scripts/match/selection_box.gd")
const Construction = preload("res://scripts/simulation/construction.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const GraphicsSettings = preload("res://scripts/presentation/graphics_settings.gd")
const Economy = preload("res://scripts/simulation/economy_definitions.gd")
# The coral-lightness pick B for refused placement (user, 2026-12-07); the HUD's warn stays #f47b6c.
const REFUSED := Color("ff9585")

func cases() -> Array[Callable]:
	return [test_unit_selection_is_white_diamond, test_inspected_and_selected_footprints, test_small_infantry_keeps_a_closed_diamond, test_building_brackets_draw_under_the_bodies, test_hover_brackets_on_any_object, test_hover_is_the_selection_at_45_percent, test_building_hover_draws_under_the_bodies, test_hover_leaves_a_boarded_unit, test_drag_preview_brackets, test_attack_reticle, test_placement_cells, test_placement_colours, test_placement_body_at_55_percent, test_placement_body_draws_under_the_marks, test_placement_body_follows_the_spot, test_placement_body_ends_with_placement, test_placement_body_swaps_kind_in_place, test_placement_body_follows_zoom_and_neon, test_other_marks_stay_white, test_destination_mark_for_selected_ordered_units, test_destination_mark_dedups_by_cell, test_destination_mark_lifetime, test_destination_mark_not_for_attack_on_unit, test_destination_mark_not_for_chasing_units, test_destination_mark_not_for_collectors_or_attack_move, test_destination_mark_not_for_builders_walking_to_their_site, test_destination_mark_not_under_live_hint, test_destination_mark_replaced_at_reorder_click, test_destination_mark_replaced_by_a_second_click, test_destination_mark_not_for_retaliators_walking_home, test_destination_mark_only_for_own_units, test_destination_mark_for_units_boarding, test_supply_band, test_defence_ring, test_rally_pole_and_flag, test_dashed_target_line, test_resume_footprint_dashed, test_dashes_keep_screen_length, test_line_widths_keep_screen_size, test_order_ring_closes_on_its_own, test_map_edge_faces, test_canvas_colour_follows_the_match, test_selection_box_is_white]

func _world() -> Array:
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 10000)
	sim.add_player(2, 10000)
	Fixture.reveal(sim)
	var own: int = sim.spawn(1, Vector2(6.5, 7.5), "usa_tank")
	var foe: int = sim.spawn(2, Vector2(12.5, 7.5), "usa_tank")
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(16, 16))
	return [sim, own, foe, factory]

func _marks(view) -> MapMarks:
	return view.collect_marks()

func _count(marks: MapMarks, width: float, colour: Color = Color.WHITE) -> int:
	return marks.stroke(width, colour).size() >> 1

func _faint_count(marks: MapMarks, width: float) -> int:
	return marks.faint(width).size() >> 1

func _all_empty(marks: MapMarks) -> bool:
	return marks.passes(1.0).is_empty()

func test_unit_selection_is_white_diamond(runner) -> bool:
	var world: Array = _world()
	var view = View.new()
	view.set_state(world[0].snapshot(), [])
	runner.check(_all_empty(_marks(view)), "MM1 nothing selected or hovered draws no mark")
	var picked: Array[int] = [world[1]]
	view.set_state(world[0].snapshot(), picked)
	var marks: MapMarks = _marks(view)
	runner.check(_count(marks, MapMarks.UNIT_LINE) == 8 and marks.stroke(MapMarks.UNIT_LINE) == view.selected_unit_lines(), "MM1 a selected unit is four corner brackets at 1.25")
	var lines: PackedVector2Array = view.selected_unit_lines()
	var diamond: PackedVector2Array = view._diamond_corners("usa_tank", Vector2(6.5, 7.5))
	var edge: float = diamond[0].distance_to(diamond[1])
	runner.check(lines[1] == diamond[0] and lines[2] == diamond[0] and is_equal_approx(lines[0].distance_to(lines[1]), edge * 0.25) and is_equal_approx(lines[2].distance_to(lines[3]), edge * 0.25), "MM1 each bracket runs 0.25 of the ground diamond's edge from its corner")
	runner.check(MapMarks.UNDER == Color(14.0 / 255.0, 18.0 / 255.0, 22.0 / 255.0, 0.78) and MapMarks.UNDER_EXTRA == 2.0, "MM1 under-stroke rgba(14,18,22,0.78), 2 px wider")
	view.free()
	return true

func test_inspected_and_selected_footprints(runner) -> bool:
	var world: Array = _world()
	var state: Dictionary = world[0].snapshot()
	state.sources = [{"id": 900, "origin": [2, 20], "boxes": 10, "active_collector_id": null}]
	var view = View.new()
	view.set_state(state, [])
	view.set_inspected(world[2])
	var marks: MapMarks = _marks(view)
	runner.check(_count(marks, MapMarks.UNIT_LINE) == 8 and _count(marks, MapMarks.BUILDING_LINE) == 0, "MM2 an inspected enemy unit takes the white brackets, no red box")
	view.set_inspected(900)
	var ground: MapMarks = view.collect_ground_marks()
	runner.check(_count(_marks(view), MapMarks.BUILDING_LINE) == 0 and _count(ground, MapMarks.BUILDING_LINE) == 8 and ground.stroke(MapMarks.BUILDING_LINE)[1] == Iso.world_to_plane(Vector2(2, 20)), "MM2 an inspected pile takes white brackets at its footprint corners at 1.5, on the ground")
	view.set_inspected(-1)
	var building: Array[int] = [world[3]]
	view.set_state(state, building)
	marks = _marks(view)
	ground = view.collect_ground_marks()
	runner.check(_count(ground, MapMarks.BUILDING_LINE) == 8 and _count(marks, MapMarks.BUILDING_LINE) == 0 and _count(marks, MapMarks.UNIT_LINE) == 0, "MM2 a selected building is its white brackets at 1.5, on the ground")
	view.free()
	return true

func test_small_infantry_keeps_a_closed_diamond(runner) -> bool:
	var sim = Fixture.make_world(10000, Vector2i(32, 32))
	var rifle: Array[int] = [sim.spawn(1, Vector2(10.5, 10.5), "usa_rifle_infantry")]
	var view = View.new()
	view.set_state(sim.snapshot(), rifle)
	var diamond: PackedVector2Array = view._diamond_corners("usa_rifle_infantry", Vector2(10.5, 10.5))
	var edge: float = diamond[0].distance_to(diamond[1])
	view.set_zoom(2.0)
	var lines: PackedVector2Array = view.selected_unit_lines()
	runner.check(lines.size() == 16 and is_equal_approx(lines[0].distance_to(lines[1]), edge * 0.25), "MM16 zoomed in, infantry brackets run 0.25 of the edge")
	view.set_zoom(1.0)
	lines = view.selected_unit_lines()
	runner.check(lines.size() == 16 and is_equal_approx(lines[0].distance_to(lines[1]), 4.0), "MM16 when 0.25 of the edge is under 4 screen px, the tick is 4 px, got %f" % lines[0].distance_to(lines[1]))
	view.set_zoom(0.5)
	runner.check(view.selected_unit_lines() == MapMarks.outline(diamond), "MM16 when 4 px exceeds 0.45 of the edge, the unit keeps the small closed diamond")
	for zoom: float in [0.63, 0.79]:
		view.set_zoom(zoom)
		runner.check(view.selected_unit_lines() == MapMarks.outline(diamond), "MM16 at the zoom stop %.2f the infantry diamond is still closed" % zoom)
	view.set_zoom(0.89)
	runner.check(view.selected_unit_lines() == MapMarks.corner_ticks(diamond, 4.0 / 0.89 / edge), "MM16 at the zoom stop 0.89 the infantry diamond opens into brackets")
	view.free()
	return true

func test_building_brackets_draw_under_the_bodies(runner) -> bool:
	var world: Array = _world()
	var state: Dictionary = world[0].snapshot()
	state.sources = [{"id": 900, "origin": [2, 20], "boxes": 10, "active_collector_id": null}]
	var view = View.new()
	runner.root.add_child(view)
	view.set_state(state, [])
	await runner.process_frame
	var ground: Node2D = view.get_node("Arrival")
	runner.check(ground.show_behind_parent and ground.get_index() < view.get_node("Bodies").get_index() and view.hints().is_empty() and view.drawn_ground_marks.is_empty(), "MM17 fixture: the ground layer sits under Bodies, no ring, nothing marked")
	var factory: Dictionary = state.buildings.filter(func(row: Dictionary) -> bool: return row.id == world[3])[0]
	var factory_marks: PackedVector2Array = MapMarks.brackets(view._footprint(factory), 1.0)
	var picked: Array[int] = [world[3]]
	view.set_state(state, picked)
	await runner.process_frame
	runner.check(factory_marks.size() == 16 and view.drawn_ground_marks == factory_marks and _count(_marks(view), MapMarks.BUILDING_LINE) == 0, "MM17 a selected building's brackets draw on the ground layer with no live ring, none above the bodies")
	var none: Array[int] = []
	view.set_state(state, none)
	await runner.process_frame
	runner.check(view.drawn_ground_marks.is_empty(), "MM17 deselecting clears the ground brackets")
	view.set_inspected(900)
	await runner.process_frame
	runner.check(view.drawn_ground_marks == MapMarks.brackets(view._footprint(state.sources[0]), 1.0), "MM17 an inspected pile draws its ground brackets")
	view.set_inspected(world[3])
	await runner.process_frame
	runner.check(view.drawn_ground_marks == factory_marks, "MM17 switching the inspected object moves the ground brackets")
	view.set_inspected(-1)
	await runner.process_frame
	runner.check(view.drawn_ground_marks.is_empty(), "MM17 clearing the inspection clears the ground brackets")
	view.free()
	return true

func test_hover_brackets_on_any_object(runner) -> bool:
	var world: Array = _world()
	var view = View.new()
	view.set_state(world[0].snapshot(), [])
	for id: int in [world[1], world[2]]:
		view.set_hovered(id)
		var marks: MapMarks = _marks(view)
		runner.check(_faint_count(marks, MapMarks.UNIT_LINE) == 8 and _count(marks, MapMarks.UNIT_LINE) == 0, "MM3 hovering unit %d draws faint brackets at 1.25" % id)
	view.set_hovered(world[1])
	var diamond: PackedVector2Array = view._diamond_corners("usa_tank", Vector2(6.5, 7.5))
	runner.check(_marks(view).faint(MapMarks.UNIT_LINE) == MapMarks.brackets(diamond, 1.0), "MM3 a hovered unit takes the selection's bracket shape")
	var picked: Array[int] = [world[1]]
	view.set_state(world[0].snapshot(), picked)
	runner.check(_marks(view).faint(MapMarks.UNIT_LINE) == view.selected_unit_lines(), "MM3 hovering a selected unit repeats its brackets exactly")
	var none: Array[int] = []
	view.set_state(world[0].snapshot(), none)
	view.set_hovered(world[3])
	var footprint: PackedVector2Array = view._footprint(world[0].snapshot().buildings[0])
	var ground: MapMarks = view.collect_ground_marks()
	runner.check(ground.faint(MapMarks.BUILDING_LINE) == MapMarks.brackets(footprint, 1.0) and _all_empty(_marks(view)), "MM3 a hovered building draws faint brackets at 1.5 on the ground, nothing above the bodies")
	view.set_hovered(-1)
	runner.check(_all_empty(_marks(view)) and _all_empty(view.collect_ground_marks()), "MM3 nothing hovered, no marks")
	view.free()
	return true

func test_hover_is_the_selection_at_45_percent(runner) -> bool:
	var marks := MapMarks.new()
	marks.add(PackedVector2Array([Vector2.ZERO, Vector2(10, 0)]), MapMarks.UNIT_LINE)
	marks.add_faint(PackedVector2Array([Vector2.ZERO, Vector2(0, 10)]), MapMarks.UNIT_LINE)
	marks.fill(MapMarks.flag(Vector2.ZERO))
	var passes: Array = marks.passes(1.0)
	var colors: Array = passes.map(func(line: Array) -> Color: return line[1])
	var widths: Array = passes.map(func(line: Array) -> float: return line[2])
	var faint_under := Color(MapMarks.UNDER, MapMarks.UNDER.a * 0.45)
	runner.check(colors == [MapMarks.UNDER, faint_under, MapMarks.UNDER, Color.WHITE, Color(1, 1, 1, 0.6), Color.WHITE], "MM3 faint white at 60 %% and under-stroke at 45 %% of its own, every under-stroke before any white, got %s" % [colors])
	runner.check(widths == [MapMarks.UNIT_LINE + MapMarks.UNDER_EXTRA, MapMarks.UNIT_LINE + MapMarks.UNDER_EXTRA, MapMarks.FLAG_EDGE, 0.0, MapMarks.UNIT_LINE, MapMarks.UNIT_LINE], "MM3 the faint marks keep the selection's widths, got %s" % [widths])
	for zoom: float in [0.5, 1.0, 2.0]:
		var scaled: Array = marks.passes(zoom).map(func(line: Array) -> float: return line[2] * zoom)
		runner.check(scaled == widths, "MM3 at zoom %.1f the faint under-stroke and white keep their screen widths, got %s" % [zoom, scaled])
	return true

func test_building_hover_draws_under_the_bodies(runner) -> bool:
	var world: Array = _world()
	var state: Dictionary = world[0].snapshot()
	var view = View.new()
	runner.root.add_child(view)
	view.set_state(state, [])
	await runner.process_frame
	var footprint: PackedVector2Array = MapMarks.brackets(view._footprint(state.buildings[0]), 1.0)
	view.set_hovered(world[3])
	await runner.process_frame
	runner.check(view.drawn_ground_hover == footprint and _all_empty(_marks(view)), "MM3 a hovered building redraws the ground layer with its faint brackets, none above the bodies")
	var picked: Array[int] = [world[3]]
	view.set_state(state, picked)
	await runner.process_frame
	runner.check(view.drawn_ground_hover == footprint and view.drawn_ground_marks == footprint and _all_empty(_marks(view)), "MM3 hovering a selected building keeps both marks on the ground, so its far corner stays hidden")
	view.set_hovered(world[1])
	await runner.process_frame
	runner.check(view.drawn_ground_hover.is_empty() and _faint_count(_marks(view), MapMarks.UNIT_LINE) == 8, "MM3 moving the hover to a unit clears the ground hover")
	state.sources = [{"id": 900, "origin": [2, 20], "boxes": 10, "active_collector_id": null}]
	var nothing: Array[int] = []
	view.set_state(state, nothing)
	view.set_hovered(900)
	await runner.process_frame
	runner.check(view.drawn_ground_hover == MapMarks.brackets(view._footprint(state.sources[0]), 1.0) and not view.drawn_ground_hover.is_empty(), "MM3 a hovered supply pile draws faint brackets on the ground")
	view.free()
	return true

func test_hover_leaves_a_boarded_unit(runner) -> bool:
	var sim = Fixture.make_world(10000, Vector2i(48, 48))
	var car: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_light_vehicle")
	var rider: int = sim.spawn(1, Vector2(12.5, 10.5), "usa_rifle_infantry")
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	view.set_hovered(rider)
	runner.check(_faint_count(_marks(view), MapMarks.UNIT_LINE) == 8, "MM3 fixture: the rider outside is bracketed")
	Fixture.load_unit(runner, sim, rider, car)
	view.set_state(sim.snapshot(), [])
	runner.check(_all_empty(_marks(view)), "MM3 a hovered unit that boards loses its brackets with its body")
	view.free()
	return true

func test_drag_preview_brackets(runner) -> bool:
	var world: Array = _world()
	var view = View.new()
	view.set_state(world[0].snapshot(), [])
	var ids: Array[int] = [world[1]]
	view.set_drag_preview(ids)
	var diamond: PackedVector2Array = view._diamond_corners("usa_tank", Vector2(6.5, 7.5))
	runner.check(_marks(view).faint(MapMarks.UNIT_LINE) == MapMarks.brackets(diamond, 1.0) and _count(_marks(view), MapMarks.UNIT_LINE) == 0 and view.drag_preview() == ids, "MM4 the drag preview draws faint selection brackets on the unit the release would pick")
	view.set_hovered(world[1])
	runner.check(_faint_count(_marks(view), MapMarks.UNIT_LINE) == 8, "MM4 a unit both hovered and previewed is bracketed once, not darker")
	view.set_hovered(-1)
	var none: Array[int] = []
	view.set_drag_preview(none)
	runner.check(_all_empty(_marks(view)), "MM4 a cleared preview draws no brackets")
	view.free()
	return true

func test_attack_reticle(runner) -> bool:
	var world: Array = _world()
	var sim = world[0]
	Fixture.send(sim, {"type": "attack", "entity_ids": [world[1]], "target_id": world[2]})
	sim.step()
	var view = View.new()
	view.set_state(sim.snapshot(), [])
	runner.check(_count(_marks(view), MapMarks.RETICLE_LINE) == 0, "MM5 an unselected attacker draws no reticle")
	var picked: Array[int] = [world[1]]
	view.set_state(sim.snapshot(), picked)
	runner.check(view.focus_targets().has(world[2]), "MM5 fixture: the target is a focus target")
	var segments: PackedVector2Array = _marks(view).stroke(MapMarks.RETICLE_LINE)
	runner.check(segments.size() == 2 * (MapMarks.RING_STEPS + 4), "MM5 one ring and four ticks, got %d points" % segments.size())
	var foe: Dictionary = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.id == world[2])[0]
	var centre: Vector2 = Iso.world_to_plane(Vector2(foe.position[0], foe.position[1])) + Vector2(0, -8)
	var tick: PackedVector2Array = segments.slice(MapMarks.RING_STEPS * 2, MapMarks.RING_STEPS * 2 + 2)
	runner.check(tick[0].is_equal_approx(centre + Vector2(0, -6)) and tick[1].is_equal_approx(centre + Vector2(0, -3)), "MM5 ring 6, ticks of 3 inward, lifted 8, got %s" % tick)
	view.free()
	return true

func test_placement_cells(runner) -> bool:
	var world: Array = _world()
	var view = View.new()
	view.set_state(world[0].snapshot(), [])
	var cells: Array[Vector2i] = [Vector2i(8, 4), Vector2i(9, 4), Vector2i(8, 5), Vector2i(9, 5)]
	view.set_build_preview(cells, true)
	var free: Color = _token("free")
	var coral: Color = REFUSED
	var marks: MapMarks = _marks(view)
	runner.check(_count(marks, MapMarks.GHOST_LINE, free) == 4 and _count(marks, MapMarks.CROSS_LINE, free) == 0, "MM6 a valid footprint draws one outline of four edges at 1.25, no cross, got %d edges" % _count(marks, MapMarks.GHOST_LINE, free))
	var outline: PackedVector2Array = marks.stroke(MapMarks.GHOST_LINE, free)
	runner.check(outline[0] == Iso.world_to_plane(Vector2(8, 4)) and outline[4] == Iso.world_to_plane(Vector2(10, 6)), "MM6 the outline runs around the whole footprint, got %s" % outline)
	var blocked: Array[Vector2i] = [Vector2i(9, 5)]
	view.set_build_preview(cells, false, blocked)
	marks = _marks(view)
	runner.check(_count(marks, MapMarks.GHOST_LINE, coral) == 4 and _count(marks, MapMarks.CROSS_LINE, coral) == 2, "MM6 a partly blocked footprint crosses only its blocked cell, got %d cross lines" % _count(marks, MapMarks.CROSS_LINE, coral))
	var cross: PackedVector2Array = marks.stroke(MapMarks.CROSS_LINE, coral)
	runner.check(cross[0] == Iso.world_to_plane(Vector2(9.5, 5.22)) and cross[3] == Iso.world_to_plane(Vector2(9.78, 5.5)), "MM6 the X runs between the edge midpoints, 0.22 to 0.78")
	view.set_build_preview(cells, false, cells)
	runner.check(_count(_marks(view), MapMarks.CROSS_LINE, coral) == 8, "MM6 a whole-footprint cause crosses every cell")
	var none_blocked: Array[Vector2i] = []
	view.set_build_preview(cells, false, none_blocked)
	marks = _marks(view)
	runner.check(_count(marks, MapMarks.GHOST_LINE, coral) == 4 and _count(marks, MapMarks.CROSS_LINE, coral) == 0, "MM6 a refused ghost with no blocked cell keeps its outline and draws no cross")
	var none: Array[Vector2i] = []
	view.set_build_preview(none, false)
	runner.check(_all_empty(_marks(view)), "MM6 no placement, no cells")
	view.free()
	return true

func _token(name: String) -> Color:
	return ThemeDB.get_project_theme().get_color(name, &"Tokens")

func _is_under(colour: Color) -> bool:
	return Color(colour, 1.0).is_equal_approx(Color(MapMarks.UNDER, 1.0))

func _line_colours(marks: MapMarks) -> Array:
	var colours: Array = []
	for line: Array in marks.passes(1.0):
		if line[2] > 0.0 and not _is_under(line[1]) and not colours.has(line[1]): colours.append(line[1])
	return colours

func _tints(marks: MapMarks) -> Array:
	return marks.passes(1.0).filter(func(line: Array) -> bool: return line[2] == 0.0 and line[1] != Color.WHITE).map(func(line: Array) -> Array: return [line[0], line[1]])

static func _cell(cell: Vector2i) -> PackedVector2Array:
	var o := Vector2(cell)
	return PackedVector2Array([Iso.world_to_plane(o), Iso.world_to_plane(o + Vector2(1, 0)), Iso.world_to_plane(o + Vector2.ONE), Iso.world_to_plane(o + Vector2(0, 1))])

func test_placement_colours(runner) -> bool:
	var free: Color = _token("free")
	var coral: Color = REFUSED
	runner.check(free.to_html(false) == "65dfc4", "PC1 the free-spot token is the workshop turquoise, got #%s" % free.to_html(false))
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	var cells: Array[Vector2i] = [Vector2i(8, 4), Vector2i(9, 4), Vector2i(8, 5), Vector2i(9, 5)]
	view.set_build_preview(cells, true)
	runner.check(_line_colours(_marks(view)) == [free], "PC1 a free spot's outline is turquoise, got %s" % [_line_colours(_marks(view))])
	var expected: Array = cells.map(func(cell: Vector2i) -> Array: return [_cell(cell), Color(free, 0.35)])
	runner.check(_tints(view.collect_ground_marks()) == expected, "PC1 a free spot is tinted turquoise at 35 %% on the ground, got %s" % [_tints(view.collect_ground_marks())])
	var blocked: Array[Vector2i] = [Vector2i(9, 5)]
	view.set_build_preview(cells, false, blocked)
	var marks: MapMarks = _marks(view)
	runner.check(_line_colours(marks) == [coral], "PC2 a blocked spot's outline and cross are coral, got %s" % [_line_colours(marks)])
	var under: Array = marks.passes(1.0).filter(func(line: Array) -> bool: return line[1] == MapMarks.UNDER).map(func(line: Array) -> float: return line[2])
	runner.check(under.has(MapMarks.GHOST_LINE + MapMarks.UNDER_EXTRA) and under.has(MapMarks.CROSS_LINE + MapMarks.UNDER_EXTRA), "PC2 the coloured lines keep their dark under-stroke, got %s" % [under])
	expected = cells.map(func(cell: Vector2i) -> Array: return [_cell(cell), Color(coral, 0.35 if blocked.has(cell) else 0.35 * MapMarks.FAINT)])
	runner.check(_tints(view.collect_ground_marks()) == expected, "PC2 the blocked cell is tinted coral at 35 %%, the open cells muted at 45 %% of that, got %s" % [_tints(view.collect_ground_marks())])
	var none: Array[Vector2i] = []
	view.set_build_preview(none, false)
	runner.check(_tints(view.collect_ground_marks()).is_empty(), "PC3 no placement, no tint")
	view.free()
	return true

func _ghost_body(view) -> Dictionary:
	return view.placement_body() if view.has_method("placement_body") else {}

func _ghost_points(view) -> int:
	return view.placement_batch().points.size() if view.has_method("placement_batch") else -1

func _anchor(kind: String, origin: Vector2i) -> Vector2:
	return Vector2(origin) + Vector2(Economy.building(kind).footprint) / 2.0

# The finished building as the bodies pass draws it, in the placing player's colours.
func _ghost_drawn(view, kind: String, origin: Vector2i) -> bool:
	if not view.has_method("placement_batch"): return false
	var expected := WorldBatch.new()
	expected.build(WorldBatch.structure_items({"buildings": [{"id": 0, "kind": kind, "owner": view.local_player, "origin": [origin.x, origin.y], "completed": true}]}), {}, view.detail(), false)
	var drawn = view.placement_batch()
	return not expected.points.is_empty() and drawn.points == expected.points and drawn.colors == expected.colors

func test_placement_body_at_55_percent(runner) -> bool:
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	var kind := "usa_power_plant"
	view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), true, [], kind, "")
	var ghost: Node = view.get_node_or_null("PlacementGhost")
	runner.check(ghost is CanvasGroup and ghost.visible and is_equal_approx(ghost.self_modulate.a, 0.55), "PG1 the placing body is one CanvasGroup laid on at 55 %% (self_modulate), so its faces do not show through each other, got %s" % [ghost])
	var expected := {"kind": kind, "owner": view.local_player, "anchor": _anchor(kind, Vector2i(8, 4))}
	runner.check(_ghost_body(view) == expected, "PG1 the body is the placed kind, the placing player's, at the footprint centre, got %s" % [_ghost_body(view)])
	runner.check(_ghost_drawn(view, kind, Vector2i(8, 4)), "PG1 the ghost draws the finished building's own body in the placing player's colours, got %d points" % _ghost_points(view))
	view.free()
	return true

func test_placement_body_draws_under_the_marks(runner) -> bool:
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	var kind := "usa_power_plant"
	var blocked: Array[Vector2i] = [Vector2i(9, 5)]
	view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), false, blocked, kind, "own_unit")
	var ghost: Node = view.get_node_or_null("PlacementGhost")
	runner.check(ghost != null and ghost.show_behind_parent and ghost.get_index() > view.get_node("Bodies").get_index(), "PG2 the ghost draws after every body and before the view's own marks pass (behind the parent, after Bodies), got %s" % [ghost])
	var coral: Color = REFUSED
	var marks: MapMarks = _marks(view)
	runner.check(_count(marks, MapMarks.GHOST_LINE, coral) == 4 and _count(marks, MapMarks.CROSS_LINE, coral) == 2, "PG2 the outline and the blocked cell's cross stay in the marks pass, above the ghost")
	view.free()
	return true

func test_placement_body_follows_the_spot(runner) -> bool:
	var view = View.new()
	runner.root.add_child(view)
	view.set_state(_world()[0].snapshot(), [])
	var kind := "usa_power_plant"
	view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), true, [], kind, "")
	runner.check(_ghost_drawn(view, kind, Vector2i(8, 4)), "PG3 fixture: a free spot draws the body")
	await runner.process_frame
	var layer: Node2D = view.get_node("PlacementGhost").get_child(0)
	var draws: Array[int] = [0]
	layer.draw.connect(func() -> void: draws[0] += 1)
	var refused: Array[Vector2i] = Construction.cells(kind, Vector2i(12, 6))
	view.set_build_preview(refused, false, refused, kind, "edge")
	await runner.process_frame
	runner.check(draws[0] > 0 and layer.draw.is_connected(view._draw_placement_body), "PG3 the layer under the ghost redraws with the body's draw callback after the spot moves, got %d redraws" % draws[0])
	var ghost: Node = view.get_node_or_null("PlacementGhost")
	runner.check(ghost != null and ghost.self_modulate == Color(1, 1, 1, 0.55) and ghost.modulate == Color.WHITE, "PG3 a refused spot tints nothing: the group is white at 55 %%, got %s and %s" % [ghost.self_modulate, ghost.modulate])
	runner.check(_ghost_body(view).get("anchor") == _anchor(kind, Vector2i(12, 6)) and ghost != null and ghost.visible and is_equal_approx(ghost.self_modulate.a, 0.55), "PG3 a refused spot keeps the body at 55 %% and moves it with the ghost, got %s" % [_ghost_body(view)])
	runner.check(_ghost_drawn(view, kind, Vector2i(12, 6)), "PG3 a refused spot draws the body in the owner's colours, never coral (the picked blocked picture)")
	var defence := "usa_defence"
	view.set_build_preview(Construction.cells(defence, Vector2i(8, 4)), true, [], defence, "")
	runner.check(_ghost_body(view).get("kind") == defence and _ghost_drawn(view, defence, Vector2i(8, 4)), "PG3 another kind draws its own body, got %s" % [_ghost_body(view)])
	view.free()
	return true

func test_placement_body_ends_with_placement(runner) -> bool:
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	var kind := "usa_power_plant"
	view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), true, [], kind, "")
	var ghost: Node = view.get_node_or_null("PlacementGhost")
	runner.check(ghost != null and ghost.visible and _ghost_points(view) > 0, "PG4 fixture: placing shows the body, got %s and %d points" % [ghost, _ghost_points(view)])
	var none: Array[Vector2i] = []
	view.set_build_preview(none, false)
	runner.check(ghost != null and not ghost.visible and _ghost_body(view).is_empty() and _ghost_points(view) == 0, "PG4 ending placement drops the body, got %s and %d points" % [_ghost_body(view), _ghost_points(view)])
	view.free()
	return true

# Power plant and barracks share a 2x2 footprint and have no range ring, so the preview's early return sees one answer.
func test_placement_body_swaps_kind_in_place(runner) -> bool:
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	var cells: Array[Vector2i] = Construction.cells("usa_power_plant", Vector2i(8, 4))
	view.set_build_preview(cells, true, [], "usa_power_plant", "")
	var builds = view.get("ghost_builds")
	view.set_build_preview(cells, true, [], "usa_barracks", "")
	runner.check(_ghost_body(view).get("kind") == "usa_barracks" and _ghost_drawn(view, "usa_barracks", Vector2i(8, 4)), "PG7 another kind on the same footprint replaces the body, got %s" % [_ghost_body(view)])
	runner.check(builds != null and view.get("ghost_builds") == builds + 1, "PG7 the swap builds the body once, got %s after %s" % [view.get("ghost_builds"), builds])
	view.set_build_preview(cells, true, [], "usa_barracks", "")
	runner.check(builds != null and view.get("ghost_builds") == builds + 1, "PG7 a repeated answer does not rebuild the body, got %s" % [view.get("ghost_builds")])
	view.free()
	return true

func test_placement_body_follows_zoom_and_neon(runner) -> bool:
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	var kind := "usa_power_plant"
	view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), true, [], kind, "")
	var near: int = view.detail()
	view.set_zoom(0.63)
	runner.check(view.detail() != near and _ghost_drawn(view, kind, Vector2i(8, 4)), "PG8 zooming out redraws the body at the far detail, got detail %d after %d" % [view.detail(), near])
	view.set_zoom(1.0)
	var high: int = view.detail()
	view.set_quality(GraphicsSettings.LOW)
	runner.check(view.detail() != high and _ghost_drawn(view, kind, Vector2i(8, 4)), "PG8 a quality change while placing redraws the body at the new detail, got detail %d after %d" % [view.detail(), high])
	view.set_bright_owners(true)
	var bright: WorldBatch = _built_at_8_4(view, kind, true)
	runner.check(view.has_method("placement_batch") and view.placement_batch().colors == bright.colors and bright.colors != _built_at_8_4(view, kind, false).colors, "PG8 neon mode redraws the body in the bright owner colours")
	view.free()
	return true

func _built_at_8_4(view, kind: String, bright: bool) -> WorldBatch:
	var batch := WorldBatch.new()
	batch.bright_owners = bright
	batch.build(WorldBatch.structure_items({"buildings": [{"id": 0, "kind": kind, "owner": view.local_player, "origin": [8, 4], "completed": true}]}), {}, view.detail(), false)
	return batch

func test_other_marks_stay_white(runner) -> bool:
	var world: Array = _world()
	var sim = world[0]
	Fixture.send(sim, {"type": "attack", "entity_ids": [world[1]], "target_id": world[2]})
	sim.step()
	var state: Dictionary = sim.snapshot()
	state.buildings.filter(func(row: Dictionary) -> bool: return row.id == world[3])[0].rally = [17.5, 21.5]
	var view = View.new()
	var picked: Array[int] = [world[1], world[3]]
	view.set_state(state, picked)
	var now: int = Time.get_ticks_usec()
	view.add_hint(Vector2(5, 5), now)
	runner.check(not view.focus_targets().is_empty() and not view.rally_marker().is_empty() and not view.order_hint(now + 100000).is_empty(), "PC4 fixture: an attack reticle, a rally and the move chevrons are shown")
	var cells: Array[Vector2i] = [Vector2i(8, 4), Vector2i(9, 4)]
	view.set_build_preview(cells, false, cells)
	var marks: MapMarks = _marks(view)
	runner.check(marks.stroke(MapMarks.RETICLE_LINE).size() > 0 and marks.stroke(MapMarks.RALLY_LINE).size() > 0 and marks.fills().size() == 1, "PC4 the reticle, rally line and flag stay in the white strokes")
	runner.check(_line_colours(marks) == [Color.WHITE, REFUSED], "PC4 while placing, the selection, reticle and rally stay white beside the coral spot, got %s" % [_line_colours(marks)])
	var ground: MapMarks = view.collect_ground_marks(now + 100000)
	runner.check(ground.stroke(MapMarks.ORDER_RING_LINE).size() > 0 and _line_colours(ground) == [Color.WHITE], "PC4 the move chevrons stay white, got %s" % [_line_colours(ground)])
	view.free()
	return true

# The quiet mark is the move hint's converged chevrons, at 200 ms inside the hold.
func _converged_hint(point: Vector2) -> PackedVector2Array:
	var view = View.new()
	view.add_hint(point, 0)
	var lines: PackedVector2Array = view.collect_ground_marks(200000).stroke(MapMarks.ORDER_RING_LINE)
	view.free()
	return lines

static func _same(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size(): return false
	for i in a.size():
		if not a[i].is_equal_approx(b[i]): return false
	return true

# One mark per point, in any order, and nothing else.
func _marks_at(drawn: PackedVector2Array, points: Array) -> bool:
	var marks: Array = points.map(func(point: Vector2) -> PackedVector2Array: return _converged_hint(point))
	var size: int = marks[0].size() if not marks.is_empty() else 0
	if size == 0 or drawn.size() != size * marks.size(): return drawn.is_empty() and marks.is_empty()
	for mark: PackedVector2Array in marks:
		var found: bool = false
		for start in range(0, drawn.size(), size): found = found or _same(drawn.slice(start, start + size), mark)
		if not found: return false
	return true

func _ordered(state: Dictionary, ids: Array) -> bool:
	for entity: Dictionary in state.entities:
		if ids.has(entity.id) and entity.get("order") == null: return false
	return true

func _open_world(size: int = 48, controller: String = "human") -> RefCounted:
	var sim = Simulation.new([], Vector2i(size, size))
	sim.add_player(1, 10000, controller)
	sim.add_player(2, 10000)
	return Fixture.reveal(sim)

func _spawn_row(sim, kind: String, from: Vector2, count: int) -> Array[int]:
	var ids: Array[int] = []
	for i in count: ids.append(sim.spawn(1, from + Vector2(i % 10, floorf(i / 10.0)), kind))
	return ids

func _move(sim, ids: Array[int], to: Vector2) -> void:
	Fixture.send(sim, {"type": "move", "entity_ids": ids, "target": [to.x, to.y]})

static func _both(a: Array[int], b: Array[int]) -> Array[int]:
	var ids: Array[int] = a.duplicate()
	ids.append_array(b)
	return ids

func _shown(runner, view, sim, selected: Array[int]) -> PackedVector2Array:
	view.set_state(sim.snapshot(), selected)
	await runner.process_frame
	return view.drawn_destination_marks

func test_destination_mark_for_selected_ordered_units(runner) -> bool:
	var sim = _open_world()
	var tanks: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 3)
	_move(sim, tanks, Vector2(30.5, 30.5))
	Fixture.steps(sim, 2)
	runner.check(_ordered(sim.snapshot(), tanks), "OD1 fixture: the three tanks carry the move order")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, tanks)
	runner.check(_marks_at(drawn, [Vector2(30.5, 30.5)]), "OD1 three selected tanks moved to one cell show one quiet mark there, got %d points" % drawn.size())
	var inked: PackedVector2Array = view.collect_ground_marks().faint(MapMarks.ORDER_RING_LINE)
	runner.check(_marks_at(inked, [Vector2(30.5, 30.5)]), "OD1 the ground layer inks that mark in the faint channel, got %d faint points" % inked.size())
	var none: Array[int] = []
	drawn = await _shown(runner, view, sim, none)
	runner.check(drawn.is_empty(), "OD1 the same tanks unselected show no mark")
	view.free()
	return true

func test_destination_mark_dedups_by_cell(runner) -> bool:
	var sim = _open_world()
	var first: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 2)
	var second: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 8.5), 2)
	_move(sim, first, Vector2(30.5, 30.5))
	_move(sim, second, Vector2(30.5, 10.5))
	Fixture.steps(sim, 2)
	runner.check(_ordered(sim.snapshot(), _both(first, second)), "OD2 fixture: both groups carry their move orders")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, _both(first, second))
	runner.check(_marks_at(drawn, [Vector2(30.5, 30.5), Vector2(30.5, 10.5)]), "OD2 two groups sent to two cells show two marks, got %d points" % drawn.size())
	var crowd_sim = _open_world()
	var crowd: Array[int] = _spawn_row(crowd_sim, "usa_rifle_infantry", Vector2(2.5, 2.5), 100)
	_move(crowd_sim, crowd, Vector2(40.5, 40.5))
	Fixture.steps(crowd_sim, 2)
	runner.check(_ordered(crowd_sim.snapshot(), crowd), "OD2 fixture: all 100 soldiers carry the move order")
	drawn = await _shown(runner, view, crowd_sim, crowd)
	runner.check(_marks_at(drawn, [Vector2(40.5, 40.5)]), "OD2 100 units sent to one cell show one mark, got %d points" % drawn.size())
	var near_sim = _open_world()
	var left: Array[int] = _spawn_row(near_sim, "usa_tank", Vector2(4.5, 4.5), 2)
	var right: Array[int] = _spawn_row(near_sim, "usa_tank", Vector2(4.5, 8.5), 2)
	_move(near_sim, left, Vector2(30.2, 30.3))
	_move(near_sim, right, Vector2(30.8, 30.7))
	Fixture.steps(near_sim, 2)
	runner.check(_ordered(near_sim.snapshot(), _both(left, right)), "OD2 fixture: both groups carry their move orders into one cell")
	drawn = await _shown(runner, view, near_sim, _both(left, right))
	runner.check(_marks_at(drawn, [Vector2(30.2, 30.3)]), "OD2 two groups sent to two points in one cell show one mark, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_lifetime(runner) -> bool:
	var sim = _open_world()
	var tanks: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 3)
	_move(sim, tanks, Vector2(30.5, 30.5))
	Fixture.steps(sim, 2)
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, tanks)
	runner.check(_marks_at(drawn, [Vector2(30.5, 30.5)]), "OD3 the ground layer draws the mark after a frame, got %d points" % drawn.size())
	var none: Array[int] = []
	drawn = await _shown(runner, view, sim, none)
	runner.check(drawn.is_empty(), "OD3 deselecting removes the mark")
	drawn = await _shown(runner, view, sim, tanks)
	runner.check(_marks_at(drawn, [Vector2(30.5, 30.5)]), "OD3 selecting again brings it back")
	_move(sim, tanks, Vector2(12.5, 20.5))
	Fixture.steps(sim, 2)
	drawn = await _shown(runner, view, sim, tanks)
	runner.check(_marks_at(drawn, [Vector2(12.5, 20.5)]), "OD3 a new order moves the mark to the new point, got %d points" % drawn.size())
	var near: Array[int] = [tanks[0]]
	_move(sim, near, Vector2(6.5, 4.5))
	sim.step()
	drawn = await _shown(runner, view, sim, near)
	runner.check(_marks_at(drawn, [Vector2(6.5, 4.5)]), "OD3 one tank selected on a short move shows its mark, got %d points" % drawn.size())
	for i in 600:
		if Fixture.object(sim, near[0]).get("order") == null: break
		sim.step()
	runner.check(Fixture.object(sim, near[0]).get("order") == null, "OD3 fixture: the tank arrived and its order cleared")
	drawn = await _shown(runner, view, sim, near)
	runner.check(drawn.is_empty(), "OD3 the mark goes when the ORDERED flag clears on arrival, the selection unchanged")
	view.free()
	return true

func test_destination_mark_not_for_attack_on_unit(runner) -> bool:
	var sim = _open_world()
	var attacker: int = sim.spawn(1, Vector2(4.5, 4.5), "usa_tank")
	var control: Array[int] = [sim.spawn(1, Vector2(4.5, 12.5), "usa_tank")]
	var foe: int = sim.spawn(2, Vector2(26.5, 4.5), "usa_tank")
	Fixture.send(sim, {"type": "attack", "entity_ids": [attacker], "target_id": foe})
	_move(sim, control, Vector2(10.5, 30.5))
	Fixture.steps(sim, 3)
	var unit: Dictionary = Fixture.object(sim, attacker)
	var gap: float = Vector2(unit.position[0], unit.position[1]).distance_to(Vector2(26.5, 4.5)) - 2.0 * Registry.kind("usa_tank").get("radius", 0.0)
	runner.check(gap > 5.9 and unit.get("order") != null and unit.combat.target_id == foe, "OD4 fixture: the attacker walks at a target beyond weapon reach with an order, gap %f" % gap)
	var view = View.new()
	runner.root.add_child(view)
	var picked: Array[int] = [attacker, control[0]]
	var drawn: PackedVector2Array = await _shown(runner, view, sim, picked)
	runner.check(_marks_at(drawn, [Vector2(10.5, 30.5)]), "OD4 an attacker walking to its firing cell shows no mark; the moved control tank shows its own, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_not_for_chasing_units(runner) -> bool:
	var sim = _open_world(32, "ai")
	var guards: Array[int] = [sim.spawn(1, Vector2(2.5, 2.5), "usa_rifle_infantry"), sim.spawn(1, Vector2(2.5, 3.5), "usa_rifle_infantry")]
	var control: Array[int] = [sim.spawn(1, Vector2(20.5, 24.5), "usa_tank")]
	sim.spawn(2, Vector2(7.5, 2.5), "usa_builder")
	_move(sim, control, Vector2(26.5, 26.5))
	Fixture.steps(sim, 2)
	var chasing: bool = true
	for id in guards: chasing = chasing and Fixture.object(sim, id).combat.mode == "guard" and Fixture.object(sim, id).combat.target_id != null and Fixture.object(sim, id).get("order") != null
	runner.check(chasing, "OD5 fixture: both guards chase the builder out of their reach with an order")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, _both(guards, control))
	runner.check(_marks_at(drawn, [Vector2(26.5, 26.5)]), "OD5 guards chasing to their firing cells show no mark beside the control tank's, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_not_for_collectors_or_attack_move(runner) -> bool:
	var sim = _open_world()
	var collector: int = sim.spawn(1, Vector2(4.5, 4.5), "usa_collector")
	var pile: int = sim.add_supply_source(Vector2i(30, 30), 8)
	var group: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 12.5), 3)
	var control: Array[int] = [sim.spawn(1, Vector2(4.5, 20.5), "usa_tank")]
	Fixture.send(sim, {"type": "gather", "entity_ids": [collector], "source_id": pile})
	Fixture.send(sim, {"type": "attack_move", "entity_ids": group, "target": [24.5, 12.5]})
	_move(sim, control, Vector2(12.5, 40.5))
	Fixture.steps(sim, 3)
	var state: Dictionary = sim.snapshot()
	var walking: bool = Fixture.object(sim, collector).get("order") != null and Fixture.object(sim, collector).collection.enabled
	runner.check(walking, "OD6 fixture: the collector is on its way to the pile with an order")
	var marching: bool = _ordered(state, group)
	for id in group: marching = marching and Fixture.object(sim, id).combat.mode == "attack_move"
	runner.check(marching, "OD6 fixture: the attack-move group marches with orders")
	var view = View.new()
	runner.root.add_child(view)
	var picked: Array[int] = [collector]
	picked.append_array(group)
	picked.append_array(control)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, picked)
	runner.check(_marks_at(drawn, [Vector2(12.5, 40.5)]), "OD6 a collector on its way and an attack-move group show no mark beside the control tank's, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_not_for_builders_walking_to_their_site(runner) -> bool:
	var sim = Fixture.make_world()
	var builder: Array[int] = [1]
	Fixture.send(sim, {"type": "build", "builder_id": 1, "building_kind": "usa_power_plant", "origin": [24, 24]})
	Fixture.steps(sim, 2)
	var site: Dictionary = sim.snapshot().buildings[0]
	runner.check(_ordered(sim.snapshot(), builder) and site.builder_id == 1 and not site.completed, "OD7 fixture: the dozer walks to its new site with an order")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, builder)
	runner.check(drawn.is_empty(), "OD7 a dozer walking to the site it places shows no mark, got %d points" % drawn.size())
	_move(sim, builder, Vector2(4.5, 10.5))
	Fixture.steps(sim, 2)
	runner.check(_ordered(sim.snapshot(), builder) and sim.snapshot().buildings[0].builder_id == null, "OD7 fixture: a plain move leaves the site paused")
	drawn = await _shown(runner, view, sim, builder)
	runner.check(_marks_at(drawn, [Vector2(4.5, 10.5)]), "OD7 the same dozer given a plain move keeps its mark, got %d points" % drawn.size())
	Fixture.send(sim, {"type": "resume_build", "builder_id": 1, "building_id": site.id})
	Fixture.steps(sim, 2)
	runner.check(_ordered(sim.snapshot(), builder) and sim.snapshot().buildings[0].builder_id == 1, "OD7 fixture: the dozer walks back to resume its site")
	drawn = await _shown(runner, view, sim, builder)
	runner.check(drawn.is_empty(), "OD7 a dozer walking to resume its site shows no mark, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_not_under_live_hint(runner) -> bool:
	var sim = _open_world()
	var first: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 2)
	var second: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 8.5), 2)
	_move(sim, first, Vector2(30.5, 30.5))
	_move(sim, second, Vector2(30.5, 10.5))
	Fixture.steps(sim, 2)
	runner.check(_ordered(sim.snapshot(), _both(first, second)), "OD8 fixture: both groups carry their move orders")
	var view = View.new()
	runner.root.add_child(view)
	view.mark_clock_usec = 1000000
	view.add_hint(Vector2(30.2, 30.8), 900000)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, _both(first, second))
	runner.check(not view.order_hint(view.mark_clock_usec).is_empty(), "OD8 fixture: the move hint is live at 100 ms")
	runner.check(_marks_at(drawn, [Vector2(30.5, 10.5)]), "OD8 a live hint's cell shows no faint mark; the other cell keeps its own, got %d points" % drawn.size())
	view.mark_clock_usec = 900000 + MapMarks.CHEVRON_USEC + 1
	view.advance_frame(view.mark_clock_usec)
	drawn = await _shown(runner, view, sim, _both(first, second))
	runner.check(_marks_at(drawn, [Vector2(30.5, 30.5), Vector2(30.5, 10.5)]), "OD8 the faint mark returns once the hint has faded, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_replaced_at_reorder_click(runner) -> bool:
	var sim = _open_world()
	var tanks: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 2)
	_move(sim, tanks, Vector2(30.5, 10.5))
	Fixture.steps(sim, 2)
	var view = View.new()
	runner.root.add_child(view)
	view.mark_clock_usec = 1000000
	var drawn: PackedVector2Array = await _shown(runner, view, sim, tanks)
	runner.check(_marks_at(drawn, [Vector2(30.5, 10.5)]), "OD12 fixture: the first order shows its faint mark, got %d points" % drawn.size())
	view.add_hint(Vector2(30.5, 30.5), 1000000)
	drawn = await _shown(runner, view, sim, tanks)
	runner.check(drawn.is_empty(), "OD12 a re-order click hides the old faint mark before the command runs, got %d points" % drawn.size())
	_move(sim, tanks, Vector2(30.5, 30.5))
	Fixture.steps(sim, 2)
	view.mark_clock_usec = 1000000 + MapMarks.CHEVRON_USEC + 1
	view.advance_frame(view.mark_clock_usec)
	drawn = await _shown(runner, view, sim, tanks)
	runner.check(_marks_at(drawn, [Vector2(30.5, 30.5)]), "OD12 once the hint fades only the new destination's faint mark shows, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_replaced_by_a_second_click(runner) -> bool:
	var sim = _open_world()
	var tanks: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 2)
	var view = View.new()
	runner.root.add_child(view)
	view.mark_clock_usec = 1000000
	view.add_hint(Vector2(30.2, 10.7), 1000000)
	view.mark_clock_usec = 1100000
	view.add_hint(Vector2(30.5, 30.5), 1100000)
	_move(sim, tanks, Vector2(30.5, 10.5))
	Fixture.steps(sim, 2)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, tanks)
	runner.check(drawn.is_empty(), "OD13 the first click's order running under the second click's chevrons shows no faint mark, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_not_for_retaliators_walking_home(runner) -> bool:
	var sim = Simulation.new([], Vector2i(32, 32))
	sim.add_player(1, 10000, "human")
	sim.add_player(2, 0, "ai")
	Fixture.reveal(sim)
	var rifles: Array[int] = [sim.spawn(1, Vector2(10.5, 10.5), "usa_rifle_infantry"), sim.spawn(1, Vector2(10.5, 12.5), "usa_rifle_infantry")]
	var control: Array[int] = [sim.spawn(1, Vector2(4.5, 26.5), "usa_tank")]
	var foe: int = sim.spawn(2, Vector2(15.5, 10.5), "usa_tank")
	_move(sim, control, Vector2(26.5, 26.5))
	for i in 300:
		sim.step()
		if rifles.all(func(id: int) -> bool: return Fixture.object(sim, id).combat.mode == "retaliate"): break
	Fixture.steps(sim, 10)
	sim.remove_object(foe)
	sim.step()
	var walking_home: bool = true
	for id in rifles:
		var unit: Dictionary = Fixture.object(sim, id)
		walking_home = walking_home and unit.combat.mode == "retaliate" and unit.combat.target_id == null and unit.get("order") != null
	runner.check(walking_home, "OD9 fixture: both rifles walk home from their retaliation with an order and no target")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, _both(rifles, control))
	runner.check(_marks_at(drawn, [Vector2(26.5, 26.5)]), "OD9 units walking home after retaliating show no mark beside the control tank's, got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_only_for_own_units(runner) -> bool:
	var sim = _open_world()
	var own: Array[int] = _spawn_row(sim, "usa_tank", Vector2(4.5, 4.5), 2)
	var foes: Array[int] = [sim.spawn(2, Vector2(40.5, 4.5), "usa_tank")]
	_move(sim, own, Vector2(20.5, 30.5))
	Fixture.send(sim, {"type": "move", "player": 2, "entity_ids": foes, "target": [40.5, 30.5]})
	Fixture.steps(sim, 2)
	runner.check(_ordered(sim.snapshot(), _both(own, foes)), "OD10 fixture: the own and the enemy tanks carry move orders")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, _both(own, foes))
	runner.check(_marks_at(drawn, [Vector2(20.5, 30.5)]), "OD10 an enemy unit in the selection shows no mark beside the own tanks', got %d points" % drawn.size())
	view.free()
	return true

func test_destination_mark_for_units_boarding(runner) -> bool:
	var sim = _open_world()
	var rifle: Array[int] = [sim.spawn(1, Vector2(4.5, 4.5), "usa_rifle_infantry")]
	var car: int = sim.spawn(1, Vector2(30.5, 20.5), "usa_light_vehicle")
	Fixture.send(sim, {"type": "enter", "entity_ids": rifle, "target_id": car})
	Fixture.steps(sim, 2)
	var order: Variant = Fixture.object(sim, rifle[0]).get("order")
	runner.check(order != null and order.type == "enter", "OD11 fixture: the rifle walks to the vehicle with an enter order")
	var view = View.new()
	runner.root.add_child(view)
	var drawn: PackedVector2Array = await _shown(runner, view, sim, rifle)
	var goal := Vector2(order.target[0], order.target[1]) if order != null else Vector2.ZERO
	runner.check(_marks_at(drawn, [goal]), "OD11 a unit walking into a transport keeps its mark, got %d points" % drawn.size())
	view.free()
	return true

func test_supply_band(runner) -> bool:
	var view = View.new()
	var state: Dictionary = _world()[0].snapshot()
	state.sources = [{"id": 900, "origin": [20, 10], "boxes": 10, "active_collector_id": null}]
	view.set_state(state, [])
	var kind := "usa_supply_center"
	var near: Array[Vector2i] = Construction.cells(kind, Vector2i(17, 10))
	var band := Rect2i(Vector2i(20, 10), Registry.SOURCE_FOOTPRINT).grow(Registry.kind(kind).supply_clearance)
	view.set_build_preview(near, false, near, kind, "supply")
	runner.check(view.placement_bands() == [band], "PB1 the supply cause draws the clearance band of the pile in reach, got %s" % [view.placement_bands()])
	var corners := PackedVector2Array([Iso.world_to_plane(Vector2(band.position)), Iso.world_to_plane(Vector2(band.end.x, band.position.y)), Iso.world_to_plane(Vector2(band.end)), Iso.world_to_plane(Vector2(band.position.x, band.end.y))])
	runner.check(view.collect_ground_marks().stroke(MapMarks.GHOST_LINE) == MapMarks.outline(corners), "PB1 the band is one thin outline on the ground, under the pieces")
	runner.check(_count(_marks(view), MapMarks.GHOST_LINE, REFUSED) == 4, "PB1 the marks above the pieces keep only the ghost outline")
	view.set_build_preview(near, false, near, kind, "edge")
	runner.check(view.placement_bands().is_empty() and view.collect_ground_marks().stroke(MapMarks.GHOST_LINE).is_empty(), "PB2 another cause draws no band")
	view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), false, [], kind, "supply")
	runner.check(view.placement_bands().is_empty(), "PB2 a supply answer for a ghost moved away from every pile draws no band")
	view.set_build_preview(near, true, [], kind, "")
	runner.check(view.placement_bands().is_empty(), "PB2 a fine site draws no band")
	view.free()
	return true

func test_defence_ring(runner) -> bool:
	var view = View.new()
	view.set_state(_world()[0].snapshot(), [])
	for kind: String in ["usa_defence", "china_defence", "frc_defence"]:
		var reach: float = CombatDefinitions.weapon(Registry.kind(kind).weapon).range + CombatDefinitions.radius(kind)
		view.set_build_preview(Construction.cells(kind, Vector2i(8, 4)), true, [], kind, "")
		var ring: Dictionary = view.placement_ring()
		runner.check(ring.get("centre") == Vector2(Vector2i(8, 4)) + Vector2(Registry.kind(kind).footprint) / 2.0 and is_equal_approx(ring.get("radius", 0.0), reach), "PB3 %s rings the ghost's centre at weapon range plus its body radius, %.3f cells, got %s" % [kind, reach, ring])
		var points: PackedVector2Array = view.collect_ground_marks().stroke(MapMarks.GHOST_LINE)
		var off: int = 0
		for point: Vector2 in points:
			if absf(Iso.plane_to_world(point).distance_to(ring.centre) - reach) > 1e-3: off += 1
		runner.check(points.size() >= 48 and off == 0, "PB3 %s ring is a world circle projected to the ground, %d points, %d off the circle" % [kind, points.size(), off])
	view.set_build_preview(Construction.cells("usa_power_plant", Vector2i(8, 4)), true, [], "usa_power_plant", "")
	runner.check(view.placement_ring().is_empty() and view.collect_ground_marks().stroke(MapMarks.GHOST_LINE).is_empty(), "PB4 a building without a weapon draws no ring")
	var none: Array[Vector2i] = []
	view.set_build_preview(none, false)
	runner.check(view.placement_ring().is_empty() and view.collect_ground_marks().stroke(MapMarks.GHOST_LINE).is_empty(), "PB4 no placement, no ring")
	view.free()
	return true

func test_rally_pole_and_flag(runner) -> bool:
	var world: Array = _world()
	var state: Dictionary = world[0].snapshot()
	var building: Dictionary = state.buildings.filter(func(row: Dictionary) -> bool: return row.id == world[3])[0]
	building.rally = [17.5, 21.5]
	var view = View.new()
	view.set_state(state, [])
	runner.check(_marks(view).fills().is_empty(), "MM7 an unselected factory shows no rally")
	var factory: Array[int] = [world[3]]
	view.set_state(state, factory)
	var rally: Array = view.rally_marker()
	runner.check(not rally.is_empty(), "MM7 fixture: the factory has a rally")
	var foot: Vector2 = Iso.world_to_plane(Vector2(rally[0], rally[1]))
	var marks: MapMarks = _marks(view)
	runner.check(marks.stroke(MapMarks.RALLY_LINE) == PackedVector2Array([view.rally_door(building), foot]), "MM7 a line from the door to the rally point")
	runner.check(view.rally_door(building) == Iso.world_to_plane(Vector2(16 + 1.5, 16 + 3)), "MM7 the door is the middle of the front edge")
	runner.check(marks.stroke(MapMarks.POLE_LINE).slice(-2) == PackedVector2Array([foot, foot + Vector2(0, -24)]), "MM7 a pole of 24, after the factory's own footprint")
	runner.check(marks.fills().size() == 1 and marks.fills()[0] == MapMarks.flag(foot) and marks.fills()[0][2] - marks.fills()[0][0] == Vector2(10, 9), "MM7 a filled 10 x 9 flag on the pole top")
	runner.check(_count(marks, MapMarks.FOOT_LINE) == MapMarks.RING_STEPS, "MM7 a foot ring")
	view.free()
	return true

func test_dashed_target_line(runner) -> bool:
	var sim = Simulation.new([], Vector2i(32, 32))
	Fixture.reveal(sim)
	sim.add_player(1, 10000)
	sim.add_player(2, 0)
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(1, 1))
	var battery: int = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(10, 10))
	sim.spawn(2, Vector2(16.5, 10.5), "usa_tank")
	sim.step()
	var view = View.new()
	var picked: Array[int] = [battery]
	view.set_state(sim.snapshot(), picked)
	var lines: Array = view.battery_target_lines()
	runner.check(lines.size() == 1, "MM8 fixture: the selected battery has a target line")
	var defence: Vector2 = Iso.world_to_plane(Vector2(10, 10) + Vector2(1, 1))
	runner.check(lines[0].from.is_equal_approx(view._last_points[battery] + Vector2(0, -28)), "MM8 the line starts MUZZLE_LIFT 20 plus 8 above the defence, got %s from %s" % [lines[0].from, defence])
	var dashes: PackedVector2Array = _marks(view).stroke(MapMarks.TARGET_LINE)
	runner.check(dashes.size() >= 4 and dashes[0] == lines[0].from and is_equal_approx(dashes[0].distance_to(dashes[1]), 6.0) and is_equal_approx(dashes[1].distance_to(dashes[2]), 4.0), "MM8 dashed 6 on, 4 off from the muzzle")
	view.free()
	return true

func test_resume_footprint_dashed(runner) -> bool:
	var sim = Fixture.make_world()
	Fixture.send(sim, {"type": "build", "builder_id": 1, "building_kind": "usa_power_plant", "origin": [8, 4]})
	sim.step()
	Fixture.send(sim, {"type": "stop", "entity_ids": [1]})
	sim.step()
	var state: Dictionary = sim.snapshot()
	var view = View.new()
	var builder: Array[int] = [1]
	view.set_state(state, builder)
	view.set_hovered(state.buildings[0].id)
	runner.check(view.resume_candidate() == state.buildings[0].id, "MM9 fixture: a resume candidate")
	var footprint: PackedVector2Array = view._footprint(state.buildings[0])
	var dashed: PackedVector2Array = MapMarks.dashed_outline(footprint, 1.0)
	var lines: PackedVector2Array = _marks(view).stroke(MapMarks.BUILDING_LINE)
	runner.check(dashed.size() > 8 and is_equal_approx(dashed[0].distance_to(dashed[1]), 6.0) and lines.slice(lines.size() - dashed.size()) == dashed, "MM9 the paused site's footprint is dashed 6/4, its hover brackets on the ground")
	var none: Array[int] = []
	view.set_state(state, none)
	runner.check(_all_empty(_marks(view)) and view.collect_ground_marks().faint(MapMarks.BUILDING_LINE) == MapMarks.brackets(footprint, 1.0), "MM9 without a builder selected only the hover brackets remain")
	view.free()
	return true

func test_dashes_keep_screen_length(runner) -> bool:
	var near: PackedVector2Array = MapMarks.dashed(Vector2.ZERO, Vector2(100, 0), 2.0)
	runner.check(is_equal_approx(near[1].x - near[0].x, 3.0) and is_equal_approx(near[2].x - near[1].x, 2.0), "MM10 at zoom 2 a dash is 3 world px, 6 on screen")
	var far: PackedVector2Array = MapMarks.dashed(Vector2.ZERO, Vector2(100, 0), 0.5)
	runner.check(is_equal_approx(far[1].x - far[0].x, 12.0) and far[far.size() - 1].x <= 100.0, "MM10 at zoom 0.5 a dash is 12 world px, the last one stops at the end")
	return true

func test_line_widths_keep_screen_size(runner) -> bool:
	var marks := MapMarks.new()
	for zoom: float in [0.5, 1.0, 2.0]:
		marks.add(PackedVector2Array([Vector2.ZERO, Vector2(10, 0)]), MapMarks.UNIT_LINE)
		marks.fill(MapMarks.flag(Vector2.ZERO))
		var passes: Array = marks.passes(zoom)
		var widths: Array = passes.map(func(line: Array) -> float: return line[2] * zoom)
		var colors: Array = passes.map(func(line: Array) -> Color: return line[1])
		runner.check(widths == [MapMarks.UNIT_LINE + MapMarks.UNDER_EXTRA, MapMarks.FLAG_EDGE, 0.0, MapMarks.UNIT_LINE], "MM14 at zoom %.1f the under, flag edge and white widths stay the same on screen, got %s" % [zoom, widths])
		runner.check(colors == [MapMarks.UNDER, MapMarks.UNDER, Color.WHITE, Color.WHITE], "MM14 at zoom %.1f every dark pass comes before any white, got %s" % [zoom, colors])
		marks.clear()
	return true

func test_order_ring_closes_on_its_own(runner) -> bool:
	var world: Array = _world()
	var view = View.new()
	runner.root.add_child(view)
	view.set_state(world[0].snapshot(), [])
	view.add_hint(Vector2(5, 5), Time.get_ticks_usec() + 10000000)
	await runner.process_frame
	runner.check(view.hints().size() == 1, "MM15 fixture: a ring not yet started stays")
	view._hints[0].started = Time.get_ticks_usec() - 1000000
	view.advance_frame()
	await runner.process_frame
	runner.check(view.hints().is_empty(), "MM15 a closed ring leaves on the next frame without any other redraw")
	view.free()
	return true

func test_map_edge_faces(runner) -> bool:
	var terrain = Terrain.new()
	terrain._colors = Palette.ground(Palette.DEFAULT_BIOME)
	var ground: Dictionary = terrain._build_ground(Vector2(4, 3))
	var points: PackedVector2Array = ground.points
	var colors: PackedColorArray = ground.colors
	var lit: PackedVector2Array = points.slice(points.size() - 8, points.size() - 4)
	var shaded: PackedVector2Array = points.slice(points.size() - 4)
	runner.check(lit[0] == Iso.world_to_plane(Vector2(0, 3)) and lit[1] == Iso.world_to_plane(Vector2(4, 3)) and lit[2] == lit[1] + Vector2(0, 24), "MM11 the lit face hangs 24 from the south-west edge")
	runner.check(shaded[0] == Iso.world_to_plane(Vector2(4, 3)) and shaded[1] == Iso.world_to_plane(Vector2(4, 0)) and shaded[2] == shaded[1] + Vector2(0, 24), "MM11 the shaded face hangs 24 from the south-east edge")
	runner.check(colors[colors.size() - 8] == Color("425463") and colors[colors.size() - 1] == Color("2e3b45"), "MM11 faces #425463 and #2E3B45")
	terrain.free()
	return true

func test_canvas_colour_follows_the_match(runner) -> bool:
	var main = Scene.instantiate()
	runner.root.add_child(main)
	await runner.process_frame
	runner.check(RenderingServer.get_default_clear_color() == Color("08090a"), "MM12 the match clears to the canvas #08090A")
	main.free()
	runner.check(RenderingServer.get_default_clear_color() == ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"), "MM12 leaving the match restores the project clear colour")
	return true

func test_selection_box_is_white(runner) -> bool:
	var main = Scene.instantiate()
	var box: ReferenceRect = main.get_node("HUD/SelectionBox")
	runner.check(box.get_script() == SelectionBox and box.editor_only, "MM13 the drag box draws its own white line, not the green ReferenceRect border")
	main.free()
	return true
