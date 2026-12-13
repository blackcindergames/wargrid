extends RefCounted

# map-art-shapes.md P2.3a, Palette A (slots 1-8) and the round 6 sides.
const OWNER_BASE: Array[Color] = [
	Color("628ffa"), Color("d6120c"), Color("4ad49b"), Color("f8e425"),
	Color("0e92a7"), Color("7242fe"), Color("ec8600"), Color("f79cef"),
]
const OWNER_SIDE := Color("1c2e39")
const OWNER_SIDE_DARK := Color("0e1b23")
# Owner 0 and unknown owners keep the neutral grey sides (ART_DIRECTION section 7, palette-proposal.json materials).
const SIDE := Color("3d515f")
const SIDE_DARK := Color("263842")
const MACHINE := Color("8098a5")
const OWNER_BRIGHT: Array[Color] = [
	Color("2f7bff"), Color("ff2f45"), Color("14d45a"), Color("ffe100"),
	Color("ff7a00"), Color("a040ff"), Color("00d8e8"), Color("ff4fb0"),
]
const SKIN := Color("d8c8ae")
const SHADOW := Color(0, 0, 0, 0.3)
const SMOKE := Color("2a2c2e")
const FALLBACK := Color("808080")
# Owner 0 is neutral supply: amber crates (palette-proposal.json, impact_heat_resources).
const NEUTRAL := Color("f7c871")
# Crate B's own slot colours (salvage-shapes.js): grey boxes, the tallest cargo white, dark drum and tyre, cream mat.
const CRATE_OWNER: int = -2
const CRATE := [Color("b4c0c7"), Color("ffffff"), OWNER_SIDE, OWNER_SIDE_DARK, MACHINE, SMOKE, Color("ffffff"), SKIN]
const SAND := Color("a88e5c")
# Default water, pending the owner's advisory round: dark enough to read as low ground beside sand.
const WATER := Color("2b5d6f")
const DEFAULT_BIOME := 1
const HEALTH_GREEN := Color("5cc85a")
const HEALTH_YELLOW := Color("e0d060")
const HEALTH_RED := Color("d8453a")
# Map edge B on the dark canvas (user, 2026-11-17): the lit south-west face, the shaded south-east face, past the edge.
const EDGE_LIT := Color("425463")
const EDGE_SHADED := Color("2e3b45")
const CANVAS := Color("08090a")

# Base and bright slot per bot: red, orange and yellow in each set.
const BOT_SLOTS: Array = [[1, 1], [6, 4], [3, 3]]
# Owner -> [base, bright]; world_batch keys its colour caches on colour_version.
static var colour_version: int = 0
static var _team: Dictionary = {}

# By player, so every window agrees: the host (1) blue, the guests teal (2) and green (3); the bots red, orange and yellow.
static func set_team_colours(bots: Array[int]) -> void:
	_team = team_colours(bots)
	colour_version += 1

static func team_colours(bots: Array[int]) -> Dictionary:
	var team: Dictionary = {1: [OWNER_BASE[0], OWNER_BRIGHT[0]], 2: [OWNER_BASE[4], OWNER_BRIGHT[6]], 3: ALLY_HUES[0]}
	for i in mini(bots.size(), BOT_SLOTS.size()): team[bots[i]] = [OWNER_BASE[BOT_SLOTS[i][0]], OWNER_BRIGHT[BOT_SLOTS[i][1]]]
	return team

# Offline matches over two players (user, 2026-12-05): you blue, each ally its own cool hue, each enemy its own warm hue.
# Green leads the allies because own blue and ally teal read alike (STATUS F60); the Neon green is lifted off red under deuteranopia.
const ALLY_HUES: Array = [[Color("4ad49b"), Color("3cf0b4")], [Color("0e92a7"), Color("00d8e8")]]
const ENEMY_HUES: Array = [[Color("d6120c"), Color("ff2f45")], [Color("ec8600"), Color("ff7a00")], [Color("f8e425"), Color("ffe100")]]
# Sides past the family's size repeat its hues lighter, then darker; outside the tested distance bar.
const SHADES: Array[float] = [0.0, 0.35, -0.35]

static func set_relation_colours(viewer: int, teams: Array[int]) -> void:
	_team = relation_colours(viewer, teams)
	colour_version += 1

# teams: one per player, player n at index n - 1.
static func relation_colours(viewer: int, teams: Array[int]) -> Dictionary:
	var result: Dictionary = {viewer: [OWNER_BASE[0], OWNER_BRIGHT[0]]}
	var allies: int = 0
	var enemies: int = 0
	for i in teams.size():
		if i + 1 == viewer: continue
		if teams[i] == teams[viewer - 1]:
			result[i + 1] = _family(ALLY_HUES, allies)
			allies += 1
		else:
			result[i + 1] = _family(ENEMY_HUES, enemies)
			enemies += 1
	return result

static func _family(hues: Array, index: int) -> Array:
	var pair: Array = hues[index % hues.size()]
	var shade: float = SHADES[mini(floori(float(index) / hues.size()), SHADES.size() - 1)]
	return pair.map(func(hue: Color) -> Color: return hue.lightened(shade) if shade >= 0.0 else hue.darkened(-shade))

static func team_coloured() -> bool:
	return not _team.is_empty()

static func clear_team_colours() -> void:
	_team = {}
	colour_version += 1

# Eight slots: the Shapes slots; bright swaps in the Neon hues.
static func owner_colors(owner: int, bright: bool = false) -> PackedColorArray:
	if owner == CRATE_OWNER: return PackedColorArray(CRATE)
	var owned: bool = owner >= 1 and owner <= OWNER_BASE.size()
	var base: Color = OWNER_BASE[owner - 1] if owned else (NEUTRAL if owner == 0 else FALLBACK)
	if bright and owned: base = OWNER_BRIGHT[owner - 1]
	if _team.has(owner): base = _team[owner][1 if bright else 0]
	return PackedColorArray([
		base, base.darkened(0.25), OWNER_SIDE if owned else SIDE, OWNER_SIDE_DARK if owned else SIDE_DARK,
		MACHINE, SMOKE, base, SKIN,
	])

# Cliffs read against the ground: top lighter, sides much darker.
static func ground_set(tone: Color) -> Dictionary:
	return {"ground": tone, "cliff_top": tone.lightened(0.15), "cliff_side": tone.darkened(0.4)}

static func ground(biome: int) -> Dictionary:
	if biome == 0:
		return {"ground": Color("7b7566"), "cliff_top": Color("968f7c"), "cliff_side": Color("4a463c")}
	return ground_set(SAND)
