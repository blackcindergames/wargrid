extends RefCounted

const Definitions = preload("res://scripts/simulation/economy_definitions.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")

const SCATTER_VS_INFANTRY: float = Shared.SCATTER_VS_INFANTRY
const INFANTRY_BLAST: float = Shared.INFANTRY_BLAST

static func profile(kind: String) -> Dictionary:
	return Registry.profile_view(kind)

static func weapon(kind: String) -> Dictionary:
	return Shared.WEAPONS.get(kind, {})

static func weapon_names() -> Array:
	return Shared.WEAPONS.keys()

static func move_radius(kind: String) -> float:
	return minf(0.70, Registry.kind(kind).get("move_radius", 0.0))

static func terrain_radius(kind: String) -> float:
	var margin := move_radius(kind) + 0.12
	return margin if Registry.kind(kind)["class"] == "infantry" else maxf(0.60, margin)

static func radius(kind: String) -> float:
	if Registry.radius_cache.has(kind): return Registry.radius_cache[kind]
	var row: Dictionary = Registry.kind(kind)
	var found: float
	if row.has("radius"):
		found = row.radius
	else:
		var footprint: Vector2i = Definitions.building(kind).footprint
		found = 0.5 * sqrt(float(footprint.x * footprint.x + footprint.y * footprint.y))
	Registry.radius_cache[kind] = found
	return found

static func vision(kind: String) -> float:
	return Registry.kind(kind).get("vision", 0.0)

# Zero Hour max(ShroudClearingRange, VisionRange) / 25 per kind (INIZH.big object INIs), never below the acquire range.
static func sight(kind: String) -> float:
	return maxf(float(Registry.kind(kind).get("sight", 0.0)), vision(kind))

static func armor_percent(armor: String, damage_type: String) -> int:
	return Shared.ARMOR.get(armor, {}).get(damage_type, 0)

static func initial_combat(kind: String) -> Variant:
	var weapon_kind: String = profile(kind).get("weapon", "")
	if weapon_kind.is_empty(): return null
	var combat: Dictionary = {"mode": "guard", "target_id": null, "goal": null, "next_fire_tick": 0, "shots_left": weapon(weapon_kind).clip_size, "repath_tick": 0, "retarget": false, "until": 0}
	if Registry.kind(kind).has("weapon_tiers"): combat.merge({"tier": 0, "crate": null, "failed": [], "idle_since": 0, "fetch_until": 0})
	if Registry.kind(kind).has("point_defence"): combat.merge({"laser_ready_tick": 0, "laser_scan_tick": 0, "laser_target": null})
	if weapon(weapon_kind).has("ramp"): combat.merge({"ramp_level": 0, "ramp_shots": 0, "ramp_target": null, "ramp_until": 0})
	return combat
