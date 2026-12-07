extends "res://scripts/lab/placement_capture.gd"

# Coral-lightness round: P32's refused footprint in the real match screen, with each option's coral as the `warn` token.
# The HUD reads `warn` once when it is built, so swapping it after the build recolours only the placement marks.
const CORALS := {"a": Color("f47b6c"), "b": Color("ff9585"), "c": Color("ffb2a4")}
const OfflineDriver = preload("res://scripts/match/offline_driver.gd")
const STOPS := {0: "1", -4: "063"}

var _coral: Color = CORALS.a

func _run(directory: String) -> void:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("cannot create %s" % directory)
		return
	await process_frame
	RenderingServer.set_default_clear_color(Palette.CANVAS)
	var count: int = 0
	for option: String in CORALS:
		_coral = CORALS[option]
		for ground: String in ["sand", "dark"]:
			for stop: int in STOPS:
				var name: String = "%s-%s-z%s" % [option, ground, STOPS[stop]]
				var path: String = directory.path_join(name + ".png")
				if not await _shoot({"scene": "heading", "ground": ground, "stop": stop, "name": name}, 1, path): return
				print("saved ", path)
				count += 1
	_coral = CORALS.a
	var free: String = directory.path_join("free-sand-z1.png")
	if not await _shoot({"scene": "free", "ground": "sand", "stop": 0, "name": "free-sand-z1"}, 1, free): return
	print("saved ", free)
	count += 1
	print("CORAL CAPTURE DONE %d shots" % count)
	quit(0)

# Today's coral while the HUD is built, so only the placement marks take the option's.
func _shoot(shot: Dictionary, scale: int, path: String) -> bool:
	ThemeDB.get_project_theme().set_color("warn", &"Tokens", CORALS.a)
	return await super(shot, scale, path)

func _settle() -> void:
	ThemeDB.get_project_theme().set_color("warn", &"Tokens", _coral)
	# Offline colours: you blue, ally green, enemies red and orange (user, 2026-12-05).
	Palette.set_relation_colours(1, [1, 2, 1, 2])
	# Mid-match, not the first seconds: the opening "You vs ..." line would name the four test seats as bots.
	_main.driver.first_note.tick = -OfflineDriver.START_LINE_TICKS
	await super()

# Units of all four owners around the spot; refused by a Power Plant corner and a tank's destination, so crosses also sit on open ground.
func _world(scene: String) -> Simulation:
	var sim := Simulation.new([], Vector2i(48, 48))
	for player in range(1, 5): sim.add_player(player, 20000, "human", 2 - player % 2)
	_builder = sim.spawn(1, Vector2(GHOST) + Vector2(5.5, 6.5), "usa_builder")
	Fixture.add_completed(sim, 1, "usa_command_center", Vector2i(40, 40))
	Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(30, 40))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(34, 40))
	if scene == "heading":
		Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(22, 22))
		_send_to(sim, 1, Vector2(20.5, 20.5))
	# A building each keeps every seat alive, so no defeat notice covers the view.
	for seat: Array in [[2, Vector2i(40, 4)], [3, Vector2i(4, 40)], [4, Vector2i(4, 4)]]: Fixture.add_completed(sim, seat[0], "usa_power_plant", seat[1])
	for unit: Array in [
		[1, Vector2(18.5, 23.5), "usa_tank"], [1, Vector2(17.5, 22.5), "usa_rifle_infantry"],
		[3, Vector2(18.5, 18.5), "usa_tank"], [2, Vector2(26.5, 22.5), "usa_tank"],
		[2, Vector2(26.5, 23.5), "usa_rifle_infantry"], [4, Vector2(21.5, 26.5), "usa_tank"]]:
		if sim.spawn(unit[0], unit[1], unit[2]) == -1: _fail("%s refused at %s" % [unit[2], unit[1]])
	if not sim.start_match([1, 2, 3, 4]).ok: _fail("match did not start")
	sim.step()
	return Fixture.reveal(sim)
