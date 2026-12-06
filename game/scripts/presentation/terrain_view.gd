extends Node2D

const Iso = preload("res://scripts/presentation/isometric.gd")
const Profiler = preload("res://scripts/debug/profiler.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const CLIFF_HEIGHT: float = 8.0
const EDGE_HEIGHT: float = 24.0
# Diagonals (x + y) per cliff band: a placement rebuilds only the bands whose cells changed.
const BAND: int = 16
const NO_WATER: Array = []

var draws: int = 0
var ground_builds: int = 0
var rebuilt_bands: Array[int] = []
# Tests swap in a recorder: the engine has no getter for a canvas item's draw index.
var server: Object = RenderingServer
var _map: Dictionary = {}
var _colors: Dictionary = Palette.ground(Palette.DEFAULT_BIOME)
var _ground_item: RID
var _ground_key: Array = []
var _water: Array = NO_WATER
# One byte per cell, 1 where wet: water lies in the ground, so the cliff bands skip it.
var _wet := PackedByteArray()
var _band_items: Array[RID] = []
var _band_cells: Array = []

func set_palette(colors: Dictionary) -> void:
	_colors = colors
	_band_cells.fill(null)
	queue_redraw()

# water: the map file's wet cells and its cliffs off the land (SimPump.water_cells), fixed for the match; the view map mixes them into blocked_cells.
func set_map(map: Dictionary, water: Array = NO_WATER) -> void:
	# The navigation snapshot is rebuilt only when blocked cells change, so identity is the change test.
	if is_same(map, _map) and is_same(water, _water): return
	_map = map
	_water = water
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_PREDELETE: _free_items()

func _draw() -> void:
	if _map.is_empty():
		_free_items()
		return
	var zone: int = Profiler.begin()
	draws += 1
	var size := Vector2(_map.size[0], _map.size[1])
	_draw_ground(size)
	_draw_bands(_map.blocked_cells, size)
	Profiler.end(&"draw.terrain", zone)

# Built once per map size, ground colour and water: a placement redraws the cliffs but not these 70k triangles.
func _draw_ground(size: Vector2) -> void:
	var key: Array = [size, _colors.ground, _water]
	if key == _ground_key: return
	_ground_key = key
	_wet = _wet_mask(size)
	if not _ground_item.is_valid(): _ground_item = _new_item(0)
	var ground: Dictionary = _build_ground(size)
	server.canvas_item_clear(_ground_item)
	server.canvas_item_add_triangle_array(_ground_item, ground.indices, ground.points, ground.colors)
	var shore: PackedVector2Array = _shore(size)
	if not shore.is_empty(): server.canvas_item_add_multiline(_ground_item, shore, PackedColorArray([Palette.WATER.lightened(0.35)]), -1.0)

func _wet_mask(size: Vector2) -> PackedByteArray:
	var mask := PackedByteArray()
	if _water.is_empty(): return mask
	mask.resize(int(size.x) * int(size.y))
	for cell: Vector2i in _water:
		if cell.x < size.x and cell.y < size.y: mask[cell.y * int(size.x) + cell.x] = 1
	return mask

func _is_wet(x: int, y: int, width: int) -> bool:
	return not _wet.is_empty() and _wet[y * width + x] == 1

func _shore(size: Vector2) -> PackedVector2Array:
	var lines := PackedVector2Array()
	var width: int = int(size.x)
	for cell: Vector2i in _water:
		var c: PackedVector2Array = _corners(Vector2(cell), Vector2.ONE)
		if cell.y > 0 and not _is_wet(cell.x, cell.y - 1, width): lines.append_array([c[0], c[1]])
		if cell.x + 1 < width and not _is_wet(cell.x + 1, cell.y, width): lines.append_array([c[1], c[2]])
		if cell.y + 1 < int(size.y) and not _is_wet(cell.x, cell.y + 1, width): lines.append_array([c[2], c[3]])
		if cell.x > 0 and not _is_wet(cell.x - 1, cell.y, width): lines.append_array([c[3], c[0]])
	return lines

# Every cell a few percent lighter or darker by a hash of its position.
func _build_ground(size: Vector2) -> Dictionary:
	ground_builds += 1
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var width: int = int(size.x)
	for y in int(size.y):
		for x in width:
			if _is_wet(x, y, width):
				_add_quad(points, colors, indices, _corners(Vector2(x, y), Vector2.ONE), Palette.WATER)
				continue
			var shade: float = float(((x * 73856093) ^ (y * 19349663)) & 15) / 15.0 - 0.5
			var color: Color = _colors.ground.lightened(shade * 0.08) if shade > 0.0 else _colors.ground.darkened(-shade * 0.08)
			_add_quad(points, colors, indices, _corners(Vector2(x, y), Vector2.ONE), color)
	_add_edge(points, colors, indices, size)
	return {"points": points, "colors": colors, "indices": indices}

# The two camera-facing map edges hang a face straight down, with no lit top line.
func _add_edge(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array, size: Vector2) -> void:
	var drop := Vector2(0, EDGE_HEIGHT)
	var west: Vector2 = Iso.world_to_plane(Vector2(0, size.y))
	var south: Vector2 = Iso.world_to_plane(size)
	var east: Vector2 = Iso.world_to_plane(Vector2(size.x, 0))
	_add_quad(points, colors, indices, PackedVector2Array([west, south, south + drop, west + drop]), Palette.EDGE_LIT)
	_add_quad(points, colors, indices, PackedVector2Array([south, east, east + drop, south + drop]), Palette.EDGE_SHADED)

func _draw_bands(cells: Array, size: Vector2) -> void:
	var bands: Array = _split_bands(cells, floori((size.x + size.y - 2.0) / BAND) + 1)
	if bands.size() != _band_items.size():
		_free_bands()
		for i in bands.size(): _band_items.append(_new_item(1 + i))
		_band_cells.resize(bands.size())
	rebuilt_bands.clear()
	for i in bands.size():
		if _band_cells[i] == bands[i]: continue
		_band_cells[i] = bands[i]
		server.canvas_item_clear(_band_items[i])
		_draw_blocked(_band_items[i], bands[i])
		rebuilt_bands.append(i)

# Back to front by x + y without a sort: within one diagonal no cell overlaps another, so their order is free.
func _split_bands(cells: Array, count: int) -> Array:
	var diagonals: Array = []
	diagonals.resize(count * BAND)
	for d in diagonals.size(): diagonals[d] = []
	var width: int = int(_map.size[0])
	for cell: Array in cells:
		if not _is_wet(cell[0], cell[1], width): diagonals[cell[0] + cell[1]].append(cell)
	var bands: Array = []
	for i in count:
		var band: Array = []
		for d in BAND: band.append_array(diagonals[i * BAND + d])
		bands.append(band)
	return bands

func _draw_blocked(item: RID, cells: Array) -> void:
	if cells.is_empty(): return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var lift := Vector2(0, -CLIFF_HEIGHT)
	for cell: Array in cells:
		var c: PackedVector2Array = _corners(Vector2(cell[0], cell[1]), Vector2.ONE)
		_add_quad(points, colors, indices, PackedVector2Array([c[3], c[2], c[2] + lift, c[3] + lift]), _colors.cliff_side.lightened(0.08))
		_add_quad(points, colors, indices, PackedVector2Array([c[2], c[1], c[1] + lift, c[2] + lift]), _colors.cliff_side)
		_add_quad(points, colors, indices, PackedVector2Array([c[0] + lift, c[1] + lift, c[2] + lift, c[3] + lift]), _colors.cliff_top)
	server.canvas_item_add_triangle_array(item, indices, points, colors)

# Sibling items sort by draw index alone, and unstably: ground 0, band i at 1 + i keeps back to front.
func _new_item(index: int) -> RID:
	var item: RID = server.canvas_item_create()
	server.canvas_item_set_parent(item, get_canvas_item())
	server.canvas_item_set_draw_index(item, index)
	return item

func _free_bands() -> void:
	for item in _band_items: server.free_rid(item)
	_band_items.clear()
	_band_cells.clear()

func _free_items() -> void:
	_free_bands()
	if _ground_item.is_valid(): server.free_rid(_ground_item)
	_ground_item = RID()
	_ground_key = []

func _add_quad(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array, quad: PackedVector2Array, color: Color) -> void:
	var base: int = points.size()
	points.append_array(quad)
	for i in 4: colors.append(color)
	indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

func _corners(origin: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([Iso.world_to_plane(origin), Iso.world_to_plane(origin + Vector2(size.x, 0)),
		Iso.world_to_plane(origin + size), Iso.world_to_plane(origin + Vector2(0, size.y))])
