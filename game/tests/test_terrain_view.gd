@warning_ignore_start("untyped_declaration")
extends RefCounted

const Terrain = preload("res://scripts/presentation/terrain_view.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")

# Forwards to the real server and remembers each canvas item's parent, draw index and geometry.
class ServerLog:
	extends RefCounted
	var items: Dictionary = {}

	func canvas_item_create() -> RID:
		var item: RID = RenderingServer.canvas_item_create()
		items[item] = {"parent": RID(), "index": null, "points": PackedVector2Array(), "colors": PackedColorArray()}
		return item

	func canvas_item_set_parent(item: RID, parent: RID) -> void:
		RenderingServer.canvas_item_set_parent(item, parent)
		items[item].parent = parent

	func canvas_item_set_draw_index(item: RID, index: int) -> void:
		RenderingServer.canvas_item_set_draw_index(item, index)
		items[item].index = index

	func canvas_item_clear(item: RID) -> void:
		RenderingServer.canvas_item_clear(item)
		items[item].points = PackedVector2Array()
		items[item].colors = PackedColorArray()
		items[item].erase("lines")

	func canvas_item_add_triangle_array(item: RID, indices: PackedInt32Array, points: PackedVector2Array, colors: PackedColorArray) -> void:
		RenderingServer.canvas_item_add_triangle_array(item, indices, points, colors)
		items[item].points.append_array(points)
		items[item].colors.append_array(colors)

	func canvas_item_add_multiline(item: RID, points: PackedVector2Array, colors: PackedColorArray, width: float = -1.0) -> void:
		RenderingServer.canvas_item_add_multiline(item, points, colors, width)
		items[item].lines = points
		items[item].line_colors = colors
		items[item].line_width = width

	func free_rid(rid: RID) -> void:
		RenderingServer.free_rid(rid)
		items.erase(rid)

func cases() -> Array[Callable]:
	return [test_map_change_rebuilds_only_changed_bands, test_bands_draw_in_the_single_pass_order, test_every_canvas_item_is_freed, test_palette_change_rebuilds_every_band, test_water_lies_flat_in_the_ground, test_ground_key_follows_water, test_cliffs_off_the_land_are_drawn_as_water]

func test_map_change_rebuilds_only_changed_bands(runner) -> bool:
	var terrain = Terrain.new()
	_show(terrain, [[2, 3], [40, 45]])
	runner.check(terrain.rebuilt_bands == [0, 1, 2, 3, 4, 5, 6, 7], "TB1 the first draw builds all 8 bands, got %s" % [terrain.rebuilt_bands])
	_show(terrain, [[2, 3], [40, 45], [41, 45]])
	runner.check(terrain.rebuilt_bands == [5], "TB1 a cell on diagonal 86 rebuilds band 5 only, got %s" % [terrain.rebuilt_bands])
	_show(terrain, [[40, 45], [41, 45]])
	runner.check(terrain.rebuilt_bands == [0], "TB1 a removed cell on diagonal 5 rebuilds band 0 only, got %s" % [terrain.rebuilt_bands])
	var draws: int = terrain.draws
	_show(terrain, [[40, 45], [41, 45]])
	runner.check(terrain.draws == draws + 1 and terrain.rebuilt_bands.is_empty(), "TB1 a new map with the same cells redraws no band, got %s" % [terrain.rebuilt_bands])
	terrain.free()
	return true

func test_bands_draw_in_the_single_pass_order(runner) -> bool:
	var terrain = Terrain.new()
	var server_log := ServerLog.new()
	terrain.server = server_log
	var cells: Array = _scattered_cells(64, 300)
	_show(terrain, cells)
	_check_order(runner, terrain, server_log, cells, 64, "first draw")
	var changed: Array = cells.slice(40)
	changed.append_array([[63, 63], [0, 0], [17, 15]])
	_show(terrain, changed)
	_check_order(runner, terrain, server_log, changed, 64, "after a change")
	var small: Array = _scattered_cells(32, 80)
	_show(terrain, small, 32)
	_check_order(runner, terrain, server_log, small, 32, "after a smaller map")
	terrain.free()
	return true

func test_every_canvas_item_is_freed(runner) -> bool:
	var server_log := ServerLog.new()
	var loose = Terrain.new()
	loose.server = server_log
	_show(loose, [[1, 1], [30, 30]])
	runner.check(server_log.items.size() == 9, "TB3 ground plus 8 bands, got %d items" % server_log.items.size())
	_show(loose, [[1, 1]], 32)
	runner.check(server_log.items.size() == 5, "TB3 a smaller map keeps ground plus 4 bands, got %d items" % server_log.items.size())
	loose.set_map({})
	loose._draw()
	runner.check(server_log.items.is_empty(), "TB3 an empty map leaves no canvas item, got %d" % server_log.items.size())
	_show(loose, [[1, 1]])
	loose.free()
	runner.check(server_log.items.is_empty(), "TB3 freeing a view outside the tree frees its items, got %d" % server_log.items.size())
	var terrain = Terrain.new()
	terrain.server = server_log
	terrain.set_map({"size": [64, 64], "blocked_cells": [[5, 5]]})
	runner.root.add_child(terrain)
	await runner.process_frame
	runner.check(server_log.items.size() == 9, "TB3 a view in the tree draws ground plus 8 bands, got %d" % server_log.items.size())
	runner.root.remove_child(terrain)
	runner.check(server_log.items.is_empty(), "TB3 leaving the tree frees every item, got %d" % server_log.items.size())
	runner.root.add_child(terrain)
	await runner.process_frame
	runner.check(server_log.items.size() == 9, "TB3 coming back draws again, got %d" % server_log.items.size())
	terrain.free()
	runner.check(server_log.items.is_empty(), "TB3 freeing the view frees every item, got %d" % server_log.items.size())
	return true

func test_palette_change_rebuilds_every_band(runner) -> bool:
	var terrain = Terrain.new()
	var server_log := ServerLog.new()
	terrain.server = server_log
	var cells: Array = _scattered_cells(64, 120)
	_show(terrain, cells)
	var builds: int = terrain.ground_builds
	terrain.set_palette(Palette.ground(0))
	terrain._draw()
	runner.check(terrain.rebuilt_bands == [0, 1, 2, 3, 4, 5, 6, 7], "TB4 a palette change rebuilds every band, got %s" % [terrain.rebuilt_bands])
	runner.check(terrain.ground_builds == builds + 1, "TB4 a new ground colour rebuilds the ground")
	_check_order(runner, terrain, server_log, cells, 64, "after a palette change")
	terrain.set_palette(Palette.ground(0))
	terrain._draw()
	runner.check(terrain.rebuilt_bands.size() == 8 and terrain.ground_builds == builds + 1, "TB4 the same palette again redraws the bands and keeps the ground")
	terrain.free()
	return true

func test_water_lies_flat_in_the_ground(runner) -> bool:
	var terrain = Terrain.new()
	var server_log := ServerLog.new()
	terrain.server = server_log
	var water: Array[Vector2i] = [Vector2i(10, 10), Vector2i(11, 10)]
	terrain.set_map({"size": [64, 64], "blocked_cells": [[2, 3], [10, 10], [11, 10]]}, water)
	terrain._draw()
	_check_order(runner, terrain, server_log, [[2, 3]], 64, "with water")
	var ground: Dictionary = _ground_item(terrain, server_log)
	var wet: Array = water.map(func(cell: Vector2i) -> Color: return ground.colors[(cell.y * 64 + cell.x) * 4])
	runner.check(wet.all(func(colour: Color) -> bool: return colour == Palette.WATER), "TW1 water cells are ground quads in the palette water colour, got %s" % [wet])
	runner.check(ground.colors[(3 * 64 + 2) * 4] != Palette.WATER, "TW1 a cliff cell keeps the ground colour under its band")
	var shore := PackedVector2Array()
	for edge: Array in [[0, 1], [3, 0], [2, 3]]:
		for cell: Vector2i in water:
			var c: PackedVector2Array = terrain._corners(Vector2(cell), Vector2.ONE)
			if (edge == [3, 0] and cell.x == 11): continue
			shore.append_array([c[edge[0]], c[edge[1]]])
	var right: PackedVector2Array = terrain._corners(Vector2(11, 10), Vector2.ONE)
	shore.append_array([right[1], right[2]])
	runner.check(ground.get("lines", PackedVector2Array()).size() == 12 and _same_segments(ground.lines, shore), "TW1 a shore line on each of the six land-water edges, got %s" % [ground.get("lines")])
	runner.check(ground.get("line_width", 0.0) < 0.0, "TW1 the shore line is a one pixel primitive line")
	terrain.free()
	return true

func test_ground_key_follows_water(runner) -> bool:
	var terrain = Terrain.new()
	var cells: Array = [[5, 5]]
	_show(terrain, cells)
	var builds: int = terrain.ground_builds
	var water: Array[Vector2i] = [Vector2i(5, 5)]
	terrain.set_map({"size": [64, 64], "blocked_cells": cells}, water)
	terrain._draw()
	runner.check(terrain.ground_builds == builds + 1 and terrain.rebuilt_bands.size() == 1, "TW2 new water rebuilds the ground and the band the wet cell left, got %d builds, bands %s" % [terrain.ground_builds - builds, terrain.rebuilt_bands])
	terrain.set_map({"size": [64, 64], "blocked_cells": [[5, 5], [9, 9]]}, water)
	terrain._draw()
	runner.check(terrain.ground_builds == builds + 1, "TW2 a placement with the same water keeps the ground")
	_show(terrain, cells)
	runner.check(terrain.ground_builds == builds + 2, "TW2 a map without water rebuilds the ground again")
	terrain.free()
	return true

func test_cliffs_off_the_land_are_drawn_as_water(runner) -> bool:
	var rows: Array = ["~~~~~~", "~#~~#~", "~~~~#.", "~~~#~.", "~~~~..", "......"]
	var got: Array[Vector2i] = SimPump.water_cells({"cells": rows})
	var wet: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "~": wet.append(Vector2i(x, y))
	var drowned: Array = got.filter(func(cell: Vector2i) -> bool: return not wet.has(cell))
	drowned.sort()
	runner.check(wet.all(func(cell: Vector2i) -> bool: return got.has(cell)), "TW3 every wet cell stays water")
	runner.check(drowned == [Vector2i(1, 1), Vector2i(3, 3), Vector2i(4, 1)], "TW3 the slab in the sea, the cliff off a land-touching cliff and the cliff touching land only at a corner are water, the cliff beside land stays, got %s" % [drowned])
	var dry: Array[Vector2i] = SimPump.water_cells({"cells": ["###", "###", "..."]})
	runner.check(dry.is_empty(), "TW3 a cliff with no water beside it stays a cliff, got %s" % [dry])
	return true

func _ground_item(terrain, server_log: ServerLog) -> Dictionary:
	for item: Dictionary in server_log.items.values():
		if item.index == 0 and item.parent == terrain.get_canvas_item(): return item
	return {}

func _same_segments(got: PackedVector2Array, want: PackedVector2Array) -> bool:
	var keys := func(points: PackedVector2Array) -> Array:
		var out: Array = []
		for i in range(0, points.size(), 2): out.append(str([points[i], points[i + 1]]) if points[i] < points[i + 1] else str([points[i + 1], points[i]]))
		out.sort()
		return out
	return keys.call(got) == keys.call(want)

func _show(terrain, cells: Array, side: int = 64) -> void:
	terrain.set_map({"size": [side, side], "blocked_cells": cells})
	terrain._draw()

func _scattered_cells(side: int, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cells: Array = []
	while cells.size() < count:
		var cell: Array = [rng.randi_range(0, side - 1), rng.randi_range(0, side - 1)]
		if not cells.has(cell): cells.append(cell)
	return cells

func _check_order(runner, terrain, server_log: ServerLog, cells: Array, side: int, label: String) -> void:
	var drawn: Array = server_log.items.values().filter(func(item: Dictionary) -> bool: return item.parent == terrain.get_canvas_item())
	runner.check(drawn.size() == server_log.items.size(), "TB2 %s: every item hangs under the terrain node" % label)
	runner.check(drawn.all(func(item: Dictionary) -> bool: return item.index != null), "TB2 %s: every item has a draw index" % label)
	if not drawn.all(func(item: Dictionary) -> bool: return item.index != null): return
	drawn.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.index < b.index)
	var indices: Array = drawn.map(func(item: Dictionary) -> int: return item.index)
	runner.check(indices == range(drawn.size()), "TB2 %s: ground 0 then band i at 1 + i, got %s" % [label, indices])
	runner.check(drawn[0].points.size() == side * side * 4 + 8, "TB2 %s: the ground and its two edge faces draw first" % label)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for item: Dictionary in drawn.slice(1):
		points.append_array(item.points)
		colors.append_array(item.colors)
	var old: Array = _single_pass(cells, terrain._colors)
	runner.check(points == old[0] and colors == old[1], "TB2 %s: bands in draw order equal the single-pass cliffs (%d against %d points)" % [label, points.size(), old[0].size()])

# The pre-band drawing: every cell back to front by x + y, three quads each.
func _single_pass(cells: Array, palette: Dictionary) -> Array:
	var order: Array = range(cells.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var da: int = cells[a][0] + cells[a][1]
		var db: int = cells[b][0] + cells[b][1]
		return da < db or (da == db and a < b))
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var lift := Vector2(0, -Terrain.CLIFF_HEIGHT)
	for i: int in order:
		var o := Vector2(cells[i][0], cells[i][1])
		var c: Array = [Iso.world_to_plane(o), Iso.world_to_plane(o + Vector2(1, 0)), Iso.world_to_plane(o + Vector2.ONE), Iso.world_to_plane(o + Vector2(0, 1))]
		points.append_array([c[3], c[2], c[2] + lift, c[3] + lift, c[2], c[1], c[1] + lift, c[2] + lift, c[0] + lift, c[1] + lift, c[2] + lift, c[3] + lift])
		for colour: Color in [palette.cliff_side.lightened(0.08), palette.cliff_side, palette.cliff_top]:
			for k in 4: colors.append(colour)
	return [points, colors]
