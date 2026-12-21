@warning_ignore_start("untyped_declaration")
extends RefCounted

const Lab = preload("res://scenes/movement_lab.tscn")

const Army = preload("res://scripts/debug/movement_army.gd")
const Rows = preload("res://scripts/simulation/view_rows.gd")

func cases() -> Array[Callable]:
	return [test_drill_armies, test_army_mode, test_wait_record, test_head_on_orders, test_split_and_stop,
		test_defended_gap, test_deliveries_under_blockade, test_arrival_clicks_twice, test_lab_f8_keeps_orders, test_lab_drill_keys, test_lab_pause_and_replay]

func _entity(army, id: int) -> Dictionary:
	for unit: Dictionary in army.sim.snapshot().entities:
		if unit.id == id: return unit
	return {}

func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	return key

func _run(army, ticks: int) -> void:
	for i in ticks: army.step()

func test_drill_armies(runner) -> bool:
	var counts := [24, 20, 24, 24, 0, 40]
	for drill in 6:
		var army := Army.new(false, Army.FIRST_DRILL + drill)
		var expected: int = counts[drill]
		runner.check(army.ids.size() == expected if expected > 0 else army.ids.size() >= 3, "drill %d army %d" % [drill, army.ids.size()])
	return true

func test_army_mode(runner) -> bool:
	runner.check(Army.new(false).sim.movement_mode == "old" and Army.new(true).sim.movement_mode == "new", "constructor picks the mode")
	var army := Army.new(false, 2)
	army.set_trial(true)
	runner.check(army.sim.movement_mode == "new" and army.ids.size() == 1, "switch keeps the army")
	return true

func test_wait_record(runner) -> bool:
	var army := Army.new(false, Army.FIRST_DRILL + 3)
	var rows: Rows = army.sim.view_state().units
	var moving := Rows.STATUSES.find("moving")
	for id in army.ids: rows.status[rows.index_of(id)] = moving
	for i in 3: army.observe(rows)
	runner.check(army.longest == 2 and army.waits[army.ids[0]] == 2, "still units wait %d" % army.longest)
	for i in rows.size(): rows.x[i] += 1.0
	army.observe(rows)
	runner.check(army.longest == 2 and army.waits[army.ids[0]] == 2, "the longest wait stays after a move")
	return true

func test_head_on_orders(runner) -> bool:
	var army := Army.new(false, Army.FIRST_DRILL)
	army.step()
	var targets := {}
	for id in army.ids:
		var unit := _entity(army, id)
		runner.check(unit.order != null and unit.order.type == "move", "head-on order %d" % id)
		targets[unit.order.target[0] > 20.0] = true
	runner.check(targets.size() == 2, "two groups head the other way")
	return true

func test_split_and_stop(runner) -> bool:
	var army := Army.new(false, Army.FIRST_DRILL + 3)
	_run(army, 46)
	var scout: int = army.scout
	runner.check(_entity(army, scout).order.target[0] < 10.0, "the scout turns back")
	runner.check(_entity(army, army.ids[0]).order.target[0] > 30.0 or army.ids[0] == scout, "the column keeps its order")
	_run(army, 45)
	runner.check(_entity(army, scout).status == "idle" and _entity(army, scout).order == null, "Stop takes hold on its tick")
	var rest := 0
	for id in army.ids:
		if id != scout and _entity(army, id).order != null: rest += 1
	runner.check(rest == army.ids.size() - 1, "the column keeps rolling %d" % rest)
	return true

func test_defended_gap(runner) -> bool:
	var army := Army.new(false, Army.FIRST_DRILL + 4)
	var snap: Dictionary = army.sim.snapshot()
	var rifles: Array = snap.entities.filter(func(u: Dictionary) -> bool: return u.kind == "usa_rifle_infantry")
	runner.check(rifles.size() == 2 and rifles.any(func(u: Dictionary) -> bool: return u.owner == 2 and u.position == [20.5, 8.5]), "enemy rifleman holds the gap")
	runner.check(snap.buildings.any(func(b: Dictionary) -> bool: return b.completed) and snap.sources.size() == 1, "depot and pile stand")
	runner.check(not snap.map.blocked_cells.has([20, 11]) and army.deliveries(army.sim.view_state()) == 0, "side route open, nothing delivered")
	_run(army, 2)
	var runner_id: int = army.runners[0]
	runner.check(_entity(army, runner_id).collection.enabled, "the runner starts gathering from one order")
	_run(army, Army.GAP_CLOSE)
	snap = army.sim.snapshot()
	runner.check(snap.map.blocked_cells.has([20, 11]) and snap.map.blocked_cells.has([20, 12]), "the side route closes")
	runner.check(_entity(army, army.enemy).order != null and _entity(army, army.enemy).order.target[0] > 30.0, "the rifleman withdraws on a command")
	_run(army, Army.GAP_FRIEND - Army.GAP_CLOSE)
	runner.check(_entity(army, army.friend).order.target == [20.5, 8.5], "the friendly rifleman steps into the gap")
	return true

func test_deliveries_under_blockade(runner) -> bool:
	var army := Army.new(true, Army.FIRST_DRILL + 4)
	var crossed := false
	for i in Army.GAP_CLOSE:
		var view := army.step()
		var rows = view.units
		var at: int = rows.index_of(army.runners[0])
		if at >= 0 and rows.x[at] >= 20 and rows.x[at] <= 21 and rows.y[at] >= Army.SIDE_CELLS[0].y: crossed = true
	var boxes := army.deliveries(army.sim.view_state())
	runner.check(crossed and boxes > 0,"supply detours through the side opening and delivers %d" % boxes)
	_run(army, Army.GAP_FRIEND - Army.GAP_CLOSE)
	runner.check(army.deliveries(army.sim.view_state()) > boxes, "deliveries resume automatically when the guard leaves")
	return true

func test_arrival_clicks_twice(runner) -> bool:
	var army := Army.new(true, Army.FIRST_DRILL + 5)
	var settled := false
	for i in 2000:
		var rows = army.step().units
		if army.clicks == 2:
			runner.check(settled and army.order_distance < 6.0, "second click follows settlement at %.2f" % army.order_distance)
			break
		settled = rows.status.count(Rows.STATUSES.find("arrived")) == army.ids.size()
	runner.check(army.clicks == 2,"the parked group receives another order")
	_run(army,600)
	var end = army.sim.view_state().units
	runner.check(end.status.count(Rows.STATUSES.find("arrived")) == army.ids.size(),"group settles again at %.2f" % army.mean_distance(end))
	return true

func test_lab_f8_keeps_orders(runner) -> bool:
	var lab = Lab.instantiate()
	runner.root.add_child(lab)
	runner.check(not lab.trial and lab.army.sim.movement_mode == "old" and lab.army.ids.size() == 300, "open on Current")
	for tick in 6: lab._physics_process(1.0 / 30)
	var before := _entity(lab.army, lab.army.ids[0])
	lab._unhandled_input(_key(KEY_F8))
	var after := _entity(lab.army, lab.army.ids[0])
	runner.check(lab.trial and lab.army.sim.movement_mode == "new" and after.position == before.position and after.order == before.order, "F8 keeps position and order")
	runner.check(lab.get_node("HUD/Panel/Status").text.contains("New Movement + Avoidance"), "HUD names the mode")
	for tick in 3: lab._physics_process(1.0 / 30)
	var moving := _entity(lab.army, lab.army.ids[0])
	runner.check(moving.order != null and moving.order.target == [Army.LONG.x, Army.LONG.y], "the order survives the switch")
	lab._unhandled_input(_key(KEY_TAB))
	runner.check(lab.trial and lab.army.sim.tick() == 9, "Tab no longer restarts or toggles")
	lab._unhandled_input(_key(KEY_F8))
	runner.check(not lab.trial and lab.army.sim.movement_mode == "old", "F8 flips back")
	lab.free()
	return true

func test_lab_drill_keys(runner) -> bool:
	var lab = Lab.instantiate()
	runner.root.add_child(lab)
	var counts := {KEY_5: 24, KEY_6: 20, KEY_7: 24, KEY_8: 24, KEY_0: 40, KEY_3: 1}
	for code: Key in counts:
		lab._unhandled_input(_key(code))
		runner.check(lab.army.ids.size() == counts[code], "key %s opens its drill" % OS.get_keycode_string(code))
	lab._unhandled_input(_key(KEY_9))
	runner.check(lab.army.ids.size() >= 3 and lab.army.supply, "key 9 opens the defended gap")
	lab.free()
	return true

func test_lab_pause_and_replay(runner) -> bool:
	var lab = Lab.instantiate()
	runner.root.add_child(lab)
	lab._unhandled_input(_key(KEY_8))
	for tick in 20: lab._physics_process(1.0 / 30)
	var tick: int = lab.army.sim.tick()
	lab._unhandled_input(_key(KEY_SPACE))
	lab._unhandled_input(_key(KEY_F8))
	for i in 5: lab._physics_process(1.0 / 30)
	runner.check(lab.army.sim.tick() == tick and lab.army.sim.movement_mode == "new", "paused keeps the tick, F8 still switches")
	lab._unhandled_input(_key(KEY_R))
	runner.check(lab.army.sim.tick() == 0 and lab.trial and lab.army.sim.movement_mode == "new", "replay keeps the active mode")
	runner.check(lab.get_node("HUD/Panel/Status").text.contains("Longest wait") and lab.get_node("HUD/Panel/Status").text.contains("Fallbacks"), "HUD shows waits and fallbacks")
	lab.free()
	return true
