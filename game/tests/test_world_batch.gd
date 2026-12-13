@warning_ignore_start("untyped_declaration")
extends RefCounted

const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const Director = preload("res://scripts/presentation/visual_director.gd")
const Shapes = preload("res://scripts/presentation/shapes.gd")
const Bake = preload("res://scripts/presentation/shape_bake.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Fixture = preload("res://tests/economy_fixture.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const View = preload("res://scripts/presentation/world_view.gd")
const OnlineTests = preload("res://tests/test_online_scene.gd")
const OnlineScene = preload("res://scenes/skirmish.tscn")
const SkirmishMain = preload("res://scripts/match/match_screen.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const Lockstep = preload("res://scripts/net/lockstep.gd")
const ALLY := Color("69ceaa")
# Machado 2009, severity 1, applied in linear light.
const DEUTAN: Array = [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
const MIN_DELTA_E: float = 20.0

func cases() -> Array[Callable]:
	return [test_sort_key_orders_layers_then_depth, test_unit_in_front_of_factory_draws_later, test_unit_behind_factory_draws_earlier, test_air_kind_draws_above_ground, test_build_one_submission, test_empty_state, test_rise_from_work, test_damage_stage_edges, test_building_rises_with_work, test_supply_stack_shrinks, test_small_pile_inside_footprint, test_shadow_only_with_flag, test_hull_shadow_reaches_the_hull, test_hull_shadow_fixed_to_the_grid, test_hull_shadow_at_every_quality, test_shadows_draw_before_rings, test_lab_roles_mapped, test_back_to_front_across_objects, test_lifts_clear_unit_height, test_top_lift_by_role, test_golden_output, test_shot_dash, test_rocket_streak, test_shot_tracer_and_rocket, test_hit_flash_waits_for_the_impact, test_ground_burst, test_laser_beam, test_depth_order_matches_sorted, test_unit_item_rewrite_leaves_nothing_stale, test_structure_items_follow_units, test_scrap_tier_picks_the_turret, test_unit_item_carries_the_tier, test_sapper_core_glow, test_team_colours_by_player, test_ally_bot_keeps_the_slot_hue, test_team_colours_delta_e, test_colour_remap_reset_between_matches, test_one_v_one_colours_unchanged, test_relation_colours_by_family, test_relation_colours_delta_e, test_salvage_crate_heap, test_crate_ring_counts_down, test_salvage_flash_and_chevron]

func _find(items: Array[Dictionary], id: int) -> Dictionary:
	for item in items:
		if item.id == id: return item
	return {}

func _key(item: Dictionary) -> int:
	return WorldBatch.sort_key(item.layer, item.anchor, item.id)

func test_sort_key_orders_layers_then_depth(runner) -> bool:
	runner.check(WorldBatch.sort_key(WorldBatch.LAYER_AIR, Vector2(0, 0), 9) > WorldBatch.sort_key(WorldBatch.LAYER_GROUND, Vector2(90, 90), 1), "WB1 air above ground at any depth")
	runner.check(WorldBatch.sort_key(1, Vector2(4, 4), 1) > WorldBatch.sort_key(1, Vector2(3, 4), 99), "WB1 larger x+y later")
	runner.check(WorldBatch.sort_key(1, Vector2(4, 4), 2) > WorldBatch.sort_key(1, Vector2(4, 4), 1), "WB1 equal depth, lower id first")
	return true

func _factory_world(unit_at: Vector2) -> Array[Dictionary]:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var unit: int = sim.spawn(1, unit_at, "usa_tank")
	var items: Array[Dictionary] = WorldBatch.objects(sim.snapshot())
	return [_find(items, factory), _find(items, unit)]

func test_unit_in_front_of_factory_draws_later(runner) -> bool:
	for at in [Vector2(11.5, 13.5), Vector2(13.5, 11.5)]:
		var pair := _factory_world(at)
		runner.check(not pair[0].is_empty() and not pair[1].is_empty(), "WB2 both objects listed")
		runner.check(_key(pair[1]) > _key(pair[0]), "WB2 unit at %s sorts after the factory" % at)
	return true

func test_unit_behind_factory_draws_earlier(runner) -> bool:
	for at in [Vector2(11.5, 9.5), Vector2(9.5, 11.5)]:
		var pair := _factory_world(at)
		runner.check(_key(pair[1]) < _key(pair[0]), "WB3 unit at %s sorts before the factory" % at)
	return true

func test_air_kind_draws_above_ground(runner) -> bool:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var heli: int = sim.spawn(1, Vector2(9.0, 9.0), "usa_collector")
	var items: Array[Dictionary] = WorldBatch.objects(sim.snapshot())
	var air: Dictionary = _find(items, heli)
	runner.check(air.layer == WorldBatch.LAYER_AIR, "WB4 helicopter in the air layer")
	runner.check(_key(air) > _key(_find(items, factory)), "WB4 sorts after a building in front of it")
	return true

func test_build_one_submission(runner) -> bool:
	var sim = Fixture.make_world()
	for i in 300: sim.spawn(1, Vector2(2.0 + i % 20, 2.0 + floorf(i / 20.0)), "usa_tank")
	var batch = WorldBatch.new()
	batch.build(WorldBatch.objects(sim.snapshot()), {}, 1, false)
	runner.check(batch.points.size() % 3 == 0 and batch.points.size() > 0, "WB5 whole triangles")
	runner.check(batch.colors.size() == batch.points.size(), "WB5 one colour per vertex")
	runner.check(float(batch.triangle_count) == batch.points.size() / 3.0, "WB5 triangle count")
	return true

func test_empty_state(runner) -> bool:
	var batch = WorldBatch.new()
	batch.build(WorldBatch.objects({}), {}, 1, false)
	runner.check(batch.points.is_empty() and batch.colors.is_empty() and batch.triangle_count == 0, "WB6 empty arrays")
	batch.submit(RID())
	return true

func test_rise_from_work(runner) -> bool:
	var sim = Fixture.make_world()
	var done: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var half: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(16, 10))
	var ticks: int = preload("res://scripts/simulation/economy_definitions.gd").building("usa_factory").ticks
	sim._buildings[half].completed = false
	sim._buildings[half].work = ticks * 500
	var items: Array[Dictionary] = WorldBatch.objects(sim.snapshot())
	runner.check(_find(items, done).rise == 1.0, "WB8 completed building is fully risen")
	runner.check(is_equal_approx(_find(items, half).rise, 0.5), "WB8 half the work is half risen")
	return true

func test_lab_roles_mapped(runner) -> bool:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var tank: int = sim.spawn(1, Vector2(5.5, 5.5), "usa_tank")
	var pile: int = sim.add_supply_source(Vector2i(20, 20), 8)
	var items: Array[Dictionary] = WorldBatch.objects(sim.snapshot())
	runner.check(_find(items, factory).role == &"war_factory", "WB9 factory role")
	runner.check(_find(items, tank).role == &"tank_usa", "WB9 tank role")
	runner.check(_find(items, pile).role == &"supply_source", "WB9 source role")
	return true

func test_damage_stage_edges(runner) -> bool:
	runner.check(WorldBatch.damage_stage(70, 100) == 1, "WB10 70 percent is stage 1")
	runner.check(WorldBatch.damage_stage(71, 100) == 0, "WB10 71 percent is stage 0")
	runner.check(WorldBatch.damage_stage(35, 100) == 2, "WB10 35 percent is stage 2")
	runner.check(WorldBatch.damage_stage(36, 100) == 1, "WB10 36 percent is stage 1")
	runner.check(WorldBatch.damage_stage(0, 0) == 0, "WB10 no max hp is stage 0")
	return true

func _single(item: Dictionary, shadows: bool = false) -> Object:
	var batch = WorldBatch.new()
	batch.build([item] as Array[Dictionary], {}, 2, shadows)
	return batch

func _top(batch: Object) -> float:
	var top: float = 1e9
	for point in batch.points: top = minf(top, point.y)
	return top

func test_building_rises_with_work(runner) -> bool:
	var sim = Fixture.make_world()
	var factory: int = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(10, 10))
	var item: Dictionary = _find(WorldBatch.objects(sim.snapshot()), factory)
	runner.check(item.role == &"war_factory", "WB11 factory role")
	var done = _single(item)
	var before: int = Bake.bake_count
	item.rise = 0.5
	var half = _single(item)
	var full_height: float = _ground_top()
	runner.check(absf((_top(half) - _top(done)) - full_height / 2.0) <= 1.0, "WB11 half risen is half the height")
	item.rise = 0.0
	var flat = _single(item)
	runner.check(is_equal_approx(_top(flat) - _top(done), full_height), "WB11 rise 0 is flat")
	runner.check(Bake.bake_count == before, "WB11 no new bake for rise")
	return true

func _ground_top() -> float:
	var lift: float = 0.0
	var mesh: Dictionary = Bake.mesh(&"war_factory", 0, 0, 2)
	for value in mesh.lifts: lift = maxf(lift, value)
	return lift

var _next_pile_x: int = 0

func _pile(sim, boxes: int, footprint: Vector2i = Vector2i(4, 5)) -> Dictionary:
	_next_pile_x += 6
	var id: int = sim.add_supply_source(Vector2i(_next_pile_x, 10), boxes, footprint)
	return _find(WorldBatch.objects(sim.snapshot()), id)

func test_supply_stack_shrinks(runner) -> bool:
	var sim = Fixture.make_world()
	var base: int = _single(_pile(sim, 0)).triangle_count
	var one: int = _single(_pile(sim, 1)).triangle_count
	var many: int = _single(_pile(sim, 400)).triangle_count
	runner.check(base > 0, "WB12 empty pile still draws its base")
	runner.check(one < many and base < one, "WB12 stack grows with boxes (%d, %d, %d)" % [base, one, many])
	return true

func test_small_pile_inside_footprint(runner) -> bool:
	var sim = Fixture.make_world(10000, Vector2i(96, 32))
	for footprint in [Vector2i(1, 1), Vector2i(2, 2), Vector2i(4, 5)]:
		for boxes in [0, 3, 400]:
			var item: Dictionary = _pile(sim, boxes, footprint)
			var batch = _single(item)
			var origin: Vector2 = item.anchor - Vector2(footprint) / 2.0
			var inside: bool = true
			var lifts := PackedFloat32Array()
			for mesh_part in Shapes.parts(item.role, 2, item.variant).size():
				lifts.append_array(Bake.mesh(item.role, mesh_part, 0, 2, item.variant).lifts)
			for i in batch.points.size():
				var ground: Vector2 = Iso.plane_to_world(batch.points[i] + Vector2(0, lifts[i]))
				if ground.x < origin.x - 0.01 or ground.y < origin.y - 0.01 or ground.x > origin.x + footprint.x + 0.01 or ground.y > origin.y + footprint.y + 0.01: inside = false
			runner.check(inside and batch.points.size() > 0, "WB13 pile %s boxes %d inside footprint" % [footprint, boxes])
	return true

func test_shadow_only_with_flag(runner) -> bool:
	var item: Dictionary = _unit_item("usa_rifle_infantry")
	var plain = _single(item)
	var shadowed = _single(item, true)
	runner.check(shadowed.triangle_count == plain.triangle_count + 2, "WB14 a rifleman's shadow adds two triangles only with the flag")
	return true

func _unit_item(kind: String, at := Vector2(5.5, 5.5)) -> Dictionary:
	var sim = Fixture.make_world()
	var id: int = sim.spawn(1, at, kind)
	return _find(WorldBatch.objects(sim.snapshot()), id)

func _shadow_triangles(batch: Object) -> int:
	@warning_ignore("integer_division")
	return Array(batch.colors).count(Palette.SHADOW) / 3

# The first quad of a batch: [size, centre offset from the anchor, colours all the shadow's].
func _first_quad(batch: Object, item: Dictionary) -> Array:
	var quad: PackedVector2Array = batch.points.slice(0, 6)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for point in quad:
		lo = lo.min(point)
		hi = hi.max(point)
	var shaded: bool = Array(batch.colors.slice(0, 6)).all(func(color: Color) -> bool: return color == Palette.SHADOW)
	return [hi - lo, (lo + hi) / 2.0 - Iso.world_to_plane(item.anchor), shaded]

func test_hull_shadow_reaches_the_hull(runner) -> bool:
	for row: Array in [["china_heavy_tank", Vector2(68, 34)], ["usa_tank", Vector2(39, 20)], ["usa_rifle_infantry", Vector2(12, 12)]]:
		var item: Dictionary = _unit_item(row[0])
		var quad: Array = _first_quad(_single(item, true), item)
		runner.check(absf(quad[0].x - row[1].x) <= 1.0 and absf(quad[0].y - row[1].y) <= 1.0, "WB a %s shadow is %s px, got %s" % [row[0], row[1], quad[0]])
		runner.check(quad[1].length() < 0.01 and quad[2], "WB a %s shadow is centred on the anchor at 30 %% black, offset %s" % [row[0], quad[1]])
	return true

func test_hull_shadow_fixed_to_the_grid(runner) -> bool:
	var item: Dictionary = _unit_item("china_heavy_tank")
	var first: PackedVector2Array = _single(item, true).points.slice(0, 6)
	var same: bool = true
	for bucket in Shapes.HEADING_BUCKETS:
		item.heading = bucket * TAU / Shapes.HEADING_BUCKETS
		same = same and _single(item, true).points.slice(0, 6) == first
	runner.check(same, "WB the Twin-Gun's shadow quad is the same at every heading bucket")
	return true

func test_hull_shadow_at_every_quality(runner) -> bool:
	for row: Array in [["china_heavy_tank", 2], ["usa_tank", 2], ["usa_light_vehicle", 2], ["usa_rifle_infantry", 0], ["frc_suicide_infantry", 0], ["usa_collector", 0]]:
		var item: Dictionary = _unit_item(row[0])
		var low = _single(item)
		runner.check(_shadow_triangles(low) == row[1], "WB a %s draws %d shadow triangles with the flag off, got %d" % [row[0], row[1], _shadow_triangles(low)])
	runner.check(_shadow_triangles(_single(_unit_item("usa_collector"), true)) == 2, "WB an aircraft keeps its shadow at High")
	return true

func test_shadows_draw_before_rings(runner) -> bool:
	var horde: Dictionary = _unit_item("china_rifle_infantry", Vector2(5.5, 5.5))
	horde.horde = true
	var twin: Dictionary = _unit_item("china_heavy_tank", Vector2(6.0, 6.5))
	twin.id = horde.id + 1
	var batch = WorldBatch.new()
	batch.build([horde, twin] as Array[Dictionary], {}, 2, true)
	var last_shadow: int = -1
	var first_ring: int = batch.colors.size()
	for i in batch.colors.size():
		var color: Color = batch.colors[i]
		if color == Palette.SHADOW: last_shadow = i
		elif is_equal_approx(color.a, WorldBatch.RING_FILL_ALPHA) or is_equal_approx(color.a, WorldBatch.RING_LINE_ALPHA): first_ring = mini(first_ring, i)
	runner.check(last_shadow >= 0 and first_ring < batch.colors.size(), "WB the batch has shadows and a ring")
	runner.check(last_shadow < first_ring, "WB every shadow triangle precedes every ring triangle, last shadow %d, first ring %d" % [last_shadow, first_ring])
	return true

func test_back_to_front_across_objects(runner) -> bool:
	var pair := _factory_world(Vector2(11.5, 13.5))
	var factory_only = _single(pair[0])
	var both = WorldBatch.new()
	both.build([pair[1], pair[0]] as Array[Dictionary], {}, 2, false)
	runner.check(factory_only.points.size() > 0 and both.points.slice(6, 6 + factory_only.points.size()) == factory_only.points, "WB15 after the tank's hull shadow, the factory behind the tank is painted first")
	runner.check(both.points.size() > factory_only.points.size(), "WB15 the tank follows")
	return true

func test_lifts_clear_unit_height(runner) -> bool:
	runner.check(WorldBatch.MUZZLE_LIFT >= 15.75, "WB16 muzzle flash sits at or above a tank top (15.75 px), got %f" % WorldBatch.MUZZLE_LIFT)
	runner.check(WorldBatch.AIR_LIFT >= 30.0, "WB16 aircraft fly at least 30 px above their ground point, got %f" % WorldBatch.AIR_LIFT)
	return true

func test_top_lift_by_role(runner) -> bool:
	runner.check(is_equal_approx(WorldBatch.top_lift("usa_factory"), 49.0), "WB17 factory roof is 49 px")
	runner.check(is_equal_approx(WorldBatch.top_lift("usa_command_center"), 63.0), "WB17 command centre is 63 px")
	runner.check(WorldBatch.top_lift("usa_power_plant") > WorldBatch.top_lift("usa_barracks"), "WB17 the power plant's drums rise above a barracks")
	return true

const GOLDEN_COLORS := "4fe37e64cd67961a4f366fb7b022c06464d5bef10f981ec5453410caa0086b60"
const GOLDEN_SHAPES: Array = [
	[5358, 2894356.96167815, 6221930.27006912], [5382, 2897133.47053587, 6236287.24321365],
	[5502, 2977224.1619879, 6366890.27017593], [5526, 2980000.67084563, 6381247.24332047],
	[6056, 3364162.38924146, 6955517.76739883], [6080, 3366938.89809918, 6969874.74054337],
	[6200, 3447029.58955121, 7100477.76750565], [6224, 3449806.09840894, 7114834.74065018],
	[6702, 3785941.9135378, 7619451.90880203], [6726, 3788718.42239553, 7633808.88194656],
	[6846, 3868809.11384755, 7764411.90890884], [6870, 3871585.62270528, 7778768.88205338]
]
const SUM_TOLERANCE := 0.01 # libm trig differs by 1 ulp across platforms (1.5e-5 px, CI run 43101932602)

func _golden_state() -> Dictionary:
	var sim = Fixture.make_world(10000, Vector2i(96, 96))
	var state: Dictionary = sim.snapshot()
	var entities: Array = state.entities
	var next_id: int = 5000
	var n: int = 0
	for kind: String in Registry.units():
		for h in 8:
			var unit: Dictionary = entities[0].duplicate(true)
			unit.id = next_id
			next_id += 1
			unit.kind = kind
			unit.owner = 1 + n % 3
			if n % 7 == 0 and unit.combat != null: unit.combat.horde = 1
			unit.position = [2.0 + (n % 20) * 1.3, 2.0 + floorf(n / 20.0) * 1.3]
			unit.heading = [cos(h * TAU / 8.0 + n * 0.07), sin(h * TAU / 8.0 + n * 0.07)]
			entities.append(unit)
			n += 1
	for kind in ["usa_factory", "usa_power_plant", "usa_barracks", "usa_command_center", "china_factory", "frc_supply_center"]:
		var building: int = Fixture.add_completed(sim, 1 + n % 3, kind, Vector2i(10 + (n % 5) * 8, 60 + (n % 2) * 8))
		sim._buildings[building].hp = sim._buildings[building].max_hp * (n % 3 + 1) / 3
		if n % 4 == 0:
			sim._buildings[building].completed = false
			sim._buildings[building].work = 1500
		n += 1
	state = sim.snapshot()
	state.entities.append_array(entities.slice(1))
	state.entities.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
	for i in 4: state.sources.append({"id": 9000 + i, "origin": [50 + i * 5, 50], "boxes": [0, 3, 20, 400][i]})
	return state

func test_golden_output(runner) -> bool:
	var items: Array[Dictionary] = WorldBatch.objects(_golden_state())
	var angles := {}
	for i in items.size():
		if i % 3 == 0: angles[items[i].id] = i * 0.31
	var effects: Array[Dictionary] = []
	for i in 6: effects.append({"type": [&"muzzle", &"hit", &"fade", &"dash", &"blast"][i % 5], "anchor": Vector2(5 + i, 5 + i), "to": Vector2(9 + i, 4), "age": i % 4, "id": i})
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	var shapes: Array = []
	for detail in 3:
		for shadows in [false, true]:
			for with_extras in [false, true]:
				var batch = WorldBatch.new()
				if with_extras: batch.build(items, angles, detail, shadows, effects)
				else: batch.build(items, {}, detail, shadows)
				hasher.update(batch.colors.to_byte_array())
				var sum_x: float = 0.0
				var sum_y: float = 0.0
				for p in batch.points:
					sum_x += p.x
					sum_y += p.y
				shapes.append([batch.triangle_count, sum_x, sum_y])
	var warm = WorldBatch.new()
	warm.build(items, angles, 1, true)
	WorldBatch._bodies.clear()
	WorldBatch._body_count = WorldBatch.BODY_CACHE_CAP
	var cold = WorldBatch.new()
	cold.build(items, angles, 1, true)
	runner.check(cold.points == warm.points and cold.colors == warm.colors and WorldBatch._body_count < WorldBatch.BODY_CACHE_CAP, "WB19 a full body cache clears and output is unchanged")
	var colors: String = hasher.finish().hex_encode()
	var triangles: int = shapes.reduce(func(total: int, shape: Array) -> int: return total + shape[0], 0)
	print("GOLDEN %s %d %s" % [colors, triangles, JSON.stringify(shapes)])
	runner.check(triangles > 20000, "WB18 fixture is big (%d triangles)" % triangles)
	runner.check(colors == GOLDEN_COLORS, "WB18 colours equal the pinned digest, got %s" % colors)
	runner.check(shapes.size() == GOLDEN_SHAPES.size(), "WB18 one shape row per batch")
	for i in mini(shapes.size(), GOLDEN_SHAPES.size()):
		var got: Array = shapes[i]
		var want: Array = GOLDEN_SHAPES[i]
		runner.check(got[0] == want[0] and absf(got[1] - want[1]) < SUM_TOLERANCE and absf(got[2] - want[2]) < SUM_TOLERANCE, "WB18 batch %d triangles and coordinate sums: got %s, want %s" % [i, got, want])
	return true

func _shot(attacker: int, target: int) -> Array[Dictionary]:
	return [{"type": "shot", "tick": 1, "attacker_id": attacker, "target_id": target, "damage": 1, "splash": false}]

func _objects() -> Array[Dictionary]:
	return [{"id": 1, "role": &"tank_usa", "anchor": Vector2(2, 2), "heading": 0.0, "target_id": -1}, {"id": 2, "role": &"tank_usa", "anchor": Vector2(6, 2), "heading": 0.0, "target_id": -1}]

func test_shot_dash(runner) -> bool:
	var director = Director.new()
	var none: Array[Dictionary] = []
	director.collect_step(1, _shot(1, 2), none)
	director.collect_step(1, _shot(1, 2), none)
	director.update(_objects())
	var dashes: Array = director.effects().filter(func(effect: Dictionary) -> bool: return effect.type == &"dash")
	runner.check(dashes.size() == 1 and dashes[0].anchor == Vector2(2, 2) and dashes[0].to == Vector2(6, 2), "W7 a shot makes one dash from attacker to target, got %s" % [dashes])
	for i in Director.DASH_TICKS - 1: director.update(_objects())
	runner.check(director.effects().any(func(effect: Dictionary) -> bool: return effect.type == &"dash"), "W7 the dash lasts several ticks")
	director.update(_objects())
	runner.check(not director.effects().any(func(effect: Dictionary) -> bool: return effect.type == &"dash"), "W7 the dash is gone after %d ticks" % Director.DASH_TICKS)
	var first := WorldBatch.new()
	var later := WorldBatch.new()
	first.build([], {}, 0, false, [{"type": &"dash", "anchor": Vector2(2, 2), "to": Vector2(6, 2), "age": 0, "id": 1}])
	later.build([], {}, 0, false, [{"type": &"dash", "anchor": Vector2(2, 2), "to": Vector2(6, 2), "age": 4, "id": 1}])
	runner.check(first.triangle_count == 4 and later.triangle_count == 4 and first.colors[0] == WorldBatch.EDGE_COLOR and first.colors[6] == WorldBatch.DASH_COLOR, "W7 a dash is a light quad over a dark edge, got %d triangles" % first.triangle_count)
	var reach: float = _reach(first.points)
	runner.check(reach > 13.0 and reach < 16.0, "W7 the dash is about 14 px long with its edge, got %f" % reach)
	runner.check(first.points != later.points and (later.points[0].x - first.points[0].x) > 0.0, "W7 the dash flies toward the target")
	return true

func _reach(points: PackedVector2Array) -> float:
	var reach: float = 0.0
	for a: Vector2 in points:
		for b: Vector2 in points: reach = maxf(reach, a.distance_to(b))
	return reach

func _of(director, type: StringName) -> Array:
	return director.effects().filter(func(effect: Dictionary) -> bool: return effect.type == type)

func _ids(effects: Array) -> Array:
	return effects.map(func(effect: Dictionary) -> int: return effect.id)

func _impact(tick: int, attacker: int, target: int, point: Vector2, there: bool) -> Dictionary:
	return {"type": "impact", "tick": tick, "attacker_id": attacker, "target_id": target, "point": [point.x, point.y], "victims": [{"id": target, "damage": 1}] if there else [], "target_there": there}

func test_rocket_streak(runner) -> bool:
	var director = Director.new()
	var none: Array[Dictionary] = []
	var objects: Array[Dictionary] = _objects()
	objects[0].kind = "usa_rocket_infantry"
	objects[1].kind = "usa_rifle_infantry"
	director.update(objects)
	director.collect_step(1, _shot(1, 2) + _shot(2, 1), none)
	director.update(objects)
	runner.check(_ids(_of(director, &"dash")) == [2] and _ids(_of(director, &"hit")) == [1], "W9 a Rifleman's shot streaks and hits at once, a Rocket Trooper's rocket waits for its projectile and impact, got %s" % [director.effects()])
	runner.check(_ids(_of(director, &"muzzle")) == [1, 2], "W9 both muzzles flash at launch")
	objects[0].kind = "frc_light_vehicle"
	objects[1].kind = "frc_light_vehicle"
	objects[1].tier = 2
	director.update(objects)
	director.collect_step(2, _shot(1, 2) + _shot(2, 1), none)
	director.update(objects)
	var pickups: Array = _ids(_of(director, &"dash").filter(func(effect: Dictionary) -> bool: return effect.age == 0))
	runner.check(pickups == [1], "W9 an Armed Pickup streaks only on its gun tier, got %s" % [pickups])
	return true

# Shells and rockets come from the view's projectiles: [from, to, launch point, missile] in screen space, drawn at the blend alpha.
func test_shot_tracer_and_rocket(runner) -> bool:
	var from := Vector2(100, 50)
	var to := Vector2(112, 50)
	var start := WorldBatch.new()
	var half := WorldBatch.new()
	start.build([], {}, 0, false, [], [[from, to, Vector2(40, 50), false]], 0.0)
	half.build([], {}, 0, false, [], [[from, to, Vector2(40, 50), false]], 0.5)
	var head: Vector2 = from.lerp(to, 0.5) + Vector2(0, -WorldBatch.SHOT_LIFT)
	runner.check(half.triangle_count == 4 and half.colors[0] == WorldBatch.EDGE_COLOR and half.colors[6] == WorldBatch.TRACER_COLOR and WorldBatch.TRACER_COLOR.v >= WorldBatch.DASH_COLOR.v and WorldBatch.TRACER_COLOR.s < WorldBatch.DASH_COLOR.s, "W10 a shell is a core whiter than the instant streak on a dark edge, got %d triangles" % half.triangle_count)
	runner.check(_nearest(half.points.slice(6), head) < 1.3 and half.points[7].distance_to(half.points[8]) > 2.0 * WorldBatch.DASH_HALF_WIDTH, "W10 the tracer's core leads at the blended head and is wider than the instant streak, got %f px off" % _nearest(half.points.slice(6), head))
	runner.check(is_equal_approx(half.points[0].x - start.points[0].x, 6.0), "W10 half a tick moves the tracer half its step")
	runner.check(_reach(half.points) > 18.0, "W10 a shell's tracer is longer than an instant streak (about 14 px), got %f" % _reach(half.points))
	var rocket := WorldBatch.new()
	rocket.build([], {}, 0, false, [], [[from, to, Vector2(40, 50), true]], 1.0)
	runner.check(rocket.triangle_count == 8 and rocket.colors.has(WorldBatch.BEAM_CORE) and rocket.colors.has(WorldBatch.ROCKET_FLAME) and rocket.colors.has(Color(WorldBatch.EDGE_COLOR, 0.0)), "W10 a rocket keeps its white head, flame and fading smoke tail, got %d triangles" % rocket.triangle_count)
	runner.check(_reach(rocket.points) > 18.0, "W10 the rocket with its tail is longer than a bullet streak, got %f" % _reach(rocket.points))
	var launched := WorldBatch.new()
	launched.build([], {}, 0, false, [], [[from, to, from, true]], 0.25)
	runner.check(_reach(launched.points) < 10.0, "W10 a rocket just off the rail has no tail behind its launcher, got %f" % _reach(launched.points))
	return true

func test_hit_flash_waits_for_the_impact(runner) -> bool:
	var director = Director.new()
	var none: Array[Dictionary] = []
	var objects: Array[Dictionary] = _objects()
	objects[0].kind = "usa_tank"
	objects[1].kind = "usa_tank"
	director.update(objects)
	director.collect_step(1, _shot(1, 2), none)
	director.update(objects)
	runner.check(director.effects().map(func(effect: Dictionary) -> StringName: return effect.type) == [&"muzzle"], "W11 a cannon's launch flashes only its muzzle, got %s" % [director.effects()])
	director.collect_step(14, [_impact(14, 1, 2, Vector2(6, 2), true)], none)
	director.update(objects)
	var hits: Array = _of(director, &"hit")
	runner.check(hits.size() == 1 and hits[0].anchor == Vector2(6, 2) and _of(director, &"burst").is_empty(), "W11 the hit flash lands with the impact, on the target, got %s" % [hits])
	var splash = Director.new()
	splash.update(objects)
	var missed := _impact(15, 9, 2, Vector2(2.2, 2), false)
	missed.victims = [{"id": 1, "damage": 1}]
	splash.collect_step(15, [missed], none)
	splash.update(objects)
	var struck: Array = _of(splash, &"hit")
	runner.check(struck.size() == 1 and struck[0].id == 1 and _of(splash, &"burst").is_empty(), "W11 a blast that missed its target flashes on the unit it did hurt, no ground burst, got %s" % [splash.effects()])
	return true

func test_ground_burst(runner) -> bool:
	var director = Director.new()
	var none: Array[Dictionary] = []
	var objects: Array[Dictionary] = _objects()
	director.update(objects)
	director.collect_step(1, [{"type": "death", "tick": 1, "object_id": 2}], none)
	director.update([objects[0]])
	director.collect_step(2, [_impact(2, 1, 2, Vector2(6.2, 2.1), false)], none)
	director.update([objects[0]])
	var bursts: Array = _of(director, &"burst")
	runner.check(bursts.size() == 1 and bursts[0].anchor == Vector2(6.2, 2.1) and _of(director, &"fade").size() == 1 and _of(director, &"hit").is_empty(), "W12 a shot reaching a target already dead bursts on the ground at its point while the fade plays, got %s" % [director.effects()])
	var fogged = Director.new()
	var dark := {"map": {"size": [8, 8]}, "fog": PackedByteArray()}
	dark.fog.resize(64)
	fogged.collect_step(2, [_impact(2, 1, 2, Vector2(6.2, 2.1), false)], none)
	fogged.update([objects[0]], dark)
	runner.check(_of(fogged, &"burst").is_empty(), "W12 no burst on a cell the player does not see")
	var batch := WorldBatch.new()
	batch.build([], {}, 0, false, [bursts[0]])
	var ground: Vector2 = Iso.world_to_plane(Vector2(6.2, 2.1))
	runner.check(batch.triangle_count == 4 and batch.colors[0] == Color(WorldBatch.EDGE_COLOR, 0.55) and batch.colors[6] == WorldBatch.HIT_COLOR and _nearest(batch.points, ground + Vector2(0, -4)) < 0.01, "W12 the burst is dark dust on the ground under a small flash, got %d triangles" % batch.triangle_count)
	return true

func test_laser_beam(runner) -> bool:
	var director = Director.new()
	var none: Array[Dictionary] = []
	var objects: Array[Dictionary] = _objects()
	objects[0].kind = "usa_rocket_infantry"
	objects.append({"id": 3, "role": &"tank_usa_heavy", "anchor": Vector2(6, 4), "heading": 0.0, "target_id": -1})
	var cancelled: Array[Dictionary] = [{"type": "intercept", "tick": 9, "defender_id": 3, "attacker_id": 1, "target_id": 2, "at": [5.0, 2.0], "projectile_id": 4}]
	director.collect_step(9, cancelled, none)
	director.update(objects)
	var beams: Array = _of(director, &"beam")
	runner.check(beams.size() == 1 and beams[0].anchor == Vector2(6, 4) and beams[0].to == Vector2(5, 2), "W8 an intercept draws one beam from the laser to the rocket's kill point, got %s" % [beams])
	runner.check(director.effects().size() == 1, "W8 a lasered rocket gives no hit flash, got %s" % [director.effects()])
	runner.check(beams[0].get("role") == &"tank_usa_heavy" and beams[0].get("hull") == 0.0 and beams[0].get("turret") == 0.0, "W8 the beam knows the laser's drawn hull and turret facing, got %s" % [beams[0]])
	objects[2].target_id = 1
	director.update(objects)
	var turned: float = director.effects().filter(func(effect: Dictionary) -> bool: return effect.type == &"beam")[0].turret
	runner.check(turned == director.turret_angles()[3] and turned != 0.0, "W8 the beam follows the turret as it turns, got %f" % turned)
	objects[2].anchor = Vector2(7, 4)
	director.update(objects)
	var moved: Array = director.effects().filter(func(effect: Dictionary) -> bool: return effect.type == &"beam")
	runner.check(moved[0].anchor == Vector2(7, 4) and moved[0].to == Vector2(5, 2), "W8 the beam starts at the laser's drawn position when the Heavy Tank moves, got %s" % [moved[0].anchor])
	objects[2].target_id = -1
	for i in Director.BEAM_TICKS: director.update(objects)
	runner.check(_of(director, &"beam").is_empty(), "W8 the beam is gone after %d ticks" % Director.BEAM_TICKS)
	runner.check(Director.BEAM_TICKS == 4, "W8 the whole effect is gone in about a tenth of a second, got %d ticks" % Director.BEAM_TICKS)
	var laser := Iso.world_to_plane(Vector2(6, 4)) + Vector2(0, -WorldBatch.DASH_FROM_LIFT)
	var cut := Iso.world_to_plane(Vector2(5, 2)) + Vector2(0, -WorldBatch.SHOT_LIFT)
	var fired := _beam_at(0)
	var lines: int = 4 * ceili(laser.distance_to(cut) / 12.5)
	runner.check(fired.triangle_count == lines + 14 and _nearest(fired.points.slice(0, lines * 3), cut) < 1.3, "W8 the tick the rocket vanishes the whole line reaches the kill point and the flash peaks there with four diamonds, got %d triangles" % fired.triangle_count)
	runner.check(fired.colors[0] == WorldBatch.LASER_UNDERLAY and fired.colors[6] == WorldBatch.LASER_CORE, "W8 each dash is the cyan core over the faint underlay, got %s" % [fired.colors.slice(0, 12)])
	runner.check(is_equal_approx(fired.points[6].distance_to(fired.points[7]), 10.0) and is_equal_approx(fired.points[7].distance_to(fired.points[8]), 2.5) and is_equal_approx(fired.points[6].distance_to(fired.points[18]), 12.5), "W8 dashes are 10 px long, 2.5 px wide, 2.5 px apart")
	runner.check(is_equal_approx(fired.points[1].distance_to(fired.points[2]), 5.0) and is_equal_approx(fired.points[0].distance_to(fired.points[1]), 10.5), "W8 the underlay is wider than the core and leaves the gaps open")
	runner.check(Array(fired.colors).all(func(color: Color) -> bool: return color.v > 0.8), "W8 no dark edge anywhere on the line or the flash")
	runner.check(fired.colors.has(WorldBatch.FLASH_CENTRE) and fired.colors.has(WorldBatch.FLASH_RIM), "W8 the flash is ice white at full strength")
	runner.check(_beam_at(Director.LINE_TICKS - 1).triangle_count == lines + 14, "W8 the line holds for 100 ms")
	var spread := _beam_at(Director.LINE_TICKS)
	runner.check(spread.triangle_count == 14 and _reach(spread.points) > _reach(fired.points.slice(lines * 3)) and not spread.colors.has(WorldBatch.FLASH_CENTRE), "W8 then the line is gone and the diamonds spread as the flash fades, got %d triangles" % spread.triangle_count)
	runner.check(_line_start(fired).is_equal_approx(laser), "W8 with no facing known the line starts 16 px over the laser's anchor, got %s" % _line_start(fired))
	for facing: Array in [[0.0, 0.0], [0.0, PI / 2.0], [PI, -PI / 4.0], [1.0, 2.5]]:
		var aimed := WorldBatch.new()
		aimed.build([], {}, 0, false, [{"type": &"beam", "anchor": Vector2(6, 4), "to": Vector2(5, 2), "age": 0, "id": 3, "role": &"tank_usa_heavy", "hull": facing[0], "turret": facing[1]}])
		var hull: float = Bake.bucket(facing[0]) * TAU / Shapes.HEADING_BUCKETS
		var turret: float = Bake.bucket(facing[1]) * TAU / Shapes.HEADING_BUCKETS
		# shapes.gd tank_usa_heavy: turret pivot -0.04, muzzle brake front face at 0.73, mid height 2.45 units of 3.5 px.
		var tip: Vector2 = Iso.world_to_plane(Vector2(6, 4) + Vector2(-0.04, 0).rotated(hull) + Vector2(0.73, 0).rotated(turret)) + Vector2(0, -2.45 * Bake.Z_SCALE)
		runner.check(_line_start(aimed).distance_to(tip) < 0.01, "W8 the line leaves the Heavy Tank's barrel tip at hull %f, turret %f, got %s, want %s" % [facing[0], facing[1], _line_start(aimed), tip])
	return true

func _line_start(batch: WorldBatch) -> Vector2:
	return (batch.points[6] + batch.points[11]) / 2.0

func _beam_at(age: int) -> WorldBatch:
	var batch := WorldBatch.new()
	batch.build([], {}, 0, false, [{"type": &"beam", "anchor": Vector2(6, 4), "to": Vector2(5, 2), "age": age, "id": 3}])
	return batch

func _nearest(points: PackedVector2Array, at: Vector2) -> float:
	var nearest: float = INF
	for point: Vector2 in points: nearest = minf(nearest, point.distance_to(at))
	return nearest

func test_depth_order_matches_sorted(runner) -> bool:
	var state: Dictionary = _golden_state()
	var order: PackedInt32Array = WorldBatch.depth_order(ViewRows.from_units(state.entities))
	var sorted: Array = state.entities.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return WorldBatch.sort_key(WorldBatch.LAYER_GROUND, Vector2(a.position[0], a.position[1]), a.id) < WorldBatch.sort_key(WorldBatch.LAYER_GROUND, Vector2(b.position[0], b.position[1]), b.id))
	var expected: Array = sorted.map(func(unit: Dictionary) -> int: return unit.id)
	var got: Array = []
	for row in order: got.append(state.entities[row].id)
	runner.check(order.size() == state.entities.size() and got == expected and expected.size() > 100, "WB20 depth_order lists the rows in depth order")
	return true

func test_unit_item_rewrite_leaves_nothing_stale(runner) -> bool:
	var state: Dictionary = _golden_state()
	var units: Array = state.entities.slice(0, 40)
	var rows = ViewRows.from_units(units)
	var item := {}
	var same: bool = true
	for i in units.size():
		WorldBatch.write_unit_item(item, rows, i)
		same = same and item == WorldBatch.objects({"entities": [units[i]]})[0]
	var sim = Fixture.make_world()
	sim.spawn(1, Vector2(10.5, 10.5), "frc_tank")
	sim.spawn(1, Vector2(14.5, 10.5), "usa_tank")
	var pair: Array = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.kind in ["frc_tank", "usa_tank"])
	pair.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kind < b.kind)
	pair[0].combat.tier = 1
	var pair_rows = ViewRows.from_units(pair)
	for i in pair.size():
		WorldBatch.write_unit_item(item, pair_rows, i)
		same = same and item == WorldBatch.objects({"entities": [pair[i]]})[0]
	runner.check(pair[0].kind == "frc_tank" and same, "WB21 one item rewritten across 40 different units, then from a tiered frc_tank to a usa_tank, equals a fresh item each time")
	return true

func test_scrap_tier_picks_the_turret(runner) -> bool:
	var sim = Fixture.make_world()
	sim.spawn(1, Vector2(10.5, 10.5), "frc_heavy_tank")
	sim.spawn(1, Vector2(14.5, 10.5), "frc_tank")
	var units: Array = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.kind in ["frc_heavy_tank", "frc_tank"])
	runner.check(units.size() == 2, "WB23 fixture: both tanks spawned")
	var items: Array = [{}, {}]
	var bodies: Array = []
	for tier in [2, 1, 0]:
		for unit: Dictionary in units: unit.combat.tier = tier if unit.kind == "frc_heavy_tank" else mini(tier, 1)
		var rows = ViewRows.from_units(units)
		for i in units.size(): WorldBatch.write_unit_item(items[i], rows, i)
		var heavy: Dictionary = items[0] if items[0].kind == "frc_heavy_tank" else items[1]
		var line: Dictionary = items[1] if items[0].kind == "frc_heavy_tank" else items[0]
		runner.check(heavy.variant == tier and line.variant == 0, "WB23 a kept Scrap Tank item draws tier %d, the Light Tank stays 0, got %d and %d" % [tier, heavy.variant, line.variant])
		var batch = WorldBatch.new()
		batch.build([heavy], {}, 1, false)
		bodies.append(batch.points)
	runner.check(bodies[0] != bodies[1] and bodies[1] != bodies[2] and bodies[0] != bodies[2], "WB23 each tier draws its own turret")
	return true

func test_unit_item_carries_the_tier(runner) -> bool:
	var sim = Fixture.make_world()
	sim.spawn(1, Vector2(10.5, 10.5), "frc_light_vehicle")
	var units: Array = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.kind == "frc_light_vehicle")
	runner.check(units.size() == 1, "WB25 fixture: an Armed Pickup spawned")
	var item := {}
	for tier in [2, 0]:
		units[0].combat.tier = tier
		WorldBatch.write_unit_item(item, ViewRows.from_units(units), 0)
		runner.check(item.get("tier", -1) == tier and item.variant == 0, "WB25 an Armed Pickup's item carries salvage tier %d for its shots, its body stays variant 0, got %d and %d" % [tier, item.get("tier", -1), item.variant])
	return true

func _glow_centres(items: Array[Dictionary], heading: float) -> Array:
	for item in items: item.heading = heading
	var batch = WorldBatch.new()
	batch.build(items, {}, 1, false)
	var found: Array = []
	for i in batch.colors.size():
		var c: Color = batch.colors[i]
		if c.a > 0.0 and Color(c, 1.0) == Color(WorldBatch.CORE_GLOW, 1.0): found.append([batch.points[i], c.a])
	return found

func test_sapper_core_glow(runner) -> bool:
	var sim = Fixture.make_world()
	sim.spawn(1, Vector2(10.5, 10.5), "frc_suicide_infantry")
	sim.spawn(1, Vector2(12.5, 10.5), "frc_rifle_infantry")
	var units: Array = sim.snapshot().entities.filter(func(unit: Dictionary) -> bool: return unit.kind in ["frc_suicide_infantry", "frc_rifle_infantry"])
	runner.check(units.size() == 2, "WB24 fixture: a Sapper and a Rifleman spawned")
	var rows = ViewRows.from_units(units)
	var items: Array[Dictionary] = []
	for i in rows.size():
		items.append({})
		WorldBatch.write_unit_item(items[i], rows, i)
	var sapper: Dictionary = items[0] if items[0].role == &"sapper" else items[1]
	var lit: Array = _glow_centres(items, PI / 4.0)
	var at: Vector2 = Iso.world_to_plane(sapper.anchor)
	runner.check(lit.size() == WorldBatch.CORE_GLOW_SEGMENTS and lit.all(func(hit: Array) -> bool: return is_equal_approx(hit[1], 0.7) and hit[0].distance_to(at + Vector2(0, -4.81)) < 0.01),
		"WB24 a Sapper facing the camera draws one soft cream glow on its chest core and the Rifleman none, got %s" % [lit])
	runner.check(_glow_centres(items, PI / 4.0 + PI).is_empty(), "WB24 a Sapper facing away shows no glow")
	var side: Array = _glow_centres(items, PI / 2.0)
	runner.check(not side.is_empty() and is_equal_approx(side[0][1], 0.7 * cos(PI / 4.0)), "WB24 the glow fades as the core turns from the camera, got %s" % [side])
	return true

func test_structure_items_follow_units(runner) -> bool:
	var state: Dictionary = _golden_state()
	var all: Array[Dictionary] = WorldBatch.objects(state)
	var structures: Array[Dictionary] = WorldBatch.structure_items(state)
	runner.check(structures.size() == 10 and all.slice(state.entities.size()) == structures, "WB22 structure_items are the buildings then sources of objects()")
	return true

static func _linear(channel: float) -> float:
	return channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4)

static func _seen(colour: Color, deutan: bool) -> Array:
	var light: Array = [_linear(colour.r), _linear(colour.g), _linear(colour.b)]
	if not deutan: return light
	var out: Array = []
	for row: Array in DEUTAN: out.append(clampf(row[0] * light[0] + row[1] * light[1] + row[2] * light[2], 0.0, 1.0))
	return out

static func _lab(light: Array) -> Array:
	var x: float = (0.4124564 * light[0] + 0.3575761 * light[1] + 0.1804375 * light[2]) / 0.95047
	var y: float = 0.2126729 * light[0] + 0.7151522 * light[1] + 0.072175 * light[2]
	var z: float = (0.0193339 * light[0] + 0.119192 * light[1] + 0.9503041 * light[2]) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	return [116.0 * f.call(y) - 16.0, 500.0 * (f.call(x) - f.call(y)), 200.0 * (f.call(y) - f.call(z))]

static func _delta_e(a: Color, b: Color, deutan: bool) -> float:
	var la: Array = _lab(_seen(a, deutan))
	var lb: Array = _lab(_seen(b, deutan))
	return sqrt(pow(la[0] - lb[0], 2) + pow(la[1] - lb[1], 2) + pow(la[2] - lb[2], 2))

func _ring_colours(batch) -> Array[Color]:
	var found: Array[Color] = []
	for colour: Color in batch.colors:
		var opaque := Color(colour, 1.0)
		if colour.a < 1.0 and not found.has(opaque): found.append(opaque)
	return found

func test_team_colours_by_player(runner) -> bool:
	var sets := {false: ["628ffa", "0e92a7", "d6120c", "ec8600"], true: ["2f7bff", "00d8e8", "ff2f45", "ff7a00"]}
	var bots: Array[int] = [3, 4]
	Palette.set_team_colours(bots)
	for bright: bool in [false, true]:
		var got: Array = [1, 2, 3, 4].map(func(owner: int) -> String: return View.owner_color(owner, bright).to_html(false))
		runner.check(got == sets[bright], "TC1 Neon %s: host, guest, bot 3, bot 4 are %s, got %s" % [bright, sets[bright], got])
	var trio := {false: ["628ffa", "0e92a7", "4ad49b", "d6120c", "ec8600", "f8e425"], true: ["2f7bff", "00d8e8", "3cf0b4", "ff2f45", "ff7a00", "ffe100"]}
	var three_bots: Array[int] = [4, 5, 6]
	Palette.set_team_colours(three_bots)
	for bright: bool in [false, true]:
		var got: Array = [1, 2, 3, 4, 5, 6].map(func(owner: int) -> String: return View.owner_color(owner, bright).to_html(false))
		runner.check(got == trio[bright], "TC1 Neon %s: three humans and three bots are %s, got %s" % [bright, trio[bright], got])
	Palette.clear_team_colours()
	return true

# Task 8: P2's slot became an ally bot, so it keeps P2's teal; the three enemy bots take the warm slots.
func test_ally_bot_keeps_the_slot_hue(runner) -> bool:
	var before: Array = OnlineTests._statics()
	var teams: Array[int] = [1, 1, 1, 2, 2, 2]
	SkirmishMain.map_path = MatchSettings.map_path("ashfall")
	SkirmishMain.starts = MatchSettings.starts("ashfall", 7, teams)
	SkirmishMain.factions = {2: "china", 4: "frc", 5: "usa", 6: "china"}
	var seats: Array[int] = [1, 3]
	var lockstep = Lockstep.new(1, seats, 4, 30, Time.get_ticks_usec, {1: [1, 2, 4, 5, 6]})
	var main = OnlineScene.instantiate()
	main.setup(OnlineTests.FakeTransport.new(), lockstep, 1, "usa", teams)
	runner.root.add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	await runner.process_frame
	var want := {false: ["628ffa", "0e92a7", "4ad49b", "d6120c", "ec8600", "f8e425"], true: ["2f7bff", "00d8e8", "3cf0b4", "ff2f45", "ff7a00", "ffe100"]}
	for bright: bool in [false, true]:
		var got: Array = [1, 2, 3, 4, 5, 6].map(func(owner: int) -> String: return View.owner_color(owner, bright).to_html(false))
		runner.check(got == want[bright], "TC6 Neon %s: host blue, ally bot 2 teal, P3 green, enemy bots red, orange, yellow, got %s" % [bright, got])
	main.free()
	OnlineTests._restore_statics(before)
	return true

func test_team_colours_delta_e(runner) -> bool:
	var bots: Array[int] = [3, 4]
	Palette.set_team_colours(bots)
	for bright: bool in [false, true]:
		var set_name: String = "neon" if bright else "base"
		var colours: Array = [1, 2, 3, 4].map(func(owner: int) -> Color: return View.owner_color(owner, bright))
		for deutan: bool in [false, true]:
			var lowest: float = 1000.0
			for i in colours.size():
				for j in range(i + 1, colours.size()): lowest = minf(lowest, _delta_e(colours[i], colours[j], deutan))
				if i > 0: lowest = minf(lowest, _delta_e(colours[i], ALLY, deutan))
			print("TEAM COLOURS %s deuteranopia=%s lowest dE76 %.1f" % [set_name, deutan, lowest])
			runner.check(lowest >= MIN_DELTA_E, "TC2 %s set, deuteranopia %s: every pair and each against ally is at least %.0f apart, lowest %.1f" % [set_name, deutan, MIN_DELTA_E, lowest])
	Palette.clear_team_colours()
	return true

func test_colour_remap_reset_between_matches(runner) -> bool:
	var items: Array[Dictionary] = WorldBatch.objects(_golden_state())
	for item: Dictionary in items: item.horde = item.owner == 3
	Palette.clear_team_colours()
	var plain := WorldBatch.new()
	plain.build(items, {}, 1, false)
	var bots: Array[int] = [3, 4]
	Palette.set_team_colours(bots)
	var team := WorldBatch.new()
	team.build(items, {}, 1, false)
	runner.check(team.colors != plain.colors and not team.colors.has(Palette.OWNER_BASE[2]), "TC3 a 2v2 create repaints a batch built from the same cached bodies")
	var rings: Array[Color] = _ring_colours(team)
	runner.check(rings.has(Palette.owner_colors(3)[0]) and not rings.has(Palette.OWNER_BASE[2]), "TC3 and the horde rings, got %s" % [rings])
	Palette.clear_team_colours()
	var again := WorldBatch.new()
	again.build(items, {}, 1, false)
	runner.check(again.colors == plain.colors, "TC3 a 1v1 create after it draws today's colours")
	return true

func test_one_v_one_colours_unchanged(runner) -> bool:
	Palette.clear_team_colours()
	for owner in range(1, 9):
		runner.check(Palette.owner_colors(owner)[0] == Palette.OWNER_BASE[owner - 1] and Palette.owner_colors(owner, true)[0] == Palette.OWNER_BRIGHT[owner - 1], "TC4 owner %d keeps its slot colour in both sets" % owner)
	return true

func test_relation_colours_by_family(runner) -> bool:
	var got: Dictionary = Palette.relation_colours(1, [1, 2, 1, 2, 1, 2] as Array[int])
	var base: Array = [1, 2, 3, 4, 5, 6].map(func(owner: int) -> String: return got[owner][0].to_html(false))
	runner.check(base == ["628ffa", "d6120c", "4ad49b", "ec8600", "0e92a7", "f8e425"], "TC5 you blue, allies green then teal, enemies red, orange, yellow in seat order, got %s" % [base])
	var mixed: Dictionary = Palette.relation_colours(2, [1, 2, 2, 1] as Array[int])
	runner.check(mixed[2][0] == Palette.OWNER_BASE[0] and mixed[3][0] == Color("4ad49b") and mixed[1][0] == Color("d6120c"), "TC5 the viewer is blue on either team")
	var big: Dictionary = Palette.relation_colours(1, [1, 2, 2, 2, 2, 2] as Array[int])
	runner.check(big[5][0] == Color("d6120c").lightened(0.35) and big[6][0] == Color("ec8600").lightened(0.35), "TC5 a fourth and fifth enemy reuse red and orange lighter")
	Palette.set_relation_colours(1, [1, 1, 2, 2] as Array[int])
	runner.check(View.owner_color(2) == Color("4ad49b") and View.owner_color(3) == Color("d6120c") and View.owner_color(2, true) == Color("3cf0b4"), "TC5 the world draws the family colours, Neon included")
	Palette.clear_team_colours()
	return true

# Every layout with sides of one to three players: each pair at least 20 apart, normal and under deuteranopia.
func test_relation_colours_delta_e(runner) -> bool:
	for bright: bool in [false, true]:
		for deutan: bool in [false, true]:
			var lowest: float = 1000.0
			var worst: String = ""
			for mates in range(1, 4):
				for foes in range(1, 4):
					var teams: Array[int] = []
					for i in mates: teams.append(1)
					for i in foes: teams.append(2)
					var colours: Dictionary = Palette.relation_colours(1, teams)
					for a in range(1, teams.size() + 1):
						for b in range(a + 1, teams.size() + 1):
							var gap: float = _delta_e(colours[a][1 if bright else 0], colours[b][1 if bright else 0], deutan)
							if gap < lowest:
								lowest = gap
								worst = "%dv%d players %d and %d" % [mates, foes, a, b]
			print("RELATION COLOURS neon=%s deuteranopia=%s lowest dE76 %.1f (%s)" % [bright, deutan, lowest, worst])
			runner.check(lowest >= MIN_DELTA_E, "TC6 neon %s, deuteranopia %s: every pair in sides up to three is at least %.0f apart, lowest %.1f at %s" % [bright, deutan, MIN_DELTA_E, lowest, worst])
	return true

# P15 salvage round, crate B: an FRC heap on a cream mat in its own colours, hull-high, at the cell centre.
func test_salvage_crate_heap(runner) -> bool:
	var items: Array[Dictionary] = WorldBatch.crate_items([{"cell": [4, 7], "until": 1050}], 0)
	runner.check(items.size() == 1 and items[0].role == &"salvage_heap" and items[0].anchor == Vector2(4.5, 7.5) and items[0].layer == WorldBatch.LAYER_GROUND, "SC1 a crate is one ground item at its cell centre, got %s" % [items])
	var batch := WorldBatch.new()
	batch.build(items, {}, 1, false)
	runner.check(batch.colors.has(Color.WHITE) and batch.colors.has(Palette.SKIN) and batch.colors.has(Palette.CRATE[0]), "SC1 white, grey and the cream mat draw")
	runner.check(not Palette.OWNER_BASE.any(func(owner: Color) -> bool: return batch.colors.has(owner)) and not batch.colors.has(Palette.NEUTRAL), "SC1 no owner colour and not the old amber")
	var top: float = 0.0
	for part in Shapes.parts(&"salvage_heap", 1).size(): top = maxf(top, Array(Bake.mesh(&"salvage_heap", part, 0, 1).lifts).max())
	runner.check(is_equal_approx(top, 1.9 * Bake.Z_SCALE), "SC1 the heap stands as high as the Light Tank's hull, 1.9 units, got %.2f px" % top)
	return true

func _ring_alphas(left: float) -> Array:
	var item: Dictionary = WorldBatch.crate_items([{"cell": [4, 7], "until": 0}], 0)[0]
	item.ring = left
	var batch := WorldBatch.new()
	batch.build([item], {}, 1, false)
	var plain := WorldBatch.new()
	item.erase("ring")
	plain.build([item], {}, 1, false)
	var ring: PackedColorArray = batch.colors.slice(0, batch.colors.size() - plain.colors.size())
	return [ring.size() / 3.0, Array(ring).filter(func(color: Color) -> bool: return is_equal_approx(color.a, WorldBatch.CRATE_SPENT_ALPHA)).size() / 6.0]

# The ring sits under the heap; 16 white dashes on a dark under-stroke, spent ones dim as the crate's life runs out.
func test_crate_ring_counts_down(runner) -> bool:
	var items: Array[Dictionary] = WorldBatch.crate_items([{"cell": [1, 1], "until": 1050}, {"cell": [2, 2], "until": 525}, {"cell": [3, 3], "until": 0}], 0)
	runner.check(items.map(func(item: Dictionary) -> float: return item.ring) == [1.0, 0.5, 0.0], "SC2 life left from the crate's until against its longest life, got %s" % [items.map(func(item: Dictionary) -> float: return item.ring)])
	var fresh: Array = _ring_alphas(1.0)
	runner.check(fresh == [128.0, 0.0], "SC2 a fresh crate: 16 dashes in two strokes, none dim, got %s" % [fresh])
	var half: Array = _ring_alphas(0.5)
	runner.check(half == [128.0, 32.0], "SC2 half its life: 8 dashes dim, two pieces in each of two strokes, got %s" % [half])
	var claimed := WorldBatch.new()
	claimed.build(WorldBatch.crate_items([{"cell": [1, 1], "until": 1050, "claimed_by": 2}], 0), {}, 1, false)
	var unclaimed := WorldBatch.new()
	unclaimed.build(WorldBatch.crate_items([{"cell": [1, 1], "until": 1050}], 0), {}, 1, false)
	var owner: Color = Palette.owner_colors(2)[0]
	runner.check(claimed.colors.has(owner) and not unclaimed.colors.has(owner), "SC2 a crate a unit is fetching wears its owner's colour on the ring's top stroke")
	return true

func test_salvage_flash_and_chevron(runner) -> bool:
	var tier_up := WorldBatch.new()
	tier_up.build([], {}, 0, false, [{"type": &"salvage", "anchor": Vector2(4, 4), "age": 0, "id": 1, "tier_up": true}])
	var credits := WorldBatch.new()
	credits.build([], {}, 0, false, [{"type": &"salvage", "anchor": Vector2(4, 4), "age": 0, "id": 1, "tier_up": false}])
	runner.check(credits.triangle_count == 4 and credits.colors.has(WorldBatch.MUZZLE_COLOR) and credits.colors.has(WorldBatch.HIT_COLOR), "SF1 a crate's credits flash warm white over orange, got %d triangles" % credits.triangle_count)
	runner.check(tier_up.triangle_count == 20 and tier_up.colors.has(Color.WHITE) and tier_up.colors.has(WorldBatch.MARK_UNDER), "SF1 a tier-up adds two white chevrons on a dark under-stroke, got %d triangles" % tier_up.triangle_count)
	var later := WorldBatch.new()
	later.build([], {}, 0, false, [{"type": &"salvage", "anchor": Vector2(4, 4), "age": 12, "id": 1, "tier_up": true}])
	var top := func(points: PackedVector2Array) -> float: return Array(points).map(func(point: Vector2) -> float: return point.y).min()
	runner.check(later.triangle_count == 16 and top.call(later.points) < top.call(tier_up.points), "SF1 the flash is gone and the chevron has risen, got %d triangles" % later.triangle_count)
	return true
