extends RefCounted

const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Economy = preload("res://scripts/simulation/economy_definitions.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Shapes = preload("res://scripts/presentation/shapes.gd")
const Bake = preload("res://scripts/presentation/shape_bake.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Director = preload("res://scripts/presentation/visual_director.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")
const Shared = preload("res://scripts/simulation/definitions/shared.gd")

const LAYER_GROUND := 1
const LAYER_AIR := 2
const DEPTH_SCALE := 1024.0
const ID_BITS := 20
const DEPTH_BITS := 22
const INDEX_BITS := 16
const BODY_CACHE_CAP := 4096
const AIR_LIFT := 30.0
const SHADOW_RADIUS := 8.0
const GROUND_SHADOW_RADIUS := 6.0
const RING_RADIUS := Vector2(11.0, 5.5)
const RING_WIDTH := Vector2(2.0, 1.0)
const RING_SEGMENTS := 8
const RING_FILL_ALPHA := 0.25
const RING_LINE_ALPHA := 0.9
const DASH_COLOR := Color("fff2b0")
# Weapon families differ by shape and timing, not hue (user, 2026-11-15); the dark edge keeps light effects readable on sand.
const EDGE_COLOR := Color("2b2620")
const BEAM_CORE := Color("ffffff")
# The laser alone is cyan, flash ice white (P15 laser round, user, 2026-12-01).
const LASER_CORE := Color("65f2ff")
const LASER_UNDERLAY := Color("20d9f0", 0.28)
const LASER_CORE_HALF_WIDTH := 1.25
const LASER_UNDER_HALF_WIDTH := 2.5
const LASER_DASH := 10.0
const LASER_GAP := 2.5
const FLASH_CENTRE := Color("ffffff")
const FLASH_RIM := Color("cffaff")
const FLASH_SATELLITES: Array[Vector2] = [Vector2(-1.0, -0.8), Vector2(1.0, -0.7), Vector2(-0.9, 0.8), Vector2(1.0, 0.6)]
const ROCKET_FLAME := Color("ffb347")
const ROCKET_TAIL := 20.0
const DASH_HALF_LENGTH := 6.0
const DASH_HALF_WIDTH := 1.0
const TRACER_HALF_LENGTH := 8.0
const TRACER_HALF_WIDTH := 1.25
const TRACER_COLOR := Color("fffbe6")
# Between the muzzle flash (16 px) and the hit flash (8 px) over the ground.
const SHOT_LIFT := 12.0
const DASH_FROM_LIFT := 16.0
const DASH_TO_LIFT := 8.0
const PIVOT_PICK_MARGIN := 3.0
const MUZZLE_LIFT := 16.0
const MUZZLE_COLOR := Color("ffe680")
const HIT_COLOR := Color("ff8a3c")
const FADE_COLOR := Color("1c1a18")
const INFANTRY_ROLES := [&"infantry", &"rocket_infantry", &"sapper", &"laborer"]
# The crate's pickup ring (P15 salvage round): white dashes on a dark under-stroke at the real reach; spent dashes dim.
const CRATE_DASHES: int = 16
const CRATE_DASH_SHARE: float = 0.58
const CRATE_SPENT_ALPHA: float = 0.18
const MARK_UNDER := Color("0b1016")
# The P15 Sapper round page's glow: rgba(255,244,214,0.7) fading to clear over 6 px.
const CORE_GLOW := Color("fff4d6", 0.7)
const CORE_GLOW_RADIUS: float = 6.0
const CORE_GLOW_SEGMENTS: int = 8
const CORE_GLOW_SPOT := Shapes.SAPPER_CORE + Vector3(0.02, 0, 0.4)
const SALVAGE_FLASH_TICKS: int = 8
const SALVAGE_LIFT: float = 26.0
const SALVAGE_RISE: float = 10.0

var points := PackedVector2Array()
var colors := PackedColorArray()
var triangle_count: int = 0
# Neon mode: a brighter set of owner hues.
var bright_owners: bool = false
# Ghosts and piles on grey cells are drawn at this brightness (P22); a change needs a Palette.colour_version bump.
var fog_brightness: float = 0.55

static var _top_lifts: Dictionary = {}
static var _hull_reaches: Dictionary = {}
static var _pick_extents: Dictionary = {}
static var _kind_info: Dictionary = {}
static var _kind_air: Dictionary = {}
static var _bodies: Dictionary = {}
static var _body_count: int = 0
static var _quads: Dictionary = {}
static var _quad_colors: Dictionary = {}
static var _ring_mesh := PackedVector2Array()
static var _ring_colors: Dictionary = {}
static var _ring_version: int = 0

# [role, layer, body draws its salvage tier] per unit kind; test kinds replace Registry.air_kinds, which drops the cache.
static func kind_info(kind: String) -> Array:
	if not is_same(Registry.air_kinds, _kind_air):
		_kind_info.clear()
		_kind_air = Registry.air_kinds
	if not _kind_info.has(kind):
		var role: StringName = Shapes.role(kind)
		_kind_info[kind] = [role, LAYER_AIR if Registry.air_kinds.has(kind) else LAYER_GROUND, Shapes.TIERED_ROLES.has(role)]
	return _kind_info[kind]

# Roof height in px of a building kind's baked shape, for things drawn above it.
static func top_lift(kind: String) -> float:
	var role: StringName = Shapes.role(kind)
	if not _top_lifts.has(role):
		var top: float = 0.0
		for part in Shapes.parts(role, 0).size(): top = maxf(top, Array(Bake.mesh(role, part, 0, 0).lifts).max())
		_top_lifts[role] = top
	return _top_lifts[role]

# Farthest ground point in cells of the parts that turn with the hull, over every heading (the shape audit's measure, detail 0).
static func hull_reach(role: StringName) -> float:
	if not _hull_reaches.has(role):
		var far: float = 0.0
		var specs: Array[Dictionary] = Shapes.parts(role, 0)
		for part in specs.size():
			if specs[part].angle == &"turret": continue
			for bucket in Shapes.HEADING_BUCKETS:
				var mesh: Dictionary = Bake.mesh(role, part, bucket, 0)
				var lifts: PackedFloat32Array = mesh.lifts
				var mesh_points: PackedVector2Array = mesh.points
				for i in mesh_points.size(): far = maxf(far, Iso.plane_to_world(mesh_points[i] + Vector2(0, lifts[i])).length())
		_hull_reaches[role] = far
	return _hull_reaches[role]

# Half size in px of a vehicle's grid-fixed 2:1 shadow as far as its hull reaches (p37-shadow-looks, user, 2026-12-08); zero for others.
static func hull_shadow(role: StringName, layer: int) -> Vector2:
	if layer == LAYER_AIR or INFANTRY_ROLES.has(role): return Vector2.ZERO
	return Vector2(32.0, 16.0) * sqrt(2.0) * hull_reach(role)

# Screen box around the anchor that covers the baked body at every heading (detail 1), so a click on any drawn pixel picks the unit.
static func pick_extent(kind: String) -> Rect2:
	var role: StringName = kind_info(kind)[0]
	if not _pick_extents.has(role):
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		for part in Shapes.parts(role, 1).size():
			for bucket in Shapes.HEADING_BUCKETS:
				for point: Vector2 in Bake.mesh(role, part, bucket, 1).points:
					lo = lo.min(point)
					hi = hi.max(point)
		var extent := Rect2(lo, hi - lo)
		# shortcut: a margin instead of sweeping every hull-by-turret pose (4096 bakes); measured overshoot is under 2 px.
		if Shapes.parts(role, 1).any(func(part: Dictionary) -> bool: return part.pivot != Vector2.ZERO): extent = extent.grow(PIVOT_PICK_MARGIN)
		_pick_extents[role] = extent
	var extent: Rect2 = _pick_extents[role]
	return Rect2(extent.position + Vector2(0, -AIR_LIFT), extent.size) if kind_info(kind)[1] == LAYER_AIR else extent

static func objects(state: Dictionary) -> Array[Dictionary]:
	var rows: ViewRows = ViewRows.from_units(state.get("entities", []))
	var found: Array[Dictionary] = []
	for i in rows.size():
		if (rows.flags[i] & ViewRows.CONTAINED) != 0: continue
		var item := {}
		write_unit_item(item, rows, i)
		found.append(item)
	found.append_array(structure_items(state))
	return found

# Rewrites every per-tick field; the kind-derived ones only when the kind changed, so one item can live across ticks.
static func write_unit_item(item: Dictionary, rows: ViewRows, i: int) -> void:
	var kind: String = rows.kinds[rows.kind[i]]
	if item.get("kind") != kind:
		var info: Array = kind_info(kind)
		item.kind = kind
		item.role = info[0]
		item.layer = info[1]
		item.hull_shadow = hull_shadow(info[0], info[1])
		item.shadow = 0.0 if item.hull_shadow != Vector2.ZERO else SHADOW_RADIUS if info[1] == LAYER_AIR else GROUND_SHADOW_RADIUS
		item.footprint = Vector2i.ONE
		item.rise = 1.0
		item.boxes = 0
		item.variant = 0
		item.tiered = info[2]
	item.id = rows.id[i]
	item.owner = rows.owner[i]
	item.anchor = Vector2(rows.x[i], rows.y[i])
	item.heading = atan2(rows.heading_y[i], rows.heading_x[i])
	item.target_id = rows.target[i]
	item.hp = rows.hp[i]
	item.max_hp = rows.max_hp[i]
	item.horde = (rows.flags[i] & ViewRows.HORDE) != 0
	item.tier = rows.tier[i]
	if item.tiered: item.variant = item.tier

static func structure_items(state: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for building: Dictionary in state.get("buildings", []):
		var definition: Dictionary = Economy.building(building.kind)
		if definition.is_empty(): continue
		var size: Vector2i = definition.footprint
		var rise: float = 1.0 if building.completed else float(building.work) / (definition.ticks * 1000)
		found.append(_item(building, building.kind, Shapes.role(building.kind), LAYER_GROUND, Vector2(building.origin[0], building.origin[1]) + Vector2(size) / 2.0, size, 0.0, rise, -1))
		found[-1].variant = damage_stage(found[-1].hp, found[-1].max_hp)
		found[-1].ghost = building.get("ghost", false)
		found[-1].dim = found[-1].ghost
		var battery: Variant = building.get("combat")
		if battery != null and battery.target_id != null: found[-1].target_id = battery.target_id
	for source: Dictionary in state.get("sources", []):
		var size: Vector2i = Registry.source_footprint(source)
		var item := _item(source, "", &"supply_source", LAYER_GROUND, Vector2(source.origin[0], source.origin[1]) + Vector2(size) / 2.0, size, 0.0, 1.0, -1)
		item.boxes = source.get("boxes", 0)
		item.variant = Shapes.source_variant(item.boxes, size)
		item.dim = pile_in_fog(state, source)
		found.append(item)
	return found

# Shown only to a player whose faction salvages (world_view.gd); `ring` is the crate's life left, 0 to 1.
static func crate_items(crates: Array, tick: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for crate: Dictionary in crates:
		var item := _item({"id": 0, "owner": Palette.CRATE_OWNER}, "", &"salvage_heap", LAYER_GROUND, Vector2(crate.cell[0] + 0.5, crate.cell[1] + 0.5), Vector2i.ONE, 0.0, 1.0, -1)
		item.ring = clampf(float(crate.until - tick) / Shared.SALVAGE_CRATE.max_ticks, 0.0, 1.0)
		item.claimed_by = crate.get("claimed_by", -1)
		found.append(item)
	return found

static func pile_in_fog(state: Dictionary, source: Dictionary) -> bool:
	var fog: PackedByteArray = mask_of(state)
	if fog.is_empty(): return false
	var size: Vector2i = Registry.source_footprint(source)
	var width: int = int(state.map.size[0])
	# Any lit footprint cell, as for buildings and the simulation's frozen amount.
	for y in range(source.origin[1], source.origin[1] + size.y):
		for x in range(source.origin[0], source.origin[0] + size.x):
			if fog[y * width + x] != 0: return false
	return true

# A view's fog is a byte per cell; a snapshot's `fog` key is the per-team record, not a mask.
static func mask_of(state: Dictionary) -> PackedByteArray:
	var fog: Variant = state.get("fog")
	return fog if fog is PackedByteArray else PackedByteArray()

static func _item(row: Dictionary, kind: String, role: StringName, layer: int, anchor: Vector2, footprint: Vector2i, heading: float, rise: float, target_id: int) -> Dictionary:
	return {"id": row.id, "kind": kind, "owner": row.get("owner", 0), "role": role, "layer": layer, "anchor": anchor, "footprint": footprint, "heading": heading, "target_id": target_id, "hp": row.get("hp", 0), "max_hp": row.get("max_hp", 0), "rise": rise, "boxes": 0, "variant": 0, "tier": 0, "shadow": 0.0, "hull_shadow": Vector2.ZERO, "horde": false, "ghost": false, "dim": false}

# Integer percent maths: exactly 70 % and 35 % count as the worse stage.
static func damage_stage(hp: int, max_hp: int) -> int:
	if max_hp <= 0 or hp * 100 > max_hp * 70: return 0
	return 2 if hp * 100 <= max_hp * 35 else 1

static func sort_key(layer: int, anchor: Vector2, id: int) -> int:
	assert(id < (1 << ID_BITS))
	var depth: int = int(floor((anchor.x + anchor.y) * DEPTH_SCALE))
	return (layer << (ID_BITS + DEPTH_BITS)) | (depth << ID_BITS) | id

# Row indices in draw order; equal depths keep id order because rows are in id order.
static func depth_order(rows: ViewRows) -> PackedInt32Array:
	assert(rows.size() < (1 << INDEX_BITS))
	var keys := PackedInt64Array()
	for i in rows.size():
		if (rows.flags[i] & ViewRows.CONTAINED) == 0: keys.append((sort_key(LAYER_GROUND, Vector2(rows.x[i], rows.y[i]), rows.id[i]) << INDEX_BITS) | i)
	keys.sort()
	var order := PackedInt32Array()
	order.resize(keys.size())
	for i in keys.size(): order[i] = keys[i] & ((1 << INDEX_BITS) - 1)
	return order

func build(items: Array[Dictionary], turret_angles: Dictionary, detail: int, shadows: bool, effects: Array[Dictionary] = [], shots: Array = [], shot_alpha: float = 1.0) -> void:
	points.clear()
	colors.clear()
	assert(items.size() < (1 << INDEX_BITS))
	var keys := PackedInt64Array()
	keys.resize(items.size())
	for i in items.size():
		var item: Dictionary = items[i]
		keys[i] = (sort_key(item.layer, item.anchor, item.id) << INDEX_BITS) | i
	keys.sort()
	var mask: int = (1 << INDEX_BITS) - 1
	var shadow_colors: PackedColorArray = _quad_colors_for(Palette.SHADOW)
	# Hull shadows show at every quality (user, 2026-12-08); the flag gates only the small ones.
	for key in keys:
		var item: Dictionary = items[key & mask]
		if item.hull_shadow != Vector2.ZERO: _append_rhombus(Iso.world_to_plane(item.anchor), item.hull_shadow, shadow_colors)
		elif shadows and item.shadow > 0.0: _append_quad(Iso.world_to_plane(item.anchor), item.shadow, shadow_colors)
	for key in keys:
		var item: Dictionary = items[key & mask]
		if item.horde: _append_ring(Iso.world_to_plane(item.anchor), item.owner)
		if item.has("ring"): _append_crate_ring(Iso.world_to_plane(item.anchor), item.ring, item.claimed_by)
	for key in keys:
		_append_body(items[key & mask], detail, turret_angles)
	_append_shots(shots, shot_alpha)
	for effect in effects: _append_effect(effect)
	@warning_ignore("integer_division")
	triangle_count = points.size() / 3

func submit(item: RID) -> void:
	if points.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(item, PackedInt32Array(), points, colors)

func _append_body(item: Dictionary, detail: int, turret_angles: Dictionary) -> void:
	var move := Transform2D(0.0, Iso.world_to_plane(item.anchor) + Vector2(0, -AIR_LIFT if item.layer == LAYER_AIR else 0.0))
	var bucket: int = Bake.bucket(item.heading)
	var variant: int = item.variant
	var turret_bucket: int = Bake.bucket(turret_angles[item.id]) if turret_angles.has(item.id) and Shapes.has_turret(item.role) else bucket
	var body: Dictionary = _body(item.role, detail, variant, bucket, turret_bucket)
	var mesh_points: PackedVector2Array = body.points
	var rise: float = item.rise
	if rise < 1.0:
		var lifts: PackedFloat32Array = body.lifts
		var lowered := PackedVector2Array(mesh_points)
		for i in lowered.size(): lowered[i].y += lifts[i] * (1.0 - rise)
		mesh_points = lowered
	points.append_array(move * mesh_points)
	colors.append_array(_mesh_colors(body, item.owner, item.get("dim", false)))
	if item.role == &"sapper": _append_core_glow(move.origin, bucket * TAU / Shapes.HEADING_BUCKETS)

# The round's steady light: a soft cream disc on the core's front face, fading as the core turns away from the camera.
func _append_core_glow(anchor: Vector2, angle: float) -> void:
	var facing: float = cos(angle - PI / 4.0)
	if facing <= 0.0: return
	var spot: Vector2 = Vector2(CORE_GLOW_SPOT.x, CORE_GLOW_SPOT.y).rotated(angle)
	var centre: Vector2 = anchor + Iso.world_to_plane(spot) - Vector2(0, CORE_GLOW_SPOT.z * Bake.Z_SCALE)
	var inner := Color(CORE_GLOW, CORE_GLOW.a * facing)
	var outer := Color(CORE_GLOW, 0.0)
	for i in CORE_GLOW_SEGMENTS:
		var a := Vector2.from_angle(TAU * i / CORE_GLOW_SEGMENTS) * CORE_GLOW_RADIUS
		var b := Vector2.from_angle(TAU * (i + 1) / CORE_GLOW_SEGMENTS) * CORE_GLOW_RADIUS
		points.append_array(PackedVector2Array([centre, centre + a, centre + b]))
		colors.append_array(PackedColorArray([inner, outer, outer]))

# All parts of one object at one heading, concatenated in draw order.
static func _body(role: StringName, detail: int, variant: int, bucket: int, turret_bucket: int) -> Dictionary:
	var by_role: Dictionary = _bodies.get_or_add(role, {})
	var key: int = variant | (detail << 12) | (bucket << 14) | (turret_bucket << 20)
	if not by_role.has(key):
		if _body_count >= BODY_CACHE_CAP:
			_bodies.clear()
			_body_count = 0
			by_role = _bodies.get_or_add(role, {})
		var merged := {"points": PackedVector2Array(), "lifts": PackedFloat32Array(), "slots": PackedByteArray()}
		var specs: Array[Dictionary] = Shapes.parts(role, detail, variant)
		for part in specs.size():
			var mesh: Dictionary = Bake.mesh(role, part, turret_bucket if specs[part].angle == &"turret" else bucket, detail, variant, bucket)
			merged.points.append_array(mesh.points)
			merged.lifts.append_array(mesh.lifts)
			merged.slots.append_array(mesh.slots)
		by_role[key] = merged
		_body_count += 1
	return by_role[key]

# Cached on the merged body itself, so a dropped body drops its colours with it.
func _mesh_colors(mesh: Dictionary, owner: int, dim: bool = false) -> PackedColorArray:
	if mesh.get("colour_version") != Palette.colour_version:
		mesh.erase("colors")
		mesh.colour_version = Palette.colour_version
	var by_owner: Dictionary = mesh.get_or_add("colors", {})
	var key: int = owner + (1000 if bright_owners else 0) + (2000 if dim else 0)
	if not by_owner.has(key):
		var palette: PackedColorArray = Palette.owner_colors(owner, bright_owners)
		if dim:
			for i in palette.size(): palette[i] = palette[i].darkened(1.0 - fog_brightness)
		var slots: PackedByteArray = mesh.slots
		var built := PackedColorArray()
		built.resize(slots.size())
		for i in slots.size(): built[i] = palette[slots[i]]
		by_owner[key] = built
	return by_owner[key]

func _append_effect(effect: Dictionary) -> void:
	var at: Vector2 = Iso.world_to_plane(effect.anchor)
	var age: float = effect.age
	match effect.type:
		&"muzzle": _append_quad(at + Vector2(0, -MUZZLE_LIFT), maxf(6.0 - age, 2.0), _quad_colors_for(MUZZLE_COLOR))
		&"hit": _append_quad(at + Vector2(0, -8), 3.0 + age, _quad_colors_for(Color(HIT_COLOR, 1.0 - age / 6.0)))
		&"blast":
			_append_quad(at + Vector2(0, -6), 10.0 + 3.0 * age, _quad_colors_for(Color(HIT_COLOR, 1.0 - age / Director.BLAST_TICKS)))
			_append_quad(at + Vector2(0, -6), maxf(12.0 - 2.0 * age, 2.0), _quad_colors_for(MUZZLE_COLOR))
		&"fade": _append_quad(at, 9.0, _quad_colors_for(Color(FADE_COLOR, 0.6 * (1.0 - age / Director.FADE_TICKS))))
		&"beam": _append_beam(_laser_origin(at, effect), Iso.world_to_plane(effect.to) + Vector2(0, -SHOT_LIFT), effect.age)
		&"salvage": _append_salvage(at, age, effect.tier_up)
		&"dash": _append_dash(at + Vector2(0, -DASH_FROM_LIFT), Iso.world_to_plane(effect.to) + Vector2(0, -DASH_TO_LIFT), _flown(age))
		&"burst": _append_burst(at, age)

static func _flown(age: float) -> float:
	return (age + 1.0) / (Director.DASH_TICKS + 1)

# An instant weapon's short bright streak with a dark edge on its way from the attacker to the target.
func _append_dash(from: Vector2, to: Vector2, along: float) -> void:
	var centre: Vector2 = from.lerp(to, along)
	var direction: Vector2 = (to - from).normalized()
	_append_box(centre, direction, DASH_HALF_LENGTH + 1.0, DASH_HALF_WIDTH + 1.0, EDGE_COLOR)
	_append_box(centre, direction, DASH_HALF_LENGTH, DASH_HALF_WIDTH, DASH_COLOR)

# [from, to, launch point, missile] per shell or rocket in screen space, drawn between its last two ticks like a moving unit.
func _append_shots(shots: Array, alpha: float) -> void:
	var lift := Vector2(0, -SHOT_LIFT)
	for shot: Array in shots:
		var from: Vector2 = shot[0]
		var to: Vector2 = shot[1]
		var direction: Vector2 = (to - from).normalized()
		var head: Vector2 = from.lerp(to, alpha) + lift
		if shot[3]: _append_rocket(shot[2] + lift, head, direction)
		else: _append_tracer(head, direction)

# Whiter, wider and longer than an instant streak, so a shell reads at the farthest zoom.
func _append_tracer(head: Vector2, direction: Vector2) -> void:
	var centre: Vector2 = head - direction * TRACER_HALF_LENGTH
	_append_box(centre, direction, TRACER_HALF_LENGTH + 1.0, TRACER_HALF_WIDTH + 1.0, EDGE_COLOR)
	_append_box(centre, direction, TRACER_HALF_LENGTH, TRACER_HALF_WIDTH, TRACER_COLOR)

# Dust kicked up where a shell or rocket burst on empty ground, under a small flash.
func _append_burst(at: Vector2, age: float) -> void:
	var fade: float = 1.0 - age / Director.HIT_TICKS
	_append_quad(at, 4.0 + age, _quad_colors_for(Color(EDGE_COLOR, 0.55 * fade)))
	_append_quad(at + Vector2(0, -2), maxf(4.0 - age, 1.5), _quad_colors_for(Color(HIT_COLOR, fade)))

func _append_rocket(from: Vector2, head: Vector2, direction: Vector2) -> void:
	var back: Vector2 = head - direction * minf(ROCKET_TAIL, from.distance_to(head))
	var wide: Vector2 = direction.orthogonal() * 1.5
	var thin: Vector2 = direction.orthogonal() * 0.5
	var smoke := Color(EDGE_COLOR, 0.9)
	var gone := Color(EDGE_COLOR, 0.0)
	points.append_array(PackedVector2Array([head - wide, head + wide, back + thin, head - wide, back + thin, back - thin]))
	colors.append_array(PackedColorArray([smoke, smoke, gone, smoke, gone, gone]))
	_append_box(head - direction * 3.0, direction, 3.0, 1.5, ROCKET_FLAME)
	_append_quad(head, 3.0, _quad_colors_for(EDGE_COLOR))
	_append_quad(head, 2.0, _quad_colors_for(BEAM_CORE))

func _append_box(centre: Vector2, direction: Vector2, half_length: float, half_width: float, color: Color) -> void:
	var half: Vector2 = direction * half_length
	var side: Vector2 = direction.orthogonal() * half_width
	points.append_array(PackedVector2Array([centre - half - side, centre + half - side, centre + half + side, centre - half - side, centre + half + side, centre - half + side]))
	colors.append_array(_quad_colors_for(color))

func _append_beam(from: Vector2, cut: Vector2, age: int) -> void:
	if age < Director.LINE_TICKS: _append_laser_line(from, cut)
	_append_laser_flash(cut, age)

# The muzzle as the baked shape draws it at this facing (owner's match, user, 2026-12-01); 16 px over the anchor while no facing is known.
func _laser_origin(at: Vector2, effect: Dictionary) -> Vector2:
	var muzzle: Array = _muzzle(effect.role) if effect.has("role") else []
	if muzzle.is_empty(): return at + Vector2(0, -DASH_FROM_LIFT)
	var hull: float = Bake.bucket(effect.hull) * TAU / Shapes.HEADING_BUCKETS
	var turret: float = Bake.bucket(effect.turret) * TAU / Shapes.HEADING_BUCKETS
	return at + Iso.world_to_plane(muzzle[0].rotated(hull) + muzzle[1].rotated(turret)) - Vector2(0, muzzle[2] * Bake.Z_SCALE)

# [turret pivot, front face of the turret's foremost box, its mid height]; empty for a role without a turret.
static func _muzzle(role: StringName) -> Array:
	var found: Array = []
	for part: Dictionary in Shapes.parts(role, 1):
		if part.angle != &"turret": continue
		var front: Dictionary = part.prims.reduce(func(best: Dictionary, prim: Dictionary) -> Dictionary: return prim if prim.offset.x + prim.size.x / 2.0 > best.offset.x + best.size.x / 2.0 else best)
		found = [part.pivot, Vector2(front.offset.x + front.size.x / 2.0, front.offset.y), front.offset.z + front.size.z / 2.0]
	return found

# Flat dashes from the laser, the last one clipped at the end; the underlay sits under each dash only, so the gaps stay open.
func _append_laser_line(from: Vector2, to: Vector2) -> void:
	var direction: Vector2 = (to - from).normalized()
	var length: float = from.distance_to(to)
	var start: float = 0.0
	while start < length:
		var end: float = minf(length, start + LASER_DASH)
		var centre: Vector2 = from + direction * (start + end) / 2.0
		_append_box(centre, direction, (end - start) / 2.0 + 0.25, LASER_UNDER_HALF_WIDTH, LASER_UNDERLAY)
		_append_box(centre, direction, (end - start) / 2.0, LASER_CORE_HALF_WIDTH, LASER_CORE)
		start += LASER_DASH + LASER_GAP

func _append_laser_flash(at: Vector2, age: int) -> void:
	var alpha: float = 1.0 - float(age) / Director.FLASH_TICKS
	_append_quad(at, 8.0, _quad_colors_for(Color(FLASH_RIM, LASER_UNDERLAY.a * alpha)))
	_append_quad(at, 5.5, _quad_colors_for(Color(FLASH_RIM, alpha)))
	_append_quad(at, 3.5, _quad_colors_for(Color(FLASH_CENTRE, alpha)))
	for direction: Vector2 in FLASH_SATELLITES: _append_quad(at + direction.normalized() * (7.0 + 3.0 * age), 1.5, _quad_colors_for(Color(FLASH_RIM, alpha)))

func _append_line(from: Vector2, to: Vector2, half_width: float, color: Color) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * half_width
	points.append_array(PackedVector2Array([from - side, to - side, to + side, from - side, to + side, from + side]))
	colors.append_array(_quad_colors_for(color))

# A warm flash at the unit; a tier-up adds the round's white chevron rising off it, a fainter one under it.
func _append_salvage(at: Vector2, age: float, tier_up: bool) -> void:
	if age < SALVAGE_FLASH_TICKS:
		var fade: float = 1.0 - age / SALVAGE_FLASH_TICKS
		_append_quad(at + Vector2(0, -12), 5.5 + age, _quad_colors_for(Color(HIT_COLOR, fade)))
		_append_quad(at + Vector2(0, -12), 4.0 + age, _quad_colors_for(Color(MUZZLE_COLOR, fade)))
	if not tier_up: return
	var along: float = age / Director.SALVAGE_TICKS
	var alpha: float = clampf((1.0 - along) * 3.0, 0.0, 1.0)
	var tip: Vector2 = at + Vector2(0, -SALVAGE_LIFT - SALVAGE_RISE * along)
	_append_chevron(tip + Vector2(0, 7), 0.4 * alpha)
	_append_chevron(tip, alpha)

func _append_chevron(tip: Vector2, alpha: float) -> void:
	for stroke: Array in [[2.25, MARK_UNDER], [1.0, Color.WHITE]]:
		var color := Color(stroke[1], alpha)
		_append_line(tip + Vector2(-7, 6), tip, stroke[0], color)
		_append_line(tip, tip + Vector2(7, 6), stroke[0], color)

# A unit driving to the crate on its own turns the ring into its owner's colour (salvage fetch rule, user, 2026-11-30).
func _append_crate_ring(centre: Vector2, left: float, claimed_by: int) -> void:
	var lit: int = ceili(CRATE_DASHES * left - 1e-6)
	var step: float = TAU / CRATE_DASHES
	var top: Color = Palette.owner_colors(claimed_by, bright_owners)[0] if claimed_by >= 0 else Color.WHITE
	for stroke: Array in [[1.75, MARK_UNDER], [0.75, top]]:
		for i in CRATE_DASHES:
			var color := Color(stroke[1], 1.0 if i < lit else CRATE_SPENT_ALPHA)
			var start: float = -PI / 2.0 + i * step
			var middle: float = start + step * CRATE_DASH_SHARE / 2.0
			_append_line(centre + _on_crate_ring(start), centre + _on_crate_ring(middle), stroke[0], color)
			_append_line(centre + _on_crate_ring(middle), centre + _on_crate_ring(start + step * CRATE_DASH_SHARE), stroke[0], color)

static func _on_crate_ring(angle: float) -> Vector2:
	return Vector2(cos(angle), sin(angle) * 0.5) * 32.0 * sqrt(2.0) * Shared.SALVAGE_CRATE.radius

# A flat ellipse under the unit: translucent fill, then a thin ring, 24 triangles in all.
func _append_ring(centre: Vector2, owner: int) -> void:
	if _ring_mesh.is_empty(): _ring_mesh = _build_ring()
	points.append_array(Transform2D(0.0, centre) * _ring_mesh)
	var key: int = owner + (1000 if bright_owners else 0)
	if _ring_version != Palette.colour_version:
		_ring_colors.clear()
		_ring_version = Palette.colour_version
	if not _ring_colors.has(key):
		var base: Color = Palette.owner_colors(owner, bright_owners)[0]
		var built := PackedColorArray()
		for i in RING_SEGMENTS * 3: built.append(Color(base, RING_FILL_ALPHA))
		for i in RING_SEGMENTS * 6: built.append(Color(base, RING_LINE_ALPHA))
		_ring_colors[key] = built
	colors.append_array(_ring_colors[key])

static func _build_ring() -> PackedVector2Array:
	var mesh := PackedVector2Array()
	var inner: Vector2 = RING_RADIUS - RING_WIDTH
	for i in RING_SEGMENTS:
		var a: float = TAU * i / RING_SEGMENTS
		var b: float = TAU * (i + 1) / RING_SEGMENTS
		var outer_a := Vector2(cos(a), sin(a)) * RING_RADIUS
		var outer_b := Vector2(cos(b), sin(b)) * RING_RADIUS
		mesh.append_array(PackedVector2Array([Vector2.ZERO, outer_a, outer_b]))
	for i in RING_SEGMENTS:
		var a: float = TAU * i / RING_SEGMENTS
		var b: float = TAU * (i + 1) / RING_SEGMENTS
		var outer_a := Vector2(cos(a), sin(a)) * RING_RADIUS
		var outer_b := Vector2(cos(b), sin(b)) * RING_RADIUS
		var inner_a := Vector2(cos(a), sin(a)) * inner
		var inner_b := Vector2(cos(b), sin(b)) * inner
		mesh.append_array(PackedVector2Array([inner_a, outer_a, outer_b, inner_a, outer_b, inner_b]))
	return mesh

static func _quad_colors_for(color: Color) -> PackedColorArray:
	if not _quad_colors.has(color):
		if _quad_colors.size() >= BODY_CACHE_CAP: _quad_colors.clear()
		_quad_colors[color] = PackedColorArray([color, color, color, color, color, color])
	return _quad_colors[color]

func _append_quad(center: Vector2, radius: float, quad_colors: PackedColorArray) -> void:
	_append_rhombus(center, Vector2(radius, radius), quad_colors)

func _append_rhombus(center: Vector2, half: Vector2, quad_colors: PackedColorArray) -> void:
	if not _quads.has(half):
		if _quads.size() >= BODY_CACHE_CAP: _quads.clear()
		var corners: Array[Vector2] = [Vector2(0, -half.y), Vector2(half.x, 0), Vector2(0, half.y), Vector2(-half.x, 0)]
		_quads[half] = PackedVector2Array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	points.append_array(Transform2D(0.0, center) * _quads[half])
	colors.append_array(quad_colors)
