@warning_ignore_start("untyped_declaration")
extends RefCounted

const Visual = preload("res://scripts/presentation/visual_director.gd")
const Sound = preload("res://scripts/presentation/sound_director.gd")
const Cues = preload("res://scripts/presentation/sound_cues.gd")
const View = preload("res://scripts/presentation/world_view.gd")
const WorldBatch = preload("res://scripts/presentation/world_batch.gd")
const FogLayer = preload("res://scripts/presentation/fog_layer.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const SkirmishTests = preload("res://tests/test_skirmish_scene.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const HudTests = preload("res://tests/test_hud.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const Scene = preload("res://scenes/skirmish.tscn")
const HudModel = preload("res://scripts/match/hud_model.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const FogTests = preload("res://tests/test_fog_of_war.gd")
const Shapes = preload("res://scripts/presentation/shapes.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const LINE: String = "HUD/Hud/GroupLine"

func cases() -> Array[Callable]:
	return [test_hidden_shooter_draws_and_sounds_nothing, test_shooter_gone_into_fog_is_skipped, test_ghost_takes_no_effect_or_sound, test_fog_layer_follows_the_view, test_ghost_and_fogged_pile_drawn_dim, test_grey_pile_and_ghost_show_no_live_state, test_fogged_pile_draws_last_seen_amount, test_pile_dims_like_a_building,test_offline_match_is_fogged, test_dev_keys, test_dev_keys_offline_only, test_movement_key, test_movement_key_offline_only, test_dev_note_layout, test_ghost_panel_reads_last_seen, test_ghost_panel_layout, test_start_note]

func _shot(tick: int, attacker: int, target: int) -> Dictionary:
	return {"type": "shot", "tick": tick, "attacker_id": attacker, "target_id": target, "damage": 1, "splash": false}

func _events(list: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(list)
	return typed

func _obj(id: int, at: Vector2, ghost: bool = false) -> Dictionary:
	return {"id": id, "role": &"tank_usa", "anchor": at, "heading": 0.0, "target_id": -1, "ghost": ghost}

func _types(director) -> Array:
	return director.effects().map(func(effect: Dictionary) -> StringName: return effect.type)

func _unit(id: int, kind: String, owner: int, at: Vector2) -> Dictionary:
	return {"id": id, "owner": owner, "kind": kind, "position": [at.x, at.y], "combat": {"tier": 0}}

func _state(units: Array, buildings: Array = []) -> Dictionary:
	return {"units": ViewRows.from_units(units), "buildings": buildings, "match": {"status": "ongoing"}}

func _sound(state: Dictionary):
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var director = Sound.new(1, rng)
	Cues.assume(false)
	director.update(state)
	return director

# Spec P22 "Presentation": a shot whose attacker is not in the filtered rows gives no flash, line or shot sound; the hit and impact on a visible target still show.
func test_hidden_shooter_draws_and_sounds_nothing(runner) -> bool:
	var visual = Visual.new()
	visual.collect_step(5, _events([_shot(5, 9, 1)]), _events([]))
	visual.update(_events([_obj(1, Vector2(2, 2))]))
	runner.check(_types(visual) == [&"hit"], "FV1 a hidden shooter draws no muzzle or dash, only the hit on the visible target, got %s" % [_types(visual)])
	var state := _state([_unit(1, "usa_tank", 1, Vector2(2, 2))])
	var sound = _sound(state)
	sound.collect_step(5, _events([_shot(5, 9, 1)]), _events([]))
	runner.check(sound.update(state).is_empty(), "FV1 a hidden rifle makes no sound")
	var shell: Dictionary = _shot(6, 9, 1)
	shell.impact = true
	sound.collect_step(6, _events([shell]), _events([]))
	runner.check(sound.update(state).is_empty(), "FV1 a hidden shooter's shell launches unheard")
	var landed := {"type": "impact", "tick": 9, "attacker_id": 9, "target_id": 1, "point": [2.0, 2.0], "victims": [{"id": 1, "damage": 1}], "target_there": true}
	sound.collect_step(9, _events([landed]), _events([]))
	var heard: Array = sound.update(state).map(func(request: Dictionary) -> String: return request.cue)
	runner.check(heard == ["impact"], "FV1 and plays only its impact on the visible target when it lands, got %s" % [heard])
	var hidden = Visual.new()
	hidden.collect_step(6, _events([shell]), _events([]))
	hidden.update(_events([_obj(1, Vector2(2, 2))]))
	runner.check(_types(hidden).is_empty(), "FV1 a hidden shooter's shell flashes nothing at launch, got %s" % [_types(hidden)])
	hidden.collect_step(9, _events([landed]), _events([]))
	hidden.update(_events([_obj(1, Vector2(2, 2))]))
	runner.check(_types(hidden) == [&"hit"], "FV1 its hit flash lands with the impact, got %s" % [_types(hidden)])
	return true

func test_shooter_gone_into_fog_is_skipped(runner) -> bool:
	var visual = Visual.new()
	var both: Array[Dictionary] = _events([_obj(1, Vector2(2, 2)), _obj(2, Vector2(6, 2))])
	visual.update(both)
	visual.collect_step(6, _events([_shot(6, 2, 1)]), _events([]))
	visual.update(_events([_obj(1, Vector2(2, 2))]))
	runner.check(_types(visual) == [&"hit"], "FV2 a shooter that left the rows without dying draws no muzzle or dash, got %s" % [_types(visual)])
	var seen := _state([_unit(1, "usa_tank", 1, Vector2(2, 2)), _unit(2, "usa_tank", 2, Vector2(6, 2))])
	var sound = _sound(seen)
	sound.collect_step(6, _events([_shot(6, 2, 1)]), _events([]))
	runner.check(sound.update(_state([_unit(1, "usa_tank", 1, Vector2(2, 2))])).is_empty(), "FV2 and makes no sound")
	var dying = Visual.new()
	dying.update(both)
	dying.collect_step(7, _events([_shot(7, 2, 1), {"type": "death", "tick": 7, "object_id": 2}]), _events([]))
	dying.update(_events([_obj(1, Vector2(2, 2))]))
	runner.check(_types(dying).has(&"muzzle") and _types(dying).has(&"fade"), "FV2 a shooter that died in the step still flashes and fades, got %s" % [_types(dying)])
	return true

func test_ghost_takes_no_effect_or_sound(runner) -> bool:
	var visual = Visual.new()
	var world: Array[Dictionary] = _events([_obj(1, Vector2(2, 2)), _obj(7, Vector2(9, 9), true)])
	visual.update(world)
	visual.collect_step(8, _events([_shot(8, 7, 1), _shot(8, 1, 7), {"type": "death", "tick": 8, "object_id": 7}]), _events([]))
	visual.update(world)
	runner.check(_types(visual) == [&"hit", &"muzzle"], "FV3 the ghost's real building fires and dies unseen: only the hit on the own unit and its own muzzle, got %s" % [_types(visual)])
	var ghost := {"id": 7, "owner": 2, "kind": "usa_defence", "origin": [9, 9], "completed": true, "hp": 100, "max_hp": 100, "ghost": true}
	var state := _state([_unit(1, "usa_rifle_infantry", 1, Vector2(2, 2))], [ghost])
	var sound = _sound(state)
	sound.collect_step(8, _events([_shot(8, 7, 1), {"type": "death", "tick": 8, "object_id": 7}]), _events([]))
	runner.check(sound.update(state).is_empty(), "FV3 a ghost neither fires nor dies audibly")
	return true

func _view_with(mask: PackedByteArray, buildings: Array = [], sources: Array = []) -> Dictionary:
	return {"tick": 1, "map": {"size": [4, 4], "blocked_cells": []}, "players": [], "buildings": buildings, "sources": sources, "units": ViewRows.from_units([]), "fog": mask}

func test_fog_layer_follows_the_view(runner) -> bool:
	var view = View.new()
	var mask := PackedByteArray()
	mask.resize(16)
	mask[5] = 1
	var none: Array[int] = []
	view.set_view(_view_with(mask), none)
	runner.check(view.fog.visible and view.fog.uploads == 1 and view.fog.get_index() < view.get_node("Arrival").get_index() and view.fog.get_index() > view.get_node("Structures").get_index(), "FV4 the fog shows over the ground and footprints, under marks and bodies")
	view.set_view(_view_with(mask.duplicate()), none)
	runner.check(view.fog.uploads == 1, "FV4 an unchanged mask uploads nothing, got %d" % view.fog.uploads)
	mask[6] = 1
	view.set_view(_view_with(mask), none)
	runner.check(view.fog.uploads == 2, "FV4 a changed mask uploads once")
	var open := _view_with(mask)
	open.erase("fog")
	view.set_view(open, none)
	runner.check(not view.fog.visible, "FV4 a view without fog hides the layer")
	runner.check(is_equal_approx(view.fog.brightness, 0.55) and view.fog.soft, "FV4 starts at 0.55 with a soft edge (Q7 a, Q4 a)")
	view.free()
	return true

func test_ghost_and_fogged_pile_drawn_dim(runner) -> bool:
	var mask := PackedByteArray()
	mask.resize(16)
	mask[0] = 1
	var ghost := {"id": 3, "owner": 2, "kind": "usa_barracks", "origin": [2, 2], "completed": true, "work": 0, "hp": 50, "max_hp": 100, "ghost": true}
	var live := {"id": 4, "owner": 1, "kind": "usa_barracks", "origin": [0, 0], "completed": true, "work": 0, "hp": 100, "max_hp": 100}
	var lit_pile := {"id": 5, "origin": [0, 0], "boxes": 4, "footprint": [1, 1]}
	var grey_pile := {"id": 6, "origin": [3, 0], "boxes": 4, "footprint": [1, 1]}
	var items: Array[Dictionary] = WorldBatch.structure_items(_view_with(mask, [ghost, live], [lit_pile, grey_pile]))
	var dim: Dictionary = {}
	for item: Dictionary in items: dim[item.id] = item.dim
	runner.check(dim == {3: true, 4: false, 5: false, 6: true}, "FV5 the ghost and the pile on a grey cell are dimmed, got %s" % [dim])
	runner.check(items[0].hp == 50, "FV5 the ghost keeps its recorded health")
	var muted: Color = HudTests._token("muted")
	runner.check(View.bar_color(ghost, 0.5) == muted and View.bar_color(live, 0.5) == View.health_color(0.5), "FV5 a ghost's map health bar is grey, a live one keeps its health colour, got %s" % View.bar_color(ghost, 0.5))
	var batch := WorldBatch.new()
	var body := {"slots": PackedByteArray([0]), "points": PackedVector2Array([Vector2.ZERO])}
	var base: Color = Palette.owner_colors(2)[0]
	runner.check(batch._mesh_colors(body, 2, true)[0].is_equal_approx(base.darkened(0.45)) and batch._mesh_colors(body, 2)[0] == base, "FV5 a dimmed body is drawn at fog brightness 0.55")
	return true

func test_grey_pile_and_ghost_show_no_live_state(runner) -> bool:
	var mask := PackedByteArray()
	mask.resize(16)
	mask[0] = 1
	var lit_pile := {"id": 5, "origin": [0, 0], "boxes": 4, "footprint": [1, 1], "active_collector_id": null}
	var grey_pile := {"id": 6, "origin": [3, 0], "boxes": 4, "footprint": [1, 1], "active_collector_id": null}
	var view = View.new()
	var none: Array[int] = []
	view.set_view(_view_with(mask, [], [lit_pile, grey_pile]), none)
	runner.check(view.pile_lines(lit_pile).size() == 2 and view.pile_lines(grey_pile) == PackedStringArray(["Boxes 4"]), "FV10 a pile on a grey cell shows its boxes but no live docked or waiting count, got %s" % [view.pile_lines(grey_pile)])
	view.free()
	var defence := {"id": 7, "owner": 2, "kind": "usa_defence", "origin": [2, 2], "completed": true, "work": 0, "hp": 100, "max_hp": 100}
	var players: Array = [{"id": 1, "power_demand": 0, "power_supply": 0}, {"id": 2, "power_demand": 5, "power_supply": 0}]
	var selection := {"building_id": -1, "ids": [], "inspected_id": 7}
	var live: Dictionary = HudModel.panel({"tick": 30, "units": ViewRows.from_units([]), "buildings": [defence], "players": players}, selection, 1, "usa")
	var ghost: Dictionary = HudModel.panel({"tick": 30, "units": ViewRows.from_units([]), "buildings": [defence.merged({"ghost": true, "seen_tick": 0})], "players": players}, selection, 1, "usa")
	runner.check(live.get("right", "") == HudModel.OFFLINE and ghost.get("right", "") == "LAST SEEN 0:01", "FV10 an inspected ghost defence shows no live OFFLINE line, got %s" % [ghost])
	return true

func test_fogged_pile_draws_last_seen_amount(runner) -> bool:
	var fog = FogTests.new()
	var state: Dictionary = fog.pile_world(20)
	fog.drain(state.sim, state.pile, 12)
	var view: Dictionary = state.sim.view_state(FogTests.TA)
	var item: Dictionary = WorldBatch.structure_items(view).filter(func(row: Dictionary) -> bool: return row.id == state.pile)[0]
	runner.check(item.boxes == 20 and item.variant == Shapes.source_variant(20, Vector2i(4, 5)), "FV11 a pile drained in the fog keeps its last-seen 20-box shape, got %d boxes" % item.boxes)
	var world = View.new()
	var none: Array[int] = []
	world.set_view(view, none)
	var source: Dictionary = view.sources.filter(func(row: Dictionary) -> bool: return row.id == state.pile)[0]
	runner.check(world.pile_lines(source) == PackedStringArray(["Boxes 20"]), "FV11 the pile label reads the last-seen Boxes 20, got %s" % [world.pile_lines(source)])
	world.free()
	var panel: Dictionary = HudModel.panel(view, {"building_id": -1, "ids": [], "inspected_id": state.pile}, 1, "usa")
	runner.check(panel.get("value", "") == str(20 * HudModel.box_value("usa")), "FV11 the inspected pile reads its last-seen credits, got %s" % [panel])
	return true

# One lit footprint cell makes the pile live in the simulation, as it does a building, so the drawing must not dim it.
func test_pile_dims_like_a_building(runner) -> bool:
	var mask := PackedByteArray()
	mask.resize(16)
	mask[0] = 1
	var edge := {"id": 5, "origin": [0, 0], "boxes": 4, "footprint": [2, 2], "active_collector_id": null}
	var items: Array[Dictionary] = WorldBatch.structure_items(_view_with(mask, [], [edge]))
	runner.check(not items[0].dim, "FV12 a pile with one lit footprint cell and a grey centre is not dimmed")
	return true

func test_offline_match_is_fogged(runner) -> bool:
	var main = await SkirmishTests.new()._setup(runner)
	var view: Dictionary = main.driver.current().view
	var own: int = main._local_team()
	var enemies: int = 0
	for i in view.units.size():
		if main._team_of(view.units.owner[i]) != own: enemies += 1
	runner.check(view.has("fog") and main.driver.view_team() == own and own > 0, "FV6 the offline view is the local team's fogged view")
	runner.check(enemies == 0, "FV6 no enemy unit shows at the start, across the map, got %d" % enemies)
	var sim = Skirmish.create(false)
	var scout: int = sim.spawn(1, Vector2(10.5, 10.5), "usa_builder")
	var enemy: int = sim.spawn(2, Vector2(13.5, 10.5), "usa_builder")
	sim.start_match([1, 2] as Array[int])
	main.driver.adopt(sim)
	main.orders.inspected_id = enemy
	main._refresh()
	runner.check(scout != -1 and main.orders.inspected_id == enemy, "FV6 a visible enemy can be inspected")
	EconomyFixture.send(main.driver.pump.live(), {"type": "move", "player": 2, "entity_ids": [enemy], "target": [40.5, 10.5]})
	for i in 300:
		if main.driver.current().view.units.index_of(enemy) == -1: break
		BaseScene.tick(main)
	main._refresh()
	runner.check(not EconomyFixture.object(main.driver.pump.live(), enemy).is_empty() and main.orders.inspected_id == -1, "FV6 the inspected enemy walked into fog drops from the selection")
	main.free()
	return true

func _key(main, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	main._unhandled_input(event)

static func _note(main) -> String:
	return (main.get_node(LINE).find_child("Text", true, false) as Label).text

func test_dev_keys(runner) -> bool:
	var main = await SkirmishTests.new()._setup(runner)
	var seen: Array[String] = []
	for i in 3:
		_key(main, KEY_F5)
		seen.append(_note(main))
	runner.check(seen == ["Fog brightness 0.65", "Fog brightness 0.75", "Fog brightness 0.55"], "FV7 F5 cycles 0.65, 0.75, 0.55, got %s" % [seen])
	runner.check(main.get_node(LINE).visible, "FV7 the setting shows on screen")
	_key(main, KEY_F6)
	runner.check(not main._view.fog.soft and _note(main) == "Fog edge hard", "FV7 F6 turns the edge hard")
	_key(main, KEY_F6)
	runner.check(main._view.fog.soft and _note(main) == "Fog edge soft", "FV7 F6 again turns it soft")
	var own: int = main._local_team()
	if not OS.is_debug_build():
		_key(main, KEY_F7)
		runner.check(main.driver.view_team() == own, "FV7 F7 does nothing in a release export: the view stays your team's")
		main.free()
		return true
	main.hud.minimap.flashes.append({"at": Vector2(20, 20), "ally": false, "born": 0})
	_key(main, KEY_F7)
	# The switch keeps the tick, so only a reset makes the next view redraw its dots at once.
	runner.check(main.hud.minimap.flashes.is_empty(), "FV7 F7 resets the minimap")
	runner.check(main.driver.view_team() == main._team_of(main.driver.bot_players()[0]) and own != main.driver.view_team() and _note(main) == "Fog view: bot team", "FV7 F7 shows the bot team's fog")
	BaseScene.publish(main)
	var owners: Array = Array(main.shown_state.units.owner)
	runner.check(main.shown_state.has("fog") and owners.has(main.driver.bot_players()[0]) and not owners.has(main.local_player), "FV7 the next view is the bot team's: its units, none of yours, got owners %s" % [owners])
	_key(main, KEY_F7)
	runner.check(main.driver.view_team() == own and _note(main) == "Fog view: your team", "FV7 F7 again goes back to yours")
	BaseScene.publish(main)
	var placements: Array = main._sound.last_requests().filter(func(request: Dictionary) -> bool: return request.cue == "placement")
	runner.check(placements.is_empty(), "FV7 your buildings coming back into view make no placement sounds, got %d" % placements.size())
	main.free()
	return true

func test_dev_keys_offline_only(runner) -> bool:
	var main = await SkirmishTests.new()._setup(runner)
	var offline = main.driver
	main.driver = RefCounted.new()
	var taken: Array = [KEY_F5, KEY_F6, KEY_F7].map(func(code: Key) -> bool: return main.fog_key(code))
	main.driver = offline
	runner.check(taken == [false, false, false], "FV8 an online match takes no fog key, got %s" % [taken])
	runner.check(not main.fog_key(KEY_F4) and not main.fog_key(KEY_F8), "FV8 keys beside them stay free")
	main.free()
	return true

func _unit_row(main, id: int) -> Dictionary:
	var units = main.driver.current().view.units
	var at: int = units.index_of(id)
	return {"at": Vector2(units.x[at], units.y[at]), "order": Vector2(units.order_x[at], units.order_y[at])}

func test_movement_key(runner) -> bool:
	var main = await SkirmishTests.new()._setup(runner)
	var fog = main._view.fog
	var look: Array = [fog.brightness, fog.soft, main.driver.view_team()]
	runner.check(main.driver.movement_mode == "old" and not main.fog_key(KEY_F8), "MV1 Current is the default and F8 is no fog key")
	var units = main.driver.current().view.units
	var unit: int = units.id[Array(units.owner).find(main.local_player)]
	main.orders.selected_ids.assign([unit])
	main._submit({"type": "move", "entity_ids": [unit], "target": [10.5, 10.5]})
	BaseScene.tick(main)
	BaseScene.tick(main)
	var before: Dictionary = _unit_row(main, unit)
	var logged: int = main.driver.record().commands.size()
	main.driver.submit({"type": "move", "entity_ids": [unit], "target": [10.5, 10.5]})
	_key(main, KEY_F8)
	runner.check(main.driver.movement_mode == "new" and _note(main) == "Movement: New Movement + Avoidance" and main.get_node(LINE).visible, "MV1 F8 switches to New Movement + Avoidance and shows it, got '%s'" % [_note(main)])
	runner.check([fog.brightness, fog.soft, main.driver.view_team()] == look, "MV1 F8 leaves the fog look alone")
	runner.check(main.driver.queued().size() == 1 and main.driver.queued()[0].type == "move" and main.orders.selected_ids == [unit], "MV1 F8 keeps the queued order and the selection")
	BaseScene.tick(main)
	runner.check(main.driver.pump.live().movement_mode == "new" and main.driver.movement_mode == "new", "MV1 the next tick runs the new mode")
	var after: Dictionary = _unit_row(main, unit)
	runner.check(after.order == before.order and after.at.distance_to(before.at) < 1.0, "MV1 the order and position survive the switch, got %s then %s" % [before, after])
	var entries: Array = main.driver.record().commands.filter(func(c: Dictionary) -> bool: return c.player == main.local_player)
	runner.check(entries.size() == logged + 1 and entries.back().type == "move", "MV1 only the queued move is recorded %s" % [entries])
	_key(main, KEY_F8)
	runner.check(main.driver.movement_mode == "old" and _note(main) == "Movement: Current", "MV1 F8 again goes back to Current, got '%s'" % [_note(main)])
	_key(main, KEY_F5)
	runner.check(main.driver.movement_mode == "old", "MV1 a fog key does not touch movement")
	main.free()
	return true

func test_movement_key_offline_only(runner) -> bool:
	var main = await SkirmishTests.new()._setup(runner)
	var offline = main.driver
	main.driver = RefCounted.new()
	var taken: bool = main.movement_key(KEY_F8)
	main.driver = offline
	runner.check(not taken and offline.movement_mode == "old", "MV2 an online match takes no movement key")
	runner.check(not main.movement_key(KEY_F5) and not main.movement_key(KEY_F4), "MV2 other keys stay free")
	main.free()
	return true

func test_dev_note_layout(runner) -> bool:
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port: SubViewport = BaseScene.sized_port(runner, pair[0], size)
		var main = await OverlayTests.new()._scene(runner, Scene, port)
		HudTests._blocked_world(main, 1000)
		main.hud.refuse("Not enough credits")
		main.hud.show_note("Movement: New Movement + Avoidance")
		await HudTests._frames(runner)
		var line: Rect2 = HudTests._rect(main, LINE)
		var at: String = " at %s" % size
		var panels: Dictionary = BaseScene.hud_panels(main)
		runner.check(Rect2(Vector2.ZERO, Vector2(size)).grow(-8.0).encloses(line) and line.size.y == 28.0, "FV9 the note sits inside the view, 28 high%s, got %s" % [at, line])
		for path: String in panels:
			if path != LINE: runner.check(not line.intersects(panels[path]), "FV9 the note clears %s%s" % [path, at])
		port.free()
	return true

# A damaged Rotary Gun Tower (the longest building name) seen by team 11, then left to the grey; its owner is short of power.
func _ghost_tower() -> Dictionary:
	var fog = FogTests.new()
	var sim = fog.world()
	var tower: int = EconomyFixture.add_completed(sim, 2, "china_defence", Vector2i(30, 10))
	EconomyFixture.set_hp(sim, tower, 400000)
	var scout: int = sim.spawn(1, Vector2(29.5, 11.5), FogTests.SCOUT)
	fog.stepped(sim, 3)
	sim.remove_object(scout)
	fog.stepped(sim, FogTests.PERSIST + 1)
	return {"sim": sim, "tower": tower}

func _ghost_row(view: Dictionary, id: int) -> Dictionary:
	return view.buildings.filter(func(row: Dictionary) -> bool: return row.id == id)[0]

func test_ghost_panel_reads_last_seen(runner) -> bool:
	var state: Dictionary = _ghost_tower()
	var view: Dictionary = state.sim.view_state(FogTests.TA)
	var row: Dictionary = _ghost_row(view, state.tower)
	runner.check(row.get("ghost", false) and row.seen_tick > 0, "FV13 fixture: the tower is a ghost with its sight tick, got %s" % [row])
	var selection := {"building_id": -1, "ids": [], "inspected_id": state.tower}
	for case: Array in [[0, "LAST SEEN 0:00"], [29, "LAST SEEN 0:00"], [65 * 30 + 29, "LAST SEEN 1:05"], [75 * 60 * 30, "LAST SEEN 75:00"]]:
		view.tick = row.seen_tick + case[0]
		var panel: Dictionary = HudModel.panel(view, selection, 1, "usa")
		runner.check(panel.get("right", "") == case[1] and panel.get("ghost", false) and not panel.get("warn", false), "FV13 %d ticks after the last sighting the ghost reads %s, not OFFLINE, got %s" % [case[0], case[1], panel])
		runner.check(panel.get("health", "") == "400 / 1000" and is_equal_approx(panel.get("fraction", 0.0), 0.4), "FV13 the ghost's bar is at its last-seen health, got %s" % [panel])
	var site: Dictionary = row.merged({"completed": false, "work": Definitions.building("china_defence").ticks * 1000 * 62 / 100}, true)
	view.buildings = [site]
	view.tick = row.seen_tick + 30
	var site_panel: Dictionary = HudModel.panel(view, selection, 1, "usa")
	runner.check(site_panel.get("right", "") == "LAST SEEN 0:01" and site_panel.get("percent", -1) == 62, "FV13 a ghost site keeps its last-seen build percent beside LAST SEEN, got %s" % [site_panel])
	return true

func test_ghost_panel_layout(runner) -> bool:
	var hud_tests = HudTests.new()
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port: SubViewport = BaseScene.sized_port(runner, pair[0], size)
		var main = await OverlayTests.new()._scene(runner, Scene, port)
		var state: Dictionary = _ghost_tower()
		main.driver.adopt(state.sim)
		main.orders.inspected_id = state.tower
		var view: Dictionary = main.driver.current().view.duplicate()
		view.tick = _ghost_row(view, state.tower).seen_tick + 75 * 60 * 30
		main._show(view)
		await HudTests._frames(runner)
		var at: String = " at %s" % size
		var texts: Dictionary = HudTests._panel_texts(main)
		var right: Label = HudTests._panel_part(main, "RightLabel")
		runner.check(texts.Name == "Rotary Gun Tower" and texts.RightLabel == "LAST SEEN 75:00" and texts.Health == "400 / 1000" and HudTests._colour(right) != HudTests._token("warn"), "FV14 the inspected ghost reads its name, LAST SEEN and last-seen health%s, got %s" % [at, texts])
		runner.check(HudTests._fill(main, "HealthBar") == HudTests._token("muted"), "FV14 the ghost's health bar is grey%s, got %s" % [at, HudTests._fill(main, "HealthBar")])
		hud_tests._panel_contained(runner, main, HudTests._rect(main, "HUD/Hud/SelectionPanel"), "FV14 ghost" + at)
		port.free()
	return true

func test_start_note(runner) -> bool:
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port: SubViewport = BaseScene.sized_port(runner, pair[0], size)
		var main = await OverlayTests.new()._scene(runner, Scene, port)
		var now: Array = [main.hud._grouped_at]
		main.hud.now_msec = func() -> int: return now[0]
		await HudTests._frames(runner)
		var at: String = " at %s" % size
		var line: Rect2 = HudTests._rect(main, LINE)
		runner.check(main.get_node(LINE).visible and _note(main) == "Dim ground = fog: enemies there are hidden", "FV15 the match starts with the fog note%s, got '%s'" % [at, _note(main)])
		runner.check(Rect2(Vector2.ZERO, Vector2(size)).grow(-8.0).encloses(line) and line.size.y == 28.0, "FV15 the note sits inside the view, 28 high%s, got %s" % [at, line])
		var panels: Dictionary = BaseScene.hud_panels(main)
		for path: String in panels:
			if path != LINE: runner.check(not line.intersects(panels[path]), "FV15 the note clears %s%s" % [path, at])
		now[0] += 5999
		main.hud._process(0.0)
		runner.check(main.get_node(LINE).visible, "FV15 the note stays for 6 s%s" % at)
		now[0] += 1
		main.hud._process(0.0)
		runner.check(not main.get_node(LINE).visible, "FV15 the note goes at 6 s%s" % at)
		main.hud.show_note("Fog brightness 0.65")
		main._restart()
		runner.check(not main.get_node(LINE).visible, "FV15 a rematch does not repeat the note%s" % at)
		port.free()
	return true
