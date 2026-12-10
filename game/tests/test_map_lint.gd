@warning_ignore_start("untyped_declaration")
extends RefCounted

const MapData = preload("res://scripts/simulation/map_data.gd")
const GridNavigation = preload("res://scripts/simulation/grid_navigation.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const Registry = preload("res://scripts/simulation/definitions/definitions.gd")
const Definitions = preload("res://scripts/simulation/economy_definitions.gd")

func cases() -> Array[Callable]:
	return [test_starts_and_sources_connected, test_unique_seats, test_no_footprint_overlap]

func _ids() -> Array:
	return MatchSettings.PLAY_MAPS.keys()

func _centre(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)

func test_starts_and_sources_connected(runner) -> bool:
	for id: String in _ids():
		var map := MapData.load(MatchSettings.map_path(id))
		var nav := GridNavigation.new(MapData.blocked_cells(map), Vector2i(int(map.size[0]), int(map.size[1])))
		var home := nav.component_at(_centre(MapData.start_cell(map, int(map.starts[0].seat))))
		var strays := []
		for start: Dictionary in map.starts:
			if nav.component_at(_centre(Vector2i(int(start.cell[0]), int(start.cell[1])))) != home: strays.append("start %d" % int(start.seat))
		for source: Dictionary in map.sources:
			if nav.component_at(_centre(Vector2i(int(source.origin[0]), int(source.origin[1])))) != home: strays.append("source at %s" % [source.origin])
		runner.check(home >= 0 and strays.is_empty(), "ML1 %s: every start and supply source is on the first start's navigation component, apart: %s" % [id, strays])
	return true

func test_unique_seats(runner) -> bool:
	for id: String in _ids():
		var seats := {}
		var map := MapData.load(MatchSettings.map_path(id))
		for start: Dictionary in map.starts: seats[int(start.seat)] = true
		runner.check(seats.size() == map.starts.size() and seats.keys().all(func(seat: int) -> bool: return seat >= 1 and seat <= map.starts.size()), "ML2 %s: seat ids are unique and run 1 to %d" % [id, map.starts.size()])
	return true

func _slot_sizes() -> Dictionary:
	var sizes := {}
	for kind: String in Registry.buildings():
		var slot_key: String = Registry.kind(kind).get("slot", "")
		if slot_key.is_empty(): continue
		var footprint: Vector2i = Definitions.building(kind).footprint
		var seen: Vector2i = sizes.get(slot_key, Vector2i.ONE)
		sizes[slot_key] = Vector2i(maxi(seen.x, footprint.x), maxi(seen.y, footprint.y))
	return sizes

func _claims(map: Dictionary) -> Array[Dictionary]:
	var sizes := _slot_sizes()
	var claims: Array[Dictionary] = []
	for start: Dictionary in map.starts:
		for slot_key: String in sizes:
			var at: Array = start.slots[slot_key]
			claims.append({"label": "seat %d %s" % [int(start.seat), slot_key], "rect": Rect2i(int(at[0]), int(at[1]), sizes[slot_key].x, sizes[slot_key].y)})
	for source: Dictionary in map.sources:
		var size := Registry.source_footprint(source)
		claims.append({"label": "source at %s" % [source.origin], "rect": Rect2i(int(source.origin[0]), int(source.origin[1]), size.x, size.y)})
	return claims

func test_no_footprint_overlap(runner) -> bool:
	for id: String in _ids():
		var claims := _claims(MapData.load(MatchSettings.map_path(id)))
		var clashes := []
		for a in claims.size():
			for b in range(a + 1, claims.size()):
				if claims[a].rect.intersects(claims[b].rect): clashes.append("%s / %s" % [claims[a].label, claims[b].label])
		runner.check(clashes.is_empty(), "ML3 %s: no slot or source footprints overlap, got %s" % [id, clashes])
	return true
