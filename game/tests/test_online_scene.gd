@warning_ignore_start("untyped_declaration")
extends RefCounted

const OnlineScene = preload("res://scenes/skirmish.tscn")
const Launcher = preload("res://scenes/launcher.tscn")
const LauncherScript = preload("res://scripts/launcher.gd")
const RefusalWords = preload("res://scripts/match/refusal_words.gd")
const LauncherSettings = preload("res://scripts/launcher_settings.gd")
const AudioSettings = preload("res://scripts/presentation/audio_settings.gd")
const MatchSettings = preload("res://scripts/match_settings.gd")
const PlaytestSettings = preload("res://scripts/playtest/playtest_settings.gd")
const SkirmishMain = preload("res://scripts/match/match_screen.gd")
const BaseScene = preload("res://tests/test_base_scene.gd")
const SkirmishScene = preload("res://tests/test_skirmish_scene.gd")
const IcRows = preload("res://tests/input_script_rows.gd")
const View = preload("res://scripts/presentation/world_view.gd")
const EconomyFixture = preload("res://tests/economy_fixture.gd")
const SeatFixture = preload("res://tests/seat_fixture.gd")
const Palette = preload("res://scripts/presentation/palette.gd")
const JoinLink = preload("res://scripts/join_link.gd")
const Lockstep = preload("res://scripts/net/lockstep.gd")
const Wire = preload("res://scripts/net/wire.gd")
const Iso = preload("res://scripts/presentation/isometric.gd")
const MapData = preload("res://scripts/simulation/map_data.gd")
const Skirmish = preload("res://scripts/simulation/skirmish.gd")
const Profiler = preload("res://scripts/debug/profiler.gd")
const StateHash = preload("res://scripts/simulation/state_hash.gd")
const SimPump = preload("res://scripts/match/sim_pump.gd")
const FailingPump = preload("res://tests/failing_pump.gd")
const PumpTests = preload("res://tests/test_sim_pump.gd")
const OnlineDriver = preload("res://scripts/match/online_driver.gd")
const HeadlessClient = preload("res://scripts/net/headless_client.gd")
const ViewCaps = preload("res://scripts/presentation/view_caps.gd")
const ReplayTests = preload("res://tests/test_playtest_replay.gd")
const PEER_TICKS: int = 60
const RelayFrameOrder = preload("res://tests/relay_frame_order.gd")

# Records the ticks the world view consumed, after the real director stored them.
class VisualSpy extends "res://scripts/presentation/visual_director.gd":
	var ticks: Array[int] = []
	func _consume(step: Dictionary) -> void:
		super(step)
		ticks.append(step.tick)

class ErrorLog extends Logger:
	var lines := PackedStringArray()
	func _log_message(message: String, error: bool) -> void:
		if error: lines.append(message)

class FakeTransport extends RefCounted:
	var patient: bool = false
	var frames := PackedStringArray()
	var sent: Array[String] = []
	var is_closed: bool = false
	var is_silent: bool = false
	var close_calls: int = 0
	var order := RelayFrameOrder.new()
	var expect_refusal: bool = false
	var is_refused: bool = false
	func poll() -> PackedStringArray:
		var out := frames
		frames = PackedStringArray()
		for text in out:
			var type: String = Wire.decode(text).message.get("type", "")
			if type == "start": order.rematch()
			# relay/room.go ignores an ask while the room is short, so one that crossed a join or a leave may be sent again.
			elif type == "left" or type == "joined": order.seat_left()
		return out
	func send_text(text: String) -> void:
		sent.append(text)
		if order.accepts(text): return
		if not expect_refusal: push_error("relay refused: %s" % text)
		frames.append(Wire.encode({"type": "error", "reason": "invalid message"}))
		is_closed = true
	func closed() -> bool: return is_closed or is_refused
	func refused() -> bool: return is_refused
	func silent(_now: int) -> bool: return is_silent
	func close() -> void:
		close_calls += 1
		is_closed = true
	func rtt_samples() -> PackedInt64Array: return PackedInt64Array([40000])

func cases() -> Array[Callable]:
	return [test_seat_two_controls_player_two, test_status_lines_and_layout, test_rejection_line, test_funds_rejection_is_announced, test_blocked_press_sounds_while_waiting, test_overlay_net_line, test_match_end_sends_over_and_keeps_socket, test_abnormal_end_closes_without_rematch, test_play_again_sends_once, test_friend_again_before_own_end, test_friend_left_after_end, test_accept_rematch_ends_with_the_friend, test_panel_follows_again_while_processing, test_leave_ends_the_phase, test_room_closed_after_end, test_room_gone_on_the_ending_frame, test_abnormal_end_after_friend_again, test_create_resets_catch_up_credit, test_rematch_builds_new_match, test_rematch_start_after_quit_stays_stopped, test_start_while_playing_is_protocol_error, test_patient_holds_on_result_panel, test_start_then_left_same_batch, test_patient_until_first_peer_tick, test_runs_at_tick_rate, test_catch_up_is_bounded, test_two_tick_frame_keeps_earlier_results, test_sb1_online_snapshot_per_hash_tick, test_stall_frames_are_not_step_frames, test_notices_reach_the_hud_while_processing, test_launcher_sections, test_launcher_faction_rows, test_plays_dry_wells_from_each_seat, test_offline_uses_chosen_map, test_online_start_saves_picks, test_restart_keeps_map_and_starts, test_restart_drops_old_stepped_results, test_joiner_refuses_other_map, test_joiner_counts_bots_from_the_seat_count, test_no_fingerprint_sends_no_hello, test_old_relay_mismatch_is_shown, test_cancel_and_copy_while_waiting, test_start_without_settings_is_a_protocol_error, test_welcome_without_capacity_or_seats_is_a_protocol_error, test_both_seats_share_map_and_starts, test_host_told_opponent_left_before_start, test_opponent_left_mid_match, test_cursor_after_the_opponent_left, test_leave_panel_focus_after_pause, test_leave_panel_yields_focus, test_back_to_menu_once, test_space_never_leaves_the_result_card, test_pause_leave_mid_match_with_the_helper_on, test_back_to_menu_after_the_review_files_the_match, test_credits_panel_layout, test_online_playtest_record, test_launcher_release_hides_relay, test_launcher_prefills_from_page, test_launcher_relay_help, test_copy_link_on_web, test_launcher_reads_no_page_off_web, test_input_script_online, test_sb2_online_placement_closes_and_reopens, test_hint_outlives_an_earlier_order, test_sb2_online_refusal_keeps_new_gesture, test_sb2_online_refusal_after_a_later_gesture, test_online_builder_lost_in_the_click_step, test_online_builder_lost_in_the_drained_tick,test_sb2_online_preview_waits_for_step, test_sb2_preview_after_catch_up, test_sb2_rematch_drops_pending_preview, test_sb3_online_two_notes, test_too_many_orders_note, test_refused_cancel_marks_nothing, test_sb4_take_ahead_past_end, test_sb4_leave_on_end_tick_catch_up, test_sb4_no_waiting_after_end, test_sb4_three_callbacks_one_drain, test_sb4_publish_is_not_a_tick, test_sb4_rematch_starts_from_new_pump, test_sb4_desync_report_ring, test_sb4_no_send_after_end, test_sb4_foreign_note_ends_match, test_sb4_refused_post_ends_match, test_sb4_protocol_end_after_win_logs_once, test_sb4_step_after_close_takes_no_tick, test_ph_peer_command_without_sequence_refused, test_ph_fake_relay_frame_order, test_ph_receive_ends_lockstep_with_undrained_job, test_ph_frame_order_through_end_and_rematch, test_ph_preview_on_last_job_of_catch_up, test_f33_online_red_ghost_refused_after_two_callbacks, test_ph_preview_on_single_job_when_next_tick_waits, test_ph_preview_on_steady_step, test_view_player_after_the_online_seat, test_pal_two_seat_create_unchanged, test_pal_three_seat_create, test_pal_three_seat_starts, test_match_starts_with_builder_selected, test_four_seat_create_teams, test_default_create_with_teams_unchanged, test_2v2_rematch_keeps_bots_teams_and_allowed, test_sparse_seats_keep_their_teams_through_start_and_rematch, test_launcher_refuses_a_start_with_a_seat_nobody_plays, test_headless_refuses_a_start_with_a_seat_nobody_plays, test_launcher_refuses_a_start_with_bad_seats, test_headless_refuses_a_start_with_bad_seats, test_headless_refuses_legacy_shaped_room_frames, test_headless_host_names_its_seats_and_asks_again_after_a_join, test_headless_host_converts_a_left_slot_before_it_asks, test_headless_guest_leaves_after_the_named_seat_joins, test_headless_refuses_bad_swap_controls, test_headless_sparse_start_keeps_its_teams, test_converted_ally_start_reads_the_bot_teams, test_start_without_an_enemy_bot_is_refused, test_rematch_keeps_picked_starts, test_2v2_desync_report_names_bots, test_2v2_create_sets_player_colours, test_right_click_teammate_moves, test_online_2v2_record_replays, test_host_left_panel, test_teammate_quit_panel, test_leave_line_once, test_one_v_one_leave_line_under_victory, test_ended_send_status_and_line, test_rows_mark_bot_and_teammate_grouped, test_stall_line_teammate, test_start_line_five_seconds, test_defeated_guest_notice, test_defeated_player_cannot_ping, test_out_line_when_only_the_ally_bot_plays_on, test_defeated_host_lines_follow_the_humans_in, test_converted_ally_defeat_lines, test_2v2_end_texts_layout, test_sb5a_online_header_and_report_name_mode, test_sb5a_online_start_digest_equals_inline_in_worker_mode, test_sb5a_online_failure_keeps_selection, test_sb5a_worker_peer_against_inline_peer, test_sb5b_unsettled_worker_peer_against_inline_peer, test_sb5b_start_fallback_seat_against_peer, test_sb5a_catch_up_bound_per_frame, test_sb5a_waiting_line_after_drain, test_trio_pings_reach_every_seat, test_trio_left_checks_ask_per_seat, test_trio_rematch_line_names_who_pressed, test_trio_rematch_clears_the_pressed_set, test_trio_texts_name_the_seats, test_trio_left_before_start_names_the_seat, test_trio_desync_report_carries_the_setup, test_online_3v3_record_replays, test_trio_end_texts_layout, test_trio_texts_count_the_friends_still_in, test_trio_leave_line_follows_the_leave_tick_not_the_arrival, test_trio_leave_line_layout, test_sparse_record_replays]

func _online(runner, seat: int, with_bots: bool = false, parent: Node = null) -> Dictionary:
	var transport := FakeTransport.new()
	var seats: Array[int] = [1, 2]
	var lockstep = Lockstep.new(seat, seats)
	if with_bots:
		SkirmishMain.map_path = MatchSettings.map_path("broken_crown")
		SkirmishMain.starts = MatchSettings.starts("broken_crown", 7, MatchSettings.teams(2, 2))
		SkirmishMain.factions = {3: "china", 4: "frc"}
		lockstep = Lockstep.new(seat, seats, 4, 30, Time.get_ticks_usec, {1: [1, 3, 4]})
	return await _mount(runner, transport, lockstep, seat, parent)

func _mount(runner, transport: FakeTransport, lockstep, seat: int, parent: Node) -> Dictionary:
	var main = OnlineScene.instantiate()
	main.setup(transport, lockstep, seat)
	(parent if parent != null else runner.root).add_child(main)
	main.set_physics_process(false)
	main.set_process(false)
	# The open checklist covers the right of the view where these cases click, and it takes those clicks (Task 13).
	main.get_node("HUD/Playtest/Checklist").hide()
	await runner.process_frame
	return {"main": main, "transport": transport, "lockstep": lockstep}

# Three humans against three host-run bots on Ashfall; the host's lockstep runs the bots.
func _online_trio(runner, seat: int, parent: Node = null) -> Dictionary:
	SkirmishMain.map_path = MatchSettings.map_path("ashfall")
	SkirmishMain.starts = MatchSettings.starts("ashfall", 7, MatchSettings.teams(3, 3))
	SkirmishMain.factions = {4: "china", 5: "frc", 6: "usa"}
	var seats: Array[int] = [1, 2, 3]
	var lockstep = Lockstep.new(seat, seats, 4, 30, Time.get_ticks_usec, {1: [1, 4, 5, 6]})
	return await _mount(runner, FakeTransport.new(), lockstep, seat, parent)

func _trio_packets(transport: FakeTransport, peer: int, to_tick: int, extra: Dictionary = {}) -> void:
	for tick in range(4, to_tick + 1):
		var commands: Array = [{"type": "choose_faction", "faction": "usa", "tick": 4, "player": peer, "sequence": 0}] if tick == 4 else []
		commands.append_array(extra.get(tick, []))
		transport.frames.append(Wire.encode(Wire.tick_message(peer, tick, commands, null)))

func _run_to(main, tick: int) -> void:
	for i in 400:
		if main.driver.current().tick >= tick: return
		BaseScene.tick(main)

func _end_trio(main) -> void:
	for _pass in 2:
		for bot: int in [4, 5, 6]: SeatFixture.defeat(main.driver.pump.live(), bot)
	_run(main, 2)

func _start_message_trio(match_seed: int) -> Dictionary:
	var bots: Array = [{"player": 4, "faction": "china"}, {"player": 5, "faction": "frc"}, {"player": 6, "faction": "usa"}]
	return {"type": "start", "seats": [1, 2, 3], "delay": 4, "seed": match_seed, "settings": MatchSettings.for_map("ashfall", bots)}

func _peer_packets(transport: FakeTransport, peer: int, from_tick: int, to_tick: int) -> void:
	for tick in range(from_tick, to_tick + 1):
		var commands: Array = [{"type": "choose_faction", "faction": "usa", "tick": 4, "player": peer, "sequence": 0}] if tick == 4 else []
		transport.frames.append(Wire.encode(Wire.tick_message(peer, tick, commands, null)))

func _peer_stop(transport: FakeTransport, tick: int) -> void:
	transport.frames.append(Wire.encode(Wire.tick_message(1, tick, [{"type": "stop", "entity_ids": [3], "tick": tick, "player": 1, "sequence": 1}], null)))

func _run(main, frames: int) -> void:
	for i in frames: BaseScene.tick(main)

func _entity(main, id: int) -> Dictionary:
	for unit in main.driver.pump.live().snapshot().entities:
		if unit.id == id: return unit
	return {}

func _own_commands(transport: FakeTransport) -> Array:
	var commands: Array = []
	for text in transport.sent:
		commands.append_array(Wire.decode(text).message.get("commands", []).filter(func(command: Dictionary) -> bool: return command.type != "choose_faction"))
	return commands

func _layout_ok(runner, main, label: String, panel_up: bool = false) -> void:
	BaseScene.slab_clear(runner, main, "N3 " + label)
	runner.check(main.get_node("HUD/ResultPanel").visible == panel_up, "N3 result panel %s: %s" % ["up" if panel_up else "hidden", label])

func test_seat_two_controls_player_two(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var view = main.get_node("WorldView")
	var start: Dictionary = main.driver.current().view
	var team: int = main.driver.pump.live().team_of(2)
	var enemies: int = 0
	for i in start.units.size():
		if main.driver.pump.live().team_of(start.units.owner[i]) != team: enemies += 1
	runner.check(start.has("fog") and main.driver.pump.view_team == team and enemies == 0, "N1 seat 2 shows its own team's fogged view, no enemy unit at tick 0, got fog %s, team %d, %d enemies" % [start.has("fog"), main.driver.pump.view_team, enemies])
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	var mine: Dictionary = _entity(main, 5)
	var theirs: Dictionary = _entity(main, 3)
	runner.check(mine.owner == 2 and theirs.owner == 1, "N1 fixture: entity 5 is player 2's builder")
	var mine_plane: Vector2 = Iso.world_to_plane(Vector2(mine.position[0], mine.position[1])) + Vector2(0, -8)
	var theirs_plane: Vector2 = Iso.world_to_plane(Vector2(theirs.position[0], theirs.position[1])) + Vector2(0, -8)
	runner.check(view.pick_entity(mine_plane) == 5, "N1 seat 2 picks its own unit")
	runner.check(view.pick_entity(theirs_plane) == -1, "N1 seat 2 cannot select player 1's unit")
	main.orders.selected_ids.assign([5])
	main._submit({"type": "move", "entity_ids": main.orders.selected_ids.duplicate(), "target": [40.5, 10.5]})
	_run(main, 20)
	var commands: Array = _own_commands(online.transport)
	runner.check(commands.size() == 1 and commands[0].type == "move" and commands[0].player == 2, "N1 move leaves as a player 2 command, got " + str(commands))
	runner.check(_entity(main, 5).order != null, "N1 the move order reached player 2's builder through lockstep")
	runner.check(main.driver.pump.live().tick() > 4 and online.lockstep.status() == "running", "N1 ticks advance with peer packets")
	main.free()
	var seat1: Dictionary = await _online(runner, 1)
	seat1.main.orders.selected_ids.assign([3])
	seat1.main._submit({"type": "move", "entity_ids": seat1.main.orders.selected_ids.duplicate(), "target": [10.5, 14.5]})
	_peer_packets(seat1.transport, 2, 4, 12)
	_run(seat1.main, 6)
	runner.check(_own_commands(seat1.transport).all(func(command: Dictionary) -> bool: return command.player == 1) and not _own_commands(seat1.transport).is_empty(), "N1 seat 1 commands carry player 1")
	seat1.main.free()
	return true

func test_status_lines_and_layout(runner) -> bool:
	var waiting: Dictionary = await _online(runner, 2)
	_run(waiting.main, 12)
	runner.check(waiting.lockstep.status() == "waiting" and BaseScene.hud_text(waiting.main).contains("Waiting for player 1"), "N2 waiting line")
	_layout_ok(runner, waiting.main, "waiting")
	waiting.main.free()
	var left: Dictionary = await _online(runner, 2)
	left.transport.frames.append(Wire.encode({"type": "left", "seat": 1, "after_tick": 4}))
	_run(left.main, 12)
	runner.check(BaseScene.hud_text(left.main).count("P1 left the match") == 1, "N2 left line: the 7-20 line once, the host's faction never arrived")
	_layout_ok(runner, left.main, "left", true)
	left.main.free()
	var lost: Dictionary = await _online(runner, 2)
	lost.transport.is_closed = true
	_run(lost.main, 2)
	runner.check(BaseScene.hud_text(lost.main).contains("Connection to relay lost"), "N2 relay lost line")
	_layout_ok(runner, lost.main, "relay lost")
	lost.main.free()
	var silent: Dictionary = await _online(runner, 2)
	silent.transport.is_silent = true
	_run(silent.main, 2)
	runner.check(silent.lockstep.status() == "ended_relay" and silent.lockstep.end_reason() == "connection to relay lost", "N2 silent relay ends the match with the relay-lost reason")
	silent.main.free()
	var before_seed: int = SkirmishMain.match_seed
	SkirmishMain.match_seed = 7
	var desync: Dictionary = await _online(runner, 2)
	SkirmishMain.match_seed = before_seed
	desync.transport.frames.append(Wire.encode(Wire.tick_message(1, 4, [], {"tick": 0, "value": "0000000000000000"})))
	_run(desync.main, 12)
	var text: String = BaseScene.hud_text(desync.main)
	runner.check(desync.lockstep.status() == "ended_desync" and text.contains("Desync — report saved to") and FileAccess.file_exists(OnlineDriver.desync_dir.path_join("desync-seat2.json")) and OnlineDriver.desync_dir != "user://desync", "N2 desync line and report file outside the player's real desync folder, got " + text)
	var report = JSON.parse_string(FileAccess.get_file_as_string(OnlineDriver.desync_dir.path_join("desync-seat2.json")))
	runner.check(report is Dictionary and report.get("seed") == 7 and report.get("map") == SkirmishMain.map_path.get_file().get_basename() and report.get("starts") == SkirmishMain.starts and not report.get("hash_ring", []).is_empty(), "N2 desync report carries the screen's seed, map, starts and the sim's hash ring, got " + str(report))
	_layout_ok(runner, desync.main, "desync")
	DirAccess.remove_absolute(OnlineDriver.desync_dir.path_join("desync-seat2.json"))
	desync.main.free()

	var web_desync: Dictionary = await _online(runner, 2)
	var downloads: Array = []
	web_desync.main.driver.web = true
	web_desync.main.driver.download = func(buffer: PackedByteArray, file_name: String, mime: String) -> void: downloads.append([buffer.size(), file_name, mime])
	web_desync.transport.frames.append(Wire.encode(Wire.tick_message(1, 4, [], {"tick": 0, "value": "0000000000000000"})))
	_run(web_desync.main, 12)
	var web_text: String = BaseScene.hud_text(web_desync.main)
	runner.check(downloads.size() == 1 and downloads[0][0] > 0 and downloads[0][1] == "desync-seat2.json" and web_text.contains("report downloaded as desync-seat2.json") and not FileAccess.file_exists(OnlineDriver.desync_dir.path_join("desync-seat2.json")), "N2w web desync downloads the report and writes no file, got " + web_text)
	web_desync.main.free()
	return true

func _end_match(online: Dictionary) -> void:
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(online.main, 8)
	online.main.driver.pump.live().remove_object(4)
	online.main.driver.pump.live().remove_object(6)
	_run(online.main, 2)

func _sent_types(transport: FakeTransport, type: String) -> int:
	return transport.sent.filter(func(text: String) -> bool: return Wire.decode(text).message.type == type).size()

func _panel_line(main) -> String:
	var status: Label = main.get_node("HUD/ResultPanel/Center/Card/Box/Status")
	return status.text if status.visible else ""

func _play_again_button(main) -> Button:
	return main.get_node("HUD/ResultPanel/Center/Card/Box/Buttons/PlayAgain")

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event

func _rematch_start(match_seed: int) -> String:
	return Wire.encode(_start_message(SkirmishMain.map_path.get_file().get_basename(), match_seed))

func _sent_faction_choice(transport: FakeTransport, from: int) -> bool:
	for i in range(from, transport.sent.size()):
		var message: Dictionary = Wire.decode(transport.sent[i]).message
		if message.type == "tick" and message.tick == 4 and message.commands.any(func(command: Dictionary) -> bool: return command.type == "choose_faction"): return true
	return false

func test_match_end_sends_over_and_keeps_socket(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	runner.check(main.driver.pump.live().snapshot().match.status == "ongoing", "N4 fixture: the match started")
	main.driver.pump.live().remove_object(4)
	main.driver.pump.live().remove_object(6)
	_run(main, 2)
	runner.check(online.transport.close_calls == 0, "N4 the socket stays open after a sim-decided end")
	runner.check(main.driver.latency_line().contains("RTT n=1 p95=40.0 ms"), "N4 latency line carries RTT p95, got " + main.driver.latency_line())
	runner.check(FileAccess.file_exists(OnlineDriver.latency_file) and OnlineDriver.latency_file != "user://netplay-latency.txt", "N4 latency file written outside the player's real one")
	_run(main, 4)
	var ending: Dictionary = Wire.decode(online.transport.sent[-1]).message.get("final", {})
	var record: Dictionary = main.driver.record()
	runner.check(ending.get("tick") == record.tick and ending.get("value") == record.digest and ending.has("cmds"), "N4 final agrees with record")
	runner.check(_sent_types(online.transport, "over") == 1 and online.transport.close_calls == 0, "N4 exactly one over leaves, got %d" % _sent_types(online.transport, "over"))
	runner.check(online.transport.patient, "N4 the result panel waits patiently")
	runner.check(online.lockstep.status() != "ended_relay" and main.driver.notice() == "", "N4 the end is not a relay loss, got " + main.driver.notice())
	runner.check(main.get_node("HUD/ResultPanel").visible and not _play_again_button(main).disabled and _panel_line(main) == "", "N4 panel up, Play again enabled, no status line, got '%s'" % _panel_line(main))
	main.free()
	return true

func test_abnormal_end_closes_without_rematch(runner) -> bool:
	var left: Dictionary = await _online(runner, 2)
	_peer_packets(left.transport, 1, 4, PEER_TICKS)
	_run(left.main, 8)
	left.transport.frames.append(Wire.encode({"type": "left", "seat": 1, "after_tick": 40}))
	_run(left.main, 40)
	runner.check(left.lockstep.status() == "ended_left" and left.transport.close_calls == 1 and _sent_types(left.transport, "over") == 0, "N13 a friend leaving mid-match closes once and sends no over, got %s %d" % [left.lockstep.status(), left.transport.close_calls])
	runner.check(_panel_line(left.main) == "P1 USA left the match" and not left.main.driver.can_play_again(), "N13 a leave mid-match tells the opponent left and closes the room, got '%s'" % _panel_line(left.main))
	left.main.free()
	var lost: Dictionary = await _online(runner, 2)
	_peer_packets(lost.transport, 1, 4, PEER_TICKS)
	_run(lost.main, 8)
	lost.transport.is_closed = true
	_run(lost.main, 4)
	runner.check(lost.lockstep.status() == "ended_relay" and lost.transport.close_calls == 1 and _sent_types(lost.transport, "over") == 0, "N13 a lost relay mid-match closes once and sends no over, got %s %d" % [lost.lockstep.status(), lost.transport.close_calls])
	runner.check(not lost.main.get_node("HUD/ResultPanel").visible, "N13 no result panel after a lost relay")
	lost.main.free()
	return true

func test_play_again_sends_once(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	main._playtest._dialog.show()
	main._input(_key(KEY_ENTER))
	runner.check(_sent_types(online.transport, "again") == 0, "N14 Enter under the marker dialog sends nothing")
	main._playtest._dialog.hide()
	_play_again_button(main).pressed.emit()
	_play_again_button(main).pressed.emit()
	main._input(_key(KEY_ENTER))
	_run(main, 1)
	main._input(_key(KEY_ENTER))
	_run(main, 2)
	runner.check(_sent_types(online.transport, "again") == 1, "N14 exactly one again leaves, got %d" % _sent_types(online.transport, "again"))
	runner.check(_panel_line(main) == "Waiting for your friend…" and _play_again_button(main).disabled, "N14 waiting line and Play again disabled, got '%s'" % _panel_line(main))
	main.free()
	return true

func test_friend_again_before_own_end(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_run(main, 1)
	runner.check(not online.lockstep.status().begins_with("ended") and not main.driver.pump.live().match_over(), "N15 the friend's early again does not end the match, got " + online.lockstep.status())
	main.driver.pump.live().remove_object(4)
	main.driver.pump.live().remove_object(6)
	_run(main, 2)
	runner.check(_panel_line(main) == "Your friend wants a rematch" and not _play_again_button(main).disabled and _play_again_button(main).text == "Accept rematch", "N15 the early again shows after the end with Accept rematch, got '%s' '%s'" % [_panel_line(main), _play_again_button(main).text])
	main.free()
	return true

func test_friend_left_after_end(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	main.set_process(true)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	online.transport.frames.append(Wire.encode({"type": "left", "seat": 1, "after_tick": PEER_TICKS}))
	_run(main, 3)
	runner.check(_panel_line(main) == "P1 USA left the match" and _play_again_button(main).disabled, "N16 friend left line, Play again disabled, got '%s'" % _panel_line(main))
	runner.check(online.transport.close_calls == 1, "N16 the socket closes once, got %d" % online.transport.close_calls)
	runner.check(main.driver.notice() == "" and not BaseScene.hud_text(main).contains("relay"), "N16 a friend leaving is no relay loss, got '%s'" % main.driver.notice())
	main.free()
	return true

func test_accept_rematch_ends_with_the_friend(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	main.set_process(true)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_run(main, 2)
	runner.check(_play_again_button(main).text == "Accept rematch" and not _play_again_button(main).disabled, "N34 fixture: the friend's again offers Accept rematch")
	online.transport.frames.append(Wire.encode({"type": "left", "seat": 1, "after_tick": PEER_TICKS}))
	_run(main, 3)
	runner.check(_panel_line(main) == "P1 USA left the match" and _play_again_button(main).disabled and _play_again_button(main).text == "Play again", "N34 the friend leaving after their again greys the button back to Play again, got '%s' '%s'" % [_panel_line(main), _play_again_button(main).text])
	main.free()
	var closed: Dictionary = await _online(runner, 2)
	_end_match(closed)
	closed.main.set_process(true)
	closed.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_run(closed.main, 2)
	closed.transport.is_closed = true
	_run(closed.main, 2)
	runner.check(_panel_line(closed.main) == "The room closed" and _play_again_button(closed.main).disabled and _play_again_button(closed.main).text == "Play again", "N34 a closed room after the friend's again reads Play again, got '%s' '%s'" % [_panel_line(closed.main), _play_again_button(closed.main).text])
	closed.main.free()
	return true

func test_panel_follows_again_while_processing(runner) -> bool:
	var own: Dictionary = await _online(runner, 2)
	_end_match(own)
	own.main.set_process(true)
	_run(own.main, 2)
	var tick: int = own.main.driver.pump.live().tick()
	_play_again_button(own.main).pressed.emit()
	runner.check(_panel_line(own.main) == "Waiting for your friend…" and _play_again_button(own.main).disabled and _play_again_button(own.main).text == "Play again", "N26 own again redraws the panel at once and keeps the label, got '%s' '%s'" % [_panel_line(own.main), _play_again_button(own.main).text])
	_run(own.main, 2)
	runner.check(own.main.driver.pump.live().tick() == tick and _panel_line(own.main) == "Waiting for your friend…" and _play_again_button(own.main).disabled, "N26 the waiting panel holds on later frames, got '%s'" % _panel_line(own.main))
	own.main.free()
	var friend: Dictionary = await _online(runner, 2)
	_end_match(friend)
	friend.main.set_process(true)
	_run(friend.main, 2)
	friend.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_run(friend.main, 1)
	runner.check(_panel_line(friend.main) == "Your friend wants a rematch" and not _play_again_button(friend.main).disabled and _play_again_button(friend.main).text == "Accept rematch", "N26 a friend's again after the end is drawn with Accept rematch, got '%s' '%s'" % [_panel_line(friend.main), _play_again_button(friend.main).text])
	_play_again_button(friend.main).pressed.emit()
	runner.check(_panel_line(friend.main) == "Your friend wants a rematch" and _play_again_button(friend.main).disabled and _play_again_button(friend.main).text == "Play again", "N26 answering a friend's again does not flash the waiting line and the greyed button reads Play again, got '%s' '%s'" % [_panel_line(friend.main), _play_again_button(friend.main).text])
	friend.main.free()
	return true

func test_leave_ends_the_phase(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	_end_match(online)
	online.main.driver.leave()
	runner.check(not online.main.driver.can_play_again(), "N28 Play again is off as soon as the player leaves")
	online.main.driver.play_again()
	runner.check(_sent_types(online.transport, "again") == 0, "N28 no again after leave, got %d" % _sent_types(online.transport, "again"))
	online.main.free()
	return true

func test_room_closed_after_end(runner) -> bool:
	var expired: Dictionary = await _online(runner, 2)
	_end_match(expired)
	expired.transport.frames.append(Wire.encode({"type": "error", "reason": "room expired"}))
	_run(expired.main, 2)
	runner.check(_panel_line(expired.main) == "The room closed" and _play_again_button(expired.main).disabled, "N17 room expired: closed line, Play again disabled, got '%s'" % _panel_line(expired.main))
	runner.check(expired.transport.close_calls == 1, "N17 room expired closes the socket once, got %d" % expired.transport.close_calls)
	expired.main.free()
	var closed: Dictionary = await _online(runner, 2)
	_end_match(closed)
	closed.transport.is_closed = true
	_run(closed.main, 2)
	runner.check(_panel_line(closed.main) == "The room closed" and _play_again_button(closed.main).disabled, "N17 closed socket: closed line, Play again disabled, got '%s'" % _panel_line(closed.main))
	runner.check(closed.main.driver.notice() == "Connection to relay lost", "N17 a lost socket after the match reads as a relay loss, got " + closed.main.driver.notice())
	closed.main.free()
	var silent: Dictionary = await _online(runner, 2)
	_end_match(silent)
	silent.transport.is_silent = true
	_run(silent.main, 2)
	runner.check(_panel_line(silent.main) == "The room closed" and _play_again_button(silent.main).disabled and silent.transport.close_calls == 1, "N17 silent relay: closed line, Play again disabled, got '%s'" % _panel_line(silent.main))
	silent.main.free()
	return true

func test_room_gone_on_the_ending_frame(runner) -> bool:
	for label: String in ["left", "closed", "silent"]:
		var online: Dictionary = await _online(runner, 2)
		var main = online.main
		_peer_packets(online.transport, 1, 4, PEER_TICKS)
		_run(main, 8)
		main.driver.pump.live().remove_object(4)
		main.driver.pump.live().remove_object(6)
		if label == "left": online.transport.frames.append(Wire.encode({"type": "left", "seat": 1, "after_tick": PEER_TICKS}))
		if label == "closed": online.transport.is_closed = true
		if label == "silent": online.transport.is_silent = true
		_run(main, 1)
		runner.check(not main.driver.can_play_again() and _play_again_button(main).disabled, "N23 %s on the ending frame: Play again disabled" % label)
		main.driver.play_again()
		runner.check(_sent_types(online.transport, "again") == 0, "N23 %s on the ending frame: play_again sends nothing, got %d" % [label, _sent_types(online.transport, "again")])
		main.free()
	return true

func test_abnormal_end_after_friend_again(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_run(main, 1)
	main.driver.pump.live().remove_object(4)
	main.driver.pump.live().remove_object(6)
	online.transport.is_closed = true
	_run(main, 2)
	runner.check(online.lockstep.status() == "ended_relay", "N24 setup: abnormal end, got " + online.lockstep.status())
	runner.check(main.driver.rematch_line() == "The room closed" and not main.driver.can_play_again(), "N24 an abnormal end after the friend's again reads as a closed room, got '%s'" % main.driver.rematch_line())
	main.free()
	return true

func test_create_resets_catch_up_credit(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var driver = online.main.driver
	driver._credit = 4
	driver.create(SkirmishMain.map_path, SkirmishMain.starts, {}, 1)
	runner.check(driver._credit == 0, "N25 a new match starts without catch-up credit, got %d" % driver._credit)
	online.main.free()
	return true

func test_rematch_builds_new_match(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	var old_sim = main.driver.pump.live()
	var old_lockstep = main.driver._lockstep
	var sent_before: int = online.transport.sent.size()
	# A stale value proves the rematch recomputes starts (the test map's own are empty).
	SkirmishMain.starts = [2, 1]
	online.transport.frames.append(_rematch_start(99))
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	runner.check(not is_same(main.driver.pump.live(), old_sim) and not is_same(main.driver._lockstep, old_lockstep), "N18 the rematch builds a new simulation and lockstep")
	runner.check(SkirmishMain.match_seed == 99 and SkirmishMain.starts == MatchSettings.starts(SkirmishMain.map_path.get_file().get_basename(), 99), "N18 the rematch takes the relay's seed and its starts, got %d %s" % [SkirmishMain.match_seed, SkirmishMain.starts])
	runner.check(not main.get_node("HUD/ResultPanel").visible, "N18 the panel hides for the new match")
	runner.check(not online.transport.patient, "N18 the batched peer tick clears patient in the same frame")
	runner.check(_sent_faction_choice(online.transport, sent_before), "N18 the new match sends tick 4 with choose_faction")
	_peer_packets(online.transport, 1, 5, 12)
	_run(main, 6)
	runner.check(main.driver.pump.live().tick() > 4 and main.driver._lockstep.status() == "running", "N18 the batched peer tick 4 reached the new lockstep, got tick %d %s" % [main.driver.pump.live().tick(), main.driver._lockstep.status()])
	runner.check(not online.transport.patient and online.transport.close_calls == 0, "N18 the new match is live on the same socket")
	main.driver.pump.live().remove_object(4)
	main.driver.pump.live().remove_object(6)
	_run(main, 2)
	runner.check(_sent_types(online.transport, "over") == 2 and _panel_line(main) == "" and not _play_again_button(main).disabled and _play_again_button(main).text == "Play again", "N18 the second end sends its own over with a fresh panel and the plain label, got %d '%s' '%s'" % [_sent_types(online.transport, "over"), _panel_line(main), _play_again_button(main).text])
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_run(main, 1)
	runner.check(_panel_line(main) == "Your friend wants a rematch" and _play_again_button(main).text == "Accept rematch", "N18 the new lockstep hands the friend's again to the driver, got '%s'" % _panel_line(main))
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func test_rematch_start_after_quit_stays_stopped(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	PlaytestSession.last_filed = ""
	main._playtest.set_active(true)
	main._playtest.begin_match()
	PlaytestSession.current.set_answer("q", 3, "")
	_end_match(online)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	main.close_match(true)
	runner.check(not PlaytestSession.last_filed.is_empty() and PlaytestSession.current == null, "N36 fixture: Quit filed the sitting, got '%s'" % PlaytestSession.last_filed)
	var old_pump = main.driver.pump
	online.transport.frames.append(_rematch_start(99))
	_run(main, 1)
	runner.check(is_same(main.driver.pump, old_pump), "N36 a start arriving after Quit builds no new pump")
	runner.check(PlaytestSession.current == null, "N36 a start arriving after Quit opens no new sitting")
	main.free()
	if PlaytestSession.current != null: PlaytestSession.current.discard()
	PlaytestSession.last_filed = ""
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func test_start_while_playing_is_protocol_error(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(online.main, 8)
	online.transport.frames.append(_rematch_start(99))
	_run(online.main, 1)
	runner.check(online.lockstep.status() == "ended_protocol", "N19 a start mid-match is a protocol error, got " + online.lockstep.status())
	online.main.free()
	var own: Dictionary = await _online(runner, 2)
	_peer_packets(own.transport, 1, 4, PEER_TICKS)
	_run(own.main, 8)
	own.transport.frames.append(Wire.encode({"type": "again", "seat": 2}))
	_run(own.main, 1)
	runner.check(own.lockstep.status() == "ended_protocol", "N19 an again carrying our own seat is a protocol error, got " + own.lockstep.status())
	own.main.free()
	return true

func test_patient_holds_on_result_panel(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	runner.check(online.lockstep.received_any() and online.transport.patient, "N20 fixture: the old match saw peer ticks and the panel is patient")
	_run(main, 10)
	runner.check(online.transport.patient, "N20 the old match's peer ticks never clear patient on the panel")
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	online.transport.frames.append(_rematch_start(5))
	_run(main, 2)
	runner.check(online.transport.patient, "N20 still patient until the new match's first peer tick")
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	runner.check(not online.transport.patient, "N20 the new match's first peer tick clears patient")
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func test_start_then_left_same_batch(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var batches: Dictionary = {
		"left": [_rematch_start(99), Wire.encode({"type": "left", "seat": 1, "after_tick": 3})],
		"room expired": [_rematch_start(99), Wire.encode({"type": "error", "reason": "room expired"})],
		"closed": [_rematch_start(99)],
	}
	var lines: Dictionary = {"left": "P1 USA left the match", "room expired": "The room closed", "closed": "The room closed"}
	for label: String in batches:
		var online: Dictionary = await _online(runner, 2)
		var main = online.main
		_end_match(online)
		_play_again_button(main).pressed.emit()
		_run(main, 1)
		var old_sim = main.driver.pump.live()
		var sent_before: int = online.transport.sent.size()
		for frame: String in batches[label]: online.transport.frames.append(frame)
		if label == "closed": online.transport.is_closed = true
		_run(main, 2)
		runner.check(is_same(main.driver.pump.live(), old_sim) and main.driver.take_rematch() == -1 and SkirmishMain.match_seed == before[2], "N21 %s: start then end in one batch builds no match" % label)
		runner.check(_panel_line(main) == lines[label] and _play_again_button(main).disabled, "N21 %s: panel line and Play again disabled, got '%s'" % [label, _panel_line(main)])
		runner.check(not _sent_faction_choice(online.transport, sent_before), "N21 %s: no choose_faction sent" % label)
		main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func test_patient_until_first_peer_tick(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	online.transport.patient = true
	_run(online.main, 3)
	runner.check(online.transport.patient, "N22 patient holds before the first peer tick")
	_peer_packets(online.transport, 1, 4, 4)
	_run(online.main, 1)
	runner.check(not online.transport.patient, "N22 the first peer tick clears patient")
	online.main.free()
	return true

func test_runs_at_tick_rate(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(online.main, 20)
	runner.check(online.main.driver.pump.live().tick() <= 20, "N5 never faster than one tick per physics frame, got %d" % online.main.driver.pump.live().tick())
	runner.check(online.main.driver.pump.live().tick() >= 19, "N5 keeps pace when packets are available, got %d" % online.main.driver.pump.live().tick())
	online.main.free()
	return true

func test_catch_up_is_bounded(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	_run(online.main, 10)
	runner.check(online.main.driver.pump.live().tick() == 4, "N5 waits for the first peer packet, got %d" % online.main.driver.pump.live().tick())
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(online.main, 1)
	runner.check(online.main.driver.pump.live().tick() == 6, "N5 catch-up is two ticks per frame, got %d" % online.main.driver.pump.live().tick())
	_run(online.main, 19)
	var tick: int = online.main.driver.pump.live().tick()
	runner.check(tick > 24 and tick <= 24 + online.main.driver.MAX_CATCH_UP_CREDIT, "N5 catch-up debt is capped, got %d" % tick)
	online.main.free()
	return true

const DUE_REJECTION: String = "Footprint outside map or overlaps obstacle"

func _double_build(online: Dictionary) -> void:
	var order := {"type": "build", "builder_id": 3, "building_kind": "usa_power_plant", "origin": [10, 10]}
	online.main.driver.submit(order)
	online.main.driver.submit(order)

func test_two_tick_frame_keeps_earlier_results(runner) -> bool:
	var control: Dictionary = await _online(runner, 1)
	_double_build(control)
	_peer_packets(control.transport, 2, 4, PEER_TICKS)
	_run(control.main, 6)
	runner.check(BaseScene.hud_text(control.main).contains(RefusalWords.line(DUE_REJECTION)), "N27 control: a one-tick frame shows the own due-time rejection")
	control.main.free()
	var online: Dictionary = await _online(runner, 1)
	_double_build(online)
	_run(online.main, 10)
	_peer_packets(online.transport, 2, 4, 4)
	_run(online.main, 1)
	_peer_packets(online.transport, 2, 5, PEER_TICKS)
	_run(online.main, 1)
	runner.check(online.main.driver.pump.live().tick() == 7, "N27 fixture: the frame advanced ticks 5 and 6, got %d" % online.main.driver.pump.live().tick())
	runner.check(BaseScene.hud_text(online.main).contains(RefusalWords.line(DUE_REJECTION)), "N27 a two-tick frame keeps the earlier tick's own rejection")
	online.main.free()
	return true

func test_sb1_online_snapshot_per_hash_tick(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	_peer_packets(online.transport, 2, 4, 64)
	Profiler.reset()
	Profiler.enabled = true
	var frames: int = 0
	while online.main.driver.pump.live().tick() <= 60 and frames < 200:
		_run(online.main, 1)
		frames += 1
	var snapshots: int = Profiler.calls(&"snapshot")
	Profiler.enabled = false
	Profiler.reset()
	runner.check(online.main.driver.pump.live().tick() > 60, "RB8 fixture: the simulation passed tick 60, got %d" % online.main.driver.pump.live().tick())
	runner.check(snapshots == 2, "RB8 online ticks take one snapshot per hash tick, got %d" % snapshots)
	online.main.free()
	return true

func test_stall_frames_are_not_step_frames(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_run(main, 10)
	main.set_process(true)
	_run(main, 3)
	await runner.process_frame
	await runner.process_frame
	runner.check(main.driver.pump.live().tick() == 4 and main._clock.split_share() == 0.0, "N5 stall frames neither count as step frames nor refresh, got tick %d share %s" % [main.driver.pump.live().tick(), main._clock.split_share()])
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 1)
	await runner.process_frame
	await runner.process_frame
	runner.check(main._clock.split_share() == 1.0, "N5 an advancing frame still splits, got %s" % main._clock.split_share())
	main.free()
	return true

func test_notices_reach_the_hud_while_processing(runner) -> bool:
	var waiting: Dictionary = await _online(runner, 2)
	waiting.main.set_process(true)
	_run(waiting.main, 6)
	runner.check(BaseScene.hud_text(waiting.main).contains("Waiting for player 1"), "N2 waiting line shows while processing")
	runner.check(waiting.main._clock.split_share() == 0.0, "N2 notice refresh leaves the clock alone")
	waiting.transport.is_closed = true
	_run(waiting.main, 3)
	runner.check(BaseScene.hud_text(waiting.main).contains("Connection to relay lost"), "N2 ended match shows its message while processing")
	waiting.main.free()
	return true

const LAUNCHER_PAGE_PATHS: Dictionary = {
	"Play:skirmish": ["Title", "Subtitle", "ModeBar/Skirmish", "ModeBar/Host", "ModeBar/Join", "Body/Players", "Body/MapColumn/MapLabel", "Body/MapColumn/Map", "Body/MapColumn/Preview", "Body/MapColumn/MapInfo", "Footer/Status", "Footer/Start"],
	"Play:host": ["Title", "Subtitle", "ModeBar/Skirmish", "ModeBar/Host", "ModeBar/Join", "Body/Players", "Body/MapColumn/MapLabel", "Body/MapColumn/Map", "Body/MapColumn/Preview", "Body/MapColumn/MapInfo", "Footer/Status", "Footer/Start"],
	"Play:join": ["Title", "Subtitle", "ModeBar/Skirmish", "ModeBar/Host", "ModeBar/Join", "JoinPage/Title", "JoinPage/Hint", "JoinPage/CodeLabel", "JoinPage/Row/Code", "JoinPage/Row/Join", "JoinPage/Note"],
	"Settings": ["Title", "Subtitle", "Body/Audio/AudioHeader", "Body/Audio/Volume/MusicLabel", "Body/Audio/Volume/Music", "Body/Audio/Volume/MusicValue", "Body/Audio/Volume/EffectsLabel", "Body/Audio/Volume/Effects", "Body/Audio/Volume/EffectsValue", "Body/Audio/Volume/VoiceLabel", "Body/Audio/Volume/Voice", "Body/Audio/Volume/VoiceValue", "Body/Audio/Volume/MuteLabel", "Body/Audio/Volume/Mute", "Body/Audio/DisplayHeader", "Body/Audio/Fullscreen", "Body/Playtest/GraphicsHeader", "Body/Playtest/Quality", "Body/Playtest/Neon", "Body/Playtest/Smooth", "Body/Playtest/Destinations", "Body/Playtest/PlaytestHeader", "Body/Playtest/PlaytestSwitch", "Body/Playtest/PlaytestHint", "Body/Playtest/Online/OnlineHeader", "Body/Playtest/Online/RelayHelp", "Body/Playtest/Online/RelayUrl"],
	"Credits": ["Title", "Subtitle", "Body/Text", "Body/Legal"],
}
const LAUNCHER_NAV_ORDER: Array[String] = ["Play", "Divider", "Settings", "Credits"]
const PAGE_TITLES: Dictionary = {"Play": "Play", "Settings": "Settings", "Credits": "Credits"}
const JOIN_CARD := "Pages/Play/JoinPage"
const ONLINE := "Pages/Settings/Body/Playtest/Online"

func _force_visible(launcher: Node) -> void:
	launcher.set_mode("host")
	launcher.get_node("Sidebar/ThisBuild").visible = true

func _page_controls_ok(runner, launcher: Node, size: Vector2i, id: String, skip: Array = []) -> void:
	var view := Rect2(Vector2.ZERO, Vector2(size))
	var content: Control = launcher.get_node("Pages")
	var mode: String = launcher.mode
	for key: String in LAUNCHER_PAGE_PATHS:
		var page_name: String = key.get_slice(":", 0)
		if ":" in key: launcher.set_mode(key.get_slice(":", 1))
		launcher.show_page(page_name)
		await runner.process_frame
		await runner.process_frame
		var rects: Array[Rect2] = []
		for path: String in LAUNCHER_PAGE_PATHS[key]:
			if path in skip: continue
			var control: Control = launcher.get_node_or_null("Pages/%s/%s" % [page_name, path])
			runner.check(control != null and control.visible and view.encloses(control.get_global_rect()) and content.get_global_rect().grow(0.5).encloses(control.get_global_rect()), "%s %s/%s inside %s" % [id, key, path, size])
			if control != null: rects.append(control.get_global_rect())
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				runner.check(not rects[i].intersects(rects[j]), "%s %s controls %d and %d do not overlap at %s" % [id, key, i, j, size])
	launcher.set_mode(mode)

func test_launcher_sections(runner) -> bool:
	var saved_settings: String = AudioSettings.path
	var scratch: String = "user://test-launcher-sections-%d.cfg" % OS.get_process_id()
	AudioSettings.path = scratch
	DirAccess.remove_absolute(scratch)
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var port := SubViewport.new()
		port.size = size
		runner.root.add_child(port)
		var launcher = Launcher.instantiate()
		launcher.prerelease = true
		port.add_child(launcher)
		_force_visible(launcher)
		await runner.process_frame
		await runner.process_frame
		for page_name: String in PAGE_TITLES:
			var header: Label = launcher.get_node_or_null("Pages/%s/Title" % page_name)
			runner.check(header != null and header.text == PAGE_TITLES[page_name], "N20 %s page reads %s at %s" % [page_name, PAGE_TITLES[page_name], size])
		var nav: Control = launcher.get_node("Sidebar/Nav")
		var indexes: Array[int] = []
		for name in LAUNCHER_NAV_ORDER:
			var node: Node = nav.get_node_or_null(name)
			indexes.append(node.get_index() if node != null else -1)
		var in_order: bool = not indexes.has(-1)
		for i in range(1, indexes.size()):
			in_order = in_order and indexes[i - 1] < indexes[i]
		runner.check(in_order, "N20 sections are in order at %s, got %s" % [size, indexes])
		var play: Control = launcher.get_node("Pages/Play")
		var relay: LineEdit = launcher.get_node(ONLINE + "/RelayUrl")
		runner.check(relay.text == "wss://relay.wargrid.blackcindergames.com/ws" and launcher.get_node(ONLINE).visible, "N20 the Settings page's Online group holds the default relay URL at %s" % size)
		await _page_controls_ok(runner, launcher, size, "N20")
		launcher.show_page("Play")
		var status: Label = play.get_node("Footer/Status")
		for text in ["Match code: ABC234 — waiting for player 2", "Connection to relay lost"] + MatchSettings.PLAY_MAPS.values().map(func(label: String) -> String: return "Your copy of %s differs from the host's" % label):
			launcher._show_status(status, text, true)
			await runner.process_frame
			runner.check(status.get_line_count() == 1, "N20 Status stays one line at %s: %s" % [size, text])
			runner.check(status.get_global_rect().end.x <= play.get_node("Footer/Start").get_global_rect().position.x, "N20 Status ends left of Start at %s: %s" % [size, text])
		launcher.show_page("Settings")
		await runner.process_frame
		await runner.process_frame
		runner.check(launcher.get_node("Pages/Settings/Body/Audio").get_global_rect().encloses(launcher.get_node("Pages/Settings/Body/Audio/Volume").get_global_rect()), "N5 Volume inside the audio column at %s" % size)
		var legal: String = launcher.get_node("Pages/Credits/Body/Legal").text
		for part in ["Electronic Arts", "GNU GPL", "no warranty", "github.com/blackcindergames/wargrid"]:
			runner.check(part in legal, "N5 launcher legal notice names %s" % part)
		launcher.free()
		port.free()
	AudioSettings.path = saved_settings
	DirAccess.remove_absolute(scratch)
	var offline = load(LauncherScript.OFFLINE_SCENE).instantiate()
	runner.check(offline.get_script().resource_path == "res://scripts/match/match_screen.gd", "N5 Play offline loads the offline skirmish")
	offline.free()
	return true

func test_overlay_net_line(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var overlay = online.main.get_node("HUD/PerfOverlay")
	overlay.toggle()
	runner.check(overlay.text.contains("RTT p95 40 ms"), "N9 overlay shows the transport RTT")
	online.main.free()
	return true

func test_rejection_line(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	online.lockstep._rejections.append({"tick": 5, "sequence": 0, "error": "No units left"})
	_run(main, 1)
	runner.check((main.get_node("HUD/Hud/RefusalLine/Row/Text") as Label).text == RefusalWords.IMPOSSIBLE and main.get_node("HUD/Hud/RefusalLine").visible, "H5 an online rejection with no order of ours to look at reads the cannot-be-caused line, got " + BaseScene.hud_text(main))
	_layout_ok(runner, main, "rejection")
	main.free()
	return true

func test_funds_rejection_is_announced(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	online.lockstep._rejections.append({"tick": 5, "sequence": 0, "error": "Insufficient credits"})
	_run(main, 1)
	var cues: Array = main._sound.last_requests().map(func(request: Dictionary) -> String: return request.cue)
	var stream: AudioStream = main._sound._voice.stream
	runner.check(stream != null and stream.resource_path.get_file() == "insufficient_funds.wav", "N6 online funds rejection says insufficient_funds")
	runner.check(not cues.has("error"), "N6 online funds rejection gives no error beep, got %s" % [cues])
	main.free()
	return true

# A credit-blocked press while lockstep waits for the peer clicks and speaks on the next frame, not when the peer resumes.
func test_blocked_press_sounds_while_waiting(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 12)
	_run(main, 8)
	var tick: int = -1
	for i in 30:
		if main.driver._lockstep.status() == "waiting" and main.driver.pump.live().tick() == tick: break
		tick = main.driver.pump.live().tick()
		_run(main, 1)
	var view: Dictionary = main.driver.current().view
	BaseScene.HudModel.player(view, 1).credits = 0
	main.orders.selected_ids.assign([_builder(main, 1)])
	main._show(view)
	main.set_process(true)
	main._sound._voice.stream = null
	main._sound.last_requests().clear()
	BaseScene.new().build_key(main, "usa_power_plant")
	runner.check(main.driver._lockstep.status() == "waiting" and main.hud.refusal == "800 credits short", "N7 fixture: stalled, the press refused, got %s '%s'" % [main.driver._lockstep.status(), main.hud.refusal])
	_run(main, 1)
	var cues: Array = main._sound.last_requests().map(func(request: Dictionary) -> String: return request.cue)
	var stream: AudioStream = main._sound._voice.stream
	runner.check(main.driver.pump.live().tick() == tick and cues == ["disabled"], "N7 the next stalled frame clicks short, tick %d of %d, got %s" % [main.driver.pump.live().tick(), tick, cues])
	runner.check(stream != null and stream.resource_path.get_file() == "insufficient_funds.wav", "N7 and says insufficient_funds")
	main._sound.last_requests().clear()
	BaseScene.new().build_key(main, "usa_power_plant")
	_run(main, 1)
	cues = main._sound.last_requests().map(func(request: Dictionary) -> String: return request.cue)
	runner.check(main.driver.pump.live().tick() == tick and cues == ["disabled"], "N7 a second identical press, still stalled, clicks again, tick %d of %d, got %s" % [main.driver.pump.live().tick(), tick, cues])
	main.free()
	return true

func _row_texts(row: Node) -> Array:
	return row.get_children().map(func(node: Node) -> String: return node.text if node is Label else node.name)

func _faction_row_controls(launcher: Node) -> Array[Control]:
	var page: Control = launcher.get_node("Pages/Play")
	var controls: Array[Control] = [launcher._own_selector(), page.get_node("Body/Players/Teams/List/Team2/Bot1/Row/Faction"), page.get_node("Body/MapColumn/MapLabel"), page.get_node("Body/MapColumn/Map"), page.get_node("Footer/Start")]
	for path in ["Body/Players/Teams/List/Team1/Head", "Body/Players/Teams/List/Team2/Head"]: controls.append(page.get_node(path))
	return controls

func test_launcher_faction_rows(runner) -> bool:
	var before := [SkirmishMain.factions, SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var window: Window = runner.root
	var saved := [window.size, window.content_scale_size, window.content_scale_aspect]
	for row: Array in [[Vector2i(1280, 720), Vector2i(1280, 720)], [Vector2i(1920, 1080), Vector2i(1280, 720)], [Vector2i(1280, 720), Vector2i(3840, 1080)]]:
		var size: Vector2i = row[0]
		window.size = row[1]
		var port := SubViewport.new()
		port.size = size
		runner.root.add_child(port)
		var launcher = Launcher.instantiate()
		port.add_child(launcher)
		await runner.process_frame
		await runner.process_frame
		var page: Control = launcher.get_node("Pages/Play")
		var body: Control = page.get_node("Body")
		runner.check(_row_texts(body) == ["Players", "MapColumn"], "N25 Play body children at %s, got %s" % [size, _row_texts(body)])
		runner.check(page.find_children("You", "PanelContainer", true, false).size() == 1 and launcher._own_selector() != null, "N25 Play has one own row at %s" % size)
		runner.check(page.get_node("ModeBar/Host").text == "Host game" and page.get_node("Footer/Start").text == "Start match", "N25 button texts at %s" % size)
		var controls: Array[Control] = _faction_row_controls(launcher)
		var inside: bool = true
		var clear: bool = true
		for i in controls.size():
			inside = inside and Rect2(Vector2.ZERO, Vector2(size)).encloses(controls[i].get_global_rect()) and page.get_global_rect().encloses(controls[i].get_global_rect())
			for j in range(i + 1, controls.size()):
				clear = clear and not controls[i].get_global_rect().intersects(controls[j].get_global_rect())
		runner.check(inside and clear, "N25 row controls inside the viewport and clear of each other at %s" % size)
		for path in ["Body/Players/Teams/List/Team1/Head", "Body/Players/Teams/List/Team2/Head", "Body/MapColumn/MapLabel"]:
			var label: Label = page.get_node(path)
			runner.check(label.mouse_filter == Control.MOUSE_FILTER_IGNORE and label.text.to_utf8_buffer().size() == label.text.length(), "N25 %s is plain ASCII and ignores the mouse at %s" % [path, size])
		var own: OptionButton = launcher._own_selector()
		var bot: OptionButton = page.get_node("Body/Players/Teams/List/Team2/Bot1/Row/Faction")
		runner.check(own.item_count == 4 and bot.item_count == 4 and own.selected == bot.selected, "N25 own and bot list the factions and Random, and start equal at %s" % size)
		runner.check(body.get_global_rect().size.x < 1100.0, "F5 Play body stays under 1100 px wide at %s" % size)
		runner.check(own.get_item_text(0) == "China" and own.get_item_text(1) == "Free Resistance Coalition" and own.get_item_text(own.selected) == "United States", "F5 selector lists faction display names and defaults to the United States")
		var default_index: int = own.selected
		bot.select(0)
		bot.item_selected.emit(0)
		runner.check(default_index != 0 and own.selected == default_index, "N25 the bot leaves your pick alone at %s" % size)
		own.select(1)
		own.item_selected.emit(1)
		runner.check(bot.selected == 0, "N25 your pick leaves the bot alone at %s" % size)
		var second: String = own.get_item_metadata(1)
		var third: String = own.get_item_metadata(2)
		bot.select(2)
		bot.item_selected.emit(2)
		launcher._offline_setup()
		runner.check(SkirmishMain.factions == {1: second, 2: third}, "N25 offline Start passes yours and the bot's at %s, got %s" % [size, SkirmishMain.factions])
		own.select(2)
		own.item_selected.emit(2)
		runner.check(runner.root.get_tree().root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND, "N25 the launcher keeps expand until the match starts at %s" % size)
		launcher._transport = FakeTransport.new()
		launcher._seat = 1
		launcher._start(_start_message("dry_wells", 3))
		var root: Window = runner.root.get_tree().root
		var layout: Dictionary = ViewCaps.layout_for(root.size)
		runner.check([root.content_scale_size, root.content_scale_aspect] == [layout.size, layout.aspect], "N25 the match scene is added under its caps for the %s window, before any frame, at %s, got %s %d" % [root.size, size, root.content_scale_size, root.content_scale_aspect])
		var main = runner.root.get_tree().current_scene
		runner.check(main.driver._own_faction == third, "N25 online match carries your faction at %s, got %s" % [size, main.driver._own_faction])
		main.free()
		await runner.process_frame
		runner.check([root.content_scale_size, root.content_scale_aspect] == [ViewCaps.BASE, Window.CONTENT_SCALE_ASPECT_EXPAND], "N25 leaving the match writes 1280x720 expand at %s, got %s %d" % [size, root.content_scale_size, root.content_scale_aspect])
		port.free()
	window.size = saved[0]
	window.content_scale_size = saved[1]
	window.content_scale_aspect = saved[2]
	SkirmishMain.factions = before[0]
	SkirmishMain.map_path = before[1]
	SkirmishMain.starts = before[2]
	SkirmishMain.match_seed = before[3]
	return true

func _start_message(id: String, match_seed: int) -> Dictionary:
	return {"type": "start", "seats": [1, 2], "delay": 4, "seed": match_seed, "settings": MatchSettings.for_map(id)}

func _start_message_2v2(match_seed: int) -> Dictionary:
	var bots: Array = [{"player": 3, "faction": "china"}, {"player": 4, "faction": "frc"}]
	return {"type": "start", "seats": [1, 2], "delay": 4, "seed": match_seed, "settings": MatchSettings.for_map("broken_crown", bots)}

func test_plays_dry_wells_from_each_seat(runner) -> bool:
	var before: String = SkirmishMain.map_path
	var before_starts: Array[int] = SkirmishMain.starts
	var before_seed: int = SkirmishMain.match_seed
	var before_factions: Dictionary = SkirmishMain.factions
	runner.check(before == "res://data/maps/skirmish.json", "N7 without the launcher the scenes keep the test map")
	for seat in [1, 2]:
		var launcher = Launcher.instantiate()
		runner.root.add_child(launcher)
		await runner.process_frame
		launcher._transport = FakeTransport.new()
		launcher._seat = seat
		launcher._start(_start_message("dry_wells", 3))
		var main = runner.root.get_tree().current_scene
		var map: Dictionary = main.driver.pump.live().map_data()
		var start: Vector2i = MapData.start_cell(map, seat)
		runner.check(map.name == "Dry Wells" and main.get_node("Camera2D").position == Iso.world_to_plane(Vector2(start) + Vector2(0.5, 0.5)), "N7 seat %d plays the host's map with the camera on its own base" % seat)
		main.free()
		await runner.process_frame
	SkirmishMain.map_path = before
	SkirmishMain.starts = before_starts
	SkirmishMain.match_seed = before_seed
	SkirmishMain.factions = before_factions
	return true

func test_online_start_saves_picks(runner) -> bool:
	var before := _statics()
	for seat in [1, 2]:
		LauncherSettings.save_picks({"faction": "usa", "bot_faction": "china", "map": "dry_wells"})
		var launcher = Launcher.instantiate()
		runner.root.add_child(launcher)
		await runner.process_frame
		launcher._set_own("frc")
		launcher._transport = FakeTransport.new()
		launcher._seat = seat
		launcher._start(_start_message("ashfall", 3))
		var picks: Dictionary = LauncherSettings.load_picks()
		var expected: Dictionary = {"faction": "frc", "bots": ["china"], "bot_teams": [2], "map": "ashfall" if seat == 1 else "dry_wells"}
		runner.check(picks == expected, "L9e seat %d start saves %s, got %s" % [seat, expected, picks])
		runner.root.get_tree().current_scene.free()
		await runner.process_frame
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	SkirmishMain.factions = before[3]
	SkirmishMain.placement = before[4]
	return true

func test_offline_uses_chosen_map(runner) -> bool:
	var before_path: String = SkirmishMain.map_path
	var before_starts: Array[int] = SkirmishMain.starts
	var before_seed: int = SkirmishMain.match_seed
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var map_row: OptionButton = launcher.get_node("Pages/Play/Body/MapColumn/Map")
	var labels: Array = MatchSettings.PLAY_MAPS.values()
	runner.check(map_row.item_count == 5 and launcher._map_id() == "dry_wells", "N11 five maps, Dry Wells selected by default")
	for i in map_row.item_count:
		runner.check(map_row.get_item_text(i).begins_with(labels[i] + " · "), "N11 dropdown item %d is %s and its player count, got %s" % [i, labels[i], map_row.get_item_text(i)])
	for i in map_row.item_count:
		map_row.select(i)
		var id: String = launcher._map_id()
		launcher._offline_setup()
		runner.check(SkirmishMain.map_path == MatchSettings.map_path(id), "N11 %s: Play offline uses the chosen map" % id)
		runner.check(SkirmishMain.starts.size() == 2, "N11 %s: two start spots chosen" % id)
		runner.check(SkirmishMain.starts == MatchSettings.starts(id, SkirmishMain.match_seed), "N11 %s: the starts come from the recorded match seed" % id)
		if id == "ashfall":
			runner.check((SkirmishMain.starts[0] - SkirmishMain.starts[1] + 8) % 8 == 4, "N11 Ashfall pair is diagonal, got %s" % str(SkirmishMain.starts))
	launcher.free()
	SkirmishMain.map_path = before_path
	SkirmishMain.starts = before_starts
	SkirmishMain.match_seed = before_seed
	return true

func test_restart_keeps_map_and_starts(runner) -> bool:
	var before_path: String = SkirmishMain.map_path
	var before_starts: Array[int] = SkirmishMain.starts
	var before_seed: int = SkirmishMain.match_seed
	SkirmishMain.map_path = MatchSettings.map_path("broken_crown")
	SkirmishMain.starts = [3, 1]
	var main = load(LauncherScript.OFFLINE_SCENE).instantiate()
	runner.root.add_child(main)
	await runner.process_frame
	BaseScene.settle(main)
	var old_sim = main.driver.pump.live()
	main._restart()
	runner.check(not is_same(old_sim, main.driver.pump.live()), "N12 Restart builds a new simulation")
	var start: Vector2i = MapData.start_cell(main.driver.pump.live().map_data(), 1)
	var seat3: Vector2i = MapData.start_cell(MapData.load(SkirmishMain.map_path), 3)
	runner.check(start == seat3, "N12 Restart keeps seat 1 on the chosen start, got %s want %s" % [start, seat3])
	runner.check(main.get_node("Camera2D").position == Iso.world_to_plane(Vector2(start) + Vector2(0.5, 0.5)), "N12 camera on the chosen start after Restart")
	main.free()
	SkirmishMain.map_path = before_path
	SkirmishMain.starts = before_starts
	SkirmishMain.match_seed = before_seed
	return true

func test_restart_drops_old_stepped_results(runner) -> bool:
	var main = load(LauncherScript.OFFLINE_SCENE).instantiate()
	runner.root.add_child(main)
	await runner.process_frame
	main.stepped_results.append({"ok": false, "error": "old match", "player": main.local_player, "tick": 50, "sequence": 0})
	main._restart()
	runner.check(not BaseScene.hud_text(main).contains("old match"), "N12 Restart drops the old match's stepped results")
	main.free()
	return true

func test_joiner_refuses_other_map(runner) -> bool:
	var before_path: String = SkirmishMain.map_path
	var before_starts: Array[int] = SkirmishMain.starts
	var before_seed: int = SkirmishMain.match_seed
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	var message: Dictionary = _start_message("ashfall", 5)
	message.settings.map_hash = "0"
	var scene_before = runner.root.get_tree().current_scene
	launcher._origin = "Join"
	launcher._set_busy(true)
	launcher._seat = 2
	runner.check(not launcher._handle(Wire.encode(message)), "N13 the joiner refuses a different map before the simulation exists")
	runner.check(runner.root.get_tree().current_scene == scene_before and transport.close_calls == 1, "N13 no online scene, transport closed once")
	runner.check(launcher.get_node(JOIN_CARD + "/Message").text == "Your copy of Ashfall differs from the host's", "N13 the reason is shown under the join code")
	runner.check(not launcher.get_node(JOIN_CARD + "/Row/Join").disabled, "N13 Join game usable again")
	launcher._process(0.0)
	launcher.free()
	SkirmishMain.map_path = before_path
	SkirmishMain.starts = before_starts
	SkirmishMain.match_seed = before_seed
	return true

func test_joiner_counts_bots_from_the_seat_count(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	launcher._transport = FakeTransport.new()
	launcher._origin = "Join"
	launcher._set_busy(true)
	launcher._seat = 2
	var message: Dictionary = _start_message("ashfall", 5)
	message.seats = [1, 2, 3]
	message.settings = MatchSettings.for_map("ashfall", [{"player": 3, "faction": "usa"}])
	runner.check(not launcher._handle(Wire.encode(message)), "N13 three seats put the first bot on player 4, so a bot on player 3 is refused")
	launcher._process(0.0)
	launcher.free()
	return true

func test_old_relay_mismatch_is_shown(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	launcher._transport = FakeTransport.new()
	launcher._set_busy(true)
	launcher._handle('{"type":"error","reason":"protocol mismatch"}')
	runner.check(launcher.get_node("Pages/Play/Footer/Status").text == "The relay runs a different version. Try again later, or update Wargrid." and not launcher.get_node("Pages/Play/ModeBar/Host").disabled, "N14 a protocol mismatch from an old relay is shown")
	launcher.free()
	return true

func test_cancel_and_copy_while_waiting(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	launcher.set_mode("host")
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._set_busy(true)
	launcher.set_process(true)
	var invite: Control = launcher.get_node("Pages/Play/ModeBar/Invite")
	var leave: Button = launcher.get_node("Pages/Play/Footer/Leave")
	launcher._handle('{"type":"welcome","seat":1,"match":"ABC234","capacity":2,"seats":[1]}')
	runner.check(invite.visible and launcher.get_node("Pages/Play/Footer/Start").disabled and not invite.get_node("Box/Copy").disabled and leave.visible and not leave.disabled, "N17 waiting shows the code, Copy and Stop hosting, Start stays locked")
	runner.check(launcher._code == "ABC234", "N18 welcome stores the match code for Copy")
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		invite.get_node("Box/Copy").pressed.emit()
		runner.check(DisplayServer.clipboard_get() == "ABC234", "N18 Copy puts the match code on the clipboard")
	leave.pressed.emit()
	var enabled: bool = not launcher.get_node(JOIN_CARD + "/Row/Join").disabled and launcher.get_node("Pages/Play/Body/MapColumn/Map").visible and launcher._own_selector() is OptionButton
	runner.check(transport.close_calls == 1 and not invite.visible and enabled, "N17 Stop hosting restores the launcher")
	runner.check(launcher.get_node("Pages/Play/Footer/Status").text == LauncherScript.HOSTING_STOPPED and not launcher.is_processing(), "N17 Stop hosting says so and stops polling")
	launcher._transport = FakeTransport.new()
	launcher._origin = "Join"
	launcher._handle(Wire.encode({"type": "welcome", "seat": 2, "match": "ABC234", "settings": MatchSettings.for_map("dry_wells"), "capacity": 2, "seats": [1, 2]}))
	runner.check(invite.visible and not invite.get_node("Box/Copy").visible, "N18 seat 2 reads the code without Copy")
	launcher._transport = null
	await runner.process_frame
	launcher.free()
	return true

func test_start_without_settings_is_a_protocol_error(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._set_busy(true)
	var message: Dictionary = _start_message("ashfall", 5)
	message.erase("settings")
	runner.check(not launcher._handle(JSON.stringify(message)), "N15 a start without settings is not accepted")
	runner.check(launcher.get_node("Pages/Play/Footer/Status").text.begins_with("Protocol error"), "N15 protocol error shown")
	runner.check(transport.close_calls == 1 and not launcher.get_node("Pages/Play/ModeBar/Host").disabled, "N15 transport closed once, Host game usable")
	var other := FakeTransport.new()
	launcher._transport = other
	runner.check(not launcher._handle('{"type":"tick","seat":1,"tick":0}') and other.close_calls == 1, "N15 an unexpected message type closes the transport")
	launcher.free()
	return true

func test_welcome_without_capacity_or_seats_is_a_protocol_error(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var plain := {"type": "welcome", "seat": 1, "match": "ABC234", "settings": {}}
	for extra: Dictionary in [{}, {"capacity": 2}, {"seats": [1]}]:
		var transport := FakeTransport.new()
		launcher._transport = transport
		launcher._set_busy(true)
		var text: String = Wire.encode(plain.merged(extra))
		runner.check(not launcher._handle(text) and transport.close_calls == 1, "N15b a welcome without capacity and seats is refused: " + text)
		runner.check(launcher.get_node("Pages/Play/Footer/Status").text.contains("welcome without capacity"), "N15b protocol error shown")
	launcher.free()
	return true

func test_both_seats_share_map_and_starts(runner) -> bool:
	var before_path: String = SkirmishMain.map_path
	var before_starts: Array[int] = SkirmishMain.starts
	var before_seed: int = SkirmishMain.match_seed
	var before_factions: Dictionary = SkirmishMain.factions
	var chosen: Array[int] = MatchSettings.starts("ashfall", 11)
	var raw: Dictionary = MapData.load(MatchSettings.map_path("ashfall"))
	runner.check((chosen[0] - chosen[1] + 8) % 8 == 4, "N19 the seeded pair is diagonal, got %s" % str(chosen))
	for seat in [1, 2]:
		var launcher = Launcher.instantiate()
		runner.root.add_child(launcher)
		await runner.process_frame
		launcher._transport = FakeTransport.new()
		launcher._seat = seat
		launcher._start(_start_message("ashfall", 11))
		runner.check(SkirmishMain.match_seed == 11, "N19 seat %d records the host's seed for reports, got %d" % [seat, SkirmishMain.match_seed])
		var main = runner.root.get_tree().current_scene
		var map: Dictionary = main.driver.pump.live().map_data()
		var cells: Array = [MapData.start_cell(map, 1), MapData.start_cell(map, 2)]
		runner.check(cells == [MapData.start_cell(raw, chosen[0]), MapData.start_cell(raw, chosen[1])], "N19 seat %d sim starts on the seeded cells, got %s" % [seat, str(cells)])
		runner.check(main.get_node("Camera2D").position == Iso.world_to_plane(Vector2(cells[seat - 1]) + Vector2(0.5, 0.5)), "N19 seat %d camera on its own base" % seat)
		main.free()
		await runner.process_frame
	SkirmishMain.map_path = before_path
	SkirmishMain.starts = before_starts
	SkirmishMain.match_seed = before_seed
	SkirmishMain.factions = before_factions
	return true

func test_host_told_opponent_left_before_start(runner) -> bool:
	var notice: String = "Opponent left before the start (a different map or version, or their game tab was hidden)"
	var early: Dictionary = await _online(runner, 1)
	early.lockstep.receive('{"type":"left","seat":2,"after_tick":3}')
	_run(early.main, 12)
	runner.check(BaseScene.hud_text(early.main).contains(notice), "N16 left before the start is explained")
	_layout_ok(runner, early.main, "left before start")
	runner.check(not early.main.get_node("HUD/ResultPanel").visible, "N16 left before the start shows no result panel")
	early.main.free()
	var late: Dictionary = await _online(runner, 1)
	_peer_packets(late.transport, 2, 4, 40)
	late.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run(late.main, 80)
	var text: String = BaseScene.hud_text(late.main)
	runner.check(text.contains("P2 USA left the match") and not text.contains(notice), "N16 a later leave keeps the plain text, got " + text)
	late.main.free()
	return true

func test_opponent_left_mid_match(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 40)
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run(main, 80)
	var panel: Control = main.get_node("HUD/ResultPanel")
	var cells: Array = main.get_node("HUD/ResultPanel/Center/Card/Box/Table").get_children()
	runner.check(panel.visible and main.get_node("HUD/ResultPanel/Center/Card/Box/Outcome").text == "Victory", "N29 the opponent leaving mid-match is a Victory")
	runner.check(_panel_line(main) == "P2 USA left the match" and _play_again_button(main).disabled, "N29 the line says the opponent left, Play again disabled, got '%s'" % _panel_line(main))
	runner.check(main.get_viewport().gui_get_focus_owner() == main.get_node("HUD/ResultPanel/Center/Card/Box/Buttons/ChangeSetup"), "N29 Back to menu has the focus")
	runner.check(cells.size() == 12 and cells[4].text.ends_with("(you)") and not cells[8].text.contains("(you)"), "N29 the table shows both players, got %d cells" % cells.size())
	runner.check(BaseScene.hud_text(main).count("P2 USA left the match") == 1, "N29 the leave line shows once")
	BaseScene.slab_clear(runner, main, "N29")
	main.free()
	return true

# The result card over a map that takes no more orders: the pointer, never the last order's cursor (P39).
func test_cursor_after_the_opponent_left(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 40)
	_run(main, 8)
	var unit: Dictionary = _entity(main, SkirmishScene.start_unit_id(main))
	var plane: Vector2 = Iso.world_to_plane(Vector2(unit.position[0] + 3.0, unit.position[1]))
	main._camera.position = plane
	main._camera.force_update_scroll()
	BaseScene.new().hover(main, plane)
	BaseScene.tick(main)
	runner.check(main.orders.cursor()[0] == "move", "N29b fixture: the start builder selected, move over open ground, got %s" % [main.orders.cursor()])
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run(main, 80)
	runner.check(main.orders.cursor()[0] == "pointer", "N29b the opponent left: the pointer over the result card, got %s" % [main.orders.cursor()])
	main.free()
	return true

const BACK_TO_MENU: String = "HUD/ResultPanel/Center/Card/Box/Buttons/ChangeSetup"

func _opponent_leaves(online: Dictionary) -> void:
	_peer_packets(online.transport, 2, 4, 40)
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run(online.main, 80)

func _focus_owner(main) -> Control:
	return main.get_viewport().gui_get_focus_owner()

func test_leave_panel_focus_after_pause(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	main.set_process(true)
	main._pause.open()
	_opponent_leaves(online)
	var menu_focus: Control = _focus_owner(main)
	runner.check(main.get_node("HUD/ResultPanel").visible and menu_focus != null and main._pause.is_ancestor_of(menu_focus), "N30 fixture: the panel is up and the pause menu holds the focus")
	main._pause.close()
	_run(main, 3)
	runner.check(_focus_owner(main) == main.get_node(BACK_TO_MENU), "N30 closing the pause menu hands the focus to Back to menu, got %s" % _focus_owner(main))
	main._pause.open()
	main._pause.close()
	_run(main, 3)
	runner.check(_focus_owner(main) == main.get_node(BACK_TO_MENU), "N30 opening and closing the pause menu with Back to menu focused returns the focus, got %s" % _focus_owner(main))
	main.free()
	return true

func test_leave_panel_yields_focus(runner) -> bool:
	var form: Dictionary = await _online(runner, 1)
	form.main.set_process(true)
	form.main._playtest._dialog.show()
	_opponent_leaves(form)
	runner.check(form.main.get_node("HUD/ResultPanel").visible and _focus_owner(form.main) != form.main.get_node(BACK_TO_MENU), "N31 the panel leaves the focus alone while the marker dialog is open, got %s" % _focus_owner(form.main))
	form.main.free()
	var typing: Dictionary = await _online(runner, 1)
	typing.main.set_process(true)
	var note := LineEdit.new()
	typing.main.get_node("HUD").add_child(note)
	note.grab_focus()
	_opponent_leaves(typing)
	runner.check(typing.main.get_node("HUD/ResultPanel").visible and _focus_owner(typing.main) == note, "N31 the panel leaves a focused text field alone, got %s" % _focus_owner(typing.main))
	typing.main.free()
	return true

func test_back_to_menu_once(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var scenes: Array[String] = []
	main.change_scene = func(path: String) -> void: scenes.append(path)
	main._playtest.set_active(false)
	_opponent_leaves(online)
	var closed_by_the_leave: int = online.transport.close_calls
	runner.check(_focus_owner(main) == main.get_node(BACK_TO_MENU), "N32 fixture: Back to menu has the focus")
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = pressed
		main.get_viewport().push_input(event)
	runner.check(scenes.size() == 1 and _focus_owner(main) != main.get_node(BACK_TO_MENU), "N32 leaving releases the focus from Back to menu, scenes %d" % scenes.size())
	main.get_node("HUD/ResultPanel").change_setup_pressed.emit()
	runner.check(online.transport.close_calls == closed_by_the_leave + 1 and scenes.size() == 1, "N32 a second Enter on Back to menu leaves once, closes %d after %d, scenes %d" % [online.transport.close_calls, closed_by_the_leave, scenes.size()])
	main.free()
	return true

func test_space_never_leaves_the_result_card(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var scenes: Array[String] = []
	main.change_scene = func(path: String) -> void: scenes.append(path)
	main._playtest.set_active(false)
	_opponent_leaves(online)
	runner.check(_focus_owner(main) == main.get_node(BACK_TO_MENU), "N33 fixture: Back to menu has the focus")
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_SPACE
		event.physical_keycode = KEY_SPACE
		event.pressed = pressed
		main.get_viewport().push_input(event)
	runner.check(scenes.is_empty() and _focus_owner(main) == main.get_node(BACK_TO_MENU), "N33 Space does not press Back to menu, scenes %d" % scenes.size())
	main.free()
	return true

func test_pause_leave_mid_match_with_the_helper_on(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var scenes: Array[String] = []
	main.change_scene = func(path: String) -> void: scenes.append(path)
	main._playtest.set_active(true)
	main._playtest.begin_match()
	_peer_packets(online.transport, 2, 4, 40)
	_run(main, 20)
	main._pause.open()
	main._pause.leave_requested.emit()
	_run(main, 3)
	main._refresh()
	var status: String = BaseScene.hud_text(main)
	runner.check(main._playtest._active, "N33 fixture: the playtest helper is on")
	runner.check(scenes == ["res://scenes/launcher.tscn"], "N33 (F22) a deliberate leave reaches the launcher without waiting for the playtest form, got %s" % [scenes])
	runner.check(not status.contains("relay") and main.driver.notice() == "", "N33 (F22) a deliberate leave shows no relay loss, got '%s'" % main.driver.notice())
	main.free()
	PlaytestSession.current.discard()
	return true

func test_back_to_menu_after_the_review_files_the_match(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var scenes: Array[String] = []
	main.change_scene = func(path: String) -> void: scenes.append(path)
	main._playtest.set_active(true)
	main._playtest.begin_match()
	var filed_before: int = PlaytestSession.current.data.matches.size()
	_end_match(online)
	online.transport.is_closed = true
	_run(main, 2)
	main._playtest._process(0.0)
	var matches: Array = PlaytestSession.current.data.matches
	runner.check(matches.size() == filed_before + 1 and main._playtest.get_node("Checklist").visible and not main._playtest.holds_match(), "N35 fixture: the closed room's match is filed and the panel is open without holding the match, matches %d after %d" % [matches.size(), filed_before])
	main._playtest._dialog.hide()
	main.get_node("HUD/ResultPanel").change_setup_pressed.emit()
	runner.check(scenes == ["res://scenes/launcher.tscn"] and matches.size() == filed_before + 1, "N35 Back to menu after the review changes scene once and files no second match, scenes %s, matches %d after %d" % [scenes, matches.size(), filed_before])
	main.free()
	PlaytestSession.current.discard()
	return true

func _credits_wired(runner, shown: String, size: Vector2i) -> void:
	runner.check("Electronic Arts" in FileAccess.get_file_as_string("res://data/maps/NOTICE.md") and "Electronic Arts" in shown, "N10 Credits text carries the maps notice at %s" % size)
	var license_line: String = ""
	for line in Engine.get_license_text().split("\n"):
		if line.length() > 40:
			license_line = line
			break
	runner.check(not license_line.is_empty() and license_line in shown, "N10 Credits text carries Godot's licence text at %s" % size)
	var info: Dictionary = Engine.get_license_info()
	var info_line: String = ""
	for line in info[info.keys()[0]].split("\n"):
		if line.length() > 40 and "[" not in line:
			info_line = line
			break
	runner.check(Engine.get_copyright_info()[-1].name in shown, "N10 Credits text names an engine component at %s" % size)
	runner.check(not info_line.is_empty() and info_line in shown, "N10 Credits text carries an engine licence text at %s" % size)
	var at: Array[int] = []
	for heading in ["Wargrid ©", "\nMusic\n", "\nVoice: ", "\nMaps\n", "\nGodot Engine\n", "\nThird-party components in Godot\n"]:
		at.append(shown.find(heading))
	var ordered: bool = at[0] >= 0
	for i in range(1, at.size()):
		ordered = ordered and at[i] > at[i - 1]
	runner.check(ordered, "N10 Credits sections run Wargrid, Music, Voice, Maps, Godot, third-party at %s, got %s" % [size, at])

func test_credits_panel_layout(runner) -> bool:
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var port := SubViewport.new()
		port.size = size
		runner.root.add_child(port)
		var launcher = Launcher.instantiate()
		port.add_child(launcher)
		await runner.process_frame
		await runner.process_frame
		var panel: Control = launcher.get_node("Pages/Credits")
		runner.check(not panel.visible and launcher.get_node("Pages/Play").visible, "N10 Credits page starts hidden at %s" % size)
		launcher.get_node("Sidebar/Nav/Credits").button_pressed = true
		await runner.process_frame
		await runner.process_frame
		var text: RichTextLabel = panel.get_node("Body/Text")
		var legal: Control = panel.get_node("Body/Legal")
		var view := Rect2(Vector2.ZERO, Vector2(size))
		runner.check(panel.visible and view.encloses(panel.get_global_rect()), "N10 Credits page inside the viewport at %s" % size)
		runner.check(not launcher.get_node("Pages/Play").visible, "N10 launcher controls hidden behind Credits at %s" % size)
		runner.check(panel.get_global_rect().encloses(text.get_global_rect()) and panel.get_global_rect().encloses(legal.get_global_rect()) and not text.get_global_rect().intersects(legal.get_global_rect()), "N10 Text and Legal fit the page at %s" % size)
		runner.check("Zhelanov" in text.get_parsed_text(), "N10 Credits text names the composers at %s" % size)
		_credits_wired(runner, text.get_parsed_text(), size)
		launcher.get_node("Sidebar/Nav/Play").button_pressed = true
		runner.check(not panel.visible and launcher.get_node("Pages/Play").visible, "N10 Play returns to the launcher at %s" % size)
		launcher.free()
		port.free()
	return true

func test_online_playtest_record(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, PEER_TICKS)
	_run(main, 10)
	var record: Dictionary = main.playtest_match()
	runner.check(record.mode == "online" and record.build == PlaytestSettings.build_id(), "N-PT1 the online record names its mode and build")
	runner.check(not record.has("tick_hashes"), "N-PT1 the online record carries no tick_hashes")
	runner.check(record.commands == Lockstep.log_lines(online.lockstep.command_log()) and record.commands.size() >= 1, "N-PT1 the record holds the lockstep command lines")
	runner.check(main.playtest_context().over == false, "N-PT1 a running online match is not over")
	main.free()
	return true

func test_online_2v2_record_replays(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 1, true)
	var main = online.main
	SkirmishMain.match_seed = 7
	_peer_packets(online.transport, 2, 4, 140)
	_run(main, 120)
	var record: Dictionary = main.playtest_match()
	runner.check(record.get("teams") == [1, 1, 2, 2] and record.get("bots") == [{"player": 3, "faction": "china"}, {"player": 4, "faction": "frc"}], "T25 a 2v2 record carries teams and bots, got %s %s" % [record.get("teams"), record.get("bots")])
	var bot_lines: int = 0
	for line in record.commands:
		for command: Dictionary in Wire.decode(line).message.commands:
			if command.player in [3, 4]: bot_lines += 1
	runner.check(bot_lines > 0 and record.end_tick > 100, "T25 the record holds bot orders, got %d by tick %d" % [bot_lines, record.end_tick])
	var bots: Array = record.bots.map(func(bot: Dictionary) -> String: return "%d:%s" % [int(bot.player), bot.faction])
	var args := {"map": record.map, "seed": str(int(record.seed)), "bots": ",".join(bots), "oracle-ticks": str(record.end_tick)}
	var path := "user://t25-replay-%d.log" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(record.commands) + "\n")
	file.close()
	var client = ReplayTests.OracleClient.new()
	client._args = args.merged({"replay-log": path})
	client._replay_oracle()
	DirAccess.remove_absolute(path)
	runner.check(client._sim.tick() == record.end_tick and StateHash.digest(client._sim.snapshot()) == record.end_digest, "T25 the recorded 2v2 header and log replay to the recorded digest")
	client.free()
	main.free()
	_restore_statics(before)
	return true

func _launcher(runner, parent: Node, prerelease: bool, search: String = "", page: String = "", first_visit: bool = true):
	if first_visit: LauncherScript.code_applied = false
	var launcher = Launcher.instantiate()
	launcher.prerelease = prerelease
	launcher.search = search
	launcher.page = page
	parent.add_child(launcher)
	await runner.process_frame
	await runner.process_frame
	return launcher

func test_launcher_release_hides_relay(runner) -> bool:
	var saved_settings: String = AudioSettings.path
	var scratch: String = "user://test-launcher-release-%d.cfg" % OS.get_process_id()
	AudioSettings.path = scratch
	DirAccess.remove_absolute(scratch)
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var port := SubViewport.new()
		port.size = size
		runner.root.add_child(port)
		var launcher = await _launcher(runner, port, false)
		_force_visible(launcher)
		await runner.process_frame
		await runner.process_frame
		var relay: LineEdit = launcher.get_node(ONLINE + "/RelayUrl")
		runner.check(not launcher.get_node(ONLINE).visible, "N21 release hides the Online group and the relay field at %s" % size)
		runner.check(relay.text == JoinLink.DEFAULT_RELAY, "N21 release keeps the default relay at %s" % size)
		launcher._set_busy(true)
		runner.check(not relay.editable, "N21 busy locks the hidden relay field at %s" % size)
		launcher._set_busy(false)
		runner.check(relay.editable, "N21 idle unlocks the hidden relay field at %s" % size)
		await _page_controls_ok(runner, launcher, size, "N21", ["Body/Playtest/Online/OnlineHeader", "Body/Playtest/Online/RelayHelp", "Body/Playtest/Online/RelayUrl"])
		launcher.free()
		port.free()
	AudioSettings.path = saved_settings
	DirAccess.remove_absolute(scratch)
	return true

func _page_case(runner, prerelease: bool, search: String, label: String) -> Dictionary:
	var launcher = await _launcher(runner, runner.root, prerelease, search)
	var pages: Control = launcher.get_node("Pages")
	runner.check(launcher._transport == null and not launcher.is_processing(), "N22 page address never connects: %s" % label)
	var result := {"code": pages.get_node("Play/JoinPage/Row/Code").text, "relay": launcher.get_node(ONLINE + "/RelayUrl").text, "relay_visible": launcher.get_node(ONLINE).visible}
	launcher.free()
	return result

func test_launcher_prefills_from_page(runner) -> bool:
	var saved_settings: String = AudioSettings.path
	var scratch: String = "user://test-launcher-prefill-%d.cfg" % OS.get_process_id()
	AudioSettings.path = scratch
	DirAccess.remove_absolute(scratch)
	var both: String = "?code=abc234&relay=wss%3A%2F%2Fx.example%2Fws"
	var release: Dictionary = await _page_case(runner, false, both, "release")
	runner.check(release.code == "ABC234" and release.relay == JoinLink.DEFAULT_RELAY and not release.relay_visible, "N22 release takes the code and ignores ?relay=")
	var dev: Dictionary = await _page_case(runner, true, both, "prerelease")
	runner.check(dev.code == "ABC234" and dev.relay == "wss://x.example/ws" and dev.relay_visible, "N22 prerelease takes the code and the relay")
	var bad_relay: Dictionary = await _page_case(runner, true, "?relay=https%3A%2F%2Fx.example%2Fws&code=ABC2345", "bad relay and code")
	runner.check(bad_relay.relay == JoinLink.DEFAULT_RELAY and bad_relay.code == "", "N22 a bad relay and a 7-character code are ignored")
	var oversize: Dictionary = await _page_case(runner, true, "?code=" + "A".repeat(3000), "oversize")
	runner.check(oversize.code == "", "N22 an oversize query is ignored")
	var first = await _launcher(runner, runner.root, true, both)
	var back = await _launcher(runner, runner.root, true, both, "", false)
	var back_pages: Control = back.get_node("Pages")
	runner.check(first.get_node(JOIN_CARD + "/Row/Code").text == "ABC234" and first.mode == "join", "N22 the first visit takes the code into Join game")
	runner.check(back_pages.get_node("Play/JoinPage/Row/Code").text == "" and back.mode == "skirmish" and back.get_node(ONLINE + "/RelayUrl").text == "wss://x.example/ws", "N22 a return to the launcher drops the code and keeps the relay")
	first.free()
	back.free()
	AudioSettings.path = saved_settings
	DirAccess.remove_absolute(scratch)
	return true

const RELAY_HELP := "Relay server: matches players online. Test builds only; leave it unless you are trying another relay."

func test_launcher_relay_help(runner) -> bool:
	var saved_settings: String = AudioSettings.path
	var scratch: String = "user://test-launcher-relay-help-%d.cfg" % OS.get_process_id()
	AudioSettings.path = scratch
	DirAccess.remove_absolute(scratch)
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		var port := SubViewport.new()
		port.size = size
		runner.root.add_child(port)
		var launcher = await _launcher(runner, port, true)
		_force_visible(launcher)
		await runner.process_frame
		launcher.show_page("Settings")
		await runner.process_frame
		await runner.process_frame
		var help: Label = launcher.get_node(ONLINE + "/RelayHelp")
		var relay: LineEdit = launcher.get_node(ONLINE + "/RelayUrl")
		runner.check(help.is_visible_in_tree() and help.text == RELAY_HELP, "N26 the Settings page shows the exact caption at %s" % size)
		runner.check(help.get_index() == relay.get_index() - 1, "N26 caption sits directly above the relay field at %s" % size)
		var view := Rect2(Vector2.ZERO, Vector2(size))
		runner.check(view.encloses(help.get_global_rect()) and view.encloses(relay.get_global_rect()), "N26 caption and field inside %s" % size)
		launcher.show_page("Play")
		launcher._fail("A very long relay reason that wraps over many lines. ".repeat(8))
		await runner.process_frame
		await runner.process_frame
		var pages: Control = launcher.get_node("Pages")
		var view_rect := Rect2(Vector2.ZERO, Vector2(size))
		runner.check(pages.get_combined_minimum_size().y <= 720.0, "N26 a long Status keeps the worst-case Play page needing at most 720 high at %s, got %s" % [size, pages.get_combined_minimum_size().y])
		runner.check(view_rect.encloses(launcher.get_node("Pages/Play/Footer/Status").get_global_rect()) and view_rect.encloses(launcher.get_node("Pages/Play/Footer/Start").get_global_rect()), "N26 a long Status keeps Status and Start inside the viewport at %s" % size)
		launcher.free()
		var release = await _launcher(runner, port, false, "?relay=wss%3A%2F%2Fx.example%2Fws")
		runner.check(not release.get_node(ONLINE).visible and release._relay_url() == JoinLink.DEFAULT_RELAY, "N26 release hides the caption and ignores ?relay= at %s" % size)
		runner.check(release.get_node("Pages/Play/Body").get_combined_minimum_size().y <= 720.0 or size.y > 720, "N26 release box fits at %s" % size)
		release.free()
		port.free()
	AudioSettings.path = saved_settings
	DirAccess.remove_absolute(scratch)
	return true

func test_copy_link_on_web(runner) -> bool:
	var saved_settings: String = AudioSettings.path
	var scratch: String = "user://test-launcher-copy-%d.cfg" % OS.get_process_id()
	AudioSettings.path = scratch
	DirAccess.remove_absolute(scratch)
	var launcher = await _launcher(runner, runner.root, true, "", "https://wargrid-web-test.fly.dev/")
	launcher._code = "ABC234"
	runner.check(launcher.get_node("Pages/Play/ModeBar/Invite/Box").tooltip_text == LauncherScript.INVITE_TIP_WEB, "N23 the code's tooltip speaks of a link on the web")
	runner.check(launcher._copy_text() == "https://wargrid-web-test.fly.dev/?code=ABC234", "N23 the link carries the code only for the default relay")
	launcher.get_node(ONLINE + "/RelayUrl").text = "wss://x.example/ws"
	runner.check(launcher._copy_text().ends_with("&relay=wss%3A%2F%2Fx.example%2Fws"), "N23 a non-default relay rides along")
	launcher.free()
	var desktop = await _launcher(runner, runner.root, true)
	desktop._code = "ABC234"
	runner.check(desktop.get_node("Pages/Play/ModeBar/Invite/Box").tooltip_text == LauncherScript.INVITE_TIP and desktop._copy_text() == "ABC234", "N23 off the web Copy copies the bare code")
	desktop.free()
	AudioSettings.path = saved_settings
	DirAccess.remove_absolute(scratch)
	return true

func _ic_row(main, transport: FakeTransport, step: int, seen: Array, status: bool = false) -> String:
	var sent: Array = _own_commands(transport)
	var added: PackedStringArray = []
	for command: Dictionary in sent.slice(mini(seen[0], sent.size())): added.append(JSON.stringify(command))
	seen[0] = sent.size()
	var row: String = "%d|sel=%s|bld=%d|insp=%d|place=%s|sub=%s|am=%s|esc=%s|menu=%s|perf=%s|%s" % [step, main.orders.selected_ids, main.orders.selected_building_id, main.orders.inspected_id, main.orders._placement_kind, main.orders._sub_grid, main.orders._attack_move_mode, main._escape_pending(), main.menu_open(), main._perf.visible, ";".join(added)]
	return row + "|refusal=" + main.hud.refusal if status else row

func _ic_esc(main) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ESCAPE
	event.keycode = KEY_ESCAPE
	event.pressed = true
	var pass_on: bool = not main._pause.visible and main._escape_pending()
	main._input(event)
	if pass_on: main._unhandled_input(event)

func _ic_plane(main, id: int) -> Vector2:
	var unit: Dictionary = _entity(main, id)
	return Iso.world_to_plane(Vector2(unit.position[0], unit.position[1]))

func _ic_first_difference(rows: PackedStringArray, expected: PackedStringArray) -> int:
	for i in maxi(rows.size(), expected.size()):
		if i >= rows.size() or i >= expected.size() or rows[i] != expected[i]: return i
	return -1

func test_input_script_online(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var transport: FakeTransport = online.transport
	_peer_packets(transport, 2, 4, 200)
	_run(main, 8)
	runner.check(not _entity(main, 3).is_empty(), "IC2 fixture: the own start unit exists")
	var seen: Array = [0]
	var rows := PackedStringArray()
	var step = func(number: int, frames: int, status: bool = false) -> void:
		_run(main, frames)
		rows.append(_ic_row(main, transport, number, seen, status))
	var commands = func(type: String) -> int: return _own_commands(transport).filter(func(command: Dictionary) -> bool: return command.type == type).size()
	var box = func() -> Array: return [_ic_plane(main, 3) - Vector2.ONE * 40.0, _ic_plane(main, 3) + Vector2.ONE * 40.0]
	var corners: Array = box.call()
	helper.pointer(main, corners[0], MOUSE_BUTTON_LEFT, true)
	helper.pointer(main, corners[1], MOUSE_BUTTON_LEFT, false)
	step.call(1, 3)
	runner.check(main.orders.selected_ids.has(3), "IC2 step 1 took effect")
	helper.right_click(main, Iso.world_to_plane(Vector2(12.5, 18.5)))
	step.call(2, 3)
	runner.check(commands.call("move") == 1, "IC2 step 2 took effect")
	helper.key(main, KEY_S)
	step.call(4, 3)
	runner.check(commands.call("stop") == 0, "IC2 step 4 S on a lone builder sends no stop (3-14)")
	corners = box.call()
	helper.pointer(main, corners[0], MOUSE_BUTTON_LEFT, true)
	helper.key(main, KEY_S)
	helper.pointer(main, corners[1], MOUSE_BUTTON_LEFT, false)
	step.call(6, 3)
	runner.check(commands.call("stop") == 0 and main.orders.selected_ids.has(3), "IC2 step 6 took effect")
	_ic_esc(main)
	step.call(7, 3)
	runner.check(main.orders.selected_ids.is_empty(), "IC2 step 7 took effect")
	_ic_esc(main)
	runner.check(main.menu_open(), "IC2 step 8 opened the menu")
	_ic_esc(main)
	step.call(8, 3)
	runner.check(not main.menu_open(), "IC2 step 8 took effect")
	var at: Vector2 = _ic_plane(main, 3) + Vector2(0, -8)
	helper.pointer(main, at, MOUSE_BUTTON_LEFT, true)
	helper.pointer(main, at, MOUSE_BUTTON_LEFT, false)
	helper.build_key(main, "usa_power_plant")
	step.call(9, 3, true)
	runner.check(not main.orders._placement_kind.is_empty(), "IC2 step 9 took effect")
	helper.key(main, KEY_F3)
	step.call(10, 3)
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	step.call(11, 3)
	runner.check(commands.call("build") == 1, "IC2 step 11 took effect")
	corners = box.call()
	helper.pointer(main, corners[0], MOUSE_BUTTON_LEFT, true)
	helper.key(main, KEY_Q)
	helper.pointer(main, corners[1], MOUSE_BUTTON_LEFT, false)
	runner.check(main.orders._placement_kind.is_empty(), "IC2 step 17 a card key during the drag pressed nothing")
	helper.build_key(main, "usa_power_plant")
	step.call(17, 3)
	runner.check(not main.orders._placement_kind.is_empty(), "IC2 step 17 took effect")
	_ic_esc(main)
	_ic_esc(main)
	step.call(18, 3)
	runner.check(main.orders._placement_kind.is_empty() and not main.orders._sub_grid and main.orders.selected_ids.size() == 1, "IC2 step 18 took effect")
	var first: int = _ic_first_difference(rows, IcRows.IC2_ROWS)
	runner.check(first == -1, "IC2 row %d matches the chain recorded 2026-11-14, got %s" % [first, rows[first] if first >= 0 and first < rows.size() else "no row"])
	main.free()
	return true

func test_launcher_reads_no_page_off_web(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.check(launcher.get("page") == "" and launcher.get("search") == "", "N24 a headless launcher reads no page address")
	launcher.free()
	return true

func _run_until_answered(main, frames: int) -> void:
	for i in frames:
		if main.orders._awaiting_build.is_empty(): return
		BaseScene.tick(main)

func test_hint_outlives_an_earlier_order(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 200)
	_run(main, 8)
	main.orders.selected_ids.assign([3])
	main._refresh()
	var stops = func() -> int: return online.lockstep.command_log().filter(func(command: Dictionary) -> bool: return command.type == "stop" and command.player == 1).size()
	main._submit({"type": "stop", "entity_ids": [3]})
	main.orders.selected_ids.clear()
	main.orders._open_build()
	_run(main, 30)
	runner.check(stops.call() == 1, "RN3 online fixture: the earlier stop was played and answered, got %d" % stops.call())
	runner.check(main.hud.refusal == "Select one builder" and main.get_node("HUD/Hud/RefusalLine").visible, "RN3 online: the earlier order's answer leaves the later hint, got '%s'" % main.hud.refusal)
	main._submit({"type": "stop", "entity_ids": [3]})
	_run(main, 30)
	runner.check(stops.call() == 2 and main.hud.refusal.is_empty() and not main.get_node("HUD/Hud/RefusalLine").visible, "RN3 online: an order sent after the hint clears it, got '%s'" % main.hud.refusal)
	main.free()
	return true

func test_sb2_online_placement_closes_and_reopens(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var transport: FakeTransport = online.transport
	_peer_packets(transport, 2, 4, 200)
	_run(main, 8)
	main.orders.selected_ids.assign([3])
	main._refresh()
	var builds = func() -> int: return _own_commands(transport).filter(func(command: Dictionary) -> bool: return command.type == "build").size()
	helper.build_key(main, "usa_power_plant")
	var kind: String = main.orders._placement_kind
	helper.pointer(main, Iso.world_to_plane(Vector2(-3.5, -3.5)), MOUSE_BUTTON_LEFT, false)
	runner.check(not kind.is_empty() and main.orders._placement_kind.is_empty(), "RA8 a build click closes placement at once")
	_run_until_answered(main, 30)
	runner.check(main.orders._placement_kind == kind and not main.hud.refusal.is_empty(), "RA8 a refusal reopens placement with the same kind, got '%s' '%s'" % [main.orders._placement_kind, main.hud.refusal])
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	runner.check(main.orders._placement_kind.is_empty(), "RA8 an accepted build click closes placement in the same frame")
	helper.build_key(main, "usa_power_plant")
	helper.pointer(main, Iso.world_to_plane(Vector2(14.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	_run_until_answered(main, 30)
	_run(main, 3)
	runner.check(main.orders._awaiting_build.is_empty(), "RA8 the accepted build answer arrives")
	runner.check(builds.call() == 2, "RA8 a placement click while a build answer is pending is ignored, builds %d" % builds.call())
	main.free()
	return true

func test_sb2_online_refusal_keeps_new_gesture(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var transport: FakeTransport = online.transport
	_peer_packets(transport, 2, 4, 200)
	_run(main, 8)
	var count = func(type: String) -> int: return _own_commands(transport).filter(func(command: Dictionary) -> bool: return command.type == type).size()
	var tank: int = main.driver.pump.live().spawn(1, Vector2(8.5, 8.5), "usa_tank")
	_run(main, 2)
	main.orders.selected_ids.assign([3])
	main._refresh()
	helper.build_key(main, "usa_power_plant")
	helper.pointer(main, Iso.world_to_plane(Vector2(-3.5, -3.5)), MOUSE_BUTTON_LEFT, false)
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, true)
	_run_until_answered(main, 30)
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	_run(main, 3)
	runner.check(not main.hud.refusal.is_empty() and count.call("build") == 1, "RA9 a refusal during a selection click does not turn its release into a build, builds %d" % count.call("build"))
	main.orders.selected_ids.assign([3])
	main._refresh()
	helper.build_key(main, "usa_power_plant")
	helper.pointer(main, Iso.world_to_plane(Vector2(-3.5, -3.5)), MOUSE_BUTTON_LEFT, false)
	main.orders.selected_ids.assign([3, tank])
	main.orders.arm_attack_move()
	_run_until_answered(main, 30)
	main.orders.selected_ids.assign([tank])
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	_run(main, 3)
	runner.check(count.call("build") == 2 and count.call("attack_move") == 1, "RA9 a refusal in attack-move mode keeps the attack-move click, builds %d attack moves %d" % [count.call("build"), count.call("attack_move")])
	main.free()
	return true

func test_sb2_online_refusal_after_a_later_gesture(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 200)
	_run(main, 8)
	main._refresh()
	var rows = main.shown_state.units
	var at: int = rows.index_of(3)
	runner.check(at != -1, "RA10 fixture: builder 3 is shown")
	if at == -1: return true
	var second: int = main.driver.pump.live().spawn(1, Vector2(rows.x[at] + 1.0, rows.y[at]), "usa_builder")
	_run(main, 1)
	runner.check(second != -1, "RA10 fixture: a second own builder")
	var ground: Vector2 = Iso.world_to_plane(Vector2(10.5, 10.5))
	var just_three: Array[int] = [3]
	main.orders.groups.save(0, just_three)
	var gestures: Dictionary = {
		"another builder selected": func() -> void:
			main.orders.selected_ids.assign([second])
			main._refresh(),
		"attack move then a ground click": func() -> void:
			main.orders.arm_attack_move()
			helper.pointer(main, ground, MOUSE_BUTTON_LEFT, true)
			helper.pointer(main, ground, MOUSE_BUTTON_LEFT, false),
		"a right-click move": func() -> void: helper.right_click(main, ground),
		"a blocked Supply Depot press": func() -> void: helper.build_key(main, "usa_supply_center"),
		"a recall of a group holding just this builder": func() -> void: helper.key(main, KEY_1),
		"Esc, then the same builder again": func() -> void:
			helper.key(main, KEY_ESCAPE)
			main.orders.selected_ids.assign([3])
			main._refresh(),
		"nothing": func() -> void: pass,
	}
	for gesture: String in gestures:
		main.orders.selected_ids.assign([3])
		main._refresh()
		helper.build_key(main, "usa_power_plant")
		var kind: String = main.orders._placement_kind
		helper.pointer(main, Iso.world_to_plane(Vector2(-3.5, -3.5)), MOUSE_BUTTON_LEFT, false)
		gestures[gesture].call()
		_run_until_answered(main, 30)
		var reopened: bool = main.orders._placement_kind == kind
		runner.check(not kind.is_empty() and main.orders._awaiting_build.is_empty() and not main.hud.refusal.is_empty() and reopened == (gesture == "nothing"), "RA10 %s before the refusal answer: placement reopened %s, got '%s'" % [gesture, gesture == "nothing", main.orders._placement_kind])
		if not main.orders._placement_kind.is_empty(): main.orders._clear_placement()
	main.free()
	return true

func test_online_builder_lost_in_the_click_step(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 200)
	_run(main, 8)
	main.orders.selected_ids.assign([3])
	main._refresh()
	helper.build_key(main, "usa_power_plant")
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	runner.check(not main.orders._awaiting_build.is_empty(), "RA11 fixture: the build click is sent")
	main.driver.pump.live().remove_object(3)
	_run_until_answered(main, 30)
	var errors: int = main._sound.last_requests().filter(func(request: Dictionary) -> bool: return request.cue == "error").size()
	runner.check(main.orders._awaiting_build.is_empty() and main.orders._placement_kind.is_empty() and main.hud.refusal == "Builder lost", "RA11 online, a build refused because its builder died reads Builder lost as offline, got '%s' '%s'" % [main.hud.refusal, main.orders._placement_kind])
	runner.check(errors == 1, "RA11 one error cue for it, got %d" % errors)
	main.free()
	return true

# The builder dies in a tick drained with the answer, after a later gesture: the shown view still has it.
func test_online_builder_lost_in_the_drained_tick(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 200)
	_run(main, 8)
	main.orders.selected_ids.assign([3])
	main._refresh()
	helper.build_key(main, "usa_power_plant")
	helper.pointer(main, Iso.world_to_plane(Vector2(10.5, 10.5)), MOUSE_BUTTON_LEFT, false)
	runner.check(not main.orders._awaiting_build.is_empty(), "RA12 fixture: the build click is sent")
	main.orders.gestures += 1
	var stale: Dictionary = main.shown_state
	main.driver.pump.live().remove_object(3)
	for i in 30:
		if main.orders._awaiting_build.is_empty(): break
		main.shown_state = stale
		BaseScene.tick(main)
	runner.check(main.orders._awaiting_build.is_empty() and main.hud.refusal == "Builder lost", "RA12 online, a builder gone in the drained tick reads Builder lost, got '%s'" % main.hud.refusal)
	main.free()
	return true

func _builder(main, owner: int) -> int:
	var rows = main.driver.pump.live().view_state().units
	for i in rows.size():
		if rows.owner[i] == owner and rows.kinds[rows.kind[i]].ends_with("_builder"): return rows.id[i]
	return -1

func _place(main) -> void:
	main.orders.selected_ids.assign([_builder(main, 1)])
	main._refresh()
	BaseScene.new().build_key(main, "usa_power_plant")

func test_sb2_online_preview_waits_for_step(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var view = main.get_node("WorldView")
	_peer_packets(online.transport, 2, 4, 12)
	_run(main, 8)
	_place(main)
	helper.hover(main, Iso.world_to_plane(Vector2(10.5, 10.5)))
	var tick: int = -1
	for i in 30:
		if main.driver._lockstep.status() == "waiting" and main.driver.pump.live().tick() == tick: break
		tick = main.driver.pump.live().tick()
		_run(main, 1)
	runner.check(main.driver._lockstep.status() == "waiting" and main.driver.preview_answer().get("origin") == Vector2i(10, 10) and view._preview_valid, "RP4 fixture: answered before the stall, got %s %s" % [main.driver._lockstep.status(), main.driver.preview_answer()])
	helper.hover(main, Iso.world_to_plane(Vector2(-3.5, -3.5)))
	_run(main, 1)
	runner.check(main.driver.pump.live().tick() == tick and main.driver.preview_answer().get("origin") == Vector2i(10, 10) and view._preview_valid, "RP4 a stalled frame answers no preview, got %s" % [main.driver.preview_answer()])
	_peer_packets(online.transport, 2, 13, PEER_TICKS)
	_run(main, 1)
	runner.check(main.driver.preview_answer().get("origin") == main.orders._preview_origin and not view._preview_valid, "RP4 the next step answers the current origin, got %s" % [main.driver.preview_answer()])
	main.free()
	return true

func test_sb2_preview_after_catch_up(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 8)
	_run(main, 16)
	_place(main)
	BaseScene.new().hover(main, Iso.world_to_plane(Vector2(10.5, 10.5)))
	var tick: int = main.driver.pump.live().tick()
	runner.check(main.driver.preview_answer().is_empty() and not main.orders._placement_kind.is_empty(), "RP8 fixture: placing with a pending request, got %s" % [main.driver.preview_answer()])
	var builder: int = _builder(main, 1)
	# The peer's build must land on a site it cannot see; this test is about the answer's tick, not fog.
	EconomyFixture.reveal(main.driver.pump.live())
	var free: bool = main.driver.pump.live().preview_build(1, builder, main.orders._placement_kind, Vector2i(10, 10)).ok
	var block := {"type": "build", "builder_id": _builder(main, 2), "building_kind": "usa_power_plant", "origin": [10, 10], "tick": tick + 1, "player": 2, "sequence": 1}
	for t in range(9, PEER_TICKS + 1):
		online.transport.frames.append(Wire.encode(Wire.tick_message(2, t, [block] if t == tick + 1 else [], null)))
	_run(main, 1)
	var answer: Dictionary = main.driver.preview_answer()
	runner.check(main.driver.pump.live().tick() == tick + 2 and free, "RP8 fixture: two ticks in one frame, spot free before, got %d %s" % [main.driver.pump.live().tick() - tick, free])
	runner.check(answer.get("origin") == Vector2i(10, 10) and not answer.ok and main.get_node("WorldView")._preview_valid == answer.ok, "RP8 the answer reflects the second tick (spot taken), got %s" % [answer])
	main.free()
	return true

func test_sb2_rematch_drops_pending_preview(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	main.driver.request_preview({"player": 2, "builder_id": _builder(main, 2), "kind": "usa_power_plant", "origin": Vector2i(10, 10)})
	var old_sim = main.driver.pump.live()
	online.transport.frames.append(_rematch_start(99))
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	runner.check(not is_same(main.driver.pump.live(), old_sim), "RP5 fixture: the rematch built a new match")
	_peer_packets(online.transport, 1, 5, 12)
	_run(main, 2)
	runner.check(main.driver.preview_answer().is_empty() and main.get_node("WorldView")._preview_cells.is_empty(), "RP5 a rematch drops the pending preview, got %s" % [main.driver.preview_answer()])
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func test_sb3_online_two_notes(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_double_build(online)
	_run(main, 10)
	_peer_packets(online.transport, 2, 4, PEER_TICKS)
	main.set_process(true)
	var director = main._sound.director
	var before: int = director.collected_ticks().size()
	var visuals := VisualSpy.new()
	main._visuals = visuals
	main._view.set_visuals(visuals)
	main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	main._drain_notes()
	var ticks: Array[int] = director.collected_ticks().slice(before)
	runner.check(ticks == [5, 6] and main.driver.current().tick == 6, "SB3 one drain collects both catch-up ticks in order, got %s and tick %d" % [ticks, main.driver.current().tick])
	var rows = func(results: Array) -> Array: return results.map(func(result: Dictionary) -> Array: return [result.tick, result.player, result.sequence, result.ok, result.error])
	var faction_rows: Array = [[4, 1, 0, true, ""], [4, 2, 0, true, ""]]
	var build_rows: Array = [[5, 1, 1, true, ""], [5, 1, 2, false, DUE_REJECTION]]
	runner.check(rows.call(director.pending_step(before).results) == faction_rows and rows.call(director.pending_step(before + 1).results) == build_rows, "SB3 sound gets each tick's own results, got %s and %s" % [rows.call(director.pending_step(before).results), rows.call(director.pending_step(before + 1).results)])
	runner.check(rows.call(main.stepped_results) == faction_rows + build_rows, "SB3 stepped results hold both ticks' results in order, got %s" % [rows.call(main.stepped_results)])
	main._refresh()
	runner.check(visuals.ticks == [5, 6], "SB3 the view consumes both ticks' visuals in order, got %s" % [visuals.ticks])
	main.free()
	return true

func test_too_many_orders_note(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_run(main, 1)
	var order := {"type": "move", "entity_ids": range(1, 301), "target": [10.5, 10.5]}
	for i in 200: main._submit(order)
	_run(main, 1)
	var status: String = BaseScene.hud_text(main)
	runner.check(status.contains(RefusalWords.line(main.driver.TOO_MANY_ORDERS)), "N-cap the HUD shows the refused order, got " + status)
	_layout_ok(runner, main, "too many orders")
	main.free()
	return true

# Gate review: a cancel the full outbox refuses at once marks nothing pending, flashes nothing and records no accident.
func test_refused_cancel_marks_nothing(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_run(main, 1)
	main.shown_state.buildings.append({"id": 9001, "kind": "usa_factory", "owner": 1, "completed": true, "origin": [10, 10], "hp": 1000000, "max_hp": 1000000, "queue": [{"id": 77, "kind": "usa_tank", "paid_cost": 800, "work": 0}]})
	main.orders.selected_ids.clear()
	main.orders.selected_building_id = 9001
	online.lockstep._queue_bytes = Wire.MAX_FRAME_BYTES
	main.hud.entry_cancelled.emit(77)
	runner.check(main.hud.pending_cancels.is_empty() and main.orders._last_cancel.is_empty(), "N-cap a cancel refused by the full outbox marks nothing pending and no accident, got %s %s" % [main.hud.pending_cancels, main.orders._last_cancel])
	online.lockstep._queue_bytes = 0
	main.hud.entry_cancelled.emit(77)
	runner.check(main.hud.pending_cancels.has(77) and main.orders._last_cancel.get("kind") == "usa_tank", "N-cap fixture: with room the same cancel is pending, got %s" % [main.hud.pending_cancels])
	main.free()
	return true

func _sent_ticks(transport: FakeTransport) -> Array[int]:
	var ticks: Array[int] = []
	for text in transport.sent:
		var message: Dictionary = Wire.decode(text).message
		if message.type == "tick": ticks.append(message.tick)
	return ticks

func _contiguous(ticks: Array[int], first: int) -> bool:
	for i in ticks.size():
		if ticks[i] != first + i: return false
	return not ticks.is_empty()

func _end_in_catch_up(runner, online: Dictionary, last_peer_tick: int, extra: Array) -> void:
	var transport: FakeTransport = online.transport
	var driver = online.main.driver
	_peer_packets(transport, 1, 4, 8)
	_run(online.main, 12)
	runner.check(driver.current().tick == 9 and driver._credit == 3 and driver.CATCH_UP_STEPS == 2, "SB4 fixture: stalled at tick 9 with credit 3 and two takes per callback, got %d %d %d" % [driver.current().tick, driver._credit, driver.CATCH_UP_STEPS])
	driver.pump.live().remove_object(4)
	driver.pump.live().remove_object(6)
	_peer_packets(transport, 1, 9, 9)
	if last_peer_tick >= 10:
		_peer_stop(transport, 10)
		_peer_packets(transport, 1, 11, last_peer_tick)
	for frame: String in extra: transport.frames.append(frame)
	_run(online.main, 1)
	runner.check(driver.get("_next_tick") == mini(last_peer_tick, 10) + 1, "SB4 fixture: the last frame took tick 9 and, with a peer packet for 10, tick 10, got next %s" % driver.get("_next_tick"))

func test_sb4_take_ahead_past_end(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var driver = online.main.driver
	_end_in_catch_up(runner, online, PEER_TICKS, [])
	runner.check(driver.current().tick == 10 and driver.over() and driver.record().match.status != "ongoing", "SB4 the match ends at tick 10, got %d %s" % [driver.current().tick, driver.record().match])
	runner.check(online.lockstep.command_log().all(func(command: Dictionary) -> bool: return command.tick != 10), "SB4 the take past the end logs no tick-10 command")
	var ticks: Array[int] = _sent_ticks(online.transport)
	runner.check(_contiguous(ticks, 4) and ticks[-1] == 14, "SB4 packets end with 14, each once, no 15, got %s" % [ticks])
	runner.check(_sent_types(online.transport, "over") == 1, "SB4 one over, got %d" % _sent_types(online.transport, "over"))
	runner.check(online.lockstep.status() == "running" and driver.notice() == "", "SB4 status running, no notice, got %s '%s'" % [online.lockstep.status(), driver.notice()])
	runner.check(driver.record().tick == 10, "SB4 record at tick 10, got %d" % driver.record().tick)
	online.main.free()
	return true

func test_sb4_leave_on_end_tick_catch_up(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var driver = online.main.driver
	_end_in_catch_up(runner, online, 9, [Wire.encode({"type": "left", "seat": 1, "after_tick": 9})])
	runner.check(online.lockstep.status() == "running" and not online.lockstep.opponent_left(), "SB4 a leave after the end tick is a normal end, got " + online.lockstep.status())
	runner.check(_sent_types(online.transport, "over") == 1, "SB4 one over, got %d" % _sent_types(online.transport, "over"))
	runner.check(driver.rematch_line() == "P1 USA left the match", "SB4 friend-left line, got '%s'" % driver.rematch_line())
	online.main.free()
	return true

func test_sb4_no_waiting_after_end(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_in_catch_up(runner, online, 9, [])
	_run(main, 3)
	runner.check(online.lockstep.status() == "running" and main.driver.notice() == "", "SB4 no waiting after the end, got %s '%s'" % [online.lockstep.status(), main.driver.notice()])
	runner.check(not BaseScene.hud_text(main).contains("Waiting"), "SB4 no waiting line, got " + BaseScene.hud_text(main))
	main.free()
	return true

func test_sb4_three_callbacks_one_drain(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var driver = main.driver
	_run(main, 10)
	runner.check(driver.current().tick == 4 and driver._credit == driver.MAX_CATCH_UP_CREDIT, "SB4 fixture: stalled at tick 4 with full credit, got %d %d" % [driver.current().tick, driver._credit])
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	for i in 3: main._physics_process(1.0 / 30.0)
	main._drain_notes()
	runner.check(online.lockstep.status() == "running" and driver.notice() == "", "SB4 no self-waiting after three callbacks, got %s '%s'" % [online.lockstep.status(), driver.notice()])
	var tick: int = driver.current().tick
	runner.check(tick == 9, "SB4 three callbacks advance to tick 9, the sixth take waiting for the drain, got %d" % tick)
	_run(main, 3)
	runner.check(driver.current().tick > tick and _contiguous(_sent_ticks(online.transport), 4), "SB4 the ticks go on and own packets stay contiguous, got %d %s" % [driver.current().tick, _sent_ticks(online.transport)])
	main.free()
	return true

func test_sb4_publish_is_not_a_tick(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	var logged: int = online.lockstep.command_log().size()
	var sent: int = online.transport.sent.size()
	var tick: int = main.driver.current().tick
	BaseScene.publish(main)
	runner.check(online.lockstep.command_log().size() == logged and online.transport.sent.size() == sent, "SB4 a publish records and sends nothing")
	_run(main, 1)
	runner.check(main.driver.current().tick == tick + 1, "SB4 the next frame advances one tick, got %d from %d" % [main.driver.current().tick, tick])
	main.free()
	return true

func test_sb4_rematch_starts_from_new_pump(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	var old_lockstep = main.driver._lockstep
	# Tick 0 holds no units, so only another map makes a stale start digest differ from the new one.
	SkirmishMain.map_path = MatchSettings.map_path("dry_wells")
	online.transport.frames.append(_rematch_start(99))
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	var digest: String = StateHash.digest(main.driver.pump.live().snapshot())
	runner.check(old_lockstep.hash_rows()[0] != "0\t" + digest, "SB4 fixture: the old match's tick 0 differs from the rematch's, got %s" % old_lockstep.hash_rows()[0])
	runner.check(not is_same(main.driver._lockstep, old_lockstep) and main.driver._lockstep.hash_rows() == PackedStringArray(["0\t" + digest]), "SB4 the new lockstep's row 0 is the new match's tick-0 digest, got %s" % [main.driver._lockstep.hash_rows()])
	var last: Dictionary = Wire.decode(online.transport.sent[-1]).message
	runner.check(last.type == "tick" and last.tick == 4 and last.get("hash", {}).get("tick") == 0 and last.get("hash", {}).get("value") == digest, "SB4 the last frame is the new tick 4 with that hash, got %s" % [last])
	_run(main, 6)
	# Lockstep.take now refuses any other tick, so the driver's count must restart with the new match.
	runner.check(main.driver.current().tick == 5 and main.driver._lockstep._next_tick == 5 and main.driver.get("_next_tick") == 5, "SB4 the rematch takes ticks 0-4 in order, got %d %d %s" % [main.driver.current().tick, main.driver._lockstep._next_tick, main.driver.get("_next_tick")])
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

# No file: N2 writes and deletes the seat-2 report, and suite shards would race on that path.
func test_sb4_desync_report_ring(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var downloads: Array = []
	main.driver.web = true
	main.driver.download = func(buffer: PackedByteArray, _file_name: String, _mime: String) -> void: downloads.append(buffer)
	_peer_packets(online.transport, 1, 4, 33)
	online.transport.frames.append(Wire.encode(Wire.tick_message(1, 34, [], {"tick": 30, "value": "0000000000000000"})))
	_run(main, 40)
	runner.check(downloads.size() == 1, "SB4 one report download, got %d" % downloads.size())
	var report = JSON.parse_string(downloads[0].get_string_from_utf8()) if downloads.size() == 1 else null
	runner.check(report is Dictionary and report.get("hash_ring") == Array(main.driver.pump.live().hash_ring()) and not report.hash_ring.is_empty(), "SB4 the report's ring is the live ring at the desync")
	runner.check(report is Dictionary and report.tick == 30 and report.hash_rows.size() == 2 and report.hash_rows[-1].begins_with("30\t"), "SB4 the report's rows end with the desync tick 30, got %s" % [report.get("hash_rows") if report is Dictionary else null])
	runner.check(report is Dictionary and report.snapshot.get("tick") == 30 and main.driver.current().tick > 30, "SB4 the report's snapshot is tick 30's job snapshot, not the live state, got %s at %d" % [report.snapshot.get("tick") if report is Dictionary else null, main.driver.current().tick])
	main.free()
	return true

func test_sb4_no_send_after_end(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var driver = main.driver
	_run(main, 10)
	_peer_packets(online.transport, 1, 4, 5)
	_peer_stop(online.transport, 6)
	_peer_packets(online.transport, 1, 7, PEER_TICKS)
	var kept: Array[int] = _sent_ticks(online.transport)
	driver._lockstep._queue.append({"type": "move", "entity_ids": range(1, 20000), "target": [10.5, 10.5], "tick": 9, "player": 2, "sequence": 1})
	for i in 3: main._physics_process(1.0 / 30.0)
	main._drain_notes()
	runner.check(online.lockstep.status() == "ended_protocol" and online.lockstep.end_reason().begins_with("own frame"), "SB4 the oversized own frame ends the match, got %s '%s'" % [online.lockstep.status(), online.lockstep.end_reason()])
	runner.check(_sent_ticks(online.transport) == kept, "SB4 nothing is sent after the failing frame, got %s from %s" % [_sent_ticks(online.transport), kept])
	var factions: Array = online.lockstep.command_log().filter(func(command: Dictionary) -> bool: return command.tick == 4 and command.type == "choose_faction")
	runner.check(factions.size() == 2, "SB4 the recorded tick 4 keeps both faction choices, got %d" % factions.size())
	runner.check(online.lockstep.command_log().any(func(command: Dictionary) -> bool: return command.tick == 6 and command.type == "stop"), "SB4 a note after the end still records its tick 6")
	main.free()
	return true

func test_sb4_foreign_note_ends_match(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var driver = main.driver
	_peer_packets(online.transport, 1, 4, 8)
	_peer_stop(online.transport, 9)
	_peer_packets(online.transport, 1, 10, PEER_TICKS)
	_run(main, 8)
	var t: int = driver.current().tick
	runner.check(t == 8, "SB4 fixture: steady at tick 8 before the stop at 9, got %d" % t)
	var kept: Array[int] = _sent_ticks(online.transport)
	main._physics_process(1.0 / 30.0)
	runner.check(driver.get("_next_tick") == t + 1, "SB4 fixture: one callback takes tick %d only, got %s" % [t, driver.get("_next_tick")])
	var job := SimPump.Job.new()
	job.step = false
	driver.pump.post(job)
	main._physics_process(1.0 / 30.0)
	main._drain_notes()
	runner.check(online.lockstep.status() == "ended_protocol" and online.lockstep.end_reason().begins_with("note at tick"), "SB4 a foreign note between two ticks ends the match, got %s '%s'" % [online.lockstep.status(), online.lockstep.end_reason()])
	runner.check(online.lockstep.command_log().all(func(command: Dictionary) -> bool: return command.tick != t + 1), "SB4 the mispaired tick %d is not recorded" % (t + 1))
	var ticks: Array[int] = _sent_ticks(online.transport)
	runner.check(ticks.size() == kept.size() + 1 and ticks.slice(0, kept.size()) == kept and ticks[-1] == kept[-1] + 1, "SB4 only tick %d's packet is sent, got %s from %s" % [t, ticks, kept])
	runner.check(_sent_types(online.transport, "over") == 0, "SB4 no over after a protocol error, got %d" % _sent_types(online.transport, "over"))
	runner.check(driver.notice() == "Match stopped: game error. Please report it.", "SB4 the HUD shows the plain game error, got '%s'" % driver.notice())
	runner.check(driver.over() and online.transport.closed(), "SB4 the same drain finishes and closes the room")
	main.free()
	return true

func test_sb4_refused_post_ends_match(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var driver = main.driver
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	var kept: Array[int] = _sent_ticks(online.transport)
	var errors := ErrorLog.new()
	OS.add_logger(errors)
	driver.pump.stop()
	var kept_tick: int = driver.pump.live().tick()
	var kept_sequence: int = driver.pump.live().last_sequence(2)
	_run(main, 1)
	runner.check(driver.pump.live().tick() == kept_tick and driver.pump.live().last_sequence(2) == kept_sequence, "PH a refused online post issues and steps nothing, got tick %d" % driver.pump.live().tick())
	runner.check(online.lockstep.status() == "ended_protocol" and online.lockstep.end_reason() == "sim pump refused tick 8", "SB4 a refused job ends the match, got %s '%s'" % [online.lockstep.status(), online.lockstep.end_reason()])
	_run(main, 3)
	OS.remove_logger(errors)
	runner.check(driver.over() and online.transport.closed() and driver.notice() == "Match stopped: game error. Please report it.", "SB4 the refusal closes the room with the plain game error, got '%s'" % driver.notice())
	runner.check(errors.lines.size() == 1 and errors.lines[0].contains("NETPLAY PROTOCOL END sim pump refused tick 8"), "SB4 the technical reason reaches the error log once, got %s" % errors.lines)
	runner.check(main.playtest_match().get("end") == "ended_protocol sim pump refused tick 8", "SB4 the playtest record carries the end reason, got %s" % main.playtest_match().get("end"))
	runner.check(_sent_ticks(online.transport) == kept and _sent_types(online.transport, "over") == 0, "SB4 nothing is sent for the refused tick, got %s from %s" % [_sent_ticks(online.transport), kept])
	main.free()
	return true

func test_sb4_protocol_end_after_win_logs_once(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_end_match(online)
	runner.check(main.driver.over() and online.lockstep.status() == "running", "SB4 the match is won before the late frame, got %s" % online.lockstep.status())
	var errors := ErrorLog.new()
	OS.add_logger(errors)
	online.transport.frames.append(Wire.encode(_start_message("dry_wells", 3)))
	_run(main, 4)
	OS.remove_logger(errors)
	runner.check(online.lockstep.status() == "ended_protocol" and main.driver.notice() == "Match stopped: game error. Please report it.", "SB4 a start on the result panel ends the lockstep, got %s '%s'" % [online.lockstep.status(), main.driver.notice()])
	runner.check(errors.lines.size() == 1 and errors.lines[0].contains("NETPLAY PROTOCOL END unexpected start"), "SB4 a protocol end after the win is logged once, got %s" % errors.lines)
	main.free()
	return true

func test_sb4_step_after_close_takes_no_tick(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var driver = main.driver
	_peer_packets(online.transport, 2, 4, 40)
	_run(main, 8)
	var kept: Array[int] = _sent_ticks(online.transport)
	var kept_tick: int = driver.pump.live().tick()
	main.close_match(true)
	for i in 3:
		driver.step()
		main._drain_notes()
	runner.check(online.lockstep.status() == "running" and online.lockstep.end_reason() == "", "SB4 a step after close does not end the lockstep, got %s '%s'" % [online.lockstep.status(), online.lockstep.end_reason()])
	runner.check(not online.transport.closed(), "SB4 a step after close leaves the transport open")
	runner.check(driver.pump.live().tick() == kept_tick and _sent_ticks(online.transport) == kept, "SB4 no tick is taken after close, got %s from %s" % [_sent_ticks(online.transport), kept])
	main.free()
	return true

func test_ph_peer_command_without_sequence_refused(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_run(main, 10)
	_peer_packets(online.transport, 1, 4, 5)
	online.transport.frames.append(Wire.encode(Wire.tick_message(1, 6, [{"type": "stop", "entity_ids": [3], "tick": 6, "player": 1}], null)))
	_peer_packets(online.transport, 1, 7, PEER_TICKS)
	_run(main, 12)
	runner.check(main.driver.pump.live().last_sequence(1) == 0 and online.lockstep.status() == "running", "PH a peer command without a sequence is refused, as the headless client refuses it, got %d and %s" % [main.driver.pump.live().last_sequence(1), online.lockstep.status()])
	main.free()
	return true

func _tick_text(tick: int) -> String:
	return Wire.encode(Wire.tick_message(2, tick, [], null))

func test_ph_fake_relay_frame_order(runner) -> bool:
	var order := RelayFrameOrder.new()
	runner.check(order.accepts(_tick_text(4)) and order.accepts(_tick_text(5)), "PH relay rule: ticks 4 and 5 are accepted")
	runner.check(not order.accepts(_tick_text(5)), "PH relay rule: tick 5 again is refused")
	runner.check(order.accepts(Wire.encode({"type": "over"})), "PH relay rule: over after a tick is accepted")
	runner.check(not order.accepts(_tick_text(6)), "PH relay rule: a tick after over is refused")
	runner.check(order.refusals == ["tick 5 refused", "tick 6 refused"], "PH relay rule: refusals are recorded, got %s" % [order.refusals])
	runner.check(not order.accepts(Wire.encode({"type": "over"})), "PH relay rule: over twice is refused")
	runner.check(order.accepts(Wire.encode({"type": "again"})), "PH relay rule: again after over is accepted")
	runner.check(not order.accepts(Wire.encode({"type": "again"})), "PH relay rule: again twice is refused")
	order.rematch()
	runner.check(order.accepts(_tick_text(4)), "PH relay rule: a rematch resets the last tick and over")
	runner.check(order.accepts(Wire.encode({"type": "over"})) and order.accepts(Wire.encode({"type": "again"})), "PH relay rule: a rematch resets again")
	var transport := FakeTransport.new()
	transport.expect_refusal = true
	transport.send_text(Wire.encode({"type": "over"}))
	var replies: Array = Array(transport.poll()).map(func(text: String) -> Dictionary: return Wire.decode(text).message)
	runner.check(replies == [{"type": "error", "reason": "invalid message"}], "PH fake relay: an illegal frame queues the relay's error, got %s" % [replies])
	runner.check(transport.closed(), "PH fake relay: and closes")
	var fresh := RelayFrameOrder.new()
	runner.check(not fresh.accepts(Wire.encode({"type": "over"})), "PH relay rule: over before any tick is refused")
	runner.check(not fresh.accepts(Wire.encode({"type": "again"})), "PH relay rule: again before over is refused")
	fresh.rematch()
	runner.check(fresh.accepts(_tick_text(4)), "PH relay rule: tick 4 is accepted after a rematch")
	return true

func test_ph_receive_ends_lockstep_with_undrained_job(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var driver = main.driver
	var transport: FakeTransport = online.transport
	_peer_packets(transport, 1, 4, 7)
	_peer_stop(transport, 8)
	_peer_packets(transport, 1, 9, PEER_TICKS)
	_run(main, 8)
	runner.check(driver.current().tick == 8, "PH fixture: steady at tick 8, got %d" % driver.current().tick)
	var kept: Array[int] = _sent_ticks(transport)
	main._physics_process(1.0 / 30.0)
	runner.check(driver.get("_next_tick") == 9, "PH fixture: one callback takes tick 8 only, got %s" % driver.get("_next_tick"))
	transport.frames.append(Wire.encode({"type": "error", "reason": "room closed"}))
	main._physics_process(1.0 / 30.0)
	main._drain_notes()
	runner.check(online.lockstep.command_log().any(func(command: Dictionary) -> bool: return command.tick == 8 and command.type == "stop"), "PH a receive that ends the lockstep still records the undrained tick")
	runner.check(_sent_ticks(transport) == kept, "PH nothing is sent for it, got %s from %s" % [_sent_ticks(transport), kept])
	runner.check(_sent_types(transport, "over") == 0, "PH no over after the end")
	runner.check(driver.notice() == "Relay: room closed", "PH the HUD names the end, got '%s'" % driver.notice())
	runner.check(driver.over() and transport.closed(), "PH the same drain closes the room")
	runner.check(transport.order.refusals.is_empty(), "PH legal frames only, got %s" % [transport.order.refusals])
	main.free()
	return true

func test_ph_frame_order_through_end_and_rematch(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var transport: FakeTransport = online.transport
	_end_in_catch_up(runner, online, PEER_TICKS, [])
	runner.check(transport.order.refusals.is_empty(), "PH the catch-up end sends only legal frames, got %s" % [transport.order.refusals])
	runner.check(_sent_types(transport, "over") == 1 and _contiguous(_sent_ticks(transport), 4) and online.lockstep.status() == "running", "PH the catch-up end sends one over after contiguous ticks")
	transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	SkirmishMain.map_path = MatchSettings.map_path("dry_wells")
	transport.frames.append(_rematch_start(99))
	_peer_packets(transport, 1, 4, 4)
	_run(main, 1)
	var last: Dictionary = Wire.decode(transport.sent[-1]).message
	runner.check(transport.order.refusals.is_empty() and _sent_types(transport, "again") == 1 and last.type == "tick" and last.tick == 4, "PH the rematch sends only legal frames, got %s and %s" % [transport.order.refusals, last])
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func _preview_fixture(online: Dictionary, peer_to: int = 8) -> int:
	var main = online.main
	_peer_packets(online.transport, 2, 4, peer_to)
	_run(main, 16)
	_place(main)
	BaseScene.new().hover(main, Iso.world_to_plane(Vector2(10.5, 10.5)))
	return main.driver.pump.live().tick()

func test_ph_preview_on_last_job_of_catch_up(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var tick: int = _preview_fixture(online)
	_peer_packets(online.transport, 2, 9, PEER_TICKS)
	main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	var notes: Array[SimPump.Note] = main.driver.drain()
	var previews: int = notes.filter(func(note: SimPump.Note) -> bool: return not note.preview.is_empty()).size()
	runner.check(notes.size() == 2 and previews == 2, "PH a two-tick step call asks for the preview on both jobs, got %d notes and %d previews at tick %d" % [notes.size(), previews, tick])
	runner.check(not notes[-1].preview.is_empty(), "PH including its last job")
	main.free()
	return true

func test_f33_online_red_ghost_refused_after_two_callbacks(runner) -> bool:
	var helper = BaseScene.new()
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_preview_fixture(online)
	var blocked: Vector2 = Iso.world_to_plane(Vector2(-3.5, -3.5))
	helper.hover(main, blocked)
	_peer_packets(online.transport, 2, 9, PEER_TICKS)
	main._physics_process(1.0 / 30.0)
	main._physics_process(1.0 / 30.0)
	main._drain_notes()
	main._refresh()
	var kind: String = main.orders._placement_kind
	var answer: Dictionary = main.driver.preview_answer()
	runner.check(not kind.is_empty() and not answer.get("ok", true) and answer.get("tick", -1) == main.shown_state.tick, "F33 online fixture: the ghost is red for the shown tick after two callbacks, got '%s' %s at tick %d" % [kind, answer, main.shown_state.tick])
	var builds = func() -> int: return _own_commands(online.transport).filter(func(command: Dictionary) -> bool: return command.type == "build").size()
	helper.pointer(main, blocked, MOUSE_BUTTON_LEFT, false)
	_run(main, 2)
	runner.check(builds.call() == 0 and not main.hud.refusal.is_empty() and main.orders._placement_kind == kind, "F33 online: a click on a red ghost after two callbacks sends no build, refuses and stays armed, builds %d '%s' '%s'" % [builds.call(), main.hud.refusal, main.orders._placement_kind])
	main.free()
	return true

func test_ph_preview_on_single_job_when_next_tick_waits(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	var tick: int = _preview_fixture(online)
	_peer_packets(online.transport, 2, tick, tick)
	main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	var notes: Array[SimPump.Note] = main.driver.drain()
	runner.check(notes.size() == 1 and not notes[0].preview.is_empty(), "PH a one-tick step call carries the preview, got %d notes" % notes.size())
	main.free()
	return true

func test_ph_preview_on_steady_step(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_preview_fixture(online, PEER_TICKS)
	main._physics_process(1.0 / 30.0)
	BaseScene.settle(main)
	var notes: Array[SimPump.Note] = main.driver.drain()
	runner.check(notes.size() == 1 and not notes[0].preview.is_empty(), "PH a steady one-credit step call carries the preview, got %d notes" % notes.size())
	main.free()
	return true

func _start_plane(main, seat: int) -> Vector2:
	return main.clamp_camera(Iso.world_to_plane(Vector2(main.driver.first_note.starts[seat]) + Vector2(0.5, 0.5)))

func test_view_player_after_the_online_seat(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var camera: Camera2D = main.get_node("Camera2D")
	runner.check(main.local_player == 2 and main.view_player == 2, "VP1 a seat 2 join views player 2, got %d" % main.view_player)
	runner.check(main.driver.first_note.starts[1] != main.driver.first_note.starts[2] and camera.position == _start_plane(main, 2), "VP1 the camera starts on seat 2's start, got %s" % camera.position)
	var seats: Array[Dictionary] = [{"seat": 1, "team": 1, "controller": "human", "credits": 1111, "faction": "usa"}, {"seat": 2, "team": 2, "controller": "human", "credits": 2222, "faction": "usa"}]
	var sim = MapData.create(MapData.load(Skirmish.MAP_PATH), seats)
	sim.start_match([1, 2] as Array[int])
	main.driver.adopt(sim)
	BaseScene.publish(main)
	var credits: Label = main.get_node("HUD/Hud/TopStrip").find_child("Credits", true, false)
	runner.check(credits.text == "2222", "VP1 the strip shows seat 2's credits, got " + credits.text)
	main.view_player = 1
	_end_match(online)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	SkirmishMain.starts = [2, 1]
	online.transport.frames.append(_rematch_start(99))
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	runner.check(main.view_player == 2 and camera.position == _start_plane(main, 2), "VP1 after a rematch the view is player 2 again, got %d" % main.view_player)
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	return true

func test_pal_two_seat_create_unchanged(runner) -> bool:
	var plain: RefCounted = Skirmish.create()
	var explicit: RefCounted = Skirmish.create(true, "human", Skirmish.Registry.Factions.DEFAULT_SKIRMISH, Skirmish.MAP_PATH, [] as Array[int], 2)
	runner.check(plain.tick_hash() == explicit.tick_hash() and plain.snapshot() == explicit.snapshot(), "PAL two-seat create is unchanged by the seat count")
	return true

func test_pal_three_seat_create(runner) -> bool:
	var sim: RefCounted = Skirmish.create(true, "human", {}, MatchSettings.map_path("broken_crown"), [] as Array[int], 3)
	var state: Dictionary = sim.snapshot()
	var teams: Array = state.players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(teams == [1, 2, 3] and state.match.players == [1, 2, 3] and state.match.status == "setup", "PAL three seats, three teams, in setup, got %s %s" % [teams, state.match])
	return true

func test_pal_three_seat_starts(runner) -> bool:
	var got: Array[int] = MatchSettings.starts("broken_crown", 7, [1, 2, 3] as Array[int])
	var distinct := {}
	for start in got: distinct[start] = true
	runner.check(got.size() == 3 and distinct.size() == 3, "PAL three distinct starts, got " + str(got))
	runner.check(got == MatchSettings.starts("broken_crown", 7, [1, 2, 3] as Array[int]), "PAL three starts are stable for one seed")
	return true

# Online the seat owns nothing until its choose_faction step, so the start selection waits for that view.
func test_match_starts_with_builder_selected(runner) -> bool:
	var before := [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed]
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	runner.check(main.orders.selected_ids.is_empty(), "SS3 online: nothing to select before choose_faction, got %s" % str(main.orders.selected_ids))
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	var start: int = SkirmishScene.start_unit_id(main)
	runner.check(start != -1 and main.orders.selected_ids == [start], "SS3 online: the first view holding the seat's units selects its start builder %d, got %s" % [start, main.orders.selected_ids])
	runner.check(main._sound._unit_voice.stream == null, "SS3 online: no voice")
	main.orders.selected_ids.clear()
	_run(main, 2)
	runner.check(main.orders.selected_ids.is_empty(), "SS3 online: a deselect holds, got %s" % str(main.orders.selected_ids))
	main.driver.pump.live().remove_object(4)
	main.driver.pump.live().remove_object(6)
	_run(main, 2)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	online.transport.frames.append(_rematch_start(99))
	_run(main, 1)
	runner.check(main.orders.selected_ids.is_empty(), "SS4 online rematch: nothing selected before the new choose_faction, got %s" % str(main.orders.selected_ids))
	_peer_packets(online.transport, 1, 4, 12)
	_run(main, 8)
	start = SkirmishScene.start_unit_id(main)
	runner.check(start != -1 and main.orders.selected_ids == [start], "SS4 online rematch: the new start builder %d is selected, got %s" % [start, main.orders.selected_ids])
	main.free()
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]

	online = await _online(runner, 2)
	main = online.main
	var live = main.driver.pump.live()
	live.setup_seat(2, "usa")
	start = SkirmishScene.start_unit_id(main)
	live.remove_object(start)
	BaseScene.publish(main)
	runner.check(main.orders.selected_ids.is_empty() and not main.get_node("HUD/Economy/Card").is_visible_in_tree(), "SS5 start builder gone before the first view: nothing selected, no card, got %s" % str(main.orders.selected_ids))
	live.spawn(2, Vector2(20.5, 20.5), "usa_builder")
	BaseScene.publish(main)
	runner.check(main.orders.selected_ids.is_empty(), "SS5 a later builder is never the start selection, got %s" % str(main.orders.selected_ids))
	main.free()

	online = await _online(runner, 2)
	main = online.main
	var press := InputEventMouseButton.new()
	press.position = main.get_viewport().get_visible_rect().size / 2.0
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	main._unhandled_input(press)
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	runner.check(main.orders.is_selecting() and main.orders.selected_ids.is_empty(), "SS6 a drag begun before the start view keeps the player's selection, got %s" % str(main.orders.selected_ids))
	main.free()

	online = await _online(runner, 2)
	main = online.main
	var note: Control = main.get_node("HUD/Playtest/MarkerDialog")
	note.show()
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	start = SkirmishScene.start_unit_id(main)
	runner.check(start != -1 and main.orders.selected_ids.is_empty(), "SS9 online: the seat's first view under an open note selects nothing, got %s" % str(main.orders.selected_ids))
	note.hide()
	_run(main, 1)
	runner.check(main.orders.selected_ids == [start], "SS9 online: the note closed, the start builder %d is selected, got %s" % [start, main.orders.selected_ids])
	main.free()
	return true

func _player_rows(sim) -> Dictionary:
	var rows := {}
	for player: Dictionary in sim.snapshot().players: rows[player.id] = player
	return rows

static func _restore_match_statics(before: Array) -> void:
	SkirmishMain.map_path = before[0]
	SkirmishMain.starts = before[1]
	SkirmishMain.match_seed = before[2]
	SkirmishMain.factions = before[3]
	SkirmishMain.placement = before[4]
	SkirmishMain.teams = before[5]

static func _restore_statics(before: Array) -> void:
	_restore_match_statics(before)
	Palette.clear_team_colours()

static func _statics() -> Array:
	return [SkirmishMain.map_path, SkirmishMain.starts, SkirmishMain.match_seed, SkirmishMain.factions, SkirmishMain.placement, SkirmishMain.teams]

func test_four_seat_create_teams(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var state: Dictionary = online.main.driver.pump.live().snapshot()
	var teams: Array = state.players.map(func(player: Dictionary) -> int: return player.team)
	var rows: Dictionary = _player_rows(online.main.driver.pump.live())
	runner.check(teams == [1, 1, 2, 2] and state.match.players == [1, 2, 3, 4], "T23 four seats on teams 1 1 2 2, got %s %s" % [teams, state.match.players])
	runner.check(rows.size() == 4 and rows[3].get("faction") == "china" and rows[4].get("faction") == "frc", "T23 bots 3 and 4 are seated with their factions, got %s" % [rows])
	runner.check(not rows[1].has("faction") and not rows[2].has("faction") and state.match.status == "setup", "T23 the humans wait for choose_faction, status %s" % state.match.status)
	var owners: Array = state.entities.map(func(unit: Dictionary) -> int: return unit.owner)
	runner.check(owners.has(3) and owners.has(4) and not owners.has(1) and not owners.has(2), "T23 only the bots have units before the choice, got %s" % [owners])
	online.main.free()
	_restore_statics(before)
	return true

func test_default_create_with_teams_unchanged(runner) -> bool:
	var plain: RefCounted = Skirmish.create()
	var explicit: RefCounted = Skirmish.create(true, "human", Skirmish.Registry.Factions.DEFAULT_SKIRMISH, Skirmish.MAP_PATH, [] as Array[int], 2, [1, 2] as Array[int])
	runner.check(plain.tick_hash() == explicit.tick_hash() and plain.snapshot() == explicit.snapshot(), "T23 an explicit default team list changes nothing")
	runner.check(plain.snapshot().match.status == "ongoing", "T23 the default skirmish still starts ongoing")
	return true

func _start_message_sparse(match_seed: int) -> Dictionary:
	var bots: Array = [{"player": 2, "faction": "china"}, {"player": 4, "faction": "frc"}]
	return {"type": "start", "seats": [1, 3], "delay": 4, "seed": match_seed, "settings": MatchSettings.for_map("broken_crown", bots)}

func _sim_teams(main) -> Array:
	return main.driver.pump.live().snapshot().players.map(func(player: Dictionary) -> int: return player.team)

class OpenTransport extends FakeTransport:
	func is_open() -> bool: return true

func _start_message_no_bots(seats: Array) -> Dictionary:
	return {"type": "start", "seats": seats, "delay": 4, "seed": 5, "settings": MatchSettings.for_map("broken_crown")}

func test_launcher_refuses_a_start_with_a_seat_nobody_plays(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._set_busy(true)
	launcher._seat = 3
	runner.check(not launcher._handle(Wire.encode(_start_message_no_bots([1, 3]))), "T25 seats 1 and 3 without a bot are not accepted")
	runner.check(launcher.get_node("Pages/Play/Footer/Status").text.begins_with("Protocol error") and transport.close_calls == 1, "T25 the launcher shows a protocol error and closes once")
	launcher.free()
	return true

func test_headless_refuses_a_start_with_a_seat_nobody_plays(runner) -> bool:
	var client = HeadlessClient.new()
	client._transport = OpenTransport.new()
	client._seat = 3
	client._start(_start_message_no_bots([1, 3]))
	runner.check(client._status == "ended_settings" and client._reason == MatchSettings.NO_PLAYER and client._sim == null, "T25 the headless client ends on a seat nobody plays, got %s '%s'" % [client._status, client._reason])
	client.free()
	return true

const BAD_START_SEATS: Array = [[1, 1], [2, 3], [1, 2]]

func test_launcher_refuses_a_start_with_bad_seats(runner) -> bool:
	for seats: Array in BAD_START_SEATS:
		var launcher = Launcher.instantiate()
		runner.root.add_child(launcher)
		await runner.process_frame
		var transport := FakeTransport.new()
		launcher._transport = transport
		launcher._set_busy(true)
		launcher._seat = 3
		runner.check(not launcher._handle(Wire.encode(_start_message_no_bots(seats))) and transport.close_calls == 1 and launcher._lockstep == null, "P9S1 the launcher refuses a start with seats %s for seat 3" % [seats])
		runner.check(launcher.get_node("Pages/Play/Footer/Status").text.contains("invalid seats"), "P9S1 the launcher says why for %s, got '%s'" % [seats, launcher.get_node("Pages/Play/Footer/Status").text])
		launcher.free()
	return true

func test_headless_refuses_a_start_with_bad_seats(runner) -> bool:
	for seats: Array in BAD_START_SEATS:
		var client = HeadlessClient.new()
		client._transport = OpenTransport.new()
		client._seat = 3
		client._start(_start_message_no_bots(seats))
		runner.check(client._status == "ended_protocol" and client._reason == "start with invalid seats" and client._lockstep == null, "P9S1 the headless client ends on a start with seats %s for seat 3, got %s '%s'" % [seats, client._status, client._reason])
		client.free()
	return true

func test_headless_refuses_legacy_shaped_room_frames(runner) -> bool:
	var welcome := {"type": "welcome", "seat": 2, "match": "ABC234", "settings": {}}
	for text: String in [Wire.encode(welcome), Wire.encode(welcome.merged({"capacity": 2})), Wire.encode(welcome.merged({"seats": [1, 2]})), Wire.encode({"type": "settings", "settings": {}})]:
		var client = HeadlessClient.new()
		client._transport = OpenTransport.new()
		client._receive(PackedStringArray([text]))
		runner.check(client._status == "ended_protocol", "P9S2 the headless client ends on a frame without capacity or seats: " + text)
		client.free()
	var client = HeadlessClient.new()
	client._transport = OpenTransport.new()
	client._receive(PackedStringArray([Wire.encode(welcome.merged({"capacity": 2, "seats": [1, 2]}))]))
	runner.check(client._status != "ended_protocol" and client._seat == 2, "P9S2 a welcome with capacity and seats is taken, got %s" % client._status)
	client.free()
	return true

func test_headless_host_names_its_seats_and_asks_again_after_a_join(runner) -> bool:
	var client = HeadlessClient.new()
	client._args = {"seats": "2"}
	client._transport = OpenTransport.new()
	client._seat = 1
	client._picked = {2: "usa"}
	client._seat_change(2, 1)
	client._transport.order.seat_left()
	client._seat_change(3, 1)
	client._take_pick({"type": "pick", "seat": 3, "pick": {"faction": "usa"}})
	var asked: Array = client._transport.sent.map(func(text: String) -> Variant: return Wire.decode(text).message).filter(func(message: Dictionary) -> bool: return message.type == "start_request").map(func(message: Dictionary) -> Array: return message.seats)
	runner.check(asked == [[1, 2], [1, 2, 3]], "P9S3 the headless host names its present seats, and asks again after a join the relay may have outrun, got %s" % [asked])
	client.free()
	return true

func _sent_of(client, type: String) -> Array:
	return client._transport.sent.map(func(text: String) -> Variant: return Wire.decode(text).message).filter(func(message: Dictionary) -> bool: return message.type == type)

func test_headless_host_converts_a_left_slot_before_it_asks(runner) -> bool:
	var client = HeadlessClient.new()
	client._args = {"seats": "3", "map": "broken_crown", "bots": "4:frc", "convert-on-left": "2:china"}
	client._transport = OpenTransport.new()
	client._seat = 1
	client._picked = {2: "usa", 3: "usa"}
	client._seat_change(2, 1)
	client._seat_change(3, 1)
	runner.check(_sent_of(client, "start_request").is_empty() and _sent_of(client, "settings").is_empty(), "P9C1 a full room holds the host's start while the slot has not left")
	client._seat_change(2, -1)
	var settings: Array = _sent_of(client, "settings")
	var rows: Array = settings[0].settings.bots if settings.size() == 1 else []
	runner.check(settings.size() == 1 and settings[0].capacity == 2 and rows.map(func(row: Dictionary) -> Array: return [int(row.player), row.faction, int(row.get("team", 2))]) == [[2, "china", 1], [4, "frc", 2]], "P9C1 the left slot goes out as an allied bot with the capacity one lower, got %s" % [settings])
	var asked: Array = _sent_of(client, "start_request")
	runner.check(asked.size() == 1 and asked[0].seats == [1, 3], "P9C1 and the host asks for seats 1 and 3 once, got %s" % [asked])
	client.free()
	return true

func test_headless_guest_leaves_after_the_named_seat_joins(runner) -> bool:
	var client = HeadlessClient.new()
	client._args = {"leave-after-joined": "3"}
	client._transport = OpenTransport.new()
	client._seat = 2
	client._seat_change(1, 1)
	runner.check(client._status == "", "P9C2 a join of another seat keeps the guest in")
	client._seat_change(3, 1)
	runner.check(client._status == "left", "P9C2 the guest leaves when seat 3 joins, got '%s'" % client._status)
	client.free()
	return true

func test_headless_refuses_bad_swap_controls(runner) -> bool:
	var bad_args: Array[Dictionary] = [
		{"seats": "3", "convert-on-left": "2"}, {"seats": "3", "convert-on-left": "2:nobody"}, {"seats": "3", "convert-on-left": "x:china"},
		{"seats": "3", "convert-on-left": "1:china"}, {"seats": "3", "convert-on-left": "4:china"},
		{"convert-on-left": "2:china"}, {"seats": "2", "convert-on-left": "2:china"},
		{"seats": "3", "convert-on-left": "2:china", "lobby-maps": "broken_crown"},
		{"leave-after-joined": "0"}, {"leave-after-joined": "x"},
	]
	for args: Dictionary in bad_args:
		var client = HeadlessClient.new()
		client._args = args
		runner.check(client._lobby_error() != "", "P9C3 %s is refused" % [args])
		client.free()
	for args: Dictionary in [{"seats": "3", "convert-on-left": "2:china"}, {"leave-after-joined": "3"}]:
		var client = HeadlessClient.new()
		client._args = args
		runner.check(client._lobby_error() == "", "P9C3 %s is accepted, got '%s'" % [args, client._lobby_error()])
		client.free()
	return true

func test_headless_sparse_start_keeps_its_teams(runner) -> bool:
	var want: Array[int] = [1, 2, 1, 2]
	for pump in [false, true]:
		var client = HeadlessClient.new()
		client._transport = OpenTransport.new()
		client._seat = 3
		client._args = {"pump": ""} if pump else {}
		client._start(_start_message_sparse(7))
		var teams: Array = client._sim.snapshot().players.map(func(player: Dictionary) -> int: return player.team)
		runner.check(teams == want and client._chosen == MatchSettings.starts("broken_crown", 7, want), "T26 the headless start (pump %s) keeps the sparse teams, got %s %s" % [pump, teams, client._chosen])
		if pump:
			runner.check(client._driver.teams() == want, "T26 the --pump driver gets the teams too, got %s" % [client._driver.teams()])
			var report: Dictionary = client._driver._report()
			runner.check(report.map == "broken_crown" and report.seed == 7 and report.starts == client._chosen and report.bots == [{"player": 2, "faction": "china"}, {"player": 4, "faction": "frc"}], "T26 the --pump driver's report names the setup, got %s %s %s %s" % [report.map, report.seed, report.starts, report.bots])
			client._driver.pump.stop()
		client.free()
	return true

# Task 8: P2's empty slot became an ally bot that keeps number 2; bot 4 is the enemy.
func _start_message_ally(match_seed: int) -> Dictionary:
	var bots: Array = [{"player": 2, "faction": "china", "team": 1}, {"player": 4, "faction": "frc"}]
	return {"type": "start", "seats": [1, 3], "delay": 4, "seed": match_seed, "settings": MatchSettings.for_map("broken_crown", bots)}

func test_converted_ally_start_reads_the_bot_teams(runner) -> bool:
	var before: Array = _statics()
	var want: Array[int] = [1, 1, 1, 2]
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	launcher._transport = FakeTransport.new()
	launcher._seat = 3
	launcher._start(Wire.decode(Wire.encode(_start_message_ally(7))).message)
	var main = runner.root.get_tree().current_scene
	main.set_physics_process(false)
	main.set_process(false)
	runner.check(_sim_teams(main) == want and main.driver.teams() == want, "P9T2 the launcher's start puts bot 2 on the humans' team, got %s %s" % [_sim_teams(main), main.driver.teams()])
	runner.check(SkirmishMain.starts == MatchSettings.starts("broken_crown", 7, want), "P9T2 and places the starts by those teams, got %s" % [SkirmishMain.starts])
	main.driver._start_tick = main.driver.current().tick
	runner.check(main.driver._start_line() == "You, P1 and Bot 2 (China) vs Bot 1 (FRC)", "P9T3 the start line names the ally bot beside you, numbered after the enemy bot, got '%s'" % main.driver._start_line())
	main.free()
	_restore_statics(before)
	var client = HeadlessClient.new()
	client._transport = OpenTransport.new()
	client._seat = 3
	client._args = {"pump": ""}
	client._start(_start_message_ally(7))
	var teams: Array = client._sim.snapshot().players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(teams == want and client._driver.teams() == want, "P9T2 the headless start and its driver read the same teams, got %s %s" % [teams, client._driver.teams()])
	client._driver.pump.stop()
	client.free()
	return true

func _start_message_all_allies() -> Dictionary:
	var bots: Array = [{"player": 2, "faction": "china", "team": 1}]
	return {"type": "start", "seats": [1, 3], "delay": 4, "seed": 7, "settings": MatchSettings.for_map("broken_crown", bots)}

func test_start_without_an_enemy_bot_is_refused(runner) -> bool:
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._set_busy(true)
	launcher._seat = 3
	runner.check(not launcher._handle(Wire.encode(_start_message_all_allies())) and transport.close_calls == 1 and launcher._lockstep == null, "P9T4 the launcher refuses a start whose only bot plays with the humans")
	runner.check(launcher.get_node("Pages/Play/Footer/Status").text == MatchSettings.NO_ENEMY, "P9T4 and says why, got '%s'" % launcher.get_node("Pages/Play/Footer/Status").text)
	launcher.free()
	var client = HeadlessClient.new()
	client._transport = OpenTransport.new()
	client._seat = 3
	client._start(_start_message_all_allies())
	runner.check(client._status == "ended_settings" and client._reason == MatchSettings.NO_ENEMY and client._sim == null, "P9T4 the headless client ends on it too, got %s '%s'" % [client._status, client._reason])
	client.free()
	return true

func test_sparse_seats_keep_their_teams_through_start_and_rematch(runner) -> bool:
	var before: Array = _statics()
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._seat = 3
	launcher._start(_start_message_sparse(7))
	var main = runner.root.get_tree().current_scene
	main.set_physics_process(false)
	main.set_process(false)
	var want: Array[int] = [1, 2, 1, 2]
	runner.check(_sim_teams(main) == want and main.driver.teams() == want, "T24 seats 1 and 3 with bots 2 and 4 start as human, bot, human, bot, got %s" % [_sim_teams(main)])
	runner.check(SkirmishMain.starts == MatchSettings.starts("broken_crown", 7, want), "T24 the first start places the starts by those teams, got %s" % [SkirmishMain.starts])
	_peer_packets(transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	for _pass in 2:
		for bot: int in [2, 4]: SeatFixture.defeat(main.driver.pump.live(), bot)
	_run(main, 2)
	transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	transport.frames.append(Wire.encode(_start_message_sparse(99)))
	_peer_packets(transport, 1, 4, 4)
	_run(main, 1)
	runner.check(_sim_teams(main) == want and main.driver.teams() == want, "T24 the rematch keeps the same teams, got %s" % [_sim_teams(main)])
	runner.check(SkirmishMain.starts == MatchSettings.starts("broken_crown", 99, want), "T24 the rematch places the starts by those teams, got %s" % [SkirmishMain.starts])
	main.free()
	_restore_statics(before)
	return true

func test_2v2_rematch_keeps_bots_teams_and_allowed(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	# FRC leaves a rebuild hole behind its first dead building, so a second pass.
	for _pass in 2:
		for bot: int in [3, 4]: SeatFixture.defeat(main.driver.pump.live(), bot)
	_run(main, 2)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	online.transport.frames.append(Wire.encode(_start_message_2v2(99)))
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	var sim = main.driver.pump.live()
	var teams: Array = sim.snapshot().players.map(func(player: Dictionary) -> int: return player.team)
	var rows: Dictionary = _player_rows(sim)
	runner.check(teams == [1, 1, 2, 2] and rows[3].get("faction") == "china" and rows[4].get("faction") == "frc", "T23 the rematch rebuilds four seats with the bots' factions, got %s %s" % [teams, rows])
	runner.check(main.driver._lockstep.allowed(1) == [1, 3, 4] and main.driver._lockstep.bots() == [3, 4], "T23 the new lockstep keeps the allowed sets")
	runner.check(SkirmishMain.starts == MatchSettings.starts("broken_crown", 99, MatchSettings.teams(2, 2)), "T23 the rematch places four starts for the new seed, got %s want %s teams %s" % [SkirmishMain.starts, MatchSettings.starts("broken_crown", 99, MatchSettings.teams(2, 2)), main.driver.teams()])
	main.free()
	_restore_statics(before)
	return true

func test_2v2_create_sets_player_colours(runner) -> bool:
	var before: Array = _statics()
	var want := {false: ["628ffa", "0e92a7", "d6120c", "ec8600"], true: ["2f7bff", "00d8e8", "ff2f45", "ff7a00"]}
	for seat: int in [1, 2]:
		var online: Dictionary = await _online(runner, seat, true)
		for bright: bool in [false, true]:
			var got: Array = [1, 2, 3, 4].map(func(owner: int) -> String: return View.owner_color(owner, bright).to_html(false))
			runner.check(got == want[bright], "T23 seat %d, Neon %s: the host blue, the guest teal, bots red and orange in both windows, got %s" % [seat, bright, got])
		online.main.free()
	_restore_match_statics(before)
	var plain: Dictionary = await _online(runner, 2)
	runner.check(View.owner_color(1) == Palette.OWNER_BASE[0] and View.owner_color(2) == Palette.OWNER_BASE[1], "T23 a 1v1 create after a 2v2 is back to today's colours")
	plain.main.free()
	var left: Dictionary = await _online(runner, 2, true)
	left.main.change_scene = func(_path: String) -> void: pass
	left.main.get_node("HUD/ResultPanel").change_setup_pressed.emit()
	runner.check(View.owner_color(2) == Palette.OWNER_BASE[1], "T23 leaving a 2v2 drops its colours")
	left.main.free()
	_restore_statics(before)
	return true

func test_right_click_teammate_moves(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	var own: Dictionary = {}
	var mate: Dictionary = {}
	for unit: Dictionary in main.driver.pump.live().snapshot().entities:
		if unit.owner == 2 and own.is_empty(): own = unit
		if unit.owner == 1 and mate.is_empty(): mate = unit
	runner.check(not own.is_empty() and not mate.is_empty(), "T23 fixture: both teammates have a unit")
	main.orders.selected_ids.assign([own.id])
	var plane: Vector2 = Iso.world_to_plane(Vector2(mate.position[0], mate.position[1])) + Vector2(0, -8)
	runner.check(main._view.pick_target(plane, 3) == mate.id, "T23 fixture: the click lands on the teammate's unit, not on the ground")
	BaseScene.new().right_click(main, plane)
	_run(main, 20)
	var types: Array = _own_commands(online.transport).map(func(command: Dictionary) -> String: return command.type)
	runner.check(types == ["move"] and online.lockstep.rejections().is_empty(), "T23 a right-click on the teammate's unit is one move and no refusal, got %s" % [types])
	main.free()
	_restore_statics(before)
	return true

const HOST_LEFT: String = "The host left. The match is over."
const OUT_LINE: String = "You are out. Your teammate plays on: watch the whole map, or leave from the menu (Esc)."
const HOST_OUT_LINE: String = "You are out. Your teammate plays on: watch the whole map, and stay, since leaving ends the match for everyone."
const START_LINE: String = "You and P1 USA vs Bot 1 (China), Bot 2 (FRC)"
const STALL_LINE: String = "Waiting for your teammate…"

func _outcome(main) -> String:
	return main.get_node("HUD/ResultPanel/Center/Card/Box/Outcome").text

func _defeat_bots(main) -> void:
	# FRC leaves a rebuild hole behind its first dead building, so a second pass.
	for _pass in 2:
		for bot: int in [3, 4]: SeatFixture.defeat(main.driver.pump.live(), bot)

func _host_leaves_2v2(runner) -> Dictionary:
	var online: Dictionary = await _online(runner, 2, true)
	_peer_packets(online.transport, 1, 4, 40)
	online.lockstep.receive('{"type":"left","seat":1,"after_tick":40}')
	_run(online.main, 80)
	return online

func _guest_quits_2v2(runner) -> Dictionary:
	var online: Dictionary = await _online(runner, 1, true)
	_peer_packets(online.transport, 2, 4, 40)
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run(online.main, 80)
	return online

func test_host_left_panel(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _host_leaves_2v2(runner)
	var main = online.main
	runner.check(online.lockstep.status() == "ended_left" and main.get_node("HUD/ResultPanel").visible and _outcome(main) == "Match ended", "T26 the host leaving a 2v2 shows Match ended, got %s '%s'" % [online.lockstep.status(), _outcome(main)])
	runner.check(_panel_line(main) == HOST_LEFT, "T26 the guest reads the host-left line, got '%s'" % _panel_line(main))
	runner.check(not _play_again_button(main).visible and _focus_owner(main) == main.get_node(BACK_TO_MENU), "T26 Play again hidden, Back to menu focused")
	runner.check(main.get_node(BACK_TO_MENU).theme_type_variation == &"PrimaryButton", "T26 Back to menu is the primary button when it is the only one")
	main.free()
	_restore_statics(before)
	return true

func test_teammate_quit_panel(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _guest_quits_2v2(runner)
	var main = online.main
	runner.check(online.lockstep.status() == "ended_left" and main.get_node("HUD/ResultPanel").visible and _outcome(main) == "Match ended", "T26 the teammate quitting shows Match ended, got %s '%s'" % [online.lockstep.status(), _outcome(main)])
	runner.check(_panel_line(main) == "P2 USA left the match" and not _play_again_button(main).visible, "T26 the host reads who left, Play again hidden, got '%s'" % _panel_line(main))
	main.free()
	_restore_statics(before)
	return true

func test_leave_line_once(runner) -> bool:
	var before: Array = _statics()
	var quit: Dictionary = await _guest_quits_2v2(runner)
	var quit_text: String = BaseScene.hud_text(quit.main)
	runner.check(quit_text.count("P2 USA left the match") == 1 and not quit_text.contains("disconnected"), "T26 a quit: the leave line shows once, got " + quit_text)
	quit.main.free()
	var drop: Dictionary = await _host_leaves_2v2(runner)
	var drop_text: String = BaseScene.hud_text(drop.main)
	runner.check(drop_text.count(HOST_LEFT) == 1 and not drop_text.contains("disconnected"), "T26 a drop: the host-left line shows once, got " + drop_text)
	drop.main.free()
	var online: Dictionary = await _online(runner, 1, true)
	var main = online.main
	_peer_packets(online.transport, 2, 4, 40)
	_run(main, 20)
	SeatFixture.defeat(main.driver.pump.live(), 2)
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run(main, 40)
	runner.check(online.lockstep.status() == "running" and main.driver.current().tick > 42 and not main.get_node("HUD/ResultPanel").visible, "T26 fixture: the host plays on after the defeated guest left, got %s at %d" % [online.lockstep.status(), main.driver.current().tick])
	_defeat_bots(main)
	_run(main, 2)
	var text: String = BaseScene.hud_text(main)
	runner.check(_outcome(main) == "Victory" and text.count("P2 USA left the match") == 1, "T26 play on, then the end: Victory and the leave line once, got '%s' %s" % [_outcome(main), text])
	main.free()
	_restore_statics(before)
	return true

func test_one_v_one_leave_line_under_victory(runner) -> bool:
	var online: Dictionary = await _online(runner, 1)
	var main = online.main
	_opponent_leaves(online)
	runner.check(_outcome(main) == "Victory" and _panel_line(main) == "P2 USA left the match", "T26 a 1v1 leave reads the 7-20 line under Victory, got '%s' '%s'" % [_outcome(main), _panel_line(main)])
	runner.check(BaseScene.hud_text(main).count("P2 USA left the match") == 1 and _play_again_button(main).visible and _play_again_button(main).disabled, "T26 the line shows once and Play again stays, disabled")
	runner.check(main.get_node(BACK_TO_MENU).theme_type_variation == &"", "T26 beside Play again, Back to menu keeps the secondary look")
	main.free()
	return true

func test_ended_send_status_and_line(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	online.transport.is_refused = true
	_run(main, 2)
	runner.check(online.lockstep.status() == "ended_send", "T26 a refused send ends the match as ended_send, got " + online.lockstep.status())
	runner.check(BaseScene.hud_text(main).contains("Connection to relay lost") and not main.get_node("HUD/ResultPanel").visible, "T26 the line reads as a relay loss, got " + BaseScene.hud_text(main))
	main.free()
	return true

func _first_cells(main) -> Array:
	var cells: Array = main.get_node("HUD/ResultPanel/Center/Card/Box/Table").get_children()
	var names: Array = []
	for at in range(0, cells.size(), 4): names.append(cells[at].text)
	return names

func test_rows_mark_bot_and_teammate_grouped(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	_defeat_bots(main)
	_run(main, 2)
	var want: Array = ["", "Your team", "P2 USA (you)", "P1 USA (teammate)", "Enemy bots", "Bot 1 (China)", "Bot 2 (FRC)"]
	runner.check(_outcome(main) == "Victory" and _first_cells(main) == want, "T26 grouped rows, you first, the teammate marked, bots by their lobby names, got '%s' %s" % [_outcome(main), _first_cells(main)])
	var cells: Array = main.get_node("HUD/ResultPanel/Center/Card/Box/Table").get_children()
	runner.check(cells.size() == 28 and [5, 6, 7, 17, 18, 19].all(func(at: int) -> bool: return cells[at].text.is_empty()), "T26 a group row holds only its title, got %d cells" % cells.size())
	var colours: Array = main._result_rows(main.shown_state).filter(func(row: Dictionary) -> bool: return row.has("name")).map(func(row: Dictionary) -> Color: return row.get("colour", Color.BLACK))
	runner.check(colours == [2, 1, 3, 4].map(func(owner: int) -> Color: return View.owner_color(owner)), "T26 each grouped row carries its owner colour, got %s" % [colours])
	if cells.size() == 28: runner.check([8, 12, 20, 24].all(func(at: int) -> bool: return cells[at].get_theme_stylebox("normal").content_margin_left >= 14.0), "T26 the name cells leave room for the owner square")
	main.free()
	_restore_statics(before)
	return true

func test_stall_line_teammate(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	_run(online.main, 12)
	var text: String = BaseScene.hud_text(online.main)
	runner.check(online.lockstep.status() == "waiting" and text.contains(STALL_LINE) and not text.contains("Waiting for player"), "T26 a 2v2 stall waits for the teammate, got " + text)
	online.main.free()
	_restore_statics(before)
	return true

func _all_chose(main) -> bool:
	return main.driver.current().view.players.all(func(player: Dictionary) -> bool: return player.has("faction"))

func test_start_line_five_seconds(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	var driver = main.driver
	_peer_packets(online.transport, 1, 4, 220)
	var first: int = -1
	var wrong: Array = []
	var shown: bool = false
	for frame in 400:
		_run(main, 1)
		var tick: int = driver.current().tick
		if first < 0 and _all_chose(main): first = tick
		var want: String = START_LINE if first >= 0 and tick < first + 150 else ""
		if driver.notice() != want: wrong.append([tick, driver.notice()])
		if driver.notice() == START_LINE and BaseScene.hud_text(main).contains(START_LINE): shown = true
		if tick >= 200: break
	runner.check(first > 0 and wrong.is_empty() and driver.current().tick >= first + 150, "T26 the start line shows for 150 ticks from tick %d, wrong at %s" % [first, wrong])
	runner.check(shown, "T26 the start line reaches the HUD")
	_defeat_bots(main)
	_run(main, 2)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	online.transport.frames.append(Wire.encode(_start_message_2v2(99)))
	_peer_packets(online.transport, 1, 4, 30)
	_run(main, 10)
	runner.check(driver.current().tick < 30 and driver.notice() == START_LINE, "T26 a rematch shows the start line again, got '%s' at %d" % [driver.notice(), driver.current().tick])
	main.free()
	_restore_statics(before)
	return true

func test_defeated_guest_notice(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	runner.check(online.lockstep.status() == "running" and main.driver.current().tick > 5, "T26 fixture: the match runs, got %s" % online.lockstep.status())
	SeatFixture.defeat(main.driver.pump.live(), 2)
	_run(main, 2)
	runner.check(online.lockstep.status() == "running" and main.driver.notice() == OUT_LINE and BaseScene.hud_text(main).contains(OUT_LINE), "T26 a defeated guest reads the watch line while the teammate plays on, got '%s'" % main.driver.notice())
	runner.check(not main.get_node("HUD/ResultPanel").visible, "T26 no result panel while the teammate plays on")
	main.free()
	var host: Dictionary = await _online(runner, 1, true)
	_peer_packets(host.transport, 2, 4, PEER_TICKS)
	_run(host.main, 8)
	SeatFixture.defeat(host.main.driver.pump.live(), 1)
	_run(host.main, 2)
	runner.check(host.lockstep.status() == "running" and host.main.driver.notice() == HOST_OUT_LINE and BaseScene.hud_text(host.main).contains(HOST_OUT_LINE), "T26 a defeated host is told to keep the window open for the bots, got '%s'" % host.main.driver.notice())
	host.main.free()
	_restore_statics(before)
	return true

func test_defeated_player_cannot_ping(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	runner.check(main.can_ping(), "Q8 fixture: a guest in play can ping")
	SeatFixture.defeat(main.driver.pump.live(), 2)
	_run(main, 2)
	main.orders.arm_ping()
	runner.check(online.lockstep.status() == "running" and main.driver.can_ping() and not main.can_ping() and not main.orders.ping_armed and not main.hud._ping.visible, "Q8 a defeated guest has no ping while the teammate plays on")
	runner.check(main.driver.view_team() == 0, "Q8 the defeated guest watches the whole map, got team %d" % main.driver.view_team())
	main.free()
	_restore_statics(before)
	return true

const ALLY_BOT_OUT_LINE: String = "You are out. Your ally bot plays on: watch the whole map, or leave from the menu (Esc)."

# Seats 1 and 3 with the ally bot 2, seen from `seat`; the other human's packets run to PEER_TICKS.
func _ally_match(runner, seat: int):
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._seat = seat
	launcher._start(_start_message_ally(7))
	var main = runner.root.get_tree().current_scene
	main.set_physics_process(false)
	main.set_process(false)
	_peer_packets(transport, 4 - seat, 4, PEER_TICKS)
	_run(main, 8)
	return main

func test_out_line_when_only_the_ally_bot_plays_on(runner) -> bool:
	var before: Array = _statics()
	var main = await _ally_match(runner, 3)
	for seat: int in [1, 3]: SeatFixture.defeat(main.driver.pump.live(), seat)
	_run(main, 2)
	runner.check(main.driver.notice() == ALLY_BOT_OUT_LINE, "Q8 both humans out, the ally bot plays on, got '%s'" % main.driver.notice())
	runner.check(main.driver.leave_question() == "Leave the match? Your ally bot plays on against the bots.", "Q8 the guest's question names the ally bot, got '%s'" % main.driver.leave_question())
	main.free()
	_restore_statics(before)
	return true

func test_defeated_host_lines_follow_the_humans_in(runner) -> bool:
	var before: Array = _statics()
	var main = await _ally_match(runner, 1)
	SeatFixture.defeat(main.driver.pump.live(), 1)
	_run(main, 2)
	runner.check(main.driver.notice() == HOST_OUT_LINE, "Q8 a defeated host asks to stay while a human plays on, got '%s'" % main.driver.notice())
	runner.check(main.driver.leave_question() == "Leave the match? Leaving ends the match for your friend.", "Q8 and its question names the consequence, got '%s'" % main.driver.leave_question())
	SeatFixture.defeat(main.driver.pump.live(), 3)
	_run(main, 2)
	runner.check(main.driver.notice() == ALLY_BOT_OUT_LINE, "Q8 with only bots in, the host may leave, got '%s'" % main.driver.notice())
	runner.check([main.driver.leave_question(), main.driver.quit_question()] == ["Leave the match? The match ends for everyone still watching.", "Quit the game? The match ends for everyone still watching."], "Q8 the host's questions state the consequence without pressure, got '%s' / '%s'" % [main.driver.leave_question(), main.driver.quit_question()])
	main.free()
	_restore_statics(before)
	return true

func test_converted_ally_defeat_lines(runner) -> bool:
	var before: Array = _statics()
	var main = await _ally_match(runner, 1)
	main.hud.now_msec = func() -> int: return 0
	for _pass in 2: SeatFixture.defeat(main.driver.pump.live(), 2)
	_run(main, 2)
	var names: RichTextLabel = main.get_node("HUD/Hud/AlertLine/Row/Names")
	runner.check(names.visible and names.get_parsed_text() == "Bot 2 has been defeated", "Q10 the converted ally bot's defeat line, numbered after the enemy bot, got '%s'" % names.get_parsed_text())
	for seat: int in [1, 3]: SeatFixture.defeat(main.driver.pump.live(), seat)
	_run(main, 2)
	var reason: Label = main.get_node("HUD/ResultPanel/Center/Card/Box/Reason")
	runner.check(_outcome(main) == "Defeat" and reason.visible and reason.text == "Your team lost its last base building", "Q10 the converted room's reason line is the team's, got '%s' '%s'" % [_outcome(main), reason.text])
	main.free()
	_restore_statics(before)
	return true

func _notice_clear(runner, main, line: String, label: String) -> void:
	var notice: Control = main.get_node("HUD/Hud/Notice")
	var text: Label = main.get_node("HUD/Hud/Notice/Text")
	runner.check(notice.is_visible_in_tree() and text.text == line, "T26 %s: the notice reads '%s', got '%s'" % [label, line, text.text])
	var panels: Dictionary = BaseScene.hud_panels(main)
	var rect: Rect2 = panels.get("HUD/Hud/Notice", Rect2())
	runner.check(main.get_viewport().get_visible_rect().encloses(rect), "T26 %s: the notice inside the view, rect %s" % [label, rect])
	for path: String in panels:
		if path != "HUD/Hud/Notice": runner.check(not rect.intersects(panels[path]), "T26 %s: the notice clear of %s, %s and %s" % [label, path, rect, panels[path]])

func _panel_fits(runner, main, heading: String, line: String, label: String) -> void:
	var box: String = "HUD/ResultPanel/Center/Card/Box/"
	var card: Rect2 = main.get_node("HUD/ResultPanel/Center/Card").get_global_rect()
	runner.check(main.get_viewport().get_visible_rect().encloses(card), "T26 %s: the card inside the view, card %s" % [label, card])
	for part: String in ["Outcome", "Reason", "Status", "Length", "Table", "Buttons"]:
		if main.get_node(box + part).visible: runner.check(card.grow(-16.0).encloses(main.get_node(box + part).get_global_rect()), "T26 %s: %s inside the card" % [label, part])
	runner.check(not main.get_node(box + "Table").get_global_rect().intersects(main.get_node(box + "Buttons").get_global_rect()), "T26 %s: buttons clear of the table" % label)
	runner.check(_outcome(main) == heading and _panel_line(main) == line and _play_again_button(main).visible == (heading != "Match ended") and main.get_node(BACK_TO_MENU).visible, "T26 %s: heading, line and buttons" % label)

func test_2v2_end_texts_layout(runner) -> bool:
	var before: Array = _statics()
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port := BaseScene.sized_port(runner, pair[0], size)
		var online: Dictionary = await _online(runner, 2, true, port)
		var main = online.main
		_run(main, 12)
		await runner.process_frame
		_notice_clear(runner, main, STALL_LINE, "stall at %s" % size)
		_peer_packets(online.transport, 1, 4, PEER_TICKS)
		_run(main, 8)
		await runner.process_frame
		_notice_clear(runner, main, START_LINE, "start at %s" % size)
		SeatFixture.defeat(main.driver.pump.live(), 2)
		_run(main, 2)
		await runner.process_frame
		_notice_clear(runner, main, OUT_LINE, "out at %s" % size)
		var rows: Array[Dictionary] = main._result_rows(main.shown_state)
		runner.check(rows.size() == 6, "T26 fixture: four rows in two groups at %s, got %d" % [size, rows.size()])
		for end: Array in [["Victory", "", ""], ["Defeat", "", "Your team lost its last base building"], ["Match ended", "P1 USA left the match", ""], ["Match ended", HOST_LEFT, ""]]:
			main.get_node("HUD/ResultPanel").show_result(end[0], end[1], end[0] != "Match ended", rows, "Match length 14:32", false, false, end[2])
			await runner.process_frame
			await runner.process_frame
			_panel_fits(runner, main, end[0], end[1], "%s '%s' at %s" % [end[0], end[1], size])
			var reason: Label = main.get_node("HUD/ResultPanel/Center/Card/Box/Reason")
			runner.check(reason.visible != end[2].is_empty() and reason.text == end[2], "Q10 the reason line '%s' under %s at %s, got '%s'" % [end[2], end[0], size, reason.text])
		port.queue_free()
	_restore_statics(before)
	return true

func test_sb5a_online_header_and_report_name_mode(runner) -> bool:
	var online: Dictionary = await _online(runner, 2)
	var main = online.main
	var word: String = "worker" if SimPump.worker_wanted() else "inline"
	runner.check(main.playtest_header().get("sim") == word and main.driver.sim_mode() == word, "SB5A the online header names '%s', got %s" % [word, main.playtest_header().get("sim")])
	var downloads: Array = []
	main.driver.web = true
	main.driver.download = func(buffer: PackedByteArray, _file_name: String, _mime: String) -> void: downloads.append(buffer)
	_peer_packets(online.transport, 1, 4, 33)
	online.transport.frames.append(Wire.encode(Wire.tick_message(1, 34, [], {"tick": 30, "value": "0000000000000000"})))
	_run(main, 40)
	var report = JSON.parse_string(downloads[0].get_string_from_utf8()) if downloads.size() == 1 else null
	runner.check(report is Dictionary and report.get("sim") == word, "SB5A the desync report names '%s', got %s" % [word, report.get("sim") if report is Dictionary else null])
	main.driver.stop()
	main.free()
	PumpTests.latch_for_test()
	var fallen: Dictionary = await _online(runner, 2)
	var expected: String = PumpTests.mode_after_latch()
	runner.check(fallen.main.playtest_header().get("sim") == expected, "SB5A a match after a failure names '%s', got %s" % [expected, fallen.main.playtest_header().get("sim")])
	SimPump.reset_process_latch_for_test()
	fallen.main.free()
	return true

func _started_online(runner, mode: String) -> Dictionary:
	SimPump.force_mode_for_test(mode)
	var online: Dictionary = await _online(runner, 2)
	SimPump.force_mode_for_test("")
	var sent: Array = online.transport.sent.duplicate()
	var driver_mode: String = online.main.driver.sim_mode()
	online.main.driver.stop()
	online.main.free()
	return {"sent": sent, "mode": driver_mode}

func test_sb5a_online_start_digest_equals_inline_in_worker_mode(runner) -> bool:
	var inline: Dictionary = await _started_online(runner, "inline")
	var worker: Dictionary = await _started_online(runner, "worker")
	var hashed: Array = inline.sent.filter(func(text: String) -> bool: return Wire.decode(text).message.has("hash"))
	var value: String = Wire.decode(hashed[0]).message.hash.value if not hashed.is_empty() else ""
	runner.check(inline.mode == "inline" and worker.mode == "worker", "SB5A the two online starts used the two pump modes, got %s and %s" % [inline.mode, worker.mode])
	runner.check(value.length() == 16 and worker.sent == inline.sent, "SB5A the first frames of an online start through a worker pump equal the inline ones, startup digest '%s'" % value)
	return true

func test_sb5a_online_failure_keeps_selection(runner) -> bool:
	SimPump.force_mode_for_test("inline")
	var online: Dictionary = await _online(runner, 2)
	SimPump.force_mode_for_test("")
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 12)
	var army: Array[int] = []
	for at: Vector2 in [Vector2(20.5, 20.5), Vector2(21.5, 20.5)]: army.append(main.driver.pump.live().spawn(2, at, "usa_rifle_infantry"))
	_run(main, 1)
	main.orders.selected_ids.assign(army)
	main._reshow()
	runner.check(main.orders.selected_ids == army, "SB5A fixture: the army group of seat 2 is selected, got %s" % [main.orders.selected_ids])
	SimPump.force_mode_for_test("inline")
	var pump = FailingPump.new(main.driver.pump.live())
	SimPump.force_mode_for_test("")
	main.driver.pump.stop()
	main.driver._last = pump.start()
	main.driver.pump = pump
	pump.fail_next = true
	_run(main, 2)
	runner.check(not main.driver.failure().is_empty() and main.driver.over(), "SB5A fixture: the pump failed and the online match is over, got '%s'" % main.driver.failure())
	runner.check(main.orders.selected_ids == army, "SB5A the army group is still selected after the failure, got %s" % [main.orders.selected_ids])
	_run(main, 2)
	main._reshow()
	runner.check(main.orders.selected_ids == army, "SB5A and after the next refresh, got %s" % [main.orders.selected_ids])
	main.free()
	return true

func _mixed_pair() -> Dictionary:
	var ends: Array = [PumpTests.RelayEnd.new(), PumpTests.RelayEnd.new()]
	ends[0].peer = ends[1]
	ends[1].peer = ends[0]
	var drivers: Array = []
	for i in 2:
		ends[i].seat = i + 1
		ends[i].tell_peer = true
		drivers.append(OnlineDriver.new(ends[i], Lockstep.new(i + 1, [1, 2] as Array[int]), ["usa", "china"][i], i + 1))
		SimPump.force_mode_for_test("worker" if i == 0 else "inline")
		drivers[i].create(Skirmish.MAP_PATH, [] as Array[int], {}, 7)
		drivers[i].start()
	SimPump.force_mode_for_test("")
	return {"drivers": drivers, "transports": ends}

func _same_peers(runner, helper, pair: Dictionary, label: String, min_rows: int, min_lines: int) -> void:
	var worker = pair.drivers[0]
	var inline = pair.drivers[1]
	var rows: PackedStringArray = worker._lockstep.hash_rows()
	var other: PackedStringArray = inline._lockstep.hash_rows()
	var common: int = mini(rows.size(), other.size())
	runner.check(common >= min_rows and rows.slice(0, common) == other.slice(0, common), "SB5A %s: %d hash rows equal, at least %d" % [label, common, min_rows])
	var last: int = mini(worker.current().tick, inline.current().tick) - 1
	var lines: Array = helper._lines_to(worker.match_log().commands, last)
	runner.check(lines.size() >= min_lines and lines == helper._lines_to(inline.match_log().commands, last), "SB5A %s: command logs equal up to tick %d (%d lines)" % [label, last, lines.size()])

func test_sb5a_worker_peer_against_inline_peer(runner) -> bool:
	var helper = PumpTests.new()
	if not helper._modes().has("worker"):
		runner.check(true, "SB5A no threads on this build: the worker peer is not built")
		return true
	var pair: Dictionary = _mixed_pair()
	runner.check(pair.drivers[0].sim_mode() == "worker" and pair.drivers[1].sim_mode() == "inline", "SB5A fixture: seat 1 worker, seat 2 inline, got %s and %s" % [pair.drivers[0].sim_mode(), pair.drivers[1].sim_mode()])
	helper._frames(pair.drivers, 20, 0)
	pair.drivers[0].submit(helper._move(helper._own_unit(pair.drivers[0].pump.live())))
	pair.drivers[0].submit(helper._move(999))
	pair.drivers[1].submit(helper._move(helper._own_unit(pair.drivers[1].pump.live(), "", 2)))
	var double_takes: int = helper._frames(pair.drivers, 360, 3)
	runner.check(double_takes > 0, "SB5A fixture: the worker seat takes two ticks in one callback on some frames, got %d" % double_takes)
	_same_peers(runner, helper, pair, "orders", 8, 2)
	var answers: Array[Dictionary] = pair.drivers[0].take_answers()
	runner.check(answers.size() == 2 and answers.filter(func(answer: Dictionary) -> bool: return not answer.ok and int(answer.command.entity_ids[0]) == 999).size() == 1 and answers.filter(func(answer: Dictionary) -> bool: return answer.ok).size() == 1, "SB5A the worker seat gets one refusal, the missing entity 999, got %s" % [answers])
	var theirs: Array[Dictionary] = pair.drivers[1].take_answers()
	runner.check(theirs.size() == 1 and theirs[0].ok, "SB5A the inline seat gets no refusal, got %s" % [theirs])
	runner.check(not pair.drivers.any(func(driver) -> bool: return driver._lockstep.status().begins_with("ended")), "SB5A the loopback never ends a lockstep")
	helper._unpair(pair)
	var ending: Dictionary = _mixed_pair()
	var drivers: Array = ending.drivers
	var seen: Array[bool] = [false, false]
	var frames: int = 0
	while not (drivers[0].over() and drivers[1].over()) and frames < 400:
		frames += 1
		for i in 2:
			helper._cycle(drivers[i])
			if drivers[i].current().tick != 100 or seen[i]: continue
			seen[i] = true
			drivers[i].pump.live().remove_object(4)
			drivers[i].pump.live().remove_object(6)
	runner.check(seen[0] and seen[1] and drivers[0].over() and drivers[1].over(), "SB5A both seats end the match (%d frames)" % frames)
	var records: Array = [drivers[0].record(), drivers[1].record()]
	runner.check(records[0].tick == records[1].tick and records[0].digest == records[1].digest, "SB5A both seats end on the same tick and digest, got %s" % [records])
	_same_peers(runner, helper, ending, "match end", 3, 1)
	runner.check(drivers[0]._lockstep.status() == "running" and drivers[1]._lockstep.status() == "running", "SB5A a normal end leaves both lockstep running, got %s and %s" % [drivers[0]._lockstep.status(), drivers[1]._lockstep.status()])
	helper._unpair(ending)
	return true

const UNSETTLED_TICKS: int = 240

# No wait before a drain: the worker seat drains only what its worker has published, so its queue runs ahead.
# Runs to a tick, not a frame count, because a loaded host spins more frames per published tick.
func _unsettled_frames(helper, drivers: Array, lag: int) -> int:
	var frames: int = 0
	var end: int = Time.get_ticks_msec() + 30000
	while mini(drivers[0].current().tick, drivers[1].current().tick) < UNSETTLED_TICKS and not helper._ended_any(drivers) and Time.get_ticks_msec() < end:
		drivers[0].step()
		drivers[0].drain()
		frames += 1
		if frames % lag != 0: continue
		for i in lag - 1:
			drivers[1].step()
			drivers[1].drain()
	return frames

func test_sb5b_unsettled_worker_peer_against_inline_peer(runner) -> bool:
	var helper = PumpTests.new()
	if not helper._modes().has("worker"):
		runner.check(true, "SB5B no threads on this build: the worker peer is not built")
		return true
	var pair: Dictionary = _mixed_pair()
	helper._frames(pair.drivers, 20, 0)
	pair.drivers[0].submit(helper._move(helper._own_unit(pair.drivers[0].pump.live())))
	pair.drivers[1].submit(helper._move(helper._own_unit(pair.drivers[1].pump.live(), "", 2)))
	pair.drivers[0].pump.reset_queue_stats()
	var frames: int = _unsettled_frames(helper, pair.drivers, 3)
	var depth: int = pair.drivers[0].pump.queue_stats().depth_max
	var reached: int = mini(pair.drivers[0].current().tick, pair.drivers[1].current().tick)
	runner.check(depth >= 2 and reached >= UNSETTLED_TICKS, "SB5B fixture: both seats reached tick %d with the worker seat at least two jobs ahead of its drains, got tick %d, depth_max %d over %d frames" % [UNSETTLED_TICKS, reached, depth, frames])
	runner.check(not helper._ended_any(pair.drivers), "SB5B the unsettled loopback never ends a lockstep")
	BaseScene.settle(pair.drivers[0])
	for driver in pair.drivers: driver.drain()
	_same_peers(runner, helper, pair, "unsettled", 8, 2)
	helper._unpair(pair)
	return true

# One seat's worker never starts and its match falls back in place, against a worker peer and against an inline peer; lockstep keeps running and the digests stay equal.
func test_sb5b_start_fallback_seat_against_peer(runner) -> bool:
	var helper = PumpTests.new()
	if not helper._modes().has("worker"):
		runner.check(true, "SB5B no threads on this build: the worker peer is not built")
		return true
	for fallen: int in [1, 0]:
		var pair: Dictionary = _mixed_pair()
		var clock := PumpTests.StartClock.new()
		var seat = pair.drivers[fallen]
		var pump = helper._swap_polled_pump(seat, PumpTests.SleepyStartPump, clock)
		var peer: String = pair.drivers[1 - fallen].sim_mode()
		clock.advance(SimPump.WAIT_MSEC)
		helper._frames(pair.drivers, 20, 0)
		seat.submit(helper._move(helper._own_unit(seat.pump.live(), "", fallen + 1)))
		helper._frames(pair.drivers, 280, 0)
		var label: String = "seat %d fell back against a %s peer" % [fallen + 1, peer]
		runner.check(seat.sim_mode() == "inline-fallback" and seat.failure().is_empty() and SimPump._latched, "SB5B %s: the seat runs inline-fallback without a failure, got %s '%s'" % [label, seat.sim_mode(), seat.failure()])
		runner.check(pair.drivers.all(func(driver) -> bool: return driver._lockstep.status() == "running" and driver.current().tick >= 200), "SB5B %s: both seats keep running, got ticks %d and %d" % [label, pair.drivers[0].current().tick, pair.drivers[1].current().tick])
		_same_peers(runner, helper, pair, label, 8, 1)
		pump.let_go = true
		helper._gone(pump)
		helper._unpair(pair)
		SimPump._reap_abandoned()
		helper._stop_built()
		SimPump.reset_process_latch_for_test()
	return true

# The pump is settled before each drain, so a slow worker cannot hide the per-frame bound.
func _frame_script(runner, mode: String, steps: Array, frames: int) -> Array[int]:
	SimPump.force_mode_for_test(mode)
	var online: Dictionary = await _online(runner, 2)
	SimPump.force_mode_for_test("")
	var main = online.main
	_run(main, 10)
	var sent_to: int = 3
	var taken: Array[int] = []
	for frame in frames:
		var before: int = main.driver.current().tick
		_peer_packets(online.transport, 1, sent_to + 1, before + 20)
		sent_to = before + 20
		for i in steps[frame % steps.size()]: main._physics_process(1.0 / 30.0)
		BaseScene.settle(main)
		main._drain_notes()
		taken.append(main.driver.current().tick - before)
	main.driver.stop()
	main.free()
	return taken

const CATCH_UP_FPS: Array = [[10, [3], [3, 3, 3, 3, 3, 3, 3, 3, 3, 3]], [6, [5], [5, 5, 5, 5, 5, 5, 5, 5, 5, 5]], [4, [7, 8], [5, 5, 5, 5, 5, 5, 5, 5, 5, 5]]]

func test_sb5a_catch_up_bound_per_frame(runner) -> bool:
	var modes: Array[String] = []
	modes.assign(PumpTests.new()._modes())
	modes.append("")
	for mode in modes:
		var label: String = mode if not mode.is_empty() else "default"
		for row: Array in CATCH_UP_FPS:
			var taken: Array[int] = []
			if mode.is_empty(): taken = await _default_frame_script(runner, row[1])
			else: taken = await _frame_script(runner, mode, row[1], 12)
			runner.check(taken.all(func(count: int) -> bool: return count <= 5), "SB5A at most 5 ticks per rendered frame at %d fps in %s mode, got %s" % [row[0], label, taken])
			if mode != "worker": runner.check(taken.slice(2) == row[2], "SB5A %s mode takes the same ticks per frame at %d fps with the switch on or off, got %s" % [label, row[0], taken])
			if mode != "worker" and row[0] == 6: runner.check(taken.slice(2, 8).reduce(func(sum: int, count: int) -> int: return sum + count, 0) == 30, "SB5A %s mode at 6 fps keeps pace, 30 ticks per 6 rendered frames, got %s" % [label, taken])
	await _record_pace(runner, modes)
	return true

# The switch-off path whatever the shell sets (the forced worker row covers the worker); its pump is a probe, not the suite's own count.
func _default_frame_script(runner, steps: Array) -> Array[int]:
	var switch: String = OS.get_environment("WARGRID_SIM_THREAD")
	var before: Dictionary = SimPump.pump_counts()
	OS.unset_environment("WARGRID_SIM_THREAD")
	var taken: Array[int] = await _frame_script(runner, "", steps, 12)
	if not switch.is_empty(): OS.set_environment("WARGRID_SIM_THREAD", switch)
	var after: Dictionary = SimPump.pump_counts()
	runner.check(after["inline"] - before["inline"] == 1 and after["worker"] == before["worker"] and after["forced"] == before["forced"] and after["fallback"] == before["fallback"], "SB5A the default row builds one inline pump, got %s then %s" % [before, after])
	SimPump._counts = before
	return taken

# Printed for the ledger only; no assertion, the pace floor is a record.
func _record_pace(runner, modes: Array[String]) -> void:
	for mode in modes:
		if mode.is_empty(): continue
		var line: String = "CATCH-UP PACE %s" % mode
		for fps: int in [30, 20, 15, 12, 10, 9, 8, 7, 6, 5, 4]:
			var steps: Array = []
			var carry: float = 0.0
			for frame in 12:
				carry += 30.0 / fps
				steps.append(int(carry))
				carry -= int(carry)
			var taken: Array[int] = await _frame_script(runner, mode, steps, 12)
			line += " %d:%.1f" % [fps, float(taken.slice(2).reduce(func(sum: int, count: int) -> int: return sum + count, 0)) * fps / 10.0]
		print(line)

const WAITING_LINE: String = "Waiting for player 1"
const HOLD_FRAMES: int = 30

func _shows_line(main) -> bool:
	main._refresh()
	return BaseScene.hud_text(main).contains(WAITING_LINE)

# Only a non-quiet take sets the status, so a tick still in flight keeps the line off for the whole hold.
func _hold_then_drain(runner, mode: String) -> void:
	SimPump.force_mode_for_test(mode)
	var online: Dictionary = await _online(runner, 2)
	SimPump.force_mode_for_test("")
	var main = online.main
	var lockstep = online.lockstep
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, PEER_TICKS + 20)
	runner.check(lockstep.status() == "waiting" and _shows_line(main), "SB5A %s: the line shows while nothing is in flight and the peer is late, got '%s'" % [mode, lockstep.status()])
	var gate := Semaphore.new()
	if mode == "worker": main.driver.pump.gate_publish_for_test(gate, "before_publish")
	_peer_packets(online.transport, 1, PEER_TICKS + 1, PEER_TICKS + 1)
	main._physics_process(1.0 / 30.0)
	var taken: int = main.driver.get("_next_tick")
	var early: int = 0
	for i in HOLD_FRAMES:
		main._physics_process(1.0 / 30.0)
		if lockstep.status() != "running" or _shows_line(main): early += 1
	runner.check(taken == PEER_TICKS + 2 and main.driver.get("_next_tick") == taken and early == 0, "SB5A %s: the tick is in flight through a 1 s hold and the line never shows, took to %d, early %d" % [mode, main.driver.get("_next_tick"), early])
	if mode == "worker":
		runner.check(main.driver.pump.busy(), "SB5A worker: the held tick is still unpublished")
		gate.post()
		BaseScene.settle(main)
	main._physics_process(1.0 / 30.0)
	runner.check(lockstep.status() == "running" and not _shows_line(main), "SB5A %s: a finished but undrained job shows no line after one more take" % mode)
	main._drain_notes()
	runner.check(lockstep.status() == "running" and not BaseScene.hud_text(main).contains(WAITING_LINE), "SB5A %s: the drain itself shows no line, the take after it decides" % mode)
	main._physics_process(1.0 / 30.0)
	runner.check(lockstep.status() == "waiting", "SB5A %s: the first take after the drain is no longer quiet, got '%s'" % [mode, lockstep.status()])
	main._drain_notes()
	runner.check(BaseScene.hud_text(main).contains(WAITING_LINE), "SB5A %s: the line shows on the first refresh after that take" % mode)
	main.driver.stop()
	main.free()

func test_sb5a_waiting_line_after_drain(runner) -> bool:
	for mode in PumpTests.new()._modes(): await _hold_then_drain(runner, mode)
	return true

func test_rematch_keeps_picked_starts(runner) -> bool:
	var before: Array = _statics()
	SkirmishMain.placement = {"chosen": [{"player": 1, "start": 1.0}, {"player": 2, "start": 3.0}]}
	var online: Dictionary = await _online(runner, 2, true)
	var main = online.main
	_peer_packets(online.transport, 1, 4, PEER_TICKS)
	_run(main, 8)
	for _pass in 2:
		for bot: int in [3, 4]: SeatFixture.defeat(main.driver.pump.live(), bot)
	_run(main, 2)
	online.transport.frames.append(Wire.encode({"type": "again", "seat": 1}))
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	online.transport.frames.append(Wire.encode(_start_message_2v2(99)))
	_peer_packets(online.transport, 1, 4, 4)
	_run(main, 1)
	var map: Dictionary = MapData.load(MatchSettings.map_path("broken_crown"))
	var sim = main.driver.pump.live()
	var placed: bool = MapData.start_cell(sim.map_data(), 1) == MapData.start_cell(map, 1) and MapData.start_cell(sim.map_data(), 2) == MapData.start_cell(map, 3)
	runner.check(SkirmishMain.starts.slice(0, 2) == [1, 3] and placed and online.transport.order.refusals.is_empty(), "T24 a rematch keeps the picked starts, got %s" % [SkirmishMain.starts])
	main.free()
	_restore_statics(before)
	return true

func test_2v2_desync_report_names_bots(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online(runner, 2, true)
	var report: Dictionary = online.main.driver._report()
	runner.check(report.get("bots") == [{"player": 3, "faction": "china"}, {"player": 4, "faction": "frc"}], "T25 a 2v2 desync report names the bots, so the bisect can replay four seats, got %s" % [report.get("bots")])
	online.main.free()
	_restore_statics(before)
	return true

const TRIO_BOTS: Array = [{"player": 4, "faction": "china"}, {"player": 5, "faction": "frc"}, {"player": 6, "faction": "usa"}]
const TRIO_START_LINE: String = "You, P2 USA and P3 USA vs Bot 1 (China), Bot 2 (FRC), Bot 3 (USA)"
const TRIO_STALL_LINE: String = "Waiting for P2 and P3…"
const TRIO_OUT_LINE: String = "You are out. Your teammates play on: watch the whole map, or leave from the menu (Esc)."
const TRIO_HOST_OUT_LINE: String = "You are out. Your teammates play on: watch the whole map, and stay, since leaving ends the match for everyone."

func test_trio_pings_reach_every_seat(runner) -> bool:
	var before: Array = _statics()
	for viewer: int in [1, 2, 3]:
		var online: Dictionary = await _online_trio(runner, viewer)
		var main = online.main
		for peer: int in [1, 2, 3]:
			if peer == viewer: continue
			var ping := {"type": "ping", "target": [20.5, 20.5], "tick": 20 + peer, "player": peer, "sequence": 1}
			_trio_packets(online.transport, peer, 60, {20 + peer: [ping]})
		_run_to(main, 30)
		var marks: Dictionary = main._pings.marks
		var heard: Array = [1, 2, 3].filter(func(peer: int) -> bool: return peer != viewer and marks.has(peer))
		runner.check(heard.size() == 2, "P9 seat %d sees the pings of both other seats, got %s" % [viewer, heard])
		main.free()
	_restore_statics(before)
	return true

func test_trio_left_checks_ask_per_seat(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online_trio(runner, 1)
	var main = online.main
	_trio_packets(online.transport, 2, 40)
	var late_ping := {"type": "ping", "target": [20.5, 20.5], "tick": 60, "player": 3, "sequence": 1}
	_trio_packets(online.transport, 3, 90, {60: [late_ping]})
	_run_to(main, 20)
	runner.check(Array(main.driver.teammates()) == [2, 3], "P9 the host's teammates are both friends, got %s" % [main.driver.teammates()])
	SeatFixture.defeat(main.driver.pump.live(), 2)
	online.lockstep.receive('{"type":"left","seat":2,"after_tick":40}')
	_run_to(main, 50)
	runner.check(online.lockstep.status() == "running" and main.driver.can_ping(), "P9 seat 3 still plays after the defeated seat 2 left: pings stay, got %s" % online.lockstep.status())
	runner.check(not main.driver.leave_question().contains("already left") and main.driver.leave_question().ends_with("ends the match for your friend."), "P9 the leave question names the friend still playing, got '%s'" % main.driver.leave_question())
	_run_to(main, 70)
	runner.check(main._pings.marks.has(3), "P9 a ping from seat 3 reaches the host after seat 2 left")
	SeatFixture.defeat(main.driver.pump.live(), 3)
	online.lockstep.receive('{"type":"left","seat":3,"after_tick":90}')
	_run_to(main, 100)
	runner.check(online.lockstep.status() == "running" and not main.driver.can_ping() and main.driver.leave_question().ends_with("Your friends already left."), "P9 both friends gone: no pings, and the question says so, got '%s'" % main.driver.leave_question())
	main.free()
	_restore_statics(before)
	return true

func _trio_over(runner, viewer: int) -> Dictionary:
	var online: Dictionary = await _online_trio(runner, viewer)
	for peer: int in [1, 2, 3]:
		if peer != viewer: _trio_packets(online.transport, peer, PEER_TICKS)
	_run(online.main, 8)
	_end_trio(online.main)
	return online

func _again(online: Dictionary, seat: int) -> void:
	online.transport.frames.append(Wire.encode({"type": "again", "seat": seat}))
	_run(online.main, 1)

func test_trio_rematch_line_names_who_pressed(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _trio_over(runner, 2)
	var main = online.main
	runner.check(_panel_line(main) == "" and not main.driver.friend_wants_rematch(), "P9 nobody pressed: no line, got '%s'" % _panel_line(main))
	_again(online, 1)
	runner.check(_panel_line(main) == "P1 pressed Play again · waiting for you and P3", "P9 one remote press, got '%s'" % _panel_line(main))
	runner.check(not main.driver.friend_wants_rematch() and _play_again_button(main).text == "Play again", "P9 one of two friends is not an offer to accept, got '%s'" % _play_again_button(main).text)
	_again(online, 3)
	runner.check(_panel_line(main) == "P1 and P3 pressed Play again · waiting for you", "P9 both remote presses, got '%s'" % _panel_line(main))
	runner.check(main.driver.friend_wants_rematch() and _play_again_button(main).text == "Accept rematch", "P9 every friend pressed: Accept rematch, got '%s'" % _play_again_button(main).text)
	main.free()
	var own: Dictionary = await _trio_over(runner, 2)
	_play_again_button(own.main).pressed.emit()
	_run(own.main, 1)
	runner.check(_panel_line(own.main) == "Waiting for P1 and P3…" and not own.main.driver.friend_wants_rematch(), "P9 your own press, got '%s'" % _panel_line(own.main))
	_again(own, 1)
	runner.check(_panel_line(own.main) == "P1 pressed Play again · waiting for P3", "P9 your press, then one remote press, got '%s'" % _panel_line(own.main))
	own.transport.frames.append(Wire.encode({"type": "left", "seat": 3, "after_tick": PEER_TICKS}))
	_run(own.main, 2)
	runner.check(_panel_line(own.main) == "P3 left · Play again needs every player" and _play_again_button(own.main).disabled, "P9 a leave, got '%s'" % _panel_line(own.main))
	own.main.free()
	_restore_statics(before)
	return true

func test_trio_rematch_clears_the_pressed_set(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _trio_over(runner, 3)
	var main = online.main
	_again(online, 1)
	_play_again_button(main).pressed.emit()
	_run(main, 1)
	online.transport.frames.append(Wire.encode(_start_message_trio(99)))
	_trio_packets(online.transport, 1, 4)
	_trio_packets(online.transport, 2, 4)
	_run(main, 2)
	runner.check(not main.driver.friend_wants_rematch() and main.driver.rematch_line() == "" and main.driver.current().tick < 30, "P9 the rematch starts with nobody pressed, got '%s'" % main.driver.rematch_line())
	main.free()
	_restore_statics(before)
	return true

func test_trio_texts_name_the_seats(runner) -> bool:
	var before: Array = _statics()
	var guest: Dictionary = await _online_trio(runner, 1)
	_run(guest.main, 12)
	runner.check(guest.main.driver.notice() == TRIO_STALL_LINE, "P9 a stall names both seats, got '%s'" % guest.main.driver.notice())
	guest.main.free()
	var online: Dictionary = await _online_trio(runner, 1)
	var main = online.main
	_trio_packets(online.transport, 2, 40)
	_trio_packets(online.transport, 3, 40)
	_run_to(main, 6)
	runner.check(main.driver.notice() == TRIO_START_LINE, "P9 the start line names both teammates, got '%s'" % main.driver.notice())
	SeatFixture.defeat(main.driver.pump.live(), 1)
	_run(main, 2)
	runner.check(main.driver.notice() == TRIO_HOST_OUT_LINE, "P9 a defeated host runs the bots for its teammates, got '%s'" % main.driver.notice())
	main.free()
	var seat_two: Dictionary = await _online_trio(runner, 2)
	_trio_packets(seat_two.transport, 1, 40)
	_trio_packets(seat_two.transport, 3, 40)
	_run_to(seat_two.main, 6)
	SeatFixture.defeat(seat_two.main.driver.pump.live(), 2)
	_run(seat_two.main, 2)
	runner.check(seat_two.main.driver.notice() == TRIO_OUT_LINE, "P9 a defeated guest reads the plural watch line, got '%s'" % seat_two.main.driver.notice())
	seat_two.main.free()
	_restore_statics(before)
	return true

func test_trio_left_before_start_names_the_seat(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online_trio(runner, 1)
	online.lockstep.receive('{"type":"left","seat":3,"after_tick":2}')
	_run(online.main, 6)
	runner.check(online.main.driver.notice() == "P3 left before the start (a different map or version, or their game tab was hidden)", "P9 a teammate who left before the start is named, got '%s'" % online.main.driver.notice())
	online.main.free()
	_restore_statics(before)
	return true

func test_trio_desync_report_carries_the_setup(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online_trio(runner, 1)
	var report: Dictionary = online.main.driver._report()
	runner.check(report.get("seats") == [1, 2, 3] and report.get("bots") == TRIO_BOTS and report.get("teams") == [1, 1, 1, 2, 2, 2], "P9 a 3v3 desync report names seats, bots and teams, got %s %s %s" % [report.get("seats"), report.get("bots"), report.get("teams")])
	online.main.free()
	var client = HeadlessClient.new()
	client._transport = OpenTransport.new()
	client._seat = 3
	var dir := "user://p9-report-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(dir)
	client._args = {"report-dir": dir}
	client._start(_start_message_trio(7))
	client._status = "ended_desync"
	client._write_logs()
	var written: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/desync-seat3.json" % dir))
	var bots: Array = written.get("bots", []).map(func(bot: Dictionary) -> Dictionary: return {"player": int(bot.player), "faction": bot.faction}) if written is Dictionary else []
	var seats: Array = written.get("seats", []).map(func(seat: float) -> int: return int(seat)) if written is Dictionary else []
	var teams: Array = written.get("teams", []).map(func(team: float) -> int: return int(team)) if written is Dictionary else []
	runner.check(seats == [1, 2, 3] and bots == TRIO_BOTS and teams == [1, 1, 1, 2, 2, 2], "P9 the headless writer holds the same fields, got %s %s %s" % [seats, bots, teams])
	DirAccess.remove_absolute("%s/desync-seat3.json" % dir)
	DirAccess.remove_absolute(dir)
	client.free()
	_restore_statics(before)
	return true

func test_online_3v3_record_replays(runner) -> bool:
	var before: Array = _statics()
	var online: Dictionary = await _online_trio(runner, 1)
	var main = online.main
	SkirmishMain.match_seed = 7
	_trio_packets(online.transport, 2, 140)
	_trio_packets(online.transport, 3, 140)
	_run_to(main, 120)
	var record: Dictionary = main.playtest_match()
	runner.check(record.get("seats") == [1, 2, 3] and record.get("teams") == [1, 1, 1, 2, 2, 2] and record.get("bots") == TRIO_BOTS, "P9 a 3v3 record carries seats, teams and bots, got %s %s %s" % [record.get("seats"), record.get("teams"), record.get("bots")])
	var bot_lines: int = 0
	for line in record.commands:
		for command: Dictionary in Wire.decode(line).message.commands:
			if command.player in [4, 5, 6]: bot_lines += 1
	runner.check(bot_lines > 0 and record.end_tick >= 120, "P9 the record holds bot orders, got %d by tick %d" % [bot_lines, record.end_tick])
	var bots: Array = record.bots.map(func(bot: Dictionary) -> String: return "%d:%s" % [int(bot.player), bot.faction])
	var args := {"map": record.map, "seed": str(int(record.seed)), "bots": ",".join(bots), "seats": ",".join(record.get("seats", []).map(str)), "starts": ",".join(record.starts.map(str)), "oracle-ticks": str(record.end_tick)}
	var checker = ReplayTests.OracleClient.new()
	checker._args = args
	var refusal: String = checker._bots_error()
	if refusal == "": refusal = checker._lobby_error()
	if refusal == "": refusal = checker._teams_error()
	runner.check(refusal == "", "P9 the 3v3 replay's args pass the client's checks, got '%s'" % refusal)
	checker.free()
	var path := "user://p9-replay-%d.log" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(record.commands) + "\n")
	file.close()
	var client = ReplayTests.OracleClient.new()
	client._args = args.merged({"replay-log": path})
	client._replay_oracle()
	DirAccess.remove_absolute(path)
	runner.check(client._sim.tick() == record.end_tick and StateHash.digest(client._sim.snapshot()) == record.end_digest, "P9 the recorded 3v3 header and log replay to the recorded digest")
	client.free()
	main.free()
	_restore_statics(before)
	return true

func test_trio_end_texts_layout(runner) -> bool:
	var before: Array = _statics()
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port := BaseScene.sized_port(runner, pair[0], size)
		var online: Dictionary = await _online_trio(runner, 2, port)
		var main = online.main
		_run(main, 12)
		await runner.process_frame
		_notice_clear(runner, main, "Waiting for P1 and P3…", "trio stall at %s" % size)
		_trio_packets(online.transport, 1, PEER_TICKS)
		_trio_packets(online.transport, 3, PEER_TICKS)
		_run_to(main, 6)
		await runner.process_frame
		_notice_clear(runner, main, "You, P1 USA and P3 USA vs Bot 1 (China), Bot 2 (FRC), Bot 3 (USA)", "trio start at %s" % size)
		SeatFixture.defeat(main.driver.pump.live(), 2)
		_run(main, 2)
		await runner.process_frame
		_notice_clear(runner, main, TRIO_OUT_LINE, "trio out at %s" % size)
		var rows: Array[Dictionary] = main._result_rows(main.shown_state)
		for end: Array in [["Victory", "P1 and P3 pressed Play again · waiting for you"], ["Defeat", "Waiting for P1 and P3…"], ["Match ended", "P3 left · Play again needs every player"], ["Match ended", "P1 USA left the match"]]:
			main.get_node("HUD/ResultPanel").show_result(end[0], end[1], end[0] != "Match ended", rows, "Match length 14:32")
			await runner.process_frame
			await runner.process_frame
			_panel_fits(runner, main, end[0], end[1], "trio %s '%s' at %s" % [end[0], end[1], size])
		main.free()
		port.queue_free()
	_restore_statics(before)
	return true

func test_trio_texts_count_the_friends_still_in(runner) -> bool:
	var before: Array = _statics()
	var guest: Dictionary = await _online_trio(runner, 2)
	_trio_packets(guest.transport, 1, 40)
	_trio_packets(guest.transport, 3, 40)
	_run_to(guest.main, 6)
	SeatFixture.defeat(guest.main.driver.pump.live(), 3)
	SeatFixture.defeat(guest.main.driver.pump.live(), 2)
	_run(guest.main, 2)
	runner.check(guest.main.driver.notice() == "You are out. Your teammate plays on: watch the whole map, or leave from the menu (Esc).", "P9 with seat 3 defeated too, one teammate plays on, got '%s'" % guest.main.driver.notice())
	runner.check(guest.main.driver.leave_question().ends_with("Your friend plays on against the bots."), "P9 the leave question counts one friend, got '%s'" % guest.main.driver.leave_question())
	guest.main.free()
	var host: Dictionary = await _online_trio(runner, 1)
	_trio_packets(host.transport, 2, 40)
	_trio_packets(host.transport, 3, 40)
	_run_to(host.main, 6)
	SeatFixture.defeat(host.main.driver.pump.live(), 2)
	_run(host.main, 2)
	runner.check(host.main.driver.leave_question().ends_with("ends the match for your friend."), "P9 the host's question counts the one friend still playing, got '%s'" % host.main.driver.leave_question())
	host.main.free()
	_restore_statics(before)
	return true

func test_trio_leave_line_follows_the_leave_tick_not_the_arrival(runner) -> bool:
	var before: Array = _statics()
	var after: Dictionary = await _online_trio(runner, 2)
	for peer: int in [1, 3]: _trio_packets(after.transport, peer, PEER_TICKS)
	after.transport.frames.append(Wire.encode({"type": "left", "seat": 3, "after_tick": PEER_TICKS}))
	_run(after.main, 8)
	_end_trio(after.main)
	runner.check(after.main.driver.rematch_line() == "P3 left · Play again needs every player", "P9 a leave stamped after the end reads the same when it arrived before the end, got '%s'" % after.main.driver.rematch_line())
	after.main.free()
	var mid: Dictionary = await _online_trio(runner, 2)
	_trio_packets(mid.transport, 1, 100)
	_trio_packets(mid.transport, 3, 40)
	_run_to(mid.main, 20)
	SeatFixture.defeat(mid.main.driver.pump.live(), 3)
	mid.lockstep.receive('{"type":"left","seat":3,"after_tick":40}')
	_run_to(mid.main, 70)
	_end_trio(mid.main)
	runner.check(mid.main.driver.rematch_line() == "P3 USA left the match", "P9 a leave stamped before the end keeps the plain line, got '%s'" % mid.main.driver.rematch_line())
	mid.main.free()
	_restore_statics(before)
	return true

func test_trio_leave_line_layout(runner) -> bool:
	var before: Array = _statics()
	for pair: Array in BaseScene.HUD_SIZES:
		var size: Vector2i = pair[1]
		var port := BaseScene.sized_port(runner, pair[0], size)
		var host: Dictionary = await _online_trio(runner, 1, port)
		_trio_packets(host.transport, 2, PEER_TICKS)
		_trio_packets(host.transport, 3, PEER_TICKS)
		_run_to(host.main, 6)
		SeatFixture.defeat(host.main.driver.pump.live(), 1)
		_run(host.main, 2)
		await runner.process_frame
		_notice_clear(runner, host.main, TRIO_HOST_OUT_LINE, "trio host out at %s" % size)
		var rows: Array[Dictionary] = host.main._result_rows(host.main.shown_state)
		for heading: String in ["Victory", "Defeat"]:
			host.main.get_node("HUD/ResultPanel").show_result(heading, "P3 left · Play again needs every player", false, rows, "Match length 14:32")
			await runner.process_frame
			await runner.process_frame
			_panel_fits(runner, host.main, heading, "P3 left · Play again needs every player", "trio %s after a leave at %s" % [heading, size])
			runner.check(_play_again_button(host.main).visible and _play_again_button(host.main).disabled, "P9 %s after a leave: Play again shown but off at %s" % [heading, size])
		host.main.free()
		port.queue_free()
	_restore_statics(before)
	return true

func test_sparse_record_replays(runner) -> bool:
	var before: Array = _statics()
	var launcher = Launcher.instantiate()
	runner.root.add_child(launcher)
	await runner.process_frame
	var transport := FakeTransport.new()
	launcher._transport = transport
	launcher._seat = 3
	launcher._start(_start_message_sparse(7))
	var main = runner.root.get_tree().current_scene
	main.set_physics_process(false)
	main.set_process(false)
	_peer_packets(transport, 1, 4, 140)
	_run_to(main, 120)
	var record: Dictionary = main.playtest_match()
	runner.check(record.get("seats") == [1, 3] and record.get("teams") == [1, 2, 1, 2], "P9 a sparse record names seats [1, 3] and its teams, got %s %s" % [record.get("seats"), record.get("teams")])
	var bots: Array = record.bots.map(func(bot: Dictionary) -> String: return "%d:%s" % [int(bot.player), bot.faction])
	var args := {"map": record.map, "seed": str(int(record.seed)), "bots": ",".join(bots), "seats": ",".join(record.get("seats", []).map(str)), "starts": ",".join(record.starts.map(str)), "oracle-ticks": str(record.end_tick)}
	var checker = ReplayTests.OracleClient.new()
	checker._args = args
	var refusal: String = checker._bots_error()
	if refusal == "": refusal = checker._lobby_error()
	if refusal == "": refusal = checker._teams_error()
	runner.check(refusal == "", "P9 the sparse replay's args pass the client's checks, got '%s'" % refusal)
	checker.free()
	var path := "user://p9-sparse-%d.log" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(record.commands) + "\n")
	file.close()
	var client = ReplayTests.OracleClient.new()
	client._args = args.merged({"replay-log": path})
	client._replay_oracle()
	DirAccess.remove_absolute(path)
	var teams: Array = client._sim.snapshot().players.map(func(player: Dictionary) -> int: return player.team)
	runner.check(teams == [1, 2, 1, 2] and client._sim.tick() == record.end_tick and StateHash.digest(client._sim.snapshot()) == record.end_digest, "P9 the sparse record replays to its digest with bot 2 on team 2, got teams %s" % [teams])
	client.free()
	main.free()
	_restore_statics(before)
	return true

func test_no_fingerprint_sends_no_hello(runner) -> bool:
	for web: bool in [true, false]:
		var launcher = Launcher.instantiate()
		runner.root.add_child(launcher)
		await runner.process_frame
		launcher.web = web
		var transport := FakeTransport.new()
		launcher._transport = transport
		launcher._send_hello("")
		var line: String = "Wargrid could not check its game files. " + ("Reload Wargrid." if web else "Reinstall Wargrid.")
		runner.check(transport.sent.is_empty() and transport.closed() and launcher.get_node("Pages/Play/Footer/Status").text == line, "missing rules stop hello with device advice")
		launcher.free()
	return true
