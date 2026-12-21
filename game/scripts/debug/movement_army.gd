extends RefCounted

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Trial = preload("res://scripts/simulation/movement_trial.gd")
const Maps = preload("res://scripts/simulation/map_data.gd")
const LONG := Vector2(143.33, 44.71)
const SHORT := Vector2(41.5, 136.5)

const CLIFFS := [[Vector2(173.7, 17.3), LONG], [Vector2(139.16, 9.5), Vector2(181.34, 7.32)]]

var sim: Simulation
var ids: Array[int] = []
var _sequence := 0

func _init(trial: bool, scenario: int = 0) -> void:
	var map := Maps.load("res://data/maps/ashfall.json")
	var cells := Maps.blocked_cells(map)
	var size := Vector2i(map.size[0], map.size[1])
	sim = Trial.new(cells, size) if trial else Simulation.new(cells, size)
	if scenario >= 2:
		ids.append(sim.spawn(1, CLIFFS[scenario - 2][0], "usa_builder"))
		return
	for y in range(107, 122):
		for x in range(4, 24):
			var kind: String = ["usa_tank", "usa_rifle_infantry", "usa_builder"][(x + y) % 3]
			ids.append(sim.spawn(1, Vector2(x + 0.5, y + 0.5), kind))

func move(target: Vector2) -> bool:
	var result := sim.issue_command({"tick": sim.tick(), "player": 1, "sequence": _sequence,
		"type": "move", "entity_ids": ids, "target": [target.x, target.y]})
	_sequence += 1
	return result.ok
