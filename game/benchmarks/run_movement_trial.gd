extends SceneTree

const Movement = preload("res://scripts/debug/movement_workload.gd")
const Combat = preload("res://scripts/debug/combat_workload.gd")
const Stats = preload("res://scripts/debug/timing_stats.gd")
const LIMIT := 3000

func _initialize() -> void:
	quit(1)
	var passed := true
	for layout: String in ["open", "dense", "undefended"]:
		if not _measure(layout): passed = false
	if passed:
		print("MOVEMENT TRIAL PASSED 3")
		quit(0)

func _measure(layout: String) -> bool:
	var attack := layout == "undefended"
	var sim := Combat.create("hordes300") if attack else Movement.create(layout)
	if attack:
		for unit: Dictionary in sim.snapshot().entities:
			if unit.owner == 2: sim.remove_object(unit.id)
	else:
		Movement.issue_leg(sim, 0)
	sim.set_movement_mode("new")
	var times := PackedFloat64Array()
	var legs := 0
	var required := 1 if attack else 2
	while sim.tick() < LIMIT:
		var start := Time.get_ticks_usec()
		sim.step()
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		if Movement.settled(sim):
			var state := sim.snapshot()
			var finish: float = state.map.size[0] * 0.5
			for cell: Array in state.map.blocked_cells:
				finish = maxf(finish,cell[0]+1) if legs == 0 else minf(finish,cell[0])
			for unit: Dictionary in state.entities:
				if (unit.position[0] < finish) != (legs == 1):
					push_error("%s unit %d stopped on the wrong side on leg %d" % [layout, unit.id, legs + 1])
					return false
			legs += 1
			if legs == required: break
			Movement.issue_leg(sim, legs)
	var units: Array = sim.snapshot().entities
	var arrived := units.filter(func(u: Dictionary) -> bool: return u.status == "arrived").size()
	print("TRIAL ", layout, " legs=", legs, "/", required, " arrived=", arrived, "/", units.size(), " tick_ms=", Stats.summary(times))
	print(Stats.worst_tick_line("trial", layout, times, 0))
	return units.size() == 300 and arrived == 300 and legs == required and sim.tick() < LIMIT
