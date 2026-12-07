@warning_ignore_start("untyped_declaration")
extends RefCounted

const SCENE = preload("res://scenes/minimap_lab.tscn")
const MinimapLab = preload("res://scripts/lab/minimap_lab.gd")
const MatchScreen = preload("res://scripts/match/match_screen.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const MapProjection = preload("res://scripts/presentation/map_projection.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const OverlayTests = preload("res://tests/test_playtest_overlay.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const CAPTURE: String = "res://scripts/lab/minimap_capture.gd"
const ROUND_CAPTURE: String = "res://scripts/lab/minimap_round_capture.gd"
const Minimap = preload("res://scripts/presentation/minimap.gd")

func cases() -> Array[Callable]:
	return [test_lab_loads_a_match_on_a_shipped_map, test_tab_steps_the_variants, test_brackets_step_the_maps, test_lab_seats_face_each_other, test_capture_script_and_shots, test_team_seats, test_look_keys, test_round_capture_scenes]

static func _key(code: Key, shift: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.shift_pressed = shift
	event.pressed = true
	return event

func _lab(runner) -> Array:
	var overlays = OverlayTests.new()
	var saved: String = overlays._begin(false)
	var port: SubViewport = BaseScene.sized_port(runner, Vector2i(1280, 800), Vector2i(1280, 800))
	var lab = SCENE.instantiate()
	lab.settle_ticks = 30
	lab.live = false
	port.add_child(lab)
	await runner.process_frame
	return [port, lab, overlays, saved]

func _close(parts: Array) -> void:
	parts[0].free()
	parts[2]._end(parts[3])

static func _shown(lab, variant: Dictionary) -> bool:
	var minimap = lab.minimap()
	var preview = lab.preview()
	return minimap.projection == variant.projection and minimap.dressed == variant.dressed and preview.projection == variant.projection and preview.dressed == variant.dressed

func test_lab_loads_a_match_on_a_shipped_map(runner) -> bool:
	var before: Array = [MatchScreen.map_path, MatchScreen.starts.duplicate(), MatchScreen.factions.duplicate()]
	var parts: Array = await _lab(runner)
	var lab = parts[1]
	runner.check(PlaytestSession.dir == MinimapLab.PLAYTESTS, "ML1 the lab's match files its playtest sitting in the lab's own folder, got %s" % PlaytestSession.dir)
	DirAccess.make_dir_recursive_absolute(MinimapLab.PLAYTESTS)
	FileAccess.open(MinimapLab.PLAYTESTS.path_join("left.json"), FileAccess.WRITE).store_string("{}")
	runner.check(lab.map_id() == MinimapLab.maps()[0] and MinimapLab.maps() == MatchSettings.PLAY_MAPS.keys(), "ML1 the lab opens on the first of the shipped maps %s" % [MinimapLab.maps()])
	runner.check(lab.screen() != null and lab.screen().map_size == Vector2(81, 108), "ML1 a match screen runs on Dry Wells, map %s" % [lab.screen().map_size if lab.screen() != null else null])
	runner.check(lab.screen().shown_state.tick >= 30, "ML1 the match is past its settle ticks, tick %d" % lab.screen().shown_state.tick)
	runner.check(_shown(lab, MinimapLab.VARIANTS[0]) and lab.minimap().projection == MapProjection.A, "ML1 the lab opens on today's A")
	runner.check(lab.minimap().camera_rect().has_area(), "ML1 the minimap shows the camera box")
	runner.check(lab.minimap().flashes.size() == 4, "ML1 a flash at each of the four tips, got %d" % lab.minimap().flashes.size())
	runner.check(lab.status_text() == "A (old) · C · grey · keyline · Dry Wells 81x108", "ML1 the status line names variant, marker set, terrain and map: %s" % lab.status_text())
	parts[0].free()
	runner.check([MatchScreen.map_path, MatchScreen.starts, MatchScreen.factions] == before, "ML1 the lab gives the match screen's map, starts and factions back when it closes")
	runner.check(PlaytestSession.dir == parts[2].sessions, "ML1 the playtest folder is the test's scratch folder again, got %s" % PlaytestSession.dir)
	runner.check(not DirAccess.dir_exists_absolute(MinimapLab.PLAYTESTS), "ML1 the lab deletes its playtest folder when it closes")
	parts[2]._end(parts[3])
	return true

func test_tab_steps_the_variants(runner) -> bool:
	var parts: Array = await _lab(runner)
	var lab = parts[1]
	for i in range(1, MinimapLab.VARIANTS.size()):
		lab._input(_key(KEY_TAB))
		var variant: Dictionary = MinimapLab.VARIANTS[i]
		runner.check(lab.variant_index == i and _shown(lab, variant), "ML2 Tab shows %s on the minimap and the preview" % variant.name)
		runner.check(lab.status_text().contains(variant.name), "ML2 the status line names %s" % variant.name)
		runner.check(lab.minimap().flashes.size() == 4, "ML2 %s flashes the four tips again, no more, got %d" % [variant.name, lab.minimap().flashes.size()])
	lab._input(_key(KEY_TAB))
	runner.check(lab.variant_index == 0 and _shown(lab, MinimapLab.VARIANTS[0]), "ML2 Tab wraps to A")
	lab._input(_key(KEY_TAB, true))
	runner.check(lab.variant_index == MinimapLab.VARIANTS.size() - 1, "ML2 Shift+Tab steps back")
	var names: Array = MinimapLab.VARIANTS.map(func(variant: Dictionary) -> String: return variant.name)
	runner.check(names == ["A (old)", "B plain", "B dressed", "C plain", "C dressed"], "ML2 the four variants of the round plus the old A: %s" % [names])
	for i in 3: lab._input(_key(KEY_T))
	runner.check(lab.minimap().flashes.size() == 4, "ML2 T flashes the tips again, four rings after three presses, got %d" % lab.minimap().flashes.size())
	lab.screen()._pause.open()
	lab._input(_key(KEY_TAB))
	lab._input(_key(KEY_BRACKETRIGHT))
	runner.check(lab.variant_index == MinimapLab.VARIANTS.size() - 1 and lab.map_id() == "dry_wells", "ML2 the lab keys rest while the match menu is open")
	_close(parts)
	return true

func test_brackets_step_the_maps(runner) -> bool:
	var parts: Array = await _lab(runner)
	var lab = parts[1]
	lab._input(_key(KEY_TAB))
	lab._input(_key(KEY_TAB))
	var first = lab.screen()
	lab._input(_key(KEY_BRACKETRIGHT))
	await runner.process_frame
	runner.check(lab.map_id() == "broken_crown" and lab.screen() != first and not is_instance_valid(first), "ML3 ] opens the next map in a fresh match screen")
	runner.check(lab.screen().map_size == Vector2(112, 100), "ML3 the new match runs on Broken Crown, map %s" % [lab.screen().map_size])
	runner.check(_shown(lab, MinimapLab.VARIANTS[2]), "ML3 the variant carries over to the next map")
	runner.check(lab.minimap().camera_rect().has_area() and lab.minimap().flashes.size() == 4, "ML3 camera box and tip flashes on the new map")
	lab._input(_key(KEY_BRACKETLEFT))
	lab._input(_key(KEY_BRACKETLEFT))
	await runner.process_frame
	runner.check(lab.map_id() == "ashfall" and lab.map_index == MinimapLab.maps().size() - 1 and lab.screen().map_size == Vector2(194, 187), "ML3 [ wraps from Dry Wells to the last map, index %d" % lab.map_index)
	runner.check(lab.status_text().contains("Ashfall"), "ML3 the status line names the map")
	runner.check(lab.get_child_count() == 2, "ML3 one match screen at a time beside the lab layer, %d children" % lab.get_child_count())
	lab._input(_key(KEY_BRACKETRIGHT))
	await runner.process_frame
	runner.check(lab.map_id() == "dry_wells" and lab.map_index == 0, "ML3 ] wraps from Ashfall to the first map, index %d" % lab.map_index)
	_close(parts)
	return true

func test_lab_seats_face_each_other(runner) -> bool:
	runner.check(MinimapLab.seats("dry_wells") == [1, 2], "ML4 Dry Wells seats 1 and 2, got %s" % [MinimapLab.seats("dry_wells")])
	runner.check(MinimapLab.seats("breakwater") == [1, 3], "ML4 Breakwater seats 1 and the far corner 3, got %s" % [MinimapLab.seats("breakwater")])
	runner.check(MinimapLab.seats("ashfall") == [1, 5], "ML4 Ashfall seats 1 and the far side 5, got %s" % [MinimapLab.seats("ashfall")])
	return true

func test_capture_script_and_shots(runner) -> bool:
	var script: GDScript = load(CAPTURE)
	runner.check(script != null and script.can_instantiate(), "ML5 the capture script parses")
	if script == null: return true
	var shots: Array = script.shots()
	var names := {}
	for shot: Dictionary in shots: names[shot.name] = true
	runner.check(shots.size() == 30 and names.size() == 30, "ML5 five variants on three maps at two scales, 30 unique shots, got %d" % shots.size())
	runner.check(names.has("dry_wells-a-1x") and names.has("breakwater-b-dressed-2x") and names.has("ashfall-c-plain-1x"), "ML5 shot names carry map, variant and scale: %s" % [names.keys().slice(0, 3)])
	var maps := {}
	for shot: Dictionary in shots: maps[shot.map] = true
	runner.check(maps.keys() == ["dry_wells", "breakwater", "ashfall"], "ML5 the round's three maps, got %s" % [maps.keys()])
	for id: String in script.MAPS: runner.check(MinimapLab.maps().has(id), "ML5 %s is a shipped map the lab can open" % id)
	runner.check(shots.all(func(shot: Dictionary) -> bool: return shot.per_side == 0), "ML5 without flags every shot keeps the lab's two facing seats")
	var plain: Dictionary = script.options(PackedStringArray())
	runner.check(plain.tick == MinimapLab.SETTLE_TICKS and not plain.default_only and plain.per_side.is_empty(), "ML6 no flags keep today's tick and every variant: %s" % [plain])
	var night: Dictionary = script.options(PackedStringArray(["--tick=14400", "--default-only", "--per-side=1,2,3"]))
	runner.check(night.tick == 14400 and night.default_only and night.per_side == [1, 2, 3], "ML6 the flags set tick, default look and players per side: %s" % [night])
	for bad: String in ["--tick=soon", "--per-side=1,x", "--per-side=-1", "--wide"]:
		runner.check(script.options(PackedStringArray([bad])).is_empty(), "ML6 %s is refused" % bad)
	var teams: Array = script.shots(true, night.per_side as Array[int])
	var team_names: Array = teams.map(func(shot: Dictionary) -> String: return shot.name)
	runner.check(team_names == ["dry_wells-1v1-default-1x", "dry_wells-1v1-default-2x", "breakwater-2v2-default-1x", "breakwater-2v2-default-2x", "ashfall-3v3-default-1x", "ashfall-3v3-default-2x"], "ML6 one default shot per map and scale, named by scene: %s" % [team_names])
	runner.check(teams.all(func(shot: Dictionary) -> bool: return shot.variant == MinimapLab.default_variant()), "ML6 the default-only shots show the tree's default projection")
	var default: Dictionary = MinimapLab.VARIANTS[MinimapLab.default_variant()]
	runner.check(default.projection == MapProjection.DEFAULT and default.dressed == MapProjection.DRESSED, "ML6 the default variant is %s" % default.name)
	return true

func test_team_seats(runner) -> bool:
	runner.check(MinimapLab.team_seats("dry_wells", 1) == [1, 2], "ML7 a Dry Wells 1v1 seats 1 against 2, got %s" % [MinimapLab.team_seats("dry_wells", 1)])
	runner.check(MinimapLab.team_seats("breakwater", 2) == [1, 4, 3, 2], "ML7 a Breakwater 2v2 seats 1 with its nearest start 4 against 3 and 2, got %s" % [MinimapLab.team_seats("breakwater", 2)])
	runner.check(MinimapLab.team_factions(4) == {1: "usa", 2: "china", 3: "frc", 4: "usa"}, "ML7 the factions cycle over the players")
	var before: Array[int] = MatchScreen.teams.duplicate()
	var parts: Array = await _lab(runner)
	var lab = parts[1]
	lab.per_side = 2
	lab.settle_ticks = 1200
	lab.show_map(MinimapLab.maps().find("breakwater"))
	await runner.process_frame
	runner.check(MatchScreen.starts == [1, 4, 3, 2] and MatchScreen.teams == [1, 1, 2, 2], "ML7 the match screen gets the 2v2's starts and teams, %s %s" % [MatchScreen.starts, MatchScreen.teams])
	runner.check(lab.screen().shown_state.players.size() == 4, "ML7 four players run the settled match, got %d" % lab.screen().shown_state.players.size())
	var third: Array = lab.screen().driver.pump.live().snapshot().buildings.filter(func(building: Dictionary) -> bool: return building.owner == 3)
	runner.check(third.size() > 1, "ML7 player 3 builds past its start by the settle tick, owns %d buildings" % third.size())
	_close(parts)
	Palette.clear_team_colours()
	runner.check(MatchScreen.teams == before, "ML7 the lab gives the match screen's teams back, got %s" % [MatchScreen.teams])
	return true

func test_look_keys(runner) -> bool:
	var parts: Array = await _lab(runner)
	var lab = parts[1]
	var minimap = lab.minimap()
	runner.check([minimap.marker_set, minimap.terrain, minimap.keyline] == ["C", "grey", true], "ML8 the lab opens on the shipped look")
	lab._input(_key(KEY_M))
	lab._input(_key(KEY_G))
	lab._input(_key(KEY_G))
	lab._input(_key(KEY_K))
	runner.check([minimap.marker_set, minimap.terrain, minimap.keyline] == ["A", "sand", false], "ML8 M, G twice and K wrap to A on sand without the keyline, got %s" % [[minimap.marker_set, minimap.terrain, minimap.keyline]])
	runner.check(lab.status_text().contains("A · sand · Dry Wells"), "ML8 the status line names the look: %s" % lab.status_text())
	lab._input(_key(KEY_M, true))
	lab._input(_key(KEY_M, true))
	lab._input(_key(KEY_TAB))
	runner.check(minimap.marker_set == "B'" and minimap.terrain == "sand", "ML8 Shift+M steps back and wraps, and Tab keeps the look, got %s %s" % [minimap.marker_set, minimap.terrain])
	_close(parts)
	return true

func test_round_capture_scenes(runner) -> bool:
	var script: GDScript = load(ROUND_CAPTURE)
	runner.check(script != null and script.can_instantiate(), "ML9 the marker round's capture script parses")
	if script == null: return true
	var methods: Array = script.get_script_method_list().map(func(method: Dictionary) -> String: return method.name)
	var names: Array = script.SCENES.map(func(scene: Dictionary) -> String: return scene.name)
	runner.check(names == ["groups", "mirror", "scattered", "base", "edge", "established", "dense", "teams", "supply", "shore", "flash", "ladder", "among"], "ML9 the rounds' thirteen scenes, got %s" % [names])
	for scene: Dictionary in script.SCENES:
		runner.check(MinimapLab.maps().has(scene.map) and methods.has("_stage_" + scene.name), "ML9 %s stages a shipped map" % scene.name)
		for look: Array in script.looks(scene):
			runner.check(Minimap.MARKER_SETS.has(look[0]) and Minimap.TERRAINS.has(look[1]) and Minimap.BUILDING_STYLES.has(look[3]), "ML9 %s look %s is a minimap set, terrain and building style" % [scene.name, look])
	var teams: Array = script.looks(script.SCENES[7]).map(func(look: Array) -> String: return script.look_slug(look))
	runner.check(teams == ["c-grey-hollow", "c-grey-plate", "c-grey-framed", "c-grey-solid", "c-grey-plate-key"], "ML9 the 3v3 scene: C on grey in the four building styles, plus the plate with the enemy keyline, got %s" % [teams])
	runner.check(script.looks(script.SCENES[0]).size() == 4, "ML9 the open-ground scene shows the four building styles only")
	var supply: Array = script.looks(script.SCENES[8]).map(func(look: Array) -> String: return script.look_slug(look))
	var flash: Array = script.looks(script.SCENES[10]).map(func(look: Array) -> String: return script.look_slug(look))
	runner.check(supply.back() == "c-grey-plate-fog" and flash.back() == "c-grey-plate-ping", "ML10 the plate with the darker fog and with the white attacked marks, got %s %s" % [supply, flash])
	var clips: Array = script.CLIPS.map(func(clip: Dictionary) -> String: return clip.name)
	runner.check(clips == ["cross", "meet", "raid"] and clips.all(func(clip: String) -> bool: return methods.has("_stage_" + clip)), "ML10 three staged clips, got %s" % [clips])
	return true
