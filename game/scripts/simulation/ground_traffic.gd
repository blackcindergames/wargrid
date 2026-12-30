extends RefCounted

const CombatDefinitions = preload("res://scripts/simulation/combat_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Straight = preload("res://scripts/simulation/route_straightener.gd")
const Locomotion = preload("res://scripts/simulation/locomotion.gd")
const LOW := 0xffffffff
const SQUEEZE_FACTOR := 0.35

var fallbacks := 0

static func repeated(unit: Dictionary, command: Dictionary) -> bool:
	if command.type != "move" or command.has("group_speed") or unit.has("group_speed"): return false
	return plain_move(unit) and unit.order.target == command.target

static func plain_move(unit: Dictionary) -> bool:
	if unit.order == null or unit.order.type != "move": return false
	if unit.construction_id != null or (unit.collection != null and unit.collection.enabled): return false
	if unit.combat != null and unit.combat.mode != "move": return false
	return unit.status in ["moving", "path_pending"]

static func _cell(point: Array) -> Vector2i:
	return Vector2i(floori(point[0]), floori(point[1]))

static func distribute(members: Array[Dictionary], goals: Dictionary, target: Array, tick: int) -> void:
	if members.is_empty(): return
	var rows := {}
	var groups := {}
	var group: int = (tick << 32) + members[0].id
	var near := maxf(2.5, 0.7 * sqrt(float(members.size())))
	for unit in members:
		var slot: Variant = goals[unit.id]
		if slot == null: continue
		unit.traffic = {"group":group, "near":near}
		var radius := CombatDefinitions.terrain_radius(unit.kind)
		if not groups.has(radius):
			var ids: Array[int] = []
			groups[radius] = ids
		groups[radius].append(unit.id)
		rows[unit.id] = {"position":unit.position, "destination":[slot.x,slot.y], "traffic":unit.traffic}
	for ids: Array in groups.values():
		if ids.size() > 1: _arrange(ids, _cell(target), rows)
	for id: int in rows:
		var dest: Array = rows[id].destination
		goals[id] = Vector2(dest[0],dest[1])

static func _arrange(ids: Array[int], target: Vector2i, _entities: Dictionary) -> void:
	var n := ids.size()
	var axis := target * n
	for id in ids: axis -= _cell(_entities[id].position)
	if axis == Vector2i.ZERO: axis = Vector2i.RIGHT
	var units := PackedInt64Array()
	var goals := PackedInt64Array()
	var slots := {}
	# Low bits break ties by unit id or destination cell, independent of insertion order.
	for id in ids:
		var unit: Dictionary = _entities[id]
		var p := _cell(_entities[id].position)
		var dest: Array = unit.destination
		var cell := _cell(dest)
		var key := (cell.y << 16) + cell.x
		slots[key] = dest
		units.append(((axis.x * p.y - axis.y * p.x) << 32) + id)
		goals.append(((axis.x * cell.y - axis.y * cell.x) << 32) + key)
	units.sort()
	goals.sort()
	var width := ceili(n / ceilf(sqrt(n)))
	for start in range(0, n, width):
		var front := PackedInt64Array()
		var ends := PackedInt64Array()
		for i in range(start, mini(n, start + width)):
			var id := units[i] & LOW
			_entities[id].traffic.lane = (i + 0.5) / n
			var p := _cell(_entities[id].position)
			var key := goals[i] & LOW
			front.append(((-axis.x * p.x - axis.y * p.y) << 32) + id)
			ends.append(((-axis.x * (key & 65535) - axis.y * (key >> 16)) << 32) + key)
		front.sort()
		ends.sort()
		for i in front.size(): _entities[front[i] & LOW].destination = slots[ends[i] & LOW]

const MOVING := 1
const FOOT := 2
const HAULING := 4
const BUSY := 8
const SETTLED := 16

var _units: Array[Dictionary] = []
var _x := PackedFloat64Array()
var _y := PackedFloat64Array()
var _vx := PackedFloat64Array()
var _vy := PackedFloat64Array()
var _radius := PackedFloat64Array()
var _clearance := PackedFloat64Array()
var _speed := PackedFloat64Array()
var _flags := PackedInt32Array()
var _team := PackedInt32Array()
var _group := PackedInt64Array()
var _next := PackedInt32Array()
var _unit_bin := PackedInt32Array()
var _vehicle_head := PackedInt32Array()
var _foot_team := PackedInt32Array()
var _foot_head := PackedInt32Array()
var _leg_length := PackedFloat64Array()
var _width := 0
var _neighbors := PackedInt32Array()
var _enemies := PackedInt32Array()
var _nav: Straight.Navigation
var _rejoin: Dictionary[int, Array] = {}
var _tick := 0

func step(sim: RefCounted, ids: Array[int]) -> void:
	_nav = sim._navigation
	_tick = sim.tick()
	_index(sim, ids)
	for i in _units.size():
		var unit := _units[i]
		if not (_flags[i] & MOVING):
			unit.speed = 0.0
			if _flags[i] & (BUSY | HAULING) or (unit.has("traffic") and unit.traffic.get("stopped",-1) == _tick): continue
		_nearby(i)
		if _flags[i] & MOVING: _drive(i)
		else: _yield_to_traffic(i,sim.START_DELAY_TICKS)
		if floori(_x[i]) != floori(unit.position[0]) or floori(_y[i]) != floori(unit.position[1]):
			sim._fog_dirty[unit.id] = true
	_units.clear()

func _index(sim: RefCounted, ids: Array[int]) -> void:
	var size: Vector2i = _nav.size()
	_width = ((size.x + 1) >> 1) + 2
	_vehicle_head.resize(_width * (((size.y + 1) >> 1) + 2))
	_vehicle_head.fill(-1)
	_foot_team.resize(_vehicle_head.size())
	_foot_head.resize(_vehicle_head.size())
	_foot_head.fill(-1)
	_leg_length.resize(ids.size())
	_x.resize(ids.size())
	_y.resize(ids.size())
	_vx.resize(ids.size())
	_vy.resize(ids.size())
	_radius.resize(ids.size())
	_clearance.resize(ids.size())
	_flags.resize(ids.size())
	_speed.resize(ids.size())
	_team.resize(ids.size())
	_group.resize(ids.size())
	_next.resize(ids.size())
	_unit_bin.resize(ids.size())
	var kinds := {}
	var teams := {}
	for id in ids:
		var u: Dictionary = sim._entities[id]
		var kind: String = u.kind
		if Registry.air_kinds.has(kind) or u.has("container_id"): continue
		var i := _units.size()
		_units.append(u)
		var pos: Array = u.position
		_x[i] = pos[0]
		_y[i] = pos[1]
		if not kinds.has(kind):
			kinds[kind] = [CombatDefinitions.move_radius(kind),CombatDefinitions.terrain_radius(kind),FOOT if Registry.kind(kind)["class"] == "infantry" else 0]
		var row: Array = kinds[kind]
		_radius[i] = row[0]
		_clearance[i] = row[1]
		var flags: int = row[2]
		_speed[i] = u.speed
		var owner: int = u.owner
		if not teams.has(owner):
			var team: int = sim.team_of(owner)
			teams[owner] = team if team != 0 else -owner
		_team[i] = teams[owner]
		_group[i] = u.traffic.get("group",0) if u.has("traffic") else 0
		if u.collection != null and u.collection.enabled: flags |= HAULING
		_vx[i] = 0.0
		_vy[i] = 0.0
		if u.status == "moving" and not u.route.is_empty():
			flags |= MOVING
			_face(i)
		elif u.construction_id != null or (u.combat != null and u.combat.target_id != null):
			flags |= BUSY
		if u.status == "arrived": flags |= SETTLED
		_flags[i] = flags
		var bin := (1 + floori(_y[i] * 0.5)) * _width + 1 + floori(_x[i] * 0.5)
		_unit_bin[i] = bin
		# Movers can skip allied infantry and haulers even in bins shared with vehicles.
		if flags & (FOOT | HAULING):
			_next[i] = _foot_head[bin]
			_foot_head[bin] = i
			if _next[i] == -1: _foot_team[bin] = _team[i]
			elif _team[i] != _foot_team[bin]: _foot_team[bin] = 0
		else:
			_next[i] = _vehicle_head[bin]
			_vehicle_head[bin] = i

func _face(i: int) -> void:
	var goal: Array = _units[i].route[0]
	var dx: float = goal[0] - _x[i]
	var dy: float = goal[1] - _y[i]
	_leg_length[i] = sqrt(dx * dx + dy * dy)
	if _leg_length[i] <= 2.0 and _units[i].route.size() > 1:
		var u := _units[i]
		if u.has("traffic") and u.traffic.has("lane") and Straight._clear(_nav,_x[i],_y[i],u.route[1],_clearance[i]):
			u.route = u.route.slice(1)
			_face(i)
			return
	var length := maxf(1e-12, _leg_length[i])
	_vx[i] = dx / length
	_vy[i] = dy / length

func _nearby(i: int) -> void:
	_neighbors.clear()
	_enemies.clear()
	var center := _unit_bin[i]
	var x := _x[i]
	var y := _y[i]
	var team := _team[i]
	var moving := _flags[i] & MOVING
	var avoids_allies := not (_flags[i] & HAULING)
	var order: Variant = _units[i].order
	var target: Variant = order.get("target_id") if order != null else null
	for row in range(-1, 2):
		var first := center + row * _width - 1
		for bin in range(first, first + 3):
			var j := _vehicle_head[bin]
			while j >= 0:
				if j != i:
					var dx := _x[j] - x
					var dy := _y[j] - y
					if dx * dx + dy * dy <= 4.0:
						if team != _team[j]:
							_enemies.append(j)
						elif not moving or (avoids_allies and (target == null or target != _units[j].id)):
							_neighbors.append(j)
				j = _next[j]
			if moving and _foot_team[bin] == team and team != 0: continue
			j = _foot_head[bin]
			while j >= 0:
				if j != i:
					var dx := _x[j] - x
					var dy := _y[j] - y
					if dx * dx + dy * dy <= 4.0:
						if team != _team[j]: _enemies.append(j)
						elif not moving: _neighbors.append(j)
				j = _next[j]
	_neighbors.sort()
	_enemies.sort()

func _yield_to_traffic(i: int, start_delay: int) -> void:
	var unit := _units[i]
	var state: Dictionary = unit.get("traffic", {})
	if not state.has("aside"):
		for j in _neighbors:
			if not (_flags[j] & MOVING) or (_flags[j] & (HAULING | FOOT)): continue
			if _group[i] != 0 and _group[i] == _group[j]: continue
			var dx := _x[i] - _x[j]
			var dy := _y[i] - _y[j]
			if dx * _vx[j] + dy * _vy[j] <= 0.0: continue
			var side := dy * _vx[j] - dx * _vy[j]
			if absf(side) >= _radius[i] + _radius[j]: continue
			# On the centreline the approaching vehicle steers right.
			var sign_side := 1.0 if side > 0.0 or (side == 0.0 and _flags[i] & FOOT) else -1.0
			for turn: float in [sign_side, -sign_side]:
				var goal := [_x[i] - turn * _vy[j], _y[i] + turn * _vx[j]]
				if _safe(i,goal):
					state.aside = goal
					unit.traffic = state
					if not (_flags[i] & FOOT): unit.move_after = _tick + start_delay
					break
			if state.has("aside"): break
		if not state.has("aside"):
			if _flags[i] & FOOT: _unstack(i)
			return
	else:
		unit.speed = _speed[i]
	var ax: float = state.aside[0] - _x[i]
	var ay: float = state.aside[1] - _y[i]
	var length := sqrt(ax * ax + ay * ay)
	var stride := 0.07
	if not (_flags[i] & FOOT):
		# A yield has its own route and never inherits an earlier Ctrl order's speed cap.
		var drive := {"position":unit.position, "route":[state.aside], "heading":unit.heading,
				"speed":unit.speed, "move_after":unit.move_after}
		stride = Locomotion.step(drive,Registry.unit_view(unit.kind),_tick)
		unit.heading = drive.heading
		unit.speed = drive.speed
		if stride == 0.0: return
	var point: Array = state.aside if length <= stride else [_x[i] + ax / length * stride,_y[i] + ay / length * stride]
	if _safe(i,point):
		_rest(unit,point)
		if length > stride: return
	unit.speed = 0.0
	state.erase("aside")

func _unstack(i: int) -> void:
	for j in _neighbors:
		if not (_flags[j] & FOOT) or _flags[j] & MOVING: continue
		var offset := Vector2(_x[i] - _x[j], _y[i] - _y[j])
		if offset.length() >= _radius[i] * 0.5: continue
		if offset == Vector2.ZERO: offset.x = 1.0 if i > j else -1.0
		offset = offset.normalized() * 0.02
		var point := [_x[i]+offset.x, _y[i]+offset.y]
		if _safe(i,point): _rest(_units[i],point)
		return

static func _rest(unit: Dictionary, point: Array) -> void:
	unit.position = point
	if unit.status == "arrived": unit.destination = point

func _safe(i: int, point: Array) -> bool:
	for j in _enemies:
		var dx := _x[i] - _x[j]
		var dy := _y[i] - _y[j]
		var sx: float = point[0] - _x[i]
		var sy: float = point[1] - _y[i]
		var dot := dx * sx + dy * sy
		if dot >= 0.0: continue
		var reach := _radius[i] + _radius[j]
		var d := sqrt(dx * dx + dy * dy)
		var share := 0.5 if _flags[j] & MOVING else 1.0
		if -dot > share * (d - reach) * d: return false
	var radius := _clearance[i]
	# An empty five-cell square covers a one-cell sidestep and the whole hull.
	if radius <= 1.0 and absf(point[0]-_x[i]) <= 1.0 and absf(point[1]-_y[i]) <= 1.0 and _nav.clearance_squared(floori(_x[i]),floori(_y[i])) == INF: return true
	if Straight._clear(_nav,_x[i],_y[i],point,radius): return true
	return _escaping(i, point, radius)

func _escaping(i: int, point: Array, radius: float) -> bool:
	var pinned := false
	var cx := floori(_x[i])
	var cy := floori(_y[i])
	for y in range(cy-1,cy+2):
		for x in range(cx-1,cx+2):
			if _nav.is_cell_open(x,y): continue
			var dx := _x[i] - clampf(_x[i],x,x+1)
			var dy := _y[i] - clampf(_y[i],y,y+1)
			# Leaving a wall can bring a truck closer to the next tile behind the same face.
			if x != cx and y != cy:
				if absf(dx) < radius and not _nav.is_cell_open(x,cy): continue
				if absf(dy) < radius and not _nav.is_cell_open(cx,y): continue
			var start := dx * dx + dy * dy
			if start < radius * radius:
				# At exact contact the displacement to the face is zero, so the dot product cannot see entry.
				if start == 0.0:
					if (x == cx or point[0] < _x[i]) and (y == cy or point[1] < _y[i]): return false
				elif dx * (point[0] - _x[i]) + dy * (point[1] - _y[i]) < 0.0: return false
				pinned = true
			elif Straight._gap_squared(_x[i],_y[i],point[0],point[1],x,y) < radius * radius: return false
	return pinned

func _drive(i: int) -> void:
	var unit := _units[i]
	if not unit.has("traffic"): unit.traffic = {}
	var state: Dictionary = unit.traffic
	state.erase("aside")
	var def := Registry.unit_view(unit.kind)
	var vehicle: bool = def.locomotor == "treads" or def.locomotor == "wheels"
	var stop_gap := INF
	var tangent := 0.0
	var nearest := INF
	var parked := 0
	var outside_group := false
	var flow := 1.0
	var dx: float = unit.destination[0] - _x[i]
	var dy: float = unit.destination[1] - _y[i]
	var distance := sqrt(dx * dx + dy * dy)
	var leg := _leg_length[i]
	var last: bool = unit.route.size() == 1
	var convoy := vehicle and state.has("lane") and _neighbors.size() >= 4 and _enemies.is_empty()
	var parking: bool = last and distance <= 1.0
	var crowded := false
	var jam := false
	var settled := false
	var side := 0.0
	var pace := 1.0
	var look: bool = (_tick + unit.id) % 3 == 0
	var turn := 0.0 if look else float(state.get("turn",0.0))
	var heading_x := _vx[i]
	var heading_y := _vy[i]
	var near_slot: bool = last and _group[i] != 0 and distance <= state.near
	var passing: bool = state.get("pass",false) and _enemies.is_empty()
	var squeezing: bool = state.get("until",0) > _tick and _enemies.is_empty()
	for j in _neighbors:
		var px := _x[j] - _x[i]
		var py := _y[j] - _y[i]
		var gap := sqrt(px * px + py * py)
		var reach := _radius[i] + _radius[j]
		var along := heading_x * px + heading_y * py
		var across := heading_x * py - heading_y * px
		if _group[i] != _group[j]: outside_group = true
		if convoy and along > 0.0 and absf(across) < reach:
			if not (_flags[j] & MOVING) or unit.kind != _units[j].kind or _vx[j]*heading_x + _vy[j]*heading_y < -0.7:
				convoy = false
			elif gap < reach: flow = minf(flow,maxf(0.45,(gap + 0.12) / reach))
		if near_slot and _flags[j] & (SETTLED | BUSY):
			if _group[i] == _group[j] and _flags[j] & SETTLED: parked += 1
			var gx := px - dx
			var gy := py - dy
			var slot_gap := gx * gx + gy * gy
			if along > 0.0 and slot_gap < reach * reach and not is_equal_approx(slot_gap,reach * reach):
				stop_gap = minf(stop_gap,gap - reach)
				continue
			if _group[j] == _group[i] and (_flags[i] & FOOT or _single_lane(i)):
				if gap <= reach:
					_arrive(unit)
					return
				if along > 0.0 and absf(across) < reach: settled = true
		if gap >= reach and (along <= 0.0 or absf(across) >= reach + 0.12): continue
		if parking and not (_flags[j] & MOVING) and not vehicle: continue
		crowded = true
		if passing: continue
		if squeezing: reach *= SQUEEZE_FACTOR
		if not (_flags[j] & MOVING) and along > 0.0 and gap < reach: jam = true
		if vehicle and along > 0.0 and absf(across) < reach and (not last or along < distance):
			var room := maxf(0.0,gap - reach + 0.12)
			pace = minf(pace,maxf(0.45,sqrt(2.0 * def.brake * room) / def.speed))
			if gap < reach + 0.12 and gap < nearest and absf(across) < reach - 0.12:
				nearest = gap
				tangent = (along + 0.12) / maxf(absf(across),0.03) * (-1.0 if across > 0.0 else 1.0)
		if gap < reach and not parking:
			var mass := _radius[j] * _radius[j]
			var weight := mass / (mass + _radius[i] * _radius[i])
			var escape := -1.0 if across > 0.00001 else 1.0
			side += escape * (reach - gap) * 0.25 * weight * minf(1.0, (6.0 * absf(across) + maxf(0.0, along)) / maxf(gap, 1e-6))
			if not last and along > 0.0 and _group[i] == _group[j] and along >= leg:
				if Straight._clear(_nav,_x[i],_y[i],unit.route[1],_clearance[i]):
					unit.route = unit.route.slice(1)
					return
		if along <= 0.0 or absf(across) >= reach + 0.12: continue
		var parallel := _vx[j] * heading_x + _vy[j] * heading_y
		if parallel > 0.7:
			if vehicle and absf(across) >= reach: continue
			var follow := maxf(0.45,_speed[j] / def.speed)
			pace = minf(pace,follow)
			if convoy and gap < reach:
				var available := maxf(0.0,gap - SQUEEZE_FACTOR * (_radius[i] + _radius[j]))
				flow = minf(flow,maxf(0.45,(_speed[j]+available*30.0)/def.speed))
			if not vehicle or gap > reach + 0.12 or absf(across) < 0.15: continue
			if _speed[j] >= _speed[i] and Registry.unit_view(_units[j].kind).speed >= def.speed: continue
		if look and not parking:
			turn = 0.8 if across < 0.15 else -0.8
	if look: state.turn = turn
	# A packed arrival can leave an interior spot behind a ring of parked teammates.
	var packed := vehicle and parked >= 4 and not outside_group
	convoy = convoy and not outside_group
	var steer := 0.0
	if packed:
		pace = 1.0
	elif vehicle:
		if convoy:
			pace = flow
			turn = 0.0
			if nearest >= SQUEEZE_FACTOR * (2.0 * _radius[i]) + 0.12: tangent = 0.0
		var step_size: float = def.speed / 30.0
		if tangent != 0.0:
			steer = _steer(i,tangent,0.0,step_size)
		elif (convoy or not parking) and (turn != 0.0 or side != 0.0):
			steer = _steer(i,turn,side,step_size)
	var stride := Locomotion.step(unit, def, _tick, steer, leg)
	if stop_gap <= stride:
		_arrive(unit)
		return
	if _track(state,distance,crowded,settled,unit.speed < 0.25 * def.speed,i):
		_arrive(unit)
		return
	if stride == 0.0 and leg > 0.0: return
	stride = minf(stride, def.speed * pace / 30.0)
	if vehicle: unit.speed = minf(unit.speed,def.speed * pace)
	var goal: Array = unit.route[0]
	var guiding: bool = vehicle and (steer != 0.0 or state.has("steering"))
	var braking := vehicle and not packed and crowded and not passing
	var compressed := convoy or squeezing
	if not _enemies.is_empty():
		var avoid := _detour(i, heading_x, heading_y, stride)
		if not avoid.is_empty():
			unit.position = avoid
			return
	if guiding and leg > stride:
		var travel := _brake(i,unit.heading[0],unit.heading[1],stride,compressed) if braking else stride
		var shifted := [_x[i]+unit.heading[0]*travel,_y[i]+unit.heading[1]*travel]
		if steer == 0.0 and (leg <= _radius[i] or absf(heading_x*unit.heading[1]-heading_y*unit.heading[0]) < 0.00001):
			state.erase("steering")
		elif (travel > 0.0 or not state.has("lane")) and _safe(i,shifted) and _can_rejoin(i,shifted,goal):
			state.steering = true
			unit.position = shifted
			return
	if braking: stride = _brake(i,heading_x,heading_y,stride,compressed)
	var point := goal if leg <= stride else [_x[i]+heading_x*stride, _y[i]+heading_y*stride]
	var lateral := clampf(side + turn * stride,-stride,stride)
	if not vehicle and lateral != 0.0 and leg > stride:
		var shifted := [point[0]-heading_y*lateral,point[1]+heading_x*lateral]
		if _safe(i,shifted) and _can_rejoin(i,shifted,goal):
			unit.position = shifted
			return
	if jam and not state.get("pass",false) and _single_lane(i): return
	if not _safe(i,point): return
	unit.position = point
	if leg <= stride:
		unit.route = unit.route.slice(1)
		if unit.route.is_empty(): _arrive(unit)

func _brake(i: int, hx: float, hy: float, stride: float, compressed: bool) -> float:
	for j in _neighbors:
		var dx := _x[j]-_x[i]
		var dy := _y[j]-_y[i]
		var closing := hx*dx+hy*dy
		if closing <= 0.0: continue
		var gap := sqrt(dx*dx+dy*dy)
		var room := gap - SQUEEZE_FACTOR * (_radius[i] + _radius[j]) if compressed else gap - _radius[i] - _radius[j] + 0.12
		if compressed and room > 0.0 and _flags[j] & MOVING:
			var opening := maxf(0.0,dx*_vx[j]+dy*_vy[j]) * _speed[j] / 30.0
			stride = minf(stride,(0.5*room*gap + opening)/closing)
			continue
		# A tangential step can carry a vehicle clear even at contact.
		if not (_flags[j] & MOVING) and room < 0.00001 and closing <= 0.05 * gap: continue
		if room <= 0.0: return 0.0
		var share := 0.5 if _flags[j] & MOVING else 1.0
		stride = minf(stride,share * room * gap / closing)
	return stride

func _steer(i: int, turn: float, side: float, step_size: float) -> float:
	# Only imminent contact calls for a sharper turn than normal passing.
	var steer := turn if absf(turn) > 0.8 else clampf(turn + side / step_size,-0.6,0.6)
	step_size /= sqrt(1.0 + steer * steer)
	var probe := [_x[i]+(_vx[i]-_vy[i]*steer)*step_size,_y[i]+(_vy[i]+_vx[i]*steer)*step_size]
	return steer if _safe(i,probe) and _can_rejoin(i,probe,_units[i].route[0]) else 0.0

func drop(id: int) -> void:
	_rejoin.erase(id)

func _can_rejoin(i: int, point: Array, goal: Array) -> bool:
	var id: int = _units[i].id
	var x: float = point[0]
	var y: float = point[1]
	var r := _clearance[i]
	# Each replanned leg gets a fresh frozen waypoint, including after terrain edits.
	if _rejoin.has(id):
		var check := _rejoin[id]
		if is_same(check[0],goal) and Straight._to_segment(x,y,check[1],check[2],goal[0],goal[1]) < check[3]: return true
	var clearance := Straight.clearance_squared(_nav,x,y,goal,r,0.1)
	if clearance < 0.0: return false
	var margin := sqrt(clearance) - r
	if margin > 0.0: _rejoin[id] = [goal,x,y,margin * margin]
	return true

func _detour(i: int, hx: float, hy: float, stride: float) -> Array:
	for j in _enemies:
		var dx := _x[j] - _x[i]
		var dy := _y[j] - _y[i]
		var along := dx * hx + dy * hy
		var across := dy * hx - dx * hy
		var reach := _radius[i] + _radius[j]
		if along <= 0.0 or absf(across) >= reach + 0.02 or along > reach + 0.6: continue
		var right := 1.0 if across <= 0.0 else -1.0
		if not (_flags[j] & MOVING) and _tick >= _units[i].traffic.get("retry",0):
			_units[i].traffic.retry = _tick + 15
			if _flank(i,j,hx,hy,reach): return [_x[i],_y[i]]
		for sign_side: float in [right,-right]:
			var travel := _brake(i,-hy*sign_side,hx*sign_side,stride,true)
			if travel <= 0.0: continue
			var point := [_x[i] - hy * travel * sign_side,_y[i] + hx * travel * sign_side]
			if _safe(i,point) and _can_rejoin(i,point,_units[i].route[0]): return point
	return []

func _flank(i: int, j: int, hx: float, hy: float, reach: float) -> bool:
	var unit := _units[i]
	var goal: Array = unit.route[0]
	var horizontal := absf(hx) >= absf(hy)
	var fx := signf(hx) if horizontal else 0.0
	var fy := 0.0 if horizontal else signf(hy)
	var radius := _clearance[i]
	var pad := maxf(reach + 0.12, radius + 0.5)
	var ex := _x[j]
	var ey := _y[j]
	for offset in range(1,21):
		if offset * 0.5 <= reach: continue
		for side: float in [0.5,-0.5]:
			var x := ex - fy * offset * side
			var y := ey + fx * offset * side
			var a := [x - fx * pad, y - fy * pad]
			var b := [x + fx * pad, y + fy * pad]
			if not Straight._clear(_nav,_x[i],_y[i],a,radius): continue
			if not Straight._clear(_nav,a[0],a[1],b,radius): continue
			if not Straight._clear(_nav,b[0],b[1],goal,radius): continue
			if Straight._to_segment(ex,ey,_x[i],_y[i],a[0],a[1]) < reach * reach: continue
			if Straight._to_segment(ex,ey,b[0],b[1],goal[0],goal[1]) < reach * reach: continue
			a.make_read_only()
			b.make_read_only()
			unit.route = [a,b] + unit.route
			return true
	return false

func _single_lane(i: int) -> bool:
	var px := _x[i]
	var py := _y[i]
	var r := _clearance[i]
	return not Straight._clear(_nav,px,py,[px-_vy[i],py+_vx[i]],r) and not Straight._clear(_nav,px,py,[px+_vy[i],py-_vx[i]],r)

func _track(state: Dictionary, distance: float, crowded: bool, settled: bool, slow: bool, i: int) -> bool:
	state.wait = state.get("wait",0) + 1 if settled and slow else 0
	if state.wait >= 12: return true
	if crowded and _enemies.is_empty():
		if state.get("pass",false): return false
		if _units[i].speed == 0.0:
			if state.has("since"): state.since += 1
			if state.has("until"): state.until += 1
			return false
	if not crowded or not _enemies.is_empty() or (not state.has("until") and distance < state.get("mark",INF) - 0.75):
		state.mark = distance
		state.since = _tick
		state.erase("until")
		state.erase("pass")
		return false
	var ticks: int = _tick - state.since
	if ticks == 75:
		state.until = _tick + 36
		fallbacks += 1
	if ticks >= 135:
		if _single_lane(i):
			state["pass"] = true
			fallbacks += 1
		else:
			state.erase("until")
			state.mark = distance
			state.since = _tick
	return false

static func _arrive(unit: Dictionary) -> void:
	unit.route = []
	unit.status = "arrived"
	unit.destination = unit.position
	unit.speed = 0.0
	if unit.order == null or unit.order.type != "enter": unit.order = null
