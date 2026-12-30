extends RefCounted

const ORDERED: Array[String] = ["move", "attack", "attack_move"]

static func step(unit: Dictionary, kind_def: Dictionary, tick: int, steer := 0.0, leg := 0.0) -> float:
	var cap: float = _cap(unit, kind_def)
	var locomotor: String = kind_def.locomotor
	if locomotor == "air":
		_snap_heading(unit)
		return cap / 30.0
	var desired := _desired(unit, steer)
	var factor: float = 1.0
	var unit_heading: Array = unit.heading
	var heading_x: float = unit_heading[0]
	var heading_y: float = unit_heading[1]
	var speed: float = unit.speed
	if desired != Vector2.ZERO and (desired.x != heading_x or desired.y != heading_y):
		var heading := Vector2(heading_x, heading_y)
		factor = heading_factor(locomotor, angle_between(heading, desired), kind_def)
		var turn_cos: float = kind_def.turn_cos
		var turn_sin: float = kind_def.turn_sin
		var turned := turn(heading, desired, turn_cos, turn_sin)
		if locomotor == "wheels": turned = _wheel_turn(heading, desired, speed, kind_def)
		unit.heading = [turned.x, turned.y]
	var move_after: int = unit.move_after
	if tick < move_after: return 0.0
	var brake: float = kind_def.brake
	var remaining := leg
	if 2.0 * brake * leg < cap * cap or leg < cap / 30.0:
		remaining = _route_length_until(unit, 2.0 * brake, cap * cap, cap / 30.0)
	var stoppable: float = sqrt(2.0 * brake * remaining)
	var accel: float = kind_def.accel
	# A wheel factor is the unit's own turn speed over its own speed, not a share of a group cap.
	var limit: float = minf(cap, kind_def.speed * factor) if locomotor == "wheels" else cap * factor
	speed = minf(minf(speed + accel / 30.0, limit), stoppable)
	unit.speed = speed
	return minf(speed / 30.0, remaining)

# A group-speed order holds only while the unit's intent is still the ordered one.
static func _cap(unit: Dictionary, kind_def: Dictionary) -> float:
	var own: float = kind_def.speed
	if not unit.has("group_speed"): return own
	if unit.combat != null and not unit.combat.mode in ORDERED: return own
	return minf(own, unit.group_speed)

# Wheels turn in proportion to speed up to turn speed (Locomotor.cpp moveTowardsPositionWheels, turnFactor); the step uses sin(k a) = k sin(a), exact enough at 3 degrees.
static func _wheel_turn(heading: Vector2, desired: Vector2, speed: float, kind_def: Dictionary) -> Vector2:
	var k: float = minf(speed / maxf(kind_def.min_turn_speed, kind_def.speed / 4.0), 1.0)
	var sin_step: float = kind_def.turn_sin * k
	return turn(heading, desired, sqrt(1.0 - sin_step * sin_step), sin_step)

static func angle_between(a: Vector2, b: Vector2) -> float:
	var dot: float = a.x * b.x + a.y * b.y
	var x: float = absf(dot)
	var y: float = absf(a.x * b.y - a.y * b.x)
	var high: float = maxf(x, y)
	if high == 0.0: return 0.0
	var z: float = minf(x, y) / high
	var z2: float = z * z
	var t: float = z * (0.99997726 + z2 * (-0.33262347 + z2 * (0.19354346 + z2 * (-0.11643287 + z2 * (0.05265332 - 0.01172120 * z2)))))
	if y > x: t = 1.5707963267948966 - t
	if dot < 0.0: t = 3.141592653589793 - t
	return t * 57.295779513082323

static func turn(heading: Vector2, desired: Vector2, cos_step: float, sin_step: float) -> Vector2:
	if heading.x * desired.x + heading.y * desired.y >= cos_step: return desired
	var turn_sign: float = -1.0 if heading.x * desired.y - heading.y * desired.x < 0.0 else 1.0
	var turned := Vector2(heading.x * cos_step - turn_sign * heading.y * sin_step, turn_sign * heading.x * sin_step + heading.y * cos_step)
	return turned / sqrt(turned.x * turned.x + turned.y * turned.y)

static func heading_factor(locomotor: String, angle: float, kind_def: Dictionary) -> float:
	if locomotor == "wheels":
		if angle <= 9.0: return 1.0
		var speed: float = kind_def.speed
		return maxf(kind_def.min_turn_speed, speed / 4.0) / speed
	return maxf(0.0, 1.0 - angle / 45.0)

static func _desired(unit: Dictionary, steer := 0.0) -> Vector2:
	var route: Array = unit.route
	if route.is_empty(): return Vector2.ZERO
	var waypoint: Array = route[0]
	var position: Array = unit.position
	var dx: float = float(waypoint[0]) - float(position[0])
	var dy: float = float(waypoint[1]) - float(position[1])
	if steer != 0.0:
		var forward := dx
		dx -= dy * steer
		dy += forward * steer
	var length: float = sqrt(dx * dx + dy * dy)
	if length < 1e-9: return Vector2.ZERO
	return Vector2(dx / length, dy / length)

static func _snap_heading(unit: Dictionary) -> void:
	var desired := _desired(unit)
	if desired != Vector2.ZERO: unit.heading = [desired.x, desired.y]

static func braking_distance(speed: float, brake: float) -> float:
	return speed * speed / (2.0 * brake)

# Stops once the braking cap can no longer bind, so the caller's min() is unchanged.
static func _route_length_until(unit: Dictionary, two_brake: float, cap_squared: float, step_cap: float) -> float:
	var position: Array = unit.position
	var x: float = position[0]
	var y: float = position[1]
	var total: float = 0.0
	var route: Array = unit.route
	for waypoint: Array in route:
		var wx: float = waypoint[0]
		var wy: float = waypoint[1]
		var dx: float = wx - x
		var dy: float = wy - y
		total += sqrt(dx * dx + dy * dy)
		if two_brake * total >= cap_squared and total >= step_cap: return total
		x = wx
		y = wy
	return total
