extends SceneTree

const Fixture = preload("res://tests/economy_fixture.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const MatchScene = preload("res://scenes/skirmish.tscn")
const Base = preload("res://tests/test_base_scene.gd")
const HudTests = preload("res://tests/test_hud.gd")
const Overlays = preload("res://tests/test_playtest_overlay.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const Strip = preload("res://scripts/match/production_strip.gd")
const Production = preload("res://scripts/simulation/production.gd")
const SIZE := Vector2i(1280, 720)

var sim: RefCounted
var main: Node
var port: SubViewport
var output: String
var evidence: Array = []
var battery: int
var plant: int
var factory: int
var deadline: int
var finished := false

func _initialize() -> void:
	deadline = Time.get_ticks_msec() + 45000
	process_frame.connect(_watch)
	call_deferred("_run")

func _watch() -> void:
	if not finished and Time.get_ticks_msec() > deadline: _fail("capture timeout")

func _fail(reason: String) -> void:
	finished = true
	printerr(reason)
	quit(1)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		_fail("Expected an absolute output directory")
		return
	output = args[0]
	var setup := Overlays.new()
	var saved: String = setup._begin(false)
	Strip.save_hint_seen()
	sim = Skirmish.create(true, "human", {1:"usa", 2:"china"}, "res://data/maps/dry_wells.json")
	plant = Fixture.add_completed(sim, 1, "usa_power_plant", Vector2i(42, 21))
	Fixture.add_completed(sim, 1, "usa_supply_center", Vector2i(28, 11))
	factory = Fixture.add_completed(sim, 1, "usa_factory", Vector2i(36, 27))
	sim._buildings[factory].rally = Production.default_rally(sim, "usa_factory", Vector2i(36, 27))
	battery = Fixture.add_completed(sim, 1, "usa_defence", Vector2i(43, 26))
	Fixture.set_hp(sim, plant, 45000)
	var squad: Array[int] = []
	for cell: Vector2 in [Vector2(43.5, 28.5), Vector2(44.5, 28.5), Vector2(44.5, 29.5)]:
		squad.append(sim.spawn(1, cell, "usa_rifle_infantry"))
	var raiders: Array[int] = []
	for cell: Vector2 in [Vector2(48.5, 26.5), Vector2(49.5, 26.5)]:
		raiders.append(sim.spawn(2, cell, "china_light_vehicle"))
	if -1 in squad or -1 in raiders:
		_fail("invalid staging cell")
		return
	if not _send({"type":"produce", "building_id":factory, "unit_kind":"usa_tank"}): return
	if not _send({"type":"attack", "player":2, "entity_ids":raiders, "target_id":plant}): return
	port = Base.sized_port(self, SIZE, SIZE)
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main = await setup._scene(self, MatchScene, port)
	main.driver.adopt(sim)
	main.driver.bots.clear()
	main._reset_camera()
	main._camera.position = Iso.world_to_plane(Vector2(41, 24))
	main.hud.minimap.show_camera(main.visible_plane())
	var clock_start := Time.get_ticks_msec() + 7000
	main.hud.now_msec = func() -> int: return clock_start + roundi(sim.tick() * 1000.0 / 30.0)
	HudTests._select(main, squad)
	var loss := -1
	for i in 2000:
		Base.tick(main)
		main.hud._process(0)
		main._view.blend(1.0)
		var player: Dictionary = sim.snapshot().players[0]
		if i == 1: await _shot("01-fighting", player)
		if player.work_rate < 1000 and loss < 0:
			loss = sim.tick()
			await _shot("02-loss", player)
		if loss >= 0:
			if sim.tick() == loss + 30:
				if not _send({"type":"build", "builder_id":1, "building_kind":"usa_power_plant", "origin":[38, 22]}): return
			if sim.tick() == loss + 75: await _shot("03-building", player)
			if player.work_rate == 1000:
				await _shot("04-restored", player)
				break
		if finished: return
		if i % 20 == 0: await process_frame
	if evidence.size() != 4:
		_fail("incomplete transition " + str(evidence))
		return
	var file := FileAccess.open(output.path_join("trace.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence, "  ") + "\n")
	file.close()
	port.free()
	setup._end(saved)
	print("BROWNOUT CAPTURE COMPLETE")
	finished = true
	quit(0)

func _send(command: Dictionary) -> bool:
	var result: Dictionary = Fixture.send(sim, command)
	if not result.ok: _fail(str(result))
	return result.ok

func _shot(label: String, player: Dictionary) -> void:
	await process_frame
	await process_frame
	var cell := Vector2(43.5, 26.5)
	var at: Vector2 = port.canvas_transform * Iso.world_to_plane(cell)
	var row := {"frame":label, "tick":sim.tick(), "used":player.power_demand,
		"available":player.power_supply, "rate_per_thousand":player.work_rate, "credits":player.credits,
		"radar":main.hud.minimap.reason, "zoom":main._camera.zoom.x, "battery_ground_px":[at.x,at.y],
		"battery_next_fire_tick":sim._buildings[battery].combat.next_fire_tick,
		"factory_queue":sim._buildings[factory].queue.duplicate(true)}
	evidence.append(row)
	print(JSON.stringify(row))
	if DisplayServer.get_name() == "headless": return
	var image := port.get_texture().get_image()
	if image == null or image.get_size() != SIZE or image.save_png(output.path_join(label + ".png")) != OK:
		_fail("could not save " + label)
