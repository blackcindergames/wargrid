extends RefCounted

const Shapes = preload("res://scripts/presentation/shapes.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")
const SoundCues = preload("res://scripts/presentation/sound_cues.gd")
const MAX_PENDING := 8
const MAX_EFFECTS := 256
const FADE_TICKS := 60
const MUZZLE_TICKS := 4
const HIT_TICKS := 6
const TURRET_RATE := 0.15
# An instant weapon's streak; shells and rockets are drawn from the simulation's projectiles instead.
const DASH_TICKS := 6
# The laser line shows for 100 ms from the tick the rocket vanishes, over the flash (P15 laser round, option D; no lead-in now the kill is seen in flight).
const LINE_TICKS := 3
const FLASH_TICKS := 4
const BEAM_TICKS := FLASH_TICKS
const SALVAGE_TICKS := 24
const BLAST_TICKS := 8

var dropped: int = 0
var _pending: Array[Dictionary] = []
var _effects: Array[Dictionary] = []
var _angles: Dictionary = {}
var _anchors: Dictionary = {}
var _previous: Dictionary = {}
var _weapons: Dictionary = {}
var _previous_weapons: Dictionary = {}
var _view: Dictionary = {}
var _last_collected: int = -1

func collect_step(tick: int, events: Array[Dictionary], _results: Array[Dictionary]) -> void:
	if tick <= _last_collected: return
	_last_collected = tick
	_pending.append({"tick": tick, "events": events.duplicate(true)})
	if _pending.size() > MAX_PENDING:
		_pending.pop_front()
		dropped += 1

func update(objects: Array[Dictionary], view: Dictionary = {}) -> void:
	_view = view
	_previous = _anchors
	_anchors = {}
	_previous_weapons = _weapons
	_weapons = {}
	# A ghost stands where the real building may no longer be, so no effect anchors on it.
	for object: Dictionary in objects:
		if not object.get("ghost", false): _anchors[object.id] = object.anchor
		_weapons[object.id] = SoundCues.weapon_id(object.get("kind", ""), object.get("tier", 0))
	_age()
	for step: Dictionary in _pending:
		_consume(step)
	_pending.clear()
	if _effects.size() > MAX_EFFECTS: _effects = _effects.slice(-MAX_EFFECTS)
	_aim(objects)
	_face_beams(objects)

func effects() -> Array[Dictionary]:
	return _effects

func turret_angles() -> Dictionary:
	return _angles

func reset() -> void:
	_pending.clear()
	_effects.clear()
	_angles.clear()
	_anchors = {}
	_previous = {}
	_weapons = {}
	_previous_weapons = {}
	_view = {}
	_last_collected = -1
	dropped = 0

func _age() -> void:
	var live: Array[Dictionary] = []
	for effect: Dictionary in _effects:
		effect.age += 1
		# The tier-up chevron rides with the unit that took the crate.
		if effect.type == &"salvage": effect.anchor = _anchors.get(effect.id, effect.anchor)
		if effect.age < _life(effect.type): live.append(effect)
	_effects = live

func _life(type: StringName) -> int:
	match type:
		&"fade": return FADE_TICKS
		&"muzzle": return MUZZLE_TICKS
		&"dash": return DASH_TICKS
		&"beam": return BEAM_TICKS
		&"salvage": return SALVAGE_TICKS
		&"blast": return BLAST_TICKS
	return HIT_TICKS

func _consume(step: Dictionary) -> void:
	var seen := {}
	var died := {}
	for event: Dictionary in step.events:
		if event.type == "death": died[event.object_id] = true
	for event: Dictionary in step.events:
		if event.type == "shot": _add_shot(seen, died, event)
		elif event.type == "impact": _add_impact(seen, died, event)
		elif event.type == "death":
			_add_once(seen, died, &"fade", event.object_id, 2)
		elif event.type == "intercept":
			_add_beam(seen, died, event)
		elif event.type == "salvage":
			_add_salvage(died, event)

# The last view's anchor only for an object that died in the step; one that left the view went into fog (P22).
func _anchor(id: int, died: Dictionary) -> Variant:
	return _anchors.get(id, _previous.get(id) if died.has(id) else null)

func _add_once(seen: Dictionary, died: Dictionary, type: StringName, id: int, slot: int) -> void:
	var key: int = id * 4 + slot
	var anchor: Variant = _anchor(id, died)
	if seen.has(key) or anchor == null: return
	seen[key] = true
	_effects.append({"type": type, "anchor": anchor, "age": 0, "id": id})

# A travelling shot's hit flash waits for its impact.
func _add_shot(seen: Dictionary, died: Dictionary, event: Dictionary) -> void:
	var weapon: String = _weapon_of(event.attacker_id)
	if _is_blast(weapon):
		_add_once(seen, died, &"blast", event.attacker_id, 0)
		return
	_add_once(seen, died, &"muzzle", event.attacker_id, 0)
	if SoundCues.travels(weapon, event): return
	_add_once(seen, died, &"hit", event.target_id, 1)
	_add_dash(seen, died, event)

# A burst that hurt nobody marks the ground where it went off.
func _add_impact(seen: Dictionary, died: Dictionary, event: Dictionary) -> void:
	var point := Vector2(event.point[0], event.point[1])
	for hit: Dictionary in event.victims: _add_once(seen, died, &"hit", hit.id, 1)
	if event.victims.is_empty() and lit(_view, point): _effects.append({"type": &"burst", "anchor": point, "age": 0, "id": event.target_id})

func _add_dash(seen: Dictionary, died: Dictionary, event: Dictionary) -> void:
	var key: int = event.attacker_id * 4 + 3
	var from: Variant = _anchor(event.attacker_id, died)
	var to: Variant = _anchor(event.target_id, died)
	if seen.has(key) or from == null or to == null: return
	seen[key] = true
	_effects.append({"type": &"dash", "anchor": from, "to": to, "age": 0, "id": event.attacker_id})

func _weapon_of(id: int) -> String:
	return _weapons.get(id, _previous_weapons.get(id, ""))

# A view without a fog mask sees everything; a point off the map is never lit.
static func lit(view: Dictionary, point: Vector2) -> bool:
	var fog: Variant = view.get("fog")
	if not fog is PackedByteArray or fog.is_empty(): return true
	var size: Array = view.map.size
	var cell := Vector2i(floori(point.x), floori(point.y))
	if cell.x < 0 or cell.y < 0 or cell.x >= size[0] or cell.y >= size[1]: return false
	return fog[cell.y * int(size[0]) + cell.x] != 0

static func _is_blast(weapon: String) -> bool:
	return Shared.WEAPONS.get(weapon, {}).get("suicide", false)

func _add_beam(seen: Dictionary, died: Dictionary, event: Dictionary) -> void:
	var key: int = -1 - event.defender_id
	var from: Variant = _anchor(event.defender_id, died)
	if seen.has(key) or from == null: return
	seen[key] = true
	_effects.append({"type": &"beam", "anchor": from, "to": Vector2(event.at[0], event.at[1]), "age": 0, "id": event.defender_id})

# The line leaves the barrel as drawn this refresh, so it follows a turning turret; objects are walked only while a beam lives.
func _face_beams(objects: Array[Dictionary]) -> void:
	var beams: Dictionary = {}
	for effect: Dictionary in _effects:
		if effect.type == &"beam": beams[effect.id] = effect
	if beams.is_empty(): return
	for object: Dictionary in objects:
		var beam: Variant = beams.get(object.id)
		if beam == null or object.get("ghost", false): continue
		beam.anchor = object.anchor
		beam.role = object.role
		beam.hull = object.heading
		beam.turret = _angles.get(object.id, object.heading)

func _add_salvage(died: Dictionary, event: Dictionary) -> void:
	var at: Variant = _anchor(event.unit_id, died)
	if at != null: _effects.append({"type": &"salvage", "anchor": at, "age": 0, "id": event.unit_id, "tier_up": event.credits == 0})

func _aim(objects: Array[Dictionary]) -> void:
	for id: int in _angles.keys():
		if not _anchors.has(id): _angles.erase(id)
	for object: Dictionary in objects:
		var id: int = object.id
		if object.target_id < 0 and not _angles.has(id): continue
		if not Shapes.has_turret(object.role): continue
		var current: float = _angles.get(id, object.heading)
		var goal: float = object.heading
		if object.target_id >= 0:
			var target: Variant = _anchors.get(object.target_id)
			if target == null: continue
			goal = (target - object.anchor).angle()
		var step: float = clampf(wrapf(goal - current, -PI, PI), -TURRET_RATE, TURRET_RATE)
		if object.target_id < 0 and is_equal_approx(wrapf(goal - current, -PI, PI), step): _angles.erase(id)
		else: _angles[id] = wrapf(current + step, -PI, PI)
