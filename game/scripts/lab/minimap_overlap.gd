extends SceneTree

# P33: how many slot pixels each army keeps on the minimap, from the marks it records (no rendering).
# An own Headquarters in a corner keeps the minimap on; its mark is left out. Armies of 1 to 100 units on Ashfall, packed, spread and facing an enemy, per marker set, loose and aligned.
const Minimap = preload("res://scripts/presentation/minimap.gd")
const MinimapLab = preload("res://scripts/lab/minimap_lab.gd")
const ViewRows = preload("res://scripts/simulation/view_rows.gd")

const SIZES: Array[int] = [1, 5, 15, 30, 100]
const FORMATIONS := {"packed": 1.2, "spread": 4.0, "opposing": 1.2}
const ARMY := ["rifle_infantry", "rifle_infantry", "tank", "light_vehicle", "rifle_infantry", "heavy_tank", "tank"]

func _initialize() -> void:
	var map: Dictionary = MinimapLab.map_data("ashfall")
	var size := Vector2i(map.size[0], map.size[1])
	var minimap := Minimap.new()
	root.add_child(minimap)
	minimap.set_map(size)
	print("set aligned army formation side marks painted_px visible_px hidden_marks lost_px")
	for marker_set: String in ["A", "B", "C"]:
		for aligned: bool in [false, true]:
			minimap.set_look(marker_set, "today", false)
			minimap.aligned = aligned
			for count: int in SIZES:
				for formation: String in FORMATIONS:
					minimap.show_view(_view(size, count, formation), 1, false)
					minimap._dots.queue_redraw()
					await process_frame
					for row: String in _measure(minimap, marker_set, aligned, count, formation): print(row)
	minimap.free()
	print("MINIMAP OVERLAP DONE")
	quit(0)

func _view(size: Vector2i, count: int, formation: String) -> Dictionary:
	var centre := Vector2(size) / 2.0
	var units: Array = _army(1, "usa", count, centre, FORMATIONS[formation], 0)
	if formation == "opposing":
		var front: float = sqrt(float(count)) * FORMATIONS[formation] + 2.0
		units.append_array(_army(3, "china", count, centre + Vector2(front, front) / sqrt(2.0), FORMATIONS[formation], 1000))
	var players: Array = [{"id": 1, "team": 1}, {"id": 3, "team": 2}]
	return {"tick": 1, "map": {"size": [size.x, size.y], "blocked_cells": []}, "players": players, "buildings": [{"id": 9000, "owner": 1, "kind": "usa_command_center", "origin": [2, 2], "completed": true}], "sources": [], "units": ViewRows.from_units(units)}

func _army(owner: int, faction: String, count: int, centre: Vector2, spacing: float, first_id: int) -> Array:
	var side: int = ceili(sqrt(float(count)))
	var units: Array = []
	for i: int in count:
		var at: Vector2 = centre + (Vector2(i % side, floori(float(i) / side)) - Vector2.ONE * (side - 1) / 2.0) * spacing
		units.append({"id": first_id + i, "owner": owner, "kind": "%s_%s" % [faction, ARMY[i % ARMY.size()]], "position": [at.x, at.y], "combat": {"tier": 0}})
	return units

# Pixels a mark covers, by pixel centre: squares and discs fill their box, hollows its border, diamonds |dx|+|dy| within half.
static func _pixels(shape: int, box: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in range(floori(box.position.y), ceili(box.end.y)):
		for x: int in range(floori(box.position.x), ceili(box.end.x)):
			var centre := Vector2(x + 0.5, y + 0.5)
			if not box.has_point(centre): continue
			var offset: Vector2 = (centre - box.get_center()).abs()
			match shape:
				Minimap.HOLLOW:
					if centre.x - box.position.x > 1.0 and box.end.x - centre.x > 1.0 and centre.y - box.position.y > 1.0 and box.end.y - centre.y > 1.0: continue
				Minimap.DIAMOND:
					if offset.x + offset.y > box.size.x / 2.0: continue
			out.append(Vector2i(x, y))
	return out

func _measure(minimap: Minimap, marker_set: String, aligned: bool, count: int, formation: String) -> Array[String]:
	var top: Dictionary = {}
	var painted: Dictionary = {}
	for i: int in minimap.drawn_rects.size():
		if minimap.drawn_shapes[i] == Minimap.HOLLOW: continue
		var army: String = minimap.drawn_colours[i].to_html(false)
		if not painted.has(army): painted[army] = {}
		for pixel: Vector2i in _pixels(minimap.drawn_shapes[i], minimap.drawn_rects[i]):
			top[pixel] = i
			painted[army][pixel] = true
	var rows: Array[String] = []
	for army: String in painted:
		var marks: Array = range(minimap.drawn_rects.size()).filter(func(i: int) -> bool: return minimap.drawn_shapes[i] != Minimap.HOLLOW and minimap.drawn_colours[i].to_html(false) == army)
		var visible: int = top.keys().filter(func(pixel: Vector2i) -> bool: return minimap.drawn_colours[top[pixel]].to_html(false) == army).size()
		var shown: Dictionary = {}
		for pixel: Vector2i in top: shown[top[pixel]] = true
		var hidden: int = marks.filter(func(i: int) -> bool: return not shown.has(i)).size()
		var side: String = "own" if minimap.drawn_colours[marks[0]] == minimap.owner_colour(1) else "enemy"
		rows.append("%s %s %d %s %s %d %d %d %d %d" % [marker_set, aligned, count, formation, side, marks.size(), painted[army].size(), visible, hidden, painted[army].size() - visible])
	return rows
