@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fixture = preload("res://tests/combat_fixture.gd")
const Economy = preload("res://tests/economy_fixture.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")

const SAPPER := "frc_suicide_infantry"
const BLAST: int = 500000

func cases() -> Array[Callable]:
	return [test_reaches_a_standing_rifleman_one_cell_away, test_blast_ring_spares_allied_sappers_only, test_blast_reaches_a_building_target, test_only_the_frc_bot_trains_it_from_the_barracks, test_pack_spends_only_what_the_target_needs]

func _world() -> RefCounted:
	var sim = Fixture.world()
	sim.add_player(1, 0)
	sim.add_player(2, 0)
	return sim

func _blast_hits(sim, sapper: int) -> Dictionary:
	var hits := {}
	for event in sim.snapshot().combat_events:
		if event.type == "shot" and event.attacker_id == sapper: hits[event.target_id] = event.damage
	return hits

func _died(sim, id: int) -> bool:
	return sim.snapshot().combat_events.any(func(event: Dictionary) -> bool: return event.type == "death" and event.object_id == id)

func test_reaches_a_standing_rifleman_one_cell_away(runner) -> bool:
	var sim = _world()
	var sapper: int = sim.spawn(1, Vector2(10.5, 10.5), SAPPER)
	var rifleman: int = sim.spawn(2, Vector2(11.5, 10.5), "usa_rifle_infantry")
	Fixture.send(sim, {"type": "attack", "entity_ids": [sapper], "target_id": rifleman, "player": 1})
	for i in 90:
		sim.step()
		if Fixture.object(sim, sapper).is_empty(): break
	runner.check(Fixture.object(sim, sapper).is_empty() and Fixture.object(sim, rifleman).is_empty(), "SP1 a Sapper ordered onto a standing Rifleman one cell away reaches it within 3 s and both die in the blast")
	return true

func test_blast_ring_spares_allied_sappers_only(runner) -> bool:
	var sim = _world()
	var target: int = sim.spawn(2, Vector2(10.5, 10.5), "china_heavy_tank")
	var sapper: int = sim.spawn(1, Vector2(9.4, 10.5), SAPPER)
	var enemy_near: int = sim.spawn(2, Vector2(9.4, 11.5), "usa_rifle_infantry")
	var ally_near: int = sim.spawn(1, Vector2(9.4, 9.5), "frc_rifle_infantry")
	var ally_sapper: int = sim.spawn(1, Vector2(8.4, 10.5), SAPPER)
	var enemy_sapper: int = sim.spawn(2, Vector2(8.7, 11.2), SAPPER)
	var enemy_far: int = sim.spawn(2, Vector2(9.4, 12.5), "usa_rifle_infantry")
	Fixture.send(sim, {"type": "attack", "entity_ids": [sapper], "target_id": target, "player": 1})
	sim.step()
	var hits: Dictionary = _blast_hits(sim, sapper)
	runner.check(hits.get(target, -1) == BLAST, "SP2 the target takes the 500 blast (explosion, full against tanks)")
	runner.check(hits.get(sapper, -1) == BLAST and Fixture.object(sim, sapper).is_empty(), "SP2 the Sapper's blast hits the Sapper itself")
	runner.check(hits.has(enemy_near) and hits.has(ally_near) and hits.has(enemy_sapper), "SP2 enemies, allies and an enemy Sapper within 0.72 of the Sapper's edge are hit")
	runner.check(not hits.has(ally_sapper), "SP3 an allied Sapper in the ring is spared, so a pack does not chain")
	runner.check(not hits.has(enemy_far), "SP2 no second ring: a Rifleman 2 cells away is untouched")
	return true

func test_blast_reaches_a_building_target(runner) -> bool:
	var sim = _world()
	var barracks: int = Economy.add_completed(sim, 2, "usa_barracks", Vector2i(10, 10))
	var sapper: int = sim.spawn(1, Vector2(8.5, 11.0), SAPPER)
	Fixture.send(sim, {"type": "attack", "entity_ids": [sapper], "target_id": barracks, "player": 1})
	for i in 90:
		sim.step()
		if Fixture.object(sim, sapper).is_empty(): break
	runner.check(Fixture.object(sim, sapper).is_empty() and Fixture.object(sim, barracks).hp == Registry.kind("usa_barracks").max_hp - BLAST, "SP4 a Sapper sent at a Barracks reaches it and the blast takes 500 (explosion, full against structures)")
	return true

func test_only_the_frc_bot_trains_it_from_the_barracks(runner) -> bool:
	runner.check(Registry.kind("frc_barracks").produces.has(SAPPER), "SP5 the FRC Barracks trains the Sapper")
	var in_bot_lists: Array = []
	for faction: String in ["usa", "china", "frc"]:
		for producer: String in Registry.faction(faction).units_for:
			if Registry.faction(faction).units_for[producer].has(SAPPER): in_bot_lists.append(producer)
	runner.check(in_bot_lists == ["frc_barracks"], "SP5 only the frc bot trains the Sapper (P25 step 4): it is in the frc barracks' units_for list and no other, got %s" % [in_bot_lists])
	return true

func test_pack_spends_only_what_the_target_needs(runner) -> bool:
	var sim = _world()
	var tank: int = sim.spawn(2, Vector2(10.5, 10.5), "usa_tank")
	var pack: Array[int] = []
	for at in [Vector2(9.5, 10.5), Vector2(11.5, 10.5), Vector2(10.5, 9.5)]: pack.append(sim.spawn(1, at, SAPPER))
	Fixture.send(sim, {"type": "attack", "entity_ids": pack, "target_id": tank, "player": 1})
	sim.step()
	var spent: Array = pack.filter(func(id: int) -> bool: return Fixture.object(sim, id).is_empty())
	runner.check(Fixture.object(sim, tank).is_empty() and spent == [pack[0]], "SP6 three Sappers in reach of one Battle Tank on one tick: the lowest id detonates and kills it, the other two keep their charge, got %s spent" % [spent])
	return true
