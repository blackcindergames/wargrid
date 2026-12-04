@warning_ignore_start("untyped_declaration")
extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")

# Movement pins were written for the 3.0 cells/s prototype speed; the shipped scout car is 2.4 (parity).
static func run_legacy_speed(runner, test: Callable) -> bool:
	var row: Dictionary = Registry.kind("usa_light_vehicle").duplicate(true)
	row.speed = 3.0
	Registry.add_test_kind("usa_light_vehicle", row)
	var ok: bool = test.call(runner)
	Registry.clear_test_kinds()
	return ok

static func make_world(credits: int = 10000, size: Vector2i = Vector2i(32,32)) -> RefCounted:
	var sim = Simulation.new([],size)
	sim.add_player(1,credits)
	sim.spawn(1,Vector2(4.5,4.5),"usa_builder")
	# Its tests place buildings anywhere on the map; fog tests build their own worlds.
	return reveal(sim)

# For tests that are not about fog: every enemy reads visible.
static func reveal(sim: RefCounted) -> RefCounted:
	sim._fog.revealed = true
	return sim

# Rebuilds the fog counters from the viewers every tick and counts disagreements.
static func check_fog(sim: RefCounted) -> RefCounted:
	sim._check_fog = true
	return sim

static func send(sim: RefCounted, payload: Dictionary) -> Dictionary:
	var state: Dictionary = sim.snapshot()
	var command: Dictionary = payload.duplicate(true)
	command.tick = command.get("tick",state.tick)
	command.player = command.get("player",1)
	var sequence: int = -1
	for entry in state.last_sequences:
		if entry.player == command.player:
			sequence = entry.sequence
	command.sequence = command.get("sequence",sequence + 1)
	return sim.issue_command(command)

static func build(runner, sim: RefCounted, kind: String, origin: Vector2i, max_ticks: int = 3000) -> int:
	var next: int = sim.snapshot().next_entity_id
	var result: Dictionary = send(sim,{"type":"build","builder_id":1,"building_kind":kind,"origin":[origin.x,origin.y]})
	runner.check(result.ok,"fixture build accepted " + kind + ": " + result.error)
	if not result.ok: return -1
	for index in range(max_ticks):
		sim.step()
		for building in sim.snapshot().buildings:
			if building.id == next and building.completed: return next
		for outcome in sim.snapshot().command_results:
			if not outcome.ok:
				runner.check(false,"fixture build execution: " + outcome.error)
				return -1
	runner.check(false,"fixture build timeout " + kind)
	return -1

static func add_completed(sim: RefCounted, owner: int, kind: String, origin: Vector2i) -> int:
	var id: int = sim._next_entity_id
	sim._next_entity_id += 1
	var hp: int = CombatDefinitions.profile(kind).max_hp
	sim._buildings[id] = {"id":id,"owner":owner,"kind":kind,"hp":hp,"max_hp":hp,"origin":[origin.x,origin.y],"completed":true,"work":0,"paid_cost":0,"builder_id":null,"approach":null,"queue":[],"active_collector_id":null}
	var combat: Variant = CombatDefinitions.initial_combat(kind)
	if combat != null: sim._buildings[id].combat = combat
	sim._replace_union(sim._union_cells())
	return id

static func set_hp(sim: RefCounted, id: int, hp: int) -> void:
	var row: Dictionary = sim._entities[id] if sim._entities.has(id) else sim._buildings[id]
	row.hp = hp

static func unfinish(sim: RefCounted, id: int) -> void:
	sim._buildings[id].completed = false

static func object(sim: RefCounted, id: int) -> Dictionary:
	var state: Dictionary = sim.snapshot()
	for key in ["entities","buildings","sources"]:
		for item in state[key]:
			if item.id == id: return item
	return {}

static func steps(sim: RefCounted, count: int) -> void:
	for index in range(count): sim.step()

# Loads a unit through a real `enter` order, as a player's right-click would.
static func load_unit(runner, sim: RefCounted, unit: int, host: int, max_ticks: int = 600) -> void:
	var result: Dictionary = send(sim, {"type": "enter", "entity_ids": [unit], "target_id": host})
	runner.check(result.ok, "fixture enter accepted: " + result.error)
	for index in range(max_ticks):
		sim.step()
		if object(sim, unit).has("container_id"): return
	runner.check(false, "fixture load timeout %d into %d" % [unit, host])
