@warning_ignore_start("untyped_declaration")
extends RefCounted

const MapData = preload("res://scripts/simulation/map_data.gd")
const StartSpots = preload("res://scripts/simulation/start_spots.gd")

const SS6_PINNED := "8-4,2-6,3-7,5-1,6-2,2-6,7-3,4-8,1-5,3-7,2-6,6-2,6-2,8-4,6-2,5-1"
const FLASHPOINT_RING: Array[int] = [1, 2, 5, 3, 4, 6]
const FLASHPOINT_FIRST_TRIOS := "614,463,532,162,463,614,532,614,354,162,463,251,614,463,614,162,532,251,162,162,463,251,162,614,162,614,251,162,614,251,614,532,614,162,354,532,251,162,354,532,162,251,614,162,532,251,532,614,463,162"

func cases() -> Array[Callable]:
	return [test_first_random, test_farthest, test_summed, test_teammates, test_chosen, test_pinned, test_ties, test_no_team, test_summed_not_nearest, test_allies_start_together, test_flashpoint_teams_hold_a_ring_arc, test_flashpoint_first_trios_pinned, test_breakwater_pairs_are_neighbours]

func _ashfall() -> Dictionary:
	return MapData.load("res://data/maps/ashfall.json")

func _square() -> Dictionary:
	var starts: Array = []
	for cell: Array in [[0, 0], [10, 0], [10, 10], [0, 10]]:
		starts.append({"seat": float(starts.size() + 1), "cell": cell})
	return {"starts": starts}

func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in values: out.append(int(value))
	return out

func test_first_random(runner) -> bool:
	var map := _ashfall()
	var seen := {}
	var repeat := true
	for s in 256:
		var a := StartSpots.assign(map, s, _ints([1, 2]), _ints([0, 0]))
		seen[a[0]] = true
		repeat = repeat and a == StartSpots.assign(map, s, _ints([1, 2]), _ints([0, 0]))
	runner.check(seen.size() == 8 and repeat, "SS1 the first random slot gets a random start from the seed")
	return true

func test_farthest(runner) -> bool:
	var tables := {"ashfall": {1: 5, 2: 6, 3: 7, 4: 8, 5: 1, 6: 2, 7: 3, 8: 4}, "broken_crown": {1: 3, 2: 4, 3: 1, 4: 2}, "dry_wells": {1: 2, 2: 1}, "flashpoint": {1: 3, 2: 4, 3: 1, 4: 2, 5: 6, 6: 5}, "breakwater": {1: 3, 2: 4, 3: 1, 4: 2}}
	var ok := true
	for id: String in tables:
		var map := MapData.load("res://data/maps/%s.json" % id)
		for s in 256:
			var a := StartSpots.assign(map, s, _ints([1, 2]), _ints([0, 0]))
			ok = ok and a[1] == tables[id][a[0]]
	runner.check(ok, "SS2 each later one the free start with the largest summed straight-line distance to the taken ones")
	return true

func test_summed(runner) -> bool:
	var ok := true
	for s in 32: ok = ok and StartSpots.assign(_ashfall(), s, _ints([1, 2, 3]), _ints([1, 0, 0])) == _ints([1, 5, 7])
	runner.check(ok, "SS3 summed distance over all taken starts")
	return true

func test_teammates(runner) -> bool:
	var rows := {1: [1, 8, 5, 4], 2: [2, 3, 7, 6], 3: [3, 2, 7, 6], 4: [4, 5, 8, 1], 5: [5, 4, 8, 1], 6: [6, 7, 2, 3], 7: [7, 6, 2, 3], 8: [8, 1, 5, 4]}
	var map := _ashfall()
	var ok := true
	for s in 256:
		var a := StartSpots.assign(map, s, _ints([1, 1, 2, 2]), _ints([0, 0, 0, 0]))
		ok = ok and a == _ints(rows[a[0]])
	runner.check(ok, "SS4 teammates take the free start closest to their team")
	return true

func test_chosen(runner) -> bool:
	var ok := true
	for s in 32: ok = ok and StartSpots.assign(_ashfall(), s, _ints([1, 2]), _ints([0, 3])) == _ints([7, 3])
	runner.check(ok, "SS5 chosen spots are taken first")
	return true

func test_pinned(runner) -> bool:
	var parts: PackedStringArray = []
	for s in 16:
		var a := StartSpots.assign(_ashfall(), s, _ints([1, 2]), _ints([0, 0]))
		parts.append("%d-%d" % [a[0], a[1]])
	runner.check(",".join(parts) == SS6_PINNED, "SS6 seeded start spots are pinned across platforms: " + ",".join(parts))
	return true

func test_ties(runner) -> bool:
	var map := _square()
	var near := {1: 2, 2: 1, 3: 2, 4: 1}
	var ok := true
	for s in 64:
		var a := StartSpots.assign(map, s, _ints([1, 1]), _ints([0, 0]))
		ok = ok and a[1] == near[a[0]]
	runner.check(ok, "SS7 ties go to the lowest seat")
	runner.check(StartSpots.assign(map, 0, _ints([0, 0, 0]), _ints([1, 0, 0])) == _ints([1, 3, 2]), "SS7 summed tie goes to the lowest seat")
	runner.check(StartSpots.assign(map, 0, _ints([1, 1]), _ints([1, 0])) == _ints([1, 2]), "SS7 a teammate of a chosen spot takes the closest start, the tie to the lowest seat")
	return true

func test_no_team(runner) -> bool:
	var rows := {1: 5, 2: 6, 3: 7, 4: 8, 5: 1, 6: 2, 7: 3, 8: 4}
	var map := _ashfall()
	var ok := true
	for s in 64:
		var a := StartSpots.assign(map, s, _ints([0, 0]), _ints([0, 0]))
		ok = ok and a[1] == rows[a[0]]
	runner.check(ok, "SS8 no team (0) never makes slot 2 a teammate: it takes the farthest start like SS2")
	return true

func test_summed_not_nearest(runner) -> bool:
	var ok := true
	for s in 32: ok = ok and StartSpots.assign(_ashfall(), s, _ints([1, 2, 3, 4]), _ints([1, 4, 0, 0])) == _ints([1, 4, 7, 5])
	runner.check(ok, "SS9 the farthest start maximises the summed distance, not the distance to the nearest taken one")
	return true

# Allies start together (user, 2026-11-27): a chosen start anchors its team like the first random one.
func test_allies_start_together(runner) -> bool:
	var crown := MapData.load("res://data/maps/broken_crown.json")
	var ok := true
	for s in 32: ok = ok and StartSpots.assign(crown, s, _ints([1, 1, 2]), _ints([1, 0, 0])) == _ints([1, 4, 2])
	runner.check(ok, "SS10 the host picks 1, the unpicked guest on its team lands next to it on 4, not across on 3")
	return true

func _flashpoint_teams() -> Array[int]:
	return _ints([1, 1, 1, 2, 2, 2])

func _ring_arc(trio: Array) -> bool:
	var neighbours := 0
	for seat: int in trio:
		var next: int = FLASHPOINT_RING[(FLASHPOINT_RING.find(seat) + 1) % FLASHPOINT_RING.size()]
		if trio.has(next): neighbours += 1
	return neighbours == 2

func _trios(placed: Array[int]) -> Array:
	return [placed.slice(0, 3), placed.slice(3, 6)]

func test_flashpoint_teams_hold_a_ring_arc(runner) -> bool:
	var map := MapData.load("res://data/maps/flashpoint.json")
	var runs: Array[Dictionary] = []
	for s in 50: runs.append({"seed": s, "first": 0})
	for first in range(1, 7): runs.append({"seed": 0, "first": first})
	var split: Array[String] = []
	for run in runs:
		var placed := StartSpots.assign(map, run.seed, _flashpoint_teams(), _ints([run.first, 0, 0, 0, 0, 0]))
		if not _trios(placed).all(_ring_arc): split.append("seed %d first %d: %s" % [run.seed, run.first, placed])
	runner.check(split.is_empty(), "SS11 on Flashpoint's six-start ring (1-2-5-3-4-6) each team of three holds three neighbouring starts for 50 seeds and for every chosen first start, split: %s" % [split])
	return true

func test_flashpoint_first_trios_pinned(runner) -> bool:
	var map := MapData.load("res://data/maps/flashpoint.json")
	var parts: PackedStringArray = []
	for s in 50:
		var placed := StartSpots.assign(map, s, _flashpoint_teams(), _ints([0, 0, 0, 0, 0, 0]))
		parts.append("%d%d%d" % [placed[0], placed[1], placed[2]])
	runner.check(",".join(parts) == FLASHPOINT_FIRST_TRIOS, "SS12 the first team's three starts on Flashpoint are pinned across platforms: " + ",".join(parts))
	return true

func test_breakwater_pairs_are_neighbours(runner) -> bool:
	var map := MapData.load("res://data/maps/breakwater.json")
	var ok := true
	for s in 50:
		var placed := StartSpots.assign(map, s, _ints([1, 1, 2, 2]), _ints([0, 0, 0, 0]))
		var first := [placed[0], placed[1]]
		first.sort()
		ok = ok and (first == [1, 4] or first == [2, 3]) and placed[2] + placed[3] == 5 and placed[0] + placed[1] == 5
	runner.check(ok, "SS13 on Breakwater a team of two holds starts 1 and 4 or 2 and 3, the neighbours along the island's ring")
	return true
