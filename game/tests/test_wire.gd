@warning_ignore_start("untyped_declaration")
extends RefCounted

const Fingerprint = preload("res://scripts/net/fingerprint.gd")
const Wire = preload("res://scripts/net/wire.gd")
const Simulation = preload("res://scripts/simulation/simulation.gd")
const COMMAND_TYPES: Array[String] = ["move", "stop", "build", "resume_build", "cancel_build", "produce", "cancel_production", "set_rally", "gather", "attack", "attack_move", "choose_faction", "defence_attack", "ping"]

func cases() -> Array[Callable]:
	return [test_invalid_packed_rules, test_rules_hash_covers_the_tables if OS.has_feature("editor") else test_export_packs_the_fingerprint, test_round_trip_every_command, test_decode_rejects, test_settings_capacity_decodes, test_again_decodes, test_start_request_seats, test_start_seats_ok, test_vectors, test_command_list_matches_simulation]

func _command(type: String, sim: RefCounted) -> Dictionary:
	var command := {"tick": 12, "player": 2, "sequence": 7, "type": type}
	for key in sim._payload_fields(type):
		match key:
			"entity_ids": command[key] = [1, 2, 300]
			"target": command[key] = [14.1, 0.30000000000000004]
			"origin": command[key] = [5, 6]
			"building_kind", "unit_kind": command[key] = "usa_factory"
			"faction": command[key] = "usa"
			_: command[key] = 9
	return command

func test_command_list_matches_simulation(runner) -> bool:
	var sim = Simulation.new()
	for type in COMMAND_TYPES:
		runner.check(not sim._payload_fields(type).is_empty(), "W0 known command " + type)
	runner.check(sim._payload_fields("bogus").is_empty(), "W0 no extra types")
	return true

func test_round_trip_every_command(runner) -> bool:
	var sim = Simulation.new()
	for type in COMMAND_TYPES:
		var message: Dictionary = Wire.tick_message(2, 12, [_command(type, sim)], {"tick": 30, "value": "0123456789abcdef"})
		var decoded: Dictionary = Wire.decode(Wire.encode(message))
		runner.check(decoded.ok and decoded.message == message, "W1 round trip " + type)
		if not decoded.ok: continue
		var command: Dictionary = decoded.message.commands[0]
		for key in ["tick", "player", "sequence"]:
			runner.check(typeof(command[key]) == TYPE_INT, "W1 %s.%s is int" % [type, key])
		runner.check(typeof(decoded.message.seat) == TYPE_INT and typeof(decoded.message.hash.tick) == TYPE_INT, "W1 header ints " + type)
		for key in sim._payload_fields(type):
			if key == "target":
				runner.check(typeof(command.target[0]) == TYPE_FLOAT and command.target[1] == 0.30000000000000004, "W1 target stays float exact")
			elif key.ends_with("_id"):
				runner.check(typeof(command[key]) == TYPE_INT, "W1 %s.%s is int" % [type, key])
			elif key == "entity_ids" or key == "origin":
				for value in command[key]: runner.check(typeof(value) == TYPE_INT, "W1 %s.%s[] is int" % [type, key])
	var no_hash: Dictionary = Wire.tick_message(1, 4, [], null)
	runner.check(not no_hash.has("hash") and Wire.decode(Wire.encode(no_hash)).ok, "W1 hash key omitted when null")
	return true

func test_decode_rejects(runner) -> bool:
	var long_text: String = '{"type":"ping","t":1,"pad":"' + "x".repeat(65536) + '"}'
	var bad := {
		"fractional tick": '{"type":"tick","seat":1,"tick":3.5,"commands":[]}',
		"missing type": '{"seat":1}',
		"not object": '[1]',
		"not json": 'nope',
		"string entity id": '{"type":"tick","seat":1,"tick":1,"commands":[{"type":"stop","entity_ids":["1"]}]}',
		"fractional command int": '{"type":"tick","seat":1,"tick":1,"commands":[{"type":"stop","sequence":1.5}]}',
		"bad hash value": '{"type":"tick","seat":1,"tick":1,"commands":[],"hash":{"tick":30,"value":"XYZ"}}',
		"missing field": '{"type":"welcome","seat":1}',
		"oversize": long_text,
		"huge integer": '{"type":"ping","t":1e300}',
		"non-string reason": '{"type":"error","reason":5}',
		"start without seed": '{"type":"start","seats":[1,2],"delay":4,"settings":{}}',
		"start without settings": '{"type":"start","seats":[1,2],"delay":4,"seed":1}',
		"start settings not object": '{"type":"start","seats":[1,2],"delay":4,"seed":1,"settings":[1]}',
		"fractional seed": '{"type":"start","seats":[1,2],"delay":4,"seed":1.5,"settings":{}}',
		"hello settings not object": '{"type":"hello","protocol":2,"build":"a","match":"","settings":"x"}',
		"settings missing": '{"type":"settings"}',
		"settings not object": '{"type":"settings","settings":[1]}',
		"joined fractional seat": '{"type":"joined","seat":1.5}',
		"welcome match not text": '{"type":"welcome","seat":1,"match":5}',
		"welcome seat 0": '{"type":"welcome","seat":0,"match":"ABC234"}',
		"welcome seat 9": '{"type":"welcome","seat":9,"match":"ABC234"}',
		"welcome settings not object": '{"type":"welcome","seat":1,"match":"ABC234","settings":"x"}',
		"welcome capacity 1": '{"type":"welcome","seat":1,"match":"ABC234","capacity":1,"seats":[1]}',
		"welcome capacity 4": '{"type":"welcome","seat":1,"match":"ABC234","capacity":4,"seats":[1]}',
		"welcome capacity fractional": '{"type":"welcome","seat":1,"match":"ABC234","capacity":2.5,"seats":[1]}',
		"welcome capacity text": '{"type":"welcome","seat":1,"match":"ABC234","capacity":"3","seats":[1]}',
		"welcome seats not array": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":1}',
		"welcome seats fractional": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":[1,1.5]}',
		"welcome seats text": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":["1"]}',
		"welcome seats zero": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":[0,1]}',
		"welcome seats nine": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":[1,9]}',
		"welcome seats duplicate": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":[1,1]}',
		"welcome seats unsorted": '{"type":"welcome","seat":2,"match":"ABC234","capacity":3,"seats":[2,1]}',
		"welcome seats missing self": '{"type":"welcome","seat":3,"match":"ABC234","capacity":3,"seats":[1,2]}',
		"welcome seats over capacity": '{"type":"welcome","seat":1,"match":"ABC234","capacity":2,"seats":[1,2,3]}',
		"welcome seats empty": '{"type":"welcome","seat":1,"match":"ABC234","capacity":3,"seats":[]}',
		"hello capacity 4": '{"type":"hello","protocol":4,"build":"a","match":"","capacity":4}',
		"settings capacity 1": '{"type":"settings","capacity":1,"settings":{}}',
		"settings capacity 4": '{"type":"settings","capacity":4,"settings":{}}',
		"settings capacity fractional": '{"type":"settings","capacity":2.5,"settings":{}}',
		"settings capacity text": '{"type":"settings","capacity":"3","settings":{}}',
		"pick missing": '{"type":"pick"}',
		"pick not object": '{"type":"pick","pick":[1]}',
		"pick fractional seat": '{"type":"pick","seat":1.5,"pick":{}}',
		"again fractional seat": '{"type":"again","seat":1.5}',
		"hello settings null": '{"type":"hello","protocol":2,"build":"a","match":"","settings":null}',
	}
	for name in bad:
		var decoded: Dictionary = Wire.decode(bad[name])
		runner.check(not decoded.ok and not decoded.error.is_empty(), "W2 rejects " + name)
	return true

func test_settings_capacity_decodes(runner) -> bool:
	var decoded: Dictionary = Wire.decode('{"type":"settings","capacity":3.0,"settings":{}}')
	runner.check(decoded.ok and typeof(decoded.message.capacity) == TYPE_INT and decoded.message.capacity == 3, "W5 settings capacity is int")
	runner.check(Wire.decode('{"type":"settings","settings":{}}').ok, "W5 settings without capacity still decode")
	return true

func test_again_decodes(runner) -> bool:
	var seated: Dictionary = Wire.decode('{"type":"again","seat":2}')
	runner.check(seated.ok and typeof(seated.message.seat) == TYPE_INT, "W4 again seat is int")
	runner.check(Wire.decode('{"type":"again"}').ok and Wire.decode('{"type":"over"}').ok, "W4 bare again and over decode")
	return true

func test_start_request_seats(runner) -> bool:
	var decoded: Dictionary = Wire.decode('{"type":"start_request","seats":[1,3.0]}')
	runner.check(decoded.ok and decoded.message.seats == [1, 3] and typeof(decoded.message.seats[1]) == TYPE_INT, "W6 start_request seats decode as ints")
	runner.check(Wire.decode('{"type":"start_request"}').ok, "W6 a protocol 3 start_request without seats still decodes")
	for seats: String in ["[]", "[3,1]", "[1,1]", "[0,1]", "[1,9]", "[1.5]", '"1,3"', "null"]:
		runner.check(not Wire.decode('{"type":"start_request","seats":%s}' % seats).ok, "W6 start_request rejects seats " + seats)
	return true

func test_start_seats_ok(runner) -> bool:
	runner.check(Wire.start_seats_ok([1, 2], 2) and Wire.start_seats_ok([1, 3], 3) and Wire.start_seats_ok([1, 2, 3], 1), "W7 a start with the host and the local seat is accepted")
	for case: Array in [[[1, 1], 1], [[2, 1], 1], [[1, 9], 1], [[2, 3], 2], [[1, 2], 3], [[], 1]]:
		runner.check(not Wire.start_seats_ok(case[0], case[1]), "W7 start seats %s for seat %d are refused" % [case[0], case[1]])
	return true

func test_vectors(runner) -> bool:
	# Exports have no ../protocol next to res://, so CI points the exported suite at the checkout.
	var dir: String = OS.get_environment("WARGRID_VECTORS") if OS.has_environment("WARGRID_VECTORS") else ProjectSettings.globalize_path("res://").path_join("../protocol/vectors")
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	runner.check(files.size() == 60, "W3 vector files found, got %d" % files.size())
	for file in files:
		var vector: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(file)))
		runner.check(vector is Dictionary and vector.has("text"), "W3 vector parses " + file)
		if vector is not Dictionary: continue
		var decoded: Dictionary = Wire.decode(vector.text)
		if vector.get("valid", true):
			runner.check(decoded.ok and _same(decoded.message, vector.message), "W3 vector decodes " + file)
			if decoded.ok:
				for key in Wire._INT_FIELDS.get(decoded.message.type, []):
					runner.check(typeof(decoded.message[key]) == TYPE_INT, "W3 %s.%s is int" % [file, key])
				if decoded.message.type == "start":
					for seat in decoded.message.seats: runner.check(typeof(seat) == TYPE_INT, "W3 start seats are int")
				if decoded.message.has("capacity"): runner.check(typeof(decoded.message.capacity) == TYPE_INT, "W3 %s.capacity is int" % file)
				if decoded.message.type == "welcome" and decoded.message.has("seats"):
					for seat in decoded.message.seats: runner.check(typeof(seat) == TYPE_INT, "W3 %s seats are int" % file)
		else:
			runner.check(not decoded.ok, "W3 vector invalid " + file)
	return true

func _same(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size(): return false
		for key in a:
			if not b.has(key) or not _same(a[key], b[key]): return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size(): return false
		for i in a.size():
			if not _same(a[i], b[i]): return false
		return true
	return a == b

func test_rules_hash_covers_the_tables(runner) -> bool:
	var paths := PackedStringArray()
	runner.check(Fingerprint._collect(Fingerprint.ROOT, paths), "simulation sources readable")
	for name: String in ["usa", "shared"]:
		runner.check(Fingerprint.ROOT.path_join("definitions/%s.gd" % name) in paths, "rules include " + name)
	var value: String = Fingerprint.value()
	paths.reverse()
	runner.check(value.length() == 64 and Fingerprint._hash(paths) == value, "rules are sorted")
	var path: String = "user://rules-%d.txt" % OS.get_process_id()
	var hashes := PackedStringArray()
	for source: String in ["a\n", "a\r\n", "b\n"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(source)
		file.close()
		hashes.append(Fingerprint._hash(PackedStringArray([path])))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	runner.check(hashes[0] == hashes[1] and hashes[0] != hashes[2], "rules ignore line endings and catch edits")
	return true

func test_export_packs_the_fingerprint(runner) -> bool:
	runner.check(FileAccess.file_exists(Fingerprint.FILE) and Fingerprint.value().length() == 64, "export has a rules fingerprint")
	return true

func test_invalid_packed_rules(runner) -> bool:
	for bad: String in ["", "0".repeat(64), "A".repeat(64), "+" + "a".repeat(63), "-" + "1".repeat(63)]:
		runner.check(Fingerprint._packed(bad).is_empty(), "invalid packed rules stop the hello")
	return true
