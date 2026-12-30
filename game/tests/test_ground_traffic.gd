@warning_ignore_start("untyped_declaration")
extends RefCounted

const Trial = preload("res://scripts/simulation/movement_trial.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Fixture = preload("res://tests/economy_fixture.gd")

func cases() -> Array[Callable]:
	return [test_radii, test_head_on, test_tank_steering, test_tank_follow, test_parallel_tanks, test_tank_wall, test_tank_turn, test_drive_past_shooter, test_mixed_redirect, test_idle_yields, test_vehicle_yield_drive, test_yield_after_group_move, test_enemy_line, test_mixed_infantry, test_alley, test_shared_bend, test_wide_bend, test_staggered_openings, test_crowded_guard, test_stack, test_edge_switch, test_build_edges, test_stop_front, test_infantry_gap, test_orders, test_oversized, test_open_parking, test_corner_parking, test_parking_reservation, test_park_by_shooter, test_supply_detour, test_supply_switch, test_wall_departure, test_yield_at_wall]

func test_radii(runner) -> bool:
	for kind: String in Registry.units():
		var row := Registry.kind(kind)
		if row["class"] == "air": continue
		var expected := 0.48
		if row["class"] == "infantry": expected = 0.22
		elif kind.ends_with("_builder") or kind.ends_with("_collector"): expected = 0.45
		elif kind.ends_with("_light_vehicle"): expected = 0.42
		elif kind.ends_with("_heavy_tank"): expected = 0.68 if kind == "china_heavy_tank" else 0.50
		runner.check(row.get("move_radius") == expected, "traffic radius " + kind)
	return true

func _move(sim, ids: Array, target: Array, sequence := 0) -> void:
	var result: Dictionary = sim.issue_command({"type":"move", "player":1, "entity_ids":ids, "target":target, "tick":sim.tick(), "sequence":sequence})
	assert(result.ok, result.error)

func test_head_on(runner) -> bool:
	var sim := Trial.new([], Vector2i(24,16))
	var a := sim.spawn(1,Vector2(4.5,8.5))
	var b := sim.spawn(1,Vector2(18.5,8.5))
	_move(sim,[a],[20.5,8.5])
	_move(sim,[b],[2.5,8.5],1)
	var gap := INF
	var right := false
	for i in 320:
		sim.step()
		var units: Array = sim.snapshot().entities
		var p := Vector2(units[0].position[0],units[0].position[1])
		var q := Vector2(units[1].position[0],units[1].position[1])
		gap = minf(gap,p.distance_to(q))
		if p.y > 8.7 and q.y < 8.3: right = true
	runner.check(gap > 0.7 and right,"steer right on approach, minimum gap %f" % gap)
	runner.check(Fixture.object(sim,a).status == "arrived" and Fixture.object(sim,b).status == "arrived","both pass and finish")
	return true

func test_tank_steering(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	var heavy := sim.spawn(1,Vector2(4.5,8.5),"china_heavy_tank")
	var medium := sim.spawn(1,Vector2(15.5,8.5),"china_light_vehicle")
	_move(sim,[heavy],[18.5,8.5])
	_move(sim,[medium],[2.5,8.5],1)
	var turned := false
	var excess := 0.0
	var slide := 0.0
	var gap := INF
	var prev := Vector2(4.5,8.5)
	for tick in 650:
		sim.step()
		var units: Array = sim.snapshot().entities
		var tank: Dictionary = units[0]
		var at := Vector2(tank.position[0],tank.position[1])
		var other := Vector2(units[1].position[0],units[1].position[1])
		gap = minf(gap,at.distance_to(other))
		if gap > 1.1 and tank.heading[1] > 0.0: turned = true
		if tank.status == "moving":
			var step := at - prev
			excess = maxf(excess,step.length() - tank.speed / 30.0)
			slide = maxf(slide,absf(step.cross(Vector2(tank.heading[0],tank.heading[1]))))
		prev = at
	runner.check(turned,"Twin-Gun turns clear before contact")
	runner.check(excess < 0.00001,"avoiding uses one driving step, excess %f" % excess)
	runner.check(slide < 0.00001,"Twin-Gun drives where its hull points, sideways step %f" % slide)
	runner.check(gap > 0.68,"Medium stays outside the Twin-Gun centre, gap %f" % gap)
	runner.check(Fixture.object(sim,heavy).status == "arrived" and Fixture.object(sim,medium).status == "arrived","both tanks finish passing")
	return true

func test_tank_follow(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	var heavy := sim.spawn(1,Vector2(7.5,8.5),"china_heavy_tank")
	var rear := sim.spawn(1,Vector2(6.4,9.1),"china_tank")
	_move(sim,[heavy],[20.5,8.5])
	_move(sim,[rear],[19.5,9.1],1)
	Fixture.steps(sim,3)
	runner.check(Fixture.object(sim,rear).heading[1] > 0.0,"offset follower steers clear before catching a slower tank")
	return true

func test_parallel_tanks(runner) -> bool:
	var sim := Trial.new([],Vector2i(32,32))
	var a := sim.spawn(1,Vector2(12.5,12.5),"usa_tank")
	var b := sim.spawn(1,Vector2(12.5,13.5),"usa_tank")
	_move(sim,[a],[25.5,14.5])
	_move(sim,[b],[25.5,15.5],1)
	Fixture.steps(sim,30)
	var pair: Array = sim.snapshot().entities
	runner.check(is_equal_approx(pair[0].position[0],pair[1].position[0]) and is_equal_approx(pair[1].position[1]-pair[0].position[1],1.0),"parallel tanks keep clear lanes")
	return true

func test_tank_wall(runner) -> bool:
	var wall: Array[Vector2i] = []
	for x in 24: wall.append(Vector2i(x,10))
	var sim := Trial.new(wall,Vector2i(24,16))
	var heavy := sim.spawn(1,Vector2(7.5,8.7),"china_heavy_tank")
	var rear := sim.spawn(1,Vector2(6.4,9.39),"china_tank")
	_move(sim,[heavy],[20.5,8.7])
	_move(sim,[rear],[19.5,9.39],1)
	Fixture.steps(sim,10)
	var follower := Fixture.object(sim,rear)
	var goal: Array = follower.destination
	var heading := Vector2(follower.heading[0],follower.heading[1])
	var direction := Vector2(goal[0]-follower.position[0],goal[1]-follower.position[1]).normalized()
	runner.check(heading.is_equal_approx(direction),"follower faces its route when the wall blocks steering")
	return true

func test_tank_turn(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	var front := sim.spawn(1,Vector2(12.5,8.5),"china_heavy_tank")
	var rear := sim.spawn(1,Vector2(14,8.5),"china_heavy_tank")
	_move(sim,[front],[3.5,8.5])
	_move(sim,[rear],[5.5,8.5],1)
	Fixture.steps(sim,100)
	runner.check(sim.movement_fallbacks() == 0,"turning a heavy column around in the open is not a jam")
	return true

func test_drive_past_shooter(runner) -> bool:
	var sim := Trial.new([],Vector2i(32,32))
	var tank := sim.spawn(1,Vector2(11.5,12.5),"usa_tank")
	var shooter := sim.spawn(1,Vector2(12.34,12.5),"usa_tank")
	var target := sim.spawn(2,Vector2(12.34,18.0),"china_heavy_tank")
	Fixture.send(sim,{"type":"attack","entity_ids":[shooter],"target_id":target})
	_move(sim,[tank],[18.5,12.5],1)
	Fixture.steps(sim,75)
	runner.check(Fixture.object(sim,tank).position[1] > 13.0,"tank drives clear of a shooter before a jam escape")
	return true

func test_mixed_redirect(runner) -> bool:
	var sim := Trial.new([],Vector2i(32,32))
	var ids := []
	for offset: Vector2 in [Vector2(0,1),Vector2.ZERO,Vector2.LEFT,Vector2(-1,1),Vector2.RIGHT,Vector2.UP]:
		var kind := "frc_heavy_tank" if ids.size() >= 4 else ("frc_light_vehicle" if ids.size() % 2 == 0 else "frc_tank")
		ids.append(sim.spawn(1,Vector2(15.25,14.75)+offset,kind))
	var previous: Array = sim.snapshot().entities
	var closest := INF
	var excess := 0.0
	for tick in 450:
		if tick == 0: _move(sim,ids,[15.16,18.08])
		if tick == 45: _move(sim,ids,[19.30,18.49],1)
		if tick == 101: _move(sim,ids,[14.99,16.14],2)
		sim.step()
		var units: Array = sim.snapshot().entities
		for i in units.size():
			var u: Dictionary = units[i]
			var p := Vector2(u.position[0],u.position[1])
			if u.status == "moving":
				var start: Array = previous[i].position
				excess = maxf(excess,p.distance_to(Vector2(start[0],start[1]))-u.speed/30.0)
			for j in i:
				var other: Array = units[j].position
				closest = minf(closest,p.distance_to(Vector2(other[0],other[1])))
		previous = units
	runner.check(excess < 0.00001,"mixed redirects respect driving speed, excess %f" % excess)
	runner.check(closest > 0.50,"vehicles keep clear of the largest tank centre, gap %f" % closest)
	runner.check(previous.all(func(u): return u.status == "arrived"),"all six finish after a reversal")
	_check_spacing(runner,previous,"position")
	return true

func test_idle_yields(runner) -> bool:
	var sim := Trial.new([], Vector2i(24,16))
	var a := sim.spawn(1,Vector2(4.5,8.5))
	var b := sim.spawn(1,Vector2(11.5,8.5))
	_move(sim,[a],[20.5,8.5])
	Fixture.steps(sim,320)
	var parked := Fixture.object(sim,b)
	runner.check(absf(parked.position[1] - 8.5) > 0.7 and parked.order == null,"idle ally steps aside and stays")
	runner.check(Fixture.object(sim,a).status == "arrived","column passes idle ally")
	return true

func test_vehicle_yield_drive(runner) -> bool:
	for kind: String in ["usa_tank","usa_light_vehicle"]:
		var sim := Trial.new([], Vector2i(24,16))
		var passer := sim.spawn(1,Vector2(4.5,8.5))
		var parked := sim.spawn(1,Vector2(6.5,8.5),kind)
		var control := sim.spawn(1,Vector2(1.5,8.5),kind)
		Fixture.steps(sim,3)
		_move(sim,[passer],[20.5,8.5])
		_move(sim,[control],[1.5,7.5],1)
		for tick in 90:
			sim.step()
			var actual := Fixture.object(sim,parked)
			var expected := Fixture.object(sim,control)
			runner.check(actual.heading == expected.heading and actual.speed == expected.speed and actual.position == [6.5,expected.position[1]],
					"%s yields like a one-cell move at tick %d" % [kind,tick])
		runner.check(Fixture.object(sim,parked).position == [6.5,7.5],kind + " parks clear of the lane")
	return true

func test_yield_after_group_move(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	var builder := sim.spawn(1,Vector2(4.5,8.5),"usa_builder")
	var rifle := sim.spawn(1,Vector2(4.5,9.5),"usa_rifle_infantry")
	Fixture.send(sim,{"type":"move","entity_ids":[builder,rifle],"target":[10.5,8.5],"group_speed":true})
	Fixture.steps(sim,400)
	var parked := Fixture.object(sim,builder)
	runner.check(parked.status == "arrived" and parked.get("group_speed") == 0.8,"builder parked after marching with infantry")
	var scout := sim.spawn(1,Vector2(parked.position[0]-2,parked.position[1]))
	_move(sim,[scout],[20.5,parked.position[1]],1)
	var fastest := 0.0
	for tick in 90:
		sim.step()
		fastest = maxf(fastest,Fixture.object(sim,builder).speed)
	runner.check(fastest > 0.8,"yield uses the builder's own speed, got %f" % fastest)
	return true

func _lane(width: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in 16:
		if y < 7 or y >= 7 + width: cells.append(Vector2i(10,y))
	return cells

func test_enemy_line(runner) -> bool:
	var sim := Trial.new(_lane(2),Vector2i(24,16))
	var a := sim.spawn(1,Vector2(5,8),"usa_builder")
	var b := sim.spawn(2,Vector2(10.5,8),"china_builder")
	_move(sim,[a],[17.5,8.0])
	Fixture.steps(sim,400)
	runner.check(Fixture.object(sim,a).position[0] < 10.0 and Fixture.object(sim,b).position == [10.5,8.0],"a defended gap stays closed")
	sim.remove_object(b)
	Fixture.steps(sim,400)
	runner.check(Fixture.object(sim,a).status == "arrived","resume the original order once the line opens")
	return true

func test_mixed_infantry(runner) -> bool:
	for kind: String in ["frc_builder","usa_builder"]:
		var sim := Trial.new([],Vector2i(16,16))
		var mover := sim.spawn(1,Vector2(6.5,8.5),"frc_builder")
		sim.spawn(2,Vector2(8.5,8.5),kind)
		sim.spawn(1,Vector2(9.5,8.5),"frc_builder")
		_move(sim,[mover],[11.5,8.5])
		var gap := INF
		for tick in 240:
			sim.step()
			var p: Array = Fixture.object(sim,mover).position
			gap = minf(gap,Vector2(p[0]-8.5,p[1]-8.5).length())
		runner.check(gap >= (0.4399 if kind == "frc_builder" else 0.6699) and Fixture.object(sim,mover).status == "arrived","an ally beside an enemy does not hide the " + kind)
	return true

func test_alley(runner) -> bool:
	var wall: Array[Vector2i] = []
	for x in 24:
		wall.append(Vector2i(x,6))
		wall.append(Vector2i(x,9))
	var sim := Trial.new(wall,Vector2i(24,16))
	var a := sim.spawn(1,Vector2(7.5,8),"china_heavy_tank")
	var b := sim.spawn(1,Vector2(10.5,8),"china_heavy_tank")
	_move(sim,[a],[17.5,8.0])
	Fixture.steps(sim,135)
	runner.check(Fixture.object(sim,a).position[0] < 10.5 and sim.movement_fallbacks() == 1,"squeeze before passing a friend in a single lane")
	Fixture.steps(sim,480)
	runner.check(Fixture.object(sim,a).status == "arrived" and sim.movement_fallbacks() == 2,"pass once after the jam and finish")
	runner.check(Fixture.object(sim,b).position == [10.5,8.0],"a blocked sidestep stays on the road")
	return true

func test_shared_bend(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in 32:
		if y < 14 or y >= 18: wall.append(Vector2i(16,y))
	for count in [5,10,11,25]:
		var sim := Trial.new(wall,Vector2i(32,32))
		var ids := []
		for i in count:
			var kind := "usa_tank" if count == 11 and i % 2 == 0 else "usa_light_vehicle"
			ids.append(sim.spawn(1,Vector2(12.5-i%5,11.5-floori(i/5.0)),kind))
		_move(sim,ids,[24.5,23.5])
		var upper := false
		var lower := false
		for tick in 1600:
			sim.step()
			if count != 25 or (upper and lower): continue
			for u: Dictionary in sim.snapshot().entities:
				if floori(u.position[0]) != 16: continue
				if u.position[1] < 16.0: upper = true
				else: lower = true
		if count == 25: runner.check(upper and lower,"the column uses both halves of a clear opening")
		var units: Array = sim.snapshot().entities
		runner.check(units.all(func(u): return u.status == "arrived" and u.position[0] > 17.0),"all %d vehicles clear the shared bend and park" % count)
		_check_spacing(runner,units,"position")
	return true

func test_wide_bend(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in 15: wall.append(Vector2i(16,y))
	var sim := Trial.new(wall,Vector2i(32,32))
	var lead := sim.spawn(1,Vector2(12.5,11.5))
	var rear := sim.spawn(1,Vector2(11.5,11.5))
	_move(sim,[lead,rear],[24.5,8.5])
	sim.step()
	for u: Dictionary in sim.snapshot().entities:
		runner.check(u.route.size() > 1 and u.route[0][1] < 20.0,"a pair turns near the wall tip even on a wide portal")
	return true

func test_staggered_openings(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in 32:
		if y < 6 or y >= 10: wall.append(Vector2i(15,y))
		if y < 20 or y >= 24: wall.append(Vector2i(19,y))
	var sim := Trial.new(wall,Vector2i(32,32))
	var ids := []
	for i in 25: ids.append(sim.spawn(1,Vector2(12.5-i%5,11.5-floori(i/5.0))))
	_move(sim,ids,[26.5,25.5])
	var gap := INF
	for tick in 1600:
		sim.step()
		var rows = sim.view_state().units
		for i in ids.size():
			var p := Vector2(rows.x[i],rows.y[i])
			for j in i:
				if p.x < 20.0 or rows.x[j] < 20.0: gap = minf(gap,p.distance_to(Vector2(rows.x[j],rows.y[j])))
	runner.check(gap >= 0.35*0.84-0.08,"scouts brake through both turns, gap %f" % gap)
	runner.check(sim.snapshot().entities.all(func(u): return u.status == "arrived" and u.position[0] >= 20.0),"the whole column clears both turns")
	return true

func test_crowded_guard(runner) -> bool:
	var wall: Array[Vector2i] = []
	for y in 32:
		if y < 14 or y >= 18: wall.append(Vector2i(16,y))
	var sim := Trial.new(wall,Vector2i(32,32))
	var ids := []
	for i in 16: ids.append(sim.spawn(1,Vector2(12.5-i%5,11.5-floori(i/5.0))))
	sim.spawn(2,Vector2(16.5,16.5),"usa_builder")
	_move(sim,ids,[24.5,23.5])
	var gap := INF
	var enemy := INF
	for tick in 350:
		sim.step()
		var rows = sim.view_state().units
		for i in ids.size():
			var p := Vector2(rows.x[i],rows.y[i])
			enemy = minf(enemy,p.distance_to(Vector2(rows.x[16],rows.y[16])))
			for j in i: gap = minf(gap,p.distance_to(Vector2(rows.x[j],rows.y[j])))
	runner.check(enemy >= 0.87-0.00001,"guard blocks the convoy, gap %f" % enemy)
	runner.check(gap >= 0.35*0.84-0.08,"scouts brake behind the queue, gap %f" % gap)
	return true

func test_stack(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	var a := sim.spawn(1,Vector2(7.5,7.99),"usa_rifle_infantry")
	var b := sim.spawn(1,Vector2(7.5,8.01),"usa_rifle_infantry")
	Fixture.steps(sim,30)
	runner.check(absf(Fixture.object(sim,a).position[1]-Fixture.object(sim,b).position[1]) >= 0.11,"stacked idle infantry part")
	var at: Array = Fixture.object(sim,a).position
	Fixture.steps(sim,30)
	runner.check(at == Fixture.object(sim,a).position,"idle infantry stop separating")
	return true

func test_stop_front(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	var a := sim.spawn(1,Vector2(7.5,8))
	var b := sim.spawn(1,Vector2(6.5,8))
	_move(sim,[b],[17.5,8.0])
	Fixture.send(sim,{"type":"stop","entity_ids":[a]})
	sim.step()
	runner.check(Fixture.object(sim,a).position == [7.5,8.0],"a Stop takes priority over yielding on its tick")
	return true

func test_edge_switch(runner) -> bool:
	var sim := Trial.new([],Vector2i(24,16))
	sim.set_movement_mode("old")
	var a := sim.spawn(1,Vector2(7.5,8))
	var b := sim.spawn(1,Vector2(7.5,9))
	_move(sim,[a,b],[0.5,8.5])
	sim.step()
	sim.set_movement_mode("new")
	sim.step()
	var u: Array = sim.snapshot().entities
	runner.check(u[0].order != null and u[0].get("traffic",{}).has("group") and u[0].traffic.group == u[1].traffic.group,"switch keeps the group at a map edge")
	Fixture.steps(sim,400)
	runner.check(Fixture.object(sim,a).status == "arrived" and Fixture.object(sim,b).status == "arrived","both units finish the edge order")
	return true

func test_build_edges(runner) -> bool:
	for origin: Vector2 in [Vector2(14.5,8.5),Vector2(8.5,14.5)]:
		var sim := Trial.new([],Vector2i(24,24))
		sim.add_player(1,5000)
		sim.spawn(1,origin,"usa_builder")
		Fixture.reveal(sim)
		if origin.y > 10: sim.set_movement_mode("old")
		var result := Fixture.send(sim,{"type":"build","builder_id":1,"building_kind":"usa_power_plant","origin":[8,8]})
		sim.step()
		sim.set_movement_mode("new")
		Fixture.steps(sim,800)
		runner.check(result.ok and sim.snapshot().buildings[0].completed,"builder reaches the outside of the footprint from %s" % origin)
	return true

func test_infantry_gap(runner) -> bool:
	var sim := Trial.new(_lane(1),Vector2i(24,16))
	var b := sim.spawn(1,Vector2(5.5,8.5),"usa_tank")
	var a := sim.spawn(1,Vector2(4.5,7.5),"frc_builder")
	_move(sim,[b,a],[14.5,7.5])
	Fixture.steps(sim,520)
	runner.check(Fixture.object(sim,a).position[0] > 11.0 and Fixture.object(sim,b).position[0] < 10.0,"only infantry fit a one-cell opening")
	return true

func test_orders(runner) -> bool:
	var sim := Trial.new([],Vector2i(36,16))
	var a := sim.spawn(1,Vector2(4.5,6.5))
	var b := sim.spawn(1,Vector2(4.5,9.5))
	_move(sim,[a,b],[30.5,8.5])
	Fixture.steps(sim,40)
	var old := sim.snapshot()
	var result := sim.issue_command({"type":"stop","player":1,"entity_ids":[a],"tick":sim.tick(),"sequence":1})
	sim.step()
	var next := sim.snapshot()
	runner.check(result.ok and next.entities[0].position == old.entities[0].position and next.entities[1].position != old.entities[1].position,"Stop detaches immediately")
	return true

func test_oversized(runner) -> bool:
	var sim := Trial.new([],Vector2i(36,16))
	var a := sim.spawn(1,Vector2(4.5,6.5),"china_heavy_tank")
	var b := sim.spawn(1,Vector2(4.5,9.5))
	_move(sim,[a,b],[30.5,8.5])
	sim.step()
	var p: Array = Fixture.object(sim,a).destination
	var q: Array = Fixture.object(sim,b).destination
	runner.check(Vector2(p[0],p[1]).distance_to(Vector2(q[0],q[1])) >= 1.43999,"heavy in selection widens slots")
	return true

func test_open_parking(runner) -> bool:
	for count in [3,4,12]:
		var sim := Trial.new([],Vector2i(32,32))
		var ids := []
		for i in count:
			var kind := "usa_light_vehicle" if count == 4 and i % 2 else "usa_tank"
			if count == 12: kind = "usa_heavy_tank"
			ids.append(sim.spawn(1,Vector2(12.5 + i % 2,12.5 + floori(i / 2.0)),kind))
		var targets := [[15.96,12.5],[11.5,11.5]]
		for sequence in targets.size():
			_move(sim,ids,targets[sequence],sequence)
			sim.step()
			var units: Array = sim.snapshot().entities
			_check_spacing(runner,units,"destination")
			if count == 4:
				_check_mixed_pass(runner,sim)
			else:
				Fixture.steps(sim,400)
			units = sim.snapshot().entities
			runner.check(units.all(func(u): return u.status == "arrived"),"group parks after a short redirect")
			_check_spacing(runner,units,"position")
			Fixture.steps(sim,60)
			runner.check(sim.snapshot().entities.map(func(u): return u.position) == units.map(func(u): return u.position),"parked group stays still")
	return true

func _check_mixed_pass(runner, sim) -> void:
	var closest := INF
	for tick in 400:
		sim.step()
		var rows = sim.view_state().units
		for tank in [0,2]:
			for scout in [1,3]:
				var gap := Vector2(rows.x[tank]-rows.x[scout],rows.y[tank]-rows.y[scout]).length()
				closest = minf(closest,gap)
	runner.check(closest >= Registry.kind("usa_tank").move_radius,"Scout centre stays outside a tank during redirect, got %f" % closest)

func _check_spacing(runner, units: Array, key: String) -> void:
	for a: Dictionary in units:
		for b: Dictionary in units:
			if b.id <= a.id: continue
			var reach: float = Registry.kind(a.kind).move_radius + Registry.kind(b.kind).move_radius
			var gap := Vector2(a[key][0] - b[key][0],a[key][1] - b[key][1]).length()
			runner.check(gap >= reach or is_equal_approx(gap,reach),"%d vehicles, %s gap %f below %f" % [units.size(),key,gap,reach])

func test_corner_parking(runner) -> bool:
	var sim := Trial.new([],Vector2i(32,32))
	var ids := []
	for x in 4: ids.append(sim.spawn(1,Vector2(2.5+x,12.5),"usa_tank"))
	_move(sim,ids,[30.96,30.96])
	sim.step()
	_check_spacing(runner,sim.snapshot().entities,"destination")
	Fixture.steps(sim,1500)
	var units: Array = sim.snapshot().entities
	runner.check(units.all(func(u): return u.status == "arrived"),"group parks at the corner")
	_check_spacing(runner,units,"position")
	return true

func test_parking_reservation(runner) -> bool:
	var sim := Trial.new([],Vector2i(32,32))
	var a := sim.spawn(1,Vector2(2.5,12.5),"usa_tank")
	var b := sim.spawn(1,Vector2(3.5,12.5),"usa_tank")
	sim.spawn(1,Vector2(17.2,12.5),"usa_tank")
	_move(sim,[a,b],[15.999999,12.5])
	sim.step()
	for id in [a,b]:
		var goal: Array = Fixture.object(sim,id).destination
		runner.check(Vector2i(floori(goal[0]),floori(goal[1])) != Vector2i(17,12),"rounding cannot steal an occupied cell")
	return true

func test_park_by_shooter(runner) -> bool:
	var sim := Trial.new([],Vector2i(32,32))
	var a := sim.spawn(1,Vector2(11.5,12.5),"usa_tank")
	var b := sim.spawn(1,Vector2(12.5,12.5),"usa_tank")
	var shooter := sim.spawn(1,Vector2(16.05,12.5),"usa_tank")
	var target := sim.spawn(2,Vector2(21.5,12.5),"usa_heavy_tank")
	Fixture.send(sim,{"type":"attack","entity_ids":[shooter],"target_id":target})
	_move(sim,[a,b],[14.96,12.5],1)
	var before: Array = Fixture.object(sim,shooter).position
	Fixture.steps(sim,180)
	var guard := Fixture.object(sim,shooter)
	runner.check(guard.position == before and guard.combat.target_id == target,"stationary shooter holds")
	runner.check(Fixture.object(sim,a).status == "arrived" and Fixture.object(sim,b).status == "arrived","both park beside the shooter")
	_check_spacing(runner,sim.snapshot().entities,"position")
	return true

func test_wall_departure(runner) -> bool:
	for offset: float in [10.5,10.45,10.875]:
		for vertical: bool in [true,false]:
			var wall: Array[Vector2i] = []
			for j in 3: wall.append(Vector2i(8,10+j) if vertical else Vector2i(10+j,8))
			var sim := Trial.new(wall,Vector2i(24,24))
			var start := Vector2(9.0,offset) if vertical else Vector2(offset,9.0)
			var truck := sim.spawn(1,start,"china_collector")
			_move(sim,[truck],[12.5,offset] if vertical else [offset,12.5])
			Fixture.steps(sim,160)
			runner.check(Fixture.object(sim,truck).status == "arrived","truck leaves a continuous wall from %s" % start)
	return true

func test_yield_at_wall(runner) -> bool:
	var edge := Trial.new([Vector2i(8,10)],Vector2i(24,24))
	var truck := edge.spawn(1,Vector2(9.0,10.5),"china_collector")
	var scout := edge.spawn(1,Vector2(9.81,9.2))
	_move(edge,[scout],[9.81,15.2])
	var corner := Trial.new([Vector2i(8,10)],Vector2i(24,24))
	var other := corner.spawn(1,Vector2(9.25,9.9),"china_collector")
	var passing := corner.spawn(1,Vector2(7.5,9.16))
	_move(corner,[passing],[15.5,9.16])
	var min_x := 9.0
	var max_y := 0.0
	for tick in 160:
		edge.step()
		corner.step()
		min_x = minf(min_x,Fixture.object(edge,truck).position[0])
		max_y = maxf(max_y,Fixture.object(corner,other).position[1])
	runner.check(min_x >= 9.0,"yield from a wall never enters it")
	runner.check(max_y <= 9.9 and Fixture.object(corner,other).position[1] < 9.5,"yield away from an exposed corner")
	return true

func test_supply_switch(runner) -> bool:
	for y: float in [10.5,10.45]:
		var sim := Trial.new([],Vector2i(24,24))
		sim.add_player(1,0)
		Fixture.add_completed(sim,1,"china_supply_center",Vector2i(6,10))
		var source := sim.add_supply_source(Vector2i(10,5),40)
		sim.set_movement_mode("old")
		var truck := sim.spawn(1,Vector2(9.25,y),"china_collector")
		sim.set_movement_mode("new")
		runner.check(Fixture.send(sim,{"type":"gather","entity_ids":[truck],"source_id":source}).ok,"truck at the old dock can gather")
		Fixture.steps(sim,600)
		runner.check(sim.snapshot().players[0].credits > 0,"truck leaves the old dock and delivers after switching movement at y=%s" % y)
	return true

func test_supply_detour(runner) -> bool:
	for kind: String in ["china_collector","frc_builder"]:
		var sim := Trial.new([],Vector2i(32,24))
		sim.add_player(1,0)
		var source := sim.add_supply_source(Vector2i(20,5),40)
		var id := sim.spawn(1,Vector2(5.5,7.5),kind)
		var enemy := sim.spawn(2,Vector2(12.5,7.5),"frc_builder")
		Fixture.send(sim,{"type":"gather","entity_ids":[id],"source_id":source})
		var gap := INF
		for i in 560:
			sim.step()
			var unit := Fixture.object(sim,id)
			var dx: float = unit.position[0] - 12.5
			var dy: float = unit.position[1] - 7.5
			gap = minf(gap,sqrt(dx * dx + dy * dy))
			if unit.collection.cargo > 0: break
		runner.check(gap >= (0.6699 if kind == "china_collector" else 0.4399) and Fixture.object(sim,enemy).position == [12.5,7.5], "enemy holds ground against %s gap %f" % [kind,gap])
		runner.check(Fixture.object(sim,id).collection.cargo > 0, "automatic supply detour " + kind)
	return true
