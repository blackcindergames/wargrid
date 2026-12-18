@warning_ignore_start("untyped_declaration")
extends RefCounted

const Lockstep = preload("res://scripts/net/lockstep.gd")
const SeatSim = preload("res://scripts/net/seat_sim.gd")
const Wire = preload("res://scripts/net/wire.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const ScriptedHuman = preload("res://scripts/simulation/scripted_human.gd")
const SeatFixture = preload("res://tests/seat_fixture.gd")
const COMMAND_TYPES: Array[String] = ["move", "stop", "build", "resume_build", "cancel_build", "produce", "cancel_production", "set_rally", "gather", "attack", "attack_move", "defence_attack", "ping"]

class Client extends RefCounted:
	var seat: int
	var sim: RefCounted
	var ls: RefCounted
	var seat_sim: RefCounted
	var behavior: Callable = func(_c) -> void: pass
	var hook: Callable = func(_c, _tick: int) -> void: pass
	var inbox: Array = []
	var last_due: int = 0
	var target: int = 1 << 30
	var results: Array = []
	var sent: Array[String] = []

# Records what the full frame refused, so a test can look for the same order later.
class DropSpy extends RefCounted:
	var inner: RefCounted
	var dropped: Array[Dictionary] = []

	func _init(seat_sim: RefCounted) -> void:
		inner = seat_sim

	func issue_command(command: Dictionary) -> Dictionary:
		var result: Dictionary = inner.issue_command(command)
		if result.error == "too many orders": dropped.append(command.duplicate(true))
		return result

	func snapshot() -> Dictionary:
		return inner.snapshot()

	func tick() -> int:
		return inner.tick()

	func map_data() -> Dictionary:
		return inner.map_data()

	func simulation() -> RefCounted:
		return inner.simulation()

class Net extends RefCounted:
	var clients: Array[Client] = []
	var now: int = 0
	var max_delay: int = 0
	var rng := RandomNumberGenerator.new()

	func add(seat: int, _controller_seat_two: String, clock: Callable = Time.get_ticks_usec, seats: Array[int] = [1, 2], sim: RefCounted = null, allowed: Dictionary = {}) -> Client:
		var c := Client.new()
		c.seat = seat
		c.sim = sim if sim != null else Skirmish.create(true, "human")
		c.ls = Lockstep.new(seat, seats, 4, 30, clock, allowed)
		c.seat_sim = SeatSim.new(c.sim, c.ls)
		clients.append(c)
		return c

	func connect_all() -> void:
		for c in clients:
			c.ls.send = func(text: String) -> void:
				c.sent.append(text)
				for other in clients:
					if other == c: continue
					other.last_due = maxi(other.last_due, now + (rng.randi_range(0, max_delay) if max_delay > 0 else 0))
					other.inbox.append([other.last_due, text])
			c.ls.start(c.sim.snapshot())

	func run(max_iterations: int = 100000) -> void:
		for i in max_iterations:
			var active: bool = false
			for c in clients:
				while not c.inbox.is_empty() and c.inbox[0][0] <= now:
					c.ls.receive(c.inbox.pop_front()[1])
				if c.ls.status().begins_with("ended") or c.sim.tick() >= c.target: continue
				active = true
				var tick: int = c.sim.tick()
				if c.ls.can_step(tick):
					c.behavior.call(c)
					c.hook.call(c, tick)
				if c.ls.advance(c.sim):
					var after: int = c.sim.tick()
					c.ls.finish_tick(after, c.sim.snapshot() if c.ls.wants_snapshot(after) else null)
					c.results.append(c.sim.snapshot().command_results)
			now += 1
			if not active: break
		for c in clients:
			c.ls.send = Callable()
			c.behavior = Callable()
			c.hook = Callable()

func _pair(_runner, max_delay: int = 0) -> Net:
	var net := Net.new()
	net.max_delay = max_delay
	net.rng.seed = 5
	net.add(1, "human")
	net.add(2, "human")
	return net

func cases() -> Array[Callable]:
	return [test_digest_windows, test_digest_classifies_an_input_divergence, test_delay_and_prefill, test_two_clients_equal_hashes, test_own_command_uses_wire_form, test_cross_seat_same_tick, test_many_commands_one_tick, test_desync_detected, test_left_after_tick, test_protocol_errors, test_latency_samples, test_left_with_missing_packets, test_rejections_reported, test_submit_before_start, test_relay_lost_keeps_earlier_end, test_left_before_start, test_hash_ring_names_injected_tick, test_hash_ring_shape, test_hash_ring_outside_snapshot, test_tick_hash_matches_ring_row, test_tick_hash_reads_do_not_change_outcome, test_received_any, test_guest_buffers_host_frames_before_its_start, test_session_handler, test_for_start, test_match_stats_mirror_and_replay, test_opponent_left, test_opponent_left_two_seats_only, test_left_on_normal_end_tick, test_pending_frame_cap, test_own_frame_checked, test_pal_two_leaves_never_hang, test_pal_same_after_tick_ends, test_pal_arrival_order_irrelevant, test_pal_undefeated_first_ends, test_pal_repeated_left_protocol_error, test_pal_hash_tick_after_play_on, test_pal_no_fact_ends, test_pal_alive_leave_ends, test_pal_before_start_ends, test_pal_leave_during_setup_ends, test_pal_bot_players_play_on, test_pal_removed_in_step_a_plays_on, test_pal_build_site_at_a_ends, test_pal_refused_build_at_a_plays_on, test_pal_cancel_last_site_at_a_plays_on, test_pal_other_commands_keep_verdict, test_pal_frc_hole_counts_ends, test_pal_match_end_at_a_is_normal, test_for_start_allowed_from_settings, test_host_frame_carries_bot_commands, test_guest_command_for_bot_ends_bad_stamp, test_host_leave_frame_with_bot_orders, test_guest_leave_tick_bot_order_applies, test_submit_refuses_player_not_allowed, test_bot_sequences_rise, test_bot_submit_times_erased, test_bot_refusal_never_reaches_host_answers, test_bot_commands_not_in_latency, test_defeated_host_leave_ends_while_bots_live, test_two_seat_bots_guest_leave_no_opponent_left, test_seat_sim_submits_as_command_player, test_seat_sim_validates_at_issue_time, test_seat_sim_full_frame_refusal_recovers, test_sb6_null_state_at_hash_tick]

func test_seat_sim_validates_at_issue_time(runner) -> bool:
	var net := _quad_net([40, 40])
	var host: Client = net.clients[0]
	var guest: Client = net.clients[1]
	var refused: Dictionary = host.seat_sim.issue_command({"type": "cancel_build", "building_id": 99999, "player": 3})
	runner.check(not refused.ok and refused.error == "Missing owned foundation" and host.ls._queue.is_empty(), "L22 an order the sim would refuse returns the sim's error and queues nothing (%s, %d queued)" % [refused, host.ls._queue.size()])
	var order: Dictionary = _bot_order(host, 3)
	order.player = 3
	var stranger: Dictionary = guest.seat_sim.issue_command(order)
	runner.check(not stranger.ok and stranger.error != "too many orders" and guest.ls._queue.is_empty(), "L22 an order for another seat's player has its own wording, got '%s'" % stranger.error)
	var bare: Dictionary = host.seat_sim.issue_command(_bot_order(host, 1))
	runner.check(bare.ok and host.ls._queue.size() == 1 and host.ls._queue[0].player == 1, "L22 an unstamped order without a player is the seat's own and accepted, got %s" % [bare])
	for c: Client in net.clients: c.ls.send = Callable()
	return true

func test_seat_sim_full_frame_refusal_recovers(runner) -> bool:
	var net := _quad_net([90, 90])
	var host: Client = net.clients[0]
	host.ls._queue_bytes = Wire.MAX_FRAME_BYTES
	var full: Dictionary = host.seat_sim.issue_command({"type": "cancel_build", "building_id": 99999, "player": 3})
	runner.check(full.error == "Missing owned foundation", "L22 an invalid order gets the sim's error, not the full-frame one, got '%s'" % full.error)
	host.ls._queue_bytes = 0
	var spy := DropSpy.new(host.seat_sim)
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 33: c.ls._queue_bytes = Wire.MAX_FRAME_BYTES
		if tick == 33: Skirmish.issue_opponents(spy, [3])
		if tick == 63: Skirmish.issue_opponents(c.seat_sim, [3])
	net.run()
	var later: Array = host.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == 3)
	var ticks: Array = later.map(func(m: Dictionary) -> int: return m.tick)
	runner.check(not spy.dropped.is_empty() and not ticks.is_empty() and ticks.min() > 38, "L22 fixture: the full frame dropped the bot's orders (%d) and none landed before tick 39 (ticks %s)" % [spy.dropped.size(), ticks])
	for order: Dictionary in spy.dropped:
		runner.check(later.any(func(m: Dictionary) -> bool: return m.type == order.type and m.get("entity_ids", []) == order.get("entity_ids", [])), "L22 the dropped %s for %s is sent at the bot's next decision" % [order.type, order.get("entity_ids", [])])
	return true

func _scripts(net: Net) -> void:
	net.clients[0].behavior = func(c) -> void: ScriptedHuman.issue(c.seat_sim)
	net.clients[1].behavior = func(c) -> void: Skirmish.issue_opponent(c.seat_sim, 2)

func _move(entity: int = 1) -> Dictionary:
	return {"type": "move", "entity_ids": [entity], "target": [10.5, 10.5]}

func test_delay_and_prefill(runner) -> bool:
	var sim = Skirmish.create(true, "human")
	var seats: Array[int] = [1, 2]
	var ls = Lockstep.new(1, seats)
	ls.start(sim.snapshot())
	for tick in range(4):
		var stepped: bool = ls.advance(sim)
		runner.check(stepped, "L1 prefilled tick %d steps without a peer packet" % tick)
		if stepped: ls.finish_tick(sim.tick(), null)
	runner.check(not ls.advance(sim) and ls.status() == "waiting" and ls.waiting_for() == [2] and sim.tick() == 4, "L1 tick 4 waits for seat 2")
	var net := _pair(runner)
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 10 and c.seat == 1: c.ls.submit({"type": "stop", "entity_ids": [1]})
	net.clients[0].target = 20
	net.clients[1].target = 20
	net.connect_all()
	net.run()
	for c in net.clients:
		var at_15: Array = []
		for tick_results in c.results:
			for r in tick_results:
				if r.tick == 15 and r.ok and r.sequence == 0 and r.player == 1: at_15.append(r)
		runner.check(at_15.size() == 1 and c.sim.tick() == 20 and c.ls.status() == "running", "L1 seat %d: command from tick 10 accepted in the step at tick 15" % c.seat)
	return true

func test_two_clients_equal_hashes(runner) -> bool:
	var net := _pair(runner, 6)
	_scripts(net)
	for c in net.clients: c.target = 1800
	net.connect_all()
	net.run()
	var a: Client = net.clients[0]
	var b: Client = net.clients[1]
	runner.check(a.sim.tick() == 1800 and b.sim.tick() == 1800, "L2 both reach tick 1800")
	runner.check(a.ls.hash_rows() == b.ls.hash_rows() and a.ls.hash_rows().size() == 61, "L2 hash rows equal")
	runner.check(a.ls.command_log() == b.ls.command_log() and a.ls.command_log().size() > 10, "L2 command logs equal")
	var oracle = Skirmish.create(true, "human")
	var rows := PackedStringArray()
	var log_rows: Array = a.ls.command_log().duplicate()
	for tick in range(1801):
		if tick % 30 == 0: rows.append("%d\t%s" % [tick, StateHash.digest(oracle.snapshot())])
		if tick == 1800: break
		while not log_rows.is_empty() and log_rows[0].tick == tick: oracle.issue_command(log_rows.pop_front())
		oracle.step()
	runner.check(rows == a.ls.hash_rows(), "L2 single-process replay of the command log matches")
	return true

func test_own_command_uses_wire_form(runner) -> bool:
	var net := _pair(runner)
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 3: c.ls.submit({"type": "move", "entity_ids": [1], "target": [0.1 + 0.2, 3]})
	for c in net.clients: c.target = 12
	net.connect_all()
	net.run()
	var log_rows: Array = net.clients[0].ls.command_log().filter(func(m: Dictionary) -> bool: return m.type == "move")
	runner.check(log_rows.size() == 1 and typeof(log_rows[0].tick) == TYPE_INT and typeof(log_rows[0].entity_ids[0]) == TYPE_INT, "L3 applied command has int fields")
	runner.check(log_rows.size() == 1 and log_rows[0].target[0] == 0.30000000000000004, "L3 target keeps full precision")
	var sent: Dictionary = Wire.decode(net.clients[0].sent.filter(func(t: String) -> bool: return t.contains('"move"'))[0]).message
	runner.check(sent.commands[0] == log_rows[0], "L3 applied equals decoded sent form")
	runner.check(typeof(log_rows[0].target[1]) == TYPE_FLOAT, "L3 integral target stays float after the wire")
	return true

func _own(state: Dictionary, owner: int) -> Dictionary:
	var units: Array = state.entities.filter(func(u: Dictionary) -> bool: return u.owner == owner and u.combat != null)
	var builder: int = 1
	for u in state.entities:
		if u.owner == owner and u.kind == "usa_builder": builder = u.id
	var buildings: Array = state.buildings.filter(func(b: Dictionary) -> bool: return b.owner == owner)
	var enemy: Array = state.entities.filter(func(u: Dictionary) -> bool: return u.owner != owner and u.combat != null)
	var enemy_buildings: Array = state.buildings.filter(func(b: Dictionary) -> bool: return b.owner != owner)
	var enemy_target: int = enemy[0].id if not enemy.is_empty() else (enemy_buildings[0].id if not enemy_buildings.is_empty() else 1)
	var ids: Array = units.map(func(u: Dictionary) -> int: return u.id)
	if ids.is_empty(): ids = [builder]
	var barracks: Array = buildings.filter(func(b: Dictionary) -> bool: return b.kind == "usa_barracks")
	var incomplete: Array = buildings.filter(func(b: Dictionary) -> bool: return not b.completed)
	var any_building: int = buildings[0].id if not buildings.is_empty() else 1
	return {"ids": ids, "builder": builder, "producer": barracks[0].id if not barracks.is_empty() else any_building, "any": any_building, "cancel": incomplete[0].id if not incomplete.is_empty() else any_building, "enemy": enemy_target, "source": state.sources[0].id, "owner": owner, "buildings": buildings.size()}

func _make(type: String, o: Dictionary) -> Dictionary:
	match type:
		"move": return {"type": type, "entity_ids": o.ids, "target": [20.5, 14.5]}
		"stop": return {"type": type, "entity_ids": o.ids}
		"build": return {"type": type, "builder_id": o.builder, "building_kind": "usa_power_plant", "origin": [20 + o.owner, 2]}
		"resume_build": return {"type": type, "builder_id": o.builder, "building_id": o.cancel}
		"cancel_build": return {"type": type, "building_id": o.cancel}
		"produce": return {"type": type, "building_id": o.producer, "unit_kind": "usa_rifle_infantry"}
		"cancel_production": return {"type": type, "building_id": o.producer, "production_id": 1}
		"set_rally": return {"type": type, "building_id": o.producer, "target": [18.5, 14.5]}
		"gather": return {"type": type, "entity_ids": [o.builder], "source_id": o.source}
		"attack": return {"type": type, "entity_ids": o.ids, "target_id": o.enemy}
		"ping": return {"type": type, "target": [22.5, 14.5]}
	return {"type": "attack_move", "entity_ids": o.ids, "target": [24.5, 14.5]}

func test_cross_seat_same_tick(runner) -> bool:
	var start_tick: int = 1500
	var net := _pair(runner, 3)
	_scripts(net)
	for c in net.clients:
		c.target = start_tick + 132 + 20
		c.hook = func(client, tick: int) -> void:
			var index: int = tick - start_tick
			if index < 0 or index >= 132: return
			@warning_ignore("integer_division")
			var type: String = COMMAND_TYPES[index / 11] if client.seat == 1 else COMMAND_TYPES[index % 11]
			# Its own row after the 11 x 11 matrix: seat 1 pings beside each of seat 2's commands.
			if index >= 121 and client.seat == 1: type = "ping"
			client.ls.submit(_make(type, _own(client.sim.snapshot(), client.seat)))
	net.connect_all()
	net.run()
	var a: Client = net.clients[0]
	var b: Client = net.clients[1]
	runner.check(a.sim.tick() == b.sim.tick() and a.sim.tick() >= start_tick + 152, "L4 both clients ran through every pair")
	runner.check(a.ls.hash_rows() == b.ls.hash_rows(), "L4 hash rows equal across all 121 same-tick pairs")
	runner.check(a.results == b.results, "L4 command results equal on both clients every tick")
	runner.check(a.ls.command_log() == b.ls.command_log(), "L4 applied commands equal")
	runner.check(a.ls.command_log().filter(func(command: Dictionary) -> bool: return command.type == "ping").size() == 11, "L4 the ping row sent one ping beside each command")
	runner.check(_own(a.sim.snapshot(), 1).buildings >= 3, "L4 world was built up enough for building commands")
	var accepted: int = 0
	for tick_results in a.results:
		for r in tick_results:
			if r.ok: accepted += 1
	runner.check(accepted > 60, "L4 many cross-seat commands were actually accepted (%d)" % accepted)
	return true

func test_many_commands_one_tick(runner) -> bool:
	var net := _pair(runner, 2)
	var ids: Array = []
	for c in net.clients:
		ids = []
		for y in range(16, 32):
			for x in range(0, 24):
				var id: int = c.sim.spawn(1, Vector2(x + 0.5, y + 0.5), "usa_rifle_infantry")
				if id > 0 and ids.size() < 300: ids.append(id)
	runner.check(ids.size() == 300, "L5 300 units spawned")
	var sender: Client = net.clients[0]
	sender.hook = func(c, tick: int) -> void:
		if tick != 10: return
		for i in 50: c.ls.submit({"type": "stop", "entity_ids": [1]})
		c.ls.submit({"type": "move", "entity_ids": ids, "target": [10.5, 10.5]})
	for c in net.clients: c.target = 30
	net.connect_all()
	net.run()
	var b: Client = net.clients[1]
	var applied: Array = b.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == 1)
	var sequences: Array = applied.map(func(m: Dictionary) -> int: return m.sequence)
	runner.check(sequences == range(51), "L5 51 commands applied in sequence order on the peer")
	runner.check(applied.size() == 51 and applied[50].entity_ids.size() == 300, "L5 300-id move intact")
	runner.check(sender.ls.command_log() == b.ls.command_log() and sender.results == b.results, "L5 both clients applied identically")
	var largest: int = 0
	for text in sender.sent: largest = maxi(largest, text.to_utf8_buffer().size())
	runner.check(largest > 3000 and largest < 65536, "L5 largest frame %d bytes below cap" % largest)
	return true

func test_desync_detected(runner) -> bool:
	var net := _pair(runner, 2)
	_scripts(net)
	for c in net.clients: c.target = 200
	net.clients[1].hook = func(c, tick: int) -> void:
		if tick == 40: c.sim._players[2].credits += 1
	net.connect_all()
	net.run()
	for c in net.clients:
		runner.check(c.ls.status() == "ended_desync", "L6 seat %d ended_desync" % c.seat)
		var report: Dictionary = c.ls.desync_report()
		runner.check(report.get("divergence") == {"class": "state", "lanes": ["players"]}, "credits differ only in players")
		runner.check(report.tick == 60 and report.snapshot.tick == 60, "L6 seat %d report is for hash tick 60" % c.seat)
	runner.check(net.clients[0].ls.command_log() == net.clients[1].ls.command_log(), "L6 report command logs equal")
	runner.check(net.clients[0].ls.desync_report().hash_rows.size() == 3, "L6 hash rows 0, 30, 60")
	var rings: Array = net.clients.map(func(c) -> Array: return c.ls.desync_report(c.sim).hash_ring)
	var first_diff: int = -1
	for i in mini(rings[0].size(), rings[1].size()):
		if rings[0][i] != rings[1][i]:
			first_diff = int(rings[0][i].split("\t")[0])
			break
	runner.check(first_diff == 41, "L6 rings first differ at tick %d (want 41)" % first_diff)
	return true

func test_left_after_tick(runner) -> bool:
	var net := _pair(runner)
	net.clients[1].target = 16
	net.connect_all()
	net.clients[0].inbox.append([0, Wire.encode({"type": "left", "seat": 2, "after_tick": 20})])
	net.run()
	var a: Client = net.clients[0]
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 2 and a.sim.tick() == 21, "L7 stepped to 21 then ended_left")
	return true

func _fresh():
	var sim = Skirmish.create(true, "human")
	var seats: Array[int] = [1, 2]
	var ls = Lockstep.new(1, seats)
	ls.start(sim.snapshot())
	return [sim, ls]

func _tick_frame(seat: int, tick: int, commands: Array = []) -> String:
	return Wire.encode(Wire.tick_message(seat, tick, commands, null))

func test_protocol_errors(runner) -> bool:
	var bad := {
		"duplicate tick": [_tick_frame(2, 4), _tick_frame(2, 4)],
		"skipped tick": [_tick_frame(2, 5)],
		"already stepped tick": [_tick_frame(2, 4), _tick_frame(2, 3)],
		"command player mismatch": [_tick_frame(2, 4, [{"type": "stop", "tick": 4, "player": 1, "sequence": 0, "entity_ids": [1]}])],
		"command without player": [_tick_frame(2, 4, [{"type": "stop", "tick": 4, "sequence": 0, "entity_ids": [1]}])],
		"command tick mismatch": [_tick_frame(2, 4, [{"type": "stop", "tick": 9, "player": 2, "sequence": 0, "entity_ids": [1]}])],
		"own seat": [_tick_frame(1, 4)],
		"runaway queue": range(4, 4 + Lockstep.MAX_QUEUED_TICKS).map(func(tick: int) -> String: return _tick_frame(2, tick)),
		"unknown message type": ['{"type":"nope"}'],
		"garbage": ["not json"],
		"unexpected welcome": ['{"type":"welcome","seat":1,"match":"ABC234"}'],
	}
	for name in bad:
		var pair = _fresh()
		for frame in bad[name]: pair[1].receive(frame)
		runner.check(pair[1].status() == "ended_protocol", "L8 %s ends protocol" % name)
		runner.check(not pair[1].advance(pair[0]) and pair[0].tick() == 0, "L8 %s: no step" % name)
	var pair = _fresh()
	pair[1].receive('{"type":"error","reason":"match full"}')
	runner.check(pair[1].status() == "ended_relay" and pair[1].end_reason() == "match full", "L8 relay error keeps its reason")
	return true

func test_latency_samples(runner) -> bool:
	var clock_value: Array = [0]
	var clock := func() -> int: return clock_value[0]
	var net := Net.new()
	net.add(1, "human", clock)
	net.add(2, "human", clock)
	for c in net.clients:
		c.target = 40
		c.hook = func(client, tick: int) -> void:
			if client.seat == 1 and tick == 10: client.ls.submit(_move())
	net.connect_all()
	# one clock step per loop iteration; both clients advance once per iteration
	for c in net.clients:
		var inner: Callable = c.hook
		c.hook = func(client, tick: int) -> void:
			if client.seat == 1: clock_value[0] = tick * 33333
			inner.call(client, tick)
	net.run()
	var samples: PackedInt64Array = net.clients[0].ls.latency_samples()
	runner.check(samples.size() == 1 and samples[0] == 5 * 33333, "L9 latency sample is 5 ticks (%s)" % str(samples))
	return true

func test_left_with_missing_packets(runner) -> bool:
	var net := _pair(runner)
	net.clients[1].target = 16
	net.connect_all()
	net.clients[0].inbox.append([0, Wire.encode({"type": "left", "seat": 2, "after_tick": 40})])
	net.run()
	var a: Client = net.clients[0]
	runner.check(a.ls.status() == "ended_left" and a.sim.tick() == 21, "L10 a never-delivered packet ends the match instead of hanging (tick %d)" % a.sim.tick())
	return true

func test_rejections_reported(runner) -> bool:
	var net := _pair(runner)
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 3: c.ls.submit({"type": "move", "entity_ids": [2], "target": [10.5, 10.5]})
	for c in net.clients: c.target = 12
	net.connect_all()
	net.run()
	var rejected: Array = net.clients[0].ls.rejections()
	runner.check(rejected.size() == 1 and rejected[0].sequence == 0 and not rejected[0].error.is_empty(), "L11 own rejected command is reported with its error")
	runner.check(net.clients[1].ls.rejections().is_empty(), "L11 peer commands are not reported as own rejections")
	return true

func test_submit_before_start(runner) -> bool:
	var sim = Skirmish.create(true, "human")
	var seats: Array[int] = [2, 1]
	var ls = Lockstep.new(1, seats)
	ls.submit({"type": "stop", "entity_ids": [1]})
	ls.start(sim.snapshot())
	runner.check(ls.wants_snapshot(30) and not ls.wants_snapshot(31), "L12 wants_snapshot follows hash_interval")
	runner.check(ls.waiting_for_tick(4) == [2], "L12 seat order does not matter")
	return true

func test_relay_lost_keeps_earlier_end(runner) -> bool:
	var seats: Array[int] = [1, 2]
	var ls = Lockstep.new(1, seats)
	ls.receive(Wire.encode({"type": "error", "reason": "build mismatch"}))
	ls.set_relay_lost()
	runner.check(ls.status() == "ended_relay" and ls.end_reason() == "build mismatch", "L13 socket close after an error keeps the error reason")
	var other = Lockstep.new(1, seats)
	other.set_relay_lost()
	runner.check(other.status() == "ended_relay" and other.end_reason() == "connection to relay lost", "L13 close on a running match reports relay lost")
	return true

func test_left_before_start(runner) -> bool:
	var early: Array = _fresh()
	runner.check(not early[1].left_before_start(), "L14 no left, not before the start")
	early[1].receive('{"type":"left","seat":2,"after_tick":3}')
	runner.check(early[1].left_before_start(), "L14 after_tick 3 with delay 4 is before the start")
	var edge: Array = _fresh()
	edge[1].receive('{"type":"left","seat":2,"after_tick":4}')
	runner.check(not edge[1].left_before_start(), "L14 after_tick 4 with delay 4 is not before the start")
	return true

func _ring_world(ticks: int) -> RefCounted:
	var sim = Skirmish.create(true, "ai")
	for i in ticks:
		Skirmish.issue_opponents(sim, [1, 2])
		sim.step()
	return sim

func _enqueue_unit(sim: RefCounted) -> void:
	for building: Dictionary in sim._buildings.values():
		if building.completed and building.queue.is_empty() and building.kind == "usa_command_center":
			building.queue.append({"id": sim._next_production_id, "kind": "usa_builder", "paid_cost": 0, "work": 0})
			sim._next_production_id += 1
			return

func _first_with(items: Dictionary, field: String) -> Dictionary:
	for item: Dictionary in items.values():
		if item.has(field) and not (item[field] is Array and item[field].is_empty()): return item
	return {}

func _ring_mutations() -> Dictionary:
	return {
		"unit position by 1e-9": func(s) -> bool: s._entities.values()[0].position[0] += 1e-9; return true,
		"unit hp": func(s) -> bool: s._entities.values()[0].hp -= 1; return true,
		"unit owner": func(s) -> bool: s._entities.values()[0].owner = 3 - s._entities.values()[0].owner; return true,
		"building hp": func(s) -> bool: s._buildings.values()[0].hp -= 1; return true,
		"building work": func(s) -> bool: s._buildings.values()[0].work += 1; return true,
		"production head work": func(s) -> bool:
			var building: Dictionary = _first_with(s._buildings, "queue")
			if building.is_empty(): return false
			building.queue[0].work += 1
			return true,
		"source boxes": func(s) -> bool: s._sources.values()[0].boxes -= 1; return true,
		"player credits": func(s) -> bool: s._players[2].credits += 1; return true,
		"rng": func(s) -> bool: s._rng ^= 1; return true,
	}

func test_hash_ring_names_injected_tick(runner) -> bool:
	var mutations: Dictionary = _ring_mutations()
	for name: String in mutations:
		var a = _ring_world(50)
		var b = _ring_world(50)
		_enqueue_unit(a)
		_enqueue_unit(b)
		runner.check(mutations[name].call(b), "HR1 %s: something to mutate at tick 50" % name)
		for i in 10:
			Skirmish.issue_opponents(a, [1, 2])
			Skirmish.issue_opponents(b, [1, 2])
			a.step()
			b.step()
		var ra: PackedStringArray = a.hash_ring()
		var rb: PackedStringArray = b.hash_ring()
		runner.check(ra.size() == 60 and rb.size() == 60 and ra.slice(0, 50) == rb.slice(0, 50) and ra[50] != rb[50], "HR1 %s change at tick 50 shows first at ring row 51" % name)
	return true

func test_hash_ring_shape(runner) -> bool:
	var a = _ring_world(100)
	var b = _ring_world(100)
	var rows: PackedStringArray = a.hash_ring()
	var pattern := RegEx.create_from_string("^\\d+\t[0-9a-f]{16}$")
	var ordered: bool = rows.size() == 64
	for i in rows.size():
		ordered = ordered and rows[i].get_slice("\t", 0) == str(37 + i) and pattern.search(rows[i]) != null
	runner.check(ordered, "HR2 ring holds the last 64 ticks, oldest first")
	runner.check(rows == b.hash_ring(), "HR2 identical sims give identical rings")
	var short: PackedStringArray = _ring_world(10).hash_ring()
	runner.check(short.size() == 10 and short[0].begins_with("1\t") and short[9].begins_with("10\t"), "HR2 a young sim holds rows 1..10")
	return true

func test_tick_hash_matches_ring_row(runner) -> bool:
	var sim = Skirmish.create(true, "ai")
	runner.check(sim.has_method("tick_hash"), "TH1 the simulation has a public tick_hash")
	if not sim.has_method("tick_hash"): return true
	var pattern := RegEx.create_from_string("^[0-9a-f]{16}$")
	var equal: int = 0
	for i in 90:
		Skirmish.issue_opponents(sim, [1, 2])
		sim.step()
		if (i + 1) % 30 == 0 and sim.tick_hash() == sim.hash_ring()[-1].get_slice("\t", 1) and pattern.search(sim.tick_hash()) != null: equal += 1
	runner.check(equal == 3, "TH1 tick_hash equals the newest ring row's hash at ticks 30, 60 and 90 (%d of 3)" % equal)
	sim.set_hash_ring(false)
	sim.step()
	runner.check(pattern.search(sim.tick_hash()) != null and sim.hash_ring().is_empty(), "TH1 tick_hash works with the ring off")
	return true

func test_tick_hash_reads_do_not_change_outcome(runner) -> bool:
	var asked = Skirmish.create(true, "ai")
	var quiet = Skirmish.create(true, "ai")
	asked.set_hash_ring(false)
	quiet.set_hash_ring(false)
	if not asked.has_method("tick_hash"):
		runner.check(false, "TH2 the simulation has a public tick_hash")
		return true
	for i in 300:
		Skirmish.issue_opponents(asked, [1, 2])
		Skirmish.issue_opponents(quiet, [1, 2])
		asked.step()
		quiet.step()
		if (i + 1) % 30 == 0: asked.tick_hash()
	runner.check(asked.tick() == 300 and StateHash.digest(asked.snapshot()) == StateHash.digest(quiet.snapshot()), "TH2 reading tick_hash every 30 ticks leaves the 300-tick digest unchanged")
	return true

func test_hash_ring_outside_snapshot(runner) -> bool:
	var a = _ring_world(70)
	var b = _ring_world(70)
	a.hash_ring()
	var digests: Array = []
	for row: String in a.hash_ring(): digests.append(row.get_slice("\t", 1))
	var found: Array = []
	_ring_values_in(a.snapshot(), digests, found)
	runner.check(found.is_empty(), "HR3 the ring is not state: no ring digest anywhere in the snapshot (found %s)" % str(found))
	runner.check(StateHash.digest(a.snapshot()) == StateHash.digest(b.snapshot()), "HR3 digest equal with rings computed")
	return true

func _ring_values_in(value, digests: Array, found: Array) -> void:
	if value is Dictionary:
		for key in value: _ring_values_in(value[key], digests, found)
	elif value is Array or (typeof(value) >= TYPE_PACKED_BYTE_ARRAY and typeof(value) <= TYPE_PACKED_VECTOR4_ARRAY):
		for item in value: _ring_values_in(item, digests, found)
	elif value is int and "%08x%08x" % [(value >> 32) & StateHash.MASK, value & StateHash.MASK] in digests:
		found.append(value)
	elif value is String and digests.any(func(d: String) -> bool: return d in value):
		found.append(value)

func test_received_any(runner) -> bool:
	var pair = _fresh()
	runner.check(not pair[1].received_any(), "L9 false after start")
	pair[1].finish_tick(1, pair[0].snapshot())
	runner.check(not pair[1].received_any(), "L9 false after own tick")
	pair[1].receive(_tick_frame(2, 4))
	runner.check(pair[1].received_any(), "L9 true after a peer tick")
	return true

func test_guest_buffers_host_frames_before_its_start(runner) -> bool:
	var host_sim = Skirmish.create(true, "human")
	var guest_sim = Skirmish.create(true, "human")
	var seats: Array[int] = [1, 2]
	var host = Lockstep.new(1, seats)
	var guest = Lockstep.new(2, seats)
	var host_frames: Array[String] = []
	var guest_frames: Array[String] = []
	host.send = func(text: String) -> void: host_frames.append(text)
	guest.send = func(text: String) -> void: guest_frames.append(text)
	host.submit({"type": "choose_faction", "faction": "usa"})
	guest.submit({"type": "choose_faction", "faction": "usa"})
	host.start(host_sim.snapshot())
	while host.advance(host_sim): host.finish_tick(host_sim.tick(), null)
	runner.check(host_sim.tick() == 4 and host_frames.size() == 5 and host.waiting_for() == [2], "L9b host alone runs the input delay, sends ticks 4 to 8 (the relay lead bound), then waits for the guest")
	for text: String in host_frames: guest.receive(text)
	host_frames.clear()
	runner.check(guest.received_any() and guest.status() == "running" and guest_frames.is_empty(), "L9b guest holds the host's ticks 4 to 8 before its own start and sends nothing")
	guest.start(guest_sim.snapshot())
	for i in 20000:
		for text: String in host_frames: guest.receive(text)
		for text: String in guest_frames: host.receive(text)
		host_frames.clear()
		guest_frames.clear()
		var progressed: bool = false
		for pair: Array in [[host, host_sim], [guest, guest_sim]]:
			if pair[1].tick() < 300 and pair[0].advance(pair[1]):
				pair[0].finish_tick(pair[1].tick(), pair[1].snapshot() if pair[0].wants_snapshot(pair[1].tick()) else null)
				progressed = true
		if not progressed: break
	runner.check(host_sim.tick() == 300 and guest_sim.tick() == 300 and host.status() == "running" and guest.status() == "running", "L9b both reach tick 300 after the late start")
	runner.check(host.hash_rows().size() > 1 and host.hash_rows() == guest.hash_rows(), "L9b hash rows equal")
	runner.check(host_sim.snapshot().match.status == "ongoing" and guest_sim.snapshot().match.status == "ongoing", "L9b both factions chosen")
	return true

func test_session_handler(runner) -> bool:
	var again := '{"type":"again","seat":2}'
	var start := '{"type":"start","seats":[1,2],"delay":4,"seed":1,"settings":{}}'
	var seen: Array = []
	var pair = _fresh()
	pair[1].session_handler = func(message: Dictionary) -> bool:
		seen.append(message)
		return true
	pair[1].receive(again)
	runner.check(seen == [{"type": "again", "seat": 2}] and pair[1].status() == "running", "L10 handled again is dropped")
	pair[1].receive(_tick_frame(2, 4))
	runner.check(seen.size() == 1 and pair[1].received_any(), "L10 a tick never reaches the handler")
	pair = _fresh()
	pair[1].session_handler = func(_message: Dictionary) -> bool: return false
	pair[1].receive(start)
	runner.check(pair[1].status() == "ended_protocol", "L10 unhandled start ends protocol")
	for frame in [again, start]:
		pair = _fresh()
		pair[1].receive(frame)
		runner.check(pair[1].status() == "ended_protocol", "L10 no handler ends protocol")
	return true

func test_for_start(runner) -> bool:
	var text := '{"type":"start","seats":[1,2],"delay":4,"seed":1,"settings":{}}'
	var built = Lockstep.for_start(2, Wire.decode(text).message)
	var seats: Array[int] = [1, 2]
	var direct = Lockstep.new(2, seats, 4)
	runner.check(built.waiting_for() == direct.waiting_for() and built.can_step(0) == direct.can_step(0), "L11 for_start matches new")
	runner.check(built.can_step(3) == direct.can_step(3) and built.waiting_for_tick(4) == direct.waiting_for_tick(4), "L11 prefill window matches")
	return true

const STATS_TICK: int = 7200

func test_match_stats_mirror_and_replay(runner) -> bool:
	var net := _pair(runner)
	_scripts(net)
	for c in net.clients: c.target = STATS_TICK
	net.connect_all()
	net.run()
	var stats: Array[Dictionary] = net.clients[0].sim.match_stats()
	var lost: int = stats.reduce(func(sum: int, row: Dictionary) -> int: return sum + row.units_lost, 0)
	runner.check(net.clients[1].sim.tick() == STATS_TICK and stats.all(func(row: Dictionary) -> bool: return row.units_built > 0) and lost > 0, "L18 both seats built units and some were lost by tick %d: %s" % [STATS_TICK, str(stats)])
	runner.check(stats == net.clients[1].sim.match_stats(), "L18 both clients agree on match stats")
	var oracle = Skirmish.create(true, "human")
	var log_rows: Array = net.clients[1].ls.command_log().duplicate()
	while oracle.tick() < STATS_TICK:
		while not log_rows.is_empty() and log_rows[0].tick == oracle.tick(): oracle.issue_command(log_rows.pop_front())
		oracle.step()
	runner.check(oracle.match_stats() == stats, "L18 a replay of seat 2's command log gives the same stats")
	return true

func _run_out(sim: RefCounted, ls: RefCounted) -> void:
	ls.send = func(_text: String) -> void: pass
	while ls.advance(sim): ls.finish_tick(sim.tick(), null)

func test_opponent_left(runner) -> bool:
	var net := _pair(runner)
	net.clients[1].target = 16
	net.connect_all()
	net.clients[0].inbox.append([0, Wire.encode({"type": "left", "seat": 2, "after_tick": 20})])
	var a: Client = net.clients[0]
	runner.check(not a.ls.opponent_left(), "L15 running: no opponent left")
	net.run()
	runner.check(a.ls.status() == "ended_left" and a.ls.opponent_left(), "L15 left after tick 20 ends the match as opponent left")
	var early: Array = _fresh()
	early[1].receive('{"type":"left","seat":2,"after_tick":3}')
	_run_out(early[0], early[1])
	runner.check(early[1].status() == "ended_left" and not early[1].opponent_left(), "L15 left before the start is not an opponent leaving mid-match")
	var lost: Array = _fresh()
	lost[1].set_relay_lost()
	runner.check(not lost[1].opponent_left(), "L15 relay lost is not an opponent leaving")
	return true

func test_opponent_left_two_seats_only(runner) -> bool:
	var sim = Skirmish.create(true, "human")
	var seats: Array[int] = [1, 2, 3]
	var ls = Lockstep.new(1, seats)
	ls.start(sim.snapshot())
	ls.receive('{"type":"left","seat":2,"after_tick":20}')
	_run_out(sim, ls)
	runner.check(ls.status() == "ended_left" and not ls.opponent_left(), "L16 three seats: ended_left but no opponent_left")
	return true

func test_left_on_normal_end_tick(runner) -> bool:
	var net := _pair(runner)
	for c in net.clients:
		for unit: Dictionary in c.sim.snapshot().buildings:
			if unit.owner == 2: c.sim.remove_object(unit.id)
		for unit: Dictionary in c.sim.snapshot().entities:
			if unit.owner == 2: c.sim.remove_object(unit.id)
		c.target = 10
	net.connect_all()
	net.run()
	var a: Client = net.clients[0]
	runner.check(a.sim.match_over(), "L17 seat 2 without objects ends the match")
	a.ls.receive(Wire.encode({"type": "left", "seat": 2, "after_tick": a.sim.tick()}))
	runner.check(not a.ls.advance(a.sim) and a.ls.status() != "ended_left" and not a.ls.opponent_left(), "L17 a leave on the tick the match ended is a normal outcome")
	return true

func _encoded_size(command: Dictionary) -> int:
	return Wire.encode(command).to_utf8_buffer().size() + 1

func test_pending_frame_cap(runner) -> bool:
	var pair: Array = _fresh()
	var ls = pair[1]
	var sent: Array[String] = []
	ls.send = func(text: String) -> void: sent.append(text)
	var order := {"type": "move", "entity_ids": range(1, 301), "target": [10.5, 10.5]}
	var accepted: int = 0
	while accepted < 200 and ls.submit(order): accepted += 1
	runner.check(accepted > 0 and accepted < 200, "L19 the queue refuses an order once the frame is full, accepted " + str(accepted))
	var queued: int = 0
	for command: Dictionary in ls._queue: queued += _encoded_size(command)
	var refused: Dictionary = order.duplicate(true)
	refused.tick = 5
	refused.player = 1
	refused.sequence = accepted
	runner.check(queued <= Wire.MAX_FRAME_BYTES - Lockstep.FRAME_RESERVE_BYTES and queued + _encoded_size(refused) > Wire.MAX_FRAME_BYTES - Lockstep.FRAME_RESERVE_BYTES, "L19 the refusal sits exactly at the reserve boundary")
	runner.check(not ls._submit_times.has(accepted), "L19 the refused order took no latency sample")
	var limit: int = Wire.MAX_FRAME_BYTES - Lockstep.FRAME_RESERVE_BYTES
	var filler := {"type": "move", "pad": ""}
	var probe: Dictionary = filler.duplicate()
	probe.merge({"tick": 5, "player": 1, "sequence": accepted})
	filler.pad = "x".repeat(limit - queued - _encoded_size(probe))
	runner.check(ls.submit(filler) and ls._queue_bytes == limit, "L19 a filler lands the queue exactly on the reserve")
	runner.check(ls._queue.back().sequence == accepted, "L19 the refused order consumed no sequence")
	ls._last_sent = 9_999_990 + ls._delay - 1
	ls.finish_tick(9_999_990, pair[0].snapshot()) # a hash tick with a long tick number: the largest envelope
	var frame_ok: bool = sent.size() == 1 and sent[0].to_utf8_buffer().size() <= Wire.MAX_FRAME_BYTES and Wire.decode(sent[0]).ok
	runner.check(frame_ok, "L19 a frame filled to the reserve still fits the 64 KiB cap")
	runner.check(ls.submit(order), "L19 the queue accepts again after the frame is sent")
	return true

func test_own_frame_checked(runner) -> bool:
	var pair: Array = _fresh()
	var ls = pair[1]
	var sent: Array[String] = []
	ls.send = func(text: String) -> void: sent.append(text)
	ls._queue.append({"type": "move", "entity_ids": range(1, 20000), "target": [10.5, 10.5], "tick": 5, "player": 1, "sequence": 0})
	ls.finish_tick(1, null)
	runner.check(ls.status() == "ended_protocol" and ls.end_reason().begins_with("own frame"), "L20 an undecodable own frame ends the match, got " + ls.end_reason())
	runner.check(sent.is_empty(), "L20 nothing is sent")
	return true

func _trio_net(targets: Array, defeated: int = 0, seat_two: Dictionary = {}, removed_id: int = 0) -> Net:
	var net := Net.new()
	var seats: Array[int] = [1, 2, 3]
	for seat in seats:
		var sim: RefCounted = SeatFixture.sim(SeatFixture.TRIO, seat_two)
		if defeated != 0: SeatFixture.defeat(sim, defeated)
		if removed_id != 0: sim.remove_object(removed_id)
		var client := net.add(seat, "human", Time.get_ticks_usec, seats, sim)
		if targets[seat - 1] > 0: client.target = targets[seat - 1]
	net.connect_all()
	return net

func _send_left(net: Net, seat: int, after_tick: int, to: Array = [0, 2]) -> void:
	for index: int in to: net.clients[index].inbox.append([0, Wire.encode({"type": "left", "seat": seat, "after_tick": after_tick})])

func test_pal_two_leaves_never_hang(runner) -> bool:
	var net := _trio_net([0, 16, 21], 2)
	var a: Client = net.clients[0]
	_send_left(net, 2, 20, [0])
	_send_left(net, 3, 25, [0])
	net.run()
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 3 and a.sim.tick() == 26, "PAL two leaves never hang: ended_left by seat 3 at 26 (status %s, seat %d, tick %d)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_same_after_tick_ends(runner) -> bool:
	var expected := {2: 3, 0: 2}
	for defeated: int in expected:
		for order: Array in [[2, 3], [3, 2]]:
			var net := _trio_net([0, 16, 16], defeated)
			var a: Client = net.clients[0]
			for left: int in order: _send_left(net, left, 20, [0])
			net.run()
			runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == expected[defeated] and a.sim.tick() == 21, "PAL same after_tick, seat %d defeated, left order %s: ended_left names the lower alive seat %d at 21 (status %s, seat %d, tick %d)" % [defeated, order, expected[defeated], a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_arrival_order_irrelevant(runner) -> bool:
	var net := _trio_net([0, 16, 21], 2)
	var a: Client = net.clients[0]
	_send_left(net, 3, 25, [0])
	_send_left(net, 2, 20, [0])
	net.run()
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 3 and a.sim.tick() == 26, "PAL left frames in reverse order: ended_left by seat 3 at 26 (status %s, seat %d, tick %d)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_undefeated_first_ends(runner) -> bool:
	var net := _trio_net([0, 16, 21], 3)
	var a: Client = net.clients[0]
	_send_left(net, 2, 20, [0])
	_send_left(net, 3, 25, [0])
	net.run()
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 2 and a.sim.tick() == 21, "PAL an undefeated leave first ends at its own tick 21 (status %s, seat %d, tick %d)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_repeated_left_protocol_error(runner) -> bool:
	var pair: Array = _fresh()
	pair[1].receive(Wire.encode({"type": "left", "seat": 2, "after_tick": 20}))
	runner.check(pair[1].status() == "running", "PAL the first left for a seat is accepted")
	pair[1].receive(Wire.encode({"type": "left", "seat": 2, "after_tick": 25}))
	runner.check(pair[1].status() == "ended_protocol" and pair[1].end_reason() == "repeated left for seat 2", "PAL a second left for the same seat ends the match as a protocol error, got %s: %s" % [pair[1].status(), pair[1].end_reason()])
	return true

func test_pal_hash_tick_after_play_on(runner) -> bool:
	var net := _trio_net([40, 16, 40], 2)
	_send_left(net, 2, 20)
	net.run()
	var a: Client = net.clients[0]
	var c: Client = net.clients[2]
	runner.check(a.ls.status() == "running" and c.ls.status() == "running" and a.sim.tick() == 40 and c.sim.tick() == 40, "PAL both remaining seats play through the hash tick 30 after seat 2 left at 20 (seat 1 %s at %d, seat 3 %s at %d)" % [a.ls.status(), a.sim.tick(), c.ls.status(), c.sim.tick()])
	runner.check(a.ls.hash_rows() == c.ls.hash_rows() and a.ls.hash_rows().size() == 2, "PAL the remaining seats hold equal hash rows for ticks 0 and 30")
	net = _trio_net([40, 16, 40], 2)
	net.clients[2].hook = _drop_seat_three_unit_at_25
	_send_left(net, 2, 20)
	net.run()
	a = net.clients[0]
	runner.check(a.ls.status() == "ended_desync" and a.ls.desync_report().tick == 30 and a.sim.tick() == 34, "PAL a desync after the play-on is caught at the take of packet tick 34 (status %s, hash tick %d, tick %d)" % [a.ls.status(), a.ls.desync_report().tick, a.sim.tick()])
	net = _trio_net([40, 36, 40], 2)
	net.clients[1].hook = _drop_seat_three_unit_at_25
	_send_left(net, 2, 40)
	net.run()
	a = net.clients[0]
	runner.check(a.ls.status() == "ended_desync" and a.ls.desync_report().tick == 30 and a.ls.end_reason().ends_with("(seat 2)"), "PAL the leaver's own hash before its leave is still checked (status %s, hash tick %d, reason %s)" % [a.ls.status(), a.ls.desync_report().tick, a.ls.end_reason()])
	return true

func _drop_seat_three_unit_at_25(client, tick: int) -> void:
	if tick != 25: return
	for unit: Dictionary in client.sim.snapshot().entities:
		if unit.owner == 3:
			client.sim.remove_object(unit.id)
			return

func test_pal_no_fact_ends(runner) -> bool:
	var net := _trio_net([21, 16, 21], 2)
	var a: Client = net.clients[0]
	_send_left(net, 2, 20, [0])
	net.run()
	runner.check(a.sim.tick() == 21 and a.ls.status() == "running", "PAL no-fact setup: seat 1 stands at tick 21 undecided (tick %d, status %s)" % [a.sim.tick(), a.ls.status()])
	a.ls.take(21)
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 2, "PAL a decision without a survivors fact ends the match even for a defeated seat (status %s, seat %d)" % [a.ls.status(), a.ls.left_seat()])
	return true

func test_pal_alive_leave_ends(runner) -> bool:
	var net := _trio_net([0, 21, 16])
	var a: Client = net.clients[0]
	_send_left(net, 3, 20, [0])
	net.run()
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 3 and a.sim.tick() == 21 and not a.ls.opponent_left(), "PAL an undefeated seat leaving ends at 21 with no opponent_left (status %s, seat %d, tick %d)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_before_start_ends(runner) -> bool:
	var seat_rows: Array[Dictionary] = []
	for seat in [1, 2, 3]: seat_rows.append({"seat": seat, "team": seat, "controller": "human", "credits": Skirmish.START_CREDITS, "defer": true})
	var sim: RefCounted = Skirmish.MapData.create(Skirmish.MapData.load("res://data/maps/broken_crown.json"), seat_rows)
	sim.begin_setup([1, 2, 3] as Array[int])
	var seats: Array[int] = [1, 2, 3]
	var ls = Lockstep.new(1, seats)
	ls.start(sim.snapshot())
	ls.receive(Wire.encode({"type": "left", "seat": 3, "after_tick": 3}))
	_run_out(sim, ls)
	runner.check(ls.status() == "ended_left" and ls.left_before_start() and ls.left_seat() == 3 and not ls.opponent_left(), "PAL a leave before the start ends with three seats (status %s, seat %d, before start %s)" % [ls.status(), ls.left_seat(), ls.left_before_start()])
	return true

func test_pal_leave_during_setup_ends(runner) -> bool:
	var net := Net.new()
	var seats: Array[int] = [1, 2, 3]
	for seat in seats:
		var seat_rows: Array[Dictionary] = []
		for row_seat in seats: seat_rows.append({"seat": row_seat, "team": row_seat, "controller": "human", "credits": Skirmish.START_CREDITS, "defer": true})
		var sim: RefCounted = Skirmish.MapData.create(Skirmish.MapData.load("res://data/maps/broken_crown.json"), seat_rows)
		sim.begin_setup(seats)
		var client := net.add(seat, "human", Time.get_ticks_usec, seats, sim)
		client.ls.submit({"type": "choose_faction", "faction": "usa" if seat != 3 else "no_such_faction"})
	net.clients[2].target = 10
	net.clients[0].target = 12
	net.clients[1].target = 12
	net.connect_all()
	for client: Client in [net.clients[0], net.clients[1]]: client.inbox.append([0, Wire.encode({"type": "left", "seat": 3, "after_tick": 10})])
	net.run()
	var a: Client = net.clients[0]
	runner.check(a.sim.snapshot().match.status == "setup", "PAL setup: seat 3's refused faction keeps the match in setup (status %s)" % [a.sim.snapshot().match.status])
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 3, "PAL a leave during setup ends the match (status %s, seat %d, tick %d, match %s)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick(), a.sim.snapshot().match.status])
	return true

func test_pal_bot_players_play_on(runner) -> bool:
	var net := Net.new()
	var relay_seats: Array[int] = [1, 2]
	for seat in relay_seats:
		var sim: RefCounted = SeatFixture.sim(SeatFixture.QUAD_TEAMS)
		SeatFixture.defeat(sim, 2)
		net.add(seat, "human", Time.get_ticks_usec, relay_seats, sim)
	net.clients[1].target = 16
	net.clients[0].target = 60
	net.connect_all()
	var a: Client = net.clients[0]
	_send_left(net, 2, 20, [0])
	runner.check(a.sim.survivors() == [1, 3, 4], "PAL P7 shape: survivors include the sim-only players, got %s" % [a.sim.survivors()])
	net.run()
	runner.check(a.ls.status() == "running" and a.sim.tick() == 60 and a.ls.left_seat() == 2 and not a.ls.opponent_left(), "PAL P7 shape: the host plays on alone after a defeated guest leaves (status %s, tick %d, seat %d)" % [a.ls.status(), a.sim.tick(), a.ls.left_seat()])
	return true

func test_pal_removed_in_step_a_plays_on(runner) -> bool:
	var net := _trio_net([40, 16, 40])
	for client: Client in [net.clients[0], net.clients[2]]:
		client.hook = func(c, tick: int) -> void:
			if tick == 20: SeatFixture.defeat(c.sim, 2)
	_send_left(net, 2, 20)
	net.run()
	var a: Client = net.clients[0]
	var c: Client = net.clients[2]
	runner.check(a.ls.status() == "running" and c.ls.status() == "running" and a.sim.tick() == 40 and c.sim.tick() == 40 and a.ls.left_seat() == 2, "PAL a leaver's last objects removed before step(A) are defeated: both others play on to 40 (seat 1 %s at %d, seat 3 %s at %d)" % [a.ls.status(), a.sim.tick(), c.ls.status(), c.sim.tick()])
	runner.check(a.ls.hash_rows() == c.ls.hash_rows(), "PAL the seats that played on hold equal hash rows")
	return true

func test_pal_build_site_at_a_ends(runner) -> bool:
	var net := _trio_net([40, 16, 40])
	for client: Client in net.clients:
		client.hook = func(c, tick: int) -> void:
			if tick == 20: c.sim.remove_object(4)
			if tick == 15 and c.seat == 2: c.ls.submit({"type": "build", "builder_id": 3, "building_kind": "usa_power_plant", "origin": [88, 13]})
	_send_left(net, 2, 20)
	net.run()
	var a: Client = net.clients[0]
	var sites: Array = a.sim.snapshot().buildings.filter(func(b: Dictionary) -> bool: return b.owner == 2 and not b.completed)
	var builds: Array = a.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == 2 and m.type == "build" and m.tick == 20)
	runner.check(builds.size() == 1 and sites.size() == 1, "PAL the leaver's build at A is applied and leaves a site (builds %d, sites %d)" % [builds.size(), sites.size()])
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 2 and a.sim.tick() == 21, "PAL a site placed at A counts as a victory object: ended_left at 21 (status %s, seat %d, tick %d)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_refused_build_at_a_plays_on(runner) -> bool:
	var net := _trio_net([40, 16, 40], 0, {"credits": 0})
	var reasons: Array[String] = []
	var build := {"tick": 20, "player": 2, "sequence": 99, "type": "build", "builder_id": 3, "building_kind": "usa_power_plant", "origin": [88, 13]}
	for client: Client in net.clients:
		client.hook = func(c, tick: int) -> void:
			if tick == 20: c.sim.remove_object(4)
			if tick == 20 and c.seat == 1: reasons.append(c.sim.check_command(build))
			if tick == 15 and c.seat == 2: c.ls.submit({"type": "build", "builder_id": 3, "building_kind": "usa_power_plant", "origin": [88, 13]})
	_send_left(net, 2, 20)
	net.run()
	var a: Client = net.clients[0]
	var c: Client = net.clients[2]
	var builds: Array = a.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == 2 and m.type == "build" and m.tick == 20)
	var owned: Array = a.sim.snapshot().buildings.filter(func(b: Dictionary) -> bool: return b.owner == 2)
	runner.check(builds.size() == 1 and owned.is_empty() and reasons == ["Insufficient credits"], "PAL the leaver's build at A reached the tick and was refused for credits (builds %d, buildings %d, reasons %s)" % [builds.size(), owned.size(), reasons])
	runner.check(a.ls.status() == "running" and c.ls.status() == "running" and a.sim.tick() == 40 and c.sim.tick() == 40 and a.ls.left_seat() == 2, "PAL a refused build leaves the leaver defeated: both others play on to 40 (seat 1 %s at %d, seat 3 %s at %d)" % [a.ls.status(), a.sim.tick(), c.ls.status(), c.sim.tick()])
	return true

func test_pal_cancel_last_site_at_a_plays_on(runner) -> bool:
	var net := _trio_net([40, 16, 40])
	var counted: Array[bool] = []
	for client: Client in net.clients:
		client.hook = func(c, tick: int) -> void:
			if tick == 10: c.sim.remove_object(4)
			if tick == 5 and c.seat == 2: c.ls.submit({"type": "build", "builder_id": 3, "building_kind": "usa_power_plant", "origin": [88, 13]})
			if tick == 15 and c.seat == 2: c.ls.submit({"type": "cancel_build", "building_id": c.sim.snapshot().buildings.filter(func(b: Dictionary) -> bool: return b.owner == 2 and not b.completed)[0].id})
			if tick == 19 and c.seat == 1: counted.append(c.sim.survivors().has(2))
	_send_left(net, 2, 20)
	net.run()
	var a: Client = net.clients[0]
	var c: Client = net.clients[2]
	var cancels: Array = a.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == 2 and m.type == "cancel_build" and m.tick == 20)
	runner.check(counted == [true] and cancels.size() == 1, "PAL the site counted before A and the cancel is due at A (counted %s, cancels %d)" % [counted, cancels.size()])
	runner.check(a.ls.status() == "running" and c.ls.status() == "running" and a.sim.tick() == 40 and c.sim.tick() == 40 and a.ls.left_seat() == 2, "PAL cancelling the last site at A defeats the leaver: both others play on to 40 (seat 1 %s at %d, seat 3 %s at %d)" % [a.ls.status(), a.sim.tick(), c.ls.status(), c.sim.tick()])
	return true

func test_pal_other_commands_keep_verdict(runner) -> bool:
	var expected := {false: "running", true: "ended_left"}
	for alive: bool in expected:
		var net := _trio_net([40, 16, 40])
		for client: Client in net.clients:
			client.hook = func(c, tick: int) -> void:
				if tick == 20 and not alive: c.sim.remove_object(4)
				if tick != 15 or c.seat != 2: return
				var own: Dictionary = _own(c.sim.snapshot(), 2)
				for type: String in ["move", "stop", "attack_move", "gather", "attack", "produce", "cancel_production", "set_rally", "resume_build"]: c.ls.submit(_make(type, own))
				c.ls.submit({"type": "enter", "entity_ids": [3], "target_id": 4})
				c.ls.submit({"type": "unload", "target_id": 4})
				c.ls.submit({"type": "defence_attack", "building_id": 4, "target_id": 2})
		_send_left(net, 2, 20)
		net.run()
		var a: Client = net.clients[0]
		var due: Array = a.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == 2 and m.tick == 20)
		runner.check(due.size() == 12, "PAL seat 2 (alive %s): all twelve other commands were due at A (%d)" % [alive, due.size()])
		runner.check(a.ls.status() == expected[alive] and a.ls.left_seat() == 2, "PAL seat 2 (alive %s): twelve other commands at A leave the verdict %s (status %s, seat %d)" % [alive, expected[alive], a.ls.status(), a.ls.left_seat()])
	return true

func test_pal_frc_hole_counts_ends(runner) -> bool:
	var net := _trio_net([40, 16, 40], 0, {"faction": "frc"})
	var held: Array[bool] = []
	for client: Client in [net.clients[0], net.clients[2]]:
		client.hook = func(c, tick: int) -> void:
			if tick != 20: return
			c.sim.remove_object(4)
			if c.seat == 1: held.append(c.sim.survivors().has(2))
	_send_left(net, 2, 20)
	net.run()
	var a: Client = net.clients[0]
	var holes: Array = a.sim.snapshot().buildings.filter(func(b: Dictionary) -> bool: return b.owner == 2 and b.kind == "frc_hole_3")
	runner.check(held == [true] and holes.size() == 1, "PAL the FRC headquarters falling at A leaves a hole that counts (survivors had seat 2 %s, holes %d)" % [held, holes.size()])
	runner.check(a.ls.status() == "ended_left" and a.ls.left_seat() == 2 and a.sim.tick() == 21, "PAL an FRC leaver whose last building fell at A is not defeated: ended_left at 21 (status %s, seat %d, tick %d)" % [a.ls.status(), a.ls.left_seat(), a.sim.tick()])
	return true

func test_pal_match_end_at_a_is_normal(runner) -> bool:
	var net := _pair(runner)
	net.clients[1].target = 16
	net.clients[0].target = 21
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 20: SeatFixture.defeat(c.sim, 2)
	net.connect_all()
	var a: Client = net.clients[0]
	a.inbox.append([0, Wire.encode({"type": "left", "seat": 2, "after_tick": 20})])
	net.run()
	runner.check(a.sim.match_over() and a.sim.snapshot().match.status == "won" and a.sim.tick() == 21, "PAL the leaver's defeat at A ends the match at 21 (tick %d)" % a.sim.tick())
	runner.check(not a.ls.advance(a.sim) and a.ls.status() == "running" and not a.ls.opponent_left(), "PAL the match ended normally: the leave decision is never reached (status %s)" % a.ls.status())
	return true

const QUAD_ALLOWED := {1: [1, 3, 4], 2: [2]}

func _quad_net(targets: Array, defeated: int = 0) -> Net:
	var net := Net.new()
	var seats: Array[int] = [1, 2]
	for seat in seats:
		var sim: RefCounted = SeatFixture.sim(SeatFixture.QUAD_TEAMS)
		if defeated != 0: SeatFixture.defeat(sim, defeated)
		var client := net.add(seat, "human", Time.get_ticks_usec, seats, sim, QUAD_ALLOWED)
		client.target = targets[seat - 1]
	net.connect_all()
	return net

func _bot_order(c, player: int) -> Dictionary:
	return _make("stop", _own(c.sim.snapshot(), player))

func _applied(client: Client, player: int, tick: int) -> Array:
	return client.ls.command_log().filter(func(m: Dictionary) -> bool: return m.player == player and m.tick == tick)

func test_for_start_allowed_from_settings(runner) -> bool:
	var bots := '"settings":{"bots":[{"player":3,"faction":"china"},{"player":4,"faction":"frc"}]}'
	for seat in [1, 2]:
		var ls = Lockstep.for_start(seat, Wire.decode('{"type":"start","seats":[1,2],"delay":4,"seed":1,%s}' % bots).message)
		runner.check(ls.allowed(1) == [1, 3, 4] and ls.allowed(2) == [2] and ls.bots() == [3, 4], "L21 seat %d: the host holds the bots, the guest only itself (%s, %s, %s)" % [seat, ls.allowed(1), ls.allowed(2), ls.bots()])
	var hostile = Lockstep.for_start(1, Wire.decode('{"type":"start","seats":[1,2],"delay":4,"seed":1,"settings":{"bots":[{"player":2,"faction":"usa"},{"player":3,"faction":"frc"}]}}').message)
	runner.check(hostile.allowed(1) == [1, 3] and hostile.allowed(2) == [2], "L21 a bots list naming a relay seat's player grants nothing (%s, %s)" % [hostile.allowed(1), hostile.allowed(2)])
	var plain = Lockstep.for_start(1, Wire.decode('{"type":"start","seats":[1,2],"delay":4,"seed":1,"settings":{}}').message)
	runner.check(plain.allowed(1) == [1] and plain.allowed(2) == [2] and plain.bots().is_empty(), "L21 no bots: each seat itself")
	return true

func test_host_frame_carries_bot_commands(runner) -> bool:
	var net := _quad_net([40, 40])
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick != 10: return
		for player: int in [1, 3, 4]: c.ls.submit(_bot_order(c, player), player)
	net.run()
	for c: Client in net.clients:
		var ok: Array = []
		for tick_results: Array in c.results: ok.append_array(tick_results.filter(func(r: Dictionary) -> bool: return r.tick == 15 and r.ok))
		var players: Array = ok.map(func(r: Dictionary) -> int: return r.player)
		runner.check(c.ls.status() == "running" and c.sim.tick() == 40 and players == [1, 3, 4], "L21 seat %d applies the host's own and both bot orders in one tick (status %s %s, players %s)" % [c.seat, c.ls.status(), c.ls.end_reason(), players])
	runner.check(net.clients[0].ls.hash_rows() == net.clients[1].ls.hash_rows(), "L21 equal hashes with bot orders")
	return true

func test_guest_command_for_bot_ends_bad_stamp(runner) -> bool:
	var sim: RefCounted = SeatFixture.sim(SeatFixture.QUAD_TEAMS)
	var seats: Array[int] = [1, 2]
	var ls = Lockstep.new(1, seats, 4, 30, Time.get_ticks_usec, QUAD_ALLOWED)
	ls.start(sim.snapshot())
	ls.receive(_tick_frame(2, 4, [{"type": "stop", "entity_ids": [1], "tick": 4, "player": 3, "sequence": 0}]))
	runner.check(ls.status() == "ended_protocol" and ls.end_reason() == "bad command stamp", "L21 a guest frame stamped for a bot ends the match (%s %s)" % [ls.status(), ls.end_reason()])
	return true

func test_host_leave_frame_with_bot_orders(runner) -> bool:
	var net := _quad_net([16, 40])
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 15: c.ls.submit(_bot_order(c, 3), 3)
	_send_left(net, 1, 20, [1])
	net.run()
	var guest: Client = net.clients[1]
	runner.check(_applied(guest, 3, 20).size() == 1, "L21 the guest applies the player-3 order in the host's last frame")
	runner.check(guest.ls.status() == "ended_left" and guest.ls.left_seat() == 1 and guest.sim.tick() == 21, "L21 then ends at after_tick + 1 (status %s, seat %d, tick %d)" % [guest.ls.status(), guest.ls.left_seat(), guest.sim.tick()])
	return true

func test_guest_leave_tick_bot_order_applies(runner) -> bool:
	var net := _quad_net([40, 16], 2)
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 15: c.ls.submit(_bot_order(c, 3), 3)
	_send_left(net, 2, 20, [0])
	net.run()
	var host: Client = net.clients[0]
	runner.check(_applied(host, 3, 20).size() == 1, "L21 the bot order at the defeated guest's after_tick applies")
	runner.check(host.ls.status() == "running" and host.sim.tick() == 40 and host.ls.left_seat() == 2, "L21 the host plays on (status %s %s, tick %d)" % [host.ls.status(), host.ls.end_reason(), host.sim.tick()])
	return true

func test_submit_refuses_player_not_allowed(runner) -> bool:
	var seats: Array[int] = [1, 2]
	var host = Lockstep.new(1, seats, 4, 30, Time.get_ticks_usec, QUAD_ALLOWED)
	var guest = Lockstep.new(2, seats, 4, 30, Time.get_ticks_usec, QUAD_ALLOWED)
	runner.check(host.submit(_move(), 3) and host.submit(_move(), 1) and host.submit(_move()) and host._queue.size() == 3, "L21 the host may submit for itself and its bots")
	runner.check(not host.submit(_move(), 2) and not host.submit(_move(), 5) and host._queue.size() == 3, "L21 the host never submits for the guest or a stranger")
	runner.check(not guest.submit(_move(), 3) and not guest.submit(_move(), 1) and guest._queue.is_empty() and guest.submit(_move(), 2), "L21 the guest submits only for itself")
	return true

func test_bot_sequences_rise(runner) -> bool:
	var net := _quad_net([40, 40])
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick != 10: return
		for player: int in [1, 3, 1, 4]: c.ls.submit(_bot_order(c, player), player)
	net.run()
	for c: Client in net.clients:
		var due: Array = c.ls.command_log().filter(func(m: Dictionary) -> bool: return m.tick == 15)
		var sequences: Array = due.map(func(m: Dictionary) -> int: return m.sequence)
		sequences.sort()
		var accepted: int = 0
		for tick_results: Array in c.results: accepted += tick_results.filter(func(r: Dictionary) -> bool: return r.ok).size()
		runner.check(sequences == [0, 1, 2, 3] and accepted == 4, "L21 seat %d: one rising sequence over all of the host's players, every order accepted (%s, %s)" % [c.seat, sequences, c.ls.end_reason()])
	return true

func test_bot_submit_times_erased(runner) -> bool:
	var net := _quad_net([40, 40])
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 10:
			for player: int in [1, 3, 4]: c.ls.submit(_bot_order(c, player), player)
	net.run()
	runner.check(net.clients[0].ls._submit_times.is_empty(), "L21 no submit time is left behind by a bot order (%d)" % net.clients[0].ls._submit_times.size())
	return true

func test_bot_refusal_never_reaches_host_answers(runner) -> bool:
	var net := _quad_net([40, 40])
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 10: c.ls.submit({"type": "cancel_build", "building_id": 99999}, 3)
	net.run()
	var host: Client = net.clients[0]
	runner.check(_applied(host, 3, 15).size() == 1 and host.ls.rejections().is_empty(), "L21 a refused bot order is not a host rejection (%d)" % host.ls.rejections().size())
	runner.check(host.ls.bot_rejections().size() == 1 and host.ls.bot_rejections()[0].player == 3, "L21 it lands in bot_rejections (%d)" % host.ls.bot_rejections().size())
	return true

func test_bot_commands_not_in_latency(runner) -> bool:
	var net := _quad_net([40, 40])
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 10:
			for player: int in [1, 3, 4]: c.ls.submit(_bot_order(c, player), player)
	net.run()
	runner.check(net.clients[0].ls.latency_samples().size() == 1, "L21 only the host's own order is a latency sample (%d)" % net.clients[0].ls.latency_samples().size())
	return true

func test_defeated_host_leave_ends_while_bots_live(runner) -> bool:
	var net := _quad_net([16, 40], 1)
	_send_left(net, 1, 20, [1])
	net.run()
	var guest: Client = net.clients[1]
	runner.check(guest.ls.status() == "ended_left" and guest.ls.left_seat() == 1 and guest.sim.tick() == 21, "L21 a defeated host's leave ends the match while its bots live (status %s, seat %d, tick %d)" % [guest.ls.status(), guest.ls.left_seat(), guest.sim.tick()])
	return true

func test_two_seat_bots_guest_leave_no_opponent_left(runner) -> bool:
	var net := _quad_net([40, 16])
	_send_left(net, 2, 20, [0])
	net.run()
	var host: Client = net.clients[0]
	runner.check(host.ls.status() == "ended_left" and host.ls.left_seat() == 2 and not host.ls.opponent_left(), "L21 the other seat is a teammate, not an opponent (status %s, seat %d)" % [host.ls.status(), host.ls.left_seat()])
	return true

func test_seat_sim_submits_as_command_player(runner) -> bool:
	var net := _quad_net([40, 40])
	var host: Client = net.clients[0]
	var guest: Client = net.clients[1]
	var order: Dictionary = _bot_order(host, 3)
	order.player = 3
	runner.check(host.seat_sim.issue_command(order).ok and host.ls._queue.size() == 1 and host.ls._queue[0].player == 3, "L21 the host's SeatSim queues the order for player 3")
	runner.check(not guest.seat_sim.issue_command(order).ok and guest.ls._queue.is_empty(), "L21 the guest's SeatSim refuses it")
	for c: Client in net.clients: c.ls.send = Callable()
	return true

func test_sb6_null_state_at_hash_tick(runner) -> bool:
	var pair: Array = _fresh()
	var ls = pair[1]
	ls.send = func(_text: String) -> void: pass
	for tick in range(1, 30): ls.finish_tick(tick, null)
	runner.check(ls.status() == "running", "SB6 ticks 1 to 29 need no state, got %s" % ls.status())
	ls.finish_tick(30, null)
	runner.check(ls.status() == "ended_protocol" and ls.end_reason().contains("tick 30"), "SB6 no state at the hash tick ends the match as a protocol error naming tick 30, got %s: %s" % [ls.status(), ls.end_reason()])
	for tick in range(0, 35):
		if tick >= 4: ls.receive(Wire.encode(Wire.tick_message(2, tick, [], {"tick": 30, "value": "0000000000000000"} if tick == 34 else null)))
		if ls.take(tick) == null: break
	runner.check(ls.status() == "ended_protocol", "SB6 the peer's legal frames do not turn the missing hash into a desync, got %s: %s" % [ls.status(), ls.end_reason()])
	ls.finish_tick(60, null)
	runner.check(ls.end_reason().contains("hash tick 30"), "SB6 a later missing state keeps the first end reason, got %s" % ls.end_reason())
	var late = _fresh()[1]
	late.send = func(_text: String) -> void: pass
	late.finish_tick(30, null)
	runner.check(late.status() == "ended_protocol" and late.end_reason().begins_with("own tick"), "SB6 a missing state out of order is reported as out of order, got %s" % late.end_reason())
	return true

func _windows(at: int, accepted: bool = true, ticks: int = 60) -> Array:
	var ls = _fresh()[1]
	var sent: Array = []
	ls.send = func(text: String) -> void:
		var frame: Dictionary = Wire.decode(text).message
		if frame.has("hash"): sent.append(frame.hash.get("cmds", ""))
	for tick: int in ticks:
		var issued: Array[Dictionary] = []
		if tick == at: issued.append({"command": {"player": 2, "type": "stop", "tick": tick}, "ok": accepted})
		ls.record(tick, issued)
		ls.finish_tick(tick + 1, Skirmish.create(true, "human").snapshot() if ls.wants_snapshot(tick + 1) else null)
	sent.append(Wire.decode(ls.over_message(ticks, "0123456789abcdef")).message.final.cmds)
	return sent

func test_digest_windows(runner) -> bool:
	runner.check(Lockstep._short_digest("0000000000000000abcd") == "0000000000000001", "zero digest reserved")
	var empty := _windows(-1)
	var early := _windows(17)
	var edge := _windows(30)
	runner.check(early[0] != empty[0] and early[1] == empty[1], "tick 17 sent at 30 and reset")
	runner.check(edge[0] == empty[0] and edge[1] != empty[1], "tick 30 sent at 60")
	runner.check(early[2] == early[1] and edge[2] == edge[1] and _windows(17, true, 23)[0] == early[0], "final includes the last window even at a boundary")
	runner.check(early == _windows(17, false), "refusals count as inputs")
	runner.check(early[0] == "8772680af8951233", "fixed digest " + early[0])
	return true

func test_digest_classifies_an_input_divergence(runner) -> bool:
	var net := _pair(runner)
	for c in net.clients: c.target = 40
	net.clients[0].hook = func(c, tick: int) -> void:
		if tick == 12: c.ls.submit({"type": "build", "builder_id": 1, "building_kind": "usa_power_plant", "origin": [8, 12]})
	net.connect_all()
	var forward: Callable = net.clients[0].ls.send
	net.clients[0].ls.send = func(text: String) -> void:
		var frame: Dictionary = Wire.decode(text).message
		if frame.tick == 17: frame.commands = []
		forward.call(Wire.encode(frame))
	net.run()
	for c in net.clients:
		var report: Dictionary = c.ls.desync_report()
		runner.check(report.tick == 30 and report.divergence.get("class") == "input" and "players" in report.divergence.lanes, "build missing at 17 explains credits at 30")
	return true
